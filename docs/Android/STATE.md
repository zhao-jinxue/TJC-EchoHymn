# Android 开发状态（唯一续接入口）

**更新**：2026-12-30 ｜ **阶段**：**v2.1.6 修复 v2.1.5 打包用错 flavor（主体包必须 full）+ 媒体会话按运行时能力初始化** ｜ **分支**：`main` ｜ **封板**：tag **`v2.1.6`** / **`android-v2.1.6-phone`**

## 当前

- **2026-12-30 v2.1.5 真机复测两处问题（同根因：主体包误用 lite flavor）→ v2.1.6 修复**：
  ① 真机「播放时没有常驻媒体通知」②「关闭系统蓝牙会暂停，但耳机 / 车载自己断开（系统蓝牙仍开）不暂停」。
  **根因（打包失误）**：v2.1.5 的 `installer/output/android/EchoHymn-v2.1.5.apk` 是 **lite flavor**
  （`aapt2 dump badging` → `com.echohymn.app.lite`，`--dart-define=AUDIO_VARIANT=lite`），
  而 `main.dart` 当时的判据是**构建期** `kHasAudio` → 启动即 false → **通知权限申请 + `audio_service` 媒体会话/前台服务整体被跳过**
  → 无通知；且无前台服务 → HyperOS 息屏/后台限权 → 原生蓝牙断开上报送不到 Dart（只能在前台「关系统蓝牙」时靠 becoming-noisy 暂停）。
  （自动发布产出的正确主体包是 `EchoHymn-full-v2.1.5-42c98b2.apk` = `com.echohymn.app`。）
  **修复**：① `tools/build_android_installer.ps1` 加护栏 —— 默认取 `app-full-release.apk`，用 `aapt2` 核对
  `applicationId == com.echohymn.app`（不符直接 `throw`；无 aapt2 时按文件名拒绝 lite/piano/vocal）；
  ② 媒体会话抽成 `lib/services/media_session.dart` 的 **`ensureMediaSession()`（幂等）**，`main()` 只作快路径，
  `HomeScreen._init()`（**探测后**）与 `_onImportTick()`（导入素材后）按**运行时能力**补初始化并 `attachMediaHandler`（lite 形态仍不注册）；
  ③ `AudioRouteMonitor.kt`：轮询每拍刷新 `bluetoothOutputConnected`、`wasBt/nowBt` 日志、非蓝牙场景不误报
  （注：想改用 `AudioManager.getDevicesForAttributes()` 取「活动输出」在 compileSdk 36 公开 SDK 里编译不过 → 仍用 `getDevices`）。
  **验证**：`flutter analyze` 0 · `flutter test` 225/225 · `aapt2` 核对新 APK `com.echohymn.app 2.1.6(42)` ·
  模拟器（x86_64）两轮：full 包 → `media_session active=true state=PLAYING(3)` + 通知 `NO_CLEAR|FOREGROUND_SERVICE`
  + `AudioService isForeground=true`；lite 包 → 启动弹出通知权限请求、允许后同样有会话/通知/前台服务。
  版本 **v2.1.6+42**，tag `v2.1.6` / `android-v2.1.6-phone`（commit `d3d6b88`）；自动发布双平台 OK；
  ⚠️ 真机若装过 v2.1.5 误发包（`com.echohymn.app.lite`，桌面上会出现**两个同名 EchoHymn 图标**——
  manifest `android:label` 各 flavor 都是 `EchoHymn`、图标相同），需**手动卸载 `.lite` 那一个**
  （设置 → 应用管理 → 搜 EchoHymn → 两条里看包名 / 版本 2.1.5；或 `adb uninstall com.echohymn.app.lite`）；
  正版 `com.echohymn.app` 的素材与歌单不受影响（两个包名各自独立数据）。
  安装包：`installer/output/android/EchoHymn-v2.1.6.apk`（54.8 MB，**com.echohymn.app** / 42，
  SHA256 `c59f9e04…d1b4c`，源 = `EchoHymn-full-v2.1.6-d3d6b88.apk`，已过 flavor 护栏）·
  `installer/output/windows/EchoHymn_Setup_v2.1.6.exe`（108.4 MB / `DF97FBCC…1B09`）；旧 v2.1.5 两件已删。
  ⚠️ **打包铁律**：Android 主体包只能是 **full flavor**（`com.echohymn.app`）；lite/piano/vocal 带
  applicationId 后缀，`main()` 的构建期 `kHasAudio` 会是 false（≠ lite 的自建测试包才会触发）——
  现已有 `build_android_installer.ps1` 的 aapt2 护栏拦住。
- **2026-12-29 五项 Android 体验优化（不改 Windows）**：① 歌词翻页切「手动」后，歌词区**左右滑**翻页（只换小节、不换诗歌；自动模式仍随播放进度）；
  ② 手机顶栏/导航条/设置预览标题改为「**1 颂赞独一真神**」（桌面顶栏仍「第 N 首《名称》」）；
  ③ ⋮ 菜单 = 诗歌源考 / 设置 / **用户手册**（原「关于」与「设置」重复）→ 设置页**移除「帮助」「关于」**两组，
  帮助并入全屏手册底部「启动时显示本手册」，关于内容成为手册**底部「关于」段**（版本 + 形态 + 致谢）；
  ④ 屏幕常亮补齐：新通道 **`echo_hymn/screen_awake`**（`MainActivity.kt` 的 `FLAG_KEEP_SCREEN_ON`）+ `lib/platform/screen_awake.dart`，
  仅「歌词模式 + 翻页=自动 + 正在播放」时开启（暂停 / 切谱面 / 切手动 / 离开页面即释放）；
  ⑤ 设置 → 播放 新增「**自动播放**」开关（默认开，`state.json.autoPlay`）：关闭后切换诗歌 / 切换音频版本 / 搜索命中 /
  本首播完都**不自动起播**（只能点播放键），正在播放时切歌仍保持播放（`models/autoplay_policy.dart` 统一闸门在 `AudioService.playHymn`）。
  配套：`test/autoplay_policy_test.dart`（+5）、`app_state_service_test.dart`（+2，共 **225/225**）、`flutter analyze` 0；
  手册两端文本（Android `android_manual_sections.dart`）· `UI_CONFIRMATION_ANDROID.md` §3.1.7/§3.1.8 · `CODE_REFERENCE.md` §2.2.3；
  `tools/android_ui_action_test.ps1` 标题正则 / ⋮ 菜单 / `Open-Manual` / I05 / I06 同步。
  **模拟器实测**（`echohymn_phone36` x86_64 + lite x64 包 + 投放第 1 首钢琴/人声音频 → `full`）：五项逐条通过（截图见 `_shots/android/v215_*.png`）。
  ⚠️ 模拟器必须 `-TargetPlatform android-x64` 出包（arm64 包装不上：`libflutter.so is for EM_AARCH64`）。
  **发布**：版本 **v2.1.5+41**，tag `v2.1.5` / `android-v2.1.5-phone`（commit `42c98b2`）；自动发布双平台 OK；
  `installer/output/windows/EchoHymn_Setup_v2.1.5.exe`（108.4 MB / `445C842C…CC527`）·
  `installer/output/android/EchoHymn-v2.1.5.apk`（54.8 MB / `4421183a…cfe7c`，6 个数据包复用）。
- **2026-12-29 补修第 445 首《恩典大過我罪愆》（ASR 人工放行机制 `apply --allow`）**：
  用户问「445 修复了吗」——① 该首 **原先没修**：medium 完全听不清（页匹配率 `0.081/0.129/0.419/0.065`），
  被质量门拦下，DB 仍是旧表 `[59.8, 113.0, 166.2]` 且 `conf=0.47 < 0.5` → App 实际走「扣前奏等分」
  （62.5 / 116.6 / 170.7，第三界晚 17 s）。② 改用 **`large-v3` 复跑**（224.8 s 音频 ≈ 120 s CPU）：
  页匹配率 `0.355/0.274/0.484/0.548`、分页时长均匀度 **0.98**、三个界全部落在停顿起点 →
  得 **`[61.5, 107.6, 155.1]`**；用转写词表核对结构：页1（13.3→61.8，正歌1 + 副歌两段）、
  页2（62.5→106.4，副歌末「恩典大過我的眾罪愆」后 **连唱** 接正歌3「過犯眾多，自己難改變」）、
  页3（106.4→153.3，其后 12.4 s 间奏，正歌4「奇妙的、無窮的大恩典」165.7 起）→ 末两界比真值各晚 ~1.6 / 1.8 s
  （旧表晚 6.6 / 12.9 s）。③ **新增 `apply --allow "编号|版本"`**：人工放行未达标条目
  （`conf` 封顶 **0.70**，仍会被 App 采用）；已写入 `445|人聲版` = `[61.5, 107.6, 155.1]` conf 0.70。
  ④ `data/tjc_hymn.db` 同步 + `assetVersion` 13 → **14**；`selftest` 12/12、`flutter analyze` 0、`flutter test` 219/219。
  **未达标 354 条仍用旧表**（多为 medium 听不清的合唱/混响大录音；后续可对它们批量跑 `large-v3` 复跑）。
- **2026-12-28（二十三）歌词翻页时刻表「ASR 强力模式」（逐首人声识别 + 歌词强制对齐 · 179 条写入）**：
  ① **背景**：用户反馈 393 第二节歌词**出现得晚**、394 第二节**出现得早**。复现：393 人聲版旧表 `conf=0.2`
  被 App 判为不可用 → 退回「扣前奏等分」→ 翻页落 **52.8 / 99.1 s**，而副歌 46.0 s 就唱完（晚 6.2 s）；
  394 旧表 `45.9 s` 早于第 1 节末句（48.9 s 才唱完）。**翻页口径确认为「上一页唱完」**（有停顿落停顿起点、连唱落换句处）。
  ② **新工具 `tools/asr_page_marks.py`**（`run` / `report` / `apply` / `selftest`，12 项纯函数自测）：
  faster-whisper（CPU int8，`medium` 主 + `large-v3-turbo` 补；模型从 **ModelScope** 取，HF/GitHub 不可达）
  → `zhconv` 折叠繁简 → 期望字串（每页 = 正歌 + 副歌，与 `lyricPages` 同口径）vs 识别字串（词内线性插值）带状 NW 对齐
  → 每页**起始锚点**（该页首句唯一文本）+ **页内最后一个可信词**（去零时长 / 「≥3 词同刻」幻觉爆发 / 固定幻觉短语 /
  局部密度过滤）→ 在 `[本页锚点, 下页锚点]` 的**人声停顿**里按 `0.8×min(停顿长,3) − 0.6×|停顿起点−页末| + 2.0×(贴下页锚点)`
  取最优（停顿先按间隔 ≤1.2 s 合并）；**该页最后一字被听到时**直接用尾行匹配收尾（否则会被下一节的词拖晚 9~15 s）。
  质量门：锚点齐全 + `min(页匹配率) ≥ 0.30` + 分页时长均匀度 ≥ 0.75 + `conf ≥ 0.5`（**不达标不写库、沿用旧表**）。
  ③ **落地**：534 个音频（人聲版 466 + 四部合唱版 69 中可跑项）**达标 179 条**写入 `audio_marks`
  （人聲版 **152** / 四部合唱版 **27**，形态 `{marks, conf, src:"asr"}`）；未达标 355 条沿用旧表。
  用户两首：**第 393 首 `[47.2, 89.8]`(等分 52.8/99.1) → `[46.6, 91.7]`（conf 0.95）**；
  **第 394 首 `[45.9, 88.2]` → `[50.1, 87.4]`（conf 0.95）**。抽查 244《主我願像祢》旧 `[85.7]` → **`[115.4]`**
  （前奏后先唱副歌，旧表落在正歌中段）、391《永不孤單》旧 `[106.5, 193.2]` → **`[93.0, 161.1]`**、
  13 《無人能比耶穌》`[50.6, 92.9, 135.2]` → **`[45.4, 83.7, 121.0]`**，均与转写词表时间线自洽。
  ④ **配套**：`data/tjc_hymn.db` → `sync_db_asset.ps1` → `assetVersion` 12 → **13**；
  新增 `test/audio_marks_parse_test.dart`（+2）；`.clinerules` 新增「歌词自动翻页时刻表（ASR 强力模式）」规则节；
  `ANDROID_PLAN` 时刻表来源行 + `UI_CONFIRMATION` 自动翻页段同步。
  ⑤ **顺带修掉的构建阻塞**：传递依赖 `rxdart 0.28.0` 在新 Dart SDK 下编译失败（Windows release 构建 + 7 个
  用例文件 Failed to load）→ `hymn_app/pubspec.yaml` **钉 `rxdart: 0.27.7`** → `flutter test` **219/219**、
  `flutter build windows --release` 通过。
  ⑥ **验证**：`asr_page_marks.py selftest` **12/12** · `flutter analyze` 0 · `flutter test` **219/219**（+2）。
  **未发版**（版本号不变，下次构建/自动发布即带新库）。

- **2026-12-27（二十二）和弦谱图片净边修复（472 张全量审计 · 370 张实际重裁）**：
  ① **根因**：旧裁边只按「灰度<245 包围盒 + 24px」→ ①扫描噪点（`1_和弦.png` 左上角 **1 个像素**就把顶部顶到 164px、
  左侧 193px；`61_和弦.png` 底部/右侧 5 处 6~50px 墨渍）②**页面级多余横线**（`99_和弦.png` 底部实线、
  `261_和弦.png` y=193 虚线穿「A大調 3/4」、`269/457` 中缝线、350~393 段顶部淡点线）撑满包围盒；
  ② **新口径** `tools/chord_trim.py`：墨迹阈值 200 → 线带候选（≥45%/15% 行长、厚 ≤8 行）**再用版面判据确认**
  （从页左 ≤2% 起 / 贯穿整页且在空白处 / 贴上下边 ≤45px 且在空白处；竖线只认「贯穿整页 + ≥45%」，保护小节线）
  → 抹线（邻行较暗值内插 + 邻行 ≤10px 短游程残墨抹白，穿线字形完好）→ 去孤立噪点（面积<150 且离正文>45px）
  → 裁 24px；**简谱下划线（27/137/55…）与连音线（20/320）不误判**（三轮实测：误判 60 → 35 → 0）；
  ③ **落地**：新增 `tools/trim_chord_images.py`（`--audit` 审计 / `--apply` 重裁，flags=rule_h/rule_v/speck/margin/
  edge/bigcrop/small/still），`tools/build_chord_images.py` 的 `bbox_trim()` 改调 `chord_trim.trim()`
  （重建与修复同一口径）；`python tools/chord_trim.py --selftest` 4/4 PASS；
  ④ **结果**：修前 `rule_h=57 margin=367` → 修后 `rule_h=0 margin=0 bigcrop=0 still=0 edge=1`
  （仅 `397_和弦.png` 顶部 15px 贴边、无空白可裁，保留）；6 张 bigcrop（96/221/230/252/261/302）逐张目视放行；
  审计/重裁各 456+1 张，其中 **370 张字节真变**（86 张只剩正文内粉尘点、判据下无变化 → 字节一致）；
  尺寸归一 宽 1287~1555（中位 1362）/ 高 1168~4053；原图备份 `_shots/chord_audit/orig/`（不入库）；
  ⑤ **配套**：`checksums.json` 刷新（472 个校验一致、**370 个变更**）；`chords-all.zip` 重建（**472 条**，23.15 MB）；
  自检口径不变（scores 948 / piano 474 / vocal 769 / chords **472**）；无 UI / DB 结构 / 版本号变化（v2.1.4 沿用）。
  ⑥ **安装包重建（commit b4d7e30 的 release 产物）**：Windows `installer/output/windows/EchoHymn_Setup_v2.1.4.exe`
  （**108.3 MB**，SHA256 `4ACAF0F792ADD2AAF02A8EDDE04F766943E481D58EFEEB932178AC186D80AF97`）+ 6 数据包
  （`chords-all.zip` 23,150,645 B / `A621D868…`；scores·piano·vocal 五个包哈希不变）；Android
  `installer/output/android/EchoHymn-v2.1.4.apk`（54.8 MB / `061f465d…`，用 release 新 APK）+ 同一套 6 包；
  自检 `flutter analyze` 0 · `flutter test` **217/217**。
- **2026-12-27（二十一）官网 474 首双向核对 → 新增 22 首四部合唱类 110 条音频（v2.1.4）**：
  ① **实时官网 API 逐首比对**（474 首全量）：自动落库 3 首（#159 源考 / #320 作曲 / #196）、**换版 3 首按实体书裁定不换版**
  （#349 救主正在等待、#383 將有一天、#439 時刻交託主 → `hymn_crawler/data/replacement_decisions.json` 的 `keep_local`；
  #349 已把库内被 2026-09 换版污染的歌词/作者/源考**还原为旧诗**，副歌取自旧五线谱 PDF 文本层）；
  ② **下载 110 条新音频**（22 首 × `四部合唱版` + `四部合唱-1~4部版`，≈140 MB）→ 响度归一化（量测 157 / 施加 127 / 0 失败）、
  时长入库、`checksums.json` 重建（3743 文件）；`--step 5` 校验 **2179 / 2179（100%）**；
  DB 新增 `youtube_urls` / `tags` 两列（470 / 1 首有值，`db.backfill_meta_columns()` 回填）；
  ③ **口径**：**vocal 包 659 → 769**（`vocal-part1` 486 + `vocal-part2` 283）→ `kDesktopPackExpectedCounts['vocal']`、
  `MainActivity.CATEGORY_META`「人声音频」、`build_android_installer.ps1` 包说明、`full_ui_action_test_cases.md` 同步；
  `assetVersion` 11 → **12**（`db_bootstrap.dart`）；`data/tjc_hymn.db` 已 `sync_db_asset.ps1` 同步进资产库；
  ④ **产物**：版本 **v2.1.4+40**；重建 6 个数据包（scores 948 / piano 237+237 / vocal **486+283** / chords 472 + `SHA256SUMS.txt`）+
  `EchoHymn-v2.1.4.apk`（54.8 MB）+ `EchoHymn_Setup_v2.1.4.exe`（108.3 MB，数据包 4.02 GB）；旧 v2.1.3 产物已删；
  ⑤ **验证**：`hymn_crawler` pytest 134 passed · `flutter analyze` 0 · `flutter test` **217/217** · 打包干跑 vocal 769 / piano 474。


- **2026-12-27（二十）chords 自检补测 + 微信合集更新检查脚本与规则**：
  ① `desktop_pack_import_test` 补 chords 自检断言（`1_和弦.png` 缺失归 `chords`、`expected 472`）；
  ② 新增 **`tools/check_wechat_album_updates.py`**（只读检测：专辑 vs 存档新增/消失 → 缺失音频清单
  （vocal 缺 `人聲版` / piano 缺 `鋼琴版`）→ 每首可补性（页面有无「演唱」/「伴奏」）；`--apply` 下载可补 + 刷存档；
  `--json-out`）。实测：专辑 **374 条无变化**、缺口 **vocal 8 首**（`178/255/268/274_b/308` 页面只有伴奏 +
  4 分声部、`386/387/389` 不在合集）、**piano 0 首** → **无可补**；
  ③ `.clinerules` 新增「**微信合集『赞美诗（四声部）』更新检查**」规则（检查时机 / 命令 / 可补 → 全套流程：
  DB → `audio_complement` → 打包白名单 → 单测 → 文档 → 常量与自检口径 → 重建数据包 → 重建安装包 → 提交）。
