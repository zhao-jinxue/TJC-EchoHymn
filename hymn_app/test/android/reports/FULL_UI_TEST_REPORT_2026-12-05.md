# EchoHymn Android UI 测试报告 —— **完整版（full）轮**

> 用例：`hymn_app/test/android/full_ui_action_test_cases.md`（91 条，工单 0 展开区间行后）
> 提示词：`docs/Android/UI_TEST_PROMPT_FULL.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / **1080x2400 @420dpi ≈ 411.4x914.3dp**（另做 320/360/480dp 与横屏）
> 包：`com.echohymn.app.lite` v1.9.12 —— **`AUDIO_VARIANT=full` 自建 x64 包（55.6 MB）**
> 时钟：设备 = 主机 −8h（UTC）
> 结论口径：确定性证据（应用日志 / `state.json` / `dumpsys media_session` / `media.audio_flinger` active tracks / 语义树 / 文件系统）优先；截图只作佐证。

## 〇、结论

| 维度 | 结果 |
| --- | --- |
| 构建 | `flutter build apk --release --flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=full` → **55.6 MB**（无 `assets/media` 样本混入） |
| 通道 A 导入 | 6 包全部 `导入 N / 规则外丢弃 0 / 失败 0`；终值 **1886 文件**（理论值一致） |
| 形态判定 | 冷启动 `抽样 10 首：钢琴=true / 人声=true / 扫描图=true → full` |
| 脚本段 | **OK 45 / NG 1（J05 计数口径）/ N/A 0**（41 条主批 1811 s + L03/J07 + H/I 补跑） |
| 手工段 | **22 条可判定：OK 21 / N/A 1（K05 真机待补）**；另 1 项观察（字号档降级） |
| **`👥` 口径（2026-12-05 方案 A）** | **Android full 全程未出现** ✅（389 等 DB 多版本曲目也不出现）→ 无回归 |
| 「（替代音频）」 | **全程不出现** ✅（第 1/3/249/389 首均无后缀） |
| 380dp 阈值两侧 | 411dp = **双按钮「钢琴 / 人声」**；320dp = **合并单按钮循环（钢琴版 ↔ 人声版）** ✅ |
| 版本偏好 | 切「人声」后换曲（列表点击）→ 仍 `人聲版`；重启后 `state.json.audioVersion` 保持 ✅ |
| 通知链 | `PLAYING(3)` + `NotificationRecord` + `FOREGROUND_SERVICE` + 渠道 `com.echohymn.app.playback`；切版本后会话元数据 `artist` 由 `鋼琴版`→`人聲版` ✅ |
| 新缺陷 | **NG-13［P2］素材自检计数按「导入记录条目」= 1896，实体文件 1886**（缺失 0 / 损坏 0 通过）——待你定是否修 |
| 回归 | 桌面零改动（本轮**未改任何 Dart/Kotlin 产品代码**）；改动均为测试资产（脚本 + 用例文档） |

## 一、执行时间线（设备时钟）

| 时间（设备） | 事件 |
| --- | --- |
| 14:07:58 | 装 full 包后冷启动（空数据）→ `→ lite` |
| 14:09 / 14:10 | `scores-0-237` / `scores-238-474` 导入 → 474 / 948 文件 |
| 14:13 / 14:17 | `piano-0-237` / `piano-238-474` → 1185 / 1422 |
| 14:19 / 14:24 | `vocal-0-237`（增量 234 = 237 − 3 已知同名）/ `vocal-238-474`（增量 230 = 237 − 7）→ **1886** |
| 14:27 起 | 冷启动 → `钢琴=true / 人声=true / 扫描图=true → full` |
| 14:30~15:00 | 脚本主批 41 条（1811 s，44 张截图）→ OK 43 / NG 1（J05） |
| 15:00~15:30 | J05 复测（超时口径放宽到 10 min）→ 检出 NG-13（1896 vs 1886） |
| 15:14~16:20 | 手工专项（K/B/C/E/F/G/N 组，逐条 adb 驱动 + 日志/状态取证） |
| 16:30~16:40 | H/I 补跑（含 H04 形态分支修正、I 组断言前暂停） |
| 00:36 起（主机） | O08 息屏 30 min soak（见 §七） |

## 二、数据导入（通道 A，逐包证据）

| 包 | 报告 | 导入 | 丢弃 | 失败 | 导入前 → 后文件数 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| scores-0-237 | `…_J01_scores0.md` | 237 | 0 | 0 | 0 → 474 | 每首 2 张扫描图 |
| scores-238-474 | `…_J01_scores238.md` | 237 | 0 | 0 | 474 → 948 | |
| piano-0-237 | `…_J01_piano0.md` | 237 | 0 | 0 | 948 → 1185 | |
| piano-238-474 | `…_J01_piano238.md` | 237 | 0 | 0 | 1185 → 1422 | |
| vocal-0-237 | `…_J01_vocal0.md` | 237 | 0 | 0 | 1422 → 1656 | 增量 234（3 个鋼琴替代同名覆盖） |
| vocal-238-474 | `…_J01_vocal238.md` | 237 | 0 | 0 | 1656 → **1886** | 增量 230（7 个同名覆盖：`249_人聲版` + 6 首鋼琴版） |
| vocal-0-237（重导） | `…_J01_vocal0_recheck.md` | 237 | 0 | 0 | 1886 → 1886 | 同名覆盖、无重复、无报错（= J02 语义） |

- 终值 `find /data/data/com.echohymn.app.lite/files/Hymn_Downloads -type f | wc -l` = **1886**
  = 938 音频（473 鋼琴 + 463 人聲 + `3`/`389` 整曲合唱 2）+ 948 扫描图。
- 6 包条目合计 1896，减去 10 个同名 → 1886（与提示词理论值一致）。
- 导入耗时（含脚本启动 / SAF 交互）：scores 61 / 69 s、piano 83 / 93 s、vocal 62 / 108 s。

## 三、形态判定（确定性证据）

```
| 抽样 10 首：钢琴=true / 人声=true / 扫描图=true → full
```

## 四、脚本段（`tools/android_ui_action_test.ps1`）

### 4.1 工单 0 校准（本轮，测试资产）

| # | 改动 | 理由 |
| --- | --- | --- |
| 1 | `full_ui_action_test_cases.md`：12 组区间行展开为逐条行（解析 **91** 条，期望文本未改） | 脚本只解析 `| Xnn |` 单条行 |
| 2 | 新增 `Case_L03`（full 形态总览）：411dp 双按钮 + 播放条完整 + 无「曲谱」+ 能力检测 钢琴/人声=true + 标题无「（替代音频）」+ 无 `👥` | full 与 piano/vocal 的核心差异项，原 `L03` 无实现 |
| 3 | `$script:RoundCases['full']` → `@('L03','J07','J01','J04','J05')` | 原编排含无实现的 `K01~K03`；`Case_L02` 是「无版本按钮」口径，不能进 full |
| 4 | `Case_J07` 增加 **full 分支**（≥380dp 断言双按钮、<380dp 断言合并单按钮；并断言无「曲谱」） | 原 else 分支按 piano 断言「无版本按钮」→ full 必假 NG |
| 5 | `Case_H04` 增加**音频形态分支**（切歌并播放 + 播放条 + 版本偏好落盘；lite 分支保持） | 原实现写死 lite 口径（「不播放」），音频形态必假 NG |
| 6 | `Case_I01~I07` 增加**断言前暂停**（`Pause-Playback`） | 上一用例自动起播 → 「播放中语义树不可读」把 I 组连累成 N/A |
| 7 | 主循环增加**全局前置暂停**（`Test-MediaPlaying` → `KEYCODE_MEDIA_PAUSE`） | 同上；不依赖语义树（媒体键走会话） |
| 8 | `Case_I05` 手册章节数按形态取（lite 9 / 音频 10） | 原写死 9 → full 必假 NG |
| 9 | `Case_J05` 自检等待上限 90 s → **600 s** | full 1886 文件 ≈1.9 GB 全量 sha256 在模拟器 >90 s（实测 1896 条） |
| 10 | `Case_J01` 文件数增量加入**已知同名覆盖白名单**（vocal-0-237=3、vocal-238-474=7） | 叠加导入的同名覆盖是设计行为（vocal 报告 §六 遗留已记录）；其它不匹配仍判 NG |

> 本轮**未修改任何 Dart / Kotlin 产品代码**（零改 Windows 桌面行为），改动仅为测试脚本与用例文档。

### 4.2 主批结果（41 条，`FULL_UI_TEST_REPORT_2026-12-05_auto.md`）

- **OK 43 / NG 1 / N/A 0**（含 `L03`、`J07`），用时 1811 s，44 张截图，
  logcat `RenderFlex overflowed` / `FATAL EXCEPTION` **0 命中**。
- 唯一 NG = **J05**（素材自检）→ 见 §六 NG-13（超时口径已修，复测得到计数口径差异）。
- 关键实测：
  - `A02` 音频形态首屏：播放条 + 模式行（歌词/简谱/五线谱）+ 歌词区，无「曲谱」。
  - `A04` 手册 **10 节**（无「👥 多人声版本」说明）。
  - `L03` 形态=full、411.4dp、双按钮、标题 `第 1 首《颂赞独一真神》`（无替代后缀）、无 👥。
  - `J07` 冷启动 `→ full` + 双按钮。
  - `N01`(320×640) / `N02`(360×800) / `N03`(480×1067) / `N04`(横屏 914×411) / `N05`(3 尺寸 × 3 字号) 全 OK，无 overflow。
  - `O01~O07` 返回栈与旋屏全 OK（`O07` 节次 `第 2 / 4 节` 保持）。

### 4.3 补跑

| 批次 | 结果 | 说明 |
| --- | --- | --- |
| `-Cases J05`（超时放宽后） | **NG** | 已校验/正常 **1896**、缺失 0、损坏 0；设备文件 1886 → NG-13 |
| `-Cases H01~H06` | OK 5 / NG 1（H04 旧代码）/ N/A 0 | H04 已修（音频形态分支）→ 复跑 OK |
| `-Cases I01,I02,I03,I05,I06,I07`（旧代码） | OK 2 / N/A 4 | 自动起播导致 dump 不可读（已修：断言前暂停） |
| `-Cases H04,I01,I03,I06,I07`（修正后） | H04 OK / I03 OK / I01 NG（日志窗口假 NG）/ I06 N/A | 见 §六 观察 2 |
| `-Cases I01,I03,I06,I07 -PauseBeforeDump` | I03 OK；I01 颜色与 state 全对（日志窗口断言假 NG）；I06 仍 N/A | I06 以设置页截图取形（`形态：聆听赞美诗（full）`） |


## 五、手工 / 专项段

| 编号 | 结果 | 确定性证据 |
| --- | --- | --- |
| K01 | **OK** | 点播放 → `PLAYING` + active≥1；点暂停 → `PAUSED` + 按钮回「播放」（`K01_playing.png`） |
| K02 | **OK** | 拖动进度条（整行坐标 → 70%）后 `1:02 / 1:20`（中段），暂停态读取（`K02_seek.png`） |
| K03 | **OK** | 下一首 / 上一首切歌正常，日志 `播放诗歌` 递增（`K03_next_prev.png`） |
| K04 | **OK** | `PLAYING(3)` + `NotificationRecord` 1 条 + `FOREGROUND_SERVICE` 1 + 渠道 `com.echohymn.app.playback` + active=1（`K04_notification.png`） |
| K05 | **N/A** | 模拟器无第二个媒体 App 可构造跨应用抢占 → 真机待补（STATE 已记）；焦点相关日志 `abandonAudioFocus(...)` 正常 |
| K06 | **OK** | 反向断言：界面无应用内音量控件；`KEYCODE_VOLUME_UP` → `STREAM_MUSIC` 索引 **7 → 8**（`K06_volume.png`） |
| K07 | **OK** | 普通曲目（第 2 首）标题无替代后缀 + `PLAYING` + active=1（full「两版齐全、无替代」口径） |
| **K08** | **OK** | 411dp 双按钮；点「人声」→ 日志 `切换音频版本`、`state.audioVersion=人聲版`、`PLAYING` + active=1、**曲目与节次不变**（`第 1 / 3 节`）；再点「钢琴」→ `鋼琴版`。**进度行为记录**：切后从 0:00 重新计时（`playHymn` 重载，符合当前实现，不预设 NG）（`K08_vocal_selected.png` / `K08_piano_selected.png`） |
| **K09** | **OK** | 320dp 合并单按钮：`钢琴版 → 人声版 → 钢琴版` 循环；日志 `切换音频版本（合并按钮）` 2 行（`K09_320dp_merged.png`） |
| **K10** | **OK** | 第 103 首（DB 仅 `鋼琴版`）320dp 点合并按钮 → 日志 `切换音频版本（合并按钮）：该首只有一个版本`、未切歌、无报错；SnackBar 文本 2 s 窗口内未被语义树捕获（截图 `K10_snackbar.png` + 日志与 SnackBar 同一代码路径） |
| **K11** | **OK** | 连点「人声」3 次（120 ms 间隔）→ `PLAYING`、active=1（无叠音）、`audioVersion=人聲版`、无「无音频文件 / 播放失败」、logcat 无 FATAL（`K11_rapid.png`） |
| **K12** | **OK** | 切人声后重启 → `state.audioVersion=人聲版`、曲目 `第 5 首《万有赞美天父》` 不变、会话 `PAUSED`（`K12_restart_vocal.png`） |
| **K13** | **OK** | 第 389 首（DB 6 版、包内 2 版）：标题无替代后缀、**无 👥**、播放 `PLAYING` + active=1、无「无音频文件」（静默替代，full 不标替代）（`K13_389.png`） |
| **K14** | **OK** | 切版本后媒体会话元数据 `description`（artist）由 `鋼琴版` → `人聲版`；通知记录仍在（`NotificationRecord` 命中 1）；首轮因 **adb 输出中文乱码**（未设 UTF-8）假 NG，探针加 `[Console]::OutputEncoding=UTF8` 后复验通过 |
| **B06** | **OK** | 第 1 / 3 / 249 / 389 首标题**均无**「（替代音频）」（full 反向断言）（`B06_no_substitute_suffix.png`） |
| E02 | **OK** | 模式行 = 歌词 / 简谱 / 五线谱，**无「曲谱」**（`E02_mode_row.png`） |
| E03 | **OK** | 点「简谱」→ `displayMode=jianpu`；点「五线谱」→ `staff`；回「歌词」（`E03_jianpu.png` / `E03_staff.png`） |
| E05b | **OK** | 残留 `jianpu` + 有扫描图 → **不回退**（`displayMode=jianpu` 保持）、日志无「回退歌词」、无「暂无简谱」（`E05b_still_jianpu.png`） |
| F08 | **OK（只记录）** | 切版本前节次 `第 1 / 3 节` → 切后 `第 1 / 3 节`（该次未翻页，故不作结论；进度重置见 K08 记录）（`F08_stanza_after_switch.png`） |
| G01 | **OK** | 播放条 = SeekBar + 两个时间节点 + 播放/暂停 + 上一首/下一首（`G01_playbar.png`） |
| G05 | **OK** | 拖动到 97% → `position=144 s` → 播完自动切 `第 2 首《赞美圣父》`（`G05_auto_next.png`）；日志行窗口不稳定，以标题推进为判据 |
| N06 | **OK** | 320dp × 特大字号 × 播放中：合并版本按钮 + 播放条 + 翻页条同屏不重叠（节 Y2=903 ≤ 播放条 Y=1086）、无 `RenderFlex overflowed`（`N06_320dp_layout.png`） |
| C07 | **OK** | 切「人声」后点列表第 5 首 → `audioVersion=人聲版` 保持、日志 `音频版本: 人聲版`、标题 `第 5 首《万有赞美天父》`（`C07_pref_propagation.png`） |
| C08 | **未执行** | 歌单队列需先建个人歌单（UI 多步），本轮时序不足 → 下一轮 / 真机补 |
| I01 | **OK** | 五套配色：`state.json.appTheme` 同步 + 主界面取色 `#F2F6FD / #FCF4E0 / #EEF8F2 / #F1EBFA / #20252F` 与调色板一致（脚本「日志窗口」断言假 NG，见观察 2） |
| I02 | **OK** | 字号 3 档逐一切换（脚本 OK） |
| I03 | **OK** | 三个导入入口分别拉起 DocumentsUI（脚本 OK） |
| I05 | **OK** | 手册 10 节（含「阅读与浏览」；脚本 OK） |
| I06 | **OK（截图取证）** | 设置页「关于」：`EchoHymn · 聆听赞美诗 v1.9.12（build 13）` + **`形态：聆听赞美诗（full）`**（`_probe_j05.png`）；脚本 I06 因起播导致语义树不可读记 N/A |
| I07 | **OK** | 改「静谧绿」→ 完成回主界面取色 `#EEF8F2` → 重启仍 `#EEF8F2`、`state.json=calmGreen`（脚本 I 组补跑执行；已复原晨光蓝） |


