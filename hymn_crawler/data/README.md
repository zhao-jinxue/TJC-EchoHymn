# `data/` — 流水线数据产物

> 2026-09-13 目录重排：为让项目根目录只保留 `README.md` / `crawler_api.py` / `tjc_hymn.db`，
> 原根目录的两份产物集中到此。**路径由 `crawler_core/config.py` 统一定义**：
> `DATA_DIR` / `PROBE_REPORT` / `FINAL_REPORT`（代码里请引用常量，不要硬编码字符串）。

| 文件 | 生成者 | 内容 | 是否入 git |
| --- | --- | --- | --- |
| `probe_report.json` | `crawler_core/probe.py`（Step 3 资源探测） | 474 首资源清单：五线谱/简谱 PDF URL、各音频版本 URL、`_http_status` / `_unavailable` / `_site_removed` 元信息（`downloader` / `verify` / `sync` 均消费它） | ✅ 跟踪（作为 DB 重建的保险） |
| `final_report.txt` | `crawler_core/verify.py`（Step 5 校验） | 三方对账 + 资源核验 + 失败任务归档的最终统计报告 | ✅ 跟踪 |
| `replacement_review.json` | `crawler_core/sync.py`（增量报表，2026-12-27 新增） | **换版人工对账清单**：官网换版/改标题的诗歌（DB vs API 标题·作者·歌词·音频 + 官网 URL 变化），人工比对实体书后再决定是否落库 | ✅ 跟踪（人工对账凭据） |
| `loudness_report.json` | `crawler_core/loudness.py`（响度归一化量测） | 每首音频的 LUFS/峰值/建议增益（运行时生成，`--only` 时是子集报告） | ❌ 忽略（`.gitignore`） |

- 本目录下的 `.json` / `.txt` 均为**产物**，可由流水线重新生成；但请勿随手删除 `probe_report.json`
  （`downloader` 依赖它决定下载清单；缺失会被视为「尚未探测」）。
- **2026-12-27 迁入 EchoHymn 后**：DB 与下载资源统一在 **`<repo>/data/`** ——
  `data/tjc_hymn.db`、`data/Hymn_Downloads/`（由 `crawler_core/config.py` 的 `PATH_BASE` / `DB_PATH` /
  `SAVE_ROOT` 单源提供）；本目录只放**爬虫自身产物**（`probe_report.json` / `final_report.txt` /
  运行时的 `loudness_report.json`）。原 `jianpu_report.txt` 已随简谱管线移除而删除。
