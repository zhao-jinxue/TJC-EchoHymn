# 新会话提示词 · Android piano 轮收尾（v1，2026-11-29）

> 用途：复制到新会话开头即可。**一次会话只做这一件事**（完成 piano 轮 → 回填 → 提交 → 复原 lite）。
> 背景：lite 轮 65 条已全绿、I06 已修、测试 IME 已固化、导入 P0 已修并验证「导入 237/237」；现在只剩「把 piano 形态跑完」。

---

## 一、会话开头（照抄执行）

1. 读 `docs/Android/STATE.md`（唯一续接入口，≤40 行）
2. 读 `docs/Android/IMPLEMENTATION_PLAN.md`「三、阶段与工单」的 **M5** 一节
3. 读最近会话日志的**最后两个任务**：`docs/sessions/2026-11/2026-11-28_21-05-00.md`（任务 4 piano 阻塞 / 任务 5 P0 修复）
4. 读本阶段主文档（整读）：`hymn_app/test/android/piano_ui_action_test_cases.md`
5. 读已归档证据：`hymn_app/test/android/reports/PIANO_UI_TEST_REPORT_2026-11-29.md`（§二 NG + §五 修复与现状）
6. `git log --oneline -3` ；`git status --short`
7. `adb devices` ；`adb root` ；`adb shell wm size` ；`adb shell wm density`

### 门禁（任一不满足 → 立即停下报告，不要开始）

- `git status --short` 为空（脏树不得跑回归）
- HEAD ≥ **`cdcead4`**（P0 修复提交）
- `adb devices` 有 `device`；`adb shell id` = `uid=0(root)`
- 视口为物理默认：`adb shell wm size reset; adb shell wm density reset` → `1080x2400 / 420`

## 二、现状交接（新会话必读，别重复劳动）

- **lite 全量 65 条已通过**：OK 62 / NG 0 / N/A 3（N/A = E02/E03 需扫描图包、O08 需音频形态）
  → 报告 `reports/UI_TEST_REPORT_2026-11-28_full65.md`
- **I06 已修（方案 A）**：版本号来自 `hymn_app/pubspec.yaml` 单源（`tools/gen_app_version.ps1` →
  `lib/generated/app_version.dart`），关于页显示 `v1.9.12（build 13）` + `形态：…`
- **中文输入已通**：测试用无界面 IME（`tools/test_ime/` + 一键 `tools/build_test_ime.ps1`，见 `TRIAL_GUIDE.md` §六）；
  脚本 H02/H03 会自动切换并还原输入法
- **导入 P0 已修**（`cdcead4`）：`MainActivity.kt` 后台导入线程直接派发 `MethodChannel` → 改为主线程 `postToFlutter{}`；
  实测导入 `piano-0-237.zip` → `导入 237 / 规则外丢弃 0 / 失败 0`（49 s，无崩溃）
- **设备当前状态**：`com.echohymn.app.lite`（lite x64 包，v1.9.12）
  - `/sdcard/Download/` 已有 4 个 zip：`piano-0-237` / `piano-238-474` / `scores-0-237` / `scores-238-474`
  - `files/Hymn_Downloads/` 已有 **237** 个文件（仅钢琴前半包）→ 冷启动形态 = **piano**
  - `state.json` 为默认（晨光蓝 / 标准字号 / 第 1 首）
- **待办**：导入 `piano-238-474` + `scores-0-237` + `scores-238-474` → 形态应为
  `钢琴=true / 人声=false / 扫描图=true → piano`；然后跑通用项脚本 + 手工项
- **未决问题（不要自行修，先记录）**：
  1. 「第二次导入交互」曾出现进度停在 `已处理 201`、文件数不增、无「导入结束」（强杀重启恢复正常）——
     本轮导入时留意复现；若再现：抓 `adb logcat -d | Select-String 'FATAL|UiThread|echohymn'` + 应用日志，
     记 NG 并**停下报告**（可能还有别的后台线程通道调用点）
  2. `NG-2`：lite 形态仍存在 media session（`dumpsys media_session`），与「lite 无媒体会话」口径冲突；
     `Case_A03` 只查应用日志 → 漏检。**修法待用户决定**

