# Android UI 动作测试报告（2026-11-28）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**lite** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（20 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **13** 条：**OK 10** ／ **NG 1** ／ N/A 2
- NG 清单（按严重度）：

| 编号 | 严重度 | 现象 | 截图 |
| --- | --- | --- | --- |
| I06 | P2 | 关于页版本号应为 1.9.12（实测：EchoHymn · 聆听赞美诗   v1.8.5（build 1））；关于页应显示变体/形态信息（实测：EchoHymn · 聆听赞美诗   v1.8.5（build 1））（关于文案：EchoHymn · 聆听赞美诗   v1.8.5（build 1）） | [I06.png](../../_shots/android/I06.png) |

## 二、OK / NG 明细

### H. 搜索页

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| H01 | 输入编号「249」 | 定位并高亮该首 | OK | [H01.png](../../_shots/android/H01.png)<br>断言全部通过（编号输入 → 精确单行（定位语义）） |
| H02 | 输入标题关键字 | 列出匹配结果 | N/A | 需中文 IME：adb shell input text 不支持非 ASCII；本轮未装 ADBKeyboard（硬约束要求先问用户） |
| H03 | 输入歌词片段 | 列出匹配结果（双高亮） | N/A | 同 H02：歌词片段为中文，需中文 IME（本轮不装测试输入法） |
| H04 | 点击结果（lite） | **浏览切换**（不播放） | OK | [H04.png](../../_shots/android/H04.png)<br>断言全部通过（第 249 首《灵洗各人》） |
| H05 | 输入不存在文字 | 显示「未找到匹配的诗歌」空态 | OK | [H05.png](../../_shots/android/H05.png)<br>断言全部通过（ASCII 关键词规避中文输入） |
| H06 | 点「✕」清空 | 保持当前定位与列表位置 | OK | [H06.png](../../_shots/android/H06.png)<br>断言全部通过（全屏搜索页：清空 → 占位态（无内嵌列表可恢复），定位不重置） |

### I. 设置页

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| I01 | 配色 5 套逐一点选 | 全界面即时换色（含抽屉/播放条/歌词区） | OK | 断言全部通过（晨光蓝=#F2F6FD / 暖阳金=#FCF4E0 / 静谧绿=#EEF8F2 / 典雅紫=#F1EBFA / 暗夜墨=#20252F） |
| I02 | 字号 3 档逐一切换 | 全界面等比缩放；源考正文差异明显 | OK | 断言全部通过（标准/大/特大 = 63/70/80 px） |
| I03 | 「数据导入」三个按钮 | 分别拉起系统文件选择器（扫描图 / 人声 / 钢琴） | OK | 断言全部通过（三个入口均拉起 DocumentsUI） |
| I04 | 点「素材自检」 | 弹出报告：已校验 / 正常 / 缺失 / 损坏 | OK | [I04.png](../../_shots/android/I04.png)<br>断言全部通过（已校验 0 / 正常 0 / 缺失 0 / 损坏 0；无记录提示=True） |
| I05 | 点「用户手册」 | 打开 9 节朴素手册 | OK | [I05.png](../../_shots/android/I05.png)<br>断言全部通过（可见章节 常见问题 / 打开与关闭手册 / 歌词、简谱与五线谱 / 设置 / 诗歌列表与歌单 / 数据导入 / 音频 / 阅读与浏览 / 主界面） |
| I06 | 「关于」 | 显示版本号（1.9.12）与变体/形态信息 | NG | [I06.png](../../_shots/android/I06.png)<br>**NG**：关于页版本号应为 1.9.12（实测：EchoHymn · 聆听赞美诗   v1.8.5（build 1））；关于页应显示变体/形态信息（实测：EchoHymn · 聆听赞美诗   v1.8.5（build 1））（关于文案：EchoHymn · 聆听赞美诗   v1.8.5（build 1）） |
| I07 | 返回 | 回到主界面，设置即时生效且已持久化 | OK | [I07.png](../../_shots/android/I07.png)<br>断言全部通过（主界面 #EEF8F2 / 重启后 #EEF8F2） |

## 三、NG 现象详情

### I06［P2］「关于」

- 预期：显示版本号（1.9.12）与变体/形态信息
- 实测：关于页版本号应为 1.9.12（实测：EchoHymn · 聆听赞美诗   v1.8.5（build 1））；关于页应显示变体/形态信息（实测：EchoHymn · 聆听赞美诗   v1.8.5（build 1））（关于文案：EchoHymn · 聆听赞美诗   v1.8.5（build 1））
- 截图：[I06.png](../../_shots/android/I06.png)

