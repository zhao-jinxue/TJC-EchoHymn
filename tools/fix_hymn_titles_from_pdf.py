#!/usr/bin/env python3
"""以「简谱 PDF 里的印刷标题」为准，修正数据库标题 + 素材目录名（2026-12-22 用户要求）。

## 背景

爬虫抓的是 https://sacredmusic.tjc.org.tw/hymn/<编号> 的 `title`，个别条目与该站 PDF 印刷标题不一致
（例：第 135 首源站写「為甚麼忙」（DB/目录），PDF 印刷为「為什麼忙?」）。

**标准 = `data/Hymn_Downloads/<目录>/<编号>_简谱.pdf` 第 1 页的印刷标题**（只认简谱 PDF ——
五线谱 PDF 是转曲文字，取不到文本）。

## 规则

1. 标题文本 = PDF 标题（逐字保真，含半角 `, ! ?` 等标点），只做：去首尾空白、去内部排版空格、
   去掉页眉里的编号与 `(甲)/(乙)` 标记、剔除非中文/标点的排版杂字（如 `〡`）；
2. 甲/乙变体（`51_a` / `274_b` …）标题 = `<PDF 标题基体><(甲)/(乙)>`（标点收到最末）；
3. 目录名 = `<原序号>_<编号><标题去标点>`（沿用现有约定：标点全去，`(甲)`→`甲`）；
4. DB 同步：`tjc_hymn.title` + 所有 `*_path` 列 + `audio_versions` 里的路径前缀（随目录改名）+
   `hymn_category.hymns` JSON 里的简体标题（随标题改）。

用法：
    python tools/fix_hymn_titles_from_pdf.py            # 只看报告（dry-run）
    python tools/fix_hymn_titles_from_pdf.py --apply    # 落盘：改目录名 + 改库
"""
import argparse
import json
import os
import re
import sqlite3
import sys

import pymupdf

ROOT_DEFAULT = 'data'
DB_DEFAULT = os.path.join('data', 'tjc_hymn.db')
MAP_DART = os.path.join('hymn_app', 'lib', 'data', 'chinese_convert_map.dart')

KEEP_PUNCT = set(',.!?，。！？、；：:;（）()「」『』《》—…·-~ ')
TRAIL_PUNCT_RE = re.compile(r'[,.!?，。！？]+$')


def load_simplified_map():
    """从 Dart 映射表解析「繁→简」单字表（仅用于同步 hymn_category 里的简体标题）"""
    out = {}
    try:
        with open(MAP_DART, encoding='utf-8') as fh:
            text = fh.read()
    except OSError:
        return out
    m = re.search(r'kToSimplifiedByChar\s*=\s*\{(.*?)\};', text, re.S)
    if not m:
        return out
    for k, v in re.findall(r"'(.+?)'\s*:\s*'(.+?)'", m.group(1)):
        out[k] = v
    return out


def to_simplified(text, mapping):
    return ''.join(mapping.get(ch, ch) for ch in text)


def clean_title(raw):
    """PDF 标题行 → 干净标题（去编号/甲乙/空格/杂字）"""
    s = raw.strip()
    s = re.sub(r'^\s*\d+\s*[（(]?[甲乙]?[）)]?\s*', '', s)
    s = re.sub(r'\s*\d+\s*[（(]?[甲乙]?[）)]?\s*$', '', s)
    s = re.sub(r'[（(][甲乙][）)]', '', s)
    kept = []
    for ch in s:
        if '\u4e00' <= ch <= '\u9fff' or (ch.isascii() and ch.isalnum()) or ch in KEEP_PUNCT:
            kept.append(ch)
    return ''.join(kept).replace(' ', '').strip()


def with_variant(base, hymn_number):
    """甲/乙变体：`<基体><(甲)/(乙)>`，标点放到最后"""
    if '_' not in hymn_number:
        return base
    suffix = hymn_number.split('_', 1)[1]
    mark = {'a': '(甲)', 'b': '(乙)'}.get(suffix.lower(), '(%s)' % suffix)
    m = TRAIL_PUNCT_RE.search(base)
    if m:
        return base[:m.start()] + mark + m.group(0)
    return base + mark


def strip_for_folder(title):
    """目录名片段：去标点、`(甲)`→`甲`，只留汉字 / ASCII 字母数字"""
    s = title.replace('(甲)', '甲').replace('(乙)', '乙')
    s = s.replace('（甲）', '甲').replace('（乙）', '乙')
    return ''.join(ch for ch in s if ('\u4e00' <= ch <= '\u9fff') or (ch.isascii() and ch.isalnum()))