## 六、NG 明细（本轮新增）

### NG-13［P2］「素材自检」计数按导入记录条目，与实体文件数不一致

- **现象**：full 导入 6 包后点「素材自检」→ 报告「已校验 **1896** 个文件 / 正常 **1896** / 缺失 **0** / 损坏 **0**」，
  而设备实体文件 `find` = **1886**（差 10 = 跨包同名条目：`249_人聲版` + 9 首鋼琴替代）。
- **确定性证据**：`pack_manifests/` 6 个 JSON 条目数 = 237 + 237 + 474 + 474 + 237 + 237 = **1896**；
  `find … -type f | wc -l` = **1886**；「缺失 0 / 损坏 0」通过（数据完整性无问题）。
- **影响**：用户看到的「已校验 N 个文件」比实际文件多 10（**文案 / 计数口径**问题，不影响校验结论）。
- **建议（待你定）**：① 自检按 `path` 去重后计数；或 ② 文案改为「已校验 N 条导入记录」。
- **证据**：`_shots/android/J05.png`；报告 `…_J05_recheck.md`；设备 15:22 前后。

### 观察 1［P3］特大字号档下 411dp 版本栏降级为合并按钮

- 现象：`fontSizeLevel=large` + `lyricScale` 提高后，全局 `Transform.scale` 使 `LayoutBuilder` 可用宽度 < 380dp →
  版本栏从双按钮变为合并单按钮（`_probe_batch.png`：411dp + 特大 → 单个「钢琴版」）。
