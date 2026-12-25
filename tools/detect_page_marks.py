#!/usr/bin/env python3
"""人声音频「翻页时刻表」检测（逐节边界 → 每节的翻页时刻）。

## 为什么（2026-12-24 用户反馈，v2.0.6 之后）

歌词自动翻页 = `(总时长 − 前奏) ÷ 页数` 等分。实测发现**每一页都晚 ~1.5 s**：
等分的分母里混进了**尾奏**（实测 2.7~3.4 s）与**节间停顿**（≈0.5~0.9 s/处）——
```
偏差 = [(页数−1)×节间停顿 I + 尾奏 O] ÷ 页数
```
第 9/10/11/12/13 首代进去 = 1.36~1.55 s，与用户听到的「≈1.5 s」一致（9/10 无前奏，
本次改动只让它们晚了 0.2~0.4 s，其余是**改动前就有**的固有偏差）。

## 做法（确定性信号处理，不用语音识别）

同一套 1–4 kHz 谱平坦度判据（见 `detect_audio_intro.py`）已能可靠给出两个端点：
- **前奏** `intro`（首次出现人声的时刻）；
- **末次人声** `vocal_end`（最后一次人声结束 → 尾奏起点）。

在这两端之间再找**节间停顿**（人声密度显著下落的空档）：
- 若在「等分预期的节界 ±0.35·每节时长」内找到一个空档 → 记为该节的停顿长度 `I_k`；
- 找不到 → `I_k = 0`（该处无停顿）。
最后解方程（每节真实唱长 S 相同）：
```
S = (vocal_end − intro − ΣI_k) ÷ 页数
mark_k = intro + k·S + Σ_{j<k} I_j      (k = 1..页数−1)
```
`mark_k` = 第 k 节唱完、该翻到第 k+1 页的时刻（末尾再加 `TAIL_PAD` 让最后一个音收尾）。

**停顿匹配**：取「**起点离预期节界最近**」的空档（不是「窗口内最长」——那会偏向长间奏、
大量顶到 2 s 上限变成猜的）。
**置信度 `conf`**：每处节界按停顿来源打分 —— 实测停顿 1.0 / 无停顿（= 该处用等分）0.6 /
顶到 2 s 上限（= 假设值）0.2，取平均；**< `CONF_MIN`(0.5) 的时刻表 App 不使用**（退回等分）。

## 结果

写 `data/tjc_hymn.db` 的 `tjc_hymn.audio_marks`
（JSON `{版本: {"marks": [秒, …], "conf": 0.83}}`，`marks` 长度 = 页数−1）。
**钢琴版不参与**；某首检不出（如整首纯乐器）→ 该版本不写 → App 退回等分公式。

## 用法

    python tools/detect_page_marks.py measure --report _shots/audio_marks.json
    python tools/detect_page_marks.py apply   --report _shots/audio_marks.json
"""
import argparse
import concurrent.futures as cf
import json
import os
import sqlite3
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from detect_audio_intro import (THRESH, H, SR, decode, frame_feats,  # noqa: E402
                                find_ffmpeg)

COLUMN = 'audio_marks'
PIANO_VERSION = '鋼琴版'
TAIL_PAD = 0.25          # 末尾留 0.25 s 让最后一个音唱完再翻页
DROPOUT_MIN = 0.30       # 节间停顿最短 0.30 s
DROPOUT_CAP = 2.0        # 节间停顿最长按 2.0 s 计
CONF_MIN = 0.5           # 置信度门槛（App 侧同值：低于它就不用时刻表、退回「扣前奏等分」）
FPS = SR / H


def analyze(path, ffmpeg):
    """返回 dict(intro, tail, dropouts[(t0,t1)], dur)。"""
    x = decode(path, ffmpeg)
    dur = len(x) / SR
    db, flat = frame_feats(x)
    floor = max(-45.0, float(np.percentile(db, 95)) - 32.0)
    act = db > floor
    fa = flat[act] if act.any() else flat
    p50, p90 = float(np.percentile(fa, 50)), float(np.percentile(fa, 90))
    thr = min(THRESH, max(0.02, (p50 * p90) ** 0.5))
    vocal = (flat > thr) & act

    # 前奏（与 detect_audio_intro 同口径）
    k = round(0.6 * FPS)
    dens = np.convolve(vocal.astype(np.float32), np.ones(k, np.float32) / k,
                       mode='valid')
    intro = 0.0
    for i in range(len(dens)):
        if dens[i] >= 0.5:
            j = min(len(dens) - 1, i + round(1.0 * FPS))
            if dens[j] >= 0.45:
                intro = (i + k / 2) / FPS
                break

    # 末次人声（倒序：连续 0.5 s 密度 ≥0.3 的最晚位置）
    k2 = round(0.5 * FPS)
    tail = 0.0
    for i in range(len(vocal) - k2, -1, -1):
        if vocal[i:i + k2].mean() >= 0.3:
            tail = (i + k2) / FPS
            break
    if tail <= intro:
        return dict(intro=intro, tail=intro, dropouts=[], dur=dur)

    # 节间停顿：0.3 s 滑窗密度 < 0.4 且连续 ≥ DROPOUT_MIN
    k3 = round(0.3 * FPS)
    d3 = np.convolve(vocal.astype(np.float32), np.ones(k3, np.float32) / k3,
                     mode='same')
    drops, i = [], int(intro * FPS)
    hi = min(len(d3), int(tail * FPS))
    while i < hi:
        if d3[i] < 0.4:
            j = i
            while j < hi and d3[j] < 0.4:
                j += 1
            if (j - i) / FPS >= DROPOUT_MIN:
                drops.append((i / FPS, j / FPS))
            i = j
        else:
            i += 1
    return dict(intro=intro, tail=tail, dropouts=drops, dur=dur)


