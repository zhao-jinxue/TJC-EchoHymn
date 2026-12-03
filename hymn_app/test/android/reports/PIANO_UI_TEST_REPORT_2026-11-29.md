# Android piano 轮测试报告（2026-11-29 · **本轮完成**）

> 基线 commit `3dd4df5`（HEAD，≥ P0 修复 `cdcead4`）｜ 设备 `emulator-5554`（Android 16 / 1080x2400 / 420dpi）
> 被测包：`com.echohymn.app.lite` v1.9.12（**lite 构建变体** + 运行时能力检测 → **piano**）
> 用例：`hymn_app/test/android/piano_ui_action_test_cases.md`（编号沿用 `ui_action_test_cases.md`）
> 导入通道：**A（应用内 SAF）** —— 真实用户路径（设置 → 数据导入（压缩包））

## 〇、结论

| 项 | 结果 |
| --- | --- |
| 形态 | **piano 达成**：4 个包全部导入（1421 文件），冷启动 `钢琴=true / 人声=false / 扫描图=true → piano` |
| 判定 | 可判定 **72 条** → **OK 65 / NG 2 / N/A 5**（其余 12 条属本轮范围外，见 §八） |
| 崩溃 | **0**（`FATAL EXCEPTION` 0 命中；上一轮的 P0 导入崩溃已验证修复） |
| 溢出 | **0**（`RenderFlex overflowed` 0 命中，含 5 视口 × 3 档字号） |
| 编号 NG | **K07**（P1，249 替代音频缺失）· **O07**（P2，旋屏后播放条进度显示归零）——**均已于 2026-12-01 修复并复测 OK** |
| 非编号缺陷 | **NG-3** 导入进度框不关闭（P1）· **NG-4** 249 替代音源被规则丢弃（P1，含 K07）· **NG-5** 旋屏后播放条进度显示归零（P2，含 O07）· **NG-6** 设置页播放开关置灰 + 陈旧文案（P2）· **NG-7** 冷启动进「五线谱」时模拟器 ANR（P1，待复现定性） |
| 结论口径 | **不宣布整轮通过**：K07 属功能缺失、NG-3 影响导入收尾交互；是否修由用户决定 |
| **修复轮 A 组（2026-12-01）** | **NG-3 / NG-4 / NG-5 已修并复测 OK**（K07 → OK、O07 → OK、J02 → OK）：`packAllowed` 白名单对齐 / `pop` 关框 / 播放条 `initialData` + 进度缓存；详见 §六各条「✅ 修复 + 复测」，证据 `_shots/android/fix2026-12-01/`。**NG-6 / NG-7 未修**（NG-6 留 B 组工单 4） |

## 一、执行时间线（设备时钟 UTC = 主机 −8h）

| 时间（设备） | 动作 | 结果 |
| --- | --- | --- |
| 13:18 | 门禁：`git status` 空 · HEAD `3dd4df5` · root · 视口复位 1080x2400/420 | 通过 |
| 13:21:02 → 13:21:26 | 导入 `scores-0-237.zip`（扫描图） | 导入 **474** / 丢弃 0 / 失败 0（24 s）；文件数 237 → **711** |
| 13:27 | 冷启动（含扫描图前半） | `钢琴=true / 人声=false / 扫描图=true → piano`；模式行 = 歌词/简谱/五线谱 |
| 13:28–13:34 | 播放 / 暂停 / 谱面模式 / 播完自动下一首（手工） | G02·K01·E03·F04·G05 全部符合 piano 口径 |
| 13:37:10 | **ANR 弹窗**（本次冷启动 state=五线谱） | 见 NG-6；13:37:28 启动完成，强杀重启后恢复 |
| 13:39:52 → 13:40:28 | 导入 `scores-238-474.zip` | 导入 **474** / 0 / 0（36 s）；文件数 711 → **1185** |
| 13:44:33 → 13:45:48 | 导入 `piano-238-474.zip` | 导入 **236** / **丢弃 1** / 0（74 s）；文件数 1185 → **1421** |
| 13:45 | 冷启动（4 包齐） | `钢琴=true / 人声=false / 扫描图=true → piano`（验收条件达成） |
| 13:45–14:19 | 通用项脚本 42 条（`-Round lite -Cases …`） | 脚本口径 OK 32 / NG 8 / N/A 2 → 复核归因后 **OK 40 / NG 1 / N/A 1** |
| 14:19–14:33 | 手工项（G/K/E/I/J/B/O 组） | 见 §五；NG = K07、O07 |
| 14:35 | 复原 lite：删 `files/Hymn_Downloads` + `files/pack_manifests` → 冷启动 | `钢琴=false / 人声=false / 扫描图=false → lite` ✅ |

## 二、数据导入（通道 A，逐包证据）

| 包 | 起止（设备） | 耗时 | 结果日志 | 文件数增量 |
| --- | --- | --- | --- | --- |
| `piano-0-237.zip`（上一会话已导） | 12:55:13 结束 | 49 s | 导入 237 / 丢弃 0 / 失败 0 | 0 → 237 |
| `scores-0-237.zip` | 13:21:02.996 → 13:21:26.746 | 24 s | 导入 474 / 丢弃 0 / 失败 0 | 237 → 711（+474） |
| `scores-238-474.zip` | 13:39:52.041 → 13:40:28.182 | 36 s | 导入 474 / 丢弃 0 / 失败 0 | 711 → 1185（+474） |
| `piano-238-474.zip` | 13:44:33.692 → 13:45:48.026 | 74 s | 导入 236 / **丢弃 1** / 失败 0 | 1185 → 1421（+236） |

- **J08 增量核对**：每包增量 = 包内条目数 − 1（manifest）。扫描图包 237 首 × 2 张 = 474 ✅；
  钢琴包 237 条目中 1 个被规则丢弃（`249_人聲版.mp3`）→ 236 ✅。
- **J04 免重启刷新**：每次导入结束都出现 `素材导入后已刷新界面 | 能力: piano / 扫描图: true`（`importTick` 生效）。
  视觉确认被 NG-3 的残留进度框遮挡，改在重启后确认模式行三按钮。
- **J03 规则外丢弃生效**：见 NG-4 —— 该条丢弃是规则与包的**语义冲突**（不是「非法文件」）。
- **未决①（上一会话「第二次导入停在已处理 201」）已定性**：见 **NG-3**，根因是进度框关闭逻辑，非导入线程卡死
  （日志每次都有「导入结束 / 导入 N / 失败 0」，文件数也按预期增长）。

