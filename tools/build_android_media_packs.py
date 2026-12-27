#!/usr/bin/env python3
"""素材包生成（Android installer 数据包 / Windows 安装包数据包，2026-12-11 统一口径）

三类型共 **5 个 zip**（Windows 与 Android 用同一套产物）：

  scores-all.zip                     扫描图（简谱 + 五线谱 PNG，948 个，单包不拆）
  piano-0-237.zip  piano-238-474.zip    钢琴音频（237 + 237 条，保持原口径）
  vocal-part1.zip  vocal-part2.zip      人声「全量」（按**体积**约对半，不按编号切）
  chords-all.zip                     和弦谱图片（2026-12-21：每首 1 张、少数 2 页；已去水印 + 裁白边）

人声全量 = 人聲版 ∪ 四部合唱版 ∪ 四部合唱-1~4部版 ∪（无对应四部合唱-N部版时的）合唱-N部版
           ∪ 7 首「云端无演唱录音」的鋼琴音源替代，并做**同曲内容去重**：
`合唱-N部版` 与 `四部合唱-N部版` 是同一音频的两套命名（实测 135 组字节级重复；
第 234 首的 `四部合唱-1部版` 还与 `四部合唱版` 同字节），去重后 648 个 / ≈1.15 GB。

zip 内路径 = DB 的 `Hymn_Downloads/<目录>/<文件名>`：App 按 DB 路径取文件，**必须原样保留**
（不能按内容哈希改成单一副本，否则部分曲目会「有记录无文件」）。
音频用 `ZIP_STORED`（已压缩格式，不重复压缩）；首条目 `ECHOHYMN-MANIFEST.json`（逐文件 sha256）。

用法：
    python tools/build_android_media_packs.py --out installer/output/android
    python tools/build_android_media_packs.py --kind vocal      # 只重建人声两包
"""

import argparse
import datetime
import hashlib
import json
import os
import sqlite3
import sys
import zipfile

# 人声版 7 首「云端无原版 → 用鋼琴版替代」的编号（ANDROID_PLAN §1.4 ⑤）
# 2026-12-26：103 / 107 已由公众号合集补入 人聲版（tools/wechat_album_fetch.py），不再走鋼琴替代
VOCAL_PIANO_FALLBACK = {
    '178', '255', '268', '274_b', '308', '386', '387',
}
# 人声版 1 首「四部合唱版替代」（2026-12-27：`3` 已补入原版 人聲版）
VOCAL_CHOIR_FALLBACK = {'389'}
# 整曲四部合唱版（优先级最高，替代音源只取它）
VOCAL_CHOIR_VERSION = '四部合唱版'
# 钢琴版互补音源（2026-12-27 起为空：第 249 首已补入原版 鋼琴版，见 tools/wechat_album_fetch.py）
PIANO_VOCAL_FALLBACK = set()


def load_rows(db_path):
    con = sqlite3.connect(db_path)
    con.row_factory = sqlite3.Row
    rows = con.execute(
        'SELECT id, hymn_number, title, audio_versions, '
        'numbered_png_path, staff_png_path, chord_png_path, chord_png2_path '
        'FROM tjc_hymn ORDER BY id'
    ).fetchall()
    con.close()
    return rows


def parse_versions(text):
    if not text:
        return {}
    try:
        value = json.loads(text)
    except (TypeError, ValueError):
        return {}
    return {str(k): str(v) for k, v in value.items() if v} if isinstance(value, dict) else {}


def choir_rank(version):
    """合唱类版本取用优先级：整曲 > 四部合唱-N部版 > 合唱-N部版（同曲去重时保留前者）"""
    if version == VOCAL_CHOIR_VERSION:
        return 0
    if version.startswith('四部合唱-'):
        return 1
    if version.startswith('合唱-'):
        return 2
    return 3


def sha256_file(path, chunk=1 << 20):
    digest = hashlib.sha256()
    with open(path, 'rb') as fh:
        while True:
            block = fh.read(chunk)
            if not block:
                break
            digest.update(block)
    return digest.hexdigest()


def load_checksums(src_root, rel_dir):
    """读取原始素材目录的 checksums.json（`{文件名: sha256}`），无则返回空表。"""
    path = os.path.join(src_root, rel_dir.replace('/', os.sep), 'checksums.json')
    if not os.path.isfile(path):
        return {}
    try:
        with open(path, 'r', encoding='utf-8') as fh:
            data = json.load(fh)
        if isinstance(data, list):
            return {str(item['file']): str(item['sha256'])
                    for item in data if item.get('file') and item.get('sha256')}
    except (OSError, ValueError, KeyError):
        pass
    return {}


