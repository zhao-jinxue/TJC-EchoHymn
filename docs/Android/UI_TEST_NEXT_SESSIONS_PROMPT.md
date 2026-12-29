# Android UI 测试 · 后续会话总提示词（v2：lite 补 H/I + piano/vocal/full 三形态轮）

> 用途：复制到新会话开头即可。**一次会话只做一个阶段**（阶段 0 → 1 → 2 → 3）。
> 与 v1 的差别：把「H/I 13 条覆盖缺口」并入**阶段 0（lite，无需素材）**，先补齐再进形态轮；
> 并写明 `I04/I06` 这类**随形态变化**的条目需在形态轮重测，避免"补过 lite 就以为永久覆盖"。

---

## 一、阶段划分与建议顺序

| 阶段 | 内容 | 需要素材 | 预计耗时 | 主文档 |
| --- | --- | --- | --- | --- |
| **0** | **lite 补 H（搜索 6 条）+ I（设置 7 条）** | 否 | 30~50 min | `ui_action_test_cases.md`（H/I 节） |
| 1 | piano 轮（钢琴版） | 1.63 GB | 60~90 min | `piano_ui_action_test_cases.md` |
| 2 | vocal 轮（人声版） | 1.40 GB | 60~90 min | `vocal_ui_action_test_cases.md` |
| 3 | full 轮（完整版） | 2.55 GB | 90~120 min | `full_ui_action_test_cases.md` |

> **为什么 H/I 放阶段 0**：搜索页与设置页与素材无关，lite 形态即可测；放在形态轮里会被导入/清理打断
> （`I03` 会拉起系统文件选择器），且每轮重复。先补完，后三轮只需专注该形态的差异项。

---

## 二、每个会话开头（照抄执行）

```
1) 读 docs/Android/STATE.md（唯一续接入口）
2) 读 docs/Android/IMPLEMENTATION_PLAN.md「三、阶段与工单」的 M5 一节
3) 读最近 1 条会话日志的「会话总结」（docs/sessions/2026-11/2026-11-28_17-28-29.md）
4) 本阶段主文档（整读）：
   · 阶段 0 → hymn_app/test/android/ui_action_test_cases.md（H、I 两节 + 顶部「覆盖状态」）
   · 阶段 1/2/3 → hymn_app/test/android/<piano|vocal|full>_ui_action_test_cases.md
5) git log --oneline -3 ; git status --short
6) adb devices ; adb root ; adb shell wm size ; adb shell wm density
```

**门禁（任一不满足 → 立即停下报告，不要开始构建/测试）**

- `git status --short` **为空**（脏树不得跑回归：结论必须绑定确定 commit）
- `HEAD ≥ d710986`
- `adb devices` 有 `device`；`adb root` 后 `adb shell id` = `uid=0(root)`
- 视口已复位：`adb shell wm size reset; adb shell wm density reset`

---

## 三、阶段 0：lite 补 H/I（13 条，**不需要素材**）

### 0.1 环境（必须是 lite 形态）

```powershell
cd hymn_app; $env:PUB_CACHE='E:\EchoHymn\external\pub-cache'
flutter build apk --release --flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=lite
cd ..
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite -Package com.echohymn.app.lite `
  -Apk hymn_app\build\app\outputs\flutter-apk\app-lite-release.apk -Fresh -Cases A01
