#!/usr/bin/env python3
"""批量审计 / 修复和弦图（`<编号>_和弦.png`）的白边、多余横线与噪点。

背景：`tools/build_chord_images.py` 的旧裁白边只看「灰度<245 包围盒」，PDF 位图里的
扫描噪点与页面级横线会把包围盒顶出去（详见 `tools/chord_trim.py` 顶部说明）。
本脚本复用 `chord_trim` 的确定性判据，**先审计、再按需修复**。

用法：

    # 只读审计（不改任何图片），输出可疑清单 + JSON 报告
    python tools/trim_chord_images.py --audit [--json-out _shots/chord_audit/audit.json]

    # 按审计结论重裁（原位覆盖；可疑的先备份到 --backup 目录再改）
    python tools/trim_chord_images.py --apply [--only 001,062,261] [--backup _shots/chord_audit/orig]

审计记号（每条可疑项都会列出）：

    rule_h / rule_v  多余横线 / 竖线（按 45% 行长 + 厚度 ≤ 8 判定）
    speck            孤立噪点（面积 < 150 且离正文 > 45px）
    margin           某边白边 > PAD+8（白边没裁干净）
    edge             某边白边 < PAD-2（内容贴到裁边，疑似已裁掉内容 → 需人工确认）
    bigcrop          重裁会砍掉 > 40% 面积（幅度过大 → 需人工确认）
    small            内容盒过小（宽或高 < 300）
    still            按新口径重裁后仍有边白边 > PAD+8（判据没吃干净 → 需人工确认）
"""
import argparse
import json
import os
import shutil
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import chord_trim  # noqa: E402

ROOT = os.path.join('data', 'Hymn_Downloads')
PAD = chord_trim.PAD
MARGIN_TOL = 8  # 白边比 PAD 多出这么多像素 → 视为「没裁干净」
BIG_CROP_RATIO = 0.40  # 一次裁剪砍掉超过此比例面积 → 需人工确认
SMALL_DIM = 300  # 内容盒宽或高小于此值 → 需人工确认
FLAGS_NEED_HUMAN = ('edge', 'bigcrop', 'small', 'still')


def find_images(root, only=None):
    out = []
    for dp, _dn, fn in os.walk(root):
        for f in fn:
            if not f.endswith('_和弦.png'):
                continue
            code = f[:-len('_和弦.png')]
            if only and code not in only and os.path.basename(dp).split('_')[0] not in only:
                continue
            out.append(os.path.join(dp, f))
    out.sort()
    return out


def audit_image(path):
    im = Image.open(path)
    w, h = im.size
    trimmed, info = chord_trim.trim(im)
    flags = []
    if info['rule_h']:
        flags.append('rule_h')
    if info['rule_v']:
        flags.append('rule_v')
    if info['specks']:
        flags.append('speck')
    old_m = chord_trim.margins_of(info['bbox'], (w, h)) or {}  # 当前图「正文」到边的白边
    if any(old_m.get(k, 0) > PAD + MARGIN_TOL for k in ('top', 'bottom', 'left', 'right')):
        flags.append('margin')
    if any(old_m.get(k, 0) < PAD - 2 for k in ('top', 'bottom', 'left', 'right')):
        flags.append('edge')
    new_m = info['new_margins'] or {}
    if any(new_m.get(k, 0) > PAD + MARGIN_TOL for k in ('top', 'bottom', 'left', 'right')):
        flags.append('still')
    nw, nh = trimmed.size
    if nw < SMALL_DIM or nh < SMALL_DIM:
        flags.append('small')
    if (1.0 - (nw * nh) / float(w * h)) > BIG_CROP_RATIO:
        flags.append('bigcrop')
    return {
        'file': path.replace(os.sep, '/'),
        'size': [w, h],
        'new_size': [nw, nh],
        'old_margins': old_m,
        'new_margins': new_m,
        'rule_h': [list(b) for b in info['rule_h']],
        'rule_v': [list(b) for b in info['rule_v']],
        'specks': info['specks'],
        'flags': flags,
        'need_human': any(f in FLAGS_NEED_HUMAN for f in flags),
        'changed': bool(info['changed']),
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', default=ROOT)
    ap.add_argument('--audit', action='store_true', help='只读审计')
    ap.add_argument('--apply', action='store_true', help='按新口径重裁并覆盖（原位）')
    ap.add_argument('--only', default='', help='只处理这些编号（逗号分隔，可写曲号或目录前缀）')
    ap.add_argument('--backup', default='', help='apply 前把原图备份到该目录')
    ap.add_argument('--json-out', default='', help='把审计结果写 JSON')
    ap.add_argument('--allow-human', action='store_true',
                    help='apply 时也处理 need_human 的图（默认跳过，留人工裁定）')
    args = ap.parse_args()

    only = set(x.strip() for x in args.only.split(',') if x.strip()) or None
    paths = find_images(args.root, only)
    print('images:', len(paths))

    rows = []
    for p in paths:
        rows.append(audit_image(p))

    bad = [r for r in rows if r['flags']]
    print('flagged: %d / %d  (rule_h=%d rule_v=%d speck=%d margin=%d edge=%d still=%d bigcrop=%d small=%d)'
          % (len(bad), len(rows),
             sum('rule_h' in r['flags'] for r in rows),
             sum('rule_v' in r['flags'] for r in rows),
             sum('speck' in r['flags'] for r in rows),
             sum('margin' in r['flags'] for r in rows),
             sum('edge' in r['flags'] for r in rows),
             sum('still' in r['flags'] for r in rows),
             sum('bigcrop' in r['flags'] for r in rows),
             sum('small' in r['flags'] for r in rows)))
    print('need human: %d' % sum(r['need_human'] for r in rows))
    if args.audit:
        for r in bad:
            om, nm = r['old_margins'] or {}, r['new_margins'] or {}
            print('%-56s %s  %dx%d -> %dx%d  margins %s -> %s  specks=%d rules=%s' % (
                os.path.basename(os.path.dirname(r['file'])) + '/' + os.path.basename(r['file']),
                ','.join(r['flags']), r['size'][0], r['size'][1],
                r['new_size'][0], r['new_size'][1],
                (om.get('top'), om.get('bottom'), om.get('left'), om.get('right')),
                (nm.get('top'), nm.get('bottom'), nm.get('left'), nm.get('right')),
                len(r['specks']), r['rule_h'] + r['rule_v']))

    if args.json_out:
        d = os.path.dirname(os.path.abspath(args.json_out))
        os.makedirs(d, exist_ok=True)
        with open(args.json_out, 'w', encoding='utf-8') as fh:
            json.dump({'total': len(rows), 'rows': rows}, fh, ensure_ascii=False, indent=1)
        print('json ->', args.json_out)

    if not args.apply:
        return 0

    done = skipped = 0
    for r in bad:
        if r['need_human'] and not args.allow_human:
            print('SKIP(need human): %s [%s]' % (r['file'], ','.join(r['flags'])))
            skipped += 1
            continue
        path = r['file']
        im = Image.open(path)
        trimmed, _info = chord_trim.trim(im)
        if args.backup:
            dst = os.path.join(args.backup, os.path.basename(os.path.dirname(path)),
                               os.path.basename(path))
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            if not os.path.exists(dst):
                shutil.copy2(path, dst)
        trimmed.save(path, optimize=True)
        done += 1
        print('trimmed: %s  %dx%d -> %dx%d' % (
            path, r['size'][0], r['size'][1], r['new_size'][0], r['new_size'][1]))
    print('applied: %d  skipped: %d' % (done, skipped))
    return 0


if __name__ == '__main__':
    sys.exit(main())
