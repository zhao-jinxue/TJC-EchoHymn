# -*- coding: utf-8 -*-
"""组装安装载荷暂存区（**仅主程序**）：素材改由 5 个数据包（zip）随安装包分发

用法: python prepare_staging.py <release目录> <staging主程序目录>

- 主程序区: release 根下除 `data/Hymn_Downloads` 之外的文件全量收录
  （排除 logs、state.json 运行产物；含 data/tjc_hymn.db 与 Flutter 运行时资产）
- 素材**不再进载荷**（2026-12-11）：安装程序把 installer/output/android 的
  5 个 `*.zip` 复制到 `{localappdata}\\EchoHymn\\packs` 并解压到
  `{localappdata}\\EchoHymn\\data`（包内已含 `Hymn_Downloads/` 前缀）
"""
import os
import shutil
import sys

SKIP_ROOT = {"logs", "state.json"}

#: 素材目录（相对 data/）：不进载荷，改由数据包提供
MEDIA_PREFIX = "hymn_downloads/"


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    rel_dir = os.path.abspath(sys.argv[1])
    stage_main = os.path.abspath(sys.argv[2])

    if os.path.exists(stage_main):
        shutil.rmtree(stage_main)
    os.makedirs(stage_main)

    n = size = 0
    skipped_media = 0
    has_db = False
    for root, _, files in os.walk(rel_dir):
        for f in files:
            src = os.path.join(root, f)
            rel = os.path.relpath(src, rel_dir).replace("\\", "/")
            top = rel.split("/", 1)[0].lower()
            if top == "data":
                sub = rel[len("data/"):].lower()
                # 素材（扫描图 / 音频）由 5 个数据包提供，不进主载荷
                if sub.startswith(MEDIA_PREFIX):
                    skipped_media += 1
                    continue
            elif top in {s.lower() for s in SKIP_ROOT}:
                continue
            dst = os.path.normpath(os.path.join(stage_main, rel))
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copy2(src, dst)
            n += 1
            size += os.path.getsize(src)
            if rel.lower() == "data/tjc_hymn.db":
                has_db = True

    print(f"STAGING_OK 主程序 文件数: {n}  合计: {size / 2**20:.1f} MB -> {stage_main}")
    print(f"STAGING_SKIP 素材（由数据包提供）: {skipped_media} 个")

    # 防御：数据库必须进载荷，否则装完打不开（此前只靠“目录看起来对”判断）
    if not has_db:
        print("STAGING_FAIL 暂存区缺少 data/tjc_hymn.db —— release 目录不完整？")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
