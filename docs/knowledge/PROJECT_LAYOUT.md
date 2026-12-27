# 项目目录职责与平台边界（EchoHymn）

> 建立于 2026-10-18（阶段 M1 完成后）。目的：三处易混乱的目录（`installer/`、`release/`、`hymn_app/`）
> 职责单一化，并为 OpenHarmony 预留位置。**改动目录结构前先读本文档。**

## 一、顶层目录职责

| 目录 | 职责 | 入库 | 备注 |
| --- | --- | --- | --- |
| `hymn_app/` | **唯一的应用工程**（Flutter 多平台：Windows / Android / 未来 OHOS） | ✅ 源码 | 构建产物 `hymn_app/build/` 不入库 |
| `data/` | **共享数据源**：`tjc_hymn.db`（474 首）+ `Hymn_Downloads/`（音频与素材） | DB ✅ / 大素材 ❌ | 两平台共用同一份数据 |
| `tools/` | 构建、发布、生成器脚本 | ✅ | 见下方「发布脚本」 |
| `hymn_crawler/` | **爬虫模块**（2026-12-27 由独立仓库 `hymn_crawler` 迁入）：官网 API 抓取 → 写 `data/Hymn_Downloads` + `data/tjc_hymn.db` | ✅ 源码 | 入口 `hymn_crawler/crawler_api.py`；下载音频自动响度归一化 → 见 §五 |
| `installer/` | **Windows 专用**安装包工程（Inno Setup 6：`.iss` + 载荷打包） | 脚本 ✅ / 产物 ❌ | 仅 Windows，仅 tag 时产出 |
| `release/` | **多平台发布产物**（按平台分层，见 `release/README.md`） | ❌（仅 README） | 自动重建，可随时删除 |
| `docs/` | 文档，按平台归档（`Windows/` `Android/` `OpenHarmony/` `iOS/` `Album/` `knowledge/` `sessions/` `ruanzhu/`） | ✅ | 软著材料唯一归档 `docs/ruanzhu/`；专辑模块在 `docs/Album/`（2026-12-27 立项） |
| `_shots/` | 本地验收截图（临时取证） | ❌ | |
| `external/` | 本机外部资产（2026-12-27 建立）：`pub-cache/` = Flutter/Dart 包缓存（本机 `PUB_CACHE`，避开中文用户名路径坑）；`apk_re_tjc/` = TJC 参考 APK 逆向取证工作区（`tools/jianpu_csv_selftest.py` L3 证据 `ui8.xml` 在此） | ❌ | 仅本机存在，克隆仓库后为空；`tools/publish_android.ps1` / `build_android_release.ps1` 自动回落 `external\pub-cache`；**`git clean -xdff` 会连同它一起删**（删了只是重下 71 MB，不影响源码）；改 `PUB_CACHE` 后需**重启 VS Code**，否则 Dart 扩展仍按旧路径建空壳缓存（见 `external/README.md`） |

## 二、产物流向（一张图看懂）

```
                       ┌── tools/publish_windows.ps1 ──→ release/windows/echohymn_win_<ts>_<sha>/
git commit (master) ─→ tools/publish_all.ps1 ┤
                       └── tools/publish_android.ps1 ──→ release/android/echohymn_android_<ts>_<sha>/ (4 变体)

git tag vX.Y.Z       ─→ tools/build_installer.ps1 ──→ installer/output/EchoHymn_Setup_v*.exe (+ Data.7z)
git push             ─→ （无自动发布）
```

- **每次 commit**：Windows + Android 双平台产物**同时产出**，保证功能对齐。
- **installer**：只在定版本打 tag 后产出（3 GB 级载荷，不宜每次重打）。
- **OpenHarmony**：`release/ohos/` 已预留，接入时新建 `tools/publish_ohos.ps1` 并加入 `publish_all.ps1` 的 `$jobs`。

## 三、`hymn_app/` 平台边界（关键）

Flutter 单工程多平台，目录按「平台宿主」与「Dart 代码」分开：

| 路径 | 平台归属 | Windows 构建是否使用 |
| --- | --- | --- |
| `hymn_app/windows/` | 仅 Windows（C++ runner、资源、快捷方式） | ✅ 唯一使用 |
| `hymn_app/android/` | 仅 Android（Gradle、Manifest、MainActivity、flavor） | ❌ **完全不参与** |
| `hymn_app/ohos/` | 仅鸿蒙（当前只有 README 占位） | ❌ |
| `hymn_app/assets/` | 全平台共享资源（字体、DB、谱面 JSON） | ✅ |
| `hymn_app/lib/` | Dart 代码（多平台共享） | ✅ |