def digest_of(src_root, rel, cache):
    """文件 sha256（优先复用素材目录自带的 checksums.json，避免重复算 1.2 GB）"""
    arc = rel.replace('\\', '/')
    rel_dir = os.path.dirname(arc)
    if rel_dir not in cache:
        cache[rel_dir] = load_checksums(src_root, rel_dir)
    cached = cache[rel_dir].get(os.path.basename(arc))
    if cached:
        return cached
    return sha256_file(os.path.join(src_root, rel.replace('/', os.sep)))


def pick_files(row, kind, src_root, cache):
    """返回该首在 [kind] 下要打包的相对路径列表（只取真实存在的文件）。"""
    versions = parse_versions(row['audio_versions'])
    if kind == 'scores':
        return [p for p in (row['numbered_png_path'], row['staff_png_path']) if p]
    if kind == 'chords':
        # 2026-12-21：和弦谱图片（每首 1 张；少数诗歌 2 页）—— 来自「1-469和弦.pdf」
        return [p for p in (row['chord_png_path'], row['chord_png2_path']) if p]

    num = row['hymn_number']
    if kind == 'piano':
        out = [rel for v, rel in versions.items() if '鋼琴' in v]
        if num in PIANO_VOCAL_FALLBACK:
            out += [rel for v, rel in versions.items() if '人聲' in v]
        return out

    # ---- vocal：全量人声 + 7 首鋼琴音源替代，同曲内容去重 ----
    ordered = [rel for v, rel in versions.items() if '人聲' in v]
    if num in VOCAL_PIANO_FALLBACK:
        ordered += [rel for v, rel in versions.items() if '鋼琴' in v]
    choir = sorted(((v, rel) for v, rel in versions.items() if '合唱' in v),
                   key=lambda kv: choir_rank(kv[0]))
    ordered += [rel for _v, rel in choir]

    out, seen = [], set()
    for rel in ordered:
        if not os.path.isfile(os.path.join(src_root, rel.replace('/', os.sep))):
            continue
        digest = digest_of(src_root, rel, cache)
        if digest in seen:      # 同曲同内容（`合唱-N部版` == `四部合唱-N部版` 等）
            continue
        seen.add(digest)
        out.append(rel)
    return out


def collect_entries(rows, kind, src_root):
    """按类别汇总打包条目：(zip 内路径, 绝对路径, sha256, 字节数)"""
    cache = {}
    entries = []
    for row in rows:
        for rel in pick_files(row, kind, src_root, cache):
            abs_path = os.path.join(src_root, rel.replace('/', os.sep))
            if not os.path.isfile(abs_path):
                continue
            arc = rel.replace('\\', '/')
            entries.append((arc, abs_path, digest_of(src_root, rel, cache),
                            os.path.getsize(abs_path)))
    return entries


def split_by_size(entries, parts):
    """按**体积**均分（不按编号切）：累加到总量 1/parts 就换下一个包"""
    total = sum(e[3] for e in entries)
    target = total / parts
    buckets = [[] for _ in range(parts)]
    acc, idx = 0, 0
    for e in entries:
        if idx < parts - 1 and acc >= target:
            idx += 1
        buckets[idx].append(e)
        acc += e[3]
    return buckets


def write_pack(name, kind, entries, out_dir, extra=None):
    """生成 <name>.zip；首条目为 `ECHOHYMN-MANIFEST.json`（逐文件哈希）"""
    zip_path = os.path.join(out_dir, name + '.zip')
    manifest_path = os.path.join(out_dir, name + '.json')

    manifest = {
        'name': name,
        'kind': kind,
        'generated': datetime.datetime.now().isoformat(timespec='seconds'),
        'files': [{'path': a, 'sha256': d, 'bytes': n} for a, _p, d, n in entries],
    }
    if extra:
        manifest.update(extra)
    total = sum(e[3] for e in entries)

    with zipfile.ZipFile(zip_path, 'w', zipfile.ZIP_STORED, allowZip64=True) as zf:
        # **第一个条目**写清单：App 侧只需读第一条即可拿到全部哈希
        zf.writestr('ECHOHYMN-MANIFEST.json',
                    json.dumps(manifest, ensure_ascii=False, indent=2))
        for arcname, abs_path, _digest, _size in entries:
            zf.write(abs_path, arcname)

    summary = {
        'name': name,
        'kind': kind,
        'files': len(entries),
        'bytes': total,
        'sha256': sha256_file(zip_path),
        'manifest': 'ECHOHYMN-MANIFEST.json',
    }
    if extra:
        for k, v in extra.items():
            if k != 'files':
                summary[k] = v
    with open(manifest_path, 'w', encoding='utf-8') as fh:
        json.dump(summary, fh, ensure_ascii=False, indent=2)
    print('[OK] %-22s files=%-5d %7.1f MB  sha256=%s'
          % (name, len(entries), total / 1024 / 1024, summary['sha256'][:16]))
    return zip_path, summary


