# crawler_core/sync.py
# 增量同步（P1，§5.7）：以 `api_raw.updated_at` 为水位，输出「API vs 本地 DB」差异报表
#
# 设计：
#   水位 W = 库内 api_raw.updated_at 的最大值；逐首比较 rec.updated_at：
#     - 库内无该编号            → new（新诗歌，需建目录/提取/探测）
#     - rec.updated_at != 库内值 → changed（歌词/元数据/资源可能变化）
#     - 相同                    → same（不动）
#     - 库内有而 API 无          → site_only（官网已下架，留档不动）
#   `run(apply=False)` 只打印报表（人工确认后再落库，符合 P1 验收 3）；
#   `run(apply=True)` 才写库，并返回「需补下载的资源」清单。

import json
import os
import sqlite3

from . import api_client
from .config import DB_PATH


def load_db_state():
    """库内状态 → {no: {"api_raw","updated_at","verse_count","has_chorus","audio","title","verse_1"}}"""
    conn = sqlite3.connect(DB_PATH)
    try:
        state = {}
        for no, raw, vc, chorus, av, title, v1 in conn.execute(
                "SELECT hymn_number, api_raw, verse_count, chorus, audio_version_list, "
                "title, verse_1 FROM tjc_hymn"):
            state[no] = {
                "api_raw": raw or "",
                "updated_at": api_client.api_updated_at(raw),
                "verse_count": vc or 0,
                "has_chorus": bool((chorus or "").strip()),
                "audio": _loads_list(av),
                "title": title or "",
                "verse_1": v1 or "",
            }
        return state
    finally:
        conn.close()


def replacement_reasons(rec, state):
    """换版判定（2026-12-27 规则：换版必须人工对账，不自动照搬官网）

    判据（任一命中即视为「换版候选」）：
      - 标题与库内不同（库内非空）：官网改了标题 —— 可能是改版，也可能是整首换诗；
      - 首节歌词与库内不同（库内非空）：整首歌词被替换。
    返回 [] 表示普通更新（可自动落库）。
    """
    reasons = []
    live_title = api_client.fold_compat_ideographs(str(rec.get("name") or "")).strip()
    db_title = (state.get("title") or "").strip()
    if live_title and db_title and live_title != db_title:
        reasons.append(f"标题变化：{db_title} → {live_title}")
    verses, _chorus = api_client.to_lyrics(rec)
    live_v1 = ((verses[0] if verses else "") or "").strip()
    db_v1 = (state.get("verse_1") or "").strip()
    if live_v1 and db_v1 and live_v1 != db_v1:
        reasons.append("首节歌词变化")
    return reasons


def load_replacement_decisions():
    """换版人工裁定（`config.REPLACEMENT_DECISIONS`）→ {no: info}（仅 keep_local）

    与实体出版的诗歌本核对后的结论：`keep_local` 的编号 = **保留本地旧版**，
    官网换版内容不采纳（落库/下载/校验都跳过）。
    """
    from .config import REPLACEMENT_DECISIONS

    if not os.path.exists(REPLACEMENT_DECISIONS):
        return {}
    try:
        with open(REPLACEMENT_DECISIONS, encoding="utf-8") as f:
            data = json.load(f)
    except (OSError, ValueError):
        return {}
    keep = data.get("keep_local") if isinstance(data, dict) else None
    return keep if isinstance(keep, dict) else {}


def url_changes(records, db_state):
    """官网资源 URL 变化（本地已有文件、未自动覆盖）→ 供人工核对/换版判定

    比对库内 `api_raw` 里的官网 URL 与本次 API 返回值：
      - PDF：`sheet_score_pdf_url` / `num_score_pdf_url`
      - 音频：同版本名下的 `file_url`
    返回 [{"no", "kind", "db", "api"}, ...]
    """
    from . import naming

    out = []
    for rec in records or []:
        no = str(rec.get("no") or "")
        state = db_state.get(no)
        if not state:
            continue
        raw = api_client.parse_api_raw(state.get("api_raw"))
        if not raw:
            continue
        for key, label in (("sheet_score_pdf_url", "五线谱 PDF"), ("num_score_pdf_url", "简谱 PDF")):
            old = str(raw.get(key) or "").strip()
            new = str(rec.get(key) or "").strip()
            if old and new and old != new:
                out.append({"no": no, "kind": label, "db": old, "api": new})
        old_audio = {}
        for item in (raw.get("audio_files") or []):
            if not isinstance(item, dict) or not item.get("file_url"):
                continue
            cat = item.get("audio_category") or {}
            cname = (cat.get("name") if isinstance(cat, dict) else None) or "?"
            old_audio[naming.audio_version_name(cname)] = item.get("file_url")
        new_audio = {}
        for item in (rec.get("audio_files") or []):
            if not isinstance(item, dict) or not item.get("file_url"):
                continue
            cat = item.get("audio_category") or {}
            cname = (cat.get("name") if isinstance(cat, dict) else None) or "?"
            new_audio[naming.audio_version_name(cname)] = item.get("file_url")
        for ver, old in old_audio.items():
            new = new_audio.get(ver)
            if new and new != old:
                out.append({"no": no, "kind": f"音频 {ver}", "db": old, "api": new})
    return out