## 三、形态判定（确定性证据）

```text
[LIB] 素材能力检测完成
 | 抽样 10 首：钢琴=true / 人声=false / 扫描图=true → piano
```

- UI 侧证据：顶栏 + **模式行（歌词 / 简谱 / 五线谱，无「曲谱」）** + 歌词区 + 翻页条 +
  **播放条**（进度 + 总时长 + 上一首 / 播放·暂停 / 下一首）；**版本栏左组为空**（无「钢琴 / 人声」按钮）
  → `_shots/android/piano/A02_coldstart_piano_full_packs.png`
- 设置「关于」：`EchoHymn · 聆听赞美诗  v1.9.12（build 13）` + `形态：聆听赞美诗（钢琴版）（piano）`
  （`_shots/android/piano/settings_before_import.png`）

## 四、通用项脚本回归（42 条）

命令（按提示词原样，**不使用 `-Round piano`** —— 其编排项未实现）：

```powershell
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite -Package com.echohymn.app.lite `
  -Cases A02,A04,B01,B02,B03,B04,B05,C01,C02,C03,C04,C05,C06,D01,D02,D03,D04,E01,E02,E03,E04,F01,F02,F03,F04,F05,F06,F07,M01,M02,N01,N02,N03,N04,N05,O01,O02,O03,O04,O05,O06,O07 `
  -ReportPath hymn_app\test\android\reports\PIANO_UI_TEST_REPORT_2026-11-29_auto.md
```

自动报告：`reports/PIANO_UI_TEST_REPORT_2026-11-29_auto.md`（42 条 / 40 张截图 / 脚本口径 **OK 32 · NG 8 · N/A 2**）。
脚本读取的**仍是 lite 用例清单**，8 条 NG 全部经人工复核归因如下（**产品行为均符合 piano 口径**，只有 O07 含真实缺陷）：

| 编号 | 脚本判 NG 的原因 | 复核（piano 口径） | 结论 |
| --- | --- | --- | --- |
| A02 | 断言「无模式行 / 无播放条」（lite 口径） | 实测有模式行（歌词/简谱/五线谱）+ 播放条 + 版本栏左组空 | **OK**（口径冲突） |
| A04 | 断言手册「9 节」 | 音频形态手册为 **10 节**（新增「播放」），内容正确；lite 为 9 节 | **OK**，文档口径待更新（P3） |
| C02 | 断言「仅浏览、不播放」（lite 口径） | 点第 2 首 → 切歌并播放（0:42/1:20，`C02.png`），抽屉自动收起 | **OK**（口径冲突 + 旧树） |
| C06 | 标题读成「第 2 首」 | 实为第 5 首《万有赞美天父》播放中（1:12/2:31，`C06.png`） | **OK**（播放中 dump 失败读旧树） |
| E01 | 断言「无素材 → 无模式行」 | 本轮有扫描图，模式行必然存在（该条属 lite 专属） | **N/A**（本版不适用） |
| F01 | 「歌词区中部命中 1」 | 第 5 首歌词首行即「万有赞美天父…」，与歌名同辞 → 误命中；截图无标题 | **OK**（断言误命中） |
| F03 | `navTop=1963 < lyricBottom=2027` | 歌词**文本末行** bottom = 1855 < 翻页条 top = 1943；2027 取的是容器底边 | **OK**（断言取容器边界） |
| O07 | 旋屏前后读数为空 / 节数不变 | 曲目 + 节数**保留**（第 1 首、第 2/3 节）；但**播放条进度与总时长归零** | **NG（P2，见 NG-5）** |

其余 34 条脚本断言全通过（B01–B05、C01/C03/C04/C05、D01–D04、E02/E03（脚本按 lite 记 N/A，另由手工验证 OK）、
E04、F02/F04/F05/F06/F07、M01/M02、N01–N05、O01–O06）。

### 4.1 脚本侧观察（非产品缺陷，建议后续增强）

- **播放中 `uiautomator dump` 会失败**：`ERROR: could not get idle state.`（Flutter 持续动画）。
  脚本 `Get-Ui` 在 dump 失败后仍 `pull` 旧文件 → 读到**上一帧语义树**，是 C02/C06/O07 误判的直接原因。
  建议：dump 前 `rm -f` 目标文件；dump 失败时**不要** pull；或改 `--compressed` / 播放中暂停后再断言。
- `-Round lite` 的断言表仍是 lite 口径 → 形态轮应改用 `piano_ui_action_test_cases.md` 作 `-CaseFile`
  （当前脚本支持 `-CaseFile`），或为形态轮补 `NotApplicable`/差异断言。

## 五、手工项结果（30 条，逐条有截图/日志）

