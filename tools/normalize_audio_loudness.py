#!/usr/bin/env python3
"""音频「响度归一化」（ReplayGain 思路）：把全部可播放音频的听感响度拉齐并提升默认音量。

## 背景（2026-12-21 用户反馈，三条同源）

1. 音量调到最大也只到网易云一半 → 实测 `1_鋼琴版.m4a` 为 **−23.4 LUFS / 峰值 −7.3 dBFS**
   （主流音乐 App 约 −14~−15 LUFS，差了约 9 dB ≈ 一半响度）；
2. 车载蓝牙听感「忽大忽小」→ 各文件原始响度不一致；
3. 有的音频默认音量很小、有的偏大 → 同上。

## 做法

- 测量：`ffmpeg -af ebur128=peak=true` 取 Integrated LUFS（I）与 True Peak（Peak）；
- 计算：`gain = min(target − I, max_gain)`（目标 [target] LUFS = −15，单文件上限 [max_gain] = +12 dB）；
- 施加：`-af volume=<gain>dB[,alimiter=limit=0.891:level=disabled:attack=5:release=50]`
  - 需要提升时（gain > +0.05 dB）串联 `alimiter`（上限 −1 dBFS）：把峰值压住**不削波**，
    平均响度仍能补到目标（纯按峰值限增益会让 838 个文件只能停在 −18~−22 LUFS，故改用限幅器）；
  - 需要衰减时只做 `volume=<gain>dB`（负增益无需限幅）；
- 落地：重新编码（m4a→AAC 192k `+faststart` / mp3→LAME 192k），保留元数据；
  原文件先移到备份目录（默认 `_shots/audio_orig/`），失败自动回滚该文件。

## 用法

    python tools/normalize_audio_loudness.py measure --report _shots/audio_loudness.json
    python tools/normalize_audio_loudness.py apply   --report _shots/audio_loudness.json [--limit 20]
"""
import argparse
import concurrent.futures as cf
import json
import os
import re
import shutil
import subprocess
import sys

RE_I = re.compile(r'I:\s+(-?[\d.]+) LUFS')
RE_PEAK = re.compile(r'Peak:\s+(-?[\d.]+) dBFS')


def find_ffmpeg(explicit):
    if explicit and os.path.isfile(explicit):
        return explicit
    # 仓库自带的 ffmpeg 优先（按本文件位置定位 → 与 cwd 无关，hymn_crawler 侧调用也命中），再退回 PATH
    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    cands = (os.path.join(repo_root, '_shots', 'ffmpeg', 'ffmpeg.exe'),
             r'_shots\ffmpeg\ffmpeg.exe', r'_shots/ffmpeg/ffmpeg.exe', 'ffmpeg')
    for cand in cands:
        if os.path.isfile(cand) or shutil.which(cand):
            return cand
    raise SystemExit('找不到 ffmpeg（用 --ffmpeg 指定）')


def match_only(rel, only):
    """rel（相对 root，形如 `001_1頌讚獨一真神/1_鋼琴版.m4a`）是否命中 --only 的目录名前缀"""
    if not only:
        return True
    top = rel.replace('\\', '/').split('/', 1)[0]
    return any(top.startswith(p) for p in only)


def list_audio(root, only=None):
    out = []
    for dp, _dn, fn in os.walk(root):
        for f in fn:
            ext = f.rsplit('.', 1)[-1].lower()
            if ext in ('m4a', 'mp3') and not f.startswith('.'):
                full = os.path.join(dp, f)
                rel = os.path.relpath(full, root).replace('\\', '/')
                if match_only(rel, only):
                    out.append((rel, full, ext))
    out.sort()
    return out


def measure_one(ffmpeg, path):
    cmd = [ffmpeg, '-hide_banner', '-nostats', '-i', path,
           '-af', 'ebur128=peak=true', '-f', 'null', '-']
    p = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', errors='ignore')
    txt = p.stderr
    # 只从 `Summary:` 之后取值 —— 前面的逐帧日志里也有 `I: -70.0 LUFS`（开头静音帧），
    # 直接 search 会全部取到 -70。
    k = txt.rfind('Summary:')
    if k >= 0:
        txt = txt[k:]
    mi, mp = RE_I.search(txt), RE_PEAK.search(txt)
    if not mi or not mp:
        return None
    return float(mi.group(1)), float(mp.group(1))