- **2026-12-27（十九）安装包重建 + BUILD-INFO 和弦谱张数修正（480 → 472）**：
  `tools/build_android_installer.ps1` 的包结构说明「和弦谱 … 480 张」→ **472 张**（实际 `chords-all` 472 条）；
  随后**重建数据包**（`tools/build_android_media_packs.py`：scores 948 / piano 237+237 / vocal **398+261（659）** /
  chords 472，6 包 + SHA256SUMS）与**双端安装包**：
  Android `installer/output/android/` → `EchoHymn-v2.1.3.apk`（54.8 MB，SHA256 `004bfb98…`）+ 6 数据包 +
  `SHA256SUMS.txt` + `BUILD-INFO.txt`（旧 `EchoHymn-v2.1.2.apk` 已删）；Windows `installer/output/windows/` →
  `EchoHymn_Setup_v2.1.3.exe`（**89.2 MB**，SHA256 `9FF89C5F17684B6B28617DA98C46F050C50A20CEC5011FE7E46D9FDCD377553B`）
  + 6 数据包 + `SHA256SUMS.txt`（旧 `EchoHymn_Setup_v2.1.2.exe` 已删）。
- **2026-12-27（十八）Windows 素材自检口径补「和弦谱」第 4 类**：`kDesktopPackExpectedCounts` 原只有
  scores/piano/vocal → 补 `'chords': 472`；`buildPackVerifyReport` 分类列表补 `chords`
  （与 Android `CATEGORY_META` 4 类对齐；此前 Windows 自检漏显示和弦谱、`expected` 落到 `?? 0`）。
  测试 `desktop_pack_import_test`：`categories.length` 3 → 4 + 新增 chords 断言。
  全量口径复核（干跑，新 DB）：scores **948** / piano **474** / vocal **659** / chords **472**
  （piano 两半 237 + 237、vocal 398 + 261）；`flutter analyze` 0、`flutter test` 217/217。
- **2026-12-27（十七）补齐第 3 首缺失的「人聲版」（合集 `003 演唱`）**：
  `python tools/wechat_album_fetch.py download 3` → `data/Hymn_Downloads/003_3亞伯拉罕的神/3_人聲版.mp3`
  （492,074 B / 2:02.93 / **32 kb/s · 22 kHz** —— 该篇微信源本身低码率）+ checksums.json；
  DB `tjc_hymn` 3 登记 `人聲版`（`audio_version_list` → `["鋼琴版","人聲版","四部合唱版"]`、
  `audio_durations` 122.93）。同步：`kAudioComplement['人聲版']` 删 `'3'`（8 首 = 389 四部合唱 + 7 首鋼琴）、
  `build_android_media_packs.py::VOCAL_CHOIR_FALLBACK = {'389'}`、单测
  （`allowedAudioVersions(vocal,'3') == {人聲版}`、3 的互补/替代断言改 null）、
  **`vocal` 包条目 658 → 659**（3 的 `人聲版` + `四部合唱版` 同在「全量人声」，干跑分包 398 + 261）与
  `kDesktopPackExpectedCounts['vocal']` / `CATEGORY_META`「人声音频」+ 文档同步、`assetVersion` 10 → **11**。
  验证：`verify_hymn_media_coverage.py --variant vocal` → **466 + 8**（原 465 + 9）· piano 474 + 0 ·
  打包干跑 vocal 659 / piano 474 · `flutter analyze` 0 · `flutter test` 217/217。
- **2026-12-27（十六）补齐第 249 首缺失的「鋼琴版」（piano 互补清零）**：用户指出合集里第 249 首的
  「伴奏」轨即钢琴音源 → `python tools/wechat_album_fetch.py download 249 --pick 伴奏`
  （脚本新增 `--pick` / `--suffix`，`伴奏` → `_鋼琴版`）→
  `data/Hymn_Downloads/252_249靈洗各人/249_鋼琴版.mp3`（2,149,679 B / 2:14.33 / 128 kb/s）+ checksums.json；
  DB `tjc_hymn` 249 登记 `鋼琴版`（`audio_version_list` → `["鋼琴版","人聲版"]`、`audio_durations` 134.33）。
  同步：`kAudioComplement['鋼琴版']` 清空、`build_android_media_packs.py::PIANO_VOCAL_FALLBACK = set()`、
  `MainActivity.kt` 删 `PIANO_VOCAL_FALLBACK` 与 piano 包的「人聲版」分支、单测（piano 0 缺口 /
  `allowedAudioVersions(piano,'249') == {鋼琴版}`）、文档（ANDROID_PLAN 钢琴版 0 首）、`assetVersion` 9 → **10**。
  验证：`verify_hymn_media_coverage.py --variant piano --expect-substitutions 0` → **474 / 474（0 替代）** ·
  vocal 仍 465 + 9 · 打包干跑 piano 474（含 `249_鋼琴版.mp3`）/ vocal 658 · `flutter analyze` 0 ·
  `flutter test` 217/217。**现状缺口只剩 vocal 9 首**（`3`/`389` 四部合唱 + `178/255/268/274_b/308/386/387` 鋼琴）。
- **2026-12-26（十五）补齐 2 首缺失的「人聲版」（103 / 107）**：上一轮梳理素材发现 11 首「人聲版缺失」；
  本轮新增 `tools/wechat_album_fetch.py`（`list` / `audio` / `download`），从公众号 **TJC-zms 合集
  「赞美诗（四声部）」**（374 条，存档 `docs/knowledge/wechat_album_四声部/`）取到第 **103**《快親近主》、
  第 **107**《容我與主同行》的「演唱」录音 → `data/Hymn_Downloads/104_103快親近主/103_人聲版.mp3`
  （1.81 MB / 1:58 / 128 kb/s）、`108_107容我與主同行/107_人聲版.mp3`（7.31 MB / 3:11 / 320 kb/s）+
  两目录 `checksums.json` 刷新；DB `tjc_hymn` 登记 `人聲版`（`audio_versions` / `audio_version_list` /
  `audio_durations` 118.41 / 191.61）。**缺口 11 → 9 首**：vocal **465 可播 + 9 替代**
  （`3`/`389` 四部合唱 + `178/255/268/274_b/308/386/387` 鋼琴）。
  同步改动：`lib/models/audio_complement.dart`、`tools/build_android_media_packs.py::VOCAL_PIANO_FALLBACK`、
  `MainActivity.kt::VOCAL_PIANO_FALLBACK` 删 `103`/`107`；`test/audio_complement_test.dart`（11→9、+2 条 null 断言）、
  `test/audio_version_whitelist_test.dart`（9→7 首 + 103/107 只放行 `人聲版`）。
  验证：`verify_hymn_media_coverage.py`（piano 473+1 / vocal **465+9**）· `flutter analyze` 0 ·
  `flutter test` **217/217**。**合集里另 5 首（178/255/268/274_b/308）只有伴奏 + 4 个分声部、无整曲演唱**（未补）；
  386/387/389 不在合集（只到 374）。未发版（版本号未 bump、数据包未重出）。
- **2026-12-26（十四）蓝牙设备媒体控制（蓝牙耳机 / 音箱的播放·暂停·上一首·下一首，v2.1.2）**：用户要求
  「增加蓝牙设备的控制，上一首、下一首、暂停、播放」，Windows + Android 全部带播放能力的形态（full/piano/vocal）
  生效、**lite 不注册**、不改既有行为（拔有线耳机不暂停、Windows 手动切换输出设备不暂停、未播放不产生副作用）。
  **Android**：既有 `audio_service` 媒体会话已承载蓝牙按键（AVRCP play/pause/skipToNext/skipToPrevious +
  媒体键 `onMediaButtonEvent`→`click(MediaButton)`）；`main.dart` 只在 `Platform.isAndroid && kHasAudio` 才
  `AudioService.init`（lite 无会话）→ 本轮不另建 MediaSession，只补 `click()` 日志（语义不变）。
  **Windows（新实现）= 系统媒体控件 SMTC**：`RoGetActivationFactory(Windows.Media.SystemMediaTransportControls,
  ISystemMediaTransportControlsInterop)` → `GetForWindow(hwnd)` + `add_ButtonPressed`（Play/Pause/Next/Previous），
  用 **WinRT ABI 头（`<windows.foundation.h>`/`<windows.media.h>`）+ WRL**（工程 `/W4 /WX` + `_HAS_EXCEPTIONS=0`
  → 不引 C++/WinRT），链接 `windowsapp.lib`；蓝牙 AVRCP / 媒体键由 Shell 路由到当前媒体会话（**窗口后台 / 最小化 /
  暂停状态都收到**）；回调线程只 `PostMessage(hwnd, WM_APP+0x42)` 回主线程 → 新通道 **`echo_hymn/media_control`**
  （`startMediaControl` / `stopMediaControl` / `updateNowPlaying {title,artist,playing}`；Native→Dart
  `onMediaButton {action}`，action ∈ `play/pause/toggle/next/previous`）。Dart：新
  `models/media_control_policy.dart`（动作白名单 + 入参容错）+ `platform/media_control_monitor.dart`
  （幂等 start / 重试 / 异常吞掉，**仅 Windows**）；`AudioService._init` 里 `kHasAudio` 才 `start`、
  `handleMediaControlAction`（play→恢复/列表首曲；pause→仅播放中；next/previous→既有 playNext/playPrev）、
  `_pushMediaSession` 同步 `updateNowPlaying` 给 SMTC、`dispose` 里 `stop`。
  ⚠️ 实测踩坑：**SMTC 激活时前台窗口仍会收到 `WM_APPCOMMAND`**（同一按键，`cmd=11`）→ 只走 SMTC、
  不处理该消息（否则一次按键两份动作）；模拟器上 `cmd media_session dispatch` 对 EchoHymn 会话无效 →
  媒体键用 `adb shell input keyevent 85/126/127/87/88` 验证。
  验证：`flutter analyze` 0 / `flutter test` **217/217**（+11：`test/media_control_test.dart`）/
  `flutter build windows --release` 通过（`/W4 /WX`）/ `:app:compileLiteReleaseKotlin` SUCCESSFUL；
  **Windows 实机**（release 包 + 真素材 + SendInput 媒体键）：播放→第 1 首播放成功 → 下一首→第 2 首《讚美聖父》→
  上一首→第 1 首 → 暂停；每次按键仅 1 条「原生上报」、日志 60 行 0 WARN/ERROR，音频输出路由监视照常启动；
  **Android 模拟器**（lite x64 包 + `AUDIO_VARIANT=full` + 第 1/2/3 首音频 → 检测 full）：`dumpsys media_session`
  `com.echohymn.app.lite/media-session active=true state=PLAYING(3) actions=3670015`；媒体键 85（播放/暂停）→
  `蓝牙设备按键（媒体键）：播放 / 暂停` → 播放成功；127 暂停 / 126 继续 / 87 下一首（第 2 首）/ 88 上一首（第 1 首）/
  85 暂停 全部生效。手册两端各 +1 条；`CODE_REFERENCE.md` 新增 §2.2.2；`BLUETOOTH_AUDIO_ROUTE.md` 追加 §七。
  遗留：Android 真机蓝牙耳机实体按键复测（模拟器无真实蓝牙设备）。
- **2026-12-25（十三）翻页时刻表「对齐校准」（v2.1.1）+ 播放条「进度条↔按钮」间距再减半**：用户实测
  第 11 首《在主內頂快樂》人聲版：0:58 时歌词还在第 2 节、实际已唱到第 3 节（**晚约 3 s**）；并要求
  「进度条与下方播放按钮的间隔再缩小一半」。
  ① **时刻表**：旧表（v2.0.8/2.0.9，「等分 + 停顿修正」）在这一首猜错停顿 —— 第 3 节只分到 6.2 s 人声。
  新增 **`tools/refine_page_marks.py`**（24 带对数谱 80–4000 Hz / hop 50 ms → 相似度矩阵 → 第 1 节开头
  `min(16s, 0.6·每节均长)` 模板全曲滑动对齐 → 第 2..N 节起点；起点前有停顿 → 翻页落在停顿起点）。
  **三条闸门**才改写：旧表「每节人声活跃 最小/中位」< 0.72；对齐分 ≥ 旧 + 0.02 且峰 cos ≥ 0.55、新节
  间距比 ≤ 1.25；新表均匀度 ≥ 旧 + 0.05。全库 **649** 音频扫出 **16 个**改写（第 11 首
  36.7/62.7/89.5 → **33.0/55.6/78.5**、conf 0.70；四节「哈利路亚」乐句落在各节起点后
  13.8/14.4/13.3/13.1 s，结构自洽）；`DbBootstrap.assetVersion` 7 → **8**；`data/tjc_hymn.db` 与
  `assets/data/tjc_hymn.db` 同步。
  ② **间距**（`hymn_display.dart`，Android/iOS）：`SizedBox` 1 → 0.5dp（宽屏 3 → 1.5）、`Slider` 显式
  `padding: EdgeInsets.symmetric(horizontal: 24, vertical: 4)`（默认按浮层 48 高布局 → 改按拇指 20+4×2=28；
  ⚠️ 指定 padding 会把滑轨**水平内缩**一起归零（`slider_parts.dart`），必须显式补回 24，否则拇指压住
  「0:00」）、播放键 `IconButton` 上下 padding 8 → 3（盒 58 → 48dp，触控仍 ≥48）。**模拟器量测**：
  轨道底边 → 按钮圆顶 **34.6 → 19.0 dp**（≈55%，水平位置不变）。
  验证：`flutter analyze` 0 / `flutter test` **206/206**；`refine_page_marks.py` 干跑 + `--apply`（16 条）；
  模拟器截图量测（`_shots/playbar_before.png` / `playbar_after2.png` + `_shots/measure_playbar.py`）。
  **Android 真机复测通过（用户，v2.1.1，2026-12-25）：自动翻页对齐正常（第 11 首不再晚约 3 s）** → 无遗留。
- **2026-12-25（十二）Android 真机蓝牙断开不暂停修复（v2.1.0）**：用户实测（**Redmi K70 Ultra /
  HyperOS 4.0.2 / Android 17**）：手机断开蓝牙后播放自动切到手机功放继续播 —— **未暂停**（Windows 正常）。
  排查/根因：**Android 17 的 `AudioDeviceInfo` 新增 3 个 BLE 音频类型**（`TYPE_BLE_HEARING_AID`=33 /
  `TYPE_BLE_CENTRAL`=34 / `TYPE_BLE_CENTRAL_BROADCAST`=35，compileSdk 36 无符号，用 `javap` 从
  `platforms/android-37.0/android.jar` 取数值确认）；原白名单只有 7/8/26/27/30 → LE 音频设备被过滤，
  移除回调直接 `return`；叠加隐患：becoming-noisy 原条件要求「此刻已无蓝牙输出」，而广播常先于
  设备列表更新到达 → 被误跳过。修法（重写 `AudioRouteMonitor.kt`）：① 白名单加 23/33/34/35，
  未知类型再按 `AudioDeviceInfo.toString()` 的 `TYPE_BLUETOOTH*`/`TYPE_BLE*` 兜底；② becoming-noisy
  只要「此前有蓝牙输出」（`bluetoothOutputConnected`）即算；③ 新增**播放中轮询兜底**
  （Dart 在 `PlayerState.playing` 变化时发 `setPlaybackActive`，Android 每 700ms 查
  `getDevices(GET_DEVICES_OUTPUTS)` 蓝牙输出「有→无」→ 新 reason `bluetooth-device-gone`）；
  ④ `hasBluetoothOutput` 改 `Boolean?`（查询失败=未知，绝不当成已断开）；⑤ 设备增删/广播/轮询全部打
  `Log.i(TAG=EchoHymn, …)` 便于下次 `adb logcat -s EchoHymn` 定位；Windows 侧 `setPlaybackActive` 空实现。
  验证：`flutter analyze` 0 / `flutter test` **206/206**（+1：`setPlaybackActive` 通道与 `bluetooth-device-gone`）/
  Windows release 构建通过；Kotlin 编译 + x64 包；**模拟器实测**：`audio route monitor started` +
  `audio devices added: …` 回调日志、播放 `PLAYING(3)` 时 `am broadcast -a android.media.AUDIO_BECOMING_NOISY`
  → `wasBt=false nowBt=false` 且**不误暂停**（有线场景不变）。
  **Android 真机复测通过（用户，v2.1.1，2026-12-25）：蓝牙断开后自动暂停生效** → 无遗留。
- **2026-12-25（十一）版本号 / tag 递增规则（0~10 逐级进位）**：用户定稿——tag 三段号 `v<A>.<B>.<C>`，
  **第 2、3 位只能在 0~10 之间**（禁止 11 及以上）；递增 `C+1`，`C` 已 =10 → `C=0` 且 `B+1`，
  `B` 已 =10 → `B=0` 且 `A+1`（`2.0.10 → 2.1.0`、`2.10.10 → 3.0.0`）；`pubspec` 同号、`+build` 每次 +1；
  历史 tag 不改写。规则入 `.clinerules` + `RELEASE_RULES.md` 第 19 条；新工具 **`tools/next_version.ps1`**
  （默认打印下一个版本 / `-Check` 校验 / `-Apply` 写回 pubspec+同步 app_version / `-SelfTest` 17 项 PASS）。
  **下一个版本号 = `v2.1.0`**（2.0.10 已到 2.0 段上限）。