def build_marks(a, pages):
    """由 (intro, tail, dropouts) 与页数生成 `pages-1` 个翻页时刻 + 置信度。

    **匹配规则**：每处节界的停顿取「**起点离预期节界最近**」的空档（旧版取「窗口内最长」——
    会偏向长间奏、大量顶到 2 s 上限变成"猜的"）。取起点是因为「一节的结束」= 停顿的起点。
    """
    intro, tail = a['intro'], a['tail']
    span = tail - intro
    if pages <= 1 or span <= 0:
        return [], dict(refined=False, I=[], conf=0.0)
    S0 = span / pages
    Is = []
    for k in range(1, pages):
        target = intro + k * S0
        pick, best_d = 0.0, 1e9
        for (g0, g1) in a['dropouts']:
            d = abs(g0 - target)
            if d <= 0.35 * S0 and d < best_d:
                best_d, pick = d, min(DROPOUT_CAP, g1 - g0)
        Is.append(pick)
    # 总和不超过唱段的 20%（避免个别长间奏误判把整张表拉飞）
    cap_sum = 0.2 * span
    if sum(Is) > cap_sum and sum(Is) > 0:
        scale = cap_sum / sum(Is)
        Is = [v * scale for v in Is]
    S = (span - sum(Is)) / pages
    if S <= 0:
        Is = [0.0] * (pages - 1)
        S = span / pages
    marks, acc = [], 0.0
    for k in range(pages - 1):
        marks.append(round(intro + (k + 1) * S + acc + TAIL_PAD, 1))
        acc += Is[k]
    ok = all(marks[i] < marks[i + 1] for i in range(len(marks) - 1))
    ok = ok and all(intro < m < tail for m in marks)
    if len(marks) > 1:
        ok = ok and all(marks[i + 1] - marks[i] >= 0.5 * S
                        for i in range(len(marks) - 1))
    if not ok:
        return [], dict(refined=False, I=[], conf=0.0)
    # 置信度：有实测停顿=1.0；无停顿（=按等分，靠谱但不精修）=0.6；顶到上限（=假设值）=0.2
    bc = []
    for v in Is:
        if v >= DROPOUT_CAP - 1e-6:
            bc.append(0.2)
        elif v > 1e-9:
            bc.append(1.0)
        else:
            bc.append(0.6)
    conf = round(sum(bc) / len(bc), 2)
    return marks, dict(refined=any(v > 0 for v in Is),
                       I=[round(v, 2) for v in Is], S=round(S, 2), conf=conf)



VERSE_COLS = ['verse_%d' % i for i in range(1, 11)]


def iter_targets_with_pages(db_path, data_root):
    """(编号, 版本, 绝对路径, 页数) —— 非钢琴版音频；页数 = 非空正歌节数（与 lyricPages 同口径）。"""
    con = sqlite3.connect(db_path)
    rows = con.execute(
        'select hymn_number, verse_count, ' + ', '.join(VERSE_COLS) +
        ', audio_versions from tjc_hymn order by id').fetchall()
    con.close()
    out = []
    for row in rows:
        num, vc = row[0], row[1]
        verses = [v for v in row[2:12] if (v or '').strip()]
        pages = len(verses) or int(vc or 0) or 1
        av = json.loads(row[12]) if row[12] else {}
        for ver, rel in av.items():
            if ver == PIANO_VERSION:
                continue
            full = os.path.join(data_root, rel.replace('/', os.sep))
            if os.path.exists(full):
                out.append((num, ver, full, pages))
    return out


