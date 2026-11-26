# Android UI 复测报告（2026-11-26）

> 对象：2026-11-23 lite 轮查出的 **1×P0 + 4×P1**（`UI_TEST_REPORT_2026-11-23.md` §三）
> 依据：`hymn_app/test/android/ui_action_retest_cases.md`（R01~R07 + 回归抽查 + 随机动作 soak）
> 命令：`tools/android_ui_action_test.ps1`（确定性证据 = 语义树文本 / bounds / `state.json` / logcat）
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411×914dp（AVD `echohymn_phone36`，已 `adb root`）
> 被测包：`com.echohymn.app.lite` v1.9.12 —— 本地构建 x86_64 lite 变体
> （`flutter build apk --release --flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=lite`，55.6 MB）
> 截图：`_shots/android/`（`A0x/C0x/O0x.png` 已被本轮覆盖；另加 `retest_*`）

## 一、结论

| 关卡 | 结果 |
| --- | --- |
| 一、缺陷复测 R01~R07 | **全 OK（7/7）** |
| 二、关键路径回归抽查 | **全 OK（8/8，0 退化）** |
| 三、随机动作 soak（3 种子） | **全部通过**（无崩溃 / 无 `RenderFlex overflowed` / 均可复位） |
| 新 NG | **无** |

> 出口判定：本轮满足 `ui_action_retest_cases.md` §五 的三条通过标准 → **5 个缺陷全部关闭**。

## 二、缺陷复测（R01~R07）

| 编号 | 对应缺陷 | 动作 | 实际结果 | 状态 | 证据 |
| --- | --- | --- | --- | --- | --- |
| R01 | A05（**P0**） | 暖阳金 + 字号大 + `A+` 一次 + 展开左抽屉 → `force-stop`→启动，**连续 10 次** | 10/10 次 `state.json=EXIST`；`appTheme=warmGold`、`fontSizeLevel=medium`、`lyricScale=1.15`、`showLeft=True`、标题「第 1 首《颂赞独一真神》」、抽屉「展开」全部保持 | **OK** | `_shots/android/retest_R01_2026-11-26.log`、[retest_R01.png](../../../../_shots/android/retest_R01.png) |
| R02 | A04 | 设置→启动自动弹出手册 | 手册 **9 节**；新增第 4 节「阅读与浏览」插在「歌词、简谱与五线谱」之后，3 条文案（翻页条/左右滑、`A− / A+` 80%~200%、上一首/下一首）；无平台对比文案 | **OK** | [A04.png](../../../../_shots/android/A04.png)、[retest_A04_section.png](../../../../_shots/android/retest_A04_section.png) |
| R03 | C02 | 打开「诗歌列表」→ 点第 2 首 | 标题切「第 2 首《赞美圣父》」；**左抽屉自动收起**（语义树无 `诗歌列表`）；无「无音频文件」 | **OK** | [C02.png](../../../../_shots/android/C02.png) |
| R04 | C06 | 打开「诗歌列表」→ 点第 5 首 | 标题切「第 5 首」；**抽屉自动收起** | **OK** | [C06.png](../../../../_shots/android/C06.png) |
| R05 | O01 | 🔍 打开搜索 → 按**一次**返回 | 一次 BACK 即回主界面；当前诗歌定位不变（第 3 首）；日志 `搜索页：输入法被返回键收起 → 回到主界面` | **OK** | [O01.png](../../../../_shots/android/O01.png) |
| R06 | O07 | 第 7 首翻到第 2 节 → 横屏 → 竖屏 | 竖→横：曲目「第 7 首《万有齐颂主》」+ 节次「第 2 / 4 节」保持；横→竖：节次仍「第 2 / 4 节」 | **OK** | [O07.png](../../../../_shots/android/O07.png) |
| R07 | 回归（P0 关联面） | `-Cases A01,A02,A03,F02,F06,M01,M02,M03` | 8/8 OK（见 §三） | **OK** | `reports/UI_RETEST_RUN_2026-11-26_regression.md` |

### 2.1 R01 原始记录（10 次重启，`_shots/android/retest_R01_2026-11-26.log`）

```text
[1] state.json=EXIST theme=warmGold font=medium scale=1.15 showLeft=True title=第 1 首《颂赞独一真神》 drawer=展开
...
[10] state.json=EXIST theme=warmGold font=medium scale=1.15 showLeft=True title=第 1 首《颂赞独一真神》 drawer=展开
```

