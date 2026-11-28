# Android UI 动作测试报告（2026-11-28）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**lite** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（71 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **65** 条：**OK 62** ／ **NG 0** ／ N/A 3
- **本轮无 NG。**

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
| E05 | 旧 `state.json` 残留 `displayMode=score/jianpu`（无扫描图） | 自动回退**歌词**，不显示「暂无简谱」空白页 | OK | [E05.png](../../_shots/android/E05.png)<br>断言全部通过 |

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

### H. 搜索页

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| H01 | 输入编号「249」 | 定位并高亮该首 | OK | [H01.png](../../_shots/android/H01.png)<br>断言全部通过（编号输入 → 精确单行（定位语义）） |
| H02 | 输入标题关键字 | 列出匹配结果 | OK | [H02.png](../../_shots/android/H02.png)<br>断言全部通过（可见 10 行 / 共 50 条 / 数算恩典 / 奇异恩典 / 恩典大过我罪愆） |
| H03 | 输入歌词片段 | 列出匹配结果（双高亮） | OK | [H03.png](../../_shots/android/H03.png)<br>断言全部通过（歌名命中 4 行 / 歌词命中 6 行 / 共 83 条） |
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
| I06 | 「关于」 | 显示版本号（1.9.12）与变体/形态信息 | OK | [I06.png](../../_shots/android/I06.png)<br>断言全部通过（关于：EchoHymn · 聆听赞美诗   v1.9.12（build 13） ｜ 形态：形态：读谱版（lite） · 无播放功能） |
| I07 | 返回 | 回到主界面，设置即时生效且已持久化 | OK | [I07.png](../../_shots/android/I07.png)<br>断言全部通过（主界面 #EEF8F2 / 重启后 #EEF8F2） |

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

（无）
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
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite
```

### 5.2 logcat 异常（overflow / FATAL）

```text
（无）
```

### 5.3 视觉复核汇总

（未启用：需 `DEEPSEEK_API_KEY` 或 `DASHSCOPE_API_KEY`，或使用了 `-NoVision`）

---

## 六、本轮结论补充（修复后的 lite 全量 65 条）

> 自动生成部分（一~五）来自脚本；本节与 §七/§八 为人工结论。

- **基线**：commit `5e132d9` + 本会话两项修复（§七）+ 自建 lite x64 包
  （`--flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=lite`，55.6 MB，2026-11-28 23:20）。
- **结果**：**65 条 → OK 62 / NG 0 / N/A 3**（1907 s，71 张截图）。
  - N/A = `E02` / `E03`（需 `scores-*` 扫描图包）+ `O08`（需音频形态）→ 归 **piano / vocal / full 形态轮**。
- **对比上一轮**：2026-11-28 lite 轮 52 条（等效 OK 49 / NG 0 / N/A 3）→ 本轮把 H/I 13 条并入编排后
  **新增 13 条全部 OK，原 52 条无回归**。
- **形态确认**：设备日志 `抽样 10 首：钢琴=false / 人声=false / 扫描图=false → lite`。
- **logcat 自查**：`RenderFlex overflowed|FATAL EXCEPTION|ANR in com.echohymn` → **0 命中**。
- **本轮关键补齐**（详见 §七）：
  - `I06`「关于」：`v1.8.5（build 1）` → **`v1.9.12（build 13）` + `形态：读谱版（lite） · 无播放功能`**
  - `H02`/`H03` 中文搜索：`恩典` → **共 50 条**（歌名命中 3 首在前：数算恩典 / 奇异恩典 / 恩典大过我罪愆，
    其余 47 首为歌词命中）；`平安` → **共 83 条**，可见行内**歌名命中 4 行 + 歌词命中 6 行同屏**（双通道命中）
- **计数自证**：两处页脚数字与库内统计一致（474 首库；`python + sqlite3` 直查 `tjc_hymn`：
  `恩典` 3 歌名 + 47 歌词、`平安` 4 歌名 + 79 歌词）。

## 七、本会话的两项修复

### 7.1 I06 · 关于页版本号与形态（方案 A：pubspec 单源，零新依赖）

- 新增 `tools/gen_app_version.ps1`：解析 `hymn_app/pubspec.yaml` 的 `version: 1.9.12+13` →
  生成 `hymn_app/lib/generated/app_version.dart`（`kAppVersion` / `kAppBuild`）；`-Check` 可校验一致性（CI/自检用）。
- `hymn_app/lib/screens/settings_page.dart`：「关于」改为读生成常量，并新增「形态」行
  （`AudioVariant.displayName` + id，lite 追加「无播放功能」）。该页在 `MediaCapabilityProbe.importTick`
  的 `ValueListenableBuilder` 内 → 导入素材后**免重启**刷新形态。
- 接入：`tools/build_android_release.ps1`（构建前生成）、`tools/publish_all.ps1`（发布前生成，post-commit 生效）。
- 验证：`flutter analyze` → **No issues found**；`flutter test` → **83/83 passed**；I06 单条复测 **OK**；
  全量轮 I06 **OK**（证据：`关于：EchoHymn · 聆听赞美诗   v1.9.12（build 13） ｜ 形态：读谱版（lite） · 无播放功能`）。

### 7.2 H02 / H03 · 中文输入通道（测试用无界面 IME）

- **结论（实测）**：`adb shell input text <中文>` 直接抛 `NullPointerException`；
  **ADBKeyboard 2.0 预编译包不可用** —— 它 targetSdk 33、动态注册广播未带 `RECEIVER_EXPORTED`，
  在 API 36 上收不到 `am broadcast`（`dumpsys activity` 无 `ADB_INPUT` 接收器，输入框始终为空）。
- **方案**：自建最小 IME `com.echohymn.adbime/.TestIme`（协议与 ADBKeyboard 兼容：
  `ADB_INPUT_TEXT` / `ADB_INPUT_B64` / `ADB_ACTION_SEARCH` / `ADB_CLEAR_TEXT`），
  源码与构建产物在 **`_shots/adbime_build/`（gitignored，不入库、不参与应用依赖）**；
  构建/安装/验证步骤见 `docs/Android/TRIAL_GUIDE.md` **§六**。
- 脚本新增 `Use-UnicodeIme` / `Restore-Ime` / `Send-UnicodeText` / `Search-HymnUnicode`；
  H02/H03 用完**立即还原系统输入法**（实测运行后 `default_input_method` = Gboard）。
  未安装该 IME 时 H02/H03 记 **N/A** 并写明原因。
- **判定说明**：高亮的「红/粗（歌名）」「主题色/粗（歌词）」是像素级样式，语义树读不到；
  因此以「歌名命中行 + 歌词命中行同屏 + 歌词窗口化（`…` 开头，保证关键字可见）」作为确定性证据。
- 收尾：ADBKeyboard（`com.android.adbkeyboard`）已卸载，设备仅保留可用的测试 IME。

## 八、遗留

1. **形态轮（piano / vocal / full）仍未跑**：J/K/L 与 `I04`（自检计数）、`I06`（形态文案）需按各形态重测
   （三份形态文档已包含这些条目）。
2. 测试 IME 属于**测试环境资产**（`_shots/` 下，不入库）：换机后需按 `TRIAL_GUIDE.md §六` 重建一次；
   是否需要把「构建脚本」也纳入 `tools/`（例如 `tools/build_test_ime.ps1`）待你定。
3. 附带观察（未改）：设置页素材说明的 `**…**` Markdown 星号原样外显；字号/谱面 chip 被撑成整行宽。


