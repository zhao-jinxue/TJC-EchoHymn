#!/usr/bin/env python3
"""人声音频「前奏长度」检测（纯 numpy + ffmpeg 解码，无第三方模型依赖）。

## 背景（2026-12-23 用户反馈）

歌词「自动翻页」原算法 = 总时长 ÷ 页数等分（`autoPageIndexFor`）。**有人声版音频带前奏**
（前奏只有乐器、没有人声，例如第 11 首前奏 10.5 s）→ 等分推算把前奏算进第一节的时间，
**第一节会提前翻页**。修法：先扣掉前奏，再用「(总时长 − 前奏) ÷ 页数」得到每节真实时长。

## 判据（为什么能区分「乐器」与「人声」）

实测全库音频（−15 LUFS 归一化后）在 **1–4 kHz 频段的谱平坦度**上呈**双峰分布**：

  | 内容 | 谱平坦度（1–4 kHz） | 原因 |
  | --- | --- | --- |
  | 乐器（钢琴 / 风琴 / 合成器伴奏） | **0.002 ~ 0.03** | 谐波结构干净、窄带 |
  | 人声（独唱 / 合唱 / 分部） | **0.05 ~ 0.35** | 共振峰 + 辅音/气声 → 宽带噪声成分 |

阈值取 `0.05`（双峰之间的谷底）即可把「只有乐器的前奏帧」与「有人的帧」分开；
再要求**连续 1.0 s 内人声帧占比 ≥ 45%**（滑窗 0.6 s 密度 ≥ 0.5 起算）才算「人声进入」，
避免伴奏里偶尔的擦弦/气口被误判。

**按文件自适应**（`clip(√(p50·p90), 0.02, 0.05)`）：多数录音取到上限 0.05（= 固定阈值，
结果不变）；人声混得较柔 / 风琴偏重的录音（实测约 48 个，p50≈0.02、p90≈0.08）阈值降到
0.035~0.04，避免把「其实已在唱」判成纯乐器而高估前奏（实测仅这 10 个结果有 0.1~5.3 s 的
缩短，其余 640 个零变化）。

- 起始点取「人声密度首次跨过 0.5 的滑窗中心」= 第一句起唱的时刻；
- 检不到人声（整首都是乐器，如分部版缺人声）→ 记 `0.0`；
- 静音帧（底噪）谱平坦度接近 1.0，必须先按 RMS 阈值（`max(-45 dB, p95 − 32 dB)`）排除。

## 结果

- `measure`：只量测、写报告 `_shots/audio_intro.json`（`{编号: {版本: 秒}}`）；
- `apply`：把报告写入 `data/tjc_hymn.db` 的 `tjc_hymn.audio_intros`（JSON，与
  `audio_durations` 同构：`{版本: 秒}`）；**钢琴版（`鋼琴版`）不参与**（纯乐器，无「前奏」语义）。

## 用法

    python tools/detect_audio_intro.py measure [--workers 8] [--hymn 11]
    python tools/detect_audio_intro.py apply --report _shots/audio_intro.json
    python tools/detect_audio_intro.py debug "data/Hymn_Downloads/011_.../11_人聲版.mp3"
"""
import argparse
import concurrent.futures as cf
import json
import os
import shutil
import sqlite3
import subprocess
import sys

import numpy as np

SR = 16000          # 解码采样率（只看 1–4 kHz 频谱，16 kHz 足够）
W, H = 1024, 320    # 帧长 64 ms / 帧移 20 ms
THRESH = 0.05       # 谱平坦度阈值（双峰谷底）
WIN_S = 0.6         # 人声密度滑窗（秒）
NEED_S = 1.0        # 人声需持续（秒）
PIANO_VERSION = '鋼琴版'   # 纯乐器版本，不检测
COLUMN = 'audio_intros'


def find_ffmpeg(explicit):
    if explicit and os.path.isfile(explicit):
        return explicit
    for cand in (r'_shots\ffmpeg\ffmpeg.exe', r'_shots/ffmpeg/ffmpeg.exe', 'ffmpeg'):
        if os.path.isfile(cand) or shutil.which(cand):
            return cand
    raise SystemExit('找不到 ffmpeg（用 --ffmpeg 指定）')


