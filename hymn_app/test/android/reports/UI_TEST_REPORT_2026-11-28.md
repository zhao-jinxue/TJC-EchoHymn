# Android UI 动作测试报告（2026-11-28）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**lite** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（49 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **52** 条：**OK 48** ／ **NG 1** ／ N/A 3（用时 **1414 s**，截图 49 张）
- **当轮（首跑）结论：不通过** —— 期望 `OK 49 / NG 0 / N/A 3` 未达成，剩余 1 条 NG（E05）。
- **同日修复闭环（2026-11-28 当天）**：E05 已按**方案 A** 修复 → 复测 **6/6 OK**（E05/E01/E04/F02/M01/O01），
  证据 `UI_RETEST_RUN_2026-11-28_e05_fix.md` + 独立取证（设备日志 `[UI] 显示模式不可用 → 回退歌词并回写状态`，
  `state.json` 由 `jianpu` → `lyrics`）。**修复后等效全量口径：OK 49 / NG 0 / N/A 3**（其余 46 条未变化）。
- **基线 commit**：`b6b76d3`（首跑）；修复提交见 `git log`（`fix(android): E05`）。
  首跑被测包 = 本地构建 lite x64（`--flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=lite`，55.6 MB）。
- 崩溃/溢出自查：`RenderFlex overflowed | FATAL EXCEPTION | ANR in com.echohymn` → **0 命中**。

### 1.1 与 2026-11-23 基线对比（期望 43+6 → 49+0，实测 48+1）

| 项 | 2026-11-23 | 2026-11-28（本轮） | 变化 |
| --- | --- | --- | --- |
| OK | 43 | **48** | +5 |
| NG | 6 | **1** | −5 |
| N/A | 3 | 3 | 0 |

- **已修缺陷全部保持修复**（本轮全量重跑确认）：A04（手册 9 节）、A05（`state.json` 持久化）、
  C02 / C06（选歌后抽屉自动收起）、O01（搜索页返回）、O07（旋屏保留节次）→ **6 条均 OK**。
- **本轮新增 1 条 NG**：E05。**不是新引入的代码回归** —— 该断言在 2026-11-23 被 A05 的 P0
  （启动后 `state.json` 被删 → `Get-StateObject` 为空 → `if ($state)` 分支跳过）**掩盖**；
  A05 修好后 `state.json` 得以保留，才暴露出「回退只在渲染层、未回写状态」这一旧缺口。

| 编号 | 严重度 | 现象 | 截图 |
| --- | --- | --- | --- |
| E05 | P1（脚本默认分级）／**实际影响 P2** | 界面正确回退歌词，但 `state.json` 的 `displayMode` 仍为 `jianpu`（未回写）**→ 当日已修（方案 A），复测 OK** | [E05.png](../../_shots/android/E05.png) |

### 1.2 遗留

1. ~~E05 待定~~ → **已修（2026-11-28，方案 A）**：渲染期检测到模式不可用时 post-frame 一次性
   `onModeChanged('lyrics')` 回写，防重复/防递归（`hymn_display.dart` → `_isModeAvailable` /
   `_scheduleLyricsFallback`）；`flutter analyze` 0 issue、`flutter test` 83/83；E05 复测 OK。
2. E02 / E03（需 `scores-*` 扫描图包）、O08（需音频形态）→ 留待 piano / full 轮
   （**已实证可在模拟器本地构造形态，见 §6.2**）。
3. 发布前仍需：arm64 真机走查（含 SAF 选包 / 素材自检 / 通知栏卡片）。

## 二、OK / NG 明细

### A. 启动与首启（lite 无素材）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| A01 | 安装主体 APK 后首次启动 | 直接进入主界面（**不出现**「还没有导入诗歌数据」引导页） | OK | [A01.png](../../_shots/android/A01.png)<br>断言全部通过 |
| A02 | 观察首屏结构 | 顶栏（≡ / 第 1 首《名称》 / 🔍 / ⋮）+ **歌词区无诗歌名称** + 翻页条 + **28dp 浏览条**；**无模式行、无播放条** | OK | [A02.png](../../_shots/android/A02.png)<br>断言全部通过 |
| A03 | 首启通知权限 | **不弹**权限请求（lite 不初始化媒体会话） | OK | [A03.png](../../_shots/android/A03.png)<br>断言全部通过 |
| A04 | 「启动时显示本手册」为开 | 自动弹出用户手册；内容为 **9 节朴素说明**（无「Android 版没有…」类对比） | OK | [A04.png](../../_shots/android/A04.png)<br>断言全部通过（可见章节 9） |
| A05 | 杀进程后重启 | 恢复上次曲目 / 配色 / 字号档 / 歌词字号（`lyricScale`）/ 抽屉状态 | OK | [A05.png](../../_shots/android/A05.png)<br>断言全部通过（picker=True） |

