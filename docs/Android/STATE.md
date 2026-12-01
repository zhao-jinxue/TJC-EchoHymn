# Android 开发状态（唯一续接入口）

**更新**：2026-11-29 ｜ **阶段**：**M5 发布（v1.9.12 · 主体 APK + installer 数据包 + 逐文件校验）** ｜ **分支**：`main` ｜ **最后提交**：`3dd4df5`（2026-11-29：piano 轮收尾提示词）

## 当前

- **版本**：`pubspec 1.9.12+13`；tag `android-v1.9.0-phone` … `android-v1.9.12-phone`（13 个，均已推送 origin）
- **release 主体**：`release/android/echohymn_android_<时间戳>_<sha>/EchoHymn-full-v1.9.12-<sha>.apk` —— **54.2 MB**（程序 + 数据库，无素材）
- **installer**：`installer/output/android/` —— `EchoHymn-v1.9.12.apk` + 6 个数据包 + `SHA256SUMS.txt` + `BUILD-INFO.txt`
- **Windows installer（2026-11-28 重建）**：`installer/output/windows/` —— `EchoHymn_Setup_v1.9.12.exe`（**68.7 MB**，
  SHA256 `1B2BB1DC…4A601`）+ `EchoHymn_Data_v1.9.12.7z`（**2.97 GB**，SHA256 `D7A50009…90890`）+ 两份 `.sha256`；
  载荷 = commit `cb971fa` 的 Windows release（staging 3020 素材 / 3.12 GB）；**`verify_installer.ps1` 未跑**（需管理员 PowerShell）
- **M5**：F-1 ✅ · F-2 ✅ · F-3 ✅（§7.4 仅「真机走查」待用户；替代音频已逐首核对 474/474）
- **UI 动作测试（lite 轮全量，2026-11-28）**：脚本 `tools/android_ui_action_test.ps1`；首跑 **OK 48 / NG 1 / N/A 3**（52 条，1414 s，49 张截图）；
  基线 commit `b6b76d3`；**E05 当日已修（方案 A）** → 复测 `-Cases E05,E01,E04,F02,M01,O01` **6/6 OK** ⇒ **等效全量 OK 49 / NG 0 / N/A 3**；
  报告 `hymn_app/test/android/reports/UI_TEST_REPORT_2026-11-28.md`（§6 修复记录）+ `UI_RETEST_RUN_2026-11-28_e05_fix.md`
- **形态实证（2026-11-28）**：同一个 lite APK 放入前 10 首钢琴音频 → 冷启动日志
  `抽样 10 首：钢琴=true / 人声=false / 扫描图=false → piano`，UI 出现模式行「♪ 歌词」+ 底部播放条
  （`_shots/android/piano_form_probe.png`；方法见 `docs/Android/TRIAL_GUIDE.md` §五）→ **piano / vocal / full 可在模拟器本地构造验证，无需真机、无需换包**
- **形态专项用例（2026-11-28 新增，未执行）**：`hymn_app/test/android/piano_ui_action_test_cases.md` ·
  `vocal_ui_action_test_cases.md` · `full_ui_action_test_cases.md`（通道 A 导入 + 版本差异速查 + 手工项清单）；
  注意脚本 `-Round piano/full` 的编排项**尚未实现**（会标 N/A）：J/K/L 需手工跑，**H/I 已脚本化**（`-Cases H01…I07`），通用项复用 `-Round lite -Cases …`
- **阶段 0 完成（lite 补 H/I，2026-11-28 会话）**：`tools/android_ui_action_test.ps1` 新增 `Case_H01~H06` / `Case_I01~I07`
  （含 `Tap-SearchClear` 定位输入框「✕」、截图取色 `Get-ShotPixelHex`、配色行横向滑动寻址等 helper）→
  **OK 10 / NG 1（I06 · P2）/ N/A 2（H02/H03 需中文 IME）**，411 s / 20 张截图；基线 commit `7502c41` + 自建 lite x64 包
  （55.6 MB），形态日志 `→ lite`；报告 `hymn_app/test/android/reports/LITE_HI_TEST_REPORT_2026-11-28.md`；
  主清单覆盖 **52 → 65 条已执行（OK 59 / NG 1 / N/A 5）**，剩 17 条属形态轮（J/K/L02~L04）
