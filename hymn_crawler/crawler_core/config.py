# crawler_core/config.py
# 全局配置
#
# 参数均可用环境变量覆盖（默认值即 §5.9.5 定稿值），便于临时调参与离线测试：
#   CRAWL_ENGINE / API_MAX_WORKERS / API_RETRIES / API_BACKOFF / API_TIMEOUT
#   API_CACHE / PROBE_URL_CHECK / PROBE_URL_WORKERS
#   DOWNLOAD_RETRIES / DOWNLOAD_BACKOFF / USE_SELENIUM_FALLBACK

import os
import sys

# ---- Windows 控制台编码兜底（2026-12-27 迁入 EchoHymn 追加）----
# 本模块与各入口输出含大量 emoji；Windows 默认 GBK（cp936）下 `print('🎚️…')` 会抛
# UnicodeEncodeError 直接中断流程（WSL 环境是 UTF-8 所以从未暴露）。统一把
# stdout/stderr 重配为 UTF-8；无法重配的环境（非文本流）静默跳过。
for _stream in (sys.stdout, sys.stderr):
    try:
        _stream.reconfigure(encoding="utf-8", errors="replace")  # type: ignore[union-attr]
    except (AttributeError, ValueError, OSError):
        pass


BASE_URL = "https://sacredmusic.tjc.org.tw"
LIST_URL = "https://sacredmusic.tjc.org.tw/hymn"

# 官网 JSON API（诗歌详情：lyrics[] 正歌 + lyrics_chorus 副歌），{no} 为诗歌编号
API_HYMN_URL = BASE_URL + "/api/hymn/{}"
# 列表接口：?page=N，每页固定 10 条（per_page 被服务端忽略）→ 48 页 474 首
API_LIST_URL = BASE_URL + "/api/hymn"
# 分类详情接口
API_CATEGORY_URL = BASE_URL + "/api/hymn/category/{}"

# ---- 路径（2026-12-27 迁入 EchoHymn 仓库：数据落点改到 EchoHymn 的 data/）----
# CRAWLER_DIR : 爬虫模块目录（<repo>/hymn_crawler）
# REPO_ROOT   : EchoHymn 仓库根目录
# PATH_BASE   : 数据库内相对路径的基准目录（= REPO_ROOT/data）；库内路径形如
#               `Hymn_Downloads/001_1頌讚獨一真神/1_鋼琴版.m4a`，与 EchoHymn 既有数据一致。
#               离线测试 / 沙箱可用环境变量 CRAWL_DATA_ROOT 覆盖该基准。
CRAWLER_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO_ROOT = os.path.dirname(CRAWLER_DIR)
PATH_BASE = os.environ.get("CRAWL_DATA_ROOT") or os.path.join(REPO_ROOT, "data")
# 兼容旧引用：audio_duration / downloader 以 SCRIPT_DIR 作相对路径基准
SCRIPT_DIR = PATH_BASE
SAVE_ROOT = os.path.join(PATH_BASE, "Hymn_Downloads")
DB_PATH = os.path.join(PATH_BASE, "tjc_hymn.db")
MAP_FILE = os.path.join(SAVE_ROOT, "url_map.txt")
# 爬虫自身产物目录（probe_report.json / final_report.txt / 简谱报告）——留在模块内
DATA_DIR = os.path.join(CRAWLER_DIR, "data")
PROBE_REPORT = os.path.join(DATA_DIR, "probe_report.json")
FINAL_REPORT = os.path.join(DATA_DIR, "final_report.txt")
# API 响应磁盘缓存（48 页 JSON ≈ 2.8 MB，纳入 git 跟踪，供离线对账/复现）
API_CACHE_DIR = os.path.join(SAVE_ROOT, "api_cache")
# 换版（整首诗被官网替换）的人工对账清单 —— sync/report 生成，人工确认后再处理
REPLACEMENT_REVIEW = os.path.join(DATA_DIR, "replacement_review.json")
# 换版「人工裁定」文件（与实体出版诗歌本核对后的结论）：keep_local = 保留本地旧版
REPLACEMENT_DECISIONS = os.path.join(DATA_DIR, "replacement_decisions.json")


def _env_int(name, default):
    """读取 int 型环境变量（非法值回落默认）"""
    try:
        return int(os.environ[name])
    except (KeyError, ValueError):
        return default


def _env_float(name, default):
    """读取 float 型环境变量（非法值回落默认）"""
    try:
        return float(os.environ[name])
    except (KeyError, ValueError):
        return default


def _env_bool(name, default):
    """读取 bool 型环境变量：1/true/yes/on 为真，0/false/no/off 为假"""
    raw = os.environ.get(name)
    if raw is None:
        return default
    return raw.strip().lower() in ("1", "true", "yes", "on")


# ---- API 客户端参数（§5.9.5）----
API_TIMEOUT = _env_int("API_TIMEOUT", 30)
API_MAX_WORKERS = _env_int("API_MAX_WORKERS", 8)
API_RETRIES = _env_int("API_RETRIES", 3)
API_BACKOFF = _env_float("API_BACKOFF", 1.5)
# 是否使用 api_cache/（True 时命中缓存不再请求；CLI --refresh-api-cache 可强制刷新）
API_CACHE = _env_bool("API_CACHE", True)
# 缓存有效期（小时）：超过则该页视为失效、自动重抓（2026-12-27 新增——曾因缓存过期
# 而「增量同步看不到官网更新」，实测 2026-09 的缓存把 6 首更新报成 0 变更）。0 = 永不过期
API_CACHE_MAX_AGE_HOURS = _env_float("API_CACHE_MAX_AGE_HOURS", 24)

# ---- 资源 URL 预检参数（§5.4 / §5.9.3）----
PROBE_URL_CHECK = _env_bool("PROBE_URL_CHECK", True)
PROBE_URL_WORKERS = _env_int("PROBE_URL_WORKERS", 6)

# ---- 下载重试参数（§5.9.5）----
DOWNLOAD_RETRIES = _env_int("DOWNLOAD_RETRIES", 2)
DOWNLOAD_BACKOFF = _env_float("DOWNLOAD_BACKOFF", 2.0)

# ---- 引擎开关（§4.4）----
# api：纯 API（默认，零浏览器依赖）；selenium：旧 DOM 引擎；auto：API 优先，逐首失败才降级
CRAWL_ENGINE = os.environ.get("CRAWL_ENGINE", "api").strip().lower() or "api"
VALID_ENGINES = ("api", "selenium", "auto")
# auto 模式下记录级 DOM 降级开关（selenium 已安装时才生效）
USE_SELENIUM_FALLBACK = _env_bool("USE_SELENIUM_FALLBACK", False)

os.makedirs(SAVE_ROOT, exist_ok=True)
os.makedirs(DATA_DIR, exist_ok=True)

HEADERS = {
    "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
    "Referer": BASE_URL
}
