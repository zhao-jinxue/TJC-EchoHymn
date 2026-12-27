# 🕊️ HymnCrawler · 真耶穌教會聖樂网数据采集与处理流水线

> ## 🧭 在 EchoHymn 仓库内的位置（2026-12-27 迁入）
>
> 本模块原为独立仓库（WSL `/home/zjx/hymn_crawler`），已整体并入 EchoHymn 并改由本仓库管理。
> **数据落点已改到 EchoHymn 的 `data/`**，路径由 `crawler_core/config.py` 单源定义（模块目录内不再放 DB/资源）：
>
> | 用途 | 位置 |
> | --- | --- |
> | 数据库 | `<repo>/data/tjc_hymn.db`（库内路径基准 `PATH_BASE = <repo>/data`） |
> | 下载资源 | `<repo>/data/Hymn_Downloads/`（含 `url_map.txt` / `api_cache/` / 各首目录） |
> | 爬虫产物 | `hymn_crawler/data/`（`probe_report.json` / `final_report.txt` / `loudness_report.json`） |
> | 音频归一化 | 复用 `<repo>/tools/normalize_audio_loudness.py`（目标 −15 LUFS），原文件备份 → `<repo>/_shots/audio_orig/` |
>
> **运行**（在 `hymn_crawler/` 目录下执行；本机解释器 `E:\PythonEnv\.venv\Scripts\python.exe`）：
>
> ```text
> python crawler_api.py --step 10              # 极速全量同步：Step1→2→探测→下载→校验→时长→响度归一化
> python crawler_api.py --step 4               # 只下载（下到新音频后自动做增量归一化）
> python crawler_api.py --step 12              # 只做响度归一化（全库；幂等，已达标的文件自动跳过）
> python -m crawler_core.loudness --only 001   # 归一化（只处理指定目录名前缀，增量/沙箱）
> python -m pytest -c config/pytest.ini test -q # 离线单元用例（conftest 护栏：真实库被改即判失败）
> pip install -r config/requirements.txt       # 依赖（requests / bs4 / Pillow / mutagen）
> ```
>
> **⚠️ 简谱（jianpu）处理已整体移除（2026-12-27）**：原 v8（PPT 带简谱文字歌词 `hymn_jianpu*`）与
> v9（官方简谱 PDF 曲谱 `hymn_score*` + `hymn_codepoint_map`）两条管线，连同 `ppt_jianpu.py` /
> `pdf_jianpu.py` / `pdf_score.py` / `jianpu_sync.py`、`tool/{extract_jianpu,build_score,show_score,
> show_jianpu,show_pdf_align}.py`、OCR 相关脚本（`qwen_ocr.py` 等）与对应测试**全部删除**。
> 谱面数据现由 **EchoHymn 自己的工具与 `jianpu_score/jianpu_row/jianpu_cell` 三表**（APK CSV 网格）负责。
> 历史文档（`docs/hymn_crawler_plan.md`、`docs/sessions/`）留作档案，其中简谱相关内容已不再适用。
>
> **迁入时的平台适配**（详见 EchoHymn `docs/sessions/2026-12/` 当日日志）：
> ① `config.py` 重定向 `PATH_BASE` / `SAVE_ROOT` / `DB_PATH` 到 `<repo>/data`；
> ② 库内路径统一 **`/` 分隔**（`naming.db_rel_path`，Windows 的 `os.path.relpath` 会给 `\`）；
> ③ Windows 控制台 GBK → stdout/stderr 重配 UTF-8（emoji 输出不再 `UnicodeEncodeError`）；
> ④ 原 `.clinerules` 留档 → `docs/DEV_RULES.md`（EchoHymn 侧规则以仓库根 `.clinerules` 为准）。

一个系统化的 **TJC 赞美诗（Hymn）数据爬虫与数据处理流水线**，自动抓取真耶穌教會聖樂网（sacredmusic.tjc.org.tw）的诗歌资源，完成 **探测 → 下载 → 提取 → 转图 → 校验 → 入库** 全流程，最终沉淀为结构化的 SQLite 数据库与本地多媒体资源库。

> **当前架构（2026-09-12 重构）**：默认走**官网 JSON API**（纯 `requests`，零浏览器依赖）——元数据 + 资源 URL 一次拿全，全量 474 首 **Step 1 ≈ 6 s / Step 2 ≈ 60 s**；重构前的 **Selenium/DOM 实现完整保留**为保底引擎（`crawler_core/selenium_legacy/`，独立入口 `legacy/crawler_selenium.py`），API 异常时可整体回退。
>
> **当前实测**：成功采集 **474 首**诗歌（含 `51_a`/`51_b` 等同名变体），数据库 `tjc_hymn.db` 完整落库（v7：+`api_raw`；v10：+`audio_durations`）。
>
> **许可（License）**：本项目**保留所有权利**（非开源）——仅授予个人学习、研究与技术参考用途，
> **禁止商业使用与再分发**；诗歌文本、简谱/五线谱图片与音频等素材权利归其原始权利人所有。
> 完整条款见 **[LICENSE](LICENSE)**（商业授权联系 <1363343773@qq.com>）。

---

## 📁 项目结构

```text
hymn_crawler/
├── crawler_core/               # 🚀 核心代码包
│   ├── config.py               # 全局配置（路径单源 / 引擎 / 并发 / 重试 / 预检，可用环境变量覆盖）
│   ├── api_client.py           # ★ 官网 JSON API 客户端（重试退避/并发/磁盘缓存/字段映射/可用性状态机）
│   ├── naming.py               # ★ 命名真源：目录名·资源文件名·音频版本名·库内相对路径（db_rel_path）
│   ├── driver.py               # 转发层 → selenium_legacy/driver.py（旧 import 不破）
│   ├── scanner.py              # Step 1：API 列表扫描（默认）/ scan_legacy() 保底 / check_api()
│   ├── extractor.py            # Step 2：API 直出全部字段（并发）/ DOM 降级（--engine auto）
│   ├── lyrics_api.py           # 歌词刷新：薄封装 api_client（正歌/副歌 → verse_* + chorus）
│   ├── probe.py                # 资源探测：API 清单 + URL 预检（HEAD→GET Range）+ 保底点击捕获
│   ├── sync.py                 # ★ 增量同步：api_raw.updated_at 水位差异报表 + 落库
│   ├── downloader.py           # 资源下载（瞬时错误退避重试）+ 完整性校验 + 路径/时长回写
│   ├── verify.py               # 数据校验与报告（`_unavailable` 数据驱动归档）
│   ├── images.py               # PDF → 窄边距 PNG + 双页拼接
│   ├── checksums.py            # checksums.json 哈希维护
│   ├── audio_duration.py       # ★ 音频时长读取（mutagen 按后缀分派：m4a/mp3 → audio_durations）
│   ├── loudness.py             # ★ 音频响度归一化适配层（复用 EchoHymn tools/normalize_audio_loudness.py）
│   ├── db.py                   # 数据库管理 + 迁移（v7 + 音频时长 v10）+ UPSERT + hymn_category 重建
│   └── selenium_legacy/        # 🛟 Selenium 保底引擎（旧实现原样保留，默认不参与主流程）
│       ├── driver.py / scanner_selenium.py / extractor_dom.py / probe_audio.py
│       └── README.md           # 用途 / 启停方法 / 何时该用
│
├── crawler_api.py              # 🎮 统一主入口（API 主路径；--engine api|selenium|auto；--step 1-12）
├── LICENSE                     # 📄 许可协议（保留所有权利：个人学习可用，禁止商业使用与再分发）
│
├── config/                     # ⚙️ 依赖 + 门禁/测试配置（详见该目录 README）
│   ├── requirements.txt        # 主依赖（纯 API，无 selenium）
│   ├── requirements-selenium.txt # 保底引擎依赖（selenium + Chrome/chromedriver）
│   ├── pytest.ini              # 测试配置（selenium 标记注册）
│   ├── ruff.toml               # 风格门禁
│   └── bandit.yaml             # 安全扫描跳过项
│
├── data/                       # 📦 爬虫自身产物（详见该目录 README）
│   ├── probe_report.json       #   资源探测清单（474 首；含 _http_status/_unavailable 元信息）
│   ├── final_report.txt        #   最终执行统计报告
│   └── loudness_report.json    #   响度归一化量测报告（运行时生成，不入库）
│
├── legacy/                     # 🛟 保底入口（详见该目录 README）
│   └── crawler_selenium.py     #   Selenium 保底整链入口（等价重构前行为）
│
├── tool/                       # 🛠 数据处理工具
│   ├── data_audit/             # 🔍 数据审计脚本（重复文件对账 / 删除前核验 / 音频对账 / 清理执行 + README）
│   ├── show_lyrics.py          # 🔎 入库歌词复核（看某首的正歌+副歌，并与 api_raw 逐字比对）
│   ├── build_audio_durations.py # 🔊 音频时长统计入库（写 v10 `audio_durations`，与版本列表一一匹配）
│   └── reorder_table_columns.py # 🧱 列顺序对齐 `db.py::_create_table_v4`（幂等，`--dry-run` 复核）
│
├── test/                       # 🧪 pytest 测试（离线可跑）
│   ├── test_api_client.py      # ★ API 客户端：分页/映射/目录名规则/重试/缓存/可用性状态机
│   ├── test_db_v7.py           # ★ DB v7：api_raw/空值守卫/hymn_category/增量计划/引擎隔离
│   ├── test_audio_duration.py  # ★ 音频时长 v10 + 全流程接线：合成 mp3/mp4 读时长、键集一致、写库幂等
│   ├── test_no_crash.py        # ★ 不崩断言：坏 URL/断网续跑/null 不下载/结构改版
│   ├── test_lyrics_api.py      # 歌词 API + DOM box 归并 + chorus 字段
│   ├── test_maintenance.py     # 维护工具：列顺序重排 / checksums 重建 / 指定 PDF 转图
│   ├── test_smoke.py           # 纯函数冒烟
│   └── conftest.py             # 🚧 隔离护栏：测试期间 data/tjc_hymn.db 被改即判失败
│
└── docs/                       # 📚 历史文档（开发计划 / 会话档案 / 原仓库开发规则留档 DEV_RULES.md）
```

---

## 🚀 快速开始

### 环境前置

- **Python 3.10+**（本机：`E:\PythonEnv\.venv\Scripts\python.exe`）
- 主依赖：`pip install -r config/requirements.txt`（`requests` / `urllib3` / `beautifulsoup4` / `Pillow` / `mutagen`）
- 系统工具：`poppler`（`pdftoppm` / `pdfinfo`，仅转图阶段需要；2026-12-27 已装 → **`tools\poppler-26.09.0\Library\bin`**
  （仓库 `tools/` 下，`.gitignore` 已忽略不入库），并已加入用户 PATH。
  **注意必须放在纯 ASCII 路径**——装在含中文的用户目录下 poppler 会报 `nameToUnicode` I/O 错）；
  `ffmpeg`（仅响度归一化需要，EchoHymn 侧已备 `_shots/ffmpeg/ffmpeg.exe`）
- 保底引擎（可选）：`pip install -r config/requirements-selenium.txt` + Chrome/chromedriver（**默认路径不需要**）

### 运行

```bash
# 交互菜单（默认 API 引擎）；所有命令都在 hymn_crawler/ 目录执行
python crawler_api.py