## 三、执行步骤（piano 轮）

```powershell
# 0) 门禁见上；视口复位
adb shell wm size reset; adb shell wm density reset

# 1) 确认应用在跑且是 piano（已导入前半包）
adb shell am start -n com.echohymn.app.lite/com.echohymn.app.MainActivity
# 拉日志确认形态（日志有并发写入，行可能被拆开 → grep 片段）：
adb pull /data/data/com.echohymn.app.lite/files/logs/app_<今天>.log $env:TEMP\app.log
Select-String -Path $env:TEMP\app.log -Pattern '钢琴=|→ piano' | Select-Object -Last 3

# 2) 继续导入剩余 3 包（通道 A：应用内 SAF；禁止导 vocal-*）
#    4 个文件已在 /sdcard/Download/（缺失时用 adb push 补）
#    ⋮(1006,137) → 设置(912,294) → 上滑 3 次 → 点对应按钮：
#      导入扫描图 (197,1287) / 导入人声 (511,1287) / 导入钢琴 (806,1287)
#    SAF：Show roots (73,126) → Downloads (441,430) → **先 dump 再点文件名**（网格顺序会变！）
#    每包记录：起止时间、应用日志「数据包导入结束：… ｜ 导入 N / 规则外丢弃 N / 失败 N」、
#             files/Hymn_Downloads 文件数增量（应 = 包内条目数 − 1 个 manifest）
adb shell 'find /data/data/com.echohymn.app.lite/files/Hymn_Downloads -type f | wc -l'

# 3) 冷启动并确认形态（必须出现：钢琴=true / 人声=<t> / 扫描图=true → piano）
adb shell am force-stop com.echohymn.app.lite
adb shell am start -n com.echohymn.app.lite/com.echohymn.app.MainActivity
# 再拉日志 grep '钢琴='

# 4) 通用项（脚本已实现；⚠️ 不要用 -Round piano —— 其编排 L02/J07/J01/J04/J05 未实现会被标 N/A）
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite -Package com.echohymn.app.lite `
  -Cases A02,A04,B01,B02,B03,B04,B05,C01,C02,C03,C04,C05,C06,D01,D02,D03,D04,E01,E02,E03,E04,F01,F02,F03,F04,F05,F06,F07,M01,M02,N01,N02,N03,N04,N05,O01,O02,O03,O04,O05,O06,O07 `
  -ReportPath hymn_app\test\android\reports\PIANO_UI_TEST_REPORT_<yyyy-MM-dd>_auto.md
# 说明：A01/A03/A05 属 lite 首启口径，不在本形态跑；H/I 已单独覆盖过（I04/I06 需按本形态重测，见下）

# 5) 手工项（⛔，逐条：操作 → screencap → _shots/android/piano/<编号>.png → 记日志时间点）
#   核心优先级（至少完成这些）：
#     G01~G05 播放条（有播放条 / 无版本按钮 / 进度 / 上一首下一首）
#     K01/K02 播放与暂停（日志 + dumpsys media_session + dumpsys notification 证据）
#     K07 替代音频：第 249 首列表角标「替代」+ 播放日志（替代 = 人聲版）
#     I04 素材自检：正常=已导入文件数、缺失 0、损坏 0
#     I06 「关于」：形态应为「聆听赞美诗（钢琴版）（piano）」而非 lite
#     J04 免重启刷新（导入后回主界面，播放条/模式行即时出现）
#     E02/E03 扫描图模式（简谱/五线谱可打开；无 OOM）
#     O08 息屏 30 分钟（前台服务/通知存活；时间不够可记 N/A + 原因）

# 6) 自查
adb logcat -d | Select-String 'RenderFlex overflowed|FATAL EXCEPTION|ANR in com.echohymn'
```

