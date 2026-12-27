"""测试隔离护栏（2026-12-27 迁入 EchoHymn 时新增）

背景：`crawler_core` 的写入型函数默认参数会落到 `config.DB_PATH` / `config.SAVE_ROOT`
（= EchoHymn 的真实数据 `data/tjc_hymn.db` / `data/Hymn_Downloads`）。2026-12-27 迁入当天
`test_audio_duration.py` 曾漏 mock 一个写库步骤，真实流水线解析了 474 份 PDF 并往真实库
写了 5 张表（33 s，+4.1 MB）—— 该步骤（简谱曲谱）现已整体移除，护栏继续保留以防再犯。

本 conftest 在整个测试会话前后比对 `data/tjc_hymn.db` 的大小与修改时间：**被改动即视为
测试失败**（exitstatus≠0），并提示恢复命令。用例若确需写库，必须传 `db_path=` 或 monkeypatch。
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if ROOT not in sys.path:
    sys.path.insert(0, ROOT)

from crawler_core import config  # noqa: E402

_BEFORE = None


def _stat_db():
    try:
        st = os.stat(config.DB_PATH)
        return (st.st_size, int(st.st_mtime))
    except OSError:
        return None


def pytest_sessionstart(session):
    global _BEFORE
    _BEFORE = _stat_db()


def pytest_sessionfinish(session, exitstatus):
    after = _stat_db()
    if _BEFORE is not None and after != _BEFORE:
        print("\n" + "!" * 70)
        print("⚠️  [测试护栏] data/tjc_hymn.db 在测试期间被改动！")
        print(f"    前: {_BEFORE}  后: {after}")
        print("    请检查用例隔离（传 db_path= 或 monkeypatch DB_PATH / 相关函数），")
        print("    并执行 `git checkout -- data/tjc_hymn.db` 恢复真实库。")
        print("!" * 70)
        if session.exitstatus == 0:
            session.exitstatus = 1