### 2.2 R05 根因与验证要点（补充确定性证据）

- 修复前取证：搜索页自动聚焦 → `dumpsys input_method` 显示 `mInputShown=true`；按一次 BACK 后 `mInputShown=false`
  且**仍停留在搜索页**（第一次 BACK 被输入法消费，需按两次）。
- 修复后：同一动作（IME 开）→ 一次 BACK → `main=True / searchOpenAfterBack=False / title=第 3 首《亚伯拉罕的神》`，
  日志 `[ACTION] 搜索页：输入法被返回键收起 → 回到主界面`。
- 反向保护：提交搜索（回车 / 输入法「搜索」键）时输入法自己收起，**不当作返回**（否则搜完页面会被关掉；
  本轮第一版曾踩到 → O07 定位失败）。已加 `_expectImeHide` 一次性标记（1 s 后作废）。

### 2.3 R03/R04 修复面确认（不改变既有语义）

- 仅**手机竖屏**（`width < 600dp` 且 `shortestSide < 600dp`）的覆盖层抽屉在选歌后自动收起；
- 横屏常驻 260dp 双栏、桌面三栏**保持常驻**（布局语义不同，行为零改动）；
- lite 仍为「浏览」语义：不播放、无「无音频文件」提示。

## 三、关键路径回归抽查（8 条）

```powershell
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite -Package com.echohymn.app.lite `
  -Cases A01,A02,A03,F02,F06,M01,M02,M03