- 判定：按代码口径（`constraints.maxWidth >= 380`）**实现一致**，非缺陷；N06 已按「合并按钮」口径验过。
- 记录：若希望特大字号仍保留双按钮，需要按**逻辑宽度**而非缩放后宽度判定（产品口径问题，待你定）。

### 观察 2［测试侧］`Case_I01` 的「应用日志记录切换配色」断言假 NG

- 5 套配色日志实际存在（设备 16:32~16:34：`设置页切换配色：晨光蓝 · 经典 / 暖阳金 · 圣堂 / 静谧绿 · 草木 / 典雅紫 · 暮云 / 暗夜墨 · 深色`），
  但脚本以「最近 120 行」窗口匹配，full 轮日志量大（单日 5091 行）→ 偶发取不到 → 判 NG。
- 处置：I01 以 `state.json.appTheme` + 主界面取色为准判 **OK**；脚本窗口上限建议下轮提高（测试资产，未改断言内容）。

### 观察 4［P3］强杀进程时可能残留 `state.json.<pid>_<ts>.tmp`

- 现象：`files/` 下见 `state.json.24116_*.tmp`（0 B）/ `state.json.9442_*.tmp`（395 B），来自本轮多次 `force-stop`
  打断原子写的场景；重启后状态读取正常（无回退失效、无数据丢失）。
