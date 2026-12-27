# 【EchoHymn · vocal 轮（人声形态）测试提示词】

> 用途：**本文件就是新会话提示词**（整份粘贴即可）。
> 前置状态：修复轮 B 组 + NG-8/NG-9 已收口（2026-12-03，HEAD `43d2185`），设备已复原 lite。
> 上下文入口：`docs/Android/STATE.md` → 本文件 → `hymn_app/test/android/vocal_ui_action_test_cases.md`。

## ■ 会话提示词（新会话开头照抄）

```text
【EchoHymn · vocal 轮（人声形态）】

■ 会话开头（照抄执行）
1) 读 docs/Android/STATE.md（唯一续接入口）
2) 整读 docs/Android/UI_TEST_PROMPT_VOCAL.md（本文件）
3) 读 hymn_app/test/android/vocal_ui_action_test_cases.md（形态判定 / 差异速查 / 用例清单）
4) 读 hymn_app/test/android/reports/PIANO_UI_TEST_REPORT_2026-11-29.md 的 §六·续（NG-6~NG-9 处置结论，别重复劳动）
5) git log --oneline -3 ; git status --short ; adb devices ; adb shell id ;
   adb shell wm size ; adb shell wm density

■ 门禁（任一不满足 → 停下报告，不要开工）
- git status --short 为空
- HEAD ≥ 43d2185
- adb devices 有 device；adb shell id = uid=0(root)
- 视口 = 1080x2400 / 420（否则 adb shell wm size reset; adb shell wm density reset）

■ 现状交接（2026-12-03 收尾态）
- 设备 = lite 已复原：files/ 无 Hymn_Downloads / pack_manifests；冷启动 `→ lite`；
  装的是 `AUDIO_VARIANT=lite` 的 x64 包；POST_NOTIFICATIONS 已撤销
- /sdcard/Download 只有 piano-0-237 / piano-238-474 / scores-0-237 / scores-238-474
  → **vocal 两个包要先 push**（vocal-0-237 ≈230 MB / vocal-238-474 ≈685 MB）
- 脚本 tools/android_ui_action_test.ps1 已具备（2026-12-01~03 增强）：
  · -CaseFile（兼容 `| **L02** |` 加粗编号）
  · J01 真实导入：`-Cases J01 -ImportZip vocal-0-237.zip`（vocal- → 「导入人声」；单选 SAF，
    点文件卡片即返回，无 Select 步）
  · 播放中 uiautomator 必失败 → dump 前 rm -f、失败不 pull、连续失败记 N/A（不再假 NG）
  · C02/C06/O07 断言前自动暂停；启动前自动唤醒屏幕（息屏时不再整轮崩）
  · A03 按运行期形态分流（音频形态断言 PLAYING + 通知 + 权限；lite 断言无通知/未请求/无播放条）
- 形态口径（2026-12-01 定稿，已写入 ANDROID_PLAN §1.4）：lite = 基础读谱形态；
  **导入什么素材就开放什么能力**（鋼琴→piano / 人聲→vocal / 两者→full）；lite 允许插件空媒体会话 state=NONE
- 已知未闭环：NG-7（模拟器冷启动进五线谱 ANR，待真机）、K05（跨应用焦点抢占待真机）。
  其余 NG-1~NG-9 全部关闭（NG-8 通知链、NG-9 息屏断音均在 2026-12-01/03 修复并复测）

■ 本次范围（只做 vocal 轮，不跨形态）
0) **构建 full 变体的 x64 包**（关键：lite 变体不初始化 audio_service → K04/A03/O08 只能记 N/A）
   cd hymn_app; $env:PUB_CACHE='E:\EchoHymn\external\pub-cache'
   flutter build apk --release --flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=full
   cd ..; adb install -r hymn_app\build\app\outputs\flutter-apk\app-lite-release.apk   # 保数据
1) push vocal 包（先看 /sdcard 剩余空间；模拟器 16 GB 数据分区够用）
   adb push installer\output\android\vocal-0-237.zip   /sdcard/Download/
   adb push installer\output\android\vocal-238-474.zip /sdcard/Download/
2) 通道 A 导入 4 包（vocal×2 + scores×2），逐包跑 J01：
   pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round piano -Package com.echohymn.app.lite `
     -CaseFile hymn_app\test\android\vocal_ui_action_test_cases.md -Cases J01 -ImportZip vocal-0-237.zip
   （同上换 vocal-238-474 / scores-0-237 / scores-238-474）
   判据：每包日志 `导入 N / 规则外丢弃 0 / 失败 0`；冷启动 `钢琴=false / 人声=true / 扫描图=true → vocal`
