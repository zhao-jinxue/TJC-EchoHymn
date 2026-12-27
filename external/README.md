# external/ — 本机外部资产（不入库）

> 建立于 2026-12-27。把原先散落在 `E:\` 根下的两个「与本项目有关联但不应入库」的目录
> 收进仓库目录，便于统一管理与备份。
>
> **除本 README 外，本目录全部被 `.gitignore` 忽略**（规则 `external/*` + `!external/README.md`），
> 克隆仓库后本目录只有这份说明；**`git clean -xdff` 会把它们一起删掉**（删了不影响源码，见下表「恢复方式」）。

## 目录清单

| 子目录 | 来自（2026-12-27 迁入前） | 用途 | 谁在用它 | 恢复方式 |
| --- | --- | --- | --- | --- |
| `pub-cache/` | `E:\pub-cache` | Flutter / Dart 包缓存（`PUB_CACHE`，71 MB / 7355 文件） | 本机用户环境变量 `PUB_CACHE` 指向此；`tools/publish_android.ps1`、`tools/build_android_release.ps1` 会在未设置/失效时自动回落到此 | 删了 → 重新 `flutter pub get` 会自动下载（需能访问 `pub.flutter-io.cn`）；已同步更新环境变量，无需手工改 |
| `apk_re_tjc/` | `E:\apk_re_tjc` | TJC 参考 APK（`com.tinanlin.tjc_hymn_cn_v2.4.2`）的**逆向取证工作区**：`extracted/assets/`（474 CSV + 474 GIF）、`ui*.xml`、`shots/`、一次性分析脚本（19 MB / 1197 文件） | ① `tools/import_apk_csv.py` 的 `APK_WORKSPACE` / `EXTRACTED_ASSETS` 指向此：**APK 缺失时**用 `extracted/assets/*.csv` 作 CSV 回退来源；② `tools/jianpu_csv_selftest.py` 的 `--ui` 默认值 = 此处的 `ui8.xml`（L3 证据）；③ 构建链不读它 | 从 APK 重新解包/复查，步骤见 `docs/knowledge/TJC_APK_JIANPU_RENDER.md` §8；APK 在 `data/com.tinanlin.tjc_hymn_cn_v2.4.2.apk`（仓库内，`data/*.apk` 忽略不入库） |

## 为什么 PUB_CACHE 必须放在非中文、且与项目同盘的路径

- **中文路径**（默认 `C:\Users\<中文用户名>\AppData\Local\Pub\Cache`）：`:jni`（audioplayers 的传递依赖）的
  CMake 在 Windows 上抛 `MalformedJsonException: Invalid escape sequence ... $.buildFiles[0]` → 构建直接失败。
- **跨盘符**（Pub 缓存在 C:、项目在 E:）：Kotlin 增量编译抛
  `IllegalArgumentException: this and base files have different roots`
  （已在 `hymn_app/android/gradle.properties` 用 `kotlin.incremental=false` 兜底）。
- 迁到 `E:\EchoHymn\external\pub-cache` 后：纯 ASCII、与项目同盘（均为 E:），两条坑都避开；
  路径长度最大值 ~192 字符（本机 `LongPathsEnabled=1`）。

## ⚠️ 改完 `PUB_CACHE` 要重启 VS Code（否则 IDE 会按旧路径建空壳缓存）

VS Code 的 Dart/Flutter 扩展在**启动时**就捕获了环境变量，之后会反复后台执行
`dart pub outdated --show-all --json` 等命令。改环境变量后若不重启 VS Code：

- 这些子进程仍按旧 `E:\pub-cache` 解析缓存，于是又在该路径下建出**空壳缓存**
  （只有 `hosted/pub.flutter-io.cn/.cache/*-versions.json` + `_temp/`，**没有真正的包**，8~10 MB）；
- 期间还会因文件被占用而无法删除/改名该目录（`Access to the path is denied`）。

处理：**退出并重开 VS Code**（至少 `Ctrl+Shift+P` → `Developer: Reload Window`），然后

```powershell
Remove-Item -LiteralPath 'E:\pub-cache' -Recurse -Force   # 删掉旧路径残留的空壳缓存
```

## 迁移动过的引用（同日已同步）

- 环境变量：用户级 `PUB_CACHE` → `E:\EchoHymn\external\pub-cache`
- 脚本：`tools/publish_android.ps1`、`tools/build_android_release.ps1`（回落逻辑改为仓库内 `external\pub-cache`）
- 文档：`docs/Android/STATE.md`、`docs/Android/UI_TEST_*.md`、`docs/Android/ANDROID_PLAN.md`、
  `docs/knowledge/TJC_APK_JIANPU_RENDER.md`、`docs/Windows/SCORE_SELFTEST.md`、`release/README.md`、
  `hymn_app/test/android/*_test_cases.md`、`hymn_app/lib/platform/desktop_pack_import.dart`、
  `tools/jianpu_csv_selftest.py`、`tools/migrate_ruanzhu_docs.py`、`docs/knowledge/PROJECT_LAYOUT.md`
  （`docs/sessions/**` 与历史报告按「历史不改写」保留旧路径）