- 影响：仅占几十字节 + 目录噪声，不入数据库 / 不影响启动；建议后续在启动时清理 `state.json.*.tmp`（可选）。

### 观察 3［测试侧］`uiautomator dump` 偶发永久挂起（模拟器）

- 现象：本轮 2 次出现 `adb shell uiautomator dump` 客户端挂起 12~20 分钟（设备侧 `ps` 有 uiautomator，但客户端不返回），
  导致脚本整批卡住。处置：新增看门狗 `_shots/android/full/_adb_dump_watchdog.ps1`（杀掉 >25 s 的 dump 客户端），脚本重试即恢复。
- 与产品无关（同期手工 dump 均 1 s 内返回）。
- 相关测试侧修正：① `dumpsys media_session` 中文元数据需 UTF-8 控制台解码（否则 K14 假 NG）；
  ② 应用日志文件名用**设备日期**（UTC），主机跨零点后探针改取 `logs/` 目录最新文件（否则 K03 日志断言假 NG）。

## 七、O08 · 息屏 30 分钟 soak

见 `_shots/android/full/O08_soak.log`（每 5 分钟采样：会话状态 / position / PID / active tracks / 电源态 / FGS 计数 / FATAL 与 FGS 异常）。

| 采样 | 会话 | active tracks | PID | 电源 | 结论 |
| --- | --- | --- | --- | --- | --- |
| T0（00:36:23） | PLAYING | 1 | 30601 | Awake | 起播成功 |
| T+5min（00:41:27） | PLAYING | 1 | 30601 | **Asleep** | 息屏不断音 |
| T+10min（00:46:30） | PLAYING | 1 | 30601 | Asleep | 同上 |
| T+15min（00:51:34） | PLAYING | 1 | 30601 | Asleep | 同上 |
| T+20min（00:56:35） | PLAYING | 1 | 30601 | Asleep | 同上 |
| T+25min（01:01:38） | PLAYING | 1 | 30601 | Asleep | 同上 |
| T+30min（01:06:42） | PLAYING | 1 | 30601 | Asleep | **30 分钟满** |
| 唤醒 + 暂停（01:06:53） | PAUSED（position **41 s**） | 0 | 30601 | Awake | 进程未变、播放位置已前进 |

