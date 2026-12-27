#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""微信合集「赞美诗（四声部）」更新检查 + 缺失音频可补性判定

用途（配合 `.clinerules` 的「微信合集更新检查」规则）：
  1. 抓公众号 TJC-zms 合集当前条目，与 `docs/knowledge/wechat_album_四声部/album_items.json` 对比
     → 新增 / 消失条目（是否有更新）；
  2. 按 `data/tjc_hymn.db` 的 `audio_versions` 算「缺失音频」（vocal 缺 `人聲版`、piano 缺 `鋼琴版`）；
  3. 对每个缺失曲目：查合集里有没有对应篇（`<编号>（四声部）` / `003` 零填充 / `274（乙）`）、
     该篇有没有可用的「演唱」（vocal）或「伴奏」（piano）音频 → 判定能否补全；
  4. `--apply`：把可补的音频下载入库（`wechat_album_fetch.py download` 同逻辑：落盘 + checksums.json），
     并在专辑有新增条目时刷新存档（album_items.json / .csv）。

用法：
    python tools/check_wechat_album_updates.py                 # 只检测（不改任何文件）
    python tools/check_wechat_album_updates.py --apply         # 检测 + 下载可补 + 刷新存档
    python tools/check_wechat_album_updates.py --refresh       # 忽略 audio/ 缓存，重抓单篇页面
    python tools/check_wechat_album_updates.py --json-out build/wechat_album_check.json

退出码：
    0 = 无更新且无可补（或 --apply 后已全部下载完成）
    2 = 有可补但未 --apply（需要走后续流程）
    1 = 出错

⚠️ `--apply` 只做「下载 + checksums」。**后面的全套同步**（DB 登记、`kAudioComplement`、打包白名单、
   单测、文档、常量与自检口径、重建数据包、重建双端安装包）仍须按 `.clinerules` 的清单人工/AI 完成。
