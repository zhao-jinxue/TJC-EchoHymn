#!/usr/bin/env python3
"""和弦 PDF（data/1-469和弦.pdf）→ 逐页导出图片 + 页眉裁图（OCR 用）。

第 1 步（本脚本）：
  1. 每页内嵌位图原样导出（**不含** PDF 文本层水印「試行本」——实测水印是独立文本对象）；
  2. 页眉裁图（顶部 14%）另存，交给 Windows OCR 识别「编号 + 标题」判定页 → 诗歌映射。

用法：
    python tools/_chord_probe.py --work _shots/chord_work
"""
import argparse
import os
import sys

import pymupdf
from PIL import Image


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--pdf', default=os.path.join('data', '1-469和弦.pdf'))
    ap.add_argument('--work', default=os.path.join('_shots', 'chord_work'))
    args = ap.parse_args()

    os.makedirs(os.path.join(args.work, 'pages'), exist_ok=True)
    os.makedirs(os.path.join(args.work, 'hdr'), exist_ok=True)

    doc = pymupdf.open(args.pdf)
    print('pages:', doc.page_count)
    for i, page in enumerate(doc):
        imgs = page.get_images(full=True)
        if not imgs:
            print('WARN no image on page', i + 1)
            continue
        xref = imgs[0][0]
        info = doc.extract_image(xref)
        p = os.path.join(args.work, 'pages', '%04d.png' % (i + 1))
        with open(p, 'wb') as fh:
            fh.write(info['image'])
        im = Image.open(p)
        w, h = im.size
        hdr = im.crop((0, 0, w, int(h * 0.14))).convert('L')
        hdr.save(os.path.join(args.work, 'hdr', '%04d.png' % (i + 1)))
    print('done →', args.work)
    return 0


if __name__ == '__main__':
    sys.exit(main())
