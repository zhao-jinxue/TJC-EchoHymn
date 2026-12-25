#!/usr/bin/env python3
"""翻页时刻表「对齐校准」（修 2026-12-25 用户反馈：第 11 首歌词比声音晚约 3 s）。

## 背景（为什么要它）

`detect_page_marks.py` 用「前奏/末次人声 + 节间停顿」按**等分 + 停顿**建表。
当某首录音里**句间小停顿很多、或者节与节之间没有明显停顿**（连唱）时，它会挑错停顿：

- 【第 11 首 人聲版】实测：`marks=[36.7, 62.7, 89.5]`，但真实每节长度 ≈ 22.5 s，
  第 3 节（62.7→89.5）只有 6.2 s 人声（其余在等分猜的位置）→ 用户听感「晚约 3 s」。
  用**谱相似度（自相似矩阵）对齐**得到的真实节起点：33.0 / 55.6 / 89.7（第 3 节后有
  11.2 s 间奏）→ 翻页时刻 = 节末 33.0 / 55.6 / 78.5；四节的「哈利路亚」乐句分别落在
  各节起点后 13.8 / 14.4 / 13.3 / 13.1 s（结构自洽）。

## 做法（确定性信号处理，音频数据驱动）

1. 24 带对数谱（80–4000 Hz，hop 50 ms）→ 帧向量归一化 → 相似度 S = F·Fᵀ；
2. 取第 1 节开头模板（`min(16 s, 0.6·每节均长)`），在全曲滑动求平均余弦相似度；
3. 取 `页数−1` 个峰（峰间隔 ≥ 0.5·每节均长）→ 第 2..N 节的**起点**；
4. 起点前若正好有一处人声停顿（结束点距起点 ≤ 0.7 s）→ 翻页落在**停顿起点**（= 上一节唱完），
   否则翻页 = 起点（连唱）；
5. **仅改写「旧表明显有问题」的首**（三条同时满足才改）：
   - 旧表下「每节人声活跃秒数」的最小/中位 < 0.72（某节明显偏短/偏长 = 备选错位）；
   - 对齐分（相邻节逐帧相似度）≥ 旧表 + 0.02，且每个峰 cos ≥ 0.55、新表每节间距比 ≤ 1.25；
   - 新表下「每节人声活跃」的最小/中位 比旧表高 ≥ 0.05（更均匀）。
   → 写回 `conf = min(cos)`（≥0.5，App 侧 `kMarksConfMin=0.5` 门控仍有效）。

## 用法

    python tools/refine_page_marks.py                 # 干跑（只打印候选，不改库）
    python tools/refine_page_marks.py --apply         # 写入 data/tjc_hymn.db
    python tools/refine_page_marks.py --hymn 11       # 只处理指定编号（逗号分隔）
"""
import argparse
import concurrent.futures as cf
import json
import os
import sqlite3
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from detect_audio_intro import H, SR, decode, frame_feats, find_ffmpeg  # noqa: E402
import detect_page_marks as dpm  # noqa: E402

COLUMN = 'audio_marks'
WIN = 1024
HOP = 800
SUSPECT_WORST = 0.72      # 旧表每节人声活跃 最小/中位 低于它 → 可疑
IMPROVE_MIN = 0.05        # 新表均匀度至少提高这么多才改
MIN_COS = 0.55            # 模板对齐峰的最低余弦
GAP_RATIO_MAX = 1.25      # 新表相邻节间距的最大/最小
SCORE_GAIN_MIN = 0.02     # 对齐分至少提高
TEMPLATE_MAX_S = 16.0
TEMPLATE_FRAC = 0.6
GAP_TOL = 0.7             # 起点前停顿的「结束点」容差（秒）


def feats_x(x):
    """(n_frames, 24) 归一化对数谱；hop 50 ms。"""
    x = np.asarray(x, dtype=np.float32)
    hop_s = HOP / SR
    n = 1 + (len(x) - WIN) // HOP
    idx = np.arange(WIN)[None, :] + HOP * np.arange(n)[:, None]
    frames = x[idx] * np.hanning(WIN)[None, :]
    spec = np.abs(np.fft.rfft(frames, axis=1))
    freqs = np.fft.rfftfreq(WIN, 1.0 / SR)
    edges = np.geomspace(80, 4000, 25)
    F = np.stack([
        np.log1p(spec[:, (freqs >= edges[i]) & (freqs < edges[i + 1])].mean(axis=1))
        for i in range(24)], axis=1)
    F = F - F.mean(axis=1, keepdims=True)
    F = F / (np.linalg.norm(F, axis=1, keepdims=True) + 1e-6)
    return F, hop_s