# 旧口径（三类 × 两半）的包名：切换方案后要清掉，避免 installer 里同时存在两套
LEGACY_PACKS = (
    'scores-0-237', 'scores-238-474',
    'vocal-0-237', 'vocal-238-474',
)


def remove_legacy_packs(out_dir):
    for name in LEGACY_PACKS:
        for ext in ('.zip', '.json'):
            path = os.path.join(out_dir, name + ext)
            if os.path.isfile(path):
                os.remove(path)
                print('[DEL] 旧口径产物已删除：%s%s' % (name, ext))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--db', default=os.path.join('data', 'tjc_hymn.db'))
    parser.add_argument('--src-root', default='data')
    parser.add_argument('--out', default=os.path.join('installer', 'output', 'android'))
    parser.add_argument('--mid', type=int, default=237,
                        help='钢琴包的前半首数（默认 237 → 0-237 / 238-474，保持原口径）')
    parser.add_argument('--vocal-parts', type=int, default=2,
                        help='人声全量按体积拆几个包（默认 2）')
    parser.add_argument('--kind', choices=('scores', 'piano', 'vocal', 'chords', 'all'),
                        default='all',
                        help='只重建某一类数据包（默认 all）。'
                             '单类重建时 **不** 覆盖 SHA256SUMS.txt（其余包未重建，行会缺失）')
    args = parser.parse_args()

    if not os.path.isfile(args.db):
        print('[FAIL] 数据库不存在：%s' % args.db)
        return 1
    os.makedirs(args.out, exist_ok=True)

    rows = load_rows(args.db)
    total = len(rows)
    mid = min(args.mid, total)
    print('曲目 %d 首｜扫描图单包｜钢琴 %d/%d｜人声按体积 %d 包'
          % (total, mid, total - mid, args.vocal_parts))

    packs = []
    if args.kind in ('scores', 'all'):
        entries = collect_entries(rows, 'scores', args.src_root)
        packs.append(write_pack('scores-all', 'scores', entries, args.out,
                                {'range': [0, total], 'split': 'single'}))

    if args.kind in ('piano', 'all'):
        halves = ((rows[:mid], 'piano-0-%d' % mid, [0, mid]),
                  (rows[mid:], 'piano-%d-%d' % (mid + 1, total), [mid + 1, total]))
        for part, name, rng in halves:
            if not part:
                continue
            entries = collect_entries(part, 'piano', args.src_root)
            packs.append(write_pack(name, 'piano', entries, args.out,
                                    {'range': rng, 'split': 'by-index'}))

    if args.kind in ('vocal', 'all'):
        parts = max(1, args.vocal_parts)
        buckets = split_by_size(collect_entries(rows, 'vocal', args.src_root), parts)
        for i, bucket in enumerate(buckets, 1):
            packs.append(write_pack('vocal-part%d' % i, 'vocal', bucket, args.out,
                                    {'split': 'by-size', 'part': i, 'parts': parts}))

    if args.kind in ('chords', 'all'):
        # 2026-12-21：和弦谱（单包；去水印 + 裁白边后的 1-bit PNG，体积很小）
        entries = collect_entries(rows, 'chords', args.src_root)
        packs.append(write_pack('chords-all', 'chords', entries, args.out,
                                {'split': 'single'}))

    if args.kind == 'all':
        remove_legacy_packs(args.out)

    if args.kind != 'all':
        print('[SKIP] --kind %s：未改写 SHA256SUMS.txt（请手工同步该类各包；'
              '其余包未重建，哈希保持不变）' % args.kind)
        return 0

    sums = []
    for path, manifest in packs:
        sums.append('%s  %s' % (manifest['sha256'], os.path.basename(path)))
    with open(os.path.join(args.out, 'SHA256SUMS.txt'), 'w',
              encoding='utf-8-sig') as fh:
        fh.write('\n'.join(sums) + '\n')
    print('[OK] SHA256SUMS.txt 已生成（%d 个包）' % len(packs))
    return 0


if __name__ == '__main__':
    sys.exit(main())
