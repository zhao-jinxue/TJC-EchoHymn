# 专辑模块实施计划（P0~P7 · 2026-12-27 立项）

> 配套：[STATE.md](STATE.md)（唯一续接入口）· [DATA_SPEC.md](DATA_SPEC.md)（唯一口径）
> 本文件是「按阶段执行」的工单表：**一个阶段 = 一个新会话**，每阶段都有范围、禁止事项与验收命令。

## 一、范围与边界

**做**：官网【專輯】模块采集（`hymn_crawler/album_core/`）→ 落 `data/tjc_hymn.db` 三张 `album_*` 表 →
`data/Hymn_Downloads/A<NN>_<专辑名>/`（音频 + 封面 + `checksums.json`）→ 数据包（`kind=album`）→
App 浏览 / 播放 → 双端发布。

**不做（硬边界，越界即视为返工）**

1. **不动诗歌（474 首）任何口径**：`tjc_hymn` / `hymn_category` / `jianpu_*` 表结构不变；
   `kDesktopPackExpectedCounts` 的 4 个旧数字（948 / 474 / 769 / 472）不变；
   `audio_complement.dart` / `audio_version_whitelist.dart` 既有枚举不变；
   `media_capability_probe` 抽样逻辑（只看 `tjc_hymn` 前十首）不变。
2. **专辑数据永不写进 `tjc_hymn`**（不造「伪诗歌行」）。
3. **不在 `hymn_crawler/` 下另建 DB 或素材目录**（与诗歌同一落点 `data/`，见 `PROJECT_LAYOUT.md` §五）。
4. **不改 `crawler_core/*` 的既有函数**（只 import 复用：`config` 路径单源、`api_client.fetch_with_retry`、
   `loudness`、`checksums`、`naming.db_rel_path`）。
5. **不引入新依赖**（requests / bs4 / Pillow / mutagen 已在 `hymn_crawler/config/requirements.txt`）。

## 二、工单表（P0~P7）

| 阶段 | 范围 | 不做什么 | 验收 | 会话 |
| --- | --- | --- | --- | --- |
| **P0** 立项与文档骨架 ✅ | `docs/Album/*`、`docs/README.md`、`PROJECT_LAYOUT.md`、`.clinerules`、会话日志 | 不写代码 | 文档链接可点；`STATE.md` ≤40 行；`git status` 只含 docs / 规则 / 日志 | 1（2026-12-27 完成） |
| **P1** 爬虫数据层 | `album_core/{config,api_client,naming,album_db,sync,playlist}.py` + `album_api.py --step 1/2/3` + `test/test_album_*.py` | 不下载、不改 DB 现有 7 表、不改 `crawler_core/*` | pytest 全绿（旧 221 + 新用例）；`album` 17 / `album_track` 258 / `album_playlist` 17 行；`git diff data/tjc_hymn.db` 只新增 3 表 | 1 |
| **P2** 下载与音频处理 | `downloader.py` / `duration.py` / `verify.py`、`--step 4/5/6`、响度归一化接线、`checksums.json` | 不碰 App、不打包 | 235 个 mp3 + 17 个封面就位；`--step 6` 报 0 缺失 / 0 损坏；抽 3 曲复测 ≈ −15 LUFS；`audio_duration` 与 `audio_path` 键集一致 | 1（支持断点续跑） |
| **P3** 打包与自检口径 | `build_android_media_packs.py --kind album`、Kotlin `packAllowed/manifestKind/CATEGORY_META`、`desktop_pack_import.dart` 常量、`build_installer.ps1` / `echohymn.iss` / `build_android_installer.ps1`、单测 | 不新增 UI、不改播放 | 打包干跑条目数对；`flutter analyze` 0；`flutter test` 全绿；`:app:compileLiteReleaseKotlin` SUCCESSFUL；**旧 6 包 SHA256 与改前一致** | 1 |
| **P4** App 数据层 | `models/album.dart`、`sqlite_repository` 三个只读方法、`desktop_db_sync.dart` 内容表白名单加 3 表、`assetVersion` 12→13、`sync_db_asset.ps1` 执行、单测 | 不建面板、不接播放 | `flutter analyze` 0；`flutter test` 全绿（含 `desktop_db_sync` 端到端：旧库 + 新库 → album 表保留） | 1 |
| **P5** UI 浏览 | `LeftTab.album` + `AlbumPanel` + `home_screen` 分支 + 手册两端 + `android_ui_action_test.ps1` 用例 | **不接播放**（曲目点击仅提示） | `flutter analyze` 0 / `flutter test`；Windows 实机 + 模拟器 320/360/411dp 无 overflow；手册与 UI 同提交 | 1~2 |
| **P6** 播放接入 | `album_hymn_adapter.dart` + 可播版本「A 前缀豁免」+ 回归（媒体键 / 通知栏 / SMTC / 蓝牙 / 形态探测） | 不改 474 首任何分支 | `flutter test` 全绿；Windows 实机播放→下一首→上一首→暂停；模拟器 `dumpsys media_session` active | 1 |
| **P7** 发布 | `next_version.ps1 -Apply`、8 个数据包、双端 installer、tag `v<X>` + `android-v<X>-phone`、STATE / 日志 | 不夹带功能改动 | `verify_installer.ps1`；`flutter test` 全绿；`release/auto-release-summary.log` 对齐 | 1 |