def analyze_x(x):
    """与 dpm.analyze 同口径（前奏 / 末次人声 / 人声停顿），由已解码波形算。"""
    dur = len(x) / SR
    db, flat = frame_feats(x)
    floor = max(-45.0, float(np.percentile(db, 95)) - 32.0)
    act = db > floor
    fa = flat[act] if act.any() else flat
    p50, p90 = float(np.percentile(fa, 50)), float(np.percentile(fa, 90))
    thr = min(dpm.THRESH, max(0.02, (p50 * p90) ** 0.5))
    vocal = (flat > thr) & act
    FPS = SR / H
    k = round(0.6 * FPS)
    dens = np.convolve(vocal.astype(np.float32), np.ones(k, np.float32) / k, mode='valid')
    intro = 0.0
    for i in range(len(dens)):
        if dens[i] >= 0.5:
            j = min(len(dens) - 1, i + round(1.0 * FPS))
            if dens[j] >= 0.45:
                intro = (i + k / 2) / FPS
                break
    k2 = round(0.5 * FPS)
    tail = 0.0
    for i in range(len(vocal) - k2, -1, -1):
        if vocal[i:i + k2].mean() >= 0.3:
            tail = (i + k2) / FPS
            break
    drops = []
    if tail > intro:
        k3 = round(0.3 * FPS)
        d3 = np.convolve(vocal.astype(np.float32), np.ones(k3, np.float32) / k3, mode='same')
        i, hi = int(intro * FPS), min(len(d3), int(tail * FPS))
        while i < hi:
            if d3[i] < 0.4:
                j = i
                while j < hi and d3[j] < 0.4:
                    j += 1
                if (j - i) / FPS >= dpm.DROPOUT_MIN:
                    drops.append((i / FPS, j / FPS))
                i = j
            else:
                i += 1
    return dict(intro=intro, tail=tail, dropouts=drops, dur=dur, vocal=vocal)


def align_starts(F, hop_s, pages, intro, tail):
    """模板对齐找「第 2..N 节起点」：返回 [(start_s, cos), ...]（按时间升序）。"""
    n = len(F)

    def fr(t):
        return max(0, min(n - 1, int(round(t / hop_s))))

    T_est = max(1.0, tail - intro) / pages
    L = fr(min(TEMPLATE_MAX_S, max(4.0, TEMPLATE_FRAC * T_est)))
    i0 = fr(intro)
    if i0 + L >= n:
        return []
    tpl = F[i0:i0 + L]
    lo, hi = fr(intro + 0.55 * T_est), n - L
    if hi <= lo:
        return []
    scores = np.empty(hi - lo, dtype=np.float32)
    for k, s in enumerate(range(lo, hi)):
        scores[k] = float((tpl * F[s:s + L]).sum(axis=1).mean())
    order = np.argsort(-scores)
    min_gap = fr(0.5 * T_est)
    picks = []
    for idx in order:
        s = lo + int(idx)
        if all(abs(s - p[0]) > min_gap for p in picks):
            picks.append((s, float(scores[idx])))
        if len(picks) >= pages - 1:
            break
    return sorted((p[0] * hop_s, p[1]) for p in picks)


def marks_from_starts(starts, dropouts, intro, tail):
    """节起点 → 翻页时刻：起点前有停顿则翻页落在停顿起点（上一节唱完），否则落在起点。"""
    out = []
    for (s, _c) in starts:
        flip = s
        best = None
        for (g0, g1) in dropouts:
            if abs(g1 - s) <= GAP_TOL and (best is None or g0 > best):
                best = g0
        if best is not None and best < s:
            flip = best
        out.append(round(flip, 1))
    return out


def eval_marks(F, hop_s, ts):
    """相邻节逐帧相似度均值（越高说明分节越准）。ts = [intro, b1.., tail]。"""
    n = len(F)

    def fr(t):
        return max(0, min(n - 1, int(round(t / hop_s))))

    segs = list(zip(ts[:-1], ts[1:]))
    vals = []
    for i in range(len(segs) - 1):
        a0, a1 = segs[i]
        b0, b1 = segs[i + 1]
        L = fr(min(a1 - a0, b1 - b0))
        i0, j0 = fr(a0), fr(b0)
        if L <= 2 or j0 + L >= n:
            continue
        vals.append(float((F[i0:i0 + L] * F[j0:j0 + L]).sum(axis=1).mean()))
    return float(np.mean(vals)) if vals else float('nan')


def active_seconds(vocal, t0, t1):
    FPS = SR / H
    a, b = max(0, int(t0 * FPS)), min(len(vocal), int(t1 * FPS))
    if b <= a:
        return 0.0
    return float(vocal[a:b].sum()) / FPS


def per_verse_active(vocal, intro, marks, tail):
    ts = [intro] + list(marks) + [tail]
    return [round(active_seconds(vocal, ts[i], ts[i + 1]), 1) for i in range(len(ts) - 1)]


def worst_ratio(per):
    med = float(np.median(per))
    return (min(per) / med) if med > 0 else 0.0