## 四、判定口径（与 lite 轮一致）

- 结果只有 **OK / NG / N/A**；N/A 必写原因；不得把「没做」写成 N/A
- 证据优先级：`state.json`、应用日志（`files/logs/app_*.log`）> 语义树文本/bounds > 截图；**视觉模型只做描述**
- 设备时钟 UTC = 主机 −8h（写「日志时间点」要注明）
- NG 记「编号 · P0/P1/P2 · 现象 · 截图 · 日志时间点」→ 回写 `docs/Android/STATE.md` 阻塞表；
  **不宣布通过**，是否当场修**由用户决定**，不要自行扩大修复范围

## 五、硬约束

- 零改动 Windows 桌面行为（不动 `lib/platform/windows*` 与桌面布局）
- 不新增应用依赖 / 权限；lite 必须保持「无播放条 / 无媒体会话 / 无通知权限」（caveat：NG-2 仍存在）
- 禁止改测试口径、放宽断言、只凭截图判 OK、在脏工作区跑回归
- 改了 Dart 代码：`cd hymn_app; $env:PUB_CACHE='E:\EchoHymn\external\pub-cache'; flutter analyze`（0 issue）+ `flutter test`（全绿）
- 改了 Kotlin/原生：至少重建 APK 并复验相关功能（先例：后台线程派发通道会崩，见 `cdcead4`）

## 六、收尾（缺一不算完成）

1. 报告：`hymn_app/test/android/reports/PIANO_UI_TEST_REPORT_<日期>.md`
   （结论 / 与 lite 基线对比 / NG 明细 / 遗留 / 环境与命令）
2. 回填 `hymn_app/test/android/piano_ui_action_test_cases.md` 的「实际结果」列（NG 写「P0/P1 · 现象」）
3. 回写 `docs/Android/STATE.md`：形态轮次行（OK/NG/N/A + 报告路径）+ 阻塞表
4. 会话日志 `docs/sessions/<YYYY-MM>/<会话开始时间>.md`（提问 / 解决思路 / 最终结果；三要素；
   单文件 >500 行或 >60KB 另起新卷）
5. 提交「docs/test: piano 轮回归 <日期>（OK x / NG y / N/A z）」；`git status` 干净；
   核对 `release/auto-release-summary.log`（post-commit 会同时发布 Windows / Android 产物）
6. **复原成 lite**（回归基线，必做）：

   ```powershell
   adb shell 'rm -rf /data/data/com.echohymn.app.lite/files/Hymn_Downloads'
   adb shell 'rm -rf /data/data/com.echohymn.app.lite/files/pack_manifests'
   adb shell am force-stop com.echohymn.app.lite
   adb shell am start -n com.echohymn.app.lite/com.echohymn.app.MainActivity   # 日志应为 → lite
   ```

   可选：删除 `/sdcard/Download/*.zip` 释放空间（下一形态再 push）

## 七、常用坐标（411×914dp / 1080×2400px，仅作兜底；**优先 dump 后按节点点击**）

| 目标 | 坐标 |
| --- | --- |
| 顶栏「更多」 | (1006, 137) |
| 菜单「设置」 | (912, 294) |
| 设置页「导入扫描图 / 导入人声 / 导入钢琴」 | (197 / 511 / 806, 1287)（需先滚动到底） |
| 设置页「素材自检」 | (179, 1429) |
| SAF「Show roots」 / 「Downloads」 | (73, 126) / (441, 430) |
| SAF 文件网格 | **顺序会变**：先 `uiautomator dump` 找 `*.zip` 名字再点 |

## 八、一句话提醒

> 别用 `-Round piano`（编排未实现，会把 L02/J07/J01/J04/J05 标 N/A）；通用项一律 `-Round lite -Cases …`，
> 播放/通知/替代/扫描图/关于形态这些**必须手工 + 截图 + 日志时间点**。