3) 脚本项（通用 + J/L）：
   pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round vocal -Package com.echohymn.app.lite `
     -CaseFile hymn_app\test\android\vocal_ui_action_test_cases.md `
     -Cases A02,A04,A05,B01,B02,B03,B04,B05,C01,C02,C03,C04,C05,C06,D01,D02,D03,D04,E04,F01,F02,F03,F04,F05,F06,F07,J04,J05,J07,L02,M01,M02,N01,N02,N03,N04,N05,O01,O02,O03,O04,O05,O06,O07
4) 手工 / 专项（vocal 核心差异，必须做）：
   G06（播放条 👥 版本按钮：多非钢琴版本时才出现，可切「人聲版 / 四部合唱版」并继续播放）
   B06（替代曲目标题带「（替代音频）」）· K01~K09（含 K04 通知卡片、K05 跨 App 抢占）· A03（通知权限）
   O08（息屏 30 分钟不断音）· E02/E03（扫描图模式）· A04（手册含「👥 多人声版本」说明）· I04/J05（素材自检）
5) 收尾：报告 + 用例「实际结果」回填 + 回写 STATE + 会话日志 + 提交 + **复原 lite** + 核对 release/auto-release-summary.log

■ 硬约束
- 零改 Windows 桌面行为；不新增依赖 / 权限
- 禁止改测试口径 / 放宽断言 / 只凭截图判 OK / 脏树跑回归
- 改 Dart → `flutter analyze` 0 + `flutter test` 全绿；改 Kotlin → 重建 APK 并复验
- 播放中 uiautomator 必失败 → 断言前先暂停（脚本已自动；必要时 `-PauseBeforeDump`）
- 判「真出声」用 `dumpsys media.audio_flinger` 的 `Tracks of which N are active`（N≥1），
  不要只看 media_session（position 依靠 speed=1.0 外推，可能长期不变）
- 每条新 NG 记「编号 · P0/P1/P2 · 现象 · 截图 · 日志时间点（UTC = 主机 −8h）」，是否修由用户决定

■ vocal 特有验收口径
- 形态：**无**「钢琴 / 人声」双按钮（版本栏左组空）、无「曲谱」；`👥` 仅在该首 >1 个非鋼琴版本时出现
- 替代 11 首：`3`/`389` → 四部合唱；`103/107/178/255/268/274_b/308/386/387` → 鋼琴版；标题带「（替代音频）」
- 导入：vocal 包内**含**上述替代音源 → `规则外丢弃` 必须为 0（工单 1 已放开类别白名单）；自检 缺失 0 / 损坏 0
- 通知链（NG-8 已修）：播放中 `dumpsys media_session = PLAYING(3)`、`NotificationRecord` 带 `FOREGROUND_SERVICE`
- 息屏（NG-9 已修）：≥30 min 连续播放，`AudioService isForeground=true`、1 active track、日志持续切歌
```

---

## 一、为什么做这一轮

- piano 轮（2026-11-29）已闭环；修复轮 A/B 组（2026-12-01~03）把 NG-3/4/5/6/8/9 全部修完并复测。
- **vocal 是唯一还没跑过的音频形态**：它替代面最广（11 首），且有 piano 没有的
  **`👥` 多人声版本切换**（`G06`）与「默认音频版本 = 人聲版」语义。
- 工单 1 已把 `packAllowed(kind=vocal)` 放开 9 首 `鋼琴版` 替代 → 不会再重演 NG-4，但**必须实测确认丢弃为 0**。

## 二、环境与命令

```powershell
# 门禁
git status --short ; git log --oneline -3
adb devices ; adb shell id ; adb shell wm size ; adb shell wm density

# 构建（full 变体 x64：kHasAudio=true，通知链才生效）
cd hymn_app; $env:PUB_CACHE='E:\EchoHymn\external\pub-cache'
flutter build apk --release --flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=full
cd ..; adb install -r hymn_app\build\app\outputs\flutter-apk\app-lite-release.apk

# 推包（≈914 MB）
adb push installer\output\android\vocal-0-237.zip   /sdcard/Download/
adb push installer\output\android\vocal-238-474.zip /sdcard/Download/

