#!/usr/bin/env python3
"""「1-469和弦.pdf」→ 每首诗歌的「和弦谱」图片（去水印 + 裁白边）+ 写回数据库。

## 背景（2026-12-21 用户要求）

- 该 PDF 每页 = 一首诗歌的和弦歌词（少量诗歌占 2 页），共 480 页；
- 页面右下角的「試行本」是 **PDF 文本层水印**（与页面位图独立）→ 直接取内嵌位图即天然去掉水印
  （实测提取图的右下角为空白，无任何水印笔画）；
- 裁掉多余白边：按「非白像素」的包围盒 + 24px 留白裁切（与「简谱.pdf → 简谱.png」的净边效果一致）；
- 页 → 诗歌的对应关系靠**页眉 OCR**（Windows 自带 OCR，`tools/_win_ocr.ps1`）+ 库内标题模糊匹配确定。

## 产物

- `data/Hymn_Downloads/<目录>/<编号>_和弦.png` —— **每首一张**（占 2 页的诗歌：两页**上下拼成一张**，
  页间留 48px 白，与 `317_简谱.png` 的「两页一图」同法）
- `data/tjc_hymn.db`：列 `chord_png_path` 回填（`chord_png2_path` 保留列但恒 NULL，兼容旧库/旧脚本）

## 用法

    python tools/_chord_probe.py --work _shots/chord_work           # 导出 pages/ 与 hdr/
    powershell.exe -NoProfile -File tools/_win_ocr.ps1 `
        -Dir _shots\\chord_work\\hdr -Out _shots\\chord_work\\ocr.tsv   # 页眉 OCR
    python tools/build_chord_images.py --work _shots/chord_work [--dry-run]
"""
import argparse
import json
import os
import re
import sqlite3
import sys

from PIL import Image

PAD = 24  # 裁白边后保留的留白（像素）
STITCH_GAP = 48  # 2 页诗歌上下拼接时的页间留白（像素）
WHITE = 245  # 灰度 >= 此值视为白


def load_hymns(db_path):
    con = sqlite3.connect(db_path)
    rows = con.execute(
        'SELECT id, hymn_number, title, numbered_png_path, staff_png_path '
        'FROM tjc_hymn ORDER BY CAST(hymn_number AS INTEGER), id'
    ).fetchall()
    con.close()
    out = []
    for rid, num, title, numbered, staff in rows:
        folder = ''
        for p in (numbered, staff):
            if p and '/' in p:
                folder = p.rsplit('/', 1)[0]
                break
        out.append({
            'id': rid, 'num': num, 'title': title, 'folder': folder,
        })
    return out


def cjk_chars(s):
    return [c for c in s if '\u4e00' <= c <= '\u9fff']


def norm_title(t):
    # 去掉括号补充（甲/乙/诗歌 4:8 之类），只比中文主体
    t = re.sub(r'[（(].*?[）)]', '', t)
    return ''.join(cjk_chars(t))


def dice(a, b):
    if not a or not b:
        return 0.0
    sa, sb = set(a), set(b)
    return 2.0 * len(sa & sb) / (len(sa) + len(sb))


def numbers_in(text):
    """OCR 文本里出现的数字（含「1 24」这类被拆开的合并候选）"""
    toks = re.findall(r'\d{1,3}', text)
    out = set()
    for t in toks:
        out.add(int(t))
    for i in range(len(toks) - 1):
        out.add(int(toks[i] + toks[i + 1]))
    return out