| 编号 | 判定 | 证据 |
| --- | --- | --- |
| G01 底部结构 | OK | 进度条（左 0:00 / 右总时长）+ 三键（上一首 / 播放·暂停 / 下一首），高度明显 > 28dp，不遮挡歌词（`A02_main_piano_with_scores.png`） |
| G02 播放/暂停 | OK | 播放后 0:04/2:24、图标变暂停（`G02_K01_playing.png`）；暂停后 1:38 停住，6 s 内不变 |
| G03 上一首/下一首 | OK | 下一首 → 第 2 首 0:01/1:20（`G03_K03_next.png`）；上一首 → 第 1 首 0:02/2:24（`G03_K03_prev.png`） |
| G04 拖动进度 | OK | 0:08 → 2:00（总 2:24），暂停态不自动续播 |
| G05 播完自动下一首 | OK | 第 1 首播完自动进第 2 首（0:10，播放中） |
| K01 播放/暂停 | OK | 同 G02 |
| K02 拖动进度 | OK | 同 G04 |
| K03 上一首/下一首 | OK | 同 G03 |
| K04 通知栏/锁屏媒体卡片 | **N/A** | 本轮为 **lite 构建变体**（`AUDIO_VARIANT=lite`），`main()` 的 `kHasAudio` 在能力检测前取值 → 未初始化 audio_service；`dumpsys media_session` 仅见插件空会话（`state=NONE(0)`），无通知（详见 NG-2 现状 + §八） |
| K05 音频焦点抢占 | **N/A** | 同上（无媒体会话/前台服务），需 full 变体包复测 |
| K07 第 249 首（替代音源） | **NG（P1）** | 标题正确「（替代音频）」，但**无音频文件**：`FileNotFoundException …/252_249靈洗各人/249_人聲版.mp3`（14:28:59 播放 → 14:29:30 异常，界面无任何提示） |
| K08 版本栏左组 | OK | 空（无版本按钮 / 无 `👥`），`A02_main_piano_with_scores.png` |
| K09 播放中切歌 | OK | 列表/搜索点选后旧曲停止、新曲从 0:0x 起播（C02/C06 截图） |
| B06 第 249 首标题 | OK | 顶栏 = `第 249 首《灵洗各人》（替代音频）`（`K07_B06_249_substitute.png`） |
| H01 搜索「249」 | OK | 1 条结果（编号/歌名/歌词分列高亮） |
| H04 点搜索结果 | OK | 切歌并播放（日志 `搜索命中播放：第 249 首`） |
| I03 三个导入按钮 | OK | 「导入扫描图」「导入钢琴」实战拉起 DocumentsUI 并成功导入；「导入人声」入口 lite 轮已验证（本轮禁导） |
| I04 素材自检 | OK | `已校验 1422 个文件 / 正常 1421 / 缺失 1 / 损坏 0`，精确列出 `Hymn_Downloads/252_249靈洗各人/249_人聲版.mp3`（`I04_verify_result.png`） |
| I06 关于页 | OK | `v1.9.12（build 13）` + `形态：聆听赞美诗（钢琴版）（piano）` |
| J01 单包导入 | OK | 4 包全部成功（见 §二），含逐文件 SHA-256 校验 |
| J03 规则外丢弃 | OK（机制）／缺陷（语义） | 丢弃计数正确；但被丢弃的正是 249 替代音源 → 见 NG-4 |
| J04 免重启刷新 | OK | 每包结束日志 `素材导入后已刷新界面 | 能力: piano / 扫描图: true`；视觉确认被 NG-3 遮挡 |
| J05 素材自检=已导入数 | OK | 同 I04（1421 正常 = 实际文件数） |
| J07 导入后重启 → piano | OK | `钢琴=true / 人声=false / 扫描图=true → piano` |
| J08 文件数增量 | OK | 237 → 711 → 1185 → 1421（与条目数一致） |
| E02 导入后模式行 | OK | 出现「歌词 / 简谱 / 五线谱」三按钮，无「曲谱」（`A02_main_piano_with_scores.png`）；免重启由 J04 日志佐证 |
| E03 简谱/五线谱 | OK | 简谱扫描图（`E03_jianpu_mode.png`）→ 单指拖动（`E03b_jianpu_dragged.png`）→ 双击复位 → 五线谱（`E03c_wuxianpu_mode.png`）；**播放不中断**（1:37 → 2:17） |
| A03 通知权限请求 | **N/A** | lite 构建变体未初始化媒体会话 → 未弹权限框（需 full 变体包复测） |
| A05 杀进程恢复 | OK | `state.json`：`audioVersion=鋼琴版` / `displayMode=lyrics` / `appTheme=morningBlue` / `lyricScale=1.0`（脚本 M01/M02 亦通过） |
| L02 形态总览 | OK | 播放条 + 无版本按钮 + 钢琴音频 + 无「曲谱」 |
| O08 息屏 30 分钟 | **N/A** | 需媒体会话/前台服务（本轮变体未初始化）+ 长时项，另轮执行 |

## 六、NG 明细（本轮新增）

### NG-3［P1］数据包导入完成后，进度框永不关闭（3/3 复现）

- **操作**：设置 →「导入扫描图 / 导入钢琴」→ SAF 选包 → 等待导入
- **现象**：日志已写 `数据包导入结束：… ｜ 导入 N / 失败 0`、文件数已按预期增长，但**进度框仍停在最后一帧节流值**
  （`已处理 450`、`已处理 451`、`已处理 200`），**不自动关闭、返回键无效**，必须强杀应用；
  导入结果 SnackBar 被对话框遮挡，用户看不到「导入完成 N 个」。
- **复现**：3/3 —— 13:21（scores-0-237 停在 450）、13:40（scores-238-474 停在 451）、13:45（piano-238-474 停在 200）。
- **根因（代码级，已定位未修）**：`lib/screens/settings_page.dart`
  - `_PackProgressDialog` = `PopScope(canPop: false)` + `AlertDialog`；
  - `_PackProgressDialogState.initState` 收到 `doneStream` 后调用 **`Navigator.of(context).maybePop(result)`**；
  - `PopScope(canPop:false)` 使 `popDisposition == doNotPop` → **`maybePop` 直接返回不弹栈** → 对话框永久停留；
  - 对照：`_ImportProgressDialog`（选择目录通道）无 `PopScope`，用 `maybePop` 正常。
- **与上一会话「未决①」的关系**：即同一现象（当时只看到「已处理 201 / 文件数不增 / 无导入结束」，实为对话框未关 +
  日志被强杀截断）；**导入线程本身未卡死**。
- **参考修法（待批）**：改用 `Navigator.of(context).pop(result)`（`pop` 不受 `canPop` 限制）或 `removeRoute`；修完需重跑 J01/J04/J07。
- **截图**：`_shots/android/piano/import_scores_after_done_dialog.png`、`_shots/android/piano/NG_import_dialog_stuck_2nd.png`
- **✅ 修复 + 复测（2026-12-01）**：`_PackProgressDialogState.initState` 改 `maybePop(result)` → `Navigator.of(context).pop(result)`
  （`pop` 不受 `PopScope(canPop:false)` 的 `doNotPop` 限制；`PopScope` 继续挡返回键）。
  复测：连做 **4 次**导入（`scores-0-237` 474 / `scores-238-474` 474 / `piano-0-237` 237 / `piano-238-474` 237），
  每次 `doneStream` 到达后进度框**自动弹栈**、无需强杀，且立即出现 SnackBar
  「钢琴音频 导入完成：237 个（已逐文件校验）；界面已自动更新」
  （日志 12:53:54 / 13:04:16 / 13:12:11 / 13:27:36；截图 `_shots/android/fix2026-12-01/fix01_piano_238_474_snackbar.png`、
  `fix01_scores_238_474_after.png`）→ **NG-3 关闭**（J02 由「未执行」转为 OK）。