def _loads_list(value):
    """audio_version_list → [版本, ...]（脏数据返回 []）"""
    try:
        parsed = json.loads(value or "[]")
    except (ValueError, TypeError):
        return []
    return parsed if isinstance(parsed, list) else []


def plan(records, db_state):
    """纯函数：比较 API 记录与库内状态 → 差异计划

    Returns:
        {"new": [no...], "changed": [{"no", "db", "api", "notes"}...],
         "same": [no...], "site_only": [no...], "watermark": W}
    """
    result = {"new": [], "changed": [], "replacement": [], "replacement_decided": [],
              "same": [], "site_only": [], "watermark": ""}
    decided = load_replacement_decisions()
    api_nos = set()

    for rec in records or []:
        no = str(rec.get("no") or "")
        if not no:
            continue
        api_nos.add(no)
        state = db_state.get(no)
        if state is None:
            result["new"].append(no)
            continue

        notes = []
        verses, chorus = api_client.to_lyrics(rec)
        if len(verses) != state["verse_count"]:
            notes.append(f"节数 {state['verse_count']}→{len(verses)}")
        if bool(chorus) != state["has_chorus"]:
            notes.append(f"副歌 {'有' if state['has_chorus'] else '无'}→{'有' if chorus else '无'}")

        if not state["api_raw"]:
            # 库内无 api_raw（DOM 时代数据）→ 至少补一次原始记录
            result["changed"].append({"no": no, "db": "", "api": rec.get("updated_at") or "",
                                      "notes": notes + ["缺少 api_raw"]})
        elif api_client.is_newer(state["api_raw"], rec):
            item = {"no": no, "db": state["updated_at"],
                    "api": rec.get("updated_at") or "", "notes": notes}
            reasons = replacement_reasons(rec, state)
            if reasons:
                # 换版候选：不自动落库（人工对账，见 REPLACEMENT_REVIEW）
                item["replacement"] = reasons
                if str(no) in decided:
                    # 已人工裁定「保留本地旧版」（实体书为准）→ 不再挂待办，但仍不落库/不下载
                    result["replacement_decided"].append(item)
                else:
                    result["replacement"].append(item)
            else:
                result["changed"].append(item)
        else:
            result["same"].append(no)

    result["site_only"] = sorted(set(db_state) - api_nos)
    levels = [s["updated_at"] for s in db_state.values() if s["updated_at"]]
    result["watermark"] = max(levels) if levels else ""
    return result


def pending_downloads(records, db_state, probe_entries=None, exclude_nos=None):
    """API 可用音频版本 - 库内已有版本 → 待下载清单 [{no, version, url, filename}]

    `probe_entries`（probe_report 条目，缺省自动读取）用于排除**预检判定不可用**的资源
    （如 #62 人聲版 404、9 条 file_url=null）——它们不属期望集合，不该进下载队列。
    `exclude_nos`：换版候选（人工对账中）→ 暂不下载（规则：换版由人工确认后再取）。
    """
    probe_map = {}
    if probe_entries is not None:
        probe_map = {e.get("hymn_number"): e for e in probe_entries if isinstance(e, dict)}
    else:
        # 注意：_load_probe_entries() 返回 list，必须按编号建索引；
        # 直接赋值会让下面的 probe_map.get(no) 在 list 上抛 AttributeError（pyright 曾报此类型错）
        probe_map = {e.get("hymn_number"): e for e in _load_probe_entries() if isinstance(e, dict)}
    skip_nos = {str(n) for n in (exclude_nos or ())}

    pending = []
    for rec in records or []:
        no = str(rec.get("no") or "")
        if no in skip_nos:
            continue
        have = set(db_state.get(no, {}).get("audio") or [])
        probed = (probe_map.get(no) or {}).get("audio_versions") or {}
        for ver, info in api_client.to_audio_versions(rec).items():
            if not api_client.is_available(info) or ver in have:
                continue
            probe_info = probed.get(ver)
            if probe_info is not None and not api_client.is_available(probe_info):
                continue  # 预检已判定不可用（4xx/空记录/已下架）→ 不下载、不重试
            pending.append({"no": no, "version": ver, "url": info["url"],
                            "filename": f"{no}_{ver}.{info.get('ext', 'm4a')}"})
    return pending