- **lite 全量 65 条（2026-11-28 会话，当前基线）**：H/I 已并入 `-Round lite` 编排 → `-Fresh` 全量
  **OK 62 / NG 0 / N/A 3**（1907 s / 71 张截图；N/A = E02/E03 需扫描图包、O08 需音频形态）；
  报告 `hymn_app/test/android/reports/UI_TEST_REPORT_2026-11-28_full65.md`；logcat overflow/FATAL/ANR **0 命中**
- **I06 已修（方案 A，2026-11-28）**：新增 `tools/gen_app_version.ps1`（`pubspec.yaml` → `lib/generated/app_version.dart`，
  `-Check` 可校验），`build_android_release.ps1` / `publish_all.ps1` 构建前自动同步；关于页显示
  `v1.9.12（build 13）` + `形态：读谱版（lite） · 无播放功能`（运行时 `AudioVariant`）；I06 由 NG → **OK**；
  `flutter analyze` 0 issue + `flutter test` 83/83
- **piano 轮（2026-11-29，**本轮完成**）**：通道 A 导入 4 包（`piano-0-237` / `scores-0-237` / `scores-238-474` / `piano-238-474`）
  → `files/Hymn_Downloads` **1421 文件**，冷启动 `钢琴=true / 人声=false / 扫描图=true → piano`；
  通用项脚本 42 条（脚本口径 32/8/2 → 复核 **40/1/1**）+ 手工 30 条 → **可判定 72 条：OK 65 / NG 2 / N/A 5**；
  NG = **K07**（249 替代音频缺失 · P1）· **O07**（旋屏后播放条进度归零 · P2）；
  报告 `hymn_app/test/android/reports/PIANO_UI_TEST_REPORT_2026-11-29.md`（+ 自动段 `…_auto.md`），
  用例「实际结果」列已回填；**设备已复原 lite**（删 `Hymn_Downloads` / `pack_manifests` → `→ lite`），4 个 zip 仍在 `/sdcard/Download`
- **piano 轮新增缺陷（未修，待定）**：**NG-3** 导入完成进度框不关闭（`maybePop` 撞 `PopScope(canPop:false)`，3/3 复现）；
  **NG-4** 249 替代音源 `249_人聲版.mp3` 被「导入钢琴」类别规则丢弃；**NG-5** 旋屏后播放条进度/总时长归零；
  **NG-6** 设置页「后台播放 / 媒体通知」「屏幕常亮」置灰 + 陈旧文案「计划 M4 系统集成」
- **K04/K05/A03/O08 本轮 N/A 的原因（重要口径）**：本轮 x64 包用 `--dart-define=AUDIO_VARIANT=lite` 构建，
  `main.dart` 的 `if (Platform.isAndroid && kHasAudio)` 在能力检测**之前**求值 → 不初始化 audio_service
  → `dumpsys media_session` 仅空会话 `state=NONE(0)`、无媒体通知、不弹通知权限。**形态轮应改用 `AUDIO_VARIANT=full` 的 x64 包**
  （运行期形态仍由素材判定），或评估「检测完成后再初始化媒体会话」
- **lite 仍有 media session（2026-11-29 新发现，已并入阻塞表）**：`dumpsys media_session` 见
  `com.echohymn.app.lite/media-session/380` + `MediaButtonReceiver`，但 `state=NONE(0)`、无通知；
  `Case_A03` 只查应用日志 → 漏检（修法待批：`A03` 增补 `dumpsys` 断言）
- **H02/H03 中文输入已打通（2026-11-28）**：自建**测试用**无界面 IME `com.echohymn.adbime/.TestIme`
  （`am broadcast -a ADB_INPUT_B64` → `commitText`；**源码 `tools/test_ime/` + 一键 `tools/build_test_ime.ps1`**，
  步骤见 `TRIAL_GUIDE.md` §六）；ADBKeyboard 2.0 因缺 `RECEIVER_EXPORTED` 在 API 36 收不到广播（已卸载）；
  实测 `恩典` → 50 条、`平安` → 83 条
- **下一步（新会话）：修复轮（piano 轮 4 条缺陷 + 脚本增强 + 通知链复测）** → 提示词
  `docs/Android/UI_TEST_PROMPT_PIANO_FIX.md`（工单 1~5：导入白名单对齐 / 进度框关闭 / 播放条进度恢复 /
  设置页开关文案 / 脚本 `Get-Ui`+`-CaseFile`+`A03` 断言；工单 6 = `AUDIO_VARIANT=full` 包复测 K04/K05/A03/O08）；
  修完再跑 vocal 轮（`vocal_ui_action_test_cases.md`）——**vocal 包同样含 9 首鋼琴版替代音源**，未修会重演 NG-4