### NG-4［P1］第 249 首（piano 唯一替代音源）无音频可播

- **证据链**（三处互相印证）：
  1. 导入 `piano-238-474.zip` → `导入 236 / 规则外丢弃 1 / 失败 0`，文件总数 1421 = 1422 − 1；
  2. 落盘检查：`files/Hymn_Downloads/252_249靈洗各人/` 只有 `249_简谱.png` / `249_五线谱.png`，**无音频**；
  3. 播放：14:28:59 `播放诗歌：第 249 首 … …/249_人聲版.mp3` → 14:29:30
     `FileNotFoundException … ENOENT`；「素材自检」报 `缺失 1` 并列出同一路径。
- **根因（规则与包的语义冲突）**：`MainActivity.packAllowed()` 对 `kind=piano` 要求 `name.contains("鋼琴版")`，
  而钢琴包把 **249 的替代音源**（`249_人聲版.mp3`）也打进同一个包 → 被当作「规则外」丢弃 → piano 形态下该曲永远播不出
  （`K07` 失败，`B06` 标题仍显示「（替代音频）」）。
- **可选修法（待批）**：① `kind=piano` 额外接受 `人聲版`（仅编号属替代清单）；② 构建脚本把该文件挪进 piano 专用白名单；
  ③ 包内改名为 `249_鋼琴版.m4a`（同内容）——影响构建产物，需你定。
- **附带 UX 问题**：播放失败**无任何界面提示**（仅日志），进度条残留上一首的 `2:00 / 2:24`，图标仍「播放」。
- **✅ 修复 + 复测（2026-12-01）**：`MainActivity.packAllowed()` 的类别白名单**对齐打包白名单**（`ANDROID_PLAN §1.4`）——
  `kind=piano` 额外接受 `249` 的 `人聲版`；`kind=vocal` 额外接受 9 首 `鋼琴版`（`103/107/178/255/268/274_b/308/386/387`），
  编号取 `Regex("^([0-9]+(_b)?)_")` 第 1 组（保住 `274_b`）；构建产物（`installer/output/android/*.zip`）**未动**。
  复测（lite x64 自建包 + 4 包重导）：`piano-238-474` → **导入 237 / 规则外丢弃 0 / 失败 0**（修复前 236/1/0），
  文件数 **1421 → 1422**；`252_249靈洗各人/` 内已含 `249_人聲版.mp3`；素材自检
  **已校验 1422 / 正常 1422 / 缺失 0 / 损坏 0**（修复前 1421/1）；13:34:29 播放日志
  `替代音频：第 249 首《靈洗各人》 期望 鋼琴版 → 实际 人聲版` + `播放成功`、**无 `FileNotFoundException`**；
  `FATAL EXCEPTION` 0 命中。反证：把 `piano-238-474.zip` 误投「导入扫描图」→ `导入 0 / 丢弃 237`（类别规则仍严格）
  → **NG-4 关闭**（K07 → OK）。同时修掉「加载失败后残留上一首进度」（见 NG-5 的 `_resetProgress`）。

### NG-5［P2］旋屏后播放条进度与总时长显示归零（O07 的可判定缺陷）

- **操作**：第 1 首播放到 1:38 → 暂停 → 翻到第 2 节 → 转横屏 → 转回竖屏
- **现象**：曲目与节数保留（第 1 首、第 2/3 节 ✅），但**播放条显示 `0:00 / 0:00`**（`O07_portrait_back.png`）；
  再点播放从原位置衔接（1:42 继续）→ **播放器状态未丢，仅播放条 position/duration 未重建**。
- **根因（推断，未验证）**：位置/时长来自 service 流，旋屏重建部件后未回读当前值，直到下一次 position 事件才刷新；
  日志无重新加载诗歌记录（14:26:46 仅「布局模式切换」）。
- **截图**：`_shots/android/piano/O07_portrait_back.png`、`O07_resume_after_rotate.png`
- **✅ 修复 + 复测（2026-12-01）**：`AudioService` 新增 `_lastDuration` 缓存（`_lastPosition` 已有）并暴露
  `currentPosition` / `currentDuration`；`hymn_display._buildProgress()` 的两个 `StreamBuilder` 加
  `initialData:`（broadcast 流无重放，重建部件时用缓存值回填）；换歌 / 加载失败由 `_resetProgress()`
  **缓存与流一起清零**（`playHymn` / `loadHymn` 开头）。
  复测（第 249 首，暂停态）：竖 **1:39 / 2:17** → 横 **1:39 / 2:17** → 竖 **1:39 / 2:17**；
  再播从 1:39 衔接（4 s 后 1:43）；换到第 250 首进度归零（`0:01 / 1:26`）。
  截图 `_shots/android/fix2026-12-01/fix01_progress_portrait_paused.png` / `_landscape.png` /
  `_portrait_back.png` / `_resume_after_rotate.png` / `_switch_song.png` → **NG-5 关闭**（O07 → OK）。

### NG-6［P2］设置页「后台播放 / 媒体通知」「屏幕常亮」置灰且文案陈旧

- **现象**：piano 形态下两个开关恒为关闭、不可点，副标题仍是「试用版暂未开启（计划 M4 系统集成）」——
  M4 已于 2026-10-25 完成，用户会误以为后台播放不支持。
- **代码位置**：`lib/screens/settings_page.dart` `_buildPlaybackSection()`（L410–L421，`value: false, onChanged: null` 硬编码）。**未改**。
- **✅ 修复 + 复测（2026-12-01，B 组工单 4 · 方案 A）**：去掉两个置灰假 `Switch`（`_switchTile` → 新 `_autoRow` 只读行），
  文案改实态：`后台播放 / 媒体通知` →「播放时自动启用（前台服务 + 通知卡片）」、
  `屏幕常亮（歌词 / 谱面页）` →「播放时自动常亮」（依据 `main.dart` 的 `AudioServiceConfig` 与
  `AudioService._applyAndroidAudioContext` 的 `stayAwake=true`）。
  复测（lite x64 重建 `install -r` 保数据 → 运行期仍 piano）：设置页语义树该分组为
  `播放\n默认音频版本\n后台播放 / 媒体通知\n播放时自动启用（前台服务 + 通知卡片）\n屏幕常亮（歌词 / 谱面页）\n播放时自动常亮`，
  **`android.widget.Switch` 节点 0 个**、全文无「试用版暂未开启」；
  截图 `_shots/android/fix2026-12-01/fix02_settings_playback_rows.png`；`flutter analyze` 0 issue + `flutter test` 83/83
  → **NG-6 关闭**（I01 分组语义不变；lite 形态该分组本就 `if (kHasAudio)` 隐藏）。