### B. 顶栏

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| B01 | 点击左上 ≡ | 左抽屉展开（84% 屏宽），显示三 Tab | OK | [B01.png](../../_shots/android/B01.png)<br>断言全部通过 |
| B02 | 观察标题 | 仅「第 N 首《名称》」，**无「浏览 ·」等前缀** | OK | [B02.png](../../_shots/android/B02.png)<br>断言全部通过 |
| B03 | 点击 🔍 | 打开搜索页（全屏） | OK | [B03.png](../../_shots/android/B03.png)<br>断言全部通过 |
| B04 | 点击 ⋮ | 菜单 = 诗歌源考 / 设置 / 关于（三项） | OK | [B04.png](../../_shots/android/B04.png)<br>断言全部通过 |
| B05 | 超长标题 | 单行省略号，不换行、不溢出 | OK | [B05.png](../../_shots/android/B05.png)<br>断言全部通过（目标 296_b / 实见 第 3 首《亚伯拉罕的神》 / 原视口 1080x2400） |

### C. 左抽屉三 Tab（lite）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| C01 | 打开「诗歌列表」 | 显示 474 首、每页 35 首、页码「第 1/14 页」 | OK | [C01.png](../../_shots/android/C01.png)<br>断言全部通过（行数 19） |
| C02 | 点击第 2 首 | **浏览切换**（标题/歌词/节数更新），**不弹「无音频文件」** | OK | [C02.png](../../_shots/android/C02.png)<br>断言全部通过 |
| C03 | 点击「下一页」/「上一页」 | 页码与列表联动；首/末页按钮禁用 | OK | [C03.png](../../_shots/android/C03.png)<br>断言全部通过 |
| C04 | 「默认歌单」展开一级分类 → 点二级 | 显示该目录诗歌；标题栏出现目录名 + 返回箭头 | OK | [C04.png](../../_shots/android/C04.png)<br>断言全部通过（一级分类 哈利路亚，赞美圣父！阿们，阿们，哈利路亚！） |
| C05 | 「我的歌单」→ 新建 / 改名 / 删除 | 弹窗正常；删除有二次确认；列表即时刷新 | OK | [C05.png](../../_shots/android/C05.png)<br>断言全部通过 |
| C06 | 选择诗歌后 | 左抽屉自动收起 | OK | [C06.png](../../_shots/android/C06.png)<br>断言全部通过 |

### D. 右抽屉（诗歌源考）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| D01 | ⋮ →「诗歌源考」 | 抽屉展开（约 92% 屏宽），标题「诗歌源考」+ 正文 | OK | [D01.png](../../_shots/android/D01.png)<br>断言全部通过 |
| D02 | 切字号档（标准 / 大 / 特大） | 正文与标题**明显变大**（约 14 / 17.6 / 22sp），**不超出屏幕** | OK | [D02.png](../../_shots/android/D02.png)<br>断言全部通过（标准 55 / 大 70 / 特大 89） |
| D03 | 长源考内容上下滚动 | 可滚动，文字不被裁切 | OK | [D03.png](../../_shots/android/D03.png)<br>断言全部通过（Y 365→323） |
| D04 | 点抽屉外遮罩 | 抽屉关闭，回到主界面 | OK | [D04.png](../../_shots/android/D04.png)<br>断言全部通过 |

### E. 显示模式（含「曲谱」屏蔽）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| E01 | lite 无素材 | **无模式行**（简谱 / 五线谱按钮都不出现） | OK | [E01.png](../../_shots/android/E01.png)<br>断言全部通过 |
| E02 | 导入 `scores-*` 后（免重启） | 出现「歌词 / 简谱 / 五线谱」三按钮（**无「曲谱」**） | N/A | 需导入 scores-* 扫描图包（lite 轮无素材） |
| E03 | 点「简谱」/「五线谱」 | 显示该首扫描图；双指缩放、单指拖动、双击复位 | N/A | 需导入 scores-* 扫描图包（lite 轮无素材） |
| E04 | 观察模式按钮列表 | **任何形态都不出现「曲谱」**（该模式仅 Windows） | OK | [E04.png](../../_shots/android/E04.png)<br>断言全部通过 |
| E05 | 旧 `state.json` 残留 `displayMode=score/jianpu`（无扫描图） | 自动回退**歌词**，不显示「暂无简谱」空白页 | NG | [E05.png](../../_shots/android/E05.png)<br>**NG**：界面已回退歌词（「第 1 / 3 节」），但 `state.json` 的 `displayMode` 仍为 `jianpu`（未回写）→ 见 §三 |