def map_pages(ocr, hymns):
    """页 → 库内诗歌：**锚点直配 + 空白续页 + 剩余按序补位**（不依赖全局单调假设）。

    1. 全库按标题相似度（+ 编号 / 甲乙变体佐证）打分；高置信页（dice≥0.55，或编号命中且位置合理）
       直接作为锚点；同分时取靠前候选（甲/乙同标题）。
    2. 页眉**空白页**（无中文也无数字）= 续页 → 归属上一页的诗歌（书里共 8 页，实测页眉区无墨迹）。
    3. 其余页按「尚未被锚点占用的诗歌」顺序补位（`infer`），解决书里个别页序颠倒（如 362 印在 363 后）。
    返回 [(page_no, hymn_idx, score, note, text)]，note ∈ {title, num, cont, infer}。
    """
    pages = sorted(ocr)
    norms = [norm_title(h['title']) for h in hymns]
    info = {}
    for p in pages:
        text = ocr[p]
        nums = numbers_in(text)
        compact = text.replace(' ', '')
        body = ''.join(cjk_chars(text))
        ranked = []
        for idx, h in enumerate(hymns):
            d = dice(body, norms[idx])
            n = 0
            if h['num'].isdigit() and int(h['num']) in nums:
                n = 1
            elif '_' in h['num']:
                base, suf = h['num'].split('_', 1)
                if base in compact and (('甲' in text and suf == 'a') or ('乙' in text and suf == 'b')):
                    n = 1
            ranked.append((idx, 3.0 * d + 1.0 * n, d, n))
        ranked.sort(key=lambda t: (-t[1], t[0]))
        info[p] = {'text': text, 'body': body, 'nums': nums, 'ranked': ranked}

    anchors = {}
    for p in pages:
        ranked = info[p]['ranked']
        idx, sc, d, n = ranked[0]
        if len(ranked) > 1 and ranked[1][1] >= sc - 0.05 and ranked[1][0] < idx:
            idx, sc, d, n = ranked[1]
        plausible = 0 <= p - idx <= 20
        if d >= 0.55 or (n == 1 and plausible and d >= 0.05):
            anchors[p] = (idx, d, n)
    blanks = set(p for p in pages if not info[p]['body'] and not info[p]['nums'])
    anchor_idxs = set(v[0] for v in anchors.values())

    mapping = []
    pointer = 0
    prev_idx = 0
    assigned = set(anchor_idxs)
    anchor_pages = sorted(anchors)
    for p in pages:
        if p in blanks:
            mapping.append((p, prev_idx, 9.0, 'cont', ocr[p]))
            continue
        if p in anchors:
            idx, d, n = anchors[p]
            mapping.append((p, idx, d, 'title' if d >= 0.55 else 'num', ocr[p]))
            prev_idx = idx
            continue
        # 非锚点页：先看「页眉数字 → 尚未占用的同号诗歌」（如只识别出「456」）
        num_hit = None
        for idx, h in enumerate(hymns):
            if idx in assigned:
                continue
            if h['num'].isdigit() and int(h['num']) in info[p]['nums'] and 0 <= p - idx <= 20:
                num_hit = idx
                break
        if num_hit is not None:
            idx = num_hit
            assigned.add(idx)
            mapping.append((p, idx, 0.0, 'num', ocr[p]))
            prev_idx = idx
            continue
        # 位置推断：按前后锚点线性插值出「该页期望的诗库下标」，取最近的未占用诗歌
        exp = expected_idx(p, anchor_pages, anchors)
        cand = None
        for idx in range(len(hymns)):
            if idx in assigned:
                continue
            if cand is None or abs(idx - exp) < abs(cand - exp):
                cand = idx
        idx = min(len(hymns) - 1, cand if cand is not None else round(exp))
        mapping.append((p, idx, 0.0, 'infer', ocr[p]))
        assigned.add(idx)
        prev_idx = idx
    return mapping


def expected_idx(p, anchor_pages, anchors):
    """按前后锚点线性插值出页 [p] 期望的诗库下标"""
    prev = [ap for ap in anchor_pages if ap < p]
    nxt = [ap for ap in anchor_pages if ap > p]
    if prev and nxt:
        p1, p2 = prev[-1], nxt[0]
        i1, i2 = anchors[p1][0], anchors[p2][0]
        return i1 + (i2 - i1) * (p - p1) / max(1, p2 - p1)
    if prev:
        p1 = prev[-1]
        return anchors[p1][0] + (p - p1)
    if nxt:
        p2 = nxt[0]
        return anchors[p2][0] - (p2 - p)
    return max(0.0, p - 1.0)