## 六·续、修复轮 B 组（2026-12-01：工单 4~6）

### 工单 4 · 设置页文案去假开关 → 已完成（见 NG-6 的「✅ 修复 + 复测」）

### 工单 5 · 脚本三处增强 → 已完成

| 增强 | 落地 | 证据 |
| --- | --- | --- |
| `Get-Ui` 不看旧树 | dump 前 `rm -f` 远程文件、只有输出 `dumped to` 才 `pull`、先删本地旧树；连续 3 次失败抛 `UI_TREE_UNREADABLE`，主循环把该用例记 **N/A**（「播放中语义树不可读」）| 播放中直接跑 6 条 → 首轮全 N/A、**0 假 NG**（此前为 4~6 条假 NG） |
| dump 前暂停（可选） | 新增 `-PauseBeforeDump`（`KEYCODE_MEDIA_PAUSE`）；另加**播放条坐标缓存** `Update-PlayPausePoint`/`Pause-Playback`，供 C02/C06/O07 在断言前点暂停 | `-Cases A02,C02,C06,F01,F03,O07` → **OK 6 / NG 0 / N/A 0**（报告 `PIANO_UI_TEST_REPORT_2026-12-01_auto.md`） |
| 形态轮 `-CaseFile` | 用例表解析兼容 `\| **L02** \|`（加粗编号）→ piano 用例文件解析 **88 条**；`piano/vocal/full` 各补 `NotApplicable` 表（E01；vocal/full 另含 A01）；`-Round vocal` 加入编排 | `-CaseFile hymn_app\test\android\piano_ui_action_test_cases.md` 可直接跑 |
| `-Round piano` 落成真实用例 | 新增 `Case_L02 / J07 / J04 / J05 / J01`；`Case_L02` 断言播放条（SeekBar + 两个时间节点）、无版本按钮、无「曲谱」 | `L02/J07/J04/J05/J01` 全部 **OK**（`J01` 需 `-ImportZip`，见下） |
| `Case_A03` 平台侧断言 | 按**运行期形态**分流：音频形态断 `dumpsys media_session` = `PLAYING`、`dumpsys notification` 有本包 `NotificationRecord`、`POST_NOTIFICATIONS granted=true`、日志有「通知权限」；lite 断「无会话 / 无通知 / 未请求」 | lite 形态实测 → **NG：lite 不应存在媒体会话（实测：有会话 state=NONE）**（即 NG-2 现态，判定可复现） |
| 顺带修掉的脚本误判 | `Get-LyricNodes` 把翻页条按钮「下一页：第 2 节」（bottom=2027）当歌词末行 → F03 假 NG；F01 把「歌词首行与歌名同辞」当标题；C02 用「0:00 / 0:00」合并正则（实际是分离节点） | F01/F03/C02 在 piano 形态 **OK** |

### 工单 6 · `AUDIO_VARIANT=full` x64 包复测通知链 → **NG（新缺陷 NG-8）**

构建/安装：`flutter build apk --release --flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=full`
（55.6 MB，27 s）→ `adb install -r`（保数据）；冷启动日志
`抽样 10 首：钢琴=true / 人声=false / 扫描图=true → piano` → **运行期形态仍是 piano**（构建变体不影响 UI）✅。

### NG-8［P1］`audio_service` 初始化失败 → 媒体会话 / 前台服务 / 通知链整体不可用

- **现象**：full 变体包冷启动日志
  `[ERROR] 媒体会话初始化失败（不影响播放）｜异常类型: PlatformException｜异常信息: PlatformException(The Activity class declared in your AndroidManifest.xml is wrong or has not provided the correct FlutterEngine. Please see the README for instructions., null, null, null)`
  （14:17:36 / 14:18:14 两次），其后 `媒体会话初始化完成` 是**第二轮**启动的假成功日志（插件会话被动建出，无播放态）。
- **播放本身正常**：14:18:28 `点击播放条：播放` → `播放成功：第 1 首《頌讚獨一真神》`（界面出声、进度条前进）；
  但同一时刻 `dumpsys media_session` 本包为
  `state=PlaybackState {state=PAUSED(2), position=0, ...}`、`active=false`；
  `dumpsys notification --noredact` 中本包 `NotificationRecord` **0 条**（`mRecords(0)`）。
- **根因（代码级）**：`hymn_app/android/app/src/main/kotlin/com/echohymn/app/MainActivity.kt:28`
  `class MainActivity : FlutterActivity()` —— `audio_service` 要求宿主 Activity 继承
  `com.ryanheise.audioservice.AudioServiceActivity`（由它把 FlutterEngine 共享给 `AudioService`）；
  全仓库搜 `AudioServiceActivity` **0 命中**（`AndroidManifest.xml` 里只声明了 `AudioService` 与 `MediaButtonReceiver`）。
- **影响面**：`K04`（通知栏/锁屏媒体卡片）、`K05`（音频焦点抢占）、`O08`（息屏 30 分钟不断音）**全部无法成立**；
  `A03`（通知权限）在音频形态下断言 `PLAYING`/通知 → **NG**（权限本身可授予：`granted=true`，
  但通知不会显示）；也解释了历次「`dumpsys media_session` 只有空会话」的观察。
- **建议修法（待批，未改）**：`MainActivity` 改继承 `AudioServiceActivity`（保留现有 `configureFlutterEngine`
  与 `onActivityResult`；`super.configureFlutterEngine` 已在位）；改 Kotlin 后需重建并把 A03/K04/K05/O08 重跑。
- **截图/日志**：`_shots/android/fix2026-12-01/fix03_full_variant_permission.png`（首次启动通知权限框）、
  `fix03_probe_now.png`（播放中界面）、日志副本 `_shots/android/b_full2.log`（14:17:36 / 14:18:14 / 14:18:28）。