"""

import argparse
import csv
import datetime
import json
import os
import sqlite3
import sys
from types import SimpleNamespace

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import wechat_album_fetch as w  # noqa: E402

# 变体 → 期望版本（DB 键）/ 页面音频名关键词 / 中文标签
EXPECT_VERSION = {'vocal': '人聲版', 'piano': '鋼琴版'}
PICK_KEYWORD = {'vocal': '演唱', 'piano': '伴奏'}
LABEL = {'vocal': '人声版', 'piano': '钢琴版'}
ARCHIVE_TITLE_FMT = '%s（四声部）'


def log(msg):
    print(msg)
    sys.stdout.flush()


# ---------------------------------------------------------------- DB / 缺口


def load_audio_paths(db_path):
    """[(hymn_number, title, {version: 相对路径})]，按 id 排序。"""
    con = sqlite3.connect(db_path)
    try:
        rows = con.execute(
            'SELECT hymn_number, title, audio_versions FROM tjc_hymn ORDER BY id').fetchall()
    finally:
        con.close()
    out = []
    for num, title, raw in rows:
        try:
            versions = json.loads(raw or '{}') or {}
        except ValueError:
            versions = {}
        out.append((str(num), title, {str(k): str(v) for k, v in versions.items()}))
    return out


def _exists(rel):
    return os.path.isfile(os.path.join('data', rel.replace('/', os.sep)))


def missing_by_variant(rows):
    """{variant: [(num, title)]} —— 期望版本没有真实文件的曲目。"""
    result = {}
    for variant, expect in EXPECT_VERSION.items():
        miss = []
        for num, title, versions in rows:
            rel = versions.get(expect)
            if rel and _exists(rel):
                continue
            miss.append((num, title))
        result[variant] = miss
    return result


# ---------------------------------------------------------------- 存档


def read_archive(out_dir):
    path = os.path.join(out_dir, 'album_items.json')
    if not os.path.isfile(path):
        return []
    try:
        with open(path, encoding='utf-8') as fh:
            return json.load(fh).get('items') or []
    except (OSError, ValueError):
        return []


def write_archive(out_dir, base_info, items):
    """刷新 album_items.json / .csv（与 wechat_album_fetch.py list 同格式）。"""
    os.makedirs(out_dir, exist_ok=True)
    payload = {
        'source': {
            'album_title': base_info.get('title'),
            'nickname': base_info.get('nickname'),
            'username': base_info.get('username'),
            'article_count': base_info.get('article_count'),
            'read_count': base_info.get('read_count'),
            'biz': w.BIZ,
            'album_id': w.ALBUM_ID,
        },
        'fetched_at': datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
        'item_count': len(items),
        'items': [
            {'title': it.get('title'), 'msgid': it.get('msgid'),
             'itemidx': it.get('itemidx'), 'create_time': it.get('create_time'),
             'listen_id': it.get('listen_id'), 'url': it.get('url')}
            for it in items
        ],
    }
    json_path = os.path.join(out_dir, 'album_items.json')
    with open(json_path, 'w', encoding='utf-8') as fh:
        json.dump(payload, fh, ensure_ascii=False, indent=2)
    csv_path = os.path.join(out_dir, 'album_items.csv')
    with open(csv_path, 'w', encoding='utf-8-sig', newline='') as fh:
        wr = csv.writer(fh)
        wr.writerow(['序号', '标题', '发布时间', 'msgid', 'itemidx', 'listen_id', '链接'])
        for i, it in enumerate(items, 1):
            ts = it.get('create_time')
            try:
                dt = datetime.datetime.fromtimestamp(int(ts)).strftime('%Y-%m-%d %H:%M:%S')
            except (TypeError, ValueError):
                dt = ''
            wr.writerow([i, it.get('title'), dt, it.get('msgid'), it.get('itemidx'),
                         it.get('listen_id'), it.get('url')])
    return json_path


# ---------------------------------------------------------------- 可补性


def cached_audio(out_dir, num):
    path = os.path.join(out_dir, 'audio', '%s.json' % num)
    if not os.path.isfile(path):
        return None
    try:
        with open(path, encoding='utf-8') as fh:
            return json.load(fh).get('audios') or []
    except (OSError, ValueError):
        return None


def judge_missing(live_items, out_dir, missing, refresh=False):
    """返回 (fixable, blocked)。

    fixable: [(variant, num, title, hit_audio)]
    blocked: [(variant, num, title, reason)]
    """
    fixable, blocked = [], []
    for variant in ('vocal', 'piano'):
        keyword = PICK_KEYWORD[variant]
        for num, title in missing[variant]:
            item = w.find_item(live_items, num)
            if not item:
                blocked.append((variant, num, title, '合集里没有该编号（合集只到 374）'))
                continue
            audios = None if refresh else cached_audio(out_dir, num)
            if audios is None:
                try:
                    audios = w.fetch_audio_for(num, live_items, out_dir).get('audios') or []
                except Exception as exc:  # noqa: BLE001
                    blocked.append((variant, num, title, '抓取页面失败：%s' % exc))
                    continue
            hit = w.pick_sing_audio(audios, keyword)
            if hit:
                fixable.append((variant, num, title, hit))
            else:
                names = '、'.join((a.get('name') or '') for a in audios) or '（无音频）'
                blocked.append((variant, num, title,
                                '页面没有「%s」音频（现有：%s）' % (keyword, names)))
    return fixable, blocked


def apply_fixable(fixable, args):
    """按可补清单调用 wechat_album_fetch 的 download 逻辑（落盘 + checksums）。"""
    rc = 0
    for variant, num, _title, _hit in fixable:
        ns = SimpleNamespace(numbers=[num], pick=PICK_KEYWORD[variant], suffix=None,
                             dry_run=False, force=False, db=args.db, out=args.out)
        rc |= w.cmd_download(ns)
    return rc


# ---------------------------------------------------------------- main


def main():
    if hasattr(sys.stdout, 'reconfigure'):
        sys.stdout.reconfigure(encoding='utf-8')
    parser = argparse.ArgumentParser(description='微信合集更新检查 / 缺失音频可补性判定')
    parser.add_argument('--db', default=w.DEFAULT_DB)
    parser.add_argument('--out', default=w.DEFAULT_OUT)
    parser.add_argument('--apply', action='store_true',
                        help='下载可补音频并刷新存档（仍须按 .clinerules 走全套同步）')
    parser.add_argument('--refresh', action='store_true',
                        help='忽略 audio/ 缓存，重抓缺失曲目的单篇页面')
    parser.add_argument('--json-out', default=None)
    args = parser.parse_args()

    # 1) 抓当前专辑（分页）
    base_info, live = w.fetch_album_items()

    # 2) 与存档对比
    saved = read_archive(args.out)
    saved_keys = {(it.get('msgid'), it.get('itemidx')) for it in saved}
    live_keys = {(it.get('msgid'), it.get('itemidx')) for it in live}
    added = [it for it in live if (it.get('msgid'), it.get('itemidx')) not in saved_keys]
    removed = [it for it in saved if (it.get('msgid'), it.get('itemidx')) not in live_keys]

    log('')
    log('== 1) 专辑 ==')
    log('   专辑「%s」 页面声明 %s 条 ｜ 本地存档 %d 条'
        % (base_info.get('title'), base_info.get('article_count'), len(saved)))
    log('   当前抓取 %d 条 → 新增 %d / 消失 %d' % (len(live), len(added), len(removed)))
    for it in added[:30]:
        log('     + %s（msgid=%s）' % (it.get('title'), it.get('msgid')))
    for it in removed[:30]:
        log('     - %s（msgid=%s）' % (it.get('title'), it.get('msgid')))

    # 3) 缺失音频
    rows = load_audio_paths(args.db)
    missing = missing_by_variant(rows)
    log('')
    log('== 2) 缺失音频（按 data/tjc_hymn.db audio_versions 逐首查文件）==')
    for variant in ('vocal', 'piano'):
        names = '、'.join(n for n, _t in missing[variant])
        log('   %s：%d 首%s' % (LABEL[variant], len(missing[variant]),
                               ('（%s）' % names) if names else ''))

    # 4) 可补性
    fixable, blocked = judge_missing(live, args.out, missing, args.refresh)
    log('')
    log('== 3) 可补性 ==')
    for variant, num, title, hit in fixable:
        log('   [可补] %s 第 %s 首《%s》 ← 页面「%s」（%d ms）'
            % (LABEL[variant], num, title, hit.get('name'), hit.get('play_length_ms') or 0))
    for variant, num, title, why in blocked:
        log('   [不可补] %s 第 %s 首《%s》：%s' % (LABEL[variant], num, title, why))
    if not fixable and not blocked:
        log('   （无缺失，无需补全）')

    # 5) --apply
    applied = False
    if args.apply:
        if fixable:
            log('')
            log('== 4) --apply：下载可补音频 ==')
            apply_fixable(fixable, args)
            applied = True
        if added or removed:
            path = write_archive(args.out, base_info, live)
            log('')
            log('== 存档已刷新 → %s ==' % path)

    # 6) 结论
    log('')
    log('== 结论 ==')
    if fixable and not applied:
        log('   有 %d 首可补 → 加 --apply 下载，然后按 .clinerules「微信合集更新检查」走全套同步'
            % len(fixable))
    elif fixable and applied:
        log('   %d 首已下载 → 仍需按 .clinerules 完成：DB 登记 / kAudioComplement / 打包白名单 /'
            % len(fixable))
        log('   单测 / 文档 / 常量与自检口径 / 重建数据包 / 重建双端安装包')
    elif added or removed:
        log('   专辑有条目变化（+%d / -%d）但当前缺失清单无新增可补 → 建议刷新存档'
            % (len(added), len(removed)))
    else:
        log('   无更新、无可补 → 无需后续流程')

    if args.json_out:
        os.makedirs(os.path.dirname(os.path.abspath(args.json_out)), exist_ok=True)
        with open(args.json_out, 'w', encoding='utf-8') as fh:
            json.dump({
                'checked_at': datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
                'album': {'title': base_info.get('title'),
                          'live': len(live), 'saved': len(saved)},
                'added': [it.get('title') for it in added],
                'removed': [it.get('title') for it in removed],
                'missing': {k: [{'num': n, 'title': t} for n, t in v]
                            for k, v in missing.items()},
                'fixable': [
                    {'variant': v, 'num': n, 'title': t, 'audio': hit.get('name'),
                     'mediaid': hit.get('voice_encode_fileid')}
                    for v, n, t, hit in fixable],
                'blocked': [
                    {'variant': v, 'num': n, 'title': t, 'reason': r}
                    for v, n, t, r in blocked],
            }, fh, ensure_ascii=False, indent=2)
        log('   已写入 %s' % args.json_out)

    if fixable and not applied:
        return 2
    return 0


if __name__ == '__main__':
    sys.exit(main())