**`lib/` 内部的平台边界**——凡涉及宿主系统的能力，一律走「接口 + 条件导入」：

```
lib/platform/                          ← 平台相关能力的唯一落点
├── README.md                          ← 边界规则（新增平台能力前必读）
├── window_controls.dart               ← 接口 + 工厂（条件导入分派，平台无关）
├── window_controls_windows.dart       ← 仅 Windows 实现（MethodChannel → runner）
└── window_controls_stub.dart          ← 其他平台（Android/鸿蒙/测试）Noop
```

规则：

1. **共享代码（`lib/screens/`、`lib/services/`、`lib/models/`…）不得直接 `import` 任何 `*_windows.dart` / `*_android.dart` / `*_ohos.dart`**，只能 import 接口文件（如 `platform/window_controls.dart`）。
2. **运行时分派**——同一 SDK 内仅「能力有无」不同的差异（窗口/托盘/系统音量/快捷键），
   在接口文件里按平台选实现：
   ```dart
   static final WindowControls instance = _create();
   static WindowControls _create() =>
       Platform.isWindows ? WindowsWindowControls() : const NoopWindowControls();
   ```
   原因：Dart 条件导入只能按 **library 可用性** 区分（`dart.library.io` 在 Windows 与 Android
   **都为真**），无法区分二者；这类差异只能用 `Platform.isWindows` 在运行时分派。
3. **编译期裁剪**——依赖只存在于某平台的库（如 FFI 原生实现）必须用条件导入，
   否则另一平台编译期就会因缺少依赖而失败：
   ```dart
   import 'chinese_convert_stub.dart'
       if (dart.library.ffi) 'chinese_convert_native.dart' as impl;
   ```
   这也是「Windows 构建不引入 Android 专属代码」的**硬界限**：含平台专属依赖的文件
   只能通过条件导入被引用，Windows 编译时该分支整体不参与编译。
4. **未引用即不打包**：Dart AOT 只编译可达代码，因此「平台实现文件只被接口文件引用」
   即可保证另一平台的产物里不含其逻辑（当前 `window_controls_stub.dart` 为全平台共用的
   Noop，本身无平台依赖）。
4. 新增能力同理：`xxx.dart`（接口）+ `xxx_windows.dart` / `xxx_android.dart` / `xxx_ohos.dart` / `xxx_stub.dart`。

> 已有先例（可作为模板）：`lib/services/chinese_convert_{service,stub,native}.dart`、
> `lib/platform/window_controls*.dart`。

## 四、`installer/` 边界

- 仅 Windows，**只有** `echohymn.iss`、`ChineseSimplified.isl`、`app_icon.ico`、`make_payload.py`、
  `prepare_staging.py`、`payload_manifest.txt` 入库。
- `installer/output/`、`installer/payload.7z`、`installer/staging*/` 均在 `.gitignore`（可再生产物）。
- 未来如需 Android 的「应用商店包」或鸿蒙 `.hap` 签名产物，不要塞进 `installer/`，
  而是：Android → `release/android/` 内的 APK（必要时加 `tools/build_aab.ps1`）；
  鸿蒙 → `release/ohos/`。

## 五、`hymn_crawler/` 边界（爬虫模块，2026-12-27 迁入）

原为独立仓库（WSL `/home/zjx/hymn_crawler`，自管 git），2026-12-27 整体并入本仓库、改由本仓库管理。

- **代码**：`crawler_core/`（API 客户端 · 下载 · 探针 · 校验 · DB 迁移 · 音频时长/响度）、
  `crawler_api.py`（统一入口，`--step 1-12`）、`tool/`（数据处理工具）、`test/`（pytest）、
  `config/`（依赖与门禁配置）、`legacy/`（Selenium 保底入口）、`docs/`（爬虫自身文档）、
  `data/`（爬虫产物 `probe_report.json` / `final_report.txt` / `loudness_report.json`）。
- **简谱（jianpu）不在此模块（2026-12-27 移除）**：原 v8 PPT 带简谱歌词 / v9 官方简谱 PDF 曲谱两条管线
  （`ppt_jianpu.py`、`pdf_jianpu.py`、`pdf_score.py`、`jianpu_sync.py`、对应 `tool/`、OCR 脚本与测试）已删除；
  谱面数据统一由本仓库 `jianpu_score/jianpu_row/jianpu_cell` 三表 + `tools/import_apk_csv.py` 等负责。
