#!/usr/bin/env python3
"""刷新 `data/Hymn_Downloads/<目录>/checksums.json`（响度归一化 / 新增和弦谱后必跑）。

`tools/build_android_media_packs.py` 的 `digest_of()` **优先读 checksums.json**（避免重复算 1.2 GB）——
音频被重新编码后哈希变了，不刷新会把旧哈希写进数据包清单 → 导入时全被判「校验失败」。

用法：python tools/refresh_checksums.py
"""
import hashlib
import json
import os
import sys

ROOT = os.path.join('data', 'Hymn_Downloads')


def sha256_file(path, chunk=1 << 20):
    h = hashlib.sha256()
    with open(path, 'rb') as fh:
        while True:
            b = fh.read(chunk)
            if not b:
                break
            h.update(b)
    return h.hexdigest()


def main():
    dirs = 0
    files = 0
    for dp, _dn, fn in os.walk(ROOT):
        if 'checksums.json' not in fn:
            continue
        dirs += 1
        entries = {}
        for f in fn:
            if f == 'checksums.json':
                continue
            entries[f] = sha256_file(os.path.join(dp, f))
        out = [{'file': k, 'sha256': v} for k, v in sorted(entries.items())]
        with open(os.path.join(dp, 'checksums.json'), 'w', encoding='utf-8') as fh:
            json.dump(out, fh, ensure_ascii=False, indent=2)
        files += len(out)
    print('refreshed dirs=%d files=%d' % (dirs, files))
    return 0


if __name__ == '__main__':
    sys.exit(main())