- **2026-12-25（十）蓝牙设备断开 → 自动暂停播放（v2.0.10，Windows + Android 全形态）**：用户要求
  「播放设备是蓝牙设备时，蓝牙设备断开连接后自动暂停播放，适配所有版本程序」。新增统一平台能力
  `lib/platform/audio_route_monitor.dart`（通道 **`echo_hymn/audio_route`**：Dart→Native
  `start/stopAudioRouteMonitor`，Native→Dart `onAudioOutputLost {reason,deviceName,platform}`）+
  纯逻辑 `lib/models/audio_route_policy.dart`（`AudioOutputLostEvent.fromMap` 入参容错 +
  `AudioRoutePolicy.shouldPause`：**只在播放中暂停**、同一次断开多路信号 **2 s 去重**）+
  `AudioService.handleAudioOutputLost`（`_init` 且 `kHasAudio` 时 `start`，`dispose` 时 `stop`；
  暂停走 `_player.pause()` → 既有 `onPlayerStateChanged` → 通知栏/锁屏与播放条同步）。
  **Windows**：`windows/runner/flutter_window.cpp` —— `IMMNotificationClient`（默认设备变化 / 设备状态变化 /
  设备移除）→ `PostMessage` 回主线程 `EvaluateAudioRoute`；判据 = 默认渲染端点的
  `PKEY_Device_EnumeratorName` 以 `BTH` 开头（**实测该属性返回父设备枚举器**：本机 Realtek/HDMI = `HDAUDIO`，
  蓝牙 = `BTHENUM`/`BTHLE`）且该端点**已不 ACTIVE**（设备真的断开了）→ `bluetooth-device-disconnected`；
  **手动切换输出设备（端点仍 ACTIVE）不暂停**；`runner/CMakeLists.txt` 加 `propsys.lib`。
  **Android**：新 `android/.../AudioRouteMonitor.kt`（应用级 object、挂 `applicationContext`，
  `MainActivity` 只留通道注册）—— ① `AudioDeviceCallback.onAudioDevicesRemoved` 移除蓝牙类型设备
  （A2DP/SCO/BLE）→ `bluetooth-device-removed`；② `ACTION_AUDIO_BECOMING_NOISY`
  （`RECEIVER_NOT_EXPORTED`，仅「此前连着蓝牙输出、此刻无蓝牙输出」才算）→ `bluetooth-becoming-noisy`；
  **拔有线耳机不暂停**（既有行为不变）。
  验证：`flutter analyze` 0 / `flutter test` **205/205**（+16：`test/audio_route_test.dart`）/
  Windows `flutter build windows --release` 通过（`/W4 /WX`）+ 实机跑起日志「音频输出路由监视已启动」+
  原生判定自测程序（13 项 PASS：前缀判定 / 真实默认端点=/非蓝牙 ACTIVE / 4 个 EvaluateAudioRoute 分支）/
  Kotlin `:app:compileLiteReleaseKotlin` BUILD SUCCESSFUL + 模拟器（lite x64 自建包 + 第 1 首双音源 →
  `→ full`）实测：`audio route monitor started (bluetoothOutputConnected=false)`、
  播放 `PLAYING(3)` → `am broadcast -a android.media.AUDIO_BECOMING_NOISY` → receiver 收到
  （日志 `wasBt=false nowBt=false`）且**播放不中断**（有线场景不变）；再以**临时强制触发**（已回退）
  验证全链路：`PLAYING(3)` → `PAUSED(2)` + App 日志 `蓝牙输出设备已断开 → 自动暂停播放`。
  手册两端（Windows「播放条与音量」/ Android「播放」）各加 1 条；`CODE_REFERENCE.md` 新增 §2.2.1 通道契约。
  **真机实测（Windows，用户 v2.0.10 安装版）**：蓝牙音箱 `CF-星际X9 Pro` 播放第 1 首人声版中
  拔断蓝牙 → 日志 `原生上报：蓝牙输出设备断开（原因: bluetooth-device-disconnected / 设备: 扬声器 (CF-星际X9 Pro) / 平台: windows）`
  → `蓝牙输出设备已断开 → 自动暂停播放`，之后无异常（`D:\Program Files\EchoHymn\logs\app_2026-12-25.log` 20:52:40）。
  遗留：Android 真机蓝牙实际断开仍待实测（模拟器无蓝牙设备）→ **用户实测（Redmi K70 Ultra / Android 17）
  未暂停 → 见下条（十二）修复**。
- **2026-12-25（九）时刻表加置信度 + 存疑降级（v2.0.9）**：用户质疑「600 多首怎么这么快出逐节时刻表」——
  审计确认：**并不是逐首识别**，而是「两端实测（前奏/末次人声）+ 停顿长度估计」的模型（1637 个节界里
  29% 曾顶到 2 s 上限 = 假设值）。两项加固：① **停顿匹配改「起点离预期节界最近」**（原「窗口内最长」
  偏爱长间奏、大量顶上限）→ 顶上限从 480 处降到少见；② **置信度 `conf`**（实测停顿 1.0 / 无停顿 0.6 /
  顶上限 0.2 取平均）写入 `audio_marks` 新形态 `{版本: {marks, conf}}`，**`conf < 0.5` 时 `marksOf`
  返回 null → App 自动退回「扣前奏等分」**（27 个音频被降级；649 中 622 个仍用表：390 个 conf=1.0）。
  5 首样本：33.7 / 22.3 / 36.7 / 58.0 / 50.6（期望 33.6 / 22.1 / 36.2 / 57.4 / 50.0 → Δ≤0.6 s，比旧规则
  略晚 0.2~0.4 s，换来「不靠假设值」）。`DbBootstrap.assetVersion` 6→**7**；`flutter test` **189/189**。
- **2026-12-24（八）翻页时刻表（逐节边界，v2.0.8）**：用户反馈「减去前奏后**第一节反而推迟 ≈1.5 s**
  （9~13 首，含无前奏的 9/10）」。**复核代码/执行无 bug**：`autoPageIndexFor` 无 off-by-one；
  audioplayers `FramePositionUpdater` **每帧推位置**（不是 1 s 轮询），`_posSub` 即算即刷新。
  **根因 = 等分把「节间停顿 I + 尾奏 O」摊进每页**：`偏差=[(N−1)I+O]/N`；实测 O=2.7~3.4 s、反推
  I≈0.9 s → 五首 1.36~1.55 s，与用户「≈1.5 s」吻合；9/10 首本次改动只晚 0.2~0.4 s（其余是**改动前
  就有**的固有偏差，当时被第 11 首「提前 6.4 s」掩盖）。**不需要语音识别**（歌词顺序已知，缺的是时间轴）。
  修法（用户选路线 B）= **逐节翻页时刻表**：新工具 **`tools/detect_page_marks.py`**（前奏 / 末次人声
  用已验证的平坦度特征定两端；节间停顿取「±0.35·每节内最长空档，≤2 s，ΣI≤0.2·唱段」；
  解 `S=(唱段−ΣI)/N`、`mark_k=intro+k·S+ΣI`，+0.25 s 收尾）→ `tjc_hymn` 新列 **`audio_marks`**
  （464 首 / 649 音频，616 个带停顿精修；相对旧公式中位 −1.6 s）。Dart：`Hymn.audioMarks/marksOf`
  + `autoPageIndexFor(pageMarks:)`（**时刻表优先**；长度≠页数−1 或非递增 → 退回「扣前奏等分」）+
  `hymn_display._pageMarks`。样本第 1 次翻页 **33.6 / 22.1 / 36.1 / 57.8 / 50.4**（期望 33.6 / 22.1 /
  36.2 / 57.4 / 50.0，**最大偏差 0.4 s**；旧公式 35.1 / 23.6 / 37.7 / 58.9 / 51.5）。
  `DbBootstrap.assetVersion` 5→**6**；手册两端 + `CODE_REFERENCE` / `UI_CONFIRMATION` /
  `ANDROID_PLAN`；`flutter analyze` 0 / `flutter test` **188/188**（+3）。
- **2026-12-23（七）代码审查 +「覆盖升级不换库」修复（v2.0.7）**：用户要求逐模块查「多次改动叠加的隐藏
  问题」。**P1（真 bug）**：`installer/echohymn.iss` 的覆盖升级是「备份旧库 → 解包新库 → **还原旧库**」→
  出厂库被旧库整份覆盖；实测本机已装 v2.0.5 的库只有 **31 列（无 `audio_intros`）** → 装 v2.0.6 后
  仍是旧库 → 前奏功能恒退化（同理 v2.0.0 的标题/目录改名、v1.9.x 的 `chord_png_path` 对老用户一直没生效）。
  修法：iss 在还原旧库**前**把出厂库另存 `data\tjc_hymn.release.db`；新增
  `lib/services/desktop_db_sync.dart`（`SqliteRepository.open()` 调 `tryApply()`）把出厂库的**内容表**
  （`tjc_hymn` / `hymn_category` / `jianpu_score` / `jianpu_row` / `jianpu_cell`）事务内
  `DROP+CREATE+INSERT`（含索引重建）覆盖进用户库、**`playlist_hymn` 永不触碰**，成功删副本、失败留副本
  下次重试、同步前留 `tjc_hymn.db.preSync.bak`。**P2**：`_effectiveDuration` 回退按「呈现版本」查时长
  与 `_introSeconds`（实际文件版本）口径不一 → 改 `currentFileVersion` 优先。**P3**：
  `detect_audio_intro.py` 短文件切片越界 + 3 处 ruff `RUF046`。
  验证：`flutter analyze` 0 / `flutter test` **185/185**（+5：`desktop_db_sync_test`）＋**真实旧库端到端**
  （v2.0.5 31 列库 + 出厂 32 列库 → 同步后 32 列 / 474 首 / 321703 格 / 索引重建 / 个人歌单保留）；
  `verify_hymn_media_coverage.py` 474/474。文档：`docs/Windows/INSTALLER.md`、`CODE_REFERENCE.md`。
- **2026-12-23（六）人声版前奏检测 + 歌词自动翻页扣前奏（v2.0.6）**：用户反馈「人声版音频有前奏
  （如第 11 首）→ 自动翻页**第一节提前翻页**」，要求先定「能否区分纯乐器前奏」再全量检测入库并改算法。
  **判据（确定性信号处理，无模型依赖）**：ffmpeg 解码 16 kHz 单声道 → 逐帧（64 ms / 20 ms）算
  **1–4 kHz 谱平坦度**：乐器 0.002~0.03（谐波干净）/ 人声 0.05~0.35（共振峰 + 气声）；
  阈值按文件**自适应** `clip(√(p50·p90), 0.02, 0.05)`（典型录音取上限 0.05 = 固定阈值，48 个弱人声
  录音降到 0.035~0.04）；再要 0.6 s 滑窗密度 ≥0.5、连续 1 s ≥45% 才算「人声进入」；静音帧按
  `max(-45 dB, p95−32 dB)` 剔除。工具 **`tools/detect_audio_intro.py`**（measure / apply / debug）：
  **650 个非钢琴版音频全量量测** → `tjc_hymn` 新列 **`audio_intros`**（JSON `{版本:秒}`，与
  `audio_durations` 同构；**鋼琴版不参与**）；615/650 ≥1 s、中位 10.4 s、最长 48.5 s；键与
  `audio_versions` 100% 对齐（第 11 首 10.5 s / 第 1·2 首 0.3 s / 第 296_b 首 48.5 s）。
  算法：`autoPageIndexFor(..., introSeconds)` → 每页 = `(总时长 − 前奏) ÷ 页数`、`position ≤ 前奏`
  恒第 1 页、非法前奏当 0（退化为旧等分）；`_introSeconds()` 取新增的 `AudioService.currentFileVersion`
  （缺口互补曲目也查得到）。第 11 首第一节翻页 29.8 s → **37.7 s**。
  验证：`flutter analyze` 0 / `flutter test` **180/180**（+3 条：前奏校正 / 非法前奏 / `audio_intros`
  解析）＋实库模拟；`DbBootstrap.assetVersion` 4 → **5**（DB 变了）；手册两端 + `UI_CONFIRMATION`
  / `CODE_REFERENCE` / `ANDROID_PLAN` 同步。
- **2026-12-23（五）Windows 音量「图标 ↔ 滑轨」间隔减半（v2.0.5）**：用户截图为音量控件，要求两个按钮
  （静音图标按钮 ↔ 滑条）之间间隔缩为现在一半。实测当前间隔 **35.2 逻辑 px**（图标画布 48 里多出
  12 空白 + IconButton 默认盒 + Slider 轨道左内边距 20）→ 修法：图标画布 48 → **24**（与图标等宽，
  `IconButton` 样式 `minimumSize 24 + shrinkWrap`）、Slider `overlayRadius` 20 → **15**
  （`kSliderOverlayRadiusVisual`，滑块本体仍 10）→ `kSliderTrackPaddingVisual` 40 → **30**、
  `kVolSliderMaxW` 240 → **230**（可见轨仍恒 200 = 1%/2px）；**实测间隔 18.4 逻辑 px（≈52%）**、
  轨道彩色像素 251 物理 ≈ 200 逻辑 ✓。单测 12 条同步；analyze 0 / test 177/177。
- **2026-12-23（四）音量滑轨按「平滑换算」定为 200px（v2.0.4）**：用户追问「137.5px 能否平滑换算」。
  核查链路：`Slider.value` 连续 double（thumb = 起点 + value×轨长，线性）→ `setVolume` 只 clamp
  → Windows 写 `SetMasterVolumeLevelScalar`（连续）→ 回读轮询仅偏差 >2% 才覆盖（不回弹）——
  **无量化/取整台阶**；但 137.5px 下 1% = 1.375px（非整像素）、5% 键盘步进 = 6.875px，不与整像素对齐。
  按用户「以能平滑换算为准」：**标准（最小）可见轨长 = 200px（1% = 2 逻辑 px、5% = 10px）**，
  `kTrackPxPerPercent=2`、`kVolTrackVisual=200`、画布上限 `kVolSliderMaxW=240`（宽窗口即达，更宽不增长）；
  空间不足先收百分比、再按可用宽收缩（恒 > 0）；137.5 保留为 `kLegacyMinTrackVisual` 推导依据。
  单测 `test/playbar_layout_test.dart` 11 条（含「1% = 2px」换算断言）；Windows 实机宽窗口复核轨长 200px。
- **2026-12-23（三）音量滑轨最小长度 137.5（恒定可见）+ Android 音频类型按钮改「恒定单按钮」+ Android 播放条间距减半（v2.0.3）**：
  用户三轮反馈定稿：
  ① **Windows 音量滑轨**：`kMinVisibleTrackVisual = 旧版默认 110 × 125% = 137.5`、画布上限
  `kVolSliderMaxW = 177.5`；**任何情况下都不隐藏滑轨**（删除隐藏分支）；空间不足先收起百分比、
  滑轨按可用宽收缩但恒 > 0。`playbar_layout.dart` + 单测 10 条更新；实机：宽窗口 137.5、最小窗口 109。
  ② **Android「钢琴/人声」改单按钮**（推翻 20 分钟前 v2.0.2 的「恒定双按钮」）：用户明确
  「音频类型切换不常用，早期设计以单按钮为主，任何尺寸都不出现双按钮」→ `_buildVersionBar`
  改为：**移动端恒显示单个音频类型按钮**（label = 当前版本 钢琴版/人声版，点按 `_cycleAudioVersion`
  循环）；**Windows 桌面仍保留「钢琴版 / 人声版」双按钮**（v1.8.0 定稿）。撤掉 v2.0.2 的 compact 内边距
  与 `dense` 参数；测试脚本/用例/提示文档改回单按钮口径（K09/K10 恢复有效）。
  ③ **Android 专属播放条间距**：进度行 ↔ 控制行间距 = 桌面的一半（窄屏 2→1dp、宽屏 6→3dp），
  仅 `Platform.isAndroid || Platform.isIOS` 生效（不影响其他平台代码）。
  验证：`flutter analyze` 0 / `flutter test` **176/176**；Windows 实机 + Android 模拟器实测见会话日志。
- **2026-12-23（二）Windows 音量轨道消失修复 + Android 版本栏「恒定双按钮」（v2.0.2）**：
  ① **Windows 音量滑轨消失**（用户截图：只剩蓝色圆点 + 百分比）根因 = `_buildControls` 左区
  「与右簇等宽的镜像占位」在 2026-12-06 右簇加 👥 后变 118dp，窄窗口（最小 1216px@125% + 左栏展开）
  把音量区挤到 ~107dp → `avail.clamp(40/s, 150)` 抬到下限 40dp，而 Slider 轨道两端内边距合计恰为
  40/s → **可见轨长 0**。修法：去掉镜像占位（两侧 Expanded 等分本身已居中）+ 抽出纯函数
  `lib/widgets/playbar_layout.dart`（`resolveVolumeLayout`/`visibleTrackLength`：空间不足先收起百分比保滑轨、
  连 48px 最小可见轨道都放不下则隐藏滑轨；`inactiveTrackColor` 显式取 `AppColors.divider`）+
  单测 `test/playbar_layout_test.dart`（8 条）；**Windows 实机实测**（最小窗口 + 左栏 + 👥 第 6 首）
  修复前「只有圆点」→ 修复后轨长 71px 且百分比保留；中号 / 最大字号同样可见（最大字号自动收起百分比）。
  ② **Android 版本栏「钢琴/人声」合并 vs 分开**（用户反馈：自己手机合并、其他手机分开）根因 =
  `_buildVersionBar` 按 `constraints.maxWidth >= 380` 在「双按钮 / 合并循环按钮」间切换：
  360dp 手机 / 字号放大（画布变窄）都落进合并分支。修法：**移除宽度阈值**（v2.0.2 一度改成恒双按钮；
  **同日 v2.0.3 按用户最终口径改为「移动端恒定单按钮」**，见上条）。
  **模拟器实测**（full x64 包 + 前十首素材）：411dp / 360dp / 320dp 均双按钮、无 overflow
  （360dp 六按钮完整；320dp「歌词」需左滑）。同步：`tools/android_ui_action_test.ps1`
  （Case_L03 / Case_J07 改「恒定双按钮」断言）+ `full/piano/vocal_ui_action_test_cases.md`
  + `docs/Android/UI_TEST_PROMPT_FULL.md` / `UI_TEST_NEXT_SESSIONS_PROMPT.md`（K09/K10 作废、N01/N02/N06 改口径）
  + `docs/Windows/UI_CONFIRMATION.md` / `UI_DESIGN_TEMPLATE.md`（播放条结构）。
  验证：`flutter analyze` 0 / `flutter test` **174/174**（+8）；Windows release 构建成功。
- **2026-12-23 个人歌单「长按 5 秒排序」同步到 Windows（两端共用代码，v2.0.1）**：
  Android 版 2026-12-21 的排序模式在 `MyPlaylistsPanel` 里有一处平台门控
  （`_sortEnabledPlatform = Android || iOS`）导致 Windows 走不到 → **去掉该门控**
  （`hymn_app/lib/widgets/panels/my_playlists_panel.dart`，并删 `dart:io` 依赖）；
  交互与 Android 完全一致（鼠标左键按住 5 秒进排序态 → 右侧「☰」拖动 → 自动落库并同步播放队列；
  单页 ≤ 35 首、多页弹「暂不支持排序」；门槛/搬动逻辑仍为共用纯函数 `models/playlist_sort.dart`）。
  手册：Windows 侧 `user_manual_dialog.dart`「左侧栏（三个栏目）」增补该条（Android 手册 2026-12-21 已有）；
  文档：`docs/Windows/UI_CONFIRMATION.md` §5.30 + §2 左栏行、`docs/Windows/CODE_REFERENCE.md` 面板表。
  验证：`flutter analyze` 0 / `flutter test` 166/166；Windows release 构建见会话日志。
