# -*- coding: utf-8 -*-
r"""EchoHymn 安装载荷打包：staging 目录 -> 7z（**不加密**）

用法: python make_payload.py <staging目录> <输出.7z>

2026-12-11：素材改由 5 个**明文** zip 数据包随安装包分发（素材非敏感），
主载荷也一并改为不加密——`echohymn.iss` 的 `ExtractArchive` 密码参数传空串。
"""
import os
import sys

import py7zr


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    staging = os.path.abspath(sys.argv[1])
    out = os.path.abspath(sys.argv[2])
    if not os.path.isdir(staging):
        print("staging 不存在:", staging)
        return 2
    if os.path.exists(out):
        os.remove(out)

    n, total = 0, 0
    for root, _, files in os.walk(staging):
        for f in files:
            n += 1
            total += os.path.getsize(os.path.join(root, f))
    print(f"载荷文件数: {n}  合计: {total / 2**20:.1f} MB")

    # 主载荷基本不可压缩：低档位 preset 提速，体积几乎不变。
    # 注意：必须逐文件写入且不写目录条目/"." 根条目——Inno is7zxa 解包
    # FullPaths=True 时遇 "." 根条目会报 0x80070005（实测），平铺文件列表最稳。
    with py7zr.SevenZipFile(out, mode="w", password=None, header_encryption=False,
                            filters=[{"id": py7zr.FILTER_LZMA2, "preset": 1}]) as z:
        for rel in sorted(os.path.relpath(os.path.join(r, f), staging).replace("\\", "/")
                          for r, _, fs in os.walk(staging) for f in fs):
            z.write(os.path.join(staging, rel.replace("/", os.sep)), arcname=rel)
    print(f"PAYLOAD_OK {out}  {os.path.getsize(out) / 2**20:.1f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
