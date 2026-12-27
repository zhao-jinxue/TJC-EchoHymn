#!/usr/bin/env python3
"""crawler_core/loudness.py — 下载音频的「响度归一化」接入（复用 EchoHymn 实现）

为什么不自建一套：EchoHymn 已有唯一实现 `tools/normalize_audio_loudness.py`
（目标 −15 LUFS / 真峰值 −1 dBFS / 单文件最大提升 +12 dB / |增益| < 0.3 dB 跳过），
本模块只做**参数适配 + 增量调用**，避免出现「两套归一化口径」。

背景：官网原始音频响度约 −23 LUFS，而 App 内既有音频已归一化到 ≈ −15 LUFS
→ 爬虫下载的新音频必须归一化，否则新旧音频听感不一致（用户反馈过的
「音量只能开到一半 / 车载听感忽大忽小」即源于此）。

- `measure`：只量测（`ffmpeg ebur128=peak=true`），报告 → `hymn_crawler/data/loudness_report.json`；
- `apply`：按报告施加增益并重编码（m4a→AAC 192k `+faststart` / mp3→LAME 192k），
  原文件先移到 `_shots/audio_orig/`（与 EchoHymn 既有备份同址）；失败自动回滚该文件；
- **幂等**：已达标的文件 |gain| < 0.3 dB 会被跳过，可反复重跑；
- **增量**：`dirs=[...]` 只处理指定目录名前缀（本次新下载的那几首），不必扫全库。

用法（cwd 任意，建议在仓库根或 `hymn_crawler/` 下执行）：

    python -m crawler_core.loudness                  # 全库：measure + apply
    python -m crawler_core.loudness --only 001 389   # 只处理这些目录名前缀
    python -m crawler_core.loudness --measure-only   # 只量测，不改文件

程序化入口：`from crawler_core.loudness import run`（`crawler_api.py --step 14` 用它）
"""
import argparse
import os
import re
import subprocess
import sys

from .config import DATA_DIR, REPO_ROOT, SAVE_ROOT

# EchoHymn 侧唯一实现（目标 LUFS / 限幅 / 备份目录都在那边定义，此处不重复）
NORMALIZE_TOOL = os.path.join(REPO_ROOT, "tools", "normalize_audio_loudness.py")
REPORT = os.path.join(DATA_DIR, "loudness_report.json")
BACKUP_DIR = os.path.join(REPO_ROOT, "_shots", "audio_orig")

_RE_MEASURE = re.compile(r"待测音频:\s*(\d+)\s*个")
_RE_APPLY = re.compile(r"完成：成功\s*(\d+)\s*/\s*失败\s*(\d+)")
_TAIL_LINES = 25


def _cmd(action, only=None, target=None, ffmpeg=None):
    """拼装 EchoHymn 归一化工具的命令行（参数口径只在此处维护）"""
    cmd = [sys.executable, NORMALIZE_TOOL, action,
           "--root", SAVE_ROOT, "--report", REPORT, "--backup", BACKUP_DIR]
    if target is not None:
        cmd += ["--target", str(target)]
    if ffmpeg:
        cmd += ["--ffmpeg", ffmpeg]
    if only:
        cmd += ["--only", *[str(s) for s in only]]
    return cmd


def _run_tool(cmd):
    """执行外部工具并回显输出尾部；返回 (returncode, 完整输出)"""
    proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="ignore")
    text = (proc.stdout or "") + (proc.stderr or "")
    lines = [ln for ln in text.splitlines() if ln.strip()]
    for ln in lines[-_TAIL_LINES:]:
        print("   " + ln)
    return proc.returncode, text


def run(dirs=None, apply=True, target=None, ffmpeg=None):
    """对 `data/Hymn_Downloads`（或其子集）做响度归一化。

    dirs: 目录名前缀列表（如 `["001", "051_51_a"]`）；None / 空列表 = 全库
    apply: True = measure 后立即 apply；False = 只量测（不改文件）
    target: 目标 Integrated LUFS（None = 沿用 EchoHymn 默认 −15）
    返回: {"measured": 量测条数, "applied": 施加成功条数, "failed": 失败条数, "report": 报告路径}
    """
    if not os.path.isfile(NORMALIZE_TOOL):
        raise SystemExit(f"❌ 找不到归一化工具：{NORMALIZE_TOOL}")
    os.makedirs(DATA_DIR, exist_ok=True)
    only = [str(d) for d in dirs] if dirs else None

    rc, out = _run_tool(_cmd("measure", only, target, ffmpeg))
    m = _RE_MEASURE.search(out)
    measured = int(m.group(1)) if m else 0
    if rc != 0:
        print(f"⚠️ 响度量测失败（返回码 {rc}），跳过归一化")
        return {"measured": measured, "applied": 0, "failed": 0, "report": REPORT}
    if not apply:
        return {"measured": measured, "applied": 0, "failed": 0, "report": REPORT}

    rc, out = _run_tool(_cmd("apply", only, target, ffmpeg))
    m = _RE_APPLY.search(out)
    applied, failed = (int(m.group(1)), int(m.group(2))) if m else (0, 0 if rc == 0 else -1)
    if rc != 0 and failed == 0:
        failed = -1  # 未知失败（工具异常退出）
    return {"measured": measured, "applied": applied, "failed": failed, "report": REPORT}


def main():
    ap = argparse.ArgumentParser(description="音频响度归一化（复用 EchoHymn tools/normalize_audio_loudness.py）")
    ap.add_argument("--only", nargs="*", default=None,
                    help="只处理这些目录名前缀（如 001 389）；省略=全库")
    ap.add_argument("--measure-only", action="store_true", help="只量测不施加（不改任何音频文件）")
    ap.add_argument("--target", type=float, default=None, help="目标 LUFS（默认沿用 −15）")
    ap.add_argument("--ffmpeg", default="", help="ffmpeg 路径（默认 _shots/ffmpeg/ffmpeg.exe 或 PATH）")
    args = ap.parse_args()

    print(f"🎚️ 响度归一化：root={SAVE_ROOT}")
    print(f"   报告={REPORT} | 备份={BACKUP_DIR}")
    summary = run(dirs=args.only, apply=not args.measure_only,
                  target=args.target, ffmpeg=args.ffmpeg or None)
    print(f"🎚️ 量测 {summary['measured']} 条 | 施加 {summary['applied']} 条 | 失败 {summary['failed']} 条")
    return 0 if summary["failed"] == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