- **历史 UI 轮次**：2026-11-23 lite → OK 43 / NG 6 / N/A 3（`UI_TEST_REPORT_2026-11-23.md`）；
  2026-11-26 复测 R01~R07 全 OK / 抽查 8/8 / soak 3 种子通过（`UI_RETEST_REPORT_2026-11-26.md`）；
  2026-11-28 高风险子集 7/7 OK（`UI_RETEST_RUN_2026-11-28_highrisk.md`）

## 架构定稿（2026-11）

| 项 | 定稿 |
| --- | --- |
| 素材分发 | **主体 APK（无素材）+ installer 数据包**：扫描图 / 人声 / 钢琴，各拆 `0-237` 与 `238-474`（每包 <2 GB） |
| UI 形态 | **运行时能力检测**（首启按前十首）→ full / piano / vocal / lite；不再用 Gradle flavor 区分 UI |
| 导入入口 | 首启引导页 + 设置「数据导入（压缩包）」；SAF 选 zip → Kotlin 流式解压 |
| 导入规则 | 只接受 `Hymn_Downloads/<目录>/<编号>_<类型>.<ext>` 且类别匹配；规则外**丢弃不落盘**；同名**覆盖**；目录**自动创建** |
| 完整性 | zip 首条目 `ECHOHYMN-MANIFEST.json`（逐文件 sha256）→ 导入时逐文件校验；设置「素材自检」全量核对 |
| full 音频口径 | **鋼琴版 + 人聲版**（合唱类不打包；仅 `3`/`389` 四部合唱版作人声版替代音源） |
| 替代规则 | piano 1 首（`249`→人聲版）；vocal 11 首（`3`/`389`→四部合唱、9 首→鋼琴）；`substitutionOrder` 按变体优先级 |
| lite | **完全没有播放功能**（无播放条 / 媒体会话 / 通知权限）；底部为 **28dp 浏览条**（上一首 / 当前诗歌 / 下一首） |
| 歌词页（2026-11-18） | 移动端**不显示诗歌名称**；字号按**折行后高度**填满；右上角 `A− / A+` 字号缩放（0.8~2.0，`state.json.lyricScale`）；翻页条紧凑（32dp） |
| 源考 | 移动端宽度**除以字号系数**（不超屏）；正文 14×scale、标题 15×scale（字号档差异明显） |
| 曲谱模式 | **仅 Windows**；Android/iOS 无按钮，残留 `score` 状态回退歌词 |
| 桌面 | 固定构建期变体（full）；Windows 功能零改动 |

## 实测基线

| 项 | 数据 |
| --- | --- |
| 数据 | 474 首 / 21819 行 / 321703 格（APK 内基线校验通过） |
| 主体 APK | 54.2 MB（arm64，正式签名 `CN=EchoHymn`） |
| 数据包 | scores 237.9/249.9 · vocal 229.6/684.6 · piano 545.3/600.7 MB |
| 首启迁移（piano 全量） | 1422 条 / 1.6 GB / 17–18 s / 失败 0（模拟器） |
| 校验 | `piano-0-237` 清单 237 条 → **237/237 哈希一致，0 缺失 0 损坏** |
| UI 走查 | 5 视口 × 3 档字号 = 15/15，`overflow = 0` |
| 16KB page | `zipalign -c -P 16` 通过；arm64 `.so` LOAD `p_align` ≥ 16384 |

## 阻塞 / 待确认