def pdf_title(pdf_path):
    doc = pymupdf.open(pdf_path)
    text = doc[0].get_text()
    doc.close()
    for line in text.splitlines():
        t = clean_title(line)
        if len(re.findall(r'[\u4e00-\u9fff]', t)) >= 2:
            return t
    return ''


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--db', default=DB_DEFAULT)
    ap.add_argument('--root', default=ROOT_DEFAULT)
    ap.add_argument('--apply', action='store_true')
    args = ap.parse_args()

    con = sqlite3.connect(args.db)
    rows = con.execute(
        'SELECT id, hymn_number, title, numbered_png_path, staff_png_path, '
        'chord_png_path, chord_png2_path, numbered_img_path, staff_img_path, audio_versions '
        'FROM tjc_hymn ORDER BY id').fetchall()

    changes = []
    for r in rows:
        (rid, num, title, numbered, staff, chord, chord2, numimg, staffimg, audio_ver) = r
        if not numbered:
            continue
        folder_rel = os.path.dirname(numbered.replace('/', os.sep))
        pdf = os.path.join(args.root, folder_rel, '%s_简谱.pdf' % num)
        if not os.path.isfile(pdf):
            continue
        new_title = with_variant(pdf_title(pdf), num)
        if not new_title:
            continue
        old_folder = os.path.basename(folder_rel)
        seq = old_folder.split('_', 1)[0]
        new_folder = '%s_%s%s' % (seq, num, strip_for_folder(new_title))
        changes.append({
            'id': rid, 'num': num, 'old_title': title, 'new_title': new_title,
            'old_folder': old_folder, 'new_folder': new_folder,
            'folder_rel': folder_rel, 'row': r,
        })

    title_changed = [c for c in changes if c['new_title'] != c['old_title']]
    folder_changed = [c for c in changes if c['new_folder'] != c['old_folder']]
    print('titles to fix: %d / folder renames: %d' % (len(title_changed), len(folder_changed)))
    for c in title_changed:
        flag = ' +RENAME' if c['new_folder'] != c['old_folder'] else ''
        print('  #%-6s %r -> %r%s' % (c['num'], c['old_title'], c['new_title'], flag))
    for c in folder_changed:
        print('  DIR %s -> %s' % (c['old_folder'], c['new_folder']))

    if not args.apply:
        return 0

    # 1) 目录改名（目标已存在则跳过）
    renamed = {}
    for c in folder_changed:
        src = os.path.join(args.root, c['folder_rel'])
        dst = os.path.join(args.root, os.path.dirname(c['folder_rel']), c['new_folder'])
        if os.path.exists(dst):
            print('[SKIP] 目标目录已存在：%s' % dst)
            continue
        os.rename(src, dst)
        renamed[c['id']] = (c['old_folder'], c['new_folder'])
    print('renamed dirs:', len(renamed))

    # 2) 回写 DB（标题 + 路径前缀）
    simp = load_simplified_map()
    for c in changes:
        rid = c['id']
        title = c['new_title']
        old_folder, new_folder = c['old_folder'], c['new_folder']
        if rid in renamed:
            old_folder, new_folder = renamed[rid]
        r = c['row']
        numbered, staff, chord, chord2, numimg, staffimg, audio_ver = r[3:]

        def fix_path(p):
            if not p or old_folder == new_folder:
                return p
            return p.replace('%s/' % old_folder, '%s/' % new_folder, 1)

        av = audio_ver or ''
        if old_folder != new_folder and av:
            av = av.replace('/%s/' % old_folder, '/%s/' % new_folder)
        con.execute(
            'UPDATE tjc_hymn SET title=?, numbered_png_path=?, staff_png_path=?, chord_png_path=?, '
            'chord_png2_path=?, numbered_img_path=?, staff_img_path=?, audio_versions=? WHERE id=?',
            (title, fix_path(numbered), fix_path(staff), fix_path(chord), fix_path(chord2),
             fix_path(numimg), fix_path(staffimg), av, rid))
    con.commit()

    # 3) hymn_category.hymns JSON 里的简体标题
    if title_changed:
        by_num = {c['num']: c['new_title'] for c in title_changed}
        updated_cats = 0
        for cid, raw in con.execute('SELECT id, hymns FROM hymn_category').fetchall():
            try:
                arr = json.loads(raw)
            except (TypeError, ValueError):
                continue
            touched = False
            new_arr = []
            for item in arr:
                new_item = {}
                for k, v in item.items():
                    num = str(v)
                    if num in by_num:
                        new_item[to_simplified(by_num[num], simp)] = v
                        touched = True
                    else:
                        new_item[k] = v
                new_arr.append(new_item)
            if touched:
                con.execute('UPDATE hymn_category SET hymns=? WHERE id=?',
                            (json.dumps(new_arr, ensure_ascii=False), cid))
                updated_cats += 1
        con.commit()
        print('hymn_category updated:', updated_cats)
    con.close()
    print('done')
    return 0


if __name__ == '__main__':
    sys.exit(main())