def cmd_measure(args, ffmpeg):
    files = list_audio(args.root, args.only)
    print('待测音频: %d 个' % len(files))
    report = {}
    done = 0

    def work(item):
        rel, full, ext = item
        return rel, measure_one(ffmpeg, full)

    with cf.ThreadPoolExecutor(max_workers=args.workers) as pool:
        for rel, res in pool.map(work, files):
            done += 1
            if res is None:
                print('  WARN 测量失败:', rel)
                continue
            i, peak = res
            # 增益 = 补齐到目标响度（上限 [max_gain] dB）；超出真峰值上限的部分交给 alimiter 削峰
            gain = min(args.target - i, args.max_gain)
            report[rel] = {'i': round(i, 1), 'peak': round(peak, 1), 'gain': round(gain, 2)}
            if done % 100 == 0:
                print('  已测 %d / %d' % (done, len(files)))
    with open(args.report, 'w', encoding='utf-8') as fh:
        json.dump(report, fh, ensure_ascii=False, indent=0)
    vals = [v['i'] for v in report.values()]
    gains = [v['gain'] for v in report.values()]
    vals.sort()
    print('I 分布: min=%.1f  p10=%.1f  中位=%.1f  p90=%.1f  max=%.1f LUFS' % (
        vals[0], vals[len(vals) // 10], vals[len(vals) // 2], vals[len(vals) * 9 // 10], vals[-1]))
    print('建议增益: min=%.2f  中位=%.2f  max=%.2f dB（需提升的 = %d / 需衰减的 = %d / 基本不动 = %d）' % (
        min(gains), sorted(gains)[len(gains) // 2], max(gains),
        sum(1 for g in gains if g > 0.3), sum(1 for g in gains if g < -0.3),
        sum(1 for g in gains if abs(g) <= 0.3)))
    print('report ->', args.report)
    return 0


def encode_one(ffmpeg, full, ext, gain, backup_root, src_root):
    base = os.path.basename(full)
    # 临时文件保留原扩展名（ffmpeg 靠扩展名选封装格式）
    tmp = os.path.join(os.path.dirname(full), '.' + base + '.norm.' + ext)
    if gain > 0.05:
        af = 'volume=%.2fdB,alimiter=limit=0.891:level=disabled:attack=5:release=50' % gain
    else:
        af = 'volume=%.2fdB' % gain
    cmd = [ffmpeg, '-hide_banner', '-nostats', '-y', '-i', full,
           '-map_metadata', '0', '-vn', '-af', af]
    if ext == 'm4a':
        cmd += ['-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart']
    else:
        cmd += ['-c:a', 'libmp3lame', '-b:a', '192k']
    cmd += [tmp]
    p = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', errors='ignore')
    if p.returncode != 0 or not os.path.isfile(tmp) or os.path.getsize(tmp) < 1024:
        try:
            if os.path.isfile(tmp):
                os.remove(tmp)
        except OSError:
            pass
        return False, (p.stderr or '')[-300:]
    # 原文件先移到备份（同盘 rename，秒完），再把新文件换上来
    rel = os.path.relpath(full, src_root).replace('\\', '/')
    bak = os.path.join(backup_root, rel.replace('/', os.sep))
    os.makedirs(os.path.dirname(bak), exist_ok=True)
    if os.path.isfile(bak):
        os.remove(bak)
    shutil.move(full, bak)
    os.replace(tmp, full)
    return True, ''


def cmd_apply(args, ffmpeg):
    with open(args.report, encoding='utf-8') as fh:
        report = json.load(fh)
    items = []
    for rel, info in report.items():
        if not match_only(rel, args.only):
            continue
        full = os.path.join(args.root, rel.replace('/', os.sep))
        if not os.path.isfile(full):
            continue
        if abs(info['gain']) < args.skip_below:
            continue
        items.append((rel, full, rel.rsplit('.', 1)[-1].lower(), info['gain']))
    items.sort()
    if args.limit:
        items = items[:args.limit]
    if not os.path.isdir(args.backup):
        os.makedirs(args.backup, exist_ok=True)
    print('待处理: %d 个（增益阈值 ±%.1f dB，备份 → %s）' % (len(items), args.skip_below, args.backup))
    ok = fail = 0
    done = 0

    def work(item):
        rel, full, ext, gain = item
        return rel, encode_one(ffmpeg, full, ext, gain, args.backup, args.root)

    with cf.ThreadPoolExecutor(max_workers=args.workers) as pool:
        for rel, (good, err) in pool.map(work, items):
            done += 1
            if good:
                ok += 1
            else:
                fail += 1
                print('  FAIL', rel, err)
            if done % 50 == 0:
                print('  已处理 %d / %d（成功 %d / 失败 %d）' % (done, len(items), ok, fail))
    print('完成：成功 %d / 失败 %d' % (ok, fail))
    return 0 if fail == 0 else 1


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('action', choices=('measure', 'apply'))
    ap.add_argument('--root', default=os.path.join('data', 'Hymn_Downloads'))
    ap.add_argument('--report', default=os.path.join('_shots', 'audio_loudness.json'))
    ap.add_argument('--target', type=float, default=-15.0, help='目标 Integrated LUFS（默认 -15）')
    ap.add_argument('--tp', type=float, default=-1.0, help='真峰值上限 dBFS（默认 -1）')
    ap.add_argument('--max-gain', type=float, default=12.0, help='单文件最大提升 dB（默认 +12）')
    ap.add_argument('--workers', type=int, default=8)
    ap.add_argument('--ffmpeg', default='')
    ap.add_argument('--backup', default=os.path.join('_shots', 'audio_orig'))
    ap.add_argument('--skip-below', type=float, default=0.3)
    ap.add_argument('--only', nargs='*', default=None,
                    help='只处理这些目录名前缀（如 001 389；省略=全库）')
    ap.add_argument('--limit', type=int, default=0)
    args = ap.parse_args()
    ffmpeg = find_ffmpeg(args.ffmpeg)
    if args.action == 'measure':
        return cmd_measure(args, ffmpeg)
    return cmd_apply(args, ffmpeg)


if __name__ == '__main__':
    sys.exit(main())