### F. 歌词页

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| F01 | 观察歌词区顶部 | **不显示诗歌名称**（只有歌词行） | OK | [F01.png](../../_shots/android/F01.png)<br>断言全部通过 |
| F02 | 默认字号（`lyricScale=1.0`） | 歌词上下留白 ≤ 约 10%，字号明显大于 13sp 时代 | OK | [F02.png](../../_shots/android/F02.png)<br>断言全部通过（上 6.5% / 下 1.6%） |
| F03 | 翻页条 | 「＜ 第 N / M 节 ＞」紧凑（热区 32dp），不遮挡歌词 | OK | [F03.png](../../_shots/android/F03.png)<br>断言全部通过 |
| F04 | 点「自动 / 手动」 | 图标与文案切换；自动模式随播放进度翻节 | OK | [F04.png](../../_shots/android/F04.png)<br>断言全部通过（手动 → 自动） |
| F05 | 点 `A+` / `A−` | 字号按 15% 步进放大/缩小（0.8~2.0），即时生效 | OK | [F05.png](../../_shots/android/F05.png)<br>断言全部通过 |
| F06 | 连续点 `A+` 两次后重启 | `state.json` 的 `lyricScale` 递增（如 1.30），重启保持 | OK | [F06.png](../../_shots/android/F06.png)<br>断言全部通过 |
| F07 | 长句（>30 字） | 自动折行，**无横向溢出**；字号按折行后高度填满 | OK | [F07.png](../../_shots/android/F07.png)<br>断言全部通过（歌词块 2 节点 / 填充 88.9%） |

### G. 底部浏览条（lite）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| G01 | 观察浏览条高度 | 约 **28dp**（不高于歌词翻页条） | OK | [G01.png](../../_shots/android/G01.png)<br>断言全部通过 |
| G02 | 点「下一首」 | 切到第 2 首：标题、歌词、节数同步；无报错 | OK | [G02.png](../../_shots/android/G02.png)<br>断言全部通过（第 1 首《颂赞独一真神》 → 第 2 首《赞美圣父》） |
| G03 | 点「上一首」 | 回到上一首；第 1 首时循环到最后一首 | OK | [G03.png](../../_shots/android/G03.png)<br>断言全部通过（末首编号 469） |
| G04 | 浏览条中间文字 | 显示「第 N 首《名称》」，过长省略号 | OK | [G04.png](../../_shots/android/G04.png)<br>断言全部通过 |

### M. 持久化与容错

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| M01 | 改主题/字号/歌词字号/模式/锚点后重启 | 全部恢复 | OK | [M01.png](../../_shots/android/M01.png)<br>断言全部通过 |
| M02 | 故意写坏 `state.json` 后启动 | 回退默认状态，**不崩溃** | OK | [M02.png](../../_shots/android/M02.png)<br>断言全部通过 |
| M03 | 删除 `files/` 数据目录后启动 | 自动重装 DB + 样本素材（或按无素材形态进入） | OK | [M03.png](../../_shots/android/M03.png)<br>断言全部通过 |

### N. 尺寸与横竖屏

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| N01 | `wm size 640x1280 / density 320`（320×640） | 顶栏/翻页条不重叠；按钮可横向滑动 | OK | [N01.png](../../_shots/android/N01.png)<br>断言全部通过（320×640） |
| N02 | `720x1600 / 320`（360×800） | 无 overflow；音频按钮合并 | OK | [N02.png](../../_shots/android/N02.png)<br>断言全部通过（360×800） |
| N03 | `1440x3200 / 480`（480×1067） | 无 overflow；双音频按钮 | OK | [N03.png](../../_shots/android/N03.png)<br>断言全部通过（480×1067） |
| N04 | `2400x1080 / 420`（横屏 914×411） | 双栏；歌词可滚动；翻页条不遮挡 | OK | [N04.png](../../_shots/android/N04.png)<br>断言全部通过（914.3x411.4dp） |
| N05 | 各尺寸 × 三档字号 | 无 `RenderFlex overflowed`（日志断言） | OK | [N05.png](../../_shots/android/N05.png)<br>断言全部通过（3 尺寸 × 3 档） |