def _old_map_pages(ocr, hymns):
    """页 → 库内诗歌（**锚点 + 插值**，避免顺序漂移）。

    1) 每页在全库范围内按标题相似度取最佳候选（+ 编号/甲乙变体佐证）；
    2) 取「严格递增」的锚点子序列（最长递增子序列）→ 抗 OCR 错页；
    3) 相邻锚点之间：页数 == 首数 → 一一对应；多出的页按「续页」（页眉空白）归属；
    4) 返回 [(page_no, hymn_idx, score, note, text)]，note ∈ {title, num, cont, infer}。
    """
    pages = sorted(ocr)
    infos = {}
    for p in pages:
        text = ocr[p]
        nums = numbers_in(text)
        compact = text.replace(' ', '')
        body = ''.join(cjk_chars(text))
        scored = []
        for idx, h in enumerate(hymns):
            d = dice(body, norm_title(h['title']))
            n = 0
            if h['num'].isdigit() and int(h['num']) in nums:
                n = 1
            elif '_' in h['num']:
                base, suf = h['num'].split('_', 1)
                if base in compact and (('甲' in text and suf == 'a') or ('乙' in text and suf == 'b')):
                    n = 1
            scored.append((idx, 3.0 * d + 1.0 * n, d, n))
        scored.sort(key=lambda t: (-t[1], t[0]))
        top = scored[0]
        infos[p] = {'top': top, 'text': text, 'body': body, 'second': scored[1]}

    # ---- 锚点：dice >= 0.55 且与前一名拉开差距（或编号佐证） ----
    anchors = []
    for p in pages:
        info = infos[p]
        idx, sc, d, n = info['top']
        second = info['second']
        if d < 0.55:
            continue
        if n == 0 and second[1] >= sc - 0.05 and second[0] < idx:
            # 与更靠前的候选几乎同分 → 优先取靠前（甲/乙同页标题相同）
            idx, sc, d, n = second
        anchors.append((p, idx))

    # 最长递增子序列（按 idx 严格递增）—— 去除 OCR 误判的离群锚点
    seq = []
    for a in anchors:
        if not seq or a[1] > seq[-1][1]:
            seq.append(a)
        else:
            # 同首重复页（2 页）→ 跳过；否则丢弃（保持单调）
            continue
    anchors = seq

    mapping = []
    # ---- 首个锚点之前 ----
    first_p, first_idx = anchors[0]
    for k, p in enumerate(pages[:pages.index(first_p)]):
        mapping.append((p, max(0, first_idx - (pages.index(first_p) - k)), 0.0, 'infer', ocr[p]))
    # ---- 锚点之间 ----
    for (p1, i1), (p2, i2) in zip(anchors, anchors[1:]):
        span_pages = [p for p in pages if p1 <= p < p2]
        mapping.append((p1, i1, infos[p1]['top'][1], 'title', ocr[p1]))
        n_h = i2 - i1
        extra = len(span_pages) - n_h
        # 多出的页 = 续页：按页眉空白（无中文且无数字）排序取前 extra 个
        if extra > 0:
            blanks = [p for p in span_pages[1:]
                      if not infos[p]['body'] and not numbers_in(infos[p]['text'])]
            cont = set(blanks[:extra]) if len(blanks) >= extra else set(span_pages[-extra:])
        else:
            cont = set()
        cur = i1
        for p in span_pages[1:]:
            if p in cont:
                mapping.append((p, cur, 9.0, 'cont', ocr[p]))
            else:
                cur = min(i2 - 1, cur + 1) if i2 - 1 >= cur + 1 else cur
                mapping.append((p, cur, 0.0, 'infer', ocr[p]))
    last_p, last_idx = anchors[-1]
    mapping.append((last_p, last_idx, infos[last_p]['top'][1], 'title', ocr[last_p]))
    # ---- 末锚点之后 ----
    tail = [p for p in pages if p > last_p]
    for k, p in enumerate(tail):
        mapping.append((p, min(len(hymns) - 1, last_idx + (0 if k == 0 and not infos[p]['body'] else k)), 0.0,
                        'cont' if (k == 0 and not infos[p]['body']) else 'infer', ocr[p]))
    mapping.sort(key=lambda t: t[0])
    return mapping