def _load_probe_entries() -> list:
    """读取 probe_report.json → [entry, ...]（缺失/损坏返回 []）"""
    from .config import PROBE_REPORT

    if not os.path.exists(PROBE_REPORT):
        return []
    try:
        with open(PROBE_REPORT, encoding="utf-8") as f:
            data = json.load(f)
    except (OSError, ValueError):
        return []
    return data if isinstance(data, list) else []



def report(records=None, db_state=None, use_cache=None):
    """打印差异报表（不落库）→ 返回 {"plan": ..., "pending": [...], "url_changes": [...]}"""
    records = api_client.fetch_all(use_cache=use_cache) if records is None else records
    db_state = load_db_state() if db_state is None else db_state
    diff = plan(records, db_state)
    # 换版候选（人工对账中）与已裁定「保留本地旧版」→ 都不下载
    replace_nos = [item["no"] for item in
                   (diff.get("replacement") or []) + (diff.get("replacement_decided") or [])]
    pending = pending_downloads(records, db_state, exclude_nos=replace_nos)
    changes = url_changes(records, db_state)

    print("\n" + "=" * 58)
    print("🔄 增量同步差异报表（API vs 本地 DB，未落库）")
    print("=" * 58)
    print(f"  API 记录: {len(records)} | DB 记录: {len(db_state)} | 水位 W = {diff['watermark'] or '—'}")
    print(f"  新增: {len(diff['new'])} | 变更(可自动落库): {len(diff['changed'])} | "
          f"换版(需人工对账): {len(diff.get('replacement') or [])} | "
          f"换版(已裁定保留本地): {len(diff.get('replacement_decided') or [])} | "
          f"未变: {len(diff['same'])} | 仅本地(官网已下架): {len(diff['site_only'])}")
    if diff["new"]:
        print(f"  新增编号: {diff['new'][:20]}{' …' if len(diff['new']) > 20 else ''}")
    if diff["changed"]:
        print("  变更明细（前 20 条）:")
        for item in diff["changed"][:20]:
            notes = f" | {'; '.join(item['notes'])}" if item["notes"] else ""
            print(f"    - #{item['no']} {item['db']} → {item['api']}{notes}")
    for item in diff.get("replacement") or []:
        print(f"  ⚠️ 换版待人工对账 #{item['no']}：{'；'.join(item['replacement'])}（本次不落库/不下载）")
    for item in diff.get("replacement_decided") or []:
        print(f"  ✅ 换版已裁定保留本地 #{item['no']}：{'；'.join(item['replacement'])}（不落库/不下载；见 replacement_decisions.json）")
    if diff["site_only"]:
        print(f"  仅本地编号（留档不删）: {diff['site_only']}")
    if changes:
        print(f"  📎 官网 URL 变化（本地已有同名文件，未自动覆盖 → 需人工/换版确认）: {len(changes)} 条")
        for c in changes[:8]:
            print(f"    - #{c['no']} {c['kind']}")
    if pending:
        print(f"  待下载资源: {len(pending)} 个（示例 {pending[0]['filename']}）")
    return {"plan": diff, "pending": pending, "url_changes": changes}


def replacement_numbers(use_cache=None, include_decided=True):
    """当前「换版候选 / 已裁定保留本地」编号集合（下载前排除用）"""
    records = api_client.fetch_all(use_cache=use_cache, progress=False)
    diff = plan(records, load_db_state())
    out = {item["no"] for item in diff.get("replacement") or []}
    if include_decided:
        out |= {item["no"] for item in diff.get("replacement_decided") or []}
    return out