def cmd_measure(args, ffmpeg):
    targets = iter_targets_with_pages(args.db, args.data_root)
    if args.hymn:
        want = set(args.hymn.split(','))
        targets = [t for t in targets if t[0] in want]
    print('待测音频: %d 个' % len(targets), flush=True)
    report, diag, fails = {}, {}, []

    def work(t):
        num, ver, full, pages = t
        try:
            a = analyze(full, ffmpeg)
            marks, d = build_marks(a, pages)
            return num, ver, pages, a, marks, d, None
        except Exception as e:  # noqa: BLE001
            return num, ver, pages, None, [], {}, str(e)

    done = 0
    with cf.ThreadPoolExecutor(max_workers=args.workers) as pool:
        for num, ver, pages, a, marks, d, err in pool.map(work, targets):
            done += 1
            if err:
                fails.append((num, ver, err))
            else:
                if marks:
                    report.setdefault(num, {})[ver] = {
                        'marks': marks, 'conf': d.get('conf', 0.0)}
                diag['%s|%s' % (num, ver)] = {
                    'pages': pages, 'intro': round(a['intro'], 1),
                    'vocal_end': round(a['tail'], 1), 'dur': round(a['dur'], 1),
                    'marks': marks, **d}
            if done % 50 == 0 or done == len(targets):
                print('  %d/%d' % (done, len(targets)), flush=True)
    os.makedirs(os.path.dirname(args.report) or '.', exist_ok=True)
    with open(args.report, 'w', encoding='utf-8') as f:
        json.dump(report, f, ensure_ascii=False, indent=1, sort_keys=True)
    with open(args.report.replace('.json', '_diag.json'), 'w', encoding='utf-8') as f:
        json.dump(diag, f, ensure_ascii=False, indent=1, sort_keys=True)
    n_ok = sum(len(v) for v in report.values())
    n_ref = sum(1 for v in diag.values() if v.get('refined'))
    n_conf = sum(1 for d in diag.values() if d.get('conf', 0) >= CONF_MIN)
    print('已写报告: %s（%d 首 / %d 个音频；带停顿精修 %d 个；置信度 ≥%.1f 的 %d 个）'
          % (args.report, len(report), n_ok, n_ref, CONF_MIN, n_conf))
    if fails:
        print('失败 %d 个：' % len(fails))
        for num, ver, err in fails[:20]:
            print('  %s %s: %s' % (num, ver, err))


def cmd_apply(args, _ffmpeg):
    with open(args.report, encoding='utf-8') as f:
        report = json.load(f)
    con = sqlite3.connect(args.db)
    cols = [r[1] for r in con.execute('PRAGMA table_info(tjc_hymn)')]
    if COLUMN not in cols:
        con.execute('ALTER TABLE tjc_hymn ADD COLUMN %s TEXT' % COLUMN)
        print('已新增列 tjc_hymn.%s' % COLUMN)
    rows = con.execute(
        'select id, hymn_number, audio_versions from tjc_hymn').fetchall()
    for rid, num, av in rows:
        versions = json.loads(av) if av else {}
        src = report.get(num) or {}
        out = {v: src[v] for v in versions
               if v != PIANO_VERSION and v in src and src[v]}
        con.execute('UPDATE tjc_hymn SET %s=? WHERE id=?' % COLUMN,
                    (json.dumps(out, ensure_ascii=False), rid))
    con.commit()
    con.close()
    print('已写入 %d 首的 %s（源报告 %d 首）' % (len(rows), COLUMN, len(report)))


def cmd_debug(args, ffmpeg):
    for t in iter_targets_with_pages(args.db, args.data_root):
        num, ver, full, pages = t
        if args.hymn and num not in set(args.hymn.split(',')):
            continue
        a = analyze(full, ffmpeg)
        marks, d = build_marks(a, pages)
        print('\n第 %s 首 %s 页数=%d 前奏=%.1f 末次人声=%.1f'
              % (num, ver, pages, a['intro'], a['tail']))
        print('  空档: %s' % [(round(x, 1), round(y, 1)) for x, y in a['dropouts']][:12])
        print('  停顿 I=%s S=%s conf=%s → marks=%s'
              % (d.get('I'), d.get('S'), d.get('conf'), marks))


def main():
    ap = argparse.ArgumentParser(description='人声音频翻页时刻表检测')
    ap.add_argument('--db', default=r'data\tjc_hymn.db')
    ap.add_argument('--data-root', default='data')
    ap.add_argument('--ffmpeg', default=None)
    sub = ap.add_subparsers(dest='cmd', required=True)
    p1 = sub.add_parser('measure')
    p1.add_argument('--report', default=r'_shots\audio_marks.json')
    p1.add_argument('--workers', type=int, default=8)
    p1.add_argument('--hymn', default='')
    p2 = sub.add_parser('apply')
    p2.add_argument('--report', default=r'_shots\audio_marks.json')
    p3 = sub.add_parser('debug')
    p3.add_argument('--hymn', default='')
    args = ap.parse_args()
    ffmpeg = find_ffmpeg(args.ffmpeg)
    if args.cmd == 'measure':
        cmd_measure(args, ffmpeg)
    elif args.cmd == 'apply':
        cmd_apply(args, ffmpeg)
    else:
        cmd_debug(args, ffmpeg)


if __name__ == '__main__':
    sys.exit(main())