def _old_map_pages(ocr, hymns):
    """页 → 库内诗歌（顺序约束 + 编号/标题打分）。返回 [(page_no, hymn_idx, score, note, text)]"""
    result = []
    pos = 0  # 当前期望位置（最近一次确认的诗库下标；允许同首再占一页）
    for page_no in sorted(ocr):
        text = ocr[page_no]
        nums = numbers_in(text)
        body = ''.join(cjk_chars(text))
        if not body:
            # 页眉无中文字：先看是否只识别出了**页码/数字**（此时仍属新的一页），
            # 否则视为**续页**（同一首的第 2 页，书眉只有标题才印）。
            matched = None
            for idx in range(pos, min(len(hymns), pos + 7)):
                h = hymns[idx]
                if h['num'].isdigit() and int(h['num']) in nums:
                    matched = idx
                    break
            if matched is not None:
                result.append((page_no, matched, 8.0, 'num', text))
                pos = matched
            else:
                result.append((page_no, pos, 9.0, 'cont', text))
            continue
        hi = min(len(hymns), pos + 7)  # 候选窗口：当前 + 其后最多 6 首
        best = None
        for idx in range(pos, hi):
            h = hymns[idx]
            d = dice(body, norm_title(h['title']))
            n = 0
            if h['num'].isdigit() and int(h['num']) in nums:
                n = 1
            elif '_' in h['num']:
                # 甲乙变体编号：`124_a` ↔ 页眉「124（甲）」
                base, suf = h['num'].split('_', 1)
                if base in text and (('甲' in text and suf == 'a') or ('乙' in text and suf == 'b')):
                    n = 1
            # 标题相似度为主（OCR 里「启攵19：1」这类经文章节号会误撞编号 → 编号只作辅助）
            sc = 3.0 * d + 1.0 * n
            if best is None or sc > best[1]:
                best = (idx, sc, d, n)
        idx, sc, d, n = best
        if d >= 0.5:
            note = 'title'
        elif n:
            note = 'num'
        else:
            note = 'weak'
        # 太弱（既无编号也无标题命中）→ 按「下一首」推进
        if note == 'weak':
            idx = min(len(hymns) - 1, pos + 1)
            sc = 0.0
        result.append((page_no, idx, sc, note, text))
        pos = idx
    return result