- **2026-12-22 以「简谱 PDF 印刷标题」为准修正标题/目录/DB（v2.0.0）**：用户发现第 135 首 DB/目录写
  「為甚麼忙」而 PDF 印「為什麼忙?」（爬虫抓的源站 title 错）。全量扫描 474 首的 `*_简谱.pdf` 第 1 页印刷标题
  → **37 首标题修正**（17 首用字错：135 甚→什、209 我必當見主面→我必當面見主、316 主→王、335 我真希奇→
  真希奇,我主的慈愛、347 靈磐→磐石、353 十字架→十架下、458 那裡→哪裡?、401 功夫→工夫、425 我屬我主→我屬我王、
  你→祢 系列、274_b 福音要傳遍→福音要遍傳；余为标点/空格按 PDF 对齐）+ **18 个素材目录改名**
  （`138_135為甚麼忙` → `138_135為什麼忙` 等；目录名沿用去标点、`(甲)`→`甲` 约定）。
  工具 `tools/fix_hymn_titles_from_pdf.py`（dry-run 默认 / `--apply`）：改目录 + `tjc_hymn.title` + 所有 `*_path`
  + `audio_versions` 前缀 + `hymn_category.hymns` 简体标题。验证：重扫 `titles to fix: 0 / folder renames: 0`；
  DB 引用文件存在性 `missing=0`；`verify_hymn_media_coverage.py` **474/474**；`flutter analyze` 0 / `flutter test` **166/166**。
  配套：`DbBootstrap.assetVersion` 3 → **4**；6 个数据包按新路径全部重出；**版本升到 2.0.0+25**（用户问「为何一直在 1.9
  叠加」→ 此前无 major/minor 规则只递增 patch；本轮按功能里程碑升 2.0.0），tag `v2.0.0` / `android-v2.0.0-phone`
- **2026-12-21（第三轮）和弦双页改「上下拼成一张」+ 去掉翻页（v1.9.23）**：用户反馈「2 页 = 2 张图 + 翻页条」
  不合适，要求照 `317_简谱.png`（2 页 PDF → 1 张长图）拼成一张、**不要翻页**（避免引入新 bug）、手册删翻页描述。
  改动：`tools/build_chord_images.py`（`STITCH_GAP=48` 竖向拼接，每首只出 `<编号>_和弦.png`；清理旧 `_和弦_2.png`）、
  `hymn_display.dart`（`_buildChord` 单图直出、`_pageCount(chord)=1` 顺带关掉自动翻页、删和弦翻页日志、
  回退 `unitLabel`）、`hymn.dart`（去掉 `chordPng2Path`）、`MainActivity.CATEGORY_META` chords **480 → 472**、
  手册两端「和弦」段删翻页（Windows 缩放说明改 Ctrl+滚轮 / 滚轮）、`DbBootstrap.assetVersion` 2 → **3**、
  DB（`chord_png2_path` 全 NULL）+ 472 个 `checksums.json` + `chords-all.zip`（**472 条** / 22.4 MB）。
  验证：`flutter analyze` 0 / `flutter test` **166/166**；`317_和弦.png` = 1654×4050 单张（目视两页拼接+页间留白）；
  `chords-all.zip` 472 条。**v1.9.22 的「2 页翻页」口径作废**（v1.9.22 tag/installer 已被 v1.9.23 取代）
- **2026-12-21（第二轮）音频响度归一化 + 和弦歌词模式（8~11 / v1.9.22）**：
  **8/9/10 同一根因**——`ffmpeg ebur128` 实测 1259 个音频 **−27.6 ~ −10.0 LUFS（中位 −16.3，跨度 17.6 dB）**
  （`1_鋼琴版.m4a` −23.4 LUFS / 峰值 −7.3），播放器 `setVolume` 上限 1.0 无法在播放端放大 →
  **在音频数据上归一化**：`tools/normalize_audio_loudness.py`（measure / apply，目标 **−15 LUFS**，
  `alimiter` 削峰 −1 dBFS，单文件 ≤ +12 dB）→ 1199 文件重编码成功 0 失败；复测抽 24 个 **−15.8~−15.0 LUFS**；
  `tools/refresh_checksums.py` 刷新 474 个 `checksums.json` → 重出 6 包（piano 787/854 MB、vocal 895/890 MB、
  chords 22.6 MB），`installer/output/windows` 同步硬链接。
  **11 和弦歌词模式**：`data/1-469和弦.pdf`（480 页，水印「試行本」是 PDF 文本层 → 取内嵌位图即无）
  → `tools/build_chord_images.py`（Windows 自带 OCR 定页→诗歌 + 包围盒裁白边 24px）→ **472 首有和弦谱
  （8 首 2 页 → 480 张；395/396 原 PDF 缺页）**；DB 新列 `chord_png_path` / `chord_png2_path`；
  `DisplayMode.chord` + 模式栏「和弦」按钮（该首有和弦谱时才出现，右组改横向滚动兜底）+ 2 页翻页条；
  新增数据包 `chords-all.zip`（kind=chords；Android `packAllowed`/`MANIFEST`/`CATEGORY_META`、Dart
  `packKindLabel`/`PackCategoryReport.title`、Windows `knownKinds`/`desktopPackCategoryOf`、iss 6 包、
  `build_installer.ps1`/`verify_installer.ps1`/`build_android_installer.ps1` 同步）；`DbBootstrap.assetVersion`
  1 → **2**；手册两端同步（Android 章节名改「歌词、简谱、五线谱与和弦」，A04 脚本与用例同步改）。
  验证：`flutter analyze` 0 / `flutter test` **166/166**；打包结构校验（chords-all 480 条、kind=chords）。
  遗留：数据包 **2.80 → 3.94 GB**（192 kbps 重编码）；Android 模拟器「和弦」页与 chords 导入未实测。
  **11 项任务验收清单**：`docs/sessions/2026-12/2026-12-21_11tasks-checklist.md`
- **2026-12-21 七项缺陷修复（v1.9.21）**：用户一次提出 7 项（Android 6 项 + Windows 评估 1 项）。
  ① **数据导入不占满资源**：`MainActivity` 导入 / 自检线程改 `startBackgroundThread`（**线程内**
  `Process.setThreadPriority(THREAD_PRIORITY_BACKGROUND)`）+ `paceWork` 节流（每个文件写完、自检每读满
  4 MB 睡掉耗时的一半、单次上限 40 ms → 占空比 ≈ 2/3）。
  ② **设置页字号一行三列**：字号三档改用 `_chipRow`（Row + Expanded 等宽 + 8dp 间距，与「深色下谱面显示」
  同一口径）；模拟器实测三档同一行（`T=580` / 宽 318px / 间距 21px）。
  ③ **音量键在弹窗 / 浮层上也生效**：`MainActivity.onCreate` 设 `volumeControlStream=STREAM_MUSIC` +
  `dispatchKeyEvent` 在引擎（Flutter 焦点系统）之前接管 `VOLUME_UP/DOWN` →
  `adjustStreamVolume(STREAM_MUSIC, …, FLAG_SHOW_UI)`（系统已提前消费时不重复调整）；模拟器实测：设置页 /
  搜索页（输入框聚焦 + 输入法）/ 左侧栏目打开时 `STREAM_MUSIC` 各 **+1**（8→9 / 9→10 / 10→11）。
  ④ **覆盖安装**：Android 同包名 + 同 release 签名 + versionCode 递增（`1.9.21+22`）；素材与状态都在应用
  私有目录、不随覆盖清理；`DbBootstrap` 整库重拷前**快照个人歌单、装完回写**（模拟器实测：`db_version.txt`
  置 0 → 重装内置库 → 2 个个人歌单与排序后的顺序原样保留；`adb install -r` 后 `files/` 全部保留）。
  Windows：`echohymn.iss` 在 `ssInstall` 新增 `EhCleanProgramFiles`（升级前清旧程序文件，只留
  `state.json` / `logs` / `data\tjc_hymn.db` / `data\Hymn_Downloads` / `data\pack_manifests` / 卸载器）
  → 等价于「卸载旧版 + 安装新版」但用户数据不动；ISCC 编译通过（2.77 s）。
  ⑤ **歌单编辑器搜索复用主搜索**：新增 `HymnSearchService.searchAll`（纯数字 → 编号定位；其它 → 变体编号
  精确命中 + 歌名 / 歌词模糊搜索），主搜索页与歌单编辑器共用；`HymnPickDialog` 改三列（编号 / 诗歌名称 /
  歌词）+ 关键字高亮（复用 `buildKeywordSpans`）。模拟器实测：歌词词「大主宰」命中 4 首（歌词列高亮）、
  数字「2」定位 1 首、逐首「添加」成功。
  ⑥ **个人歌单长按 5 秒排序**：移动端诗歌行 `Listener` 按下计时 5 s（松手 / 滑动作废）→ 单页（≤35 首，
  与诗歌列表同分页口径 `kHymnPageSize`）进排序态（`ReorderableListView.builder(onReorderItem)` + 右侧
  `ReorderableDragStartListener` 拖动把手），多页弹「暂不支持排序」小弹窗。模拟器实测：3 首歌单长按 →
  排序态 → 拖第 3 首到第一 → 落库 `[{"亚伯拉罕的神":"3"},{"颂赞独一真神":"1"},{"赞美圣父":"2"}]`、完成退出
  再进顺序保持；36 首歌单 → 弹窗提示。纯逻辑抽 `lib/models/playlist_sort.dart`（单测 7 条）。
  ⑦ **Windows 多声部人声恢复**：白名单只对移动端生效（`kChoirPartWhitelistEnabled` = Android / iOS），
  桌面 `applyChoirPartWhitelist(enabled: false)` 原样返回 → 恢复「DB 版本 ∩ 文件存在」，`👥` 可列出
  `四部合唱版` / `四部合唱-1~4部版`；`substitutionOrder` 增 `restrictChoirParts` 参数便于单测。
  验证：`flutter analyze` **0** / `flutter test` **166/166**（148 → +18：`playlist_sort_test` 7、
  `hymn_search_all_test` 5、`db_bootstrap_playlist_test` 4、白名单平台口径 +2）；Kotlin
  `:app:compileLiteReleaseKotlin` SUCCESSFUL；模拟器（lite x64 自建包 55.77 MB）逐项实测见上；ISCC 编译通过。
  手册同步：Android 手册「诗歌列表与歌单」补「歌单搜索（编号 / 歌名 / 歌词）」与「长按 5 秒排序（单页）」；
  Windows 手册补「歌单搜索与三列结果」「人声版本列表含多声部」。
- **2026-12-12 素材自检「按数据包类别」归类 + 结果四行格式（v1.9.20）**：用户实机截图反馈「使用最新数据包，
  钢琴音频还差 1 个、人声音频还差 9 个」，怀疑是自检程序问题。**结论：素材一个都不缺** ——
  同一张图里 `已校验 2070 / 正常 2070 / 缺失 0 / 损坏 0`，而 2070 正是「5 包清单按 path 去重后」的实体文件数。
  根因是**分类归属口径错位**：`完整版应有 474 / 658` 按**包条目**口径（钢琴包含 `249_人聲版` 替代、
  人声包含 9 首 `鋼琴版` 替代），而「现有」按**文件名**归类（`人聲版`→人声、`鋼琴版`→钢琴）→
  473 + 649 + 948 = 2070，于是虚报「钢琴缺 1、人声缺 9」。
  修法（两端同改）：`verifyInstalled` 读清单时**保留所属包的 `kind`**，磁盘文件先按清单 kind 归属
  （互补音源在两个类别各算一次），只有不在任何清单里的文件才退回文件名规则；「已校验」仍按唯一路径计。
  文案按用户给定格式重排：标题（半角括号）/ `完整版应有948个·现有948个(100%)` / `缺失0个·损坏0个` /
  `状态:数据齐全`；**删除「导入另一半数据包可补齐」这类推测性建议**（数据包本身可能有问题）。
  验证：`flutter analyze` 0 / `flutter test` **148/148**（新增 `tallyPresentByKind` 单测 + 互补音源归属
  单测 2 条 + 冒烟端到端「同文件双包登记」断言）；Kotlin `:app:compileLiteReleaseKotlin` SUCCESSFUL；
  **模拟器实测**（lite x64 + 合成清单：piano 包内 2 个 `人聲版` 名文件、vocal 包内 1 个 `鋼琴版` 名文件）：
  钢琴 `现有 2 个`、人声 `现有 1 个`（按 kind 归属，旧逻辑为 1/2），`J05` **OK 1 / NG 0**（断言同步新格式）；
  **Windows 真实包复核**（新逻辑下重跑）：`scores-all` → 扫描图 `948/948(100%)` **数据齐全**；
  `vocal-part1` → 人声 `402(61%)` `状态:部分导入:还差256个`、钢琴/扫描图 `未导入`
  （旧逻辑会把 7 首 `鋼琴版` 误算进钢琴）。
- **2026-12-11 v1.9.18→v1.9.19 发布后代码审查（静态 + 动态）**：逐文件复核 33 个改动文件，静态
  `flutter analyze` 0 / `py_compile` OK / PowerShell AST OK / `ISCC` 编译 OK；动态 `flutter test` **146/146** +
  真实包端到端（948 / 402）+ **不加密 `payload.7z` 的 Inno 解包**实测 OK。查出并修掉 3 处缺陷：
  ①【中】自检「现有」跨素材根**重复计数**（升级后同时存在安装目录旧素材与用户目录新素材 → 曾显示
  现有 1896/948）→ 按相对路径去重（`tallyPresentByCategory`；新增单测 + 端到端断言）；
  ②【低】Android 自检弹窗因多传 `note` 多出一行 → 去掉，Android UI 回到 v1.9.18 原样；
  ③【低】installer 解压失败提示「其余包已就绪」不准确（后续包其实未复制）→ 改文案。修复提交 `6e117b2`，
  tag `v1.9.19` / `android-v1.9.19-phone` 已指到该提交，双平台 release 与 installer 全部按新代码重出。
- **2026-12-11 Windows「数据导入 / 素材自检」+ installer 多数据包（③-2~③-4，v1.9.19）**：
  ① 新增 `lib/platform/desktop_pack_import.dart`（纯 Dart）：扫 `%LOCALAPPDATA%\EchoHymn\packs\*.zip`
  → 系统 `C:\Windows\System32\tar.exe`（`-tf` 先整包校验路径规则、`-xf -C <素材根>` 解压）→
  清单写 `data\pack_manifests\<包名>.json`；自检按清单核对**存在性 + 字节数**（用户定：不做 SHA-256），
  三行分类口径与 Android 完全一致（扫描图 948 / 钢琴 474 / 人声 658、其中可播 474）。
  ② 入口 = **用户手册弹窗底部**「数据导入」「素材自检」两个按钮（`lib/widgets/desktop_data_tools.dart`）；
  结果弹窗抽成公用 `PackVerifyResultDialog`（Android 设置页同步改用，文案不变）；导入完成
  `importTick++` → 桌面也重新探测形态（`detectAndApply(force: true)`；探测不到素材时保留构建期形态，
  不把播放条误删）。手册新增「数据导入与素材自检」小节（只写当前实态）。
  ③ installer：单加密 `EchoHymn_Data.7z` → **5 个明文 zip**（与 Android 共用同一套产物）：安装时复制到
  `%LOCALAPPDATA%\EchoHymn\packs`、`tar.exe -xf` 解到 `%LOCALAPPDATA%\EchoHymn\data`、清单归档到
  `pack_manifests`；卸载「不保留个人数据」时连用户目录一并清理。**Inno `ExtractArchive` 解不了 zip**
  （实测 `The archive format is unsupported`，is7zxa 只认 7z）→ 解压统一走 `tar.exe`；主载荷改不加密。
  验证：`flutter analyze` 0 / `flutter test` **145/145**（新增 `desktop_pack_import_test.dart` 10 条 +
  `desktop_pack_import_smoke_test.dart` 1 条端到端）；**真实包实测**：`scores-all` 948 个、
  `vocal-part1` 402 个全量导入（丢弃 0 / 失败 0，自检 948/948、402/402）；`tar -tf` 输出是 GBK →
  改用 latin1「字节保真视图」判定（否则中文名尾字节 `0x5C` 会被当分隔符，真实包 8 条被误拒）；
  Inno 临时脚本实测 COPY / EXTRACT(tar) / MANIFEST 三步 OK；`echohymn.iss` ISCC 编译通过（2.9 s）。
- **2026-12-11 Windows 素材双根解析（③-1，v1.9.19 待发布）**：Windows 装到 `Program Files` 时安装目录
  **只读**，而「数据导入/素材自检」必须能写盘 → 素材根改为「**用户目录优先、安装目录兜底**」：
  `AppPaths.userAssetRoot` = `%LOCALAPPDATA%\EchoHymn\data`（可写，导入写这里、安装包也解包到这里）、
  `AppPaths.installAssetRoot` = exe 同级 `data`（只读兜底，老用户已装素材行为零变化）；
  `resolveAsset` 抽出纯函数 `resolveInRoots(roots, relative, exists)`（桌面按上述顺序查找，移动端不变）。
  验证：`flutter analyze` 0 / `flutter test` **134/134**（新增 `test/app_paths_test.dart` 4 条：
  用户目录命中 / 安装目录兜底 / 都不存在 / 空根跳过）。
  后续（③-2~③-4）：见上条（已完成——界面入口、installer 多包）。
- **2026-12-11 素材数据包统一口径（Android 与 Windows 共用）（v1.9.19，待发布）**：用户要求三端统一打包：
  ① 扫描图**单包不拆**；② 钢琴保持现状（按编号两半）；③ 人声两包改为**全量人声、按体积约对半**
  （不按编号切）；④ 去重口径：保留 `四部合唱-N部版`、丢弃与它同字节的 `合唱-N部版`。
  实现（`tools/build_android_media_packs.py` 重写）：`collect_entries` + `split_by_size`（按体积切）
  + `write_pack`；人声 `pick_files` 全量收集（人聲版 → 9 首鋼琴替代 → 合唱整曲 → 分部版，优先级
  `choir_rank`）并**同曲内容去重**（sha256 取自素材目录 `checksums.json`，不重复算 1.2 GB）；
  旧的 4 个包名（`scores-*` / `vocal-0-237` 等）由 `remove_legacy_packs` 自动清理。
  **产物（5 个包，2.80 GB）**：`scores-all` 948 个 / 487.5 MB、`piano-0-237` 237 / 545.2 MB、
  `piano-238-474` 237 / 600.6 MB、`vocal-part1` **402 / 585.3 MB**、`vocal-part2` **256 / 581.7 MB**；
  条目合计 948 + 474 + **658**（人声全量，含 10 个与钢琴包同名）。
  同步口径：Kotlin `CATEGORY_META` 人声音频 474 → **658**（并注明「其中可播 474」）、
  `tools/build_android_installer.ps1` 的 BUILD-INFO、`tools/android_ui_action_test.ps1`
  （`Case_J01` 新增 `-OverlapCount` 参数 + 新包名）、形态轮三份用例文档的包表/推包命令。
  验证：`flutter analyze` 0 / `flutter test` **130/130** / Kotlin `:app:compileLiteReleaseKotlin` SUCCESSFUL；
  **结构校验**（5 包首条目=清单、kind 正确、清单条数=zip 条数、**所有路径都能在 DB 里找到**）；
  **模拟器实测导入**（lite x64 + 真实 SAF）：`scores-all.zip` → 设备 948 文件（J01 **OK**，41 s）；
  `vocal-part1.zip` → 402 文件（J01 **OK**，49 s，丢弃 0 / 失败 0，含分部版文件名全部通过白名单）。