### O. 返回栈与系统交互

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| O01 | 搜索页按返回 | 回到主界面（保留定位） | OK | [O01.png](../../_shots/android/O01.png)<br>断言全部通过 |
| O02 | 设置页按返回 | 回到主界面 | OK | [O02.png](../../_shots/android/O02.png)<br>断言全部通过 |
| O03 | 手册按返回 / 点空白 | 关闭手册 | OK | [O03.png](../../_shots/android/O03.png)<br>断言全部通过 |
| O04 | 左抽屉打开时按返回 | 只关抽屉，不退出主界面 | OK | [O04.png](../../_shots/android/O04.png)<br>断言全部通过 |
| O05 | 右抽屉打开时按返回 | 只关抽屉 | OK | [O05.png](../../_shots/android/O05.png)<br>断言全部通过 |
| O06 | 主界面按返回 | 退到后台（不杀进程；通知栏卡片保留） | OK | [O06.png](../../_shots/android/O06.png)<br>断言全部通过 |
| O07 | 旋屏（竖↔横） | 布局切换，当前诗歌/节数/播放状态不丢 | OK | [O07.png](../../_shots/android/O07.png)<br>断言全部通过（第 2 / 4 节） |
| O08 | 息屏 30 分钟（有音频） | 不断音、不被杀（`dumpsys` 进程仍在） | N/A | 需音频形态（lite 无播放能力 / 无前台服务） |

## 三、NG 现象详情

### E05［P1 · 实际影响 P2］旧 `state.json` 残留 `displayMode=score/jianpu`（无扫描图）

- 预期：自动回退**歌词**，不显示「暂无简谱」空白页
- 实测（三条断言）：
  1. ✅ 未显示「暂无简谱」空白页
  2. ✅ 翻页条为「第 1 / 3 节」→ 内容层已回退歌词
  3. ❌ `state.json` 的 `displayMode` 仍为 **`jianpu`**（未回写 `lyrics`）
- **可复现**：`-Cases E05` 单独重跑 → **NG 1 / 14 s**（`UI_TEST_REPORT_2026-11-28_e05_repro.md`），
  非偶发、与用例顺序无关。
- 截图：[E05.png](../../_shots/android/E05.png)（画面为正常歌词页 + 「第 1 / 3 节」，用户**看不到**异常）。
- 根因（代码级，确定性证据）：
  - `hymn_app/lib/widgets/hymn_display.dart` L595-604：`jianpu` / `staff` 在
    `!Platform.isWindows && !AudioCapability.hasScores` 时 **直接 `return _buildLyrics(hymn)`** —— 只换渲染内容，
    `_mode` 不变；
  - 同一文件 L549 `widget.onModeChanged?.call(mode.name)` 是**唯一**回写入口，仅由 `_setMode`（用户点模式按钮）触发；
  - 于是 `home_screen.dart` L1201-1204 的 `_currentDisplayMode` 仍为 `jianpu`，`_saveState()` 把 `jianpu` 原样写回。
- 为何 2026-11-23 判 OK：当日 A05 为 P0（启动后 `state.json` 被删除），脚本 L1154 `if ($state)` 取不到对象 →
  第 3 条断言被**跳过**；A05 修好后该断言才真正生效（**旧缺口被 P0 掩盖，非新回归**）。
- 影响评估：
  - lite 形态**用户不可见**（无模式行、内容正确、翻页正确）；
  - 潜在影响：① `state.json` 与实际形态不一致（诊断易误判）；② 用户后续导入扫描图包/升级为 piano·full 形态后，
    应用会**直接进入「简谱」**而非歌词（回退状态被「固化」）。
- 修复选项（**本轮未改，待定**）：
  - A. `HymnDisplay` 在渲染期检测到回退时用一次 post-frame `onModeChanged('lyrics')` 回写（最小改动，但要防重建递归）；
  - B. `home_screen` 加载 `state.json` 后按能力检测（`AudioCapability.hasScores` / `Platform.isWindows`）**前置归一化**
    （更彻底，且覆盖「启动即落盘」场景，改动集中在状态装载处）。
- **修复记录（2026-11-28 当日，采用方案 A）**：见 §6.1；复测 6/6 OK（`UI_RETEST_RUN_2026-11-28_e05_fix.md`）。

## 四、N/A 说明（当轮不适用）

| 编号 | 动作组合 | 原因 |
| --- | --- | --- |
| E02 | 导入 `scores-*` 后（免重启） | 需导入 scores-* 扫描图包（lite 轮无素材） |
| E03 | 点「简谱」/「五线谱」 | 需导入 scores-* 扫描图包（lite 轮无素材） |
| O08 | 息屏 30 分钟（有音频） | 需音频形态（lite 无播放能力 / 无前台服务） |

## 五、附录