def bbox_trim(im):
    """按非白像素包围盒裁掉白边（+[PAD] 留白）"""
    g = im.convert('L')
    w, h = g.size
    data = g.tobytes()
    min_x, min_y, max_x, max_y = w, h, -1, -1
    for y in range(h):
        row = data[y * w:(y + 1) * w]
        if min(row) >= WHITE:
            continue
        if y < min_y:
            min_y = y
        if y > max_y:
            max_y = y
        left = 0
        while left < w and row[left] >= WHITE:
            left += 1
        right = w - 1
        while right > 0 and row[right] >= WHITE:
            right -= 1
        if left < min_x:
            min_x = left
        if right > max_x:
            max_x = right
    if max_x < 0:
        return im
    return im.crop((
        max(0, min_x - PAD), max(0, min_y - PAD),
        min(w, max_x + 1 + PAD), min(h, max_y + 1 + PAD),
    ))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--db', default=os.path.join('data', 'tjc_hymn.db'))
    ap.add_argument('--work', default=os.path.join('_shots', 'chord_work'))
    ap.add_argument('--src-root', default='data')
    ap.add_argument('--map', default='', help='人工覆盖映射 JSON（{页: 编号}）')
    ap.add_argument('--dry-run', action='store_true', help='只打印映射报告，不写文件/DB')
    ap.add_argument('--report', default='', help='把映射结果写到该前缀（.json + .txt）')
    args = ap.parse_args()

    pages_dir = os.path.join(args.work, 'pages')
    ocr = {}
    with open(os.path.join(args.work, 'ocr.tsv'), encoding='utf-8') as fh:
        for line in fh:
            line = line.rstrip('\n')
            if '\t' not in line:
                continue
            k, v = line.split('\t', 1)
            ocr[int(k)] = v.strip()

    hymns = load_hymns(args.db)
    if args.map:
        override = json.load(open(args.map, encoding='utf-8'))
        mapping = []
        for page_no in sorted(ocr):
            num = override.get(str(page_no))
            idx = next((i for i, h in enumerate(hymns) if h['num'] == num), 0)
            mapping.append((page_no, idx, 9.9, 'override', ocr[page_no]))
    else:
        mapping = map_pages(ocr, hymns)

    # ---- 报告 ----
    per_hymn = {}
    for page_no, idx, sc, note, text in mapping:
        per_hymn.setdefault(idx, []).append((page_no, note, sc))
    weak = [m for m in mapping if m[3] == 'weak']
    missing = [hymns[i]['num'] for i in range(len(hymns)) if i not in per_hymn]
    multi = {hymns[i]['num']: [p[0] for p in v] for i, v in per_hymn.items() if len(v) > 1}
    print('pages=%d hymns=%d covered=%d weak=%d' %
          (len(mapping), len(hymns), len(per_hymn), len(weak)))
    print('missing hymns:', missing[:20], '...' if len(missing) > 20 else '')
    print('2-page hymns:', multi)
    for page_no, idx, sc, note, text in weak:
        print('  weak p%-4d -> #%s %s | %s' % (page_no, hymns[idx]['num'], hymns[idx]['title'], text[:50]))
    if args.report:
        with open(args.report + '.json', 'w', encoding='utf-8') as fh:
            json.dump({str(p): hymns[i]['num'] for p, i, _s, _n, _t in mapping},
                      fh, ensure_ascii=False, indent=0)
        with open(args.report + '.txt', 'w', encoding='utf-8') as fh:
            fh.write('pages=%d hymns=%d covered=%d weak=%d\n' %
                     (len(mapping), len(hymns), len(per_hymn), len(weak)))
            fh.write('missing: %s\n' % missing)
            fh.write('2-page: %s\n' % json.dumps(multi, ensure_ascii=False))
            for page_no, idx, sc, note, text in mapping:
                fh.write('p%04d\t#%s\t%s\t%.2f\t%s\t%s\n' %
                         (page_no, hymns[idx]['num'], hymns[idx]['title'], sc, note, text[:60]))
        print('report ->', args.report + '.json/.txt')
    if args.dry_run:
        for page_no, idx, sc, note, text in mapping[:10]:
            print('p%-4d -> %-6s %-14s %.2f %s | %s' %
                  (page_no, hymns[idx]['num'], hymns[idx]['title'], sc, note, text[:40]))
        return 0

    # ---- 写图片 + 回填 DB ----
    con = sqlite3.connect(args.db)
    cols = [r[1] for r in con.execute('PRAGMA table_info(tjc_hymn)')]
    if 'chord_png_path' not in cols:
        con.execute('ALTER TABLE tjc_hymn ADD COLUMN chord_png_path TEXT')
    if 'chord_png2_path' not in cols:
        con.execute('ALTER TABLE tjc_hymn ADD COLUMN chord_png2_path TEXT')
    con.execute('UPDATE tjc_hymn SET chord_png_path = NULL, chord_png2_path = NULL')

    # 清掉旧口径的「第 2 页独立图片」（`<编号>_和弦_2.png` 等）—— 现改为上下拼成一张
    for dp, _dn, fn in os.walk(os.path.join(args.src_root, 'Hymn_Downloads')):
        for f in fn:
            if re.match(r'^.+_和弦_\d+\.png$', f):
                try:
                    os.remove(os.path.join(dp, f))
                except OSError:
                    pass

    written = 0
    for idx, pages in per_hymn.items():
        h = hymns[idx]
        if not h['folder']:
            print('WARN 无目录，跳过 #%s' % h['num'])
            continue
        ims = [bbox_trim(Image.open(os.path.join(pages_dir, '%04d.png' % p[0])))
               for p in sorted(pages)]
        if len(ims) == 1:
            out_im = ims[0]
        else:
            # 2026-12-21（用户要求）：2 页诗歌**上下拼成一张图**（与 317_简谱.png 同法），
            # App 端不再有翻页操作（最多少一次误触/状态不同步的新缺陷面）
            w = max(i.size[0] for i in ims)
            hgt = sum(i.size[1] for i in ims) + STITCH_GAP * (len(ims) - 1)
            out_im = Image.new('L', (w, hgt), 255)
            y = 0
            for im in ims:
                out_im.paste(im, ((w - im.size[0]) // 2, y))
                y += im.size[1] + STITCH_GAP
        rel = '%s/%s_和弦.png' % (h['folder'], h['num'])
        dst = os.path.join(args.src_root, rel.replace('/', os.sep))
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        out_im.save(dst, optimize=True)
        written += 1
        # chord_png2_path 恒 NULL（列保留兼容，App 不再读取）
        con.execute('UPDATE tjc_hymn SET chord_png_path = ?, chord_png2_path = NULL WHERE id = ?',
                    (rel, h['id']))
    con.commit()
    con.close()
    print('written images:', written)
    return 0


if __name__ == '__main__':
    sys.exit(main())