- **2026-12-11 可播版本白名单（合唱分部版永不可播）（v1.9.19，待发布）**：为「Windows/Android 统一装载
  **全量人声**」做前置防雷。DB `audio_versions` 不裁剪（鋼琴版 473 / 人聲版 463 / 四部合唱版 47 /
  四部合唱-1~4部版 各 34 / 合唱-1~4部版 各 1），而 `playableVersions` 原判据是「DB ∩ **文件存在**」——
  设备一旦放了 `四部合唱-N部版`（单声部伴奏），`389` 会冒出 5 个可播版本（`👥` 出现 + 能切伴奏），
  与「474 首固定内容」口径冲突（NG-12 的镜像问题）。
  修法：新增 `lib/models/audio_version_whitelist.dart` → `allowedAudioVersions(variant, hymnNumber)`
  = 变体设计内版本（full 鋼琴/人聲、piano 鋼琴、vocal 人聲）+ **缺口互补落地的文件版本**
  （`kAudioComplement`：`3`/`389`→四部合唱版、9 首→鋼琴版、`249`→人聲版），并剔除一切 `*部版`；
  `AudioService.playableVersions` 与 `substitutionOrder`（替代候选）都过这层白名单。
  验证：`flutter analyze` 0 / `flutter test` **130/130**（新增 `test/audio_version_whitelist_test.dart` 9 条）；
  **模拟器实测**（lite x64 包 + root 投放素材，形态探测 → full）：第 8 首放 `人聲版 + 四部合唱-1~4部版`
  → 语义树**无「人声版本列表」按钮（👥 不出现）**、版本 chip 只有「钢琴 / 人声」，点「人声」日志
  `切换音频版本: 人声版` + `播放诗歌：第 8 首` 成功；截图 `_shots/android/whitelist_version_chips.png`。
  另：`替代候选`单测锁定 389 全量素材下只留 `[鋼琴版, 四部合唱版]`。
- **2026-12-10 手机左/右栏底部与系统导航栏重叠修复（v1.9.18，待发布）**：用户截图反馈「展开左侧栏目后，
  底部的『第 N/M 页 + 上一页 / 下一页』与系统导航栏重叠 → 上下页按钮点不到」，要求检测到系统导航栏时
  界面不要与其重叠。根因：手机壳是 `Scaffold(body: SafeArea(bottom: false))`（底部 inset 刻意留给播放条
  自己消费），而左/右栏是 `Positioned(bottom: 0)` 覆盖层 → 栏内最底部内容铺到屏幕最底，正好落进
  系统导航栏触摸区（`targetSdk` 36 ⇒ 强制 edge-to-edge，必然发生）。
  修法：新增 `lib/widgets/system_bar_safe_panel.dart` → `SystemBarSafePanel(background, child)`
  = `ColoredBox(底色) + Padding(bottom: MediaQuery.paddingOf(context).bottom)`，
  **背景照旧铺满（边到边观感不变）、只有内容让出系统栏 inset**；`_buildLeftPanel` / `_buildRightPanel` 的
  `Container(color:)` 改用它（左栏/右栏、竖屏/横屏、桌面三栏同一处；inset=0 时与改动前完全一致）。
  验证：`flutter analyze` 0 / `flutter test` **121/121**（新增 `test/system_bar_safe_panel_test.dart` 2 条）；
  **模拟器实测**（lite x64，1080×2400 / density 420）三键导航（inset 126px，导航栏上沿 y=2274）：
  箭头 `T=2264 B=2390`（**整块在导航栏里，重叠 116px**）→ 修复后 `T=2138 B=2264`（重叠 **0px**），
  且点「下一页」页码 `1/14 → 2/14` 生效；手势导航（inset 63px）`B=2327 ≤ 2337` 重叠 0px；
  横屏双栏 `B=1006 ≤ 1017` 且无 overflow。截图 `_shots/android/nav_overlap_left_{before,after_tap,gesture}.png`
  + `nav_overlap_landscape.png`；UI 脚本 `Case_C03` 新增断言「翻页行最低底边 ≤ 导航栏上沿」（实跑 OK）。
- **2026-12-10 数据导入支持多选（v1.9.18，已提交 960a2e5、未打 tag）**：用户要求「数据导入的文件选择支持多选」。
  实现：
  ① Kotlin `pickZip` 加 `Intent.EXTRA_ALLOW_MULTIPLE`，`onActivityResult` 从 `clipData` 收多个 URI
  （单选仍走 `data.data`），回传 `List<String>`；通道方法 `importZip` → **`importZips`**（`uris` 列表）：
  新 `importZips()` 按顺序调 `importOne()`，汇总 `accepted/rejected/corrupt/failed`，
  **只有每个包都带清单才算「已逐文件校验」**，类别去重后以 `kinds` 逗号串回报；单包读不出只记 `error` 不中断其它包。
  ② 进度回调新增 `packIndex/packCount` → 进度框标题「正在导入数据包（共 N 个）」、行内「第 i / N 个包：已处理 …」。
  ③ Dart：`pickZip()` 返回 `List<String>`；`PackImportResult.kinds` + `packKindsLabel()`（`扫描图 / 钢琴音频`）+
  纯函数 `importSummaryText()`（完成 / **部分完成** / 失败三态，多包带「N 个包」）。
  验证：`flutter analyze` 0 / `flutter test` **119/119**（新增 `test/pack_import_text_test.dart` 6 条）；
  Kotlin `:app:compileLiteReleaseKotlin` **BUILD SUCCESSFUL**；
  **模拟器实测多选**（lite x64 包 + 两个自造包 `scores-a.zip`/`piano-b.zip` 各 2 文件）：
  DocumentsUI 长按 + 点第二项 → `Select` → 日志 `数据导入开始（多选 2 个包…）` /
  `数据导入结束：扫描图 / 钢琴音频`，`files/Hymn_Downloads` **4 个文件**、`pack_manifests`
  **scores-a.json + piano-b.json**；SnackBar「扫描图 / 钢琴音频导入完成：2 个包，4 个文件（已逐文件校验）」；
  截图 `_shots/android/multi_import_progress_2026-12-10.png`。测试数据与 zip 已清理。
- **2026-12-10 设置页两组选项改为单行等宽（v1.9.18，已提交 960a2e5、未打 tag）**：用户反馈「深色下谱面显示」三个按钮
  被挤成上中下三行、「默认音频版本」两个按钮也换行 → 要求各自**一行显示 + 按钮间有间距**。
  根因：两组用的是 `Wrap(spacing: 8)`，`_chip` 内部 `Container(alignment: center)` 在有界约束下会
  **撑满整行**，于是每行只能放一个。修法：新增 `_chipRow()`（`Row` + 每个 chip 包 `Expanded` 等宽 +
  8dp `SizedBox` 间距），两组改用它；**字号三档保持原样**（用户未提及）。
  模拟器实测（vocal x64 包，1080×2400 / density 2.75）：深色谱面三项 `T=1097` 同一行、宽 318px、
  间距 21px（≈8dp）；音频版本两项 `T=2252` 同一行、宽 488px、间距 21px；截图
  `_shots/android/settings_row_displaymode_2026-12-10.png` / `…_audioversion_…png`。
  验证：`flutter analyze` 0 / `flutter test` **113/113**。

- **2026-12-09 素材自检「单次触发 + 等待态」与结果无序列表（v1.9.17）**：用户反馈「导入数据多了以后
  自检变慢，但屏幕还能点 → 会重复触发多次自检」；并要求结果按类型用**无序列表**呈现（不要一行挤一类），
  同时说明「完整」是什么意思、内容更丰富。修法：
  ① 设置页「数据」分组抽成 `_DataToolsSection`（Stateful）：点击一次即进入等待态 ——
  按钮禁用且文案变「自检中…」、按钮下出现行内旋转圈 +「无需再次点击」、并弹出**不可关闭**的
  `_VerifyProgressDialog`（`CircularProgressIndicator` + 耗时说明）；`_verifying` 守卫双保险防并发；
  ② 结果改为 `_VerifyResultDialog`：总量两行 + 「按类型」说明行（`「完整」= 完整版数据包中该类型应有的
  文件总数；「现有」= 本机实际存在的文件数（括号内为覆盖比例）`）+ **`•` 无序列表**（每条 3 行：
  类型+文件说明 / `完整版应有 N 个 · 现有 M 个（P%）· 缺失 x 个 · 损坏 y 个` / `状态：…`），
  状态分「数据齐全 / 部分导入：还差 N 个 / 需处理：缺失·损坏（可重新导入）/ 未导入」；
  ③ 文案逻辑落在模型 `PackCategoryReport`（`title`/`detailLine`/`statusLine`/`coveragePercent`/`healthy`）便于单测。
  验证：`flutter analyze` 0 / `flutter test` **113/113**（新增 `test/pack_report_text_test.dart` 7 条）；
  **模拟器实测**（lite x64 包 + 造 300×5MB = 1.5GB 素材走真实 verifyInstalled）：连点两次后
  日志「素材自检开始」仅 **+1**（未重复触发）；300ms 截图 `_shots/android/selfcheck_waiting_300ms_2026-12-09.png`
  可见旋转圈 + 「正在逐文件核对，请稍候…」+ 设置页行内「无需再次点击」；结果截图
  `…/selfcheck_result_2026-12-09.png`：扫描图 `完整 948 / 现有 300（32%）/ 缺失 0 / 损坏 0` +
  `状态：部分导入：还差 648 个`，钢琴/人声「未导入」，单次耗时约 3.1 s。
  测试数据已清理（`files` 回到 27 MB）；脚本 `Case_J05`/`I04` 已同步新断言（进度框 + 日志仅 +1 + 无序列表三条）。

- **2026-12-09 全屏歌单编辑器配色异常修复（v1.9.16）**：用户实测「个人歌单 → 新建」整页**纯黑**，
  与其它窗口/弹窗配色不一致。根因：手机全屏页走 `MaterialPageRoute`（opaque 路由**自身不铺底**），
  而桌面/手机共用的 `_buildInner` 是 `Scaffold(backgroundColor: Colors.transparent)`（为桌面
  `Dialog` 准备的，Dialog 会自己铺 `dialogBackgroundColor`）→ 透明身后无任何 Material → 露窗口黑底。
  修法：新增 `PlaylistEditorShell`（`lib/widgets/playlist_dialog.dart`），全屏分支用它铺
  **`AppColors.cardBg`**（调色板口径：卡片/弹窗/按钮底色，与桌面弹窗、AlertDialog、设置页卡片同源），换肤自动跟随。
  验证：`flutter analyze` 0 / `flutter test` **106/106**（新增 `test/playlist_editor_shell_test.dart`：
  五套配色逐一断言「背景不透明 + == cardBg」）；**模拟器实测**（lite x64 包 1080×2400 截图取色，
  四个采样点全部命中）：静谧绿 `#FFFFFF`、暗夜墨 `#1F232C`（均非黑底）；
  截图 `_shots/android/playlist_editor_calmGreen_2026-12-09.png` / `…_midnightDark_2026-12-09.png`。

- **2026-12-06「缺口互补音源」定稿（v1.9.15）**：用户反馈「人声版播放时第 2 首 → 第 3 首，
  版本应仍为人声版、按钮名称不应变」。根因：`3`/`389`（四部合唱版）与 `249`（人聲版）等
  **有限枚举的缺口互补**被当作「替代」处理（`_actualAudioVersion` 记为文件版本）→ 顶栏加
  「（替代音频）」、合并按钮显示成 `四部合唱版`。修法：
  ① 新增 `lib/models/audio_complement.dart`（枚举表：鋼琴版 `249`→人聲版；人聲版 `3`/`389`→
  四部合唱版 + 9 首→鋼琴版，与打包白名单一一对应）；
  ② `AudioService.playHymn` 拆分**呈现版本**（记忆/按钮/通知）与**文件版本**（DB 键），命中表时
  呈现保持本类型 → `isSubstitutedVersion` 恒 false（无后缀）、切歌不改类型；
  ③ `_resolveActualVersion` 同步；④ full 形态「人声」按钮改为请求 `人聲版`（类型级），不再取
  "首个可播人声版本"。
  验证：`flutter analyze` 0 / `flutter test` **105/105**（新增 `test/audio_complement_test.dart` 3 条）；
  **模拟器实测（vocal x64 包 + 自造 `vocal-probe.zip` 导入第 2/3/4 首真实音源）**：
  第 2 首播放 → 下一首 「第 3 首《亚伯拉罕的神》」**无「（替代音频）」**、`state.audioVersion` 仍
  `人聲版`、日志 `缺口互补音源：第 3 首…`（文件 `3_四部合唱版.m4a`）+ `播放成功`、
  `audio_flinger` 1 active track → 再下一首 第 4 首仍 `人聲版`；截图
  `_shots/android/complement_hymn3_2026-12-06.png`（测试包已卸、设备复原）。

- **2026-12-06 手动走查四项（已实现，待真机复验）**：
  ① **安装页「开发者未验证」**——APK 内加开发者信息**无法**通过验证（系统按「包名 + 签名证书
  指纹」比对平台登记记录）；新增 `docs/Android/DEVELOPER_VERIFICATION.md`（结论 / 影响 /
  登记步骤 / 当前证书指纹 `39D686F0…CBCE131`）+ `tools/print_signing_cert.ps1`（取指纹，
  已实跑通过）。
  ② **删除「导入完整素材（选择目录）」SAF 通道**（`lib/platform/media_import.dart` 删除、
  Kotlin `echohymn/import` 通道 + `androidx.documentfile` 依赖移除），设置页只留
  **单一「数据导入」**；类别由包内清单 `kind` **自动识别**（无清单回退文件名并集），
  结果按类别回报「扫描图 / 钢琴音频 / 人声音频 N 个」。
  ③ **素材自检丰富化**：保留全量核对，新增**按类型三行**「完整 N 个 · 现有 N 个 · 缺失 N ·
  损坏 N」（未导入显示「未导入」）；`verifyInstalled` 按 `path` **去重**（顺带收口 NG-13 计数虚高），
  「现有」直接扫 `Hymn_Downloads` 实体文件。完整版口径：扫描图 948 / 钢琴 474 / 人声 474。
  ④ **谱面去掉 ＋/－ 浮层按钮**（双指捏合 / 单指拖动 / 双击复位保留）；歌词字号
  **8 级 → 6 档**（80/100/125/150/175/200%，端点置灰，旧值吸附）→ `lib/theme/lyric_scale.dart`。
  验证：`flutter analyze` 0 / `flutter test` **102/102**（新增 `test/lyric_scale_test.dart` 5 条）/
  Kotlin `:app:compileLiteReleaseKotlin` BUILD SUCCESSFUL；手册（Android 9/10 节口径不变）与
  测试脚本（I03/I04/J01/J05/F06）已跟随；**模拟器 e2e 已跑**（自建 lite x64 包）：
  `I03 / I04 / F05 / F06` → OK 4/4；自造 `scores-smoke.zip`（清单 `kind=scores`）`J01` → 导入 2 / 丢弃 0
  （日志「数据导入结束：扫描图」）**OK**；`J05` → 已校验 2 / 正常 2 / 0 / 0 = 设备文件 2 **OK**；
  清空数据后 `I04` → 0 文件 +「暂无导入记录」+ 三类「未导入」**OK**（设备已复原 lite）。
  另做了**谱面实证**：按 DB 前十首真实路径自造 `scores-probe.zip`（`kind=scores`，20 张 PNG）→
  导入 20 / 丢弃 0 → 模式行「歌词 / 简谱 / 五线谱」**免重启出现** → 进「简谱」语义树无「缩小 / 放大」、
  截图 `_shots/android/score_no_zoom_2026-12-06.png` 确认 ＋/－ 按钮已不在（收尾已复原 lite）。
- **版本**：`pubspec 2.1.3+39`（2026-12-27 十五+十六+十七：补齐 3 首缺失音频 —— 103/107 人聲版、249 鋼琴版（合集「伴奏」）、3 人聲版；源自公众号合集「赞美诗（四声部）」（`tools/wechat_album_fetch.py`）；缺口互补 11 → 8 首、piano 互补清零、**vocal 包条目 658 → 659**、`assetVersion` 11）；tag **`v2.1.3`** + **`android-v2.1.3-phone`**（指向 `e56cf07`——补齐 3 首缺失音频）；上一版见下行
- **版本（上一版 2.1.2）**：`pubspec 2.1.2+38`（2026-12-26 十四：蓝牙设备媒体控制（Windows SMTC + Android 媒体会话）；上一版 `2.1.1+37` 2026-12-25 十三：翻页时刻表对齐校准 + 播放条间距再减半、`2.1.0+36` 同日十二：Android 真机蓝牙断开不暂停修复、`2.0.10+35` 同日十+十一：蓝牙断开自动暂停 + 版本号规则、`2.0.9+34` 同日九：时刻表置信度 + 存疑降级、`2.0.8+33` 同日、`2.0.7+32` 2026-12-24 七、`2.0.6+31` 2026-12-23 六、`2.0.5+30` 同日、`2.0.4+29` 同日、`2.0.3+28` 同日、`2.0.2+27` 同日、`2.0.1+26` 同日、`2.0.0+25` 2026-12-22 封板）；tag **`v2.1.2`** + **`android-v2.1.2-phone`**（指向 `ec71212`——蓝牙设备媒体控制）；上一版 tag **`v2.1.1`** / **`android-v2.1.1-phone`**（指向 `3da1afc`——时刻表对齐校准 + 播放条间距）；上一版 tag **`v2.1.0`** / **`android-v2.1.0-phone`**（指向 `c7dce4d`）；上一版 tag **`v2.0.10`** / **`android-v2.0.10-phone`**（指向 `69e0b92`）；上一版 tag **`v2.0.9`** / **`android-v2.0.9-phone`**（指向 `96f8857`）；上一版 tag **`v2.0.8`** / **`android-v2.0.8-phone`**（指向 `0e83938`）；上一版 tag **`v2.0.7`** / **`android-v2.0.7-phone`**（指向 `c2e1b7f`）；上一版 tag **`v2.0.6`** / **`android-v2.0.6-phone`**（指向 `925492e`）；上一版 tag **`v2.0.5`** / **`android-v2.0.5-phone`**（指向 `095a30e`）；上一版 tag **`v2.0.0`** + **`android-v2.0.0-phone`**（指向 `8b0e3fa`——
  以简谱 PDF 印刷标题为准修正标题/目录/DB）；上一版 1.9.23+24（tag `v1.9.23` → `9f297e5`）
- **release 主体（2026-12-27 v2.1.3，commit `e56cf07`）**：
  `release/android/echohymn_android_20261227-122322_e56cf07/EchoHymn-full-v2.1.3-e56cf07.apk`（**54.8 MB**）
  + 同 commit 桌面产物 `release/windows/echohymn_win_20261227-122244_e56cf07/`