- **本轮判定**：`A03`（音频形态）= **NG**（`reports/PIANO_UI_TEST_REPORT_2026-12-01_full.md`）；
  `K04/K05/O08` = **NG-8 阻塞，未执行**（无媒体会话可断，30 分钟息屏项在无前台服务下无意义）。
- **✅ 修复 + 复测（2026-12-01 同会话，用户批准）**：
  - **改动**：`MainActivity.kt` 基类 `FlutterActivity` → **`com.ryanheise.audioservice.AudioServiceActivity`**
    （插件官方要求；该类只覆写 `provideFlutterEngine` 以把 FlutterEngine 共享给 `AudioService`）；
    `AndroidManifest.xml` 无需改（`launchMode="singleTop"` 已在位）。**1 行基类 + import + 注释**。
  - **构建**：`AUDIO_VARIANT=full` x64 → 55.6 MB（首次构建产物异常 17.4 MB/`assets` 空 → 判定为上一个被中断的
    Gradle 构建与本次并发所致，重跑即恢复 55.6 MB，与代码无关）。
  - **复测（确定性证据）**：
    - 启动日志：`通知权限: 未授予（已发起请求…）` → 权限框点「Allow」→ `POST_NOTIFICATIONS: granted=true`；
      **无** `PlatformException`，出现 `媒体会话初始化完成` + `媒体会话已就绪`（12:17:05，副本 `_shots/android/b_ng8_fix2.log`）。
    - 导回 `piano-0-237`（`J01` → OK，46 s）→ 运行期形态仍 `→ piano`。
    - `A03`（脚本，音频形态）→ **OK**：`shape=piano；会话=True；state=PLAYING；通知=1；权限=True`
      （`reports/NG8_FIX_A03.md`）。
    - `K04`：播放中 `dumpsys media_session` = `state=PLAYING(3), active=true`；
      `dumpsys notification --noredact` 见
      `NotificationRecord(... pkg=com.echohymn.app.lite ... channel=com.echohymn.app.playback ... flags=ONGOING_EVENT|NO_CLEAR|FOREGROUND_SERVICE|NO_DISMISS ... category=transport actions=3)`
      → 通知卡片存在（截图 `_shots/android/fix2026-12-01/fix04_K04_notification_shade.png`）。
    - `K05`：播放中 `dumpsys audio` 焦点栈顶 = 本包 `gain: GAIN / loss: none / attr: USAGE_MEDIA/CONTENT_TYPE_MUSIC`
      （焦点已获取；**跨应用抢占**仍需第二个播放器，模拟器未构造 → 部分验证）。
    - `O08`：息屏 30 分钟 soak（见下方结果）。
  - **NG-8 关闭**（A03/K04 转 OK；K05 部分、O08 见 soak 结果）。
- **O08 结果（2026-12-01，息屏 soak：20:16:34 起）→ 暴露新缺陷 NG-9**：
  前 ~6 分钟正常（第 1 首 12:18:54 → 第 2 首 12:21:19 → 第 3 首 12:22:40 自动续播，
  20:19 时 `media_session` 为 `PLAYING(3)`、position 33.1 s ✅），**此后无声**：
  - `dumpsys media.audio_flinger`：`1 Tracks of which 0 are active`、`Standby: yes`（无活动音轨）；
  - 应用日志停在 12:22:40 `播放成功：第 3 首`，之后**再无**「播放诗歌 / 切换下一首」；
  - `dumpsys activity services`：`AudioService` **`startRequested=false`**（已不是前台服务），
    通知 `NotificationRecord` 的 `FOREGROUND_SERVICE` 标志消失（仅 `ONGOING_EVENT|NO_CLEAR|NO_DISMISS`）；
  - `dumpsys audio`：`Audio Focus stack` **为空**；appops
    `TAKE_AUDIO_FOCUS: foreground … rejectTime=+16m31s`（焦点请求被拒）；
  - 系统侧记录：`12:21:24 AudioHardening background playback would be muted for com.echohymn.app.lite … level: partial`、
    `12:22:40 AudioHardening focus request for req 1 ignored for com.echohymn.app.lite … level: partial`；
  - 界面证据（`_shots/android/fix2026-12-01/fix05_O08_app_after.png`）：第 3 首、进度 **0:00 / 2:01**、
    中间按钮仍是「暂停」图标（状态机认为在播）→ **UI 与音频不一致**。