## 三、风险清单（R1~R7）

| 编号 | 风险 | 应对 |
| --- | --- | --- |
| **R1** | 专辑音频 ≈ **1.9 GB**，现有 6 包 ≈ 4.02 GB → 加进去约 **6 GB** | 决策点 **D1 / D2**（执行前人工裁定）；包按体积对半 `album-part1/2` |
| **R2** | 23 首无音频 + 专辑 6 曲目 0 → 歌单里出现「无音频曲目」 | `audio_status='no_source'` 落库；UI 侧禁用并提示；**不得**当缺失重试 |
| **R3** | 覆盖升级后新表为空（老用户） | `desktop_db_sync.dart` 的内容表白名单**必须**加 3 张 `album_*` 表（`playlist_hymn` 仍永不触碰） |
| **R4** | Android 导入白名单写死诗歌命名（`^([0-9]+(_b)?)_` + 版本关键字） | P3 新增 `kind=album` 专属规则（见 `DATA_SPEC.md` §6）；`manifestKind` 白名单同步加 `album` |
| **R5** | 双端自检常量漂移（`MainActivity.CATEGORY_META` ↔ `kDesktopPackExpectedCounts`） | 数字只在 `DATA_SPEC.md` §6 定义一次，两端照抄并加单测断言 |
| **R6** | 专辑曲目被误当诗歌（搜索 / 歌单 / 自检 / 形态探测） | 编号空间隔离：专辑码 `A01-01`（A 前缀），且**只存在于 `album_*` 表** |
| **R7** | 播放接入动到核心链路导致 474 首回归 | P5（只浏览）与 P6（才播放）分两阶段；P6 只加「A 前缀豁免」一条判据 |

## 四、会话策略与禁读清单

- **一个阶段 = 一个新会话**；每阶段最多读 `STATE.md` + 本文件「该阶段」一节 + `DATA_SPEC.md` 相关小节。
- **禁止整读**：`docs/Android/ANDROID_PLAN.md`（≈78K）· `docs/Windows/SESSION_SUMMARY.md`（≈53K）·
  `docs/Windows/UI_CONFIRMATION.md`（≈42K）· 历史会话日志（**只读最近 1 条**）· `release/` · `data/` · `docs/ruanzhu/`。
- **每阶段收尾**：更新 `STATE.md`（≤40 行）→ 勾选本文件工单 → 会话日志追加「任务 N」→ commit
  （**P1~P6 不 bump 版本号**，版本号只在 P7 由 `tools/next_version.ps1 -Apply` 改）。
- **决策点 D1~D5 未裁定前不得开工对应阶段**（见 `DATA_SPEC.md` §7）。

### 通用会话开头（每阶段都贴）

```text
请按 EchoHymn 项目规则开工（项目 .clinerules 已注入，不要重复读）。
本次只做「专辑模块 P<N>」阶段，读写边界见 docs/Album/STATE.md。
只需依次读：docs/Album/STATE.md → docs/Album/ALBUM_PLAN.md 的「P<N>」一节
→ docs/Album/DATA_SPEC.md 的相关小节 → git log --oneline -3 / git status --short。
禁止整读：docs/Android/ANDROID_PLAN.md、docs/Windows/*、docs/ruanzhu/*、历史会话日志。
先输出你的执行计划，再动手。
```