# 非交互单步（CI/脚本友好）
python crawler_api.py --engine api --step 1        # Step 1 扫描
python crawler_api.py --engine api --step 2        # Step 2 提取
python crawler_api.py --engine api --step 3        # 资源探测
python crawler_api.py --step 4                     # 资源下载（新音频自动归一化）
python crawler_api.py --step 5                     # 校验与报告
python crawler_api.py --step 10                    # 全量/增量极速同步
python crawler_api.py --step 11                    # 音频时长统计入库（v10）
python crawler_api.py --step 12                    # 音频响度归一化（全库；幂等）
python crawler_api.py --step check                 # 三方一致性检查（不落盘）
python crawler_api.py --refresh-api-cache --step 1 # 忽略分页缓存重抓

# Selenium 保底整链（等价重构前行为；需已装 selenium）
python legacy/crawler_selenium.py
```

| 参数 | 说明 |
| --- | --- |
| `--engine api\|selenium\|auto` | `api`（默认，零浏览器依赖）/ `selenium`（DOM 保底）/ `auto`（API 优先，逐首失败才降级 DOM） |
| `--step 1`…`12` / `check` / `incremental` / `audio` / `loudness` | 非交互执行单步（`check` = 扫描一致性检查，`incremental` = 增量同步，`11`/`audio` = 音频时长，`12`/`loudness` = 响度归一化） |
| `--refresh-api-cache` | 忽略并重建 `data/Hymn_Downloads/api_cache/`（默认命中缓存不请求） |

程序启动后显示当前数据库 / 探测报告状态，并提供菜单式交互：

| 选项 | 功能 |
| --- | --- |
| `1` | 仅 Step 1：扫描列表页 + 创建目录（API，≈6 s） |
| `2` | 仅 Step 2：提取详情页文本（API 并发，≈60 s；DOM 降级见 `--engine auto`） |
| `3` | 仅 资源探测（API 清单 + URL 预检；Selenium 保底为音频点击） |
| `4` | 仅 下载多媒体资源（瞬时错误自动退避重试；新音频自动响度归一化） |
| `5` | 校验与报告（数据对账 + 资源核验 + `_unavailable` 归档） |
| `6` | 仅 转图片入库（PDF→PNG + 双页拼接 + 路径入库 + 哈希清单） |
| `7` | **全流程**（Step 1 → 2 → 探测 → 下载 → 校验 → 转图入库 → **音频时长** → 响度归一化） |
| `8` | 补全提取失败诗歌（菜单动态出现） |
| `9` | 歌词重抓（官网 API 全量刷新正歌 `verse_*` + 副歌 `chorus`） |
| `10` | ⚡ 极速全量同步（纯 API）：全量 / 增量（水位 = `api_raw.updated_at`；末尾自动带音频时长与响度归一化） |
| `11` | 🔊 音频时长统计入库（v10 `audio_durations`，与版本列表一一匹配；幂等兜底/重算） |
| `12` | 🎚️ 音频响度归一化（全库；目标 −15 LUFS；已达标文件自动跳过） |
| `0` | 退出 |

> 🔊 **音频时长是全链路内建的**：`Step 4 下载` 完成后的路径回写（`downloader._backfill_paths_to_db`）
> 会把 `audio_versions` / `audio_version_list` / `audio_durations` **同一条 UPDATE 写全**——即「下载完新音频 → 时长随音频一起入库」；
> 全流程（菜单 7）与 Step 10 末尾再跑一次幂等兜底，覆盖 probe 回填/手工放入目录等未走下载回写的场景。
>
> 🎚️ **音频响度归一化也是全链路内建的**：官网原始音频约 **−23 LUFS**，而 EchoHymn 内既有音频已归一化到
> **≈ −15 LUFS** → 下载到的新音频必须归一化，否则新旧听感不一致。实现复用
> `tools/normalize_audio_loudness.py`（唯一口径），适配层 `crawler_core/loudness.py`；下载后**只对本次新下载音频所在目录**
> 做增量归一化（`run_download()` 返回目录名列表），原文件备份到 `_shots/audio_orig/`，|增益| < 0.3 dB 自动跳过。
>
> ✅ 所有阶段**支持幂等重跑**：已存在的内容自动跳过，断点进度文件（`step2/5/7_progress.json`、`lyrics_progress.json`）可续跑。
> 进阶用法：`python -c "from crawler_core.lyrics_api import run; run(force=True, reset=True)"` 全量重抓歌词。

### 歌词复核（人工取证）

```bash
# 看某首的正歌 + 副歌（并与 api_raw 原文逐字比对；退出码 1 = 有编号缺失/不一致）
python tool/show_lyrics.py 12
python tool/show_lyrics.py 1-20
python tool/show_lyrics.py --stats       # 474 首 / 有副歌 270 / 无副歌 204
python tool/show_lyrics.py --no-chorus   # 列出官网未提供副歌的编号
```

> 说明：副歌字段 `chorus` 来自官网 API 的 `lyrics_chorus`。**该字段为空的诗歌（当前 204 首）官网本身就无副歌**
> （列表接口与详情接口一致，且正歌文本已含「阿們，阿們，哈利路亞！」这类内置叠句），并非抓取遗漏；
> 详见 `docs/sessions/2026-09-13_12-53-00.md` 的取证结论。

### 测试

```bash
python -m pytest -c config/pytest.ini test/ -q
```

代码质量检查（ruff / bandit / mypy 均已配置）：

```bash
python -m ruff check --config config/ruff.toml .
python -m bandit -c config/bandit.yaml -r crawler_core crawler_api.py legacy/crawler_selenium.py
python -m mypy crawler_core crawler_api.py legacy/crawler_selenium.py
```

> `test/test_step1|2|3.py` 是重构前的独立 Selenium 联调脚本（需网络 + 浏览器），已在 `config/pytest.ini`
> 中 `--ignore`（本机不装 selenium），不参与门禁；
> Selenium 保底实现的用例以 `pytest -m selenium` 单独运行（见 `crawler_core/selenium_legacy/README.md`）。


---

## ⚖️ 数据差异处理规则（2026-12-27 定稿：官网 vs 本地库）

官网会改诗（换版 / 改标题 / 改作者 / 清空源考 / 换 PDF / 下架音频）；本地库以**实体出版的诗歌本**为准绳。
四类差异的处理口径：

| 差异类型 | 规则 | 代码落点 |
| --- | --- | --- |
| **换版**（标题变化 或 首节歌词变化） | **不自动照搬** → 写进人工对账清单 `data/replacement_review.json`，人工比对实体书后再定；本轮不落库、不下载 | `sync.replacement_reasons` / `sync.write_replacement_review`；下载侧 `exclude_nos` |
| 源考 / 作词 / 作曲 | 官网**替换或修改** → 同步；官网**清空** → 保留本地旧值 | `db.save_to_db` 的「空值不覆盖」守卫 |
| 标题 | **以本地 PDF 为准**：库内已有标题永不被官网覆盖（仅库内为空才写）；改版标题同属换版，人工确认后手工改 | `db.save_to_db` 的 title 专属守卫 |
| 音频 | 官网有、本地无 → 下载（+ 响度归一化、时长入库）；官网无、本地有 → 保留（`_site_removed` 留档） | `downloader.run_download` / `sync.pending_downloads` |

配套机制：
- **官网 URL 变化只报告不覆盖**：`sync.url_changes()` 列出「本地已有同名文件、官网 URL 变了」的条目（PDF / 音频），与换版清单一并人工看；
- **`api_cache` 有有效期**（`API_CACHE_MAX_AGE_HOURS`，默认 24h；0 = 永不过期）：过期自动重抓，避免「增量同步看不到官网更新」；
- **`_unavailable` 可复检**：`python -m crawler_core.probe --recheck-unavailable`（官网补回音频时用；实测 #62 人聲版由 404 恢复 206）；
- **兼容汉字折叠**：官网标题可能混用 Kangxi 部首（#383「決⼼跟隨耶穌」的 `⼼` = U+2F3C）→ 入库/目录名前折叠为标准汉字；
- **目录一致性**：`python -m crawler_core.verify --rebuild-map`（从 DB 重建 `url_map.txt`；目录被改名后必跑）；`--step check` 会报「url_map 有但磁盘无」；
- **结构化元信息**：`youtube_urls`（470 首）/ `tags`（1 首）已落成独立列，`db.backfill_meta_columns()` 可从 `api_raw` 离线回填。

---

## ✨ 流水线各阶段

| 阶段 | 模块 / 脚本 | 说明 | 状态 |
| --- | --- | --- | --- |
| **Step 1 扫描** | `crawler_core/scanner.py` | API 列表 48 页（列表=详情）→ 474 首元数据 + `序号_编号_名称` 目录（≈6 s）；`scan_legacy()` 为 Selenium 保底 | ✅ 完成 |
| **Step 2 提取** | `crawler_core/extractor.py` | API 直出作词 / 作曲 / 源考 / 歌词 / 副歌（8 线程，≈60 s，断点续爬）；`--engine auto` 时逐首 DOM 降级 | ✅ 完成 |
| **歌词刷新** | `crawler_core/lyrics_api.py` | 官网 JSON API（`/api/hymn/{no}`）取正歌 `lyrics[]` + 副歌 `lyrics_chorus`，刷新 `verse_*` / `chorus` | ✅ 完成 |
| **资源探测** | `crawler_core/probe.py` | API 直接给出 PDF/音频 URL（音频 0 次点击）+ URL 预检（HEAD→GET Range 复测）+ `_unavailable` 分类 | ✅ 完成 |
| **资源下载** | `crawler_core/downloader.py` | 10 线程并发 + 断点续传 + 瞬时错误退避重试 + 完整性校验 + 路径/时长回写（新音频触发响度归一化） | ✅ 完成 |
| **校验报告** | `crawler_core/verify.py` | 三方对账（DB / 目录 / url_map）+ 资源核验 + `_unavailable` 归档 + `data/final_report.txt` | ✅ 完成 |
| **增量同步** | `crawler_core/sync.py` | 以 `api_raw.updated_at` 为水位的差异报表 + 落库 + `hymn_category` 重建（菜单 10 增量模式） | ✅ 完成 |
| **转图入库** | `crawler_core/images.py` | PDF → 300DPI 窄边距 PNG，双页上下拼接 | ✅ 完成 |
| **哈希清单** | `crawler_core/checksums.py` | 各目录 `checksums.json` 维护 PNG SHA-256 | ✅ 完成 |
| **图片入库** | `crawler_core/db.py` (`update_png_paths`) | PNG 路径以新增字段 `*_png_path` 入库，不覆盖原 PDF 路径 | ✅ 完成 |
| **音频时长** | `crawler_core/audio_duration.py` + `tool/build_audio_durations.py` | 离线读本地音频（m4a/mp3）→ 时长写 v10 字段 `audio_durations`（JSON：版本名 → 秒），与 `audio_versions` / `audio_version_list` **键集一一匹配**；下载回写即同批入库，全流程/Step 10 末尾兜底 | ✅ 完成（474 首 / 1119 条全部读出 / 共 47h59m / 键集 0 不一致） |
| **响度归一化** | `crawler_core/loudness.py` → `tools/normalize_audio_loudness.py` | 下载音频目标 **−15 LUFS**（真峰值 −1 dBFS、单文件最大提升 +12 dB、增益绝对值 < 0.3 dB 跳过）；原文件备份 `_shots/audio_orig/`；下载后对新下载目录增量执行，`--step 12` 可全库幂等重跑 | ✅ 接入（2026-12-27 迁入时新增） |

> ⚠️ 原 **v8 带简谱文字歌词**（`ppt_jianpu.py` / `hymn_jianpu*`）与 **v9 官方简谱曲谱**
> （`pdf_score.py` / `pdf_jianpu.py` / `jianpu_sync.py` / `hymn_score*` / `hymn_codepoint_map`）
> 两条简谱管线已于 2026-12-27 **整体移除** —— 见文首说明。

---

## 🗄 数据库设计（`tjc_hymn` 表）

| 字段名（按 `_create_table_v4` 建表顺序） | 类型 | 说明 |
| :--- | :--- | :--- |
| `id` | INTEGER | 自增主键 |
| `hymn_number` | TEXT | 诗歌编号（网页提取，UNIQUE，含 `51_a` 变体） |
| `title` | TEXT | 诗歌名称 |
| `lyricist` / `composer` | TEXT | 作词者 / 作曲者（缺失默认 `Unknown`） |
| `source_info` | TEXT | 诗歌源考 |
| `verse_count` | INTEGER | 歌词总节数（正歌节数，不含副歌） |
| `verse_1` ~ `verse_10` | TEXT | 正歌歌词内容（按实际填充，默认为空） |
| `chorus` | TEXT | **副歌**（官网 `lyrics_chorus`；v6 新增，此前因采集缺陷整段丢失） |
| `staff_img_path` | TEXT | **五线谱 PDF** 相对路径 |
| `numbered_img_path` | TEXT | **简谱 PDF** 相对路径 |
| `staff_png_path` / `numbered_png_path` | TEXT | **五线谱 / 简谱 PNG** 相对路径（v5 新增；由 `crawler_core.images` 从 PDF 转出） |
| `audio_versions` | TEXT | JSON：**版本名 → 相对路径**（如 `{"鋼琴版": "..."}`） |
| `audio_version_list` | TEXT | JSON：纯版本名列表 |
| `audio_durations` | TEXT | JSON：**版本名 → 时长（秒）**（v10 新增；读不出的版本值 `null`）。键集与上两列**一一匹配**，由 `tool/build_audio_durations.py` 离线统计 |
| `api_raw` | TEXT | **API 原始记录 JSON**（v7 新增）；读取用 `api_client.api_field(raw, "category.name")` 等助手 |
| `download_status` | TEXT | `completed` / `partial(x/y)` / `failed` / `pending` / `dir_missing` / `no_files` |
| `integrity_status` | TEXT | `passed` / `failed` / `unchecked` |
| `updated_at` | TIMESTAMP | 更新时间（本地时间 CST） |

> 🔄 **自动迁移**：`crawler_core/db.py` 的 `init_db()` 支持从任意旧版本自动升级，无需手动干预。
> 🧱 **列顺序**：库内物理列顺序与 `_create_table_v4` 建表顺序一致；旧库因 `ALTER TABLE` 追加曾错位，
> 已由 `tool/reorder_table_columns.py` 重建对齐（幂等，`--dry-run` 可复核）。
> 📚 `hymn_category` 表由 `db.rebuild_hymn_category(records)` **用 API 重建**（先建临时表再原子替换，失败回滚、可重复执行）。
> 🔁 **UPSERT 原则（v6 起）**：`title` / 作者 / 源考 / 副歌 / 路径 / 状态 / `api_raw` 等字段**空值不覆盖旧值**。
> 🎵 **`audio_durations` 归统计工具独有**：`save_to_db` 不动这一列；重下/换音频后重跑 `python tool/build_audio_durations.py`。
> 🗂️ **库内路径口径**：`Hymn_Downloads/<目录>/<文件>`，**`/` 分隔**（App 侧按 `/` 解析；Windows 落库前由 `naming.db_rel_path` 归一）。


---

## 🛠 开发工具

- **tool/reorder_table_columns.py**：把 `tjc_hymn` 表的**物理列顺序**对齐 `crawler_core/db.py::_create_table_v4`
  （解析代码 DDL 为唯一权威 → 事务重建 + 逐行逐列自检；幂等，`--dry-run` 只报告不改库）
- **音频时长**（`data/Hymn_Downloads/` 就位时；**已接入全链路**）：
  - `python crawler_api.py --step 11`（或菜单 `11`）：全量重算并入库（幂等；未变行只报告）
  - `python tool/build_audio_durations.py`：等价独立入口（不启动爬虫流程）
  - `--limit 20 --dry-run` 抽样试跑（只统计不写库）；`--only 1 5 349` 只处理指定编号
  - `--stats` 覆盖统计（总时长 / 各版本平均时长 / 键集一致性）；`--show 1` 打印某首各版本时长
- **响度归一化**（**已接入全链路**；也可单独跑）：
  - `python crawler_api.py --step 12`（或菜单 `12`）：全库量测 + 施加（幂等，已达标文件自动跳过）
  - `python -m crawler_core.loudness --only 001 389`：只处理指定目录名前缀（增量/沙箱）
  - `python -m crawler_core.loudness --measure-only`：只量测不改文件（报告 → `data/loudness_report.json`）
- **单文件转图**：`python -m crawler_core.images --force --pdf <PDF 相对路径>`（重画指定诗歌的简谱 / 五线谱 PNG）
- **测试**：`python -m pytest -c config/pytest.ini test/ -q`（纯单元，无需网络）

更多细节见 **[docs/hymn_crawler_plan.md](docs/hymn_crawler_plan.md)**（开发计划 / 历史决策，含已移除的简谱管线）与 **docs/** 目录。

---

## 🌐 VPN 访问说明

访问 sacredmusic.tjc.org.tw 下载内容需要借助 VPN（境外网络）：使用自备 VPN 客户端
（如 Clash Verge，<https://github.com/clash-verge-rev/clash-verge-rev/releases>；安装包不入库）。

---

## 📄 许可协议

本项目为**保留所有权利**（非开源）的软件：著作权归 **赵金雪（Zhao Jinxue）** 所有，
仅授予**个人学习、研究和技术参考**用途，**禁止任何商业使用与再分发**。
诗歌文本、曲调、简谱/五线谱图片与音频录音等素材的著作权归其原始权利人所有，本软件不代为授权。

完整条款见根目录 **[LICENSE](LICENSE)**。商业授权 / 授权咨询：**1363343773@qq.com**。

---

## ⚠️ 说明

- 数据来源：真耶穌教會聖樂网（sacredmusic.tjc.org.tw），请遵守网站使用条款。
- 数据库与下载资源位置：**`<repo>/data/`** —— `data/tjc_hymn.db`、`data/Hymn_Downloads/`；
  DB 内存储的是**相对 `data/`** 的路径（`Hymn_Downloads/<目录>/<文件>`）。
  `data/Hymn_Downloads/url_map.txt`（编号→目录名映射）与 `api_cache/`（48 页分页缓存）随库跟踪。
- **资源可用性语义（v7 起）**：不可用资源（`file_url=null` 空记录 / HTTP 4xx / 重试后仍网络失败）**不计入期望集合**，
  其 `url` 置 `None` 并在 `data/probe_report.json` 中带 `_unavailable` / `_http_status` / `_url` 留痕 → 不下载、不重试、不算缺失。
  当前 10 条：9 条空记录（#178、#249、#255、#268、#274_b、#308、#386、#387、#389）+ **#62 人聲版 404**。
- **#349 特别说明**：官网已把 349 号整首诗换为《奇妙的耶穌》（旧直链 404），决策为不保留历史留档、按新 URL 重下。
- 数据审计脚本：`tool/data_audit/`（重复文件对账 / 删除前核验 / 终版音频对账 / 清理执行），复检顺序见其 README。