# 确认形态：日志应为「抽样 10 首：钢琴=false / 人声=false / 扫描图=false → lite」
```

### 0.2 先补脚本（推荐：得到可重复、可归档的确定性证据）

在 `tools/android_ui_action_test.ps1` 新增用例函数，**复用现有 helper**：
`Open-Search` / `Search-Hymn`（ASCII 关键词）/ `Tap-SearchResult` / `Open-Settings` / `Open-MoreMenu` /
`Tap-Ui` / `Wait-Ui` / `Get-Ui` / `Find-Ui` / `Save-Shot` / `Check` / `Complete-Case` / `Skip-Case`。

| 用例 | 建议实现要点 |
| --- | --- |
| H01 | `Search-Hymn '249'` → 断言结果行含「249」，且定位/高亮存在 |
| H02 | **若未装中文输入法**：`Skip-Case 'H02' '需中文 IME（adb shell input text 不支持非 ASCII）'` |
| H03 | 同 H02（同上跳过并注明） |
| H04 | 点结果 → 断言回主界面且标题变该首（lite 语义=浏览，不播放） |
| H05 | `Search-Hymn 'zzz'` → 断言「未找到匹配的诗歌」空态（**用 ASCII 规避中文输入**） |
| H06 | 点「✕」→ 断言输入框清空、结果列表恢复（定位不被重置） |
| I01 | 进设置 → 5 套配色逐一点选，每套 `Save-Shot`；断言主题色节点变化（可用标题栏颜色取样或配色名高亮） |
| I02 | 3 档字号逐一切换；断言文本 bounds 高度递增（可用 `Get-LyricAreaMetrics` 同思路或设置页文本节点高度） |
| I03 | 点「数据导入」（单一入口，2026-12-06 起；旧的三分类按钮与「选择目录」已移除）→ 断言 `dumpsys activity activities` 出现 DocumentsUI → `input keyevent 4` 返回设置页 |
| I04 | 点「素材自检」→ 断言弹窗出现（总量 + 按类型三行）；lite（无素材）记「已校验 0 / 暂无导入记录 / 三类：完整 N 个 · 未导入」 |
| I05 | ⋮ →「用户手册」打开全屏手册 → 断言章节标题存在 → 返回 |
| I06 | ⋮ →「用户手册」滚到底 → 记录「关于」段的版本号与**形态文案**（lite 口径） |
| I07 | 返回主界面 → 断言设置已生效（改一个主题后回主界面验色）+ `state.json` 已落盘 |

> 断言失败的处置：**先怀疑脚本定位/等待不足**（加 `Wait-Ui`、延长 `SettleMs`），再怀疑产品；
> **禁止**为了让脚本通过而放宽期望值。若确认是产品问题 → 走 §六 NG 流程。

### 0.3 执行

```powershell
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite -Package com.echohymn.app.lite `
  -Cases H01,H02,H03,H04,H05,H06,I01,I02,I03,I04,I05,I06,I07 `
  -ReportPath hymn_app\test\android\reports\LITE_HI_TEST_REPORT_<yyyy-MM-dd>.md
```

若 H02/H03 走人工（模拟器软键盘 / 真机）：

- 人工步骤也要留证据：`_shots/android/lite/H02.png`、`H03.png` + 记录「输入了什么、命中几条」；
- 结果写 `OK/NG`，**不要写 N/A**（能人工做就不是不适用）；只有在"未装中文 IME 且本轮不做人工"时才写 `N/A + 原因`。

### 0.4 回填（三处，缺一不可）

1. `ui_action_test_cases.md`：H/I 的「实际结果」列填实测值；顶部「覆盖状态」由 `52 已执行 / 1 汇总 / 30 待测`
   更新为实际值（例如 13 条补齐后 → `65 已执行 / 1 汇总 / 17 待测`）。
2. `docs/Android/STATE.md`：把阻塞表「H（6）+ I（7）未覆盖」改为 ✅ 已补（附报告路径），或在未补完时写明缺口。
3. 会话日志：新增「任务：lite 补 H/I」段（提问/思路/结果）。

### 0.5 完成标志

- [ ] 形态日志 = `→ lite`
- [ ] 报告文件生成，13 条均有明确结果（H02/H03 若 N/A 必须写原因）
- [ ] `ui_action_test_cases.md` 无「待测（lite 可测）」残留
- [ ] `STATE.md` 阻塞表已更新
- [ ] 提交 `docs/test: lite 补 H/I 覆盖（OK x / NG y / N/A z）`，`git status` 干净

> ⚠️ **`I04`（素材自检）与 `I06`（关于页形态文案）会随形态变化**：阶段 0 只记录 **lite 口径**，
> 阶段 1/2/3 必须按各自形态**重测**并写进该形态文档（piano/vocal/full 的 I 组已包含这两条）。

---

## 四、阶段 1 / 2 / 3：形态轮（把 `<FORM>` 换成 `piano` / `vocal` / `full`）

### 4.1 形态与素材（**通道 A：应用内 SAF 导入**）

| 形态 | 需导入的包（`installer/output/android/`） | 体积 | **禁止导入** |
| --- | --- | --- | --- |
| `piano` | `piano-0-237` + `piano-238-474` + `scores-0-237` + `scores-238-474` | ≈1.63 GB | `vocal-*`（一导就变 full） |
| `vocal` | `vocal-0-237` + `vocal-238-474` + `scores-0-237` + `scores-238-474` | ≈1.40 GB | `piano-*`（一导就变 full） |
| `full` | 上述 6 包全导 | ≈2.55 GB | — |

### 4.2 步骤（每形态固定套路）

```powershell
# (1) 干净安装（不要 -Fresh 之外的重装；后续重装会清素材）
cd hymn_app; $env:PUB_CACHE='E:\EchoHymn\external\pub-cache'
flutter build apk --release --flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=lite
cd ..
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite -Package com.echohymn.app.lite `
  -Apk hymn_app\build\app\outputs\flutter-apk\app-lite-release.apk -Fresh -Cases A01

# (2) 推包 → 记录导入前文件数
adb push installer\output\android\<包>.zip /sdcard/Download/     # 逐包
adb shell 'find /data/data/com.echohymn.app.lite/files/Hymn_Downloads -type f | wc -l'

# (3) 应用内导入：⋮ → 设置 → 数据导入（压缩包）→ 逐包选 → 记「导入 N 个」与耗时
# (4) 导入后再记一次文件数（增量应 = 包内条目数 − 1 个 manifest）
# (5) 冷启动并断言形态
adb shell am force-stop com.echohymn.app.lite
# 形态日志必须出现：| 抽样 10 首：钢琴=<t/f> / 人声=<t/f> / 扫描图=<t/f> → <FORM>
adb shell 'grep "素材能力检测完成" /data/data/com.echohymn.app.lite/files/logs/app_*.log | tail -2'
```