def decode(path, ffmpeg):
    cmd = [ffmpeg, '-hide_banner', '-nostats', '-v', 'error', '-i', path,
           '-ac', '1', '-ar', str(SR), '-f', 's16le', '-']
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0


def frame_feats(x):
    """返回 (rms_db, flat_1k_4k) —— 每帧一项。"""
    if len(x) < W:
        # 极短音频（< 64 ms，脏数据 / 截断文件）：补零到一帧，避免切片越界
        x = np.pad(x, (0, W - len(x)))
    n = 1 + max(0, (len(x) - W) // H)
    idx = np.arange(W)[None, :] + H * np.arange(n)[:, None]
    fr = x[idx]
    win = np.hanning(W)[None, :]
    spec = np.abs(np.fft.rfft(fr * win, axis=1)) ** 2
    freqs = np.fft.rfftfreq(W, 1.0 / SR)
    rms = np.sqrt((fr ** 2).mean(axis=1) + 1e-12)
    db = 20 * np.log10(rms + 1e-12)
    m = (freqs >= 1000) & (freqs < 4000)
    s = spec[:, m] + 1e-12
    flat = np.exp(np.log(s).mean(axis=1)) / s.mean(axis=1)
    return db, flat


def detect_file(path, ffmpeg, thresh=None):
    """返回 (intro_seconds, duration_seconds, vocal_fraction, flat_p50, flat_p90)。

    `thresh=None` → **按文件自适应**：`clip(√(p50·p90), 0.02, 0.05)`。
    - 典型录音（p50≈0.07~0.18、p90≈0.27~0.33）→ 取到上限 0.05（= 固定阈值，结果不变）；
    - 人声混得较柔/风琴偏重的录音（p50≈0.02、p90≈0.08）→ 阈值降到 0.035~0.04，
      避免把「人声其实已在唱」判成纯乐器（前奏被高估）。
    """
    x = decode(path, ffmpeg)
    dur = len(x) / SR
    db, flat = frame_feats(x)
    fps = SR / H
    floor = max(-45.0, float(np.percentile(db, 95)) - 32.0)
    act = db > floor
    fa = flat[act] if act.any() else flat
    p50, p90 = float(np.percentile(fa, 50)), float(np.percentile(fa, 90))
    if thresh is None:
        thresh = min(THRESH, max(0.02, (p50 * p90) ** 0.5))
    vocal = (flat > thresh) & act
    k = round(WIN_S * fps)
    if len(vocal) > k:
        dens = np.convolve(vocal.astype(np.float32),
                           np.ones(k, dtype=np.float32) / k, mode='valid')
    else:
        dens = np.zeros(1, dtype=np.float32)
    intro = 0.0
    for i in range(len(dens)):
        if dens[i] >= 0.5:
            j = min(len(dens) - 1, i + round(NEED_S * fps))
            if dens[j] >= 0.45:
                intro = (i + k / 2) / fps
                break
    return round(intro, 1), dur, float(vocal.mean()), round(p50, 3), round(p90, 3)


def iter_targets(db_path, data_root):
    """(编号, 版本, 绝对路径) —— 所有非钢琴版音频（人声 / 四部合唱 / 分部 / 合唱）。"""
    con = sqlite3.connect(db_path)
    rows = con.execute(
        "select hymn_number, audio_versions from tjc_hymn order by id").fetchall()
    con.close()
    out = []
    for num, av in rows:
        if not av:
            continue
        for ver, rel in json.loads(av).items():
            if ver == PIANO_VERSION:
                continue
            full = os.path.join(data_root, rel.replace('/', os.sep))
            if os.path.exists(full):
                out.append((num, ver, full))
    return out


def cmd_measure(args, ffmpeg):
    targets = iter_targets(args.db, args.data_root)
    if args.hymn:
        want = set(args.hymn.split(','))
        targets = [t for t in targets if t[0] in want]
    print('待测音频: %d 个' % len(targets), flush=True)
    report = {}
    diag = {}
    fails = []

    def work(t):
        num, ver, full = t
        try:
            intro, dur, vf, p50, p90 = detect_file(full, ffmpeg)
            return num, ver, intro, dur, vf, p50, p90, None
        except Exception as e:  # noqa: BLE001
            return num, ver, 0.0, 0.0, 0.0, 0.0, 0.0, str(e)

    done = 0
    with cf.ThreadPoolExecutor(max_workers=args.workers) as pool:
        for num, ver, intro, dur, vf, p50, p90, err in pool.map(work, targets):
            done += 1
            if err:
                fails.append((num, ver, err))
            else:
                report.setdefault(num, {})[ver] = intro
                diag['%s|%s' % (num, ver)] = {
                    'intro': intro, 'dur': round(dur, 1),
                    'vocal_frac': round(vf, 2), 'flat_p50': p50, 'flat_p90': p90}
            if done % 50 == 0 or done == len(targets):
                print('  %d/%d' % (done, len(targets)), flush=True)
    os.makedirs(os.path.dirname(args.report) or '.', exist_ok=True)
    with open(args.report, 'w', encoding='utf-8') as f:
        json.dump(report, f, ensure_ascii=False, indent=1, sort_keys=True)
    with open(args.report.replace('.json', '_diag.json'), 'w', encoding='utf-8') as f:
        json.dump(diag, f, ensure_ascii=False, indent=1, sort_keys=True)
    print('已写报告: %s（%d 首 / %d 个音频）'
          % (args.report, len(report), done - len(fails)))
    if fails:
        print('失败 %d 个：' % len(fails))
        for num, ver, err in fails[:20]:
            print('  %s %s: %s' % (num, ver, err))
    # 分布概览
    vals = sorted(v for d in report.values() for v in d.values())
    if vals:
        nz = [v for v in vals if v >= 1.0]
        print('前奏 ≥1s 的音频: %d / %d；中位 %.1f s，最大 %.1f s'
              % (len(nz), len(vals), float(np.median(vals)), max(vals)))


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
    updated = 0
    for rid, num, av in rows:
        versions = json.loads(av) if av else {}
        src = report.get(num) or {}
        out = {v: src[v] for v in versions if v != PIANO_VERSION and v in src}
        con.execute('UPDATE tjc_hymn SET %s=? WHERE id=?' % COLUMN,
                    (json.dumps(out, ensure_ascii=False), rid))
        updated += 1
    con.commit()
    con.close()
    print('已写入 %d 首的 %s（源报告 %d 首）' % (updated, COLUMN, len(report)))


def cmd_debug(args, ffmpeg):
    for p in args.paths:
        intro, dur, vf, p50, p90 = detect_file(p, ffmpeg)
        x = decode(p, ffmpeg)
        db, flat = frame_feats(x)
        fps = SR / H
        floor = max(-45.0, float(np.percentile(db, 95)) - 32.0)
        act = db > floor
        thr = min(THRESH, max(0.02, (p50 * p90) ** 0.5))
        vocal = (flat > thr) & act
        print('\n=== %s  dur=%.1f  检测前奏=%.1f s  vocal_frac=%.2f  floor=%.1f dB'
              % (os.path.basename(p), dur, intro, vf, floor))
        step = round(1.0 * fps)
        span = args.span
        print('   时间   人声帧占比  dB')
        for i in range(0, min(len(vocal), int(span * fps)), step):
            sl = slice(i, i + step)
            print('  %5.1fs    %5.0f%%   %6.1f'
                  % (i / fps, 100 * vocal[sl].mean(), db[sl].mean()))


def main():
    ap = argparse.ArgumentParser(description='人声音频前奏长度检测')
    ap.add_argument('--db', default=r'data\tjc_hymn.db')
    ap.add_argument('--data-root', default='data')
    ap.add_argument('--ffmpeg', default=None)
    sub = ap.add_subparsers(dest='cmd', required=True)
    p1 = sub.add_parser('measure')
    p1.add_argument('--report', default=r'_shots\audio_intro.json')
    p1.add_argument('--workers', type=int, default=8)
    p1.add_argument('--hymn', default='', help='只测这些编号（逗号分隔）')
    p2 = sub.add_parser('apply')
    p2.add_argument('--report', default=r'_shots\audio_intro.json')
    p3 = sub.add_parser('debug')
    p3.add_argument('--span', type=float, default=40.0, help='打印前多少秒')
    p3.add_argument('paths', nargs='+')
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