| 项 | 影响 | 状态 / 证据 |
| --- | --- | --- |
| ~~**P0 · `state.json` 启动后被删除（A05）**~~ | 主题/字号/歌词字号/曲目/抽屉持久化间歇丢失 | **✅ 已修 2026-11-26**：唯一临时名 + 失败分支不删目标 + 进程级写队列（`lib/services/app_state_service.dart`，commit `fix(android): A05`）；证据：R01 连续 10 次重启 `state.json` 均存在、字段全保持（`reports/UI_RETEST_REPORT_2026-11-26.md` §2.1）+ 单测 7 条 |
| ~~**P1 · 左抽屉选择诗歌后不自动收起（C02/C06）**~~ | 抽屉覆盖主内容，需手点遮罩 | **✅ 已修 2026-11-26**：手机竖屏覆盖层抽屉选歌后自动收起（横屏双栏/桌面三栏保持常驻）；证据 C02/C06 OK |
| ~~**P1 · 搜索页按返回回不到主界面（O01）**~~ | 需两次返回（第一次被输入法消费） | **✅ 已修 2026-11-26**：输入法收起视为一次返回 + 提交搜索不误触（`lib/screens/search_page.dart`）；证据 O01 OK + 日志「搜索页：输入法被返回键收起 → 回到主界面」 |
| ~~**P1 · 旋屏后歌词节数回到第 1 节（O07）**~~ | 旋屏丢失阅读位置（曲目保留正常） | **✅ 已修 2026-11-26**：`HymnDisplay` 固定 `GlobalKey`（竖屏 `Positioned.fill` ↔ 横屏 `Row/Expanded` 换父时保留 State）；证据 O07 OK（第 2 / 4 节 竖→横→竖） |
| ~~**P1 · lite 用户手册仅 8 节（A04）**~~ | 文案口径不一致 | **✅ 已修 2026-11-26**：新增第 4 节「阅读与浏览」（3 条，音频形态同样适用）→ 手册 9 节；证据 A04 OK + `_shots/android/retest_A04_section.png` |
| **真机走查**（含 SAF 选包 / 素材自检按钮 / 通知栏卡片内容） | F-3 最后一项 | **你**（手动） |
| 首启双引擎初始化（`HomeScreen 初始化` ×2） | 日志噪声 | 已随 A05 修复（并发写不再丢状态）；双初始化日志仍在，无害 |
| ~~**P1 · 旧 `displayMode=jianpu` 回退未回写 state.json（E05）**~~ | lite 上用户不可见（界面正确回退歌词）；状态与实际形态不一致 | **✅ 已修 2026-11-28（方案 A）**：`_isModeAvailable` + `_scheduleLyricsFallback`（post-frame 一次性回写 `lyrics`，防重复/防递归）→ `lib/widgets/hymn_display.dart`；证据：`flutter analyze` 0 issue、`flutter test` 83/83、复测 `-Cases E05,E01,E04,F02,M01,O01` → **6/6 OK**（`reports/UI_RETEST_RUN_2026-11-28_e05_fix.md`）+ 独立取证（设备日志「显示模式不可用 → 回退歌词并回写状态」，`state.json` 由 `jianpu`→`lyrics`） |
| ~~**未整轮回归**~~ | 回归覆盖度 | **✅ 已跑全量 2026-11-28**：lite 轮 52 条 → **OK 48 / NG 1 / N/A 3**（1414 s，`-Fresh`，lite x64 自建包）；报告 `hymn_app/test/android/reports/UI_TEST_REPORT_2026-11-28.md`；剩余 1 NG = E05（见上一行） |
| **piano / vocal / full 三轮**（形态专项用例） | 有音频形态的播放/通知/替代/版本切换回归 | **piano ✅ 2026-11-29 完成**：可判定 72 条 → OK 65 / NG 2（K07/O07）/ N/A 5（K04·K05·A03·O08·E01），报告 `reports/PIANO_UI_TEST_REPORT_2026-11-29.md`；**vocal / full 未跑**（`vocal_ui_action_test_cases.md` · `full_ui_action_test_cases.md`）；脚本 `-Round piano/full` 编排项仍**未实现**（用 `-Round lite -Cases …` 复用通用项） |
| ~~**P0 · 应用内导入钢琴包必崩（Android 16）**~~ | 素材导不进去 → 形态轮 J 组全部阻塞 | **✅ 已修 2026-11-29**：根因 = `MainActivity.kt` 的 `Thread { importZip(...) }` 在后台线程直接 `MethodChannel.invokeMethod`（`processed % 50` 处）→ 新增 `postToFlutter{}`（主线程 Handler）覆盖 5 处通道回调；验证：导入 `piano-0-237` → **导入 237 / 丢弃 0 / 失败 0**（49 s，无崩溃），形态达 `→ piano`；证据 `reports/PIANO_UI_TEST_REPORT_2026-11-29.md` §五 |
| **P1 · lite 形态仍有 media session（与定稿口径冲突）** | lite「无媒体会话」不成立；`A03` 只查应用日志 → 漏检 | **未修/待定**：`dumpsys media_session` 见 `com.echohymn.app.lite/media-session/380` + `MediaButtonReceiver`，但 **`state=NONE(0)`、无通知**（piano 轮实测 13:30）；根因补充：本轮 x64 包用 `AUDIO_VARIANT=lite` 构建，`main()` 的 `kHasAudio` 在能力检测前求值 → **audio_service 从未初始化**；建议 `A03` 增补 `dumpsys` 断言（需你批准） |
| **P1 · NG-3 导入完成后进度框不关闭**（2026-11-29 新发现） | 导入收尾交互阻断：必须强杀应用；结果 SnackBar 被遮挡 | **未修（待你定）**：`settings_page.dart` `_PackProgressDialog` 用 `maybePop` 撞 `PopScope(canPop:false)` → 不弹栈；3/3 复现（`已处理 450/451/200` 停住，日志与文件数均正常）；**= 上一轮「未决①」的真实成因**；参考修法 `Navigator.pop()` / `removeRoute` |
| **P1 · NG-4 第 249 首（piano 替代音源）无音频**（2026-11-29 新发现） | piano 形态下唯一替代曲目永不可播（K07 失败）；播放失败**无界面提示** | **未修（待你定）**：`piano-238-474.zip` 内 `249_人聲版.mp3` 被 `packAllowed(kind=piano)` 的「必须含 鋼琴版」规则丢弃 → `导入 236 / 丢弃 1`、自检 `缺失 1`、播放 `ENOENT`；修法 ①放宽规则 ②构建侧白名单 ③改名，三选一 |
| **P2 · NG-5 旋屏后播放条进度/总时长归零**（2026-11-29） | 用户看到 0:00/0:00（实际播放位置保留，续播衔接） | **未修（待你定）**：`O07_portrait_back.png`；推断播放条重建后未回读 service 当前值，等下个 position 事件才刷新 |
| **P2 · NG-6 设置页播放开关置灰 + 陈旧文案**（2026-11-29） | piano 形态下「后台播放 / 媒体通知」「屏幕常亮」显示「试用版暂未开启（计划 M4 系统集成）」，误导用户 | **未修（待你定）**：`settings_page.dart` `_buildPlaybackSection()` 硬编码 `value:false, onChanged:null`；M4 已完成，文案需与实态一致 |
| **P1 · NG-7 冷启动直接进「五线谱」时模拟器 ANR**（2026-11-29，待定性） | 冷启动 25 s 无响应、弹「无响应」 | **未定性/未修**：`anr_2026-11-29.txt` 主线程阻塞在 `FlutterJNI.nativeSurfaceCreated`（等光栅线程）；同会话改歌词模式后未复现 → 判为模拟器软件 GPU + 2048px 谱面解码；真机需复核，**形态轮建议冷启动固定 lyrics 模式** |
| ~~**H（搜索页 6 条）+ I（设置页 7 条）未覆盖**~~ | lite 覆盖缺口 | **✅ 已补并全量通过（2026-11-28）**：`Case_H*/Case_I*` 已实现且**并入 `-Round lite`**（全量 65 条）→ **OK 62 / NG 0 / N/A 3**（`reports/UI_TEST_REPORT_2026-11-28_full65.md`）；H02/H03 中文输入走测试用 IME（`TRIAL_GUIDE.md` §六） |
| ~~**P2 · 「关于」页版本号 / 形态文案陈旧（I06）**~~ | 用户可见版本信息不实（v1.8.5 vs 1.9.12），且看不到当前形态 | **✅ 已修 2026-11-28（方案 A）**：`tools/gen_app_version.ps1`（pubspec 单源 → `lib/generated/app_version.dart`）+ 关于页显示版本与 `形态：读谱版（lite）`；证据：I06 **OK**（全量轮）、`flutter analyze` 0 / `flutter test` 83/83 |
| 横屏 + 特大字号需纵向滚动；320dp 顶栏需横向滑动 | 观感 | 可接受 |
| 极短歌词（1~2 行）放大到 96sp 上限后仍有少量留白 | 观感 | 待你定（可放宽上限） |
| 桌面 Windows 实机不退化验证（v1.9.12） | 桌面对齐 | 你抽空开一次 exe |