def write_replacement_review(records, db_state, diff, changes=None):
    """把换版候选写成人工对账清单（`config.REPLACEMENT_REVIEW`，JSON）

    人工确认方式：拿本清单与**实体出版的诗歌本**逐首比对，确认后按需手工改库
    （或把该编号从清单里删除并跑一次 `sync.run(apply=True)`）。
    """
    import time as _time

    from . import naming
    from .config import REPLACEMENT_REVIEW

    by_no = {str(r.get("no") or ""): r for r in records or []}
    items = []
    for item in diff.get("replacement") or []:
        no = item["no"]
        rec = by_no.get(no) or {}
        state = db_state.get(no) or {}
        exp = api_client.to_db_record(rec) if rec else {}
        verses = exp.get("verses") or [""]
        api_audio = []
        for a in (rec.get("audio_files") or []):
            cat = a.get("audio_category") or {}
            cname = (cat.get("name") if isinstance(cat, dict) else None) or "?"
            if a.get("file_url"):
                api_audio.append(naming.audio_version_name(cname))
        items.append({
            "no": no,
            "reasons": item.get("replacement") or [],
            "db": {
                "title": state.get("title"),
                "updated_at": state.get("updated_at"),
                "verse_count": state.get("verse_count"),
                "has_chorus": state.get("has_chorus"),
                "verse_1": state.get("verse_1"),
                "audio": state.get("audio"),
            },
            "api": {
                "title": exp.get("title"),
                "lyricist": exp.get("lyricist"),
                "composer": exp.get("composer"),
                "source_info": exp.get("source_info"),
                "verse_count": exp.get("verse_count"),
                "verse_1": verses[0] if verses else "",
                "chorus": exp.get("chorus"),
                "updated_at": rec.get("updated_at"),
                "audio": api_audio,
            },
            "url_changes": [c for c in (changes or []) if c.get("no") == no],
        })
    decisions = load_replacement_decisions()
    decided = []
    for item in diff.get("replacement_decided") or []:
        no = item["no"]
        rec = by_no.get(no) or {}
        state = db_state.get(no) or {}
        exp = api_client.to_db_record(rec) if rec else {}
        decided.append({
            "no": no,
            "reasons": item.get("replacement") or [],
            "decision": "keep_local",
            "decision_info": decisions.get(str(no)),
            "db_title": state.get("title"),
            "api_title": exp.get("title"),
            "api_updated_at": rec.get("updated_at"),
        })
    payload = {"generated_at": _time.strftime("%Y-%m-%d %H:%M:%S"),
               "note": "换版（官网整首替换/改标题）须人工对账实体书籍后再决定是否落库；"
                       "本清单仅报告，不自动改库、不自动下载。"
                       "已裁定的（keep_local，见 replacement_decisions.json）列在 decided 里，"
                       "不再计入 items。",
               "count": len(items), "items": items,
               "decided_count": len(decided), "decided": decided}
    os.makedirs(os.path.dirname(REPLACEMENT_REVIEW), exist_ok=True)
    with open(REPLACEMENT_REVIEW, "w", encoding="utf-8") as f:
        json.dump(payload, f, ensure_ascii=False, indent=2)
    if items or decided:
        print(f"📝 换版对账清单已写出：{REPLACEMENT_REVIEW}"
              f"（待定 {len(items)} 首 / 已裁定保留本地 {len(decided)} 首）")
    return payload


def run(apply=False, use_cache=None):
    """增量同步入口

    Args:
        apply: False 仅报表；True 落库（新增/变更 + 重建 hymn_category）
    Returns:
        {"plan": ..., "pending": [...], "updated": n}
    """
    from .db import rebuild_hymn_category, save_to_db

    records = api_client.fetch_all(use_cache=use_cache)
    db_state = load_db_state()
    result = report(records, db_state)
    diff = result["plan"]
    write_replacement_review(records, db_state, diff, result.get("url_changes"))

    if not apply:
        print("\n  ℹ️ 当前为「仅报表」模式（未落库）；确认无误后再落库（run(apply=True)）。")
        result["updated"] = 0
        return result

    todo = set(diff["new"]) | {item["no"] for item in diff["changed"]}
    updated = 0
    for rec in records:
        no = str(rec.get("no") or "")
        if no not in todo:
            continue
        problems = api_client.validate_record(rec)
        if problems:
            print(f"  ⚠️ #{no} 字段异常 {problems}，跳过")
            continue
        save_to_db(api_client.to_db_record(rec))
        updated += 1
    print(f"\n💾 增量落库完成：更新 {updated} 首"
          f"（新增 {len(diff['new'])} / 变更 {len(diff['changed'])}）")
    if diff.get("replacement"):
        print(f"   ⏭️ 换版 {len(diff['replacement'])} 首未落库（待人工对账）："
              f"{[i['no'] for i in diff['replacement']]}")

    rebuild_hymn_category(records)
    result["updated"] = updated
    return result