- **数据落点（关键）**：`crawler_core/config.py` 是唯一真源 ——
  `SAVE_ROOT=<repo>/data/Hymn_Downloads`、`DB_PATH=<repo>/data/tjc_hymn.db`、
  库内路径基准 `PATH_BASE=<repo>/data`（库内存 `Hymn_Downloads/<目录>/<文件>`，**`/` 分隔**）。
  **模块目录内不再放数据库与下载资源**（搬进仓库时未复制，避免两份）；离线/沙箱可用
  环境变量 `CRAWL_DATA_ROOT` 覆盖基准目录。
- **音频归一化**：官网原始音频 ≈ −23 LUFS，App 内既有音频已归一化到 ≈ −15 LUFS →
  爬虫下载的音频必须归一化。实现 = 复用 `tools/normalize_audio_loudness.py`（唯一口径），
  适配层 `crawler_core/loudness.py`，入口 `python -m crawler_core.loudness` 或 `crawler_api.py --step 12`；
  下载步骤（Step 4 / 菜单 4、7 / Step 10）结束后**自动**对本次新下载音频所在目录做增量归一化，
  原文件备份到 `_shots/audio_orig/`（与既有备份同址），已达标文件 |增益| < 0.3 dB 自动跳过（幂等）。
- **数据差异规则（2026-12-27 定稿）**：换版（改标题 / 换整首歌词）**不自动照搬** → 只写
  `hymn_crawler/data/replacement_review.json` 人工对账；源考 / 作词 / 作曲「官网改 → 同步、官网清空 → 保留」；
  **标题以本地 PDF 为准**（库内已有标题不被官网覆盖）；音频「官网有本地无 → 下载（含归一化 + 时长），
  官网无本地有 → 保留」。细则见 `hymn_crawler/README.md`「数据差异处理规则」。
- **测试**：`cd hymn_crawler; python -m pytest -c config/pytest.ini test -q`
  （`test/conftest.py` 是隔离护栏：测试期间 `data/tjc_hymn.db` 被改动即判失败）。
- **禁**：不要把 `hymn_crawler/Hymn_Downloads/`、`hymn_crawler/tjc_hymn.db` 再建回来（会与 `data/` 双份漂移）。

## 五之二、`album_core/` 边界（专辑模块，2026-12-27 立项，**规划中 · 代码尚未建立**）

官网【專輯】模块（`sacredmusic.tjc.org.tw/album`）是与【讚美詩】（474 首）**独立的第二内容源**，
计划（P1 起）落在与 `crawler_core/` 平行的子包：`hymn_crawler/album_core/` + 入口 `hymn_crawler/album_api.py`
（`--step 1-6`）。

- **代码**（规划）：`album_core/{config,api_client,naming,album_db,sync,downloader,duration,playlist,verify}.py`。
- **数据落点同诗歌、不得另建**：DB = `data/tjc_hymn.db`（新增三张 `album` / `album_track` / `album_playlist` 表，
  与既有 7 张表零交集）；素材 = `data/Hymn_Downloads/A<NN>_<专辑名>/`（音频 `A<NN>_<曲号>_<曲名>.mp3`、
  封面 `A<NN>_封面.png`、`checksums.json`）；爬虫产物 = `hymn_crawler/data/album_*.json`。
  **禁止**在 `hymn_crawler/` 下另建 DB 或 `Hymn_Downloads/`（同 §五 的禁令）。
- **不动诗歌口径**：不改 `tjc_hymn` / `hymn_category` / `jianpu_*` 的行与结构；不改 `crawler_core/*` 的既有函数
  （只 import 复用 `config` 路径单源、`api_client.fetch_with_retry`、`loudness`、`checksums`、`naming.db_rel_path`）。
- **文档**：`docs/Album/`（入口 `docs/Album/STATE.md`），口径见 `docs/Album/DATA_SPEC.md`。

## 六、相关文档

- `release/README.md` —— 产物布局与保留策略
- `docs/Android/STATE.md` —— Android 阶段与工单进度
- `docs/Android/ANDROID_PLAN.md` §1.4 —— 体积构成（APK 46.5 MB 实测）
- `docs/Album/STATE.md` —— 专辑模块续接入口（阶段 / 下一工单 / 验收命令）；`docs/Album/DATA_SPEC.md` —— 专辑数据口径唯一真源
- `docs/sessions/` —— 会话记录（按 `## 任务 N` 分段）