### 5.1 环境与命令

```powershell
adb devices
adb root
cd hymn_app; $env:PUB_CACHE='E:\pub-cache'
flutter build apk --release --flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=lite
cd ..
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite `
  -Package com.echohymn.app.lite `
  -Apk hymn_app\build\app\outputs\flutter-apk\app-lite-release.apk `
  -Fresh
# E05 单条复现
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite -Package com.echohymn.app.lite -Cases E05 `
  -ReportPath hymn_app\test\android\reports\UI_TEST_REPORT_2026-11-28_e05_repro.md
```

> 基线 commit `b6b76d3`；本机模拟器为 x86_64，故使用本地构建的 lite x64 变体（arm64 正式包不可用）。

### 5.2 logcat 异常（overflow / FATAL）

```text
（无）
```

### 5.3 视觉复核汇总

（本轮未启用视觉复核：`DEEPSEEK_API_KEY` / `DASHSCOPE_API_KEY` 未注入，脚本自动跳过；判定全部依赖确定性证据
—— 语义树文本 / bounds / `state.json` / logcat。）


## 六、修复记录与形态实证（同日补记 2026-11-28）

### 6.1 E05 修复（方案 A · 渲染期回退回写）

- **改动文件**：`hymn_app/lib/widgets/hymn_display.dart`
  - 新增 `_isModeAvailable(mode)`：`lyrics` 恒可用；`score` 仅 Windows；`jianpu`/`staff` 需 Windows 或
    `AudioCapability.hasScores`；
  - 新增 `_scheduleLyricsFallback(from)`：不可用时 **post-frame 一次性** `_mode = lyrics` + `_page = 0` +
    `widget.onModeChanged('lyrics')` + 日志（`_modeFallbackPending` 防重复/防递归；用户显式切模式时复位）；
  - `_buildContent` 收敛为单点判定（原两处内联 `if (!Platform.isWindows && !hasScores)` 删除）。
- **Windows 零行为变化**：Windows 下 `score`/`jianpu`/`staff` 仍全部可用（`_isModeAvailable` 对
  `Platform.isWindows` 恒 true），不触达回退分支。
- **静态/单测**：`flutter analyze` → **No issues**；`flutter test` → **83/83 通过**。
- **UI 复测**：`-Cases E05,E01,E04,F02,M01,O01` → **OK 6 / NG 0**
  （`UI_RETEST_RUN_2026-11-28_e05_fix.md`）。
- **独立取证（不经脚本，手工复现）**：
  1. 写入 `state.json`：`{"displayMode":"jianpu", ...}` → 冷启动；
  2. 设备日志（UTC，比主机 −8h）：`[2026-11-28 10:09:35.491] [INFO ] [UI] 显示模式不可用 → 回退歌词并回写状态`；
  3. `cat files/state.json` → `"displayMode": "lyrics"`（回写生效）。

### 6.2 形态实证：**同一个 lite APK 导入素材即变 piano**（无需换包/真机）

- **机制**：UI 形态 = 运行时能力检测（`MediaCapabilityProbe.detectAndApply`，抽样前十首判断
  `Hymn_Downloads/...` 下是否存在 `鋼琴`/`人聲`/扫描图文件）→ `full` / `piano` / `vocal` / `lite`；
  Gradle flavor 只决定 **applicationId** 与打包进 `assets/media` 的内置样本，**不裁剪 UI 代码**。
- **实测步骤**（2026-11-28）：
  1. `piano-0-237.zip` 取前 10 首 → 推入设备 → 设备端 `unzip` 到
     `/data/data/com.echohymn.app.lite/files/Hymn_Downloads/<目录>/<编号>_鋼琴版.m4a` → `chown` 成 app uid；
  2. 冷启动 → 日志 `素材能力检测完成 | 抽样 10 首：钢琴=true / 人声=false / 扫描图=false → piano`；
  3. UI 立即变成钢琴版形态：顶部出现模式行「♪ 歌词」，底部由 28dp 浏览条换成**播放条**
     （进度条 + 上一首/播放/下一首）—— 截图 `_shots/android/piano_form_probe.png`。
- **复原**：删除 `files/Hymn_Downloads` → 冷启动 → `钢琴=false / 人声=false / 扫描图=false → lite`（已复原）。
- **推论**：`piano` / `vocal` / `full` 与「扫描图（E02/E03）」**都能在模拟器上本地构造并验证**；
  真机只需补「真实音频设备 / 来电抢占 / 厂商省电杀后台」等体验项。
  具体命令见 `docs/Android/TRIAL_GUIDE.md` §六。