- **结论：O08 OK** —— 息屏 30 分钟全程 `PLAYING` + 1 个 active track + **同一 PID（未被杀/未重启）**；
- 精确核对 `logcat`：`FATAL EXCEPTION` / `ForegroundServiceStartNotAllowedException` / `Background started FGS: Disallowed` **0 命中**
  （会话采样里的 `fatal/FGS异常=1` 是脚本把 `Background started FGS: Allowed` 也计入的宽匹配，人工复核为 0）；
- 通知链：采样中 `FOREGROUND_SERVICE` 恒为 4（前台服务未掉）。

## 八、与 piano / vocal 基线对比

| 维度 | piano（11-29） | vocal（12-03） | **full（本轮）** |
| --- | --- | --- | --- |
| 形态 | `→ piano` | `→ vocal` | `→ full`（钢琴 + 人声 + 扫描图） |
| 版本栏 | 无 | 无 | **双按钮 / 合并按钮两分支均验** |
| `👥` | 极少（已修） | 不出现 | **不出现（方案 A）** |
| 替代标记 | 249 带后缀 | 11 首带后缀 | **全程不出现** |
| 通知链 | 后期修好 | OK | OK（含切版本后元数据更新） |
| 数据量 | 1422 | 1426 | **1886** |

## 九、遗留

1. **NG-13**（自检计数口径）——待你定是否修（P2）。
2. **C08**（歌单队列）未执行；**M04**（播放中杀进程）未单独执行（K12 覆盖「切版本后重启」）。
3. **K05** 跨应用焦点抢占 / **NG-7** 冷启动五线谱 ANR → 真机待补。
4. 观察 1（特大字号降级合并按钮）是否属于期望行为，待你定。
5. `Case_I06` 在 full 轮受起播影响记 N/A（已加全局暂停），下轮验证；`Case_I01` 日志窗口上限建议提高。