- **installer（2026-12-27 v2.1.3）**：**未重出**（本次只做 版本 + commit/tag + push）；重出前须重建数据包
  （`tools/build_android_media_packs.py`：vocal 条目 658 → **659**，与新常量 / 自检口径一致）
- **云端**：`main` 已推送 origin（含 tag `v2.1.3` / `android-v2.1.3-phone`）
- **release 主体（2026-12-26 v2.1.2，commit `ec71212`）**：
  `release/android/echohymn_android_20261226-184813_ec71212/EchoHymn-full-v2.1.2-ec71212.apk`（**54.8 MB**）
  + 同 commit 桌面产物 `release/windows/echohymn_win_20261226-184802_ec71212/`
- **installer（Android，2026-12-26 v2.1.2）**：`installer/output/android/` —— `EchoHymn-v2.1.2.apk`（54.8 MB，
  SHA256 `2BFD725145470B84032D29DD4E33E1638FB9F888B9E59ED49BD44732EC1BF956`；`-SkipPacks` 复用 6 个数据包）
  + `SHA256SUMS.txt` + `BUILD-INFO.txt`；旧 `EchoHymn-v2.1.1.apk` 已删除
- **Windows installer（2026-12-26 v2.1.2，6 数据包）**：`installer/output/windows/` ——
  `EchoHymn_Setup_v2.1.2.exe`（**89.2 MB**，SHA256 `FCE9FEADE75D0515C4DBAD78423976EDDD722A3D0B52FDF1E72E359E2D019BA9`）
  + 6 个数据包 + `SHA256SUMS.txt`；旧 `EchoHymn_Setup_v2.1.1.exe` 已删除
- **云端**：`main` 已推送 origin（含 tag `v2.1.2` / `android-v2.1.2-phone`）
- **release 主体（2026-12-25 v2.1.1，commit `3da1afc`）**：
  `release/android/echohymn_android_20261225-223049_3da1afc/EchoHymn-full-v2.1.1-3da1afc.apk`（**54.8 MB**）
  + 同 commit 桌面产物 `release/windows/echohymn_win_20261225-223038_3da1afc/`
- **installer（Android，2026-12-25 v2.1.1）**：`installer/output/android/` —— `EchoHymn-v2.1.1.apk`（54.8 MB，
  SHA256 `F01A45956978AAF33BAF2B3BCFE2BF1F1D94E7D567749B8C6F80C87A2DF5788A`；`-SkipPacks` 复用 6 个数据包）
  + `SHA256SUMS.txt` + `BUILD-INFO.txt`；旧 `EchoHymn-v2.1.0.apk` 已删除
- **Windows installer（2026-12-25 v2.1.1，6 数据包）**：`installer/output/windows/` ——
  `EchoHymn_Setup_v2.1.1.exe`（**89.2 MB**，SHA256 `3CF3E55F842FFACA6D5FB7571F885E852EE834BE11B84E88A32BEDEA013FD399`）
  + 6 个数据包 + `SHA256SUMS.txt`；旧 `EchoHymn_Setup_v2.1.0.exe` 已删除
- **云端**：`main` 已推送 origin（含 tag `v2.1.1` / `android-v2.1.1-phone`）
- **v2.1.0 installer**：已被 v2.1.1 取代并删除（留档 SHA256 `66593673…437DE7534`（APK） / `014BD307…CC9B38A3`（Setup））
- **release 主体（2026-12-25 v2.1.0，commit `c7dce4d`）**：
  `release/android/echohymn_android_20261225-212147_c7dce4d/EchoHymn-full-v2.1.0-c7dce4d.apk`（**54.8 MB**）
  + 同 commit 桌面产物 `release/windows/echohymn_win_20261225-212125_c7dce4d/`
- **installer（Android，2026-12-25 v2.1.0）**：`installer/output/android/` —— `EchoHymn-v2.1.0.apk`（54.8 MB，
  SHA256 `665936736DA9F95D2585E81187C579C9416EA0F04062395FD4BAF39437DE7534`；`-SkipPacks` 复用 6 个数据包）
  + `SHA256SUMS.txt` + `BUILD-INFO.txt`；旧 `EchoHymn-v2.0.10.apk` 已删除
- **Windows installer（2026-12-25 v2.1.0，6 数据包）**：`installer/output/windows/` ——
  `EchoHymn_Setup_v2.1.0.exe`（**89.2 MB**，SHA256 `014BD3070DD43880C911CF7977D6C156AE6FDE335C961FD3DB253710CC9B38A3`）
  + 6 个数据包 + `SHA256SUMS.txt`；旧 `EchoHymn_Setup_v2.0.10.exe` 已删除
- **云端**：`main` 已推送 origin（含 tag `v2.1.0` / `android-v2.1.0-phone`）
- **v2.0.10 installer**：已被 v2.1.0 取代并删除（留档 SHA256 `48D9AC9E…87152F6E`（APK） / `F6C4B2DB…385362B`（Setup））
- **release 主体（2026-12-25 v2.0.10，commit `69e0b92`）**：
  `release/android/echohymn_android_20261225-203715_69e0b92/EchoHymn-full-v2.0.10-69e0b92.apk`（**54.8 MB**）
  + 同 commit 桌面产物 `release/windows/echohymn_win_20261225-203637_69e0b92/`
- **installer（Android，2026-12-25 v2.0.10）**：`installer/output/android/` —— `EchoHymn-v2.0.10.apk`（54.8 MB，
  SHA256 `48D9AC9EC1FDC55EB59AED9FFE0B3BBC3411EB5C15EBA489EF00B92D87152F6E`；`-SkipPacks` 复用 6 个数据包）
  + `SHA256SUMS.txt` + `BUILD-INFO.txt`；旧 `EchoHymn-v2.0.9.apk` 已删除
- **Windows installer（2026-12-25 v2.0.10，6 数据包）**：`installer/output/windows/` ——
  `EchoHymn_Setup_v2.0.10.exe`（**89.2 MB**，SHA256 `F6C4B2DBC5BED685EEE166D4B51D7B390C332B4A37D0EB405413723FA385362B`）
  + 6 个数据包 + `SHA256SUMS.txt`；旧 `EchoHymn_Setup_v2.0.9.exe` 已删除
- **云端**：`main` 已推送 origin（含 tag `v2.0.10` / `android-v2.0.10-phone`）
- **v2.0.9 installer**：已被 v2.0.10 取代并删除（留档 SHA256 `25D6EA57…CB644F`（APK） / `659143C6…EF1986`（Setup））
- **release 主体（2026-12-25 v2.0.9，commit `96f8857`）**：
  `release/android/echohymn_android_20261225-080225_96f8857/EchoHymn-full-v2.0.9-96f8857.apk`（**54.7 MB**）
  + 同 commit 桌面产物 `release/windows/echohymn_win_20261225-080214_96f8857/`
- **installer（Android，2026-12-25 v2.0.9）**：`installer/output/android/` —— `EchoHymn-v2.0.9.apk`（54.8 MB，
  SHA256 `25D6EA577C7E5FB2891CA7797E1EAFA28C42D7C9FF7C8787FD8DD310A2CB644F`；`-SkipPacks` 复用 6 个数据包）
  + `SHA256SUMS.txt` + `BUILD-INFO.txt`；旧 `EchoHymn-v2.0.8.apk` 已删除
- **Windows installer（2026-12-25 v2.0.9，6 数据包）**：`installer/output/windows/` ——
  `EchoHymn_Setup_v2.0.9.exe`（**89.1 MB**，SHA256 `659143C663699080404BF73FAD9CE2CE1E2B8300B0DB0A83CC8C1BE885EF1986`）
  + 6 个数据包 + `SHA256SUMS.txt`；旧 `EchoHymn_Setup_v2.0.8.exe` 已删除
- **云端**：`main` 已推送 origin（含 tag `v2.0.9` / `android-v2.0.9-phone`）
- **v2.0.8 installer**：已被 v2.0.9 取代并删除（留档 SHA256 `BB43D2A0…`（APK） / `4DB0027E…`（Setup））
- **release 主体（2026-12-25 v2.0.8，commit `0e83938`）**：
  `release/android/echohymn_android_20261225-072930_0e83938/EchoHymn-full-v2.0.8-0e83938.apk`（**54.7 MB**）
  + 同 commit 桌面产物 `release/windows/echohymn_win_20261225-072852_0e83938/`
- **installer（Android，2026-12-25 v2.0.8）**：`installer/output/android/` —— `EchoHymn-v2.0.8.apk`（54.7 MB，
  SHA256 `BB43D2A09A00C1A9FFAD16FA5FADED1E8A731FC35023EBFC3B2119FFB23944D8`；`-SkipPacks` 复用 6 个数据包）
  + `SHA256SUMS.txt` + `BUILD-INFO.txt`；旧 `EchoHymn-v2.0.7.apk` 已删除
- **Windows installer（2026-12-25 v2.0.8，6 数据包）**：`installer/output/windows/` ——
  `EchoHymn_Setup_v2.0.8.exe`（**89.1 MB**，SHA256 `4DB0027EE7F1CFE152259BF695960B7EA763410199A377CDD69A12859DA47A81`，
  按同 commit release `echohymn_win_20261225-072852_0e83938` 重打主载荷）+ 6 个数据包 + `SHA256SUMS.txt`；
  旧 `EchoHymn_Setup_v2.0.7.exe` 已删除
- **云端**：`main` 已推送 origin（含 tag `v2.0.8` / `android-v2.0.8-phone`），见 2026-12-25 发布闭环
- **v2.0.7 installer**：已被 v2.0.8 取代并删除（留档 SHA256 `A69939A9…`（APK） / `6EF27ACA…`（Setup））
- **release 主体（2026-12-24 v2.0.7，commit `c2e1b7f`）**：
  `release/android/echohymn_android_20261224-075447_c2e1b7f/EchoHymn-full-v2.0.7-c2e1b7f.apk`（**54.7 MB**）
  + 同 commit 桌面产物 `release/windows/echohymn_win_20261224-075432_c2e1b7f/`
- **installer（Android，2026-12-24 v2.0.7）**：`installer/output/android/` —— `EchoHymn-v2.0.7.apk`（54.7 MB，
  SHA256 `A69939A9E827B3F73E50307AB1A265C44859249568AA433C350E495CC9A55C91`；`-SkipPacks` 复用 6 个数据包：
  scores `8B7C5F4B…`, piano-0-237 `FE70E028…`, piano-238-474 `F3052EDF…`, vocal-part1 `0B7B350D…`,
  vocal-part2 `3185471A…`, chords-all `B0F27259…`）+ `SHA256SUMS.txt` + `BUILD-INFO.txt`；旧 `EchoHymn-v2.0.6.apk` 已删除
- **Windows installer（2026-12-24 v2.0.7，6 数据包）**：`installer/output/windows/` ——
  `EchoHymn_Setup_v2.0.7.exe`（**89.1 MB**，SHA256 `6EF27ACA226852A8301B26CCE02BAE83D446290282CDD39A5C4FFA77C9AD2471`，
  按同 commit release `echohymn_win_20261224-075432_c2e1b7f` 重打主载荷；**含升级时落 `tjc_hymn.release.db` 的新 iss**）
  + 6 个数据包（同卷硬链接，与 Android 同字节）+ `SHA256SUMS.txt`；旧 `EchoHymn_Setup_v2.0.6.exe` 已删除
- **v2.0.6 installer**：已被 v2.0.7 取代并删除（留档 SHA256 `87B6D12F…`（APK） / `0F545795…`（Setup））
- **云端**：`main` 已推送 origin（含 tag `v2.0.7` / `android-v2.0.7-phone`），见 2026-12-24 发布闭环
- **release 主体（2026-12-23 v2.0.6，commit `925492e`）**：
  `release/android/echohymn_android_20261223-224903_925492e/EchoHymn-full-v2.0.6-925492e.apk`（**54.7 MB**）
  + 同 commit 桌面产物 `release/windows/echohymn_win_20261223-224852_925492e/`（其中 `data/tjc_hymn.db` 已含 `audio_intros`）
- **installer（Android，2026-12-23 v2.0.6）**：`installer/output/android/` —— `EchoHymn-v2.0.6.apk`（54.7 MB，
  SHA256 `87B6D12F17528A23F20B429FCFC0B806D4E83D773EEC24603FD01CC8D31D6EF6`；`-SkipPacks` 复用 6 个数据包：
  scores `8B7C5F4B…`, piano-0-237 `FE70E028…`, piano-238-474 `F3052EDF…`, vocal-part1 `0B7B350D…`,
  vocal-part2 `3185471A…`, chords-all `B0F27259…`）+ `SHA256SUMS.txt` + `BUILD-INFO.txt`；旧 `EchoHymn-v2.0.5.apk` 已删除
- **Windows installer（2026-12-23 v2.0.6，6 数据包）**：`installer/output/windows/` ——
  `EchoHymn_Setup_v2.0.6.exe`（**89.1 MB**，SHA256 `0F54579597DF8F933187C879B782CF40CF5AB7792166D8E46C7BAAC2981DB2E3`，
  按同 commit release `echohymn_win_20261223-224852_925492e` 重打主载荷）+ 6 个数据包（同卷硬链接，与 Android 同字节）
  + `SHA256SUMS.txt`；旧 `EchoHymn_Setup_v2.0.5.exe` 已删除
- **v2.0.5 installer**：已被 v2.0.6 取代并删除（留档 SHA256 `e007839a…`（APK） / `DB4E3403…`（Setup））
- **云端**：`main` 已推送 origin（含 tag `v2.0.6` / `android-v2.0.6-phone`），见 2026-12-23（六）发布闭环
- **release 主体（2026-12-23 v2.0.5，commit `095a30e`）**：
  `release/android/echohymn_android_20261223-215951_095a30e/EchoHymn-full-v2.0.5-095a30e.apk`（**54.7 MB**）
  + 同 commit 桌面产物 `release/windows/echohymn_win_20261223-215940_095a30e/`
- **installer（Android，2026-12-23 v2.0.5）**：`installer/output/android/` —— `EchoHymn-v2.0.5.apk`（54.7 MB，
  SHA256 `e007839a3e0060b1a306e8ae2c25586e167fc3bc6b006e2cac83aa66cc98ccaa`；`-SkipPacks` 复用 6 个数据包：
  scores `8B7C5F4B…`, piano-0-237 `FE70E028…`, piano-238-474 `F3052EDF…`, vocal-part1 `0B7B350D…`,
  vocal-part2 `3185471A…`, chords-all `B0F27259…`）+ `SHA256SUMS.txt` + `BUILD-INFO.txt`；旧 `EchoHymn-v2.0.0.apk` 已删除
- **Windows installer（2026-12-23 v2.0.5，6 数据包）**：`installer/output/windows/` ——
  `EchoHymn_Setup_v2.0.5.exe`（**89.1 MB**，SHA256 `DB4E340393E671BEA557D01FEC168F4A596DA9A9848D7869C5DE0CE069159CFB`，
  按同 commit release `echohymn_win_20261223-215940_095a30e` 重打主载荷）+ 6 个数据包（同卷硬链接，与 Android 同字节）
  + `SHA256SUMS.txt`；旧 `EchoHymn_Setup_v2.0.0.exe` 已删除
- **v2.0.0 installer**：已被 v2.0.5 取代并删除（留档 SHA256 `687291fa…`（APK） / `fc7ece86…`（Setup））
- **云端**：`main` 已推送 origin（含 tag `v2.0.5` / `android-v2.0.5-phone`），见 2026-12-23（五）发布闭环
- **release 主体（2026-12-22 v2.0.0，commit `8b0e3fa`）**：
  `release/android/echohymn_android_20261222-214531_8b0e3fa/EchoHymn-full-v2.0.0-8b0e3fa.apk`（**54.7 MB**）
  + 同 commit 桌面产物 `release/windows/echohymn_win_20261222-214521_8b0e3fa/`
- **installer（Android，2026-12-22 v2.0.0）**：`installer/output/android/` —— `EchoHymn-v2.0.0.apk`
  （SHA256 `687291faa98c2922d990ee102a04d2e4298133c069688f2aca15c342b27aff7e`）+ 6 个数据包（按新目录名重出；
  scores `8B7C5F4B…`, piano-0-237 `FE70E028…`, piano-238-474 `F3052EDF…`, vocal-part1 `0B7B350D…`,
  vocal-part2 `3185471A…`, chords-all `B0F27259…`）+ `SHA256SUMS.txt` + `BUILD-INFO.txt`；旧 `EchoHymn-v1.9.23.apk` 已删除
- **Windows installer（2026-12-22 v2.0.0，6 数据包）**：`installer/output/windows/` ——
  `EchoHymn_Setup_v2.0.0.exe`（**89.1 MB**，SHA256 `fc7ece86e715b8baef3ab2423d94c990c5fa5d2b446bff8bfd8c40f62934510d`）
  + 6 个数据包（与 Android 同字节）+ `SHA256SUMS.txt`；旧 `EchoHymn_Setup_v1.9.23.exe` 已删除
- **v1.9.23 installer**：已被 v2.0.0 取代并删除（留档 SHA256 `ab48b8fc…` / `ee1e2e4c…`）
- **版本历史（v1.9.23）**：`pubspec 1.9.23+24`（2026-12-21 封板）；tag **`v1.9.23`** + **`android-v1.9.23-phone`**（指向 `9f297e5`——
  和弦两页上下拼成一张 + 去翻页）；上一版 1.9.22+23（tag `v1.9.22` → `cd2dd90`，其「2 页翻页」口径已作废）
- **release 主体（2026-12-21 v1.9.23，commit `9f297e5`）**：
  `release/android/echohymn_android_20261222-205809_9f297e5/EchoHymn-full-v1.9.23-9f297e5.apk`（**54.7 MB**）
  + 同 commit 桌面产物 `release/windows/echohymn_win_20261222-205800_9f297e5/`
- **release 主体（2026-12-21 v1.9.22，commit `cd2dd90`）**：
  `release/android/echohymn_android_20261221-231904_cd2dd90/EchoHymn-full-v1.9.22-cd2dd90.apk`（**54.4 MB**）
  + 同 commit 桌面产物 `release/windows/echohymn_win_20261221-231852_cd2dd90/`
- **installer（Android，2026-12-21 v1.9.22）**：**已被 v1.9.23 取代并删除**（`EchoHymn-v1.9.22.apk` 已删；
  其「2 页翻页」口径作废；版本记录仅留档）
- **Windows installer（2026-12-21 v1.9.22，6 数据包）**：**已被 v1.9.23 取代并删除**
  （`EchoHymn_Setup_v1.9.22.exe` 已删；留档 SHA256 `14346FCA…6A076`）
- **版本历史**：`pubspec 1.9.21+22`（2026-12-21，未打 tag）；1.9.20+21（2026-12-12 封板）；tag **`v1.9.20`** +
  **`android-v1.9.20-phone`**（指向 `04a5895`——素材自检按「数据包 kind」归类（不再虚报钢琴缺 1 / 人声缺 9）+
  结果四行格式；含 v1.9.19 全部内容）