- **NG-9［P1］息屏后台约 6 分钟后播放被系统静音（FGS 未保持 → 焦点请求被拒）**
  - **✅ 修复 + 复测（2026-12-03，方案 A′）**：
    - **改动**：`hymn_app/lib/main.dart` 的 `AudioServiceConfig` ——
      `androidNotificationOngoing: true → false` + `androidStopForegroundOnPause: true → false`
      （插件断言 `!androidNotificationOngoing || androidStopForegroundOnPause`，故两者必须同置 false；
      前台服务下通知本来就不可划掉，业务观感不变）。
    - **原理**：暂停/切歌不再调用 `stopForeground` → 服务常驻前台 → 新曲 `PLAYING` 时的
      `startForegroundService` 不再落在「后台启动」限制内 → 焦点持续持有，曲目连续播放。
    - **闸门（5 分钟，覆盖 3 次切歌）**：息屏 13:10:49 起，第 1 首 13:10:35 → 第 2 首 13:13:00 →
      第 3 首 13:14:21（**修复前正是这次失败**）→ 第 4 首 13:16:22；全程
      `isForeground=true`、通知带 `FOREGROUND_SERVICE`、`audio_flinger` 1 active、焦点 `gain: GAIN`；
      logcat `ForegroundServiceStartNotAllowedException` / `Background started FGS: Disallowed` /
      `HardeningEnforcer … ignored` **各 0 条**。
    - **30 分钟 soak（13:10:49 → 13:41:24，屏幕全程 `mWakefulness=Asleep`）**：连续播放到**第 15 首**
      （13:40:00 起播），`lastStartId=15`（15 次起播均被允许）、`isForeground=true`、通知带
      `FOREGROUND_SERVICE`、`1 Tracks of which 1 are active`、PID 29258 全程未变；
      logcat `FATAL EXCEPTION` 0 / `ANR in com.echohymn` 0；界面（`fix06_NG9_30min_app.png`）
      第 15 首 `1:34 / 2:15` + 暂停图标 → **UI 与音频一致**（修复前是 0:00 卡住）。
      → **O08 通过、NG-9 关闭**。
  - **原诊断记录（保留作证据链）**：
  - **现象**：息屏播放 3 首后无声；进程存活、无崩溃/ANR、会话仍显示 `PLAYING`，但音轨为 0、进度冻结 0:00。
  - **根因（证据链已定位到系统侧策略与 FGS 状态）**：进入后台后 `AudioService` 不再是前台服务
    （`startRequested=false`，通知丢 `FOREGROUND_SERVICE`）→ Android 16 的 `TAKE_AUDIO_FOCUS` appop
    为 `foreground`，后台不得取焦点 → 焦点请求被拒 → 该镜像的 `AudioHardening` 策略把后台播放静音/不启动。
  - **根因（2026-12-03 诊断轮已定位，证据完整）**：
    1. `main.dart` 的 `AudioServiceConfig(androidStopForegroundOnPause: true)` →
       插件 `AudioService.exitPlayingState()` 在**曲目切换的瞬时 PAUSED** 调
       `stopForeground(STOP_FOREGROUND_DETACH)`（`AudioService.java:716/722`）→ 服务退出前台；
    2. 随后新曲 `PLAYING` → `enterPlayingState()` 调 `ContextCompat.startForegroundService(...)`
       （`AudioService.java:706`）——**此时应用已在后台**，被 Android 12+ 的后台 FGS 启动限制拒绝：
       logcat（12:58:44 与 13:00:04 各一次）
       `W/ActivityManager: Background started FGS: Disallowed [callingPackage: com.echohymn.app.lite; uidState: SVC]`、
       `startForegroundService() not allowed due to mAllowStartForeground false`，
       应用进程抛出 `android.app.ForegroundServiceStartNotAllowedException`（栈顶 `com.ryanheise.audioservice.AudioService.m(...)`）；
    3. 无 FGS 的普通后台应用请求音频焦点被拦：
       `W/AS.HardeningEnforcer: AudioHardening focus request for req 1 ignored … level: partial` +
       `W/AS.AudioService: Audio focus request blocked by hardening` →
       `dumpsys media.audio_flinger` = `1 Tracks of which 0 are active`（静音），
       而 Dart 状态机仍推 `PLAYING`、通知被 `stopForeground` 后的 `NO_CLEAR|NO_DISMISS` 残留、UI 显示「暂停」图标 + 0:00。
    - **为何第一次切歌（第 1→2 首，12:58:44）还能出声、第二次（第 2→3 首，13:00:04）就不行**：
      第一次的 `requestAudioFocus()`（12:58:44.080）仍被放行（系统对刚失去 FGS 的应用有短暂宽限），
      第二次被 `HardeningEnforcer` 拦（13:00:04.562）→ 与 piano 轮「第 3 首起无声」完全一致（不是巧合，是**第二次切歌**开始失败）。
  - **修复候选（诊断轮未改代码，待你拍板）**：
    - **A（首选，1 行 Dart 配置）**：`androidStopForegroundOnPause: false` → 暂停/切歌不再退出前台，
      FGS 常驻、不触发「后台重启 FGS 被拒」→ 焦点可保持（需实测确认 `enterPlayingState` 的
      `startForegroundService` 在「已在前台」时不再被拒）；
    - B：保持 `true`，改用后台 FGS 启动豁免（复杂、Android 14+ 难获批）；
    - C：改切歌流程避免瞬时 PAUSED（不经过 pause/stop，直接换源续播），风险较高。
  - **附（非缺陷，避免误判）**：媒体会话 `position` 只在状态变更时推一次，之后由 `speed=1.0` 让系统外推，
    故 `dumpsys` 里 `position/updated` 长时间不变属正常；通知进度显示不受影响。
  - **诊断证据**：`_shots/android/ng9_logcat.txt`（12:58:43–13:00:05 全段）、
    探针快照（t=0/+90s/+210s：`isForeground=true→false`、`NOTIF` 丢 `FOREGROUND_SERVICE`、`0 active tracks`）。

  - 截图：`fix05_O08_after_30min_shade.png`（通知栏）、`fix05_O08_app_after.png`（0:00 卡住 + 暂停图标）。

### 口径定稿变更（2026-12-01，用户决定）：「放宽契约」+ 形态边界模糊化

- **新口径**：lite 是**基础读谱形态**；**导入什么素材就开放什么能力**（`piano-*` → 钢琴播放；`vocal-*` → 人声播放；
  两者都有 → 完整版含版本切换）。lite 的「无播放功能」= **界面无播放条 / 不请求通知权限 / 无播放通知**，
  **不再要求「系统中不存在媒体会话」**——`audio_service` 插件清单里的 `AudioService` / `MediaButtonReceiver`
  被拉起时会产生空会话（`state=NONE`、无通知、不可控），**不计为缺陷**（原「lite 空会话」冲突关闭）。
- **落地**：`Case_A03` 的 lite 判据改为「会话非 `PLAYING` + 无通知 + 未请求/未授予权限 + 界面无播放条」；
  回填 `ANDROID_PLAN` §1.4 形态表 + 新增口径说明段、`STATE.md` 架构定稿表与阻塞表。
- **复测**：lite 形态 `-Cases A03` → **OK**（5 s，`reports/LITE_A03_2026-12-03.md`）。




### NG-7［P1 · 待定性］冷启动直接进入「五线谱」时模拟器 ANR

- **现象**：13:37:10 `ANR in com.echohymn.app.lite: Input dispatching timed out (Application does not have a focused window)`，
  弹「EchoHymn isn't responding」；应用日志显示启动 13:37:22 完成、13:37:28 谱面图解码完成（2048×2306），之后恢复可用。
- **主线程栈**（`anr_2026-11-29.txt`）：`FlutterJNI.nativeSurfaceCreated` → pthread_cond_wait（等引擎光栅线程）。
- **定性**：模拟器（软件 GPU）+ 冷启动即解码 2048px 谱面 → 首帧超 5 s；同会话后续启动（歌词模式）未复现。
  真机大概率不复现，但**形态轮建议冷启动固定 lyrics 模式**，并另建「五线谱冷启动耗时」观察项。

## 七、与 lite 基线（2026-11-28 全量 65 条）对比