# 形态验证（日志文件名用「设备日期」）
adb shell am force-stop com.echohymn.app.lite
adb shell am start -n com.echohymn.app.lite/com.echohymn.app.MainActivity
adb pull /data/data/com.echohymn.app.lite/files/logs/app_<设备日期>.log .
# 期望：| 抽样 10 首：钢琴=false / 人声=true / 扫描图=true → vocal
```

## 三、导入步骤（通道 A，逐包留证）

| 包 | 类别按钮 | 期望 |
| --- | --- | --- |
| `vocal-0-237.zip` | 导入人声 | `导入 N / 规则外丢弃 0 / 失败 0`，N = 包内条目数 − 1（manifest） |
| `vocal-238-474.zip` | 导入人声 | 同上 |
| `scores-0-237.zip` | 导入扫描图 | 同上（模式行出现「簡譜 / 五线谱」） |
| `scores-238-474.zip` | 导入扫描图 | 同上 |

- 每包前后 `find files/Hymn_Downloads -type f | wc -l` 记录增量；最终 `素材自检` = 实际文件数、缺失 0、损坏 0。
- 若某包 `规则外丢弃 > 0` → 记 NG（P1）并列出被丢弃文件名（大概率是替代音源白名单缺口）。

## 四、执行顺序建议

1. **先脚本**（省时、确定性证据多）：第 0~3 步 → 通用项 + J04/J05/J07/L02。
2. **再专项**：G06（👥）→ B06 → K01~K03 → K04（通知卡片）→ O08（息屏 30 min，最长，可最后跑）。
3. **最后补**：E02/E03（扫描图）、A04（手册）、I04/J05（自检）、K05（跨 App 抢占；模拟器若无法构造则记「待真机」）。

## 五、vocal 特有检查点（易漏）

1. **默认音频版本**：设置页「默认音频版本」默认 `人聲版`（piano 是 `鋼琴版`）；`state.json.audioVersion` 持久化。
2. **`👥` 按钮**：仅当该首 `voiceVersions.length > 1` 时出现；切换后**人声版本变化且继续播放**（不是暂停/重载失败）。
3. **替代 11 首**：`3`/`389` → 四部合唱（标题带「（替代音频）」、实际音源为合唱）；
   9 首（`103/107/178/255/268/274_b/308/386/387`）→ 鋼琴版；**均要能出声**（用 `audio_flinger` 1 active 判）。
4. **版本栏**：vocal **无**「钢琴 / 人声」双按钮（那是 full 专属）→ 若出现即为 NG。
5. **手册**：A04 应含「👥 多人声版本」说明。

## 六、收尾清单（缺一不算完成）

1. 报告：`hymn_app/test/android/reports/VOCAL_UI_TEST_REPORT_<yyyy-MM-dd>.md`
   （沿用 piano 报告结构：结论 / 导入证据 / 脚本段 / 手工段 / NG 明细 / 与 piano 基线对比 / 遗留）；
2. 用例：`vocal_ui_action_test_cases.md` 的「实际结果」列逐条回填（OK / NG / N/A + 证据）；
3. `docs/Android/STATE.md`：形态轮行、「下一步」、阻塞表（新增 NG 行）同步；
4. 会话日志：`docs/sessions/<YYYY-MM>/<会话开始时间>.md`（提问 / 解决思路 / 最终结果 + 会话总结）；
5. 提交 `test(android): vocal 轮 …` → `git status` 干净 → 核对 `release/auto-release-summary.log`；
6. **复原 lite**：`adb shell rm -rf /data/data/com.echohymn.app.lite/files/Hymn_Downloads /data/data/com.echohymn.app.lite/files/pack_manifests`
   → 重装 `AUDIO_VARIANT=lite` 的 x64 包 → 冷启动应为 `→ lite`；通知权限撤销。

## 七、已知坑（照抄避坑）

| 坑 | 现象 | 处理 |
| --- | --- | --- |
| 播放中 dump | `ERROR: could not get idle state` | 脚本已「失败不 pull 记 N/A」；断言前 `Pause-Playback` 或 `-PauseBeforeDump` |
| 息屏未唤醒 | `uiautomator: null root node`，整轮在 `Ensure-Main` 崩 | 2026-12-03 起脚本**启动前自动唤醒**并重试；手工跑前先 `input keyevent 224` |
| 权限框残留 | `am start` 提示 "delivered to top-most instance"，应用起不来 | 先 `input keyevent 4` 关闭 `GrantPermissionsActivity` 再启动 |
| SAF 选包 | 找不到「1 selected / Select」 | API 36 是**单选**：只点**文件名 TextView**（别点缩略图「Preview the file …」），点完即返回 |
| 日志按设备日期分文件 | 拉 `app_<昨天>.log` 看不到新日志 | 设备时钟 = 主机 −8h，文件名取**设备日期** |
| `media_session.position` 不动 | 误判「播放卡住」 | `speed=1.0` 由系统外推；判出声看 `audio_flinger` 的 active track |
| 构建产物异常小（17 MB、`assets` 空） | 上一次构建被中断后并发 | 确认无其他 flutter/gradle 在跑后重跑；仍异常再 `flutter clean` |

## 八、产出物

| 项 | 路径 |
| --- | --- |
| 本提示词 | `docs/Android/UI_TEST_PROMPT_VOCAL.md` |
| 用例与口径 | `hymn_app/test/android/vocal_ui_action_test_cases.md` |
| 测试报告 | `hymn_app/test/android/reports/VOCAL_UI_TEST_REPORT_<日期>.md` |
| 自动段 | `…_auto.md` / `…_J.md`（脚本产出） |
| 截图 | `_shots/android/vocal/<编号>.png`、`_shots/android/fix<日期>/` |
| 日志 | 设备 `files/logs/app_<日期>.log`；关键段本地副本 `_shots/android/*.log` |