def evaluate(item):
    """单个音频：返回候选记录（不合格返回 None）。item = (num, ver, path, pages, old_marks, ffmpeg)"""
    num, ver, full, pages, old_marks, ffmpeg = item
    try:
        if pages <= 1 or not old_marks or len(old_marks) != pages - 1:
            return None
        x = np.asarray(decode(full, ffmpeg), dtype=np.float32)
        a = analyze_x(x)
        intro, tail, vocal = a['intro'], a['tail'], a['vocal']
        if tail <= intro:
            return None
        old_per = per_verse_active(vocal, intro, old_marks, tail)
        old_worst = worst_ratio(old_per)
        if old_worst >= SUSPECT_WORST:
            return None
        F, hop_s = feats_x(x)
        starts = align_starts(F, hop_s, pages, intro, tail)
        if len(starts) != pages - 1:
            return None
        cos = [round(c, 3) for (_s, c) in starts]
        if min(cos) < MIN_COS:
            return None
        new_marks = marks_from_starts(starts, a['dropouts'], intro, tail)
        gaps = [round(new_marks[0] - intro, 1)] + \
               [round(new_marks[i] - new_marks[i - 1], 1) for i in range(1, len(new_marks))]
        if min(gaps) <= 0 or max(gaps) / min(gaps) > GAP_RATIO_MAX:
            return None
        old_score = eval_marks(F, hop_s, [intro] + list(old_marks) + [tail])
        new_score = eval_marks(F, hop_s, [intro] + list(new_marks) + [tail])
        if not (new_score >= old_score + SCORE_GAIN_MIN):
            return None
        new_per = per_verse_active(vocal, intro, new_marks, tail)
        new_worst = worst_ratio(new_per)
        if not (new_worst >= old_worst + IMPROVE_MIN):
            return None
        return dict(num=num, ver=ver, pages=pages, old=list(old_marks), new=new_marks,
                    old_per=old_per, new_per=new_per,
                    old_worst=round(old_worst, 2), new_worst=round(new_worst, 2),
                    cos=cos, old_score=round(old_score, 3), new_score=round(new_score, 3),
                    conf=round(min(cos), 2))
    except Exception as e:  # noqa: BLE001
        print('  !! 处理失败 %s %s: %s' % (num, ver, e))
        return None


def write_db(db_path, fixes):
    con = sqlite3.connect(db_path)
    n = 0
    for r in fixes:
        row = con.execute('select %s from tjc_hymn where hymn_number=?' % COLUMN, (r['num'],)).fetchone()
        if row is None:
            continue
        try:
            obj = json.loads(row[0]) if row[0] else {}
        except Exception:  # noqa: BLE001
            obj = {}
        obj[r['ver']] = {'marks': r['new'], 'conf': r['conf']}
        con.execute('update tjc_hymn set %s=? where hymn_number=?' % COLUMN,
                    (json.dumps(obj, ensure_ascii=False), r['num']))
        n += 1
    con.commit()
    con.close()
    return n


def main():
    ap = argparse.ArgumentParser(description='翻页时刻表对齐校准（只改明显有问题的首）')
    ap.add_argument('--db', default=r'data\tjc_hymn.db')
    ap.add_argument('--data-root', default='data')
    ap.add_argument('--ffmpeg', default=None)
    ap.add_argument('--hymn', default='', help='只处理指定编号（逗号分隔）')
    ap.add_argument('--apply', action='store_true', help='写入 DB（缺省干跑）')
    args = ap.parse_args()

    ffmpeg = find_ffmpeg(args.ffmpeg)
    con = sqlite3.connect(args.db)
    rows = con.execute('select hymn_number, %s from tjc_hymn order by id' % COLUMN).fetchall()
    con.close()
    old_map = {}
    for num, am in rows:
        if not am:
            continue
        try:
            obj = json.loads(am)
        except Exception:  # noqa: BLE001
            continue
        for ver, v in obj.items():
            if isinstance(v, dict) and v.get('marks'):
                old_map[(num, ver)] = v['marks']
            elif isinstance(v, list) and v:
                old_map[(num, ver)] = v
    targets = dpm.iter_targets_with_pages(args.db, args.data_root)
    only = set(x.strip() for x in args.hymn.split(',') if x.strip())
    items = [(n, v, f, p, old_map[(n, v)], ffmpeg) for (n, v, f, p) in targets
             if (n, v) in old_map and (not only or n in only)]
    print('目标 %d 个（--hymn %s）' % (len(items), args.hymn or '（全部）'), flush=True)
    fixes = []
    with cf.ProcessPoolExecutor(max_workers=8) as ex:
        for r in ex.map(evaluate, items, chunksize=4):
            if r:
                fixes.append(r)
    fixes.sort(key=lambda r: (r['num'], r['ver']))
    print('\n候选（旧表可疑 且 对齐+均匀度均改善）：%d' % len(fixes))
    for r in fixes:
        print('  第 %s 首 %s' % (r['num'], r['ver']))
        print('    旧 marks=%s 每节人声=%s worst=%.2f' % (r['old'], r['old_per'], r['old_worst']))
        print('    新 marks=%s 每节人声=%s worst=%.2f cos=%s score %.2f->%.2f conf=%.2f' % (
            r['new'], r['new_per'], r['new_worst'], r['cos'],
            r['old_score'], r['new_score'], r['conf']))
    if args.apply and fixes:
        n = write_db(args.db, fixes)
        print('\n已写入 %s：%d 条 audio_marks 更新' % (args.db, n))
        print('⚠️ 记得同步 assetVersion（hymn_app/lib/services/db_bootstrap.dart）与 DB 资产副本')
    elif fixes:
        print('\n（干跑：未改库；加 --apply 写入）')


if __name__ == '__main__':
    main()