| 维度 | lite 基线 | piano 本轮 | 结论 |
| --- | --- | --- | --- |
| 底部 | 28dp 浏览条 | **播放条**（进度 + 三键） | 符合定稿 |
| 模式行 | 整行隐藏 | 歌词 / 简谱 / 五线谱（**无「曲谱」**） | 符合定稿 |
| 点列表 / 搜索结果 | 仅浏览 | **切歌并播放**（C02 / C06 / H04） | 符合定稿 |
| 版本按钮 | 无 | 无（左组为空，`kFullAudioVariant=false`） | 符合定稿 |
| 自动翻页 | 仅 UI | **随播放进度翻节**（0:58 自动到第 2 节） | 符合定稿 |
| 媒体会话 / 通知 | 约定「无」（实际插件空会话，NG-2 仍开放） | 空会话 `state=NONE(0)`、无通知（本轮变体未初始化） | **未验证**（K04/A03/O08 N/A） |
| 回归通过率 | OK 62 / NG 0 / N/A 3（全量 65） | OK 65 / NG 2 / N/A 5（可判定 72） | 差异全部可归因（§四/§六） |
| 稳定度 | overflow/FATAL 0 | overflow/FATAL 0；新增 1 次模拟器 ANR（NG-7） | 需真机复核 |

## 八、遗留与下一步

1. **~~NG-3 / NG-4 / NG-5 / NG-6~~** → **✅ 2026-12-01 全部已修并复测 OK**（A 组工单 1~3 + B 组工单 4，见 §六/§六·续）；
   **NG-7（ANR）仍未定性**（待真机复核）。
1b. **NG-8（新，P1）**：`MainActivity` 未继承 `AudioServiceActivity` → `audio_service` 初始化
   `PlatformException` → 媒体会话/前台服务/通知卡片全部不成立（`dumpsys` 空会话 + 无通知；
   播放本身正常）。修法待批（改基类 1 行），修后须重跑 A03/K04/K05/O08。见 §六·续。
2. **~~通知 / 媒体会话需用 full 变体包复测~~** → **已复测（2026-12-01）**：`AUDIO_VARIANT=full` x64 包
   确认 `kHasAudio=true`（日志出现 `媒体会话初始化完成`、运行期形态仍 piano），但初始化本身抛
   `PlatformException` → 结论并入 NG-8；「检测完成后再初始化」的问题已不成立（构建变体不再决定 UI）。
3. **~~脚本增强~~** → **已完成（2026-12-01，工单 5）**：`Get-Ui` 不再复用旧树（失败记 N/A）、
   `-CaseFile` 兼容加粗编号（piano 文件 88 条）、`-Round piano` 的 J01/J04/J05/J07/L02 落成真实用例、
   `A03` 增补平台侧断言。`J01` 用法：`… -Cases J01 -ImportZip piano-0-237.zip`（单选 SAF，点卡片即返回）。
4. **文档口径**：A04（手册 9 → 10 节，音频形态多「播放」一节）；`ui_action_test_cases.md` 的 A02/C02/F01/F03 需补形态差异说明。
5. **本轮未执行（范围外）**：J02、J06、C07、F08、H02/H03/H05/H06、M03/M04、N06、E05b；K04/K05/O08 被 NG-8 阻塞。
6. **下一轮**：**vocal 轮**（`vocal_ui_action_test_cases.md`，工单 1 已放开 9 首鋼琴版替代）；
   NG-8 是否本轮一并修由你决定（改 `MainActivity` 基类 → 重建 → A03/K04/K05/O08 重跑）。
   **设备已复原 lite（2026-12-01）**：`files/Hymn_Downloads` / `pack_manifests` 已删、冷启动 `→ lite`、
   重装 `AUDIO_VARIANT=lite` 的 x64 包；4 个 zip 仍在 `/sdcard/Download`（可再次导入）。
6b. **工单 1 对 vocal 的连带影响**：`packAllowed(kind=vocal)` 同步放开 9 首 `鋼琴版` 替代音源，
   vocal 轮不会再重演 NG-4（包内条目无需改动）。


## 九、证据索引

| 项 | 位置 |
| --- | --- |
| 自动报告（42 条） | `hymn_app/test/android/reports/PIANO_UI_TEST_REPORT_2026-11-29_auto.md` |
| 手工截图 | `_shots/android/piano/`（A02 / settings_* / E03* / G02 / G03_* / I04_* / K07* / O07* / NG_import_* / FINAL_lite_restored） |
| 脚本截图 | `_shots/android/<编号>.png`（A02…O07，40 张） |
| 导入日志 | 设备 `files/logs/app_2026-11-29.log`；本地副本 `_shots/android/piano/app_import2.log` / `app_coldstart_final.log` |
| 249 播放异常 | `_shots/android/piano/app_249.log`（14:28:59 / 14:29:30） |
| ANR 栈 | `_shots/android/piano/anr_2026-11-29.txt`（+ logcat 13:37:34） |
| 复原 lite | `_shots/android/piano/app_lite_restore.log`（`→ lite`） |

关键复现命令：

```powershell
git status --short; git log --oneline -3
adb devices; adb root; adb shell wm size reset; adb shell wm density reset
adb shell 'find /data/data/com.echohymn.app.lite/files/Hymn_Downloads -type f | wc -l'
adb pull /data/data/com.echohymn.app.lite/files/logs/app_<日期>.log .   # 再本地 Select-String '抽样 10 首'
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite -Package com.echohymn.app.lite -Cases <见 §四>
adb shell rm -rf /data/data/com.echohymn.app.lite/files/Hymn_Downloads /data/data/com.echohymn.app.lite/files/pack_manifests
```

## 附录 A：上一轮的 P0 修复（归档）

| 崩溃帧 | 真实符号 |
| --- | --- |
| `h0.b` | `com.echohymn.app.MainActivity$$ExternalSyntheticLambda3`（后台导入线程） |
| `a1.o` | `io.flutter.plugin.common.MethodChannel` |
| `r0.i` | `io.flutter.embedding.engine.dart.DartMessenger` |

根因：`MainActivity.kt` 的 `Thread { importZip(...) }` 在后台线程直接 `packChannelRef?.invokeMethod(...)`
（`processed % 50 == 0`）→ `@UiThread` 违规崩溃。修复：新增 `postToFlutter{}`（主线程 Handler）覆盖 5 处通道回调
（commit `cdcead4`）。本轮 4 包导入（1421 文件 / ≈1.4 GB）**零崩溃**，修复有效。
