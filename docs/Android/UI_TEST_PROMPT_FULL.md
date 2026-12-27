# 【EchoHymn · full 轮（完整版形态）测试提示词】

> 用途：**本文件就是新会话提示词**（整份粘贴即可）。
> 前置状态：vocal 轮 + NG-11/NG-12 收口（2026-12-05，HEAD `9772bf5`），设备已复原 lite。
> 上下文入口：`docs/Android/STATE.md` → 本文件 → `hymn_app/test/android/full_ui_action_test_cases.md`。

## ■ 会话提示词（新会话开头照抄）

```text
【EchoHymn · full 轮（完整版形态）】

■ 会话开头（照抄执行）
1) 读 docs/Android/STATE.md（唯一续接入口）
2) 整读 docs/Android/UI_TEST_PROMPT_FULL.md（本文件）
3) 读 hymn_app/test/android/full_ui_action_test_cases.md（形态判定 / 差异速查 / 用例清单）
4) 读 hymn_app/test/android/reports/VOCAL_UI_TEST_REPORT_2026-12-03.md 的「§六 NG 明细 · NG-11 / NG-12（含追加收口）」
   （了解已修口径：默认版本唯一口径、loadHymn 解析实际版本、👥 归属 full + 可播版本过滤、vocal 包白名单精确化）
5) git log --oneline -3 ; git status --short ; adb devices ; adb shell id ;
   adb shell wm size ; adb shell wm density ; adb shell date ; adb shell df -h /sdcard

■ 门禁（任一不满足 → 停下报告，不要开工）
- git status --short 为空
- HEAD ≥ 9772bf5
- adb devices 有 device；adb shell id = uid=0(root)
- 视口 = 1080x2400 / 420（否则 adb shell wm size reset; adb shell wm density reset）
- /sdcard 剩余 ≥ 6 GB（6 包 ≈2.55 GB + 素材 ≈1.8 GB）

■ 现状交接（2026-12-05 收尾态）
- 设备 = lite 已复原：files/ 无 Hymn_Downloads / pack_manifests；冷启动 `→ lite`；
  装的是 AUDIO_VARIANT=lite 的 x64 包；POST_NOTIFICATIONS 已撤销
- /sdcard/Download 已有全部 6 个 zip（piano×2 / scores×2 / vocal×2；vocal 两包为 2026-12-05 重建版，
  389 只含整曲 `389_四部合唱版.m4a`，条目 237 / 237）
- **2026-12-05 后的口径（必须按新口径判，勿照抄旧表）**：
  · `👥` = 版本切换，**归属 full**；但显隐已改为「**可播**版本 >1」（`AudioService.playableVersions` =
    DB 版本表 ∩ 文件存在）。Android 各变体只打包「鋼琴版 + 人聲版」（合唱类不打包）→
    **Android full 每首人声可播版本恒为 1 → `👥` 不出现**；只有 **Windows 桌面**（数据 11 种版本）才出现。
  · 默认音频版本：full → `鋼琴版`（`defaultAudioVersionFor`）；`state.json.audioVersion` 记忆、重启恢复
  · 标题「（替代音频）」仅单音频版（piano/vocal）在真替代时出现；**full 不显示**
  · 已知未闭环：NG-7（模拟器冷启动五线谱 ANR，待真机）、K05（跨应用焦点抢占待真机）

■ 本次范围（工单序）
0) **脚本 / 用例校准（先做，否则跑不动）**
   a. `hymn_app/test/android/full_ui_action_test_cases.md`：把区间行（`B01~B05`、`C03~C05`、`D01~D04`、
      `F01~F03`、`F05~F07`、`H01~H03`、`H05~H06`、`I01~I02`、`I05~I07`、`K01~K03`、`N02~N04`、`O01~O07`）
      展开为**逐条行**（脚本只解析 `| Xnn |` 单条；期望文本不改）
   b. `tools/android_ui_action_test.ps1`：新增 `Case_L03`（full 形态总览：**411dp 出现「钢琴 / 人声」双按钮**、
      播放条完整、无「曲谱」、能力检测 `钢琴=true / 人声=true`、标题**无**「（替代音频）」）；
      把 `$script:RoundCases['full']` 改为 `@('L03','J07','J01','J04','J05')`
      （原 `L03,K01,K02,K03` 中 K01~K03 无实现；`Case_L02` 是 vocal/piano 口径，**不要跑进 full**）
   c. 用例文件按新口径修订 `👥` 相关项：§1.4 表、§二速查、G06、K10（判据改用「可播版本」）、
      N06（320dp 压测改为「合并版本按钮 + 特大字号 + 播放条」）；`G06` 预期改为「**Android full 不出现**」
1) **构建 full 变体 x64 包**（`AUDIO_VARIANT=full`：lite 变体不初始化 audio_service → K04/K05/K14/O08 只能记 N/A）
   cd hymn_app; $env:PUB_CACHE='E:\EchoHymn\external\pub-cache'
   flutter build apk --release --flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=full
   cd ..; adb install -r hymn_app\build\app\outputs\flutter-apk\app-lite-release.apk   # 保数据
   ⚠️ 构建后核对 APK ≈**55.6 MB**；若 >80 MB，说明自动发布钩子把 `hymn_app/assets/media` 样本塞回来了
      （症状：包内出现 `assets/media/*.m4a`）→ 清空 `hymn_app/assets/media` 后重建
2) **通道 A 导入 6 包**（顺序：scores → piano → vocal，逐包跑 J01，逐包记耗时与文件数）
   pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round full -Package com.echohymn.app.lite `
     -CaseFile hymn_app\test\android\full_ui_action_test_cases.md -Cases J01 -ImportZip scores-0-237.zip
   （同上换 scores-238-474 / piano-0-237 / piano-238-474 / vocal-0-237 / vocal-238-474）
   判据：每包日志 `导入 N / 规则外丢弃 0 / 失败 0`；
   终值理论 = 938 音频（473 鋼琴 + 463 人聲 + `3`/`389` 整曲合唱 2）+ 948 扫描图 = **1886**
   （6 包条目合计 1896，其中 10 个同名重复：`249_人聲版` + 9 首鋼琴替代 → 实际 1886；以 find 实测为准）
   冷启动：`抽样 10 首：钢琴=true / 人声=true / 扫描图=true → full`
3) **脚本项（通用 + L03）**
   pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round full -Package com.echohymn.app.lite `
     -CaseFile hymn_app\test\android\full_ui_action_test_cases.md `
     -Cases A02,A04,A05,B01,B02,B03,B04,B05,C01,C02,C03,C04,C05,C06,D01,D02,D03,D04,E04,F01,F02,F03,F04,F05,F06,F07,J04,J05,J07,L03,M01,M02,N01,N02,N03,N04,N05,O01,O02,O03,O04,O05,O06,O07
4) **手工 / 专项（full 核心差异，必须做）**
   K08（411dp 点「人声」→「钢琴」）/ K09（任意尺寸点音频类型按钮循环：钢琴版 ↔ 人声版）/
   K10（单版本曲目点音频类型按钮 → SnackBar）/
   K11（快速连点 3 次）/ K12（切人声后重启）/ K13（缺版曲目静默替代，只记录）/ K14（切版本后通知卡片）/
   B06（无「（替代音频）」反向断言）· C07（切人声后点列表另一首仍用人声）/ C08（歌单队列）/
   F08（切版本后节次行为，只记录）· E02/E03/E05b（扫描图）· I01~I07 · G01~G05 · N06 · O08（息屏 30 min，最后跑）
5) 收尾：报告 + 用例「实际结果」回填 + 回写 STATE + 会话日志 + 提交 + **复原 lite** + 核对 release/auto-release-summary.log

■ 硬约束
- **零改 Windows 桌面行为**（本轮可能改 Dart：改后必须 `flutter analyze` 0 + `flutter test` 全绿，并说明桌面为何不受影响）
- 不新增依赖 / 权限
- 禁止改测试口径 / 放宽断言 / 只凭截图判 OK / 脏树跑回归
- 改 Kotlin → 重建 APK 并复验
- 播放中 uiautomator 必失败 → 断言前先暂停（脚本已自动；必要时 `-PauseBeforeDump`）
- 判「真出声」用 `dumpsys media.audio_flinger` 的 `Tracks of which N are active`（N≥1）
- 每条新 NG 记「编号 · P0/P1/P2 · 现象 · 截图 · 日志时间点（UTC = 主机 −8h）」，是否修由用户决定

■ full 特有验收口径（易漏）
- **版本栏恒定单按钮（2026-12-23 用户最终口径）**：411dp（1080x2400/420）、360dp（720x1600/320）、
  320dp（640x1280/320）**都只有一个「音频类型」按钮**（显示当前版本 鋼琴版/人聲版，点按循环切换）；
  **任何尺寸都不出现「钢琴 / 人声」双按钮**（早期设计：音频类型切换不常用，单按钮为主）
- 切版本：日志 `切换音频版本: <版本>`、`state.json.audioVersion` 落盘、`PLAYING` + 1 active track；
  进度/节次是否回到开头 → **只记录不预设**（当前实现走 playHymn 重载）
- 版本偏好传播：切「人声」后点列表另一首 / 搜索结果 → 仍用人声（不回落钢琴）
- **`👥` 在 Android full 预期不出现**（2026-12-05 方案 A：可播版本过滤）；若出现 → 记 NG（回归）
- **无「（替代音频）」**（B06 反向断言）；K07 对应「两版齐全、无替代」
- 通知链：`dumpsys media_session = PLAYING(3)`、`NotificationRecord` 带 `FOREGROUND_SERVICE`、切版本后卡片内容更新
- 手册/关于：10 节；关于页形态口径 = 「聆听赞美诗（full）」；手册**不含**「👥 多人声版本」（Android 无该功能）
```

---

## 一、为什么做这一轮

- lite / piano / vocal 三轮已闭环；**full 是唯一没跑过的形态**，也是唯一还保留「钢琴 ↔ 人声」音源切换的形态。
- 2026-12-03~05 的修复集中改过 `home_screen`（默认版本）、`audio_service`（`loadHymn` 解析实际版本、
  `playableVersions`）、`hymn_display`（`👥` 门控）——**这些改动的主战场正是 full 形态**，必须回归。
- full 的「版本栏在极端尺寸（320dp / 特大字号）下的布局」「版本偏好传播」「切版本后进度/节次/通知一致性」是自动化覆盖最薄的地方。

## 二、环境与命令

```powershell
# 门禁
git status --short ; git log --oneline -3
adb devices ; adb shell id ; adb shell wm size ; adb shell wm density ; adb shell date

# 构建（full 变体 x64：kHasAudio=true，通知链才生效）
cd hymn_app; $env:PUB_CACHE='E:\EchoHymn\external\pub-cache'
flutter build apk --release --flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=full
cd ..; adb install -r hymn_app\build\app\outputs\flutter-apk\app-lite-release.apk

# 形态验证（日志文件名用「设备日期」；设备时钟 = 主机 −8h，注意跨天）
adb shell am force-stop com.echohymn.app.lite
adb shell am start -n com.echohymn.app.lite/com.echohymn.app.MainActivity
adb pull /data/data/com.echohymn.app.lite/files/logs/app_<设备日期>.log .
# 期望：| 抽样 10 首：钢琴=true / 人声=true / 扫描图=true → full
```

## 三、导入步骤（通道 A，6 包，逐包留证）

| 包 | 类别（自动识别） | 期望 |
| --- | --- | --- |
| `scores-0-237.zip` / `scores-238-474.zip` | 清单 `kind=scores` → 「扫描图」 | `导入 474 / 规则外丢弃 0 / 失败 0`，模式行出现「簡譜 / 五线谱」 |
| `piano-0-237.zip` / `piano-238-474.zip` | `kind=piano` → 「钢琴音频」 | 同上（每包 237 条） |
| `vocal-0-237.zip` / `vocal-238-474.zip` | `kind=vocal` → 「人声音频」 | 同上（每包 237 条；**389 只应有整曲合唱版**） |

> 2026-12-06 起只有**一个「数据导入」按钮**：类别由包内清单 `kind` 自动识别，
> 结果提示为「扫描图 / 钢琴音频 / 人声音频 导入完成：N 个」。

- 每包前后 `find files/Hymn_Downloads -type f | wc -l` 记录增量；终值理论 **1886**
  （938 音频 + 948 扫描图；6 包合计 1896，减去 10 个同名重复）。
- 最终 `素材自检` = 实测文件数、**缺失 0 / 损坏 0**。
- 若某包 `规则外丢弃 > 0` → 记 NG（P1）并列出被丢弃文件名。

## 四、执行顺序建议

1. **工单 0 先做**（脚本/用例校准）→ 否则 `L03` 不存在、区间行解析不到、`👥` 口径与实现相反。
2. 构建 + 导入 6 包（最耗时，约 6~8 分钟）→ 冷启动确认 `→ full`、自检。
3. 脚本项 41 条（含 `L03`/`J07`）→ 报告自动段。
4. 手工专项：K08/K09/K10（版本切换三连）→ K11/K12/K13/K14 → C07/C08 → B06/F08 → E02/E03/E05b → I 组 → G 组 → N06。
5. 最后跑 **O08**（息屏 30 分钟 soak）。

## 五、full 特有检查点（易漏）

1. **版本栏形态一致**（2026-12-23 用户口径：恒定**单按钮**）：411dp、360dp、320dp 都只显示一个音频类型按钮
   且无 overflow —— 同一台机器切 `wm size 640x1280 / density 320`、`720x1600 / 320` 对照。
2. **`👥` 的预期是「不出现」**（Android 无可播的多个人声版本）——若出现即为回归（`playableVersions` 失效）。
3. **版本偏好**：切人声后换歌 / 搜索播放仍为人声；重启后 `state.json.audioVersion` 保持。
4. **切版本行为记录**：进度/节次是否归零（当前实现 `playHymn` 重载 → 预计从头），按 P2 观察项记，不预设 NG。
5. **通知卡片**：切版本后卡片标题/版本信息应更新；`K12` 重启后为暂停态。
6. **手册/关于**：10 节；关于页 `形态：聆听赞美诗（full）`；手册**不含** 👥（Android 无该功能）。

## 六、收尾清单（缺一不算完成）

1. 报告：`hymn_app/test/android/reports/FULL_UI_TEST_REPORT_<yyyy-MM-dd>.md`
   （结论 / 导入证据 / 脚本段 / 手工段 / NG 明细 / 与 piano·vocal 基线对比 / 遗留）；
2. 用例：`full_ui_action_test_cases.md` 的「实际结果」列逐条回填（OK / NG / N/A + 证据）；
3. `docs/Android/STATE.md`：形态轮行、「下一步」、阻塞表（新增 NG 行）同步；
4. 会话日志：`docs/sessions/<YYYY-MM>/<会话开始时间>.md`（提问 / 解决思路 / 最终结果 + 会话总结）；
5. 提交 `test(android): full 轮 …` → `git status` 干净 → 核对 `release/auto-release-summary.log`；
6. **复原 lite**：`adb shell rm -rf /data/data/com.echohymn.app.lite/files/Hymn_Downloads /data/data/com.echohymn.app.lite/files/pack_manifests`
   → 重装 `AUDIO_VARIANT=lite` 的 x64 包（**再次确认 55.6 MB**）→ 冷启动应为 `→ lite`；撤销通知权限。

## 七、已知坑（照抄避坑）

| 坑 | 现象 | 处理 |
| --- | --- | --- |
| 通知权限弹窗 | 首启全屏遮挡语义树 → 读不到标题/手册（A02/A04 假 NG） | 先点 Allow（`adb shell input tap 540 1272`）或 `pm grant` 后重跑 |
| 播放中 dump | `ERROR: could not get idle state` | 脚本已「失败记 N/A」；断言前先暂停 / `-PauseBeforeDump` |
| 设备跨天 | 拉 `app_<昨天>.log` 看不到新日志 | 取**设备日期**（`adb shell date`）；UTC = 主机 −8h |
| 自动发布钩子 | commit 后发布流程会改 `hymn_app/assets/media`，手工构建混入样本 → APK 83.7 MB | 构建前清空/重同步 `assets/media`；构建后核对 55.6 MB |
| 区间行 | 用例 `| B01~B05 |` 解析不到 → 判「不在用例清单中」 | 工单 0 展开为逐条行 |
| `-Round full` 编排 | 原含 `L03/K01~K03`（无实现）且不该含 `Case_L02` | 工单 0 改编排为 `L03,J07,J01,J04,J05` |
| 叠加导入 | 后导包与已存在同名文件覆盖 → `J01` 文件数增量 < 导入数 | 预期行为；以「自检 = find 计数、缺失 0」为准 |
| 构建并发 | 与发布钩子同时构建 → 产物异常（17 MB / assets 空 / 83 MB） | 确认无 flutter/gradle 在跑后重跑；异常则 `flutter clean` |

## 八、产出物

| 项 | 路径 |
| --- | --- |
| 本提示词 | `docs/Android/UI_TEST_PROMPT_FULL.md` |
| 用例与口径 | `hymn_app/test/android/full_ui_action_test_cases.md` |
| 测试报告 | `hymn_app/test/android/reports/FULL_UI_TEST_REPORT_<日期>.md` |
| 自动段 | `…_auto.md` / `…_J01_*.md`（脚本产出） |
| 截图 | `_shots/android/full/<编号>.png`（含 320dp / 411dp 版本栏对照两张） |
| 日志 | 设备 `files/logs/app_<日期>.log`；关键段本地副本 `_shots/android/full/*.log` |