- **release 主体（2026-12-21 v1.9.21，commit `b70d933`）**：
  `release/android/echohymn_android_20261221-221617_b70d933/EchoHymn-full-v1.9.21-b70d933.apk`（**54.4 MB**）
  + 同 commit 桌面产物 `release/windows/echohymn_win_20261221-221605_b70d933/`；**installer 未重出**（等打 tag
  `v1.9.21` / `android-v1.9.21-phone` 后跑 `tools/build_installer.ps1` 与 `tools/build_android_installer.ps1`）
- **release 主体（2026-12-12 v1.9.20）**：`release/android/echohymn_android_20261212-221518_04a5895/EchoHymn-full-v1.9.20-04a5895.apk`
  —— **54.3 MB**（程序 + 数据库，无素材）；同一 commit 的桌面产物
  `release/windows/echohymn_win_20261212-221505_04a5895/`（含 `data/Hymn_Downloads`）
- **installer（Android，2026-12-12 v1.9.20）**：`installer/output/android/` —— `EchoHymn-v1.9.20.apk`（**54.3 MB**，取自 `04a5895`，
  SHA256 `281a6a217812af89bf16f84dd638abf4747146d9f79f2843bfd712c18bc2ad89`；release 签名 `CN=EchoHymn`；
  ABI arm64-v8a / armeabi-v7a / x86_64）+ **5 个数据包**（`-SkipPacks` 复用，素材未变）+ `SHA256SUMS.txt` + `BUILD-INFO.txt`；
  旧 `EchoHymn-v1.9.19.apk` 已按流程删除
- **Windows installer（2026-12-12 v1.9.20，多数据包）**：`installer/output/windows/` —— `EchoHymn_Setup_v1.9.20.exe`（**68.7 MB**，
  SHA256 `48C8C45AD78F2BC1A23C9C107AFAEBD44FE4CF1BC020394D61BF898DBDA4F5B3`，按 `04a5895` 的 release 重打）+ 5 个数据包 zip
  （同卷硬链接，字节与 Android 侧一致：`scores-all` `16814D39…` / `piano-0-237` `EFD00F8B…` / `piano-238-474` `DB03557E…` /
  `vocal-part1` `52D11889…` / `vocal-part2` `BA790D04…`）+ 单个 `SHA256SUMS.txt`；主载荷 75 条目、无 `Hymn_Downloads`、**不加密**；
  旧 `EchoHymn_Setup_v1.9.19.exe` 已删除；`verify_installer.ps1` 在 v1.9.19 已跑 **PASS**（安装→解压 2070→运行中静默卸载零残留）
  —— 本次仅改自检归类与文案，installer 逻辑未变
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
- **piano 轮新增缺陷（已全部收口）**：**NG-3**（`maybePop` 撞 `PopScope`）/ **NG-4**（249 替代音源被类别规则丢弃）/
  **NG-5**（旋屏进度归零）/ **NG-6**（设置页假开关 + 陈旧文案）→ **✅ 2026-12-01 全部已修并复测**（A 组工单 1~3 + B 组工单 4）；
  **NG-7**（冷启动五线谱 ANR）仍未定性；**NG-8**（audio_service 初始化失败）为 B 组新发现
- **K04/K05/A03/O08 → 已定性并修复（2026-12-01）**：改用 `--dart-define=AUDIO_VARIANT=full` 的 x64 包后
  `kHasAudio=true`（权限框可授予），但暴露 **NG-8**：`audio_service` 初始化抛 `PlatformException`
  （Activity 未继承 `AudioServiceActivity`）→ **同日已修**（`MainActivity` 改基类）并复测：
  `媒体会话初始化完成/已就绪`、`dumpsys media_session=PLAYING(3)/active=true`、通知卡片
  （`NotificationRecord` + `FOREGROUND_SERVICE`）、`A03` **OK**、`K04` **OK**；`K05` 焦点=GAIN（跨应用抢占未构造）；
  `O08` **息屏 32 分钟 soak → OK**（第 15 首连续播放；NG-9 已于 2026-12-03 修复：切歌不再 `stopForeground`）
- **lite 仍有 media session（2026-11-29 发现，2026-12-01 A03 已能判定）**：`dumpsys media_session` 见
  `com.echohymn.app.lite/media-session/N` + `MediaButtonReceiver`，`state=NONE(0)`、无通知；
  `Case_A03` 已增补 `dumpsys` 断言 → lite 形态脚本判定 **NG「lite 不应存在媒体会话」**（NG-2 现态，可复现）
- **H02/H03 中文输入已打通（2026-11-28）**：自建**测试用**无界面 IME `com.echohymn.adbime/.TestIme`
  （`am broadcast -a ADB_INPUT_B64` → `commitText`；**源码 `tools/test_ime/` + 一键 `tools/build_test_ime.ps1`**，
  步骤见 `TRIAL_GUIDE.md` §六）；ADBKeyboard 2.0 因缺 `RECEIVER_EXPORTED` 在 API 36 收不到广播（已卸载）；
  实测 `恩典` → 50 条、`平安` → 83 条
- **修复轮 A 组完成（2026-12-01，工单 1~3）**：**NG-4** 导入白名单对齐（`packAllowed` 收 `249_人聲版` + vocal 9 首`鋼琴版`）
  · **NG-3** 进度框 `Navigator.pop` · **NG-5** 播放条 `initialData` + `AudioService` 进度缓存（换歌 `_resetProgress` 清零）。
  验证：`flutter analyze` 0 / `flutter test` 83/83 全绿；lite x64 重建（77 s）→ 4 包重导 **1422** 文件、
  `piano-238-474` **导入 237 / 丢弃 0**、自检 **1422/1422/0/0**、249 播放（`替代音频…人聲版`）、旋屏 1:39/2:17 保持、
  换歌归零、`FATAL EXCEPTION` 0。报告 §六 各条已加「✅ 修复 + 复测」；用例回填 K07/O07/J01/J02/J03/J05/J08/I04。
  **设备当前 = piano 素材（未复原 lite，供 B 组复用）**
- **修复轮 B 组完成（2026-12-01，工单 4~6）**：**NG-6** 设置页去掉两个假 `Switch`（`_autoRow` 只读行，文案改实态
  `播放时自动启用（前台服务 + 通知卡片）` / `播放时自动常亮`；实机 `Switch` 节点 0 个、无「试用版暂未开启」）·
  **工单 5** 脚本增强（`Get-Ui` dump 前 `rm -f` + 失败不 pull → 抛 `UI_TREE_UNREADABLE` 由主循环记 N/A；
  `-CaseFile` 兼容 `| **L02** |`；`piano/vocal/full` 的 `NotApplicable` 表；`-Round piano` 的 **J01/J04/J05/J07/L02
  落成真实用例**；`A03` 增补 `dumpsys media_session`/通知/权限断言；`F01/F03/C02/A02` 按形态与真实节点修正口径）·
  **工单 6** `AUDIO_VARIANT=full` x64 包复测 → 发现 **NG-8（P1）**（`MainActivity : FlutterActivity()` 未继承
  `AudioServiceActivity` → `audio_service` 抛 `PlatformException`，通知链整体不可用；K04/K05/O08 阻塞）。
  验证：`flutter analyze` 0 / `flutter test` 83/83；`-Cases A02,C02,C06,F01,F03,O07`（piano 形态 + 播放中）
  → **OK 6 / NG 0 / N/A 0**；`-Round piano` → L02/J07/J04/J05 **OK**、`J01 -ImportZip piano-0-237.zip`
  → **OK（导入 237 / 丢弃 0 / 失败 0，25 s）**；lite 形态 `A03` → NG「有会话 state=NONE」（NG-2 可复现）；
  full 形态 `A03` → NG（NG-8）。报告 `reports/PIANO_UI_TEST_REPORT_2026-11-29.md` §六·续（+ 三份 `…_2026-12-01_*.md`）
- **vocal 轮（2026-12-03，**本轮完成**）**：`AUDIO_VARIANT=full` x64 包 → 通道 A 导入 4 包（`vocal-0-237` 237 / `vocal-238-474` 241 /
  `scores-0-237` 474 / `scores-238-474` 474，**丢弃 0 · 失败 0**）→ `files/Hymn_Downloads` **1426 文件**，
  自检 **1426/1426/0/0**；冷启动 `钢琴=false / 人声=true / 扫描图=true → vocal`；
  脚本 41 条 **OK 40 / NG 1（A04）** + `J01` 4/4 OK；手工 41 条 **OK 35 / 部分 2（K05、F08）/ N/A 2（E05a、M03）/ 未执行 2（C07、L05）**；
  **O08 息屏 32 min soak → 连续播到第 396 首**（14 次切歌，`lastStartId=17`、1 active track、FGS 异常 0）；
  **G06/G07 `👥`**：**vocal 形态不显示 `👥`**（版本切换为 full 专属；389 的 DB 5 版也不显示 —— NG-12 修正后复测）、
  **K07 替代 11 首全部出声**（`PLAYING` + `1 active track`）、`K04` 通知卡片、`M04` 记忆与不续播、`E02/E03/E05b` 扫描图；报告 `hymn_app/test/android/reports/VOCAL_UI_TEST_REPORT_2026-12-03.md`
  （+ 分批自动段/`J01` 段），用例「实际结果」列已回填
- **NG-11 已修（2026-12-03）**：`defaultAudioVersionFor()` 唯一口径 + `home_screen` 复用 + `loadHymn` 解析实际版本（`flutter analyze` 0 / `flutter test` **87/87**）；
  **NG-12 已修（2026-12-04）**：vocal 打包白名单精确到 `四部合唱版`（重建两个 vocal 包 237/237 条）+ `👥` 按 `kFullAudioVariant` 门控；
  **NG-10 已撤回**：单音频版设计上无版本切换，手册不写 👥 正确（`Case_A04` 改反向断言 → **A04 OK**）
- **脚本增强（2026-12-03，测试资产，未放宽断言）**：标题正则接受文档化后缀「（替代音频）」；`J07` 按 `-Round` 判形态；
  `A04` 章节数按形态取精确值（lite 9 / 音频 10）+ vocal 判「手册含 👥」；`A05/B05/F07/M01` 音频形态**断言前先暂停**；
  `J04` 日志扫 40000 行；`Get-Ui` 非播放态退避重试（播放中仍记 N/A）；`-Round vocal` 补 `J01/J04/J05`；
  用例清单 13 组区间行展开为逐条行（解析 47 → 91，期望未改）
- **full 轮（2026-12-05，**本轮完成**）**：`AUDIO_VARIANT=full` x64 包（**55.6 MB**）→ 通道 A 导入 **6 包**（`导入 237×6 / 丢弃 0 / 失败 0`）
  → `files/Hymn_Downloads` **1886**（= 938 音频 + 948 扫描图；6 包条目 1896 − 10 同名）；冷启动
  `抽样 10 首：钢琴=true / 人声=true / 扫描图=true → full`；脚本主批 41 条 **OK 43 / NG 1（J05）**（1811 s）+ `L03/J07` OK
  - H/I 补跑；手工 22 条 **OK 21 / N/A 1（K05）** → 报告 `hymn_app/test/android/reports/FULL_UI_TEST_REPORT_2026-12-05.md`
  （含 `…_auto.md` / 6 份 `…_J01_*.md` / `…_J05_recheck.md` / `…_HI_retest.md` / `…_I_retest.md`）；
  关键结论：**411dp 双按钮 / 320dp 合并按钮循环、版本偏好传播（C07）、切版本后通知元数据更新（K14）、
  `👥` 全程不出现、全程无「（替代音频）」、K04 通知链（PLAYING+FOREGROUND_SERVICE+渠道）、O08 息屏 soak** 全部通过。
  **新 NG-13［P2］**：素材自检按「导入记录条目」计数 1896 ≠ 实体 1886（缺失 0 / 损坏 0 通过）→ **不修（2026-12-06 用户决定：保持现状）**
- **脚本 / 用例校准（2026-12-05，测试资产，未放宽断言）**：新增 `Case_L03`（full 总览：双按钮 + 播放条完整 + 无曲谱 +
  能力检测 + 标题无替代 + 无 `👥`）；`-Round full` 编排 → `L03,J07,J01,J04,J05`；`Case_J07` 增 full 分支；`Case_H04` 增音频形态分支；
  `Case_I01~I07` 与主循环增「断言前暂停（媒体键）」；`Case_I05` 章节数按形态取；`Case_J05` 超时 90 s → 600 s；
  `Case_J01` 增量加已知同名白名单（vocal-0-237=3 / vocal-238-474=7）；full 用例 12 组区间行展开（解析 91 条）
- **左栏「恢复锚点」回归已修（2026-12-06，Windows + Android 共用代码）**：默认歌单二级目录播放后切到
  「诗歌列表」再切回，**不再自动进入当前播放的二级目录** → 根因 = `HomeScreen._anchor` 只在 `_init()`
  用启动快照构造一次、从不随播放来源刷新（切 Tab 时面板 State 被重建 → 用陈旧锚点 `restoreSaved`）。
  修法：`_buildAnchor()/_refreshAnchor()`（值无变化保持同实例）+ 搜索页播放清空歌单来源 +
  纯函数 `resolveRestoreIndex()`（当前播放曲优先）用于默认歌单 / 个人歌单 `restoreSaved`；
  验证 `flutter analyze` 0 / `flutter test` **95/95**（新增 `test/restore_anchor_test.dart` 4 条）。
  另：`playHymn` 播放前校验本地文件 → 缺素材提示「音频加载失败：音频源文件不存在」（原先只抛平台异常原文）。
  **Windows 实机待用户复核**（「默认歌单二级目录播放 → 切诗歌列表 → 切回」）
- **发布口径确认（2026-12-06）**：Android **只有一个发布 APK**（`publish_android.ps1` 默认 `-Variants @('full')`，
  APK 无素材 54.2 MB / installer 内 56.7 MB），形态由运行时抽样**前十首**决定 lite/piano/vocal/full；
  Gradle 的 4 个 flavor 仅用于测试自建包（`.piano/.vocal/.lite` 后缀可共存）。
  注意：发布包按 `full` 构建 → lite 形态仍有空媒体会话（口径 2026-12-01 已放宽）；
  只给前十首以外的曲目导音频仍判 lite（无播放条）
- **播放条布局调整（2026-12-06，Windows 实机截图已验）**：Windows 全屏 +「大号」字号下，歌词/曲谱区右上角的
  「自动/手动」浮层与下方小节条遮挡内容 → **「自动/手动」移入播放条最右侧**，多版本人声 `👥` 移到它**左侧**
  （右簇固定宽 48+4+66，左侧加等宽镜像占位 → 播放按钮组仍严格居中）；Android 同一套代码同步（手机横屏紧凑行
  `⏮▶⏭👥自动`；lite 无播放条 → 放 28dp 浏览条右端）。歌词页右上角只剩 Android 字号 A−/A+。
  验证：`flutter analyze` 0 / `flutter test` **95/95** + 自建 release 实机截图
  （`_shots/windows/playbar_new_2026-12-06.png` / `playbar_lyrics_2026-12-06.png`）。
  **遗留**：小节切换条（第 N/M 节）仍是内容区底部浮层，大字号仍可能压最后一行 → 建议下一步同样迁入播放条
- **翻页条移入顶部工具行（2026-12-06，方案 B，用户选择）**：小节切换条原为内容区底部 overlay（曲谱无预留 → 大字号压最后一行）→
  改为内容区**顶部独立工具行 38dp**：左「‹ 第 N/M 节 ›」（多页才出现）+ 右 Android 字号 A−/A+（单页也显示）；
  歌词页 `padBottom` 统一 24、`navReserve` 分叉删除；`JianpuGridView` 拿到的 `maxHeight` 自动变小 → 字号自适应，零遮挡。
  验证：`flutter analyze` 0 / `flutter test` 95/95 + 自建 release 实机截图（曲谱 / 歌词两种模式，
  `_shots/windows/toolbar_score_2026-12-06.png` / `toolbar_lyrics_2026-12-06.png`）。
  **测试脚本已跟随口径**：`android_ui_action_test.ps1` 的 `Case_F03`（翻页条 vs 歌词块判据改为「不重叠」）、
  `Get-LyricAreaMetrics`（歌词区上下边界改由「翻页条下沿 / 播放条上沿」决定）、`Get-LyricNodes` 下边界 0.84→0.90
- **曲谱字号上调（2026-12-06，Windows 曲谱口径）**：桌面 `lyricFontEm 0.54 → 0.78`、`noteFontEm 0.50 → 0.60`；新增
  ①「按列距放大歌词」（桌面 cap 2.2em / 移动 2.6em）、②「**条件折行**」——`fitByFontSize` 对桌面启用（10sp 起搜、**严格一屏**、
  槽宽 ≤72），但**只在折行能让槽宽大于「整行最密块」基线时才采用**（高度紧张的长诗不折 → 避免「3 行变 6 行抵消」），
  折行切片按整小节对齐并做**尾巴均衡**。移动端参数不变（仅共享均衡切片）。
  验证：`flutter analyze` 0 / `flutter test` **97/97**（新增 2 条：折行均衡、条件折行门槛）+ golden 4 条重录 +
  实机截图 `_shots/windows/fix3_score_big_lyric_2026-12-06.png`（第 1 首曲谱：歌词 +44%，4 块仍单行不折）
- **下一步（新会话建议）**：① 真机补验 `K05` 跨应用焦点抢占 + `NG-7` 冷启动五线谱 ANR；② `C08` 歌单队列 / `M04` 播放中杀进程 /
  `J03` 非法命名包 / `J06` 截断文件 / `I07`；③ ~~观察 1（特大字号使 411dp 版本栏降级为合并按钮）~~（2026-12-23 已收口：合并分支移除，恒双按钮）；
  **NG-13 已于 2026-12-06 决定不修**（自检计数按导入记录条目，属文案口径，不影响完整性结论）
- 其他待办：真机补验 `K05` 跨应用抢占 / `NG-7` 冷启动五线谱 / 「旧钢琴安装切人声」标题标记；Windows 实机复核 `👥`（数据齐全应原样）

- **设备当前 = lite 已复原（2026-12-21 七项修复自测收尾）**：模拟器 `echohymn_phone36` 上重新装回本次自建的
  lite x64 包（`hymn_app\build\app\outputs\apk\lite\release\app-lite-release.apk`，55.77 MB）**全新安装**
  （先 `adb uninstall` 再 install → 个人歌单为空、测试数据已清）；`db_version.txt=1`、`state.json` 为首次启动态
- **设备当前 = lite 已复原（2026-12-05 full 轮收尾）**：已删 `files/Hymn_Downloads` / `files/pack_manifests`（并清掉强杀残留的
  `state.json.*.tmp`）→ 冷启动 `抽样 10 首：钢琴=false / 人声=false / 扫描图=false → lite`；重装 `AUDIO_VARIANT=lite` x64 包（55.6 MB）；
  `POST_NOTIFICATIONS` 已撤销；`/sdcard/Download` 6 个 zip 保留
  `/sdcard/Download` = 6 个 zip（piano×2 / scores×2 / vocal×2）；收尾后已复原 lite（见下条）