### 4.3 执行（✅ 通用项 + ⛔ 手工项）

```powershell
# ✅ 通用项：用 lite 轮脚本跑（口径按该形态文档），报告名区分
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite -Package com.echohymn.app.lite `
  -Cases A02,A04,A05,B01,B02,B03,B04,B05,C01,C02,C03,C04,C05,C06,D01,D02,D03,D04,E04,F01,F02,F03,F04,F05,F06,F07,M01,M02,N01,N02,N03,N04,N05,O01,O02,O03,O04,O05,O06,O07 `
  -ReportPath hymn_app\test\android\reports\<FORM>_UI_TEST_REPORT_<yyyy-MM-dd>_auto.md
```

**⛔ 手工项**（按该形态文档的 ⛔ 行逐条做）：G 组（播放条）、K 组（播放/通知/焦点/替代/版本切换）、
H 组（点击结果即播放）、I 组（含 **I04 自检计数**、**I06 关于页形态文案** 按本形态重测）、
J 组（导入链路）、B06/C07/F08/E02/E03/E05b/M04/M05/N06/O08/L 组。

- 每条：操作 → `adb shell screencap -p /sdcard/<编号>.png` → `adb pull` 到 `_shots/android/<FORM>/<编号>.png` → 记录日志时间点。
- **不要**用 `-Round piano` / `-Round full` 冒充覆盖：其编排项（`L02/J07/J01/J04/J05`、`L03/K01~K03`）
  在脚本里**没有实现**，会被标 N/A。若本轮顺手实现了这些 `Case_*`，则在报告里写明"脚本已覆盖"。

### 4.4 回填

1. `docs/.../<FORM>_ui_action_test_cases.md`：「实际结果」列按实测填（NG 写「P0/P1 · 现象」）。
2. `ui_action_test_cases.md`：J/K/L 行改为「见 `<FORM>` 文档 + 一句话结论」或直接填 OK/NG（择一，保持全表一致）。
3. `STATE.md`：形态轮次行（OK/NG/N/A + 报告路径）+ 阻塞表对应行。

### 4.5 完成标志

- [ ] 形态日志与预期一致（`→ piano|vocal|full`）
- [ ] 导入证据：每包「导入 N 个」+ 文件数前后值 + 耗时
- [ ] 通用项报告 + 手工项截图齐全（至少覆盖该文档的 K/G/J/L 核心项）
- [ ] `adb logcat -d | Select-String 'RenderFlex overflowed|FATAL EXCEPTION|ANR in com.echohymn'` → 0 命中
- [ ] 报告/回填/STATE/会话日志/提交 全部完成，`git status` 干净