## 环境变更（换机 / 清缓存时需复原）

| 项 | 值 |
| --- | --- |
| `PUB_CACHE` | `E:\pub-cache`（中文路径会导致 `:jni` CMake 崩溃） |
| `kotlin.incremental` | `false`（跨盘符增量编译报 `different roots`） |
| native-assets | 保持启用（`objective_c` 强制要求） |
| NDK / CMake | `D:\Android\Sdk\ndk\28.2.13676358` · `cmake\3.22.1` |
| AVD | `echohymn_phone36`（API 36；数据分区 16 GB / RAM 4 GB，用于大包验证） |
| 后台构建 | `Start-Process` 会话 PATH 必须含 `System32` + Git，否则 flutter 报 `Unable to find git` |
| 测试输入法（仅 UI 自动化） | `com.echohymn.adbime/.TestIme`（自建无界面 IME，`ADB_INPUT_B64` 广播注入中文）。**源码入库 `tools/test_ime/`**，一键 `pwsh -NoProfile -File tools\build_test_ime.ps1 -SelfCheck`（构建输出在 `_shots/adbime_build/`，gitignored）；ADBKeyboard 2.0 在 API 36 不可用（已卸载） |

## 最近里程碑

| M0 | M1 | M2 | M3 | M4 | M5 | M6 |
| --- | --- | --- | --- | --- | --- | --- |
| ✅ | ✅ | ✅ | ✅ | ✅ | ✅（F-3 待真机走查） | ⬜ |