## 四、N/A 说明（当轮不适用）

| 编号 | 动作组合 | 原因 |
| --- | --- | --- |
| H02 | 输入标题关键字 | 需中文 IME：adb shell input text 不支持非 ASCII；本轮未装 ADBKeyboard（硬约束要求先问用户） |
| H03 | 输入歌词片段 | 同 H02：歌词片段为中文，需中文 IME（本轮不装测试输入法） |

## 五、附录

### 5.1 环境与命令

```powershell
adb devices
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite
```

### 5.2 logcat 异常（overflow / FATAL）

```text
（无）
```

### 5.3 视觉复核汇总

（未启用：需 `DEEPSEEK_API_KEY` 或 `DASHSCOPE_API_KEY`，或使用了 `-NoVision`）

---

## 六、结论补充（阶段 0：lite 补 H/I）

> 自动生成部分（一~五）来自脚本；本节为人工结论，绑定 **HEAD `7502c41`** + 本地构建 lite x64 包
> （`flutter build apk --release --flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=lite`，
> 55.6 MB / 58329770 字节，2026-11-28 21:14）。形态证据：设备日志
> `抽样 10 首：钢琴=false / 人声=false / 扫描图=false → lite`。

- **本轮目标**：补齐 H（搜索页 6 条）+ I（设置页 7 条）13 条覆盖缺口（原为「lite 可测但脚本未实现」）。
- **结果**：**OK 10 / NG 1（I06 · P2）/ N/A 2（H02/H03 需中文 IME）**，用时 411 s，截图 20 张。
- **合并口径（主清单 83 条）**：65 条已执行 = **OK 59 / NG 1 / N/A 5**（N/A = E02/E03/O08 + H02/H03）
  ｜1 条汇总（L01）｜17 条待测（J/K/L02~L04，形态轮）。
  对比 2026-11-28 lite 全量 52 条（等效 OK 49 / NG 0 / N/A 3）→ **无回归**；新增 1 个 P2 文案 NG。
- **判定方式（全部确定性证据）**：
  - H 组：语义树结果行（`249\n灵洗各人\n…` 单节点）/ 页脚「共 N 条结果」+ 应用日志
    `搜索（编号定位）`、`搜索命中浏览`、`关键字「zzz」→ 0 条`；
  - I01：**截图取色**（页面左侧留白 `x=15px`）逐套比对 `AppPalette.lyricsBg` 真值 → 5 套全部精确命中；
  - I02：设置页顶栏标题语义高度随字号档递增（63 → 70 → 80 px）+ `state.json.fontSizeLevel` + 应用日志；
  - I03：`dumpsys window | mCurrentFocus` 前台包不是本应用 + `dumpsys activity activities` 含 `documentsui`；
  - I04：对话框文本「已校验 0 个文件」/「正常 0 / 缺失 0 / 损坏 0」+「暂无导入记录…」，并校验
    `正常 + 缺失 + 损坏 = 已校验`；
  - I07：`state.json.appTheme=calmGreen` + 返回主界面与**重启后**取色均为 `#EEF8F2`。
- **logcat 自查**：`RenderFlex overflowed|FATAL EXCEPTION|ANR in com.echohymn` → **0 命中**。

### 6.1 脚本改动（`tools/android_ui_action_test.ps1`）

- 新增 `Case_H01/H02/H03/H04/H05/H06` 与 `Case_I01~I07`，以及 4 个可复用 helper：
  `Tap-SearchClear`（定位输入框内「✕」= EditText 右侧无文案 clickable 节点）、
  `Get-ShotPixelHex` / `Get-ColorDiff`（截图取色，`System.Drawing`）、
  `Get-BgSamplePoint`、`Select-ThemeChip` / `Move-ThemeRow` / `Reset-ThemeRow`（配色行横向滑动寻址）、
  `Get-SettingsTitleHeight`（字号档位测量的语义高度）。
- 报告分节新增 `H. 搜索页` / `I. 设置页`；NG 严重度表加 `I06 = P2`。
- `-Round lite` 的 52 条编排**未改**（保持既有基线），H/I 需显式 `-Cases`；是否并入全量待定。

### 6.2 首跑暴露的两处**脚本缺陷**（已修，非放宽断言）

