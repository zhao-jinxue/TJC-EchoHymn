#!/usr/bin/env python3
"""Android installer 数据包生成（2026-11-13 用户定稿）

把 `data/Hymn_Downloads` 按**三类 × 两半**打成 6 个 zip（每个 < 2 GB，便于传输）：

  scores-0-237.zip   / scores-238-474.zip    简谱 + 五线谱 PNG
  vocal-0-237.zip    / vocal-238-474.zip     人聲版 + 3/389 四部合唱 + 9 首鋼琴替代
  piano-0-237.zip    / piano-238-474.zip     鋼琴版 + 249 人聲替代

zip 内路径 = DB 的 `Hymn_Downloads/<目录>/<文件名>`（与 App 导入白名单完全一致）。
音频为已压缩格式，使用 `ZIP_STORED`（不重复压缩、速度最快）。

用法：
    python tools/build_android_media_packs.py --out installer/output/android
"""

import argparse
import hashlib
import json
import os
import sqlite3
import sys
import zipfile

# 人声版 9 首「云端无原版 → 用鋼琴版替代」的编号（ANDROID_PLAN §1.4 ⑤）
VOCAL_PIANO_FALLBACK = {
    '103', '107', '178', '255', '268', '274_b', '308', '386', '387',
}
# 人声版 2 首「四部合唱版替代」
VOCAL_CHOIR_FALLBACK = {'3', '389'}
# 替代音源**只取整曲的 `四部合唱版`**（不取 `四部合唱-N部版` 单声部伴奏）
# 2026-12-04（NG-12）：原实现用 `'合唱' in version` → 把 389 的 4 个分部版也打进 vocal 包，
# 使 vocal 形态 `voiceVersions.length = 5` → 播放条出现设计外的 `👥`（§1.4：单音频版无版本切换）。
VOCAL_CHOIR_VERSION = '四部合唱版'
# 钢琴版 1 首「人聲版替代」
PIANO_VOCAL_FALLBACK = {'249'}


def load_rows(db_path):
    con = sqlite3.connect(db_path)
    con.row_factory = sqlite3.Row
    rows = con.execute(
        'SELECT id, hymn_number, title, audio_versions, '
        'numbered_png_path, staff_png_path FROM tjc_hymn ORDER BY id'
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


def pick_files(row, kind):
    """返回该首在该类别下要打包的相对路径列表（只取真实存在的文件）。"""
    paths = []
    versions = parse_versions(row['audio_versions'])
    if kind == 'scores':
        for col in ('numbered_png_path', 'staff_png_path'):
            p = row[col]
            if p:
                paths.append(p)
        return paths

    num = row['hymn_number']
    for version, rel in versions.items():
        if kind == 'piano':
            if '鋼琴' in version:
                paths.append(rel)
        else:  # vocal
            if '人聲' in version:
                paths.append(rel)
    if kind == 'piano' and num in PIANO_VOCAL_FALLBACK:
        for version, rel in versions.items():
            if '人聲' in version:
                paths.append(rel)
    if kind == 'vocal':
        if num in VOCAL_CHOIR_FALLBACK:
            for version, rel in versions.items():
                # 只收整曲 `四部合唱版`（`3_四部合唱版.m4a` / `389_四部合唱版.m4a`）；
                # `四部合唱-1..4部版` 是单声部伴奏，不属于「单音频版」口径 → 不打包（NG-12）
                if version == VOCAL_CHOIR_VERSION:
                    paths.append(rel)
        if num in VOCAL_PIANO_FALLBACK:
            for version, rel in versions.items():
                if '鋼琴' in version:
                    paths.append(rel)
    return paths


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


def build_pack(rows, kind, half, start, end, src_root, out_dir):
    """生成 <kind>-<start>-<end>.zip；首条目为 `ECHOHYMN-MANIFEST.json`（逐文件哈希）。"""
    name = '%s-%d-%d' % (kind, start, end)
    zip_path = os.path.join(out_dir, name + '.zip')
    manifest_path = os.path.join(out_dir, name + '.json')

    entries = []  # (arcname, abs_path, sha256, bytes)
    checksum_cache = {}
    for row in rows[half[0]:half[1]]:
        for rel in pick_files(row, kind):
            abs_path = os.path.join(src_root, rel.replace('/', os.sep))
            if not os.path.isfile(abs_path):
                continue
            arcname = rel.replace('\\', '/')
            rel_dir = os.path.dirname(arcname)
            if rel_dir not in checksum_cache:
                checksum_cache[rel_dir] = load_checksums(src_root, rel_dir)
            digest = checksum_cache[rel_dir].get(os.path.basename(arcname))
            if not digest:
                digest = sha256_file(abs_path)
            entries.append((arcname, abs_path, digest, os.path.getsize(abs_path)))

    manifest = {
        'name': name,
        'kind': kind,
        'range': [start, end],
        'generated': __import__('datetime').datetime.now().isoformat(timespec='seconds'),
        'files': [{'path': a, 'sha256': d, 'bytes': n} for a, _p, d, n in entries],
    }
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
        'range': [start, end],
        'files': len(entries),
        'bytes': total,
        'sha256': sha256_file(zip_path),
        'manifest': 'ECHOHYMN-MANIFEST.json',
    }
    with open(manifest_path, 'w', encoding='utf-8') as fh:
        json.dump(summary, fh, ensure_ascii=False, indent=2)
    print('[OK] %-22s files=%-5d %7.1f MB  sha256=%s'
          % (name, len(entries), total / 1024 / 1024, summary['sha256'][:16]))
    return zip_path, summary


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--db', default=os.path.join('data', 'tjc_hymn.db'))
    parser.add_argument('--src-root', default='data')
    parser.add_argument('--out', default=os.path.join('installer', 'output', 'android'))
    parser.add_argument('--mid', type=int, default=237,
                        help='前半首数（默认 237 → 0-237 / 238-474）')
    parser.add_argument('--kind', choices=('scores', 'vocal', 'piano', 'all'),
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
    print('曲目 %d 首 → 前半 1..%d / 后半 %d..%d' % (total, mid, mid + 1, total))

    packs = []
    kinds = ('scores', 'vocal', 'piano') if args.kind == 'all' else (args.kind,)
    for kind in kinds:
        # 命名按用户口径：前半 0-237（对应 id 1..237）/ 后半 238-474
        packs.append(build_pack(rows, kind, (0, mid), 0, mid, args.src_root, args.out))
        packs.append(build_pack(rows, kind, (mid, total), mid + 1, total,
                                args.src_root, args.out))

    if args.kind != 'all':
        print('[SKIP] --kind %s：未改写 SHA256SUMS.txt（请手工同步该类两行；'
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