## 会话约定（摘要）

- 一会话 1~2 个工单；收尾：更新本文件 → `git status` 干净 → 写会话日志
- 启动：读本文件 → `IMPLEMENTATION_PLAN.md` 当前阶段节 → `ANDROID_PLAN.md` 相关片段 → `git log -3` + `git status`
- 当前日志卷：`docs/sessions/2026-11/2026-11-29_21-18-14.md`（piano 轮收尾：4 包导入 + 通用项 42 + 手工 30 → OK 65 / NG 2 / N/A 5）
- 全量回归口径：模拟器 x86_64 → 必须自建 lite x64 包（`--flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=lite`），
  再 `-Fresh -Apk hymn_app\build\app\outputs\flutter-apk\app-lite-release.apk`（55.6 MB，**65 条 / 约 32 min**）
- UI 动作测试：用例 `hymn_app/test/android/ui_action_test_cases.md`（A~O，已回填 lite 轮结果）；执行
  `pwsh -NoProfile -File tools/android_ui_action_test.ps1 -Round lite -Package com.echohymn.app.lite`
  （`-Fresh -Apk <x64 lite apk>` 可首启；报告自动写 `hymn_app/test/android/reports/UI_TEST_REPORT_<日期>.md`）
- H/I（搜索页 / 设置页）已脚本化并**并入 `-Round lite` 全量**；单独跑：`… -Cases H01,H02,H03,H04,H05,H06,I01,I02,I03,I04,I05,I06,I07`
  （H02/H03 中文走测试 IME；未安装时记 N/A 并写明原因）
- 形态轮（piano/vocal/full）跑法：先用通道 A 导包 → 冷启动确认 `→ <形态>` →
  `… -Round lite -Package <pkg> -Cases A02,A04,B01…O07 -ReportPath …_auto.md`（**不要用 `-Round piano/full`，编排未实现**）→
  再逐条手工跑 G/K/E02·E03/J/I04·I06/B06/O08 等 ⛔ 项；**播放中 `uiautomator dump` 会 `could not get idle state` 失败**，
  脚本会读到旧树（piano 轮 4 条假 NG 的成因）→ 断言前先暂停播放或修 `Get-Ui`
- 形态轮包相关注意：x64 自建包若用 `--dart-define=AUDIO_VARIANT=lite`，`main()` 不会初始化 audio_service
  → 通知/媒体会话/息屏类用例只能记 N/A；需 `AUDIO_VARIANT=full` 的 x64 包才能真正验 K04/K05/O08/A03
- 收尾复原：`adb shell rm -rf /data/data/<pkg>/files/Hymn_Downloads /data/data/<pkg>/files/pack_manifests` → 冷启动应回到 `→ lite`
- 修复后复测：`hymn_app/test/android/ui_action_retest_cases.md`（缺陷复测 R01~R07 + 回归抽查 + 随机动作 soak）；
  soak 命令 `… -RandomActions 200 -Seed 20261123`（产物 `_shots/android/soak_<种子>_<时间戳>.md`）