| 用例 | 首跑现象 | 根因 | 修正 |
| --- | --- | --- | --- |
| I04 | 「关闭」可关闭对话框 → NG | 点「关闭」后未重新 `Get-Ui`，`Find-Ui` 读的是点击前的语义树 | 关闭后补 `Get-Ui`（断言内容不变） |
| I05 | 设置页含「用户手册」行 → NG | 该行在首屏之外，断言在滚动前执行 | 断言移到 `Tap-ScrollTo '^打开$'` 之后（断言内容不变） |

手工复核（不依赖脚本）：`adb input tap` 点「关闭」后重新 dump → 对话框消失、回到设置页 → 产品行为正确；
I05 首跑虽 NG，但 9 节章节已全部检出（说明功能正常）。修后 `-Cases I04,I05` 复测 **2/2 OK**（65 s），
再用修好的脚本重跑全部 13 条得到本报告。
另把 H06「输入框已清空」从 `$null -ne $edit` 收紧为「**必须存在且唯一** EditText 且文本为空」（防止控件被删时误判通过），
`-Cases I04,I05,H06` 复测 **3/3 OK**（99 s，`reports/LITE_HI_RETEST_2026-11-28.md`）。

## 七、NG 根因与修复选项（I06 · P2，**未修**，等你决定）

- **现象**：⋮ →「关于」打开的页面（实现上 = 设置页）底部文案为
  `EchoHymn · 聆听赞美诗   v1.8.5（build 1）`，**无变体/形态文案**；`dumpsys package` 的 `versionName=1.9.12`。
- **根因（确定性）**：`hymn_app/lib/screens/settings_page.dart` L739 硬编码字符串
  `'EchoHymn · 聆听赞美诗   v1.8.5（build 1）'`；全仓库无版本号单源常量（`grep '1.9.12|PackageInfo|appVersion'` → 0 命中），
  且 ⋮「关于」与「设置」共用同一页面（`home_screen.dart` L771-772 → `_openSettings()`），因此不存在独立的「关于」形态口径。
- **影响**：用户可见的版本信息陈旧（自 v1.8.5 起未更新）；形态（lite/piano/vocal/full）在关于页不可见。
  不影响功能与数据。
- **修复选项**（任一都**不改 Windows 桌面行为**）：
  - **A（推荐，零新依赖）**：`tools/` 里加一个从 `pubspec.yaml` 生成 `lib/generated/app_version.dart`
    （`const kAppVersion = '1.9.12'; const kAppBuild = 13;`）的小步骤，并在发布脚本/自检里校验与 pubspec 一致；
    关于页显示 `kAppVersion`，另按运行时形态（`AudioCapability` / `kHasAudio`）追加一行「形态：读谱（lite）」。
  - **B**：引入 `package_info_plus` 运行时读取（**新增依赖，需你批准**）。
  - **C（最小改动）**：仅把字符串改成 1.9.12 并补形态行；但下次发版会重演陈旧问题，不推荐单独采用。

## 八、附带观察（非本轮 NG，供参考；未做任何修改）

1. **设置页素材说明 Markdown 星号外露**：`settings_page.dart` L476/L479 的 `'导入会**复制**…'`、
   `'**本版本没有播放功能**，…'` 在 `Text` 中原样渲染成 `**…**`（截图 I03/I04 可见）。纯文案问题（P3/观感）。
2. **字号/谱面 chip 被撑成整行宽**：`_chip` 用 `Container(alignment: Alignment.center)`，在 `Wrap`
   的宽松约束下按 `maxWidth` 展开 → 手机上是「整行按钮」而非 Windows 的紧凑 chip（截图 `probe_settings_top.png`）。
   功能与命中区域均正常，属设计观感差异。
3. **H06 口径说明**：现行搜索为**全屏搜索页**（`search_page.dart`），无「内嵌结果列表」可恢复；
   清空后回到占位态「输入编号 / 歌名 / 歌词」，主界面定位不重置。用例文档原表述（"结果列表恢复"）沿用桌面语义，
   本轮按实际行为记录，**未改判定口径**。

## 九、遗留

1. **H02/H03（中文关键词）**：需中文 IME。三条路：装 ADBKeyboard（**属环境变更，需先问你**）/ 模拟器软键盘人工 /
   真机人工。本轮记 N/A 并注明原因。
2. **I04（素材自检计数）与 I06（关于页形态文案）随形态变化**：piano / vocal / full 轮必须**按各自形态重测**
   （三份形态文档 I 组已含这两条）。
3. **H/I 是否并入 `-Round lite` 全量**：本轮未改动 52 条编排，避免基线口径漂移；建议下一轮回归前由你决定
   （并入后 lite 全量 = 65 条）。
4. **I06 修复方式**待你选 A/B/C（见 §七）。