- **历史 UI 轮次**：2026-11-23 lite → OK 43 / NG 6 / N/A 3（`UI_TEST_REPORT_2026-11-23.md`）；
  2026-11-26 复测 R01~R07 全 OK / 抽查 8/8 / soak 3 种子通过（`UI_RETEST_REPORT_2026-11-26.md`）；
  2026-11-28 高风险子集 7/7 OK（`UI_RETEST_RUN_2026-11-28_highrisk.md`）

## 架构定稿（2026-11）

| 项 | 定稿 |
| --- | --- |
| 素材分发 | **主体 APK（无素材）+ installer 数据包**：扫描图 / 人声 / 钢琴，各拆 `0-237` 与 `238-474`（每包 <2 GB） |
| UI 形态 | **运行时能力检测**（首启按前十首）→ full / piano / vocal / lite；不再用 Gradle flavor 区分 UI |
| 导入入口 | **仅设置「数据导入」单一入口**（2026-12-06；首启无独立引导页）；SAF 选 zip → Kotlin 流式解压，**类别按清单 `kind` 自动识别** |
| 导入规则 | 只接受 `Hymn_Downloads/<目录>/<编号>_<类型>.<ext>` 且类别匹配；规则外**丢弃不落盘**；同名**覆盖**；目录**自动创建** |
| 完整性 | zip 首条目 `ECHOHYMN-MANIFEST.json`（逐文件 sha256）→ 导入时逐文件校验；设置「素材自检」全量核对（**按 path 去重**）+ **按类型分列**（扫描图 948 / 钢琴 474 / 人声 474） |
| full 音频口径 | **鋼琴版 + 人聲版**（合唱类不打包；仅 `3`/`389` 四部合唱版作人声版替代音源） |
| 缺口互补音源 | piano **0 首**（2026-12-27 起 `249` 已补原版 `鋼琴版`）；vocal **8 首**（`389` → 四部合唱版、**7 首** → 鋼琴版）。**2026-12-26/27 起 `103`/`107`/`3` 已补入原版 `人聲版`**（`tools/wechat_album_fetch.py` + DB 登记），不再走互补。**2026-12-06 起为有限枚举表（`lib/models/audio_complement.dart`），按所选类型呈现** —— 按钮/记忆/通知保持「人聲版 / 鋼琴版」，**不标「（替代音频）」、切歌不改变类型**；仅表内未命中的缺失才走 `substitutionOrder` 真替代 |
| lite | **基础读谱形态**：无播放条、不请求通知权限、无播放通知（**允许插件空/就绪媒体会话 `state=NONE`**，2026-12-01 口径放宽）；底部为 **28dp 浏览条**（上一首 / 当前诗歌 / 下一首）。**导入什么素材就开放什么能力**（鋼琴→piano / 人聲→vocal / 两者→full） |
| 歌词页（2026-11-18 / 2026-12-06） | 移动端**不显示诗歌名称**；字号按**折行后高度**填满；**顶部工具行右端** `A− / A+` 字号缩放（**6 档** 80/100/125/150/175/200%，`state.json.lyricScale`，端点置灰）；翻页条紧凑（32dp）；**谱面（简谱/五线谱）无 ＋/－ 按钮**，只用手势（双指捏合 / 单指拖动 / 双击复位） |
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
| ~~**P1 · NG-11 vocal 形态默认音频版本硬编码 `鋼琴版`**（2026-12-03 新）~~ | 首启/清空状态后 `audioVersion=鋼琴版` → **全库 474 首标题都标「（替代音频）」**，A05/M04/M05 的「默认/记忆版本」语义与定稿冲突 | **✅ 已修 2026-12-03（同会话，用户批准）**：① `app_feature.dart` 新增唯一口径 `defaultAudioVersionFor()` / `kDefaultAudioVersion`（vocal→`人聲版`），`AudioService._variantDefaultVersion()` 改为委托；② `home_screen.dart:215` 改用 `kDefaultAudioVersion`（原硬编码）；③ **第二处根因** `audio_service.loadHymn` 新增 `_resolveActualVersion()`（原来 `version != null` 就把请求版本当实际版本 → 真替代曲目反而不标后缀）。证据：单测 4 条 + `flutter analyze` 0 + `flutter test` **87/87**；设备复测：空版本→`人聲版`、第 1 首无后缀、第 3/389 首有后缀、陈旧偏好（鋼琴版）解析为人聲版、M04/M05 OK、脚本子集 18 条 **OK 17 / NG 1（A04=NG-10）**；报告 §六 |
| ~~**P2 · NG-10 手册「音频」节缺「👥 多人声版本」说明**（2026-12-03 新）~~ | ~~vocal 用户不知道多版本曲目可切声部~~ | **❌ 撤回（2026-12-04，用户澄清设计口径）**：`ANDROID_PLAN §1.4`「单音频版整行版本行移除、`👥` 消失」→ 人声版**只使用一种音频数据**，手册不写 👥 **正确**；原断言方向错误（用例文件把 full 特性写进 vocal 口径）。`Case_A04` 已改反向断言，复测 **A04 OK** |
| **P2 · NG-12 vocal 出现设计外的 `👥` + 数据包多打 4 个分部合唱**（2026-12-04 新） | 单音频版出现版本切换入口；`vocal-238-474` 多 4.2 MB | **✅ 已修 2026-12-04/05**：① `tools/build_android_media_packs.py` vocal 合唱白名单精确到 `四部合唱版`（原 `'合唱' in version`）+ 新增 `--kind`；重建两个 vocal 包（237/237 条）并同步 `SHA256SUMS.txt`；② `hymn_display.dart` 两处 `👥` 门控改 `kFullAudioVariant && voices.length > 1`；③ **2026-12-05 方案 A**：`AudioService.playableVersions()`（DB 版本表 ∩ 文件存在，与 `playHymn` 同判据）+ `filterPlayableVersions()` 纯函数（单测 4 条），UI 的 `voiceVersions`/`_cycleAudioVersion` 改用可播列表 → **Android full 的 `👥` 空壳也消失**（Windows 1123 条版本全部有文件 → no-op）。复测：vocal 389 **无 👥**、full 389 **有双按钮无 👥**、`A04` OK、`flutter test` **91/91** |
| **P2 · NG-13 素材自检计数按「导入记录条目」（2026-12-05 新）** | 叠加导入同名文件时「已校验 / 正常」数（1896）大于实体文件数（1886），用户可见计数不实；完整性结论（缺失 0 / 损坏 0）正确 | **❌ 不修（2026-12-06 用户决定）**：按现状接受（自检按导入记录条目计数，属文案/口径，不影响「缺失 0 / 损坏 0」结论）；证据 `reports/FULL_UI_TEST_REPORT_2026-12-05.md` §六 NG-13 + `_shots/android/J05.png`。日后如需改：自检按 `path` 去重 或 文案改「已校验 N 条导入记录」 |
| **piano / vocal / full 三轮**（形态专项用例） | 有音频形态的播放/通知/替代/版本切换回归 | **piano ✅ 2026-11-29**（可判定 72 条 → OK 65 / NG 2 → A 组修 K07/O07）+ **B 组 2026-12-01**（`-Round piano` J01/J04/J05/J07/L02 全 OK）；**vocal ✅ 2026-12-03**（脚本 41 条 **OK 40 / NG 1（A04→NG-10）** + `J01`×4 OK + 手工 39 OK；新增 NG-11/NG-10）；**✅ full 2026-12-05**（脚本 **OK 45 / NG 1（NG-13 计数口径）** + 手工 22 条 **OK 21 / N/A 1（K05）**；1886 文件、双按钮/合并按钮、版本偏好、通知链、`👥` 不出现、无替代标记、O08 soak 全部通过） |

| ~~**P0 · 应用内导入钢琴包必崩（Android 16）**~~ | 素材导不进去 → 形态轮 J 组全部阻塞 | **✅ 已修 2026-11-29**：根因 = `MainActivity.kt` 的 `Thread { importZip(...) }` 在后台线程直接 `MethodChannel.invokeMethod`（`processed % 50` 处）→ 新增 `postToFlutter{}`（主线程 Handler）覆盖 5 处通道回调；验证：导入 `piano-0-237` → **导入 237 / 丢弃 0 / 失败 0**（49 s，无崩溃），形态达 `→ piano`；证据 `reports/PIANO_UI_TEST_REPORT_2026-11-29.md` §五 |
| ~~**P1 · lite 形态仍有 media session（与定稿口径冲突）**~~ | lite「无媒体会话」不成立；`A03` 只查应用日志 → 漏检 | **✅ 口径放宽（2026-12-01，用户定稿）**：lite 的「无播放功能」= **界面无播放条 / 不请求通知权限 / 无播放通知**；插件 `AudioService` 被拉起产生的空会话（`state=NONE`、无通知、不可控）**不计缺陷**。`Case_A03` 判据已改为「会话非 PLAYING + 无通知 + 未请求权限 + 界面无播放条」→ lite 形态实测 **OK**（`reports/LITE_A03_2026-12-03.md`）；`ANDROID_PLAN` §1.4 与架构定稿同步更新 |
| ~~**P1 · NG-3 导入完成后进度框不关闭**（2026-11-29）~~ | 导入收尾交互阻断：必须强杀应用 | **✅ 已修 2026-12-01**：`_PackProgressDialogState` 用 `Navigator.pop(result)` 替代 `maybePop`（`PopScope(canPop:false)` 挡不住 `pop`）；证据：连做 4 次导入（474/474/237/237）每次自动弹栈 + SnackBar「导入完成 N 个」，无需强杀（日志 12:53:54 / 13:04:16 / 13:12:11 / 13:27:36） |
| ~~**P1 · NG-4 第 249 首（piano 替代音源）无音频**（2026-11-29）~~ | piano 唯一替代曲目永不可播（K07） | **✅ 已修 2026-12-01**：`MainActivity.packAllowed()` 类别白名单对齐打包白名单（piano 收 `249_人聲版`；vocal 收 9 首`鋼琴版`，`Regex("^([0-9]+(_b)?)_")` 保 `274_b`）；证据：`piano-238-474` → **导入 237 / 丢弃 0**、文件数 **1422**、自检 **1422/1422/0/0**、249 播放成功（`替代音频…人聲版`，无 ENOENT）、`FATAL EXCEPTION` 0 |
| ~~**P2 · NG-5 旋屏后播放条进度/总时长归零**（2026-11-29）~~ | 用户看到 0:00/0:00 | **✅ 已修 2026-12-01**：`AudioService` 曝 `currentPosition/currentDuration` + `hymn_display` 两个 `StreamBuilder` 加 `initialData`；换歌/失败由 `_resetProgress()` 缓存与流一起清零；证据：竖 1:39/2:17 → 横 → 竖**保持**，续播衔接 1:43，换歌归零 0:01/1:26 |
| ~~**P2 · NG-6 设置页播放开关置灰 + 陈旧文案**（2026-11-29）~~ | piano 形态下「后台播放 / 媒体通知」「屏幕常亮」显示「试用版暂未开启（计划 M4 系统集成）」，误导用户 | **✅ 已修 2026-12-01（方案 A）**：`settings_page.dart` 的 `_switchTile` → `_autoRow` 只读行（无 Switch），文案改实态「播放时自动启用（前台服务 + 通知卡片）」/「播放时自动常亮」；证据：piano 形态设置页语义树该分组 **Switch 节点 0 个**、全文无「试用版暂未开启」，截图 `_shots/android/fix2026-12-01/fix02_settings_playback_rows.png`；`flutter analyze` 0 / `flutter test` 83/83 |
| **P1 · NG-7 冷启动直接进「五线谱」时模拟器 ANR**（2026-11-29，待定性） | 冷启动 25 s 无响应、弹「无响应」 | **未定性/未修**：`anr_2026-11-29.txt` 主线程阻塞在 `FlutterJNI.nativeSurfaceCreated`（等光栅线程）；同会话改歌词模式后未复现 → 判为模拟器软件 GPU + 2048px 谱面解码；真机需复核，**形态轮建议冷启动固定 lyrics 模式** |
| ~~**P1 · NG-9 息屏后台约 6 分钟后播放被系统静音**（2026-12-01 新）~~ | 息屏「不断音」不成立（O08）；UI 仍显示播放中、进度冻结 0:00 | **✅ 已修 2026-12-03（方案 A′）**：根因 = `androidStopForegroundOnPause: true` 使切歌瞬时 PAUSED 触发 `stopForeground` → 新曲 `PLAYING` 时 `startForegroundService` 在后台被拒（`Background started FGS: Disallowed` / `ForegroundServiceStartNotAllowedException`）→ 焦点被 `AudioHardening` 拦。改 `main.dart`：`androidNotificationOngoing:false` + `androidStopForegroundOnPause:false`（插件断言要求同置）。证据：5 分钟闸门（3 次切歌）+ **32 分钟息屏 soak → 第 15 首**，全程 `isForeground=true`/`lastStartId=15`/通知带 `FOREGROUND_SERVICE`/1 active track/焦点 GAIN/PID 未变、FGS 异常与 FATAL 各 0；`O08` 转 **OK**（报告 §六·续） |
| ~~**P1 · NG-8 `audio_service` 初始化失败（通知链整体不可用）**（2026-12-01 新）~~ | K04 通知卡片/锁屏控制、K05 音频焦点、O08 息屏 30 分钟全不成立；A03 音频形态 NG | **✅ 已修 2026-12-01（用户批准，同会话）**：`MainActivity.kt` 基类 `FlutterActivity` → `com.ryanheise.audioservice.AudioServiceActivity`（插件官方要求，只覆写 `provideFlutterEngine` 共享引擎；manifest 无需改）。证据：修复后启动 `媒体会话初始化完成` + `媒体会话已就绪`（无 `PlatformException`）、权限 `granted=true`、`A03` **OK**、`dumpsys media_session=PLAYING(3)/active=true`、`dumpsys notification` 见 `channel=com.echohymn.app.playback` + `FOREGROUND_SERVICE` 的 `NotificationRecord`、`K04` **OK**；`K05` 焦点=GAIN（跨应用抢占待真机补验）；`O08` → 见 NG-9 |
| ~~**H（搜索页 6 条）+ I（设置页 7 条）未覆盖**~~ | lite 覆盖缺口 | **✅ 已补并全量通过（2026-11-28）**：`Case_H*/Case_I*` 已实现且**并入 `-Round lite`**（全量 65 条）→ **OK 62 / NG 0 / N/A 3**（`reports/UI_TEST_REPORT_2026-11-28_full65.md`）；H02/H03 中文输入走测试用 IME（`TRIAL_GUIDE.md` §六） |
| ~~**P2 · 「关于」页版本号 / 形态文案陈旧（I06）**~~ | 用户可见版本信息不实（v1.8.5 vs 1.9.12），且看不到当前形态 | **✅ 已修 2026-11-28（方案 A）**：`tools/gen_app_version.ps1`（pubspec 单源 → `lib/generated/app_version.dart`）+ 关于页显示版本与 `形态：读谱版（lite）`；证据：I06 **OK**（全量轮）、`flutter analyze` 0 / `flutter test` 83/83 |
| 横屏 + 特大字号需纵向滚动；320dp 顶栏需横向滑动 | 观感 | 可接受 |
| 极短歌词（1~2 行）放大到 96sp 上限后仍有少量留白 | 观感 | 待你定（可放宽上限） |
| 桌面 Windows 实机不退化验证（v1.9.12） | 桌面对齐 | 你抽空开一次 exe |

## 环境变更（换机 / 清缓存时需复原）

| 项 | 值 |
| --- | --- |
| `PUB_CACHE` | `E:\EchoHymn\external\pub-cache`（仓库内缓存，2026-12-27 由 `E:\pub-cache` 迁入；中文路径会导致 `:jni` CMake 崩溃） |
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
- 当前日志卷：`docs/sessions/2026-12/2026-12-21_21-53-33.md`（七项缺陷修复 v1.9.21：导入限流 / 字号一行三列 / 音量键 / 覆盖安装 / 歌单搜索与长按排序 / Windows 多声部）
- 全量回归口径：模拟器 x86_64 → 必须自建 lite x64 包（`--flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=lite`），
  再 `-Fresh -Apk hymn_app\build\app\outputs\flutter-apk\app-lite-release.apk`（55.6 MB，**65 条 / 约 32 min**）
- UI 动作测试：用例 `hymn_app/test/android/ui_action_test_cases.md`（A~O，已回填 lite 轮结果）；执行
  `pwsh -NoProfile -File tools/android_ui_action_test.ps1 -Round lite -Package com.echohymn.app.lite`
  （`-Fresh -Apk <x64 lite apk>` 可首启；报告自动写 `hymn_app/test/android/reports/UI_TEST_REPORT_<日期>.md`）
- H/I（搜索页 / 设置页）已脚本化并**并入 `-Round lite` 全量**；单独跑：`… -Cases H01,H02,H03,H04,H05,H06,I01,I02,I03,I04,I05,I06,I07`
  （H02/H03 中文走测试 IME；未安装时记 N/A 并写明原因）
- 形态轮（piano/vocal/full）跑法：先用通道 A 导包 → 冷启动确认 `→ <形态>` →
  `… -Round piano -Package <pkg> -CaseFile hymn_app\test\android\piano_ui_action_test_cases.md -Cases A02,…`（2026-12-01 起
  `-Round piano` 的 J01/J04/J05/J07/L02 **已实现**；通用项也按运行期形态分口径）→
  再逐条手工跑 G/K/E02·E03/J02·J03/J06/I01… 等 ⛔ 项
- **播放中 `uiautomator dump` 必失败**（`could not get idle state`）→ 2026-12-01 起脚本：dump 前 `rm -f`、
  失败**不 pull**、连续失败抛 `UI_TREE_UNREADABLE` 并记 **N/A**（不再读旧树造假 NG）；C02/C06/O07 会自动先暂停
  （`Update-PlayPausePoint`/`Pause-Playback`），也可用 `-PauseBeforeDump` 全局先暂停
- 形态轮包相关注意：`--dart-define=AUDIO_VARIANT=lite` 的 x64 包 `main()` 不初始化 audio_service；
  `AUDIO_VARIANT=full` 的包才验通知链 —— **但当前 NG-8 未修，通知链仍不可用**（K04/K05/O08 待修后重跑）
- `J01` 真实导入：`… -Cases J01 -ImportZip piano-0-237.zip`（包须在 `/sdcard/Download`；单选 SAF，
  点文件卡片即返回，**无「Select」步骤**）
- 收尾复原：`adb shell rm -rf /data/data/<pkg>/files/Hymn_Downloads /data/data/<pkg>/files/pack_manifests` → 冷启动应回到 `→ lite`
- 修复后复测：`hymn_app/test/android/ui_action_retest_cases.md`（缺陷复测 R01~R07 + 回归抽查 + 随机动作 soak）；
  soak 命令 `… -RandomActions 200 -Seed 20261123`（产物 `_shots/android/soak_<种子>_<时间戳>.md`）