```

| 编号 | 抽查项 | 预期 | 结果 | 覆盖的 G-* 项 |
| --- | --- | --- | --- | --- |
| A01 | 首启直接进主界面（无引导页） | 不出现「还没有导入诗歌数据」 | OK | G-A |
| A02 | 首屏结构 | 无模式行 / 无播放条 / 28dp 浏览条 + 翻页条 | OK | G-A / G-K |
| A03 | 首启不弹通知权限 | 无权限弹窗、未授予 `POST_NOTIFICATIONS` | OK | —（lite 红线） |
| F02 | 默认歌词字号留白 | 留白 ≤12% | OK | G-I |
| F06 | `A+` ×2 后重启 | `lyricScale` 递增并保持 | OK | G-I / R01 联动 |
| M01 | 改主题/字号/歌词字号/模式/锚点后重启 | 全部恢复 | OK | —（P0 关联面） |
| M02 | 写坏 `state.json` 后启动 | 回退默认、不崩 | OK | —（P0 关联面） |
| M03 | 删除 `files/` 后启动 | 自动重装 DB，可正常进入 | OK | —（P0 关联面） |

> 说明：本轮按工单只重跑上述 8 条（每条含多项断言）；其余 OK 项（B/C/D/E/G/N 等）沿用 2026-11-23 lite 轮结论，
> 未在本轮重跑 → 见 §六 遗留（发布前建议整轮 52 条回归）。

## 四、随机动作 soak（三种子）

| 种子 | 步数 | 用时 | 结论 | 产物 |
| --- | --- | --- | --- | --- |
| 20261123 | 200 | 333 s | **通过**（无崩溃 / 无 overflow / 可复位） | `_shots/android/soak_20261123_20261126-224521.md` |
| 20261124 | 300 | 446 s | **通过** | `_shots/android/soak_20261124_20261126-225325.md` |
| 20261125 | 300 | 455 s | **通过** | `_shots/android/soak_20261125_20261126-230118.md` |

```powershell
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Package com.echohymn.app.lite -RandomActions 200 -Seed 20261123
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Package com.echohymn.app.lite -RandomActions 300 -Seed 20261124
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Package com.echohymn.app.lite -RandomActions 300 -Seed 20261125
```

- 判定口径：进程存活 + 无 `A RenderFlex overflowed` + 每 10 步可复位到主界面（BACK 退后台只记录）。
- 三份记录里「第 N 步后应用退到后台（已复位）」均为随机动作点到系统返回导致的正常退后台，不计负。
- 收尾核查：`adb logcat -d` 过滤 `RenderFlex overflowed|FATAL EXCEPTION|ANR in com.echohymn` → **0 命中**。

## 五、本轮修复与验证的对应关系

| 缺陷 | 修复文件 | 关键改法 | 验证 |
| --- | --- | --- | --- |
| A05（P0） | `lib/services/app_state_service.dart` | ① 临时名唯一 `state.json.<pid>_<micros>.tmp`；② rename 失败**不删目标**、重试 3 次后放弃本次写入；③ 写队列改 **static 进程级**；④ `updateManualOnStart` 共用同一原子写；⑤ 字段/默认值不变（旧 `state.json` 兼容、损坏回退默认） | R01 10 次重启 + A05 + M01/M02/M03 + 新增单测 7 条（`test/app_state_service_test.dart`，含「并发写 30 次后文件仍存在」） |
| C02/C06 | `lib/screens/home_screen.dart` | `_onPlayback` 中：手机竖屏（覆盖层抽屉）选歌后 `_showLeft=false` 并保存 | C02 / C06 |
| O01 | `lib/screens/search_page.dart` | `WidgetsBindingObserver.didChangeMetrics` 监听输入法收起 → 视为一次返回并 `maybePop`；提交搜索的收起用 `_expectImeHide` 排除；切后台/已在返回途中不误触发 | O01（+ 搜索路径 B03/O07 未回归） |
| O07 | `lib/screens/home_screen.dart` | `HymnDisplay` 加固定 `GlobalKey`：竖屏 `Positioned.fill` ↔ 横屏 `Row`→`Expanded` 换父时搬移同一 Element（State 不重建），`_page` 保留 | O07（竖→横→竖） |
| A04（P1） | `lib/widgets/android_manual_sections.dart` | 新增第 4 节「阅读与浏览」（3 条：翻页条/左右滑、`A− / A+` 80%~200%、上一首/下一首），音频形态同样适用；只讲有什么/怎么用 | A04（9 节 + 无平台对比文案） |

## 六、遗留与风险

1. **未整轮回归**：本轮只重跑 8 条回归抽查；B/C/D/E/G/N 系列沿用 2026-11-23 结论。发布前建议整轮 52 条（`-Round lite` 全量）再跑一次。
2. **真机走查（arm64）**：本轮为模拟器 x86_64 lite 变体；`release/` 的 arm64 正式包仍需真机确认（SAF 选包 / 素材自检 / 通知栏）。
3. **O01 实现方式**：依赖「输入法收起 = 用户按了返回」这一 Android 行为；已用 `_expectImeHide`（提交搜索）+ 生命周期判断兜底。
   若后续换输入法出现异常收起，可复核（备选方案：搜索页不自动聚焦）。
4. **日志覆盖**：`files/logs/app_<日期>.log` 会被 M03（删除 `files/`）重置，故动作日志只保留 M03 之后的片段；
   确定性证据以语义树 / `state.json` 为准。
5. **测试脚本口径修正（未放宽断言）**：
   - `Case_A04` 的 `$titles` 白名单加入新章节名「阅读与浏览」；总数断言仍为 `-eq 9`，并新增「第 4 节已出现」断言；
   - `Case_A04` 改为**点界面开关**关闭「启动时显示本手册」（原来直接写 `state.json`，会被内存偏好覆盖 → A05 启动被自动弹出的手册遮挡）；
   - `Case_A05` 在断言前，若手册被自动弹出则先按一次返回关掉（断言口径不变）。
6. **既有观察项（本轮不改）**：横屏 + 特大字号需纵向滚动、320dp 顶栏需横向滑动（`STATE.md` 已记录的观感项）。

## 七、附录

### 7.1 本轮运行产物

| 文件 | 说明 |
| --- | --- |
| `reports/UI_RETEST_RUN_2026-11-26_defects.md` | 缺陷复测 6 条（A04/A05/C02/C06/O01/O07）→ OK 6 / NG 0 |
| `reports/UI_RETEST_RUN_2026-11-26_regression.md` | 回归抽查 8 条 → OK 8 / NG 0 |
| `_shots/android/ui_action_results_lite_20261126-223319.csv` / `-223937.csv` | 两条运行的结果明细 |
| `_shots/android/soak_2026*_2026*.md` | 三种子 soak 记录 |

### 7.2 环境与基线

```text
构建：PUB_CACHE=E:\pub-cache；--flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=lite
adb root 已开（读写 /data/data/com.echohymn.app.lite/files/state.json）
基线：flutter analyze 0 issue；flutter test 83/83 通过（含新增 app_state_service_test 7 条）
```