---

## 五、判定口径（所有阶段一致）

- 结果只有 **OK / NG / N/A**；N/A 必写原因，**不得**把"没做"写成 N/A。
- 证据优先级：`state.json`、应用日志（`files/logs/app_*.log`）**>** 语义树文本/bounds **>** 截图。
- 设备时钟是 **UTC**，应用日志时间比主机少 8 小时（写"日志时间点"时注明）。
- `M03`（删 `files/`）会重置应用日志，之后判据以语义树 / `state.json` 为准。
- `Case_A04` 会通过界面开关关掉「启动时显示本手册」、`Case_A05` 会兜底关掉自动弹出的手册 —— 都不是 bug。

## 六、NG 处置

1. 记「编号 · **P0/P1/P2** · 现象 · 截图 · 日志时间点」；
2. 回写 `docs/Android/STATE.md` 阻塞表（按分级）；**不宣布通过**；
3. **是否当场修由我（用户）决定** —— 不要自行扩大修复范围，尤其是 Windows 桌面行为与 UI 口径。

## 七、收尾（缺一不算完成）

1. 报告（含：结论 / 与 lite 基线对比 / NG 明细 / 遗留 / 环境与命令）；
2. 回填用例文档（主清单或形态文档）；
3. 回写 `STATE.md`；
4. 会话日志 `docs/sessions/<YYYY-MM>/<会话开始时间>.md`（`## 提问` / `## 解决思路` / `## 最终结果`；
   三要素：改了什么文件 / 验证了什么 / 遗留什么；>500 行或 >60KB 另起新卷）；
5. 提交：`docs/test: <阶段> <日期>（OK x / NG y / N/A z）`；`git status` 干净；
   核对 `release/auto-release-summary.log`（post-commit 钩子会发布 Windows/Android 产物）；
6. **installer 不在此流程内**（仅定版本打 tag 后跑 `tools/build_installer.ps1`）。

## 八、硬约束

- **零改动 Windows 桌面行为**（不动 `lib/platform/windows*` 与桌面布局）。
- 不新增应用依赖 / 权限；lite 必须保持**无播放条 / 无媒体会话 / 无通知权限**。
- 禁止改测试口径、放宽断言、只凭截图判 OK、在脏工作区跑回归。
- 改了 Dart 代码：`cd hymn_app; flutter analyze`（0 issue）+ `flutter test`（全绿）；只改 PowerShell/文档则不必。
- 若确需装 **ADBKeyboard** 之类测试工具来测中文输入：**先问我**（属环境变更，非项目依赖）。

## 九、四阶段 Checklist（逐项打勾）

```
阶段 0（lite 补 H/I）
[ ] lite 形态确认（→ lite）
[ ] Case_H01/H04/H05/H06 + Case_I01~I07 落地（H02/H03 按 §0.2 处理）
[ ] 13 条均有结果；报告 LITE_HI_TEST_REPORT_<日期>.md
[ ] 主清单「覆盖状态」更新，无「待测（lite 可测）」残留
[ ] STATE 阻塞表 H/I 行更新；会话日志；提交

阶段 1（piano）
[ ] 4 包通道 A 导入（≈1.63 GB）+ 形态日志 → piano
[ ] 通用项脚本报告 + 手工 K/G/J/L/B06/C07/F08/E05b/M04/N06/O08
[ ] 报告 PIANO_UI_TEST_REPORT_<日期>.md；回填；STATE；提交

阶段 2（vocal）
[ ] 4 包导入（≈1.40 GB）→ vocal；替代 11 首逐首可播（K07）
[ ] 播放条 👥（G06 出现 / G07 不出现）
[ ] 报告 VOCAL_UI_TEST_REPORT_<日期>.md；回填；STATE；提交

阶段 3（full）
[ ] 6 包导入（≈2.55 GB）→ full
[ ] 版本栏全尺寸单按钮（K08/K09/K10/N01/N02/N06；2026-12-23 用户口径：任何尺寸都不出现双按钮）
[ ] 版本切换与记忆（K08/K12/M05）、单版本 SnackBar（K10）、缺版静默替代（K13）
[ ] 报告 FULL_UI_TEST_REPORT_<日期>.md；回填；STATE；提交
```
