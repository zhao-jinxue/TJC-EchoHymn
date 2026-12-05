# EchoHymn Android UI 测试报告 —— **人声版（vocal）轮**

- **日期**：2026-12-03（设备时钟 UTC = 主机 −8h）
- **版本**：`1.9.12+13`；本轮机型包 = `flutter build apk --release --flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=full`（55.6 MB，AUDIO_VARIANT=full 才有 `kHasAudio`/通知链，运行期形态仍由素材决定）
- **设备**：`emulator-5554`（`echohymn_phone36`，1080×2400 / 420dpi ≈ 411×914dp），`adb shell id` = `uid=0(root)`
- **基线 commit**：`41acc1a`（含 NG-9 修复 `43d2185`）
- **用例口径**：`hymn_app/test/android/vocal_ui_action_test_cases.md`（形态判定 / 差异速查 / 用例清单，本轮把区间行展开为逐条行，期望未改）
- **导入通道**：**通道 A（应用内 SAF 真实导入）**，4 个包逐包跑 `J01`

---

## 〇、结论

| 项 | 结果 |
| --- | --- |
| 形态判定 | **`vocal`**：`抽样 10 首：钢琴=false / 人声=true / 扫描图=true → vocal` ✅ |
| 通道 A 导入 | **4/4 包全部 `规则外丢弃 0 · 失败 0`**（`vocal-0-237` 237 / `vocal-238-474` 241 / `scores-*` 各 474）→ 文件数 **1426** |
| 素材自检（J05/I04） | **已校验 1426 / 正常 1426 / 缺失 0 / 损坏 0** ✅（工单 1 的 vocal 类别白名单生效，9 首 `鋼琴版` 替代音源不再被丢） |
| 脚本项（41 条 + J01×4） | **OK 40 / NG 1（A04）/ N/A 0**；`J01` 4 包 **4/4 OK** |
| 手工/专项（41 条） | **OK 34 / 部分 2（K05 跨应用、F08 对齐强度）/ N/A 4（E05a、M03、G06、M05）/ 未执行 2（C07、L05）**；`N06` 移交 full 轮 |
| 新增缺陷 | **NG-11［P1］vocal 默认音频版本** → **✅ 已修并复测**（2026-12-03）；**NG-12［P2］vocal 出现设计外的 `👥` + 数据包多打 4 个分部合唱** → **✅ 已修并复测**（2026-12-04）；~~NG-10（手册缺 👥 说明）~~ → **❌ 撤回（判定依据错误）** |
| 核心差异项 | **vocal 形态无 `👥`**（版本切换为 full 专属；第 389 首 DB 记 5 个合唱版本也不显示 —— NG-12 修正后复测）；**K07 替代 11 首全部出声 OK** |
| 与 piano 轮对比 | 播放条 / 通知链 / 息屏保活 / 旋屏进度与 piano 一致；vocal 多出 `👥` 与「默认 人聲版」语义 → 正是本轮 NG-11 的暴露面 |

> **是否修 NG-10 / NG-11 由你决定**（本轮只做取证与判定，未改产品代码）。

---

## 一、执行时间线（设备时钟 UTC = 主机 −8h）

| 时刻（设备） | 事件 |
| --- | --- |
| 14:17 | 门禁通过（树干净 / HEAD `41acc1a` / root / 1080×2400@420）；构建 `AUDIO_VARIANT=full` x64 包（55.6 MB / 14 s，缓存热）→ `adb install -r` 保数据 |
| 14:18–14:20 | `adb push vocal-0-237.zip`（240 768 481 B）+ `vocal-238-474.zip`（717 860 197 B）→ `/sdcard/Download` |
| 14:22 | `J01 vocal-0-237.zip` → 导入 237 / 丢弃 0 / 失败 0（34 s，文件 0 → 237） |
| 14:23 | `J01 vocal-238-474.zip` → 导入 241 / 丢弃 0 / 失败 0（50 s，237 → 478） |
| 14:24–14:28 | `J01 scores-0-237.zip`（474，478 → 952）· `J01 scores-238-474.zip`（474，952 → 1426） |
| 14:28:08 | 冷启动能力检测：`钢琴=false / 人声=true / 扫描图=true → vocal` |
| 14:29–14:52 | 首次脚本批（暴露通知权限弹窗遮挡 + 用例清单区间行不可解析 → 修正后重跑） |
| 14:52–15:20 | 脚本 41 条全量（含 A02/A04/A05/B/C/D/E/F/J/L/M/N/O） |
| 15:20–15:52 | 手工专项：G06（👥）/ B06 / K07 替代 11 首 / K04 通知卡片 / O08 前置 |
| 15:44–15:47 | K07 逐首 11 条（每首 `PLAYING` + `1 Tracks of which 1 are active`） |
| 15:53–15:57 | E02/E03/E05b（简谱 / 五线谱 / 重启不回退）· N06（320dp + 👥）· I01/I02/I06 · H01–H06 |
| **15:59** | **O08 息屏 soak 开始**（屏幕 `mWakefulness=Asleep`，PID 29432，`isForeground=true` / `lastStartId=6` / 1 active track） |

---

## 二、数据导入（通道 A，逐包证据）

| 包 | 类别按钮 | 结果 | 文件数 | 耗时 |
| --- | --- | --- | --- | --- |
| `vocal-0-237.zip` | 导入人声 | **导入 237 / 规则外丢弃 0 / 失败 0** | 0 → 237 | 34 s |
| `vocal-238-474.zip` | 导入人声 | **导入 241 / 规则外丢弃 0 / 失败 0** | 237 → 478 | 50 s |
| `scores-0-237.zip` | 导入扫描图 | **导入 474 / 规则外丢弃 0 / 失败 0** | 478 → 952 | 35 s |
| `scores-238-474.zip` | 导入扫描图 | **导入 474 / 规则外丢弃 0 / 失败 0** | 952 → **1426** | ≈35 s |

- 4 次导入均**进度框自动弹栈**（NG-3 修复保持有效），无强杀、无 `FATAL EXCEPTION`。
- **丢弃 0** 直接证明工单 1（`packAllowed(kind=vocal)` 放开 9 首 `鋼琴版` 替代）已生效；`J05` 自检 **1426/1426/0/0** 进一步证明替代音源**全部落盘**（piano 轮 NG-4 不会重演）。
- 设备侧真实文件分布（`find` 汇总）：原装包 `478` 个音频，其中 `394_389親近更親近/` 有 **5 个合唱版本**（四部合唱版 + 1~4 部版）= 唯一「DB 多版本」曲目。
  该曲正是 `👥` 显隐的判定对象：**修复后 vocal 形态不再显示 `👥`**（详见 NG-12）。

---

## 三、形态判定（确定性证据）

```
[2026-12-03 14:28:08] [INFO] [LIB] 素材能力检测完成
    | 抽样 10 首：钢琴=false / 人声=true / 扫描图=true → vocal
```

- 版本栏：**左组为空**（无「钢琴 / 人声」双按钮），右组「歌词 / 简谱 / 五线谱」（有扫描图）→ 与 vocal 口径一致（`K08` / `L02` 断言通过）。
- 播放条：进度（0:00 / 总时长）+ 上一首 / 播放·暂停 / 下一首；**不是** lite 的 28dp 浏览条（`A02` / `L02` 断言通过）。
- `👥`（`Icons.groups`，tooltip「人声版本列表」）**仅**在该首 `voiceVersions.length > 1` 时出现：第 1/2/3 首无、第 389 首有（5 个版本）。


---

## 四、脚本项（41 条）

命令（本轮分 4 批，均为 `-Round vocal -Package com.echohymn.app.lite -CaseFile hymn_app\test\android\vocal_ui_action_test_cases.md`）：

```powershell
# 批 1（全量）
-Cases A02,A04,A05,B01..B05,C01..C06,D01..D04,E04,F01..F07,J04,J05,J07,L02,M01,M02,N01..N05,O01..O07
# 批 2 补跑（脚本校准后）：A02,A05,B01..B05,N01..N03,O01
# 批 3：B02,F07,J04,J05,M01
# 批 4：J04,M01,A03
```

| 结果 | 用例 |
| --- | --- |
| **OK（40）** | A02 · A03 · A05 · B01 · B02 · B03 · B04 · B05 · C01 · C02 · C03 · C04 · C05 · C06 · D01 · D02 · D03 · D04 · E04 · F01 · F02 · F03 · F04 · F05 · F06 · F07 · J04 · J05 · J07 · L02 · M01 · M02 · N01 · N02 · N03 · N04 · N05 · O01 · O02 · O03 · O04 · O05 · O06 · O07 |
| **NG（1）** | **A04** —— 手册章节数 10 ✅、第 4 节「阅读与浏览」✅，但**「音频」节缺「👥 多人声版本」说明** → 见 NG-10（P2） |
| **N/A（0）** | — |

关键断言证据：

- `J07`：重启后 `抽样 10 首 … → vocal`、播放条存在、**无「钢琴 / 人声」双按钮**。
- `L02`：形态=vocal；播放条（SeekBar + 两个时间节点 + 上一首/下一首）；无版本切换按钮；无「曲谱」；**能力检测：人声=true / 钢琴=false**。
- `A03`（脚本化，非手工）：`形态=vocal；会话=True/state=PLAYING；通知=1；权限=True`。
- `C02`：点第 2 首 → **切歌并开始播放**（`播放诗歌：第 2 首` + 进度前进），抽屉自动收起。
- `F02`：上下留白 11.6% / 5.9%；`F07`：长句 4 节点 / 填充 84.6%；`F04`：手动↔自动切换 + `lyricAutoMode` 持久化。
- `J04`：导入后**免重启**刷新日志 7 行、能力=vocal；`J05`：自检 1426/1426/0/0。
- `N01–N05`：320/360/480dp + 横屏 + 3 档字号，无 overflow、顶栏/播放条不重叠。
- `O01–O07`：返回栈与旋屏（`O07` 第 2 / 4 节保留）。

> **批 1 的 A02/B01–B05/N01–N03/O01 曾误判 NG**：根因是「替代曲目标题带 `（替代音频）` 后缀」+「A05 点歌自动起播后语义树不可读」两处**脚本口径**问题（见 §七）。产品侧的真实问题另记 NG-11。

---

## 五、手工 / 专项项（41 条）

| 编号 | 结论 | 证据 |
| --- | --- | --- |
| G01 播放条结构 | **OK** | 进度（0:00 / 总时长）+ 三键，不遮挡歌词；`l_main_hymn1.xml` / `A02.png` |
| G02 播放·暂停 | **OK** | 点播放：`state=PLAYING(3)` + `2 Tracks of which 1 are active`；点暂停：图标回「播放」、进度停住；`G02_playing.png` |
| G03 上一首 / 下一首 | **OK** | 387 → 383（曲目/歌词/节数/进度同步）；日志 `播放诗歌：第 383 首《將有一天》` |
| G04 拖动进度条 | **OK** | 点击进度条 67% 处 → 跳到 `1:38 / 2:15`，续播正常 |
| G05 播到结尾 | **OK** | 拖到 97% → 播完自动切歌：`播放诗歌：第 384 首《我願效法耶穌》`（界面 `0:14` 起播） |
| **G06 `👥` 版本切换** | **N/A（口径修正）** | 版本切换是 **full 专属**（`ANDROID_PLAN §1.4`「单音频版整行版本行移除 / `👥` 消失」）；vocal 实测第 389 首**无** `人声版本列表`。原「vocal 应出现 👥」判据错误（NG-10 撤回、NG-12 记录），移交 **full 轮** |
| **G07 单音频版无 `👥`** | **OK（2026-12-05 复测）** | 第 1/2/3 首与**第 389 首**（DB 记 5 个合唱版本）均无 `人声版本列表` 节点；标题仍正确带「（替代音频）」；三键播放条完整 |
| **B06 替代标题** | **OK（11 首）** | 第 1/2/3/389 及 9 首鋼琴替代：标题均带「（替代音频）」；截图 `k07_<编号>.png` |
| K01 播放/暂停 | **OK** | 同 G02 |
| K02 拖动进度 | **OK** | 同 G04 |
| K03 上/下一首 | **OK** | 同 G03（250ms 防抖下连点不越界） |
| K04 通知卡片 | **OK** | `NotificationRecord(… channel=com.echohymn.app.playback … flags=NO_CLEAR\|FOREGROUND_SERVICE … category=transport actions=3)`；下拉通知栏截图 `K04_shade.png`；`isForeground=true foregroundId=1124` |
| K05 跨 App 抢占焦点 | **部分 OK** | `Audio Focus stack` 栈顶 = 本包 `gain: GAIN / loss: none / USAGE_MEDIA·CONTENT_TYPE_MUSIC`；**跨应用抢占需第二个播放器**，模拟器未构造 → 待真机 |
| K06 音量键 | **OK** | `STREAM_MUSIC` speaker 5 → 6（`keyevent 24`），应用内无音量控件 |
| **K07 替代 11 首出声** | **OK（11/11）** | 3 / 389 / 103 / 107 / 178 / 255 / 268 / 274_b / 308 / 386 / 387：逐首 `state=PLAYING` + `1 Tracks of which 1 are active` + 日志 `替代音频：第 N 首《…》` |
| K08 版本栏左组 | **OK** | 空：无「钢琴 / 人声」按钮 |
| K09 播放中切歌不叠音 | **OK** | 11 次连续切歌后 `audio_flinger` 始终 **1 active track** |
| E02 导入后模式行 | **OK** | 「歌词 / 简谱 / 五线谱」三按钮，**无「曲谱」** |
| E03 简谱 / 五线谱 | **OK** | 切「简谱」→ `displayMode=jianpu` + 日志 `谱面图片解码完成`；切「五线谱」→ 扫描图正常渲染；`E02_jianpu2.png` / `E03_staff2.png` |
| **E05b 残留谱面模式 + 有扫描图** | **OK** | `displayMode=staff` 重启后**保持 staff**（不回退歌词） |
| I01 配色 5 套 | **OK** | 点「暖阳金」即时换色（含播放条/预览）；`I01_I02_theme_font.png` |
| I02 字号 3 档 | **OK** | 「大」即时生效（含预览区缩放） |
| I03 导入三按钮 | **OK** | 「导入扫描图 / 导入人声 / 导入钢琴」均存在，本轮 4 次真实导入全走该入口 |
| I04 素材自检 | **OK** | 同 J05：1426/1426/0/0 |
| I05 用户手册 | **OK** | 手册可打开、10 节（音频形态多「播放」一节）；内容与设计一致（单音频版无 `👥` → 不含该说明） |
| I06 关于 | **OK** | `EchoHymn · 聆听赞美诗 v1.9.12（build 13）` + **`形态：聆听赞美诗（人声版）（vocal）`** |
| I07 返回 | **OK** | 设置页返回主界面，改动已持久化 |
| H01 编号搜索 | **OK** | 搜「389」→ `共 1 条结果`（亲近，更亲近） |
| H02 标题搜索 | **OK** | 搜「恩典」→ `共 50 条结果`（与 lite 基线一致） |
| H03 歌词片段搜索 | **OK** | 搜「平安」→ `共 83 条结果`（与 lite 基线一致） |
| H04 点结果 | **OK** | 点「389」结果 → 切歌并播放 |
| H05 空态 | **OK** | 搜「zzzz」→ `未找到匹配的诗歌` + `共 0 条结果`；`H05_empty.png` |
| H06 清空 | **OK** | 清空输入框 → 回到初始态（无结果、无报错） |
| **N06 320dp + `👥` 同屏** | **N/A（full 专属）** | vocal 无 `👥`（NG-12），本项移交 full 轮；vocal 的 320dp 三键布局由 `N01` 覆盖通过（顶栏/播放条不重叠、无 overflow）。**口径修正前**曾在旧构建测到 `上一首[166→262] 播放[262→378] 下一首[378→474] 👥[524→620]`（改后该 `👥` 已不存在） |
| M04 播放中杀进程重启 | **OK** | 重启后 **PAUSED / 0 active track**（不自动续播）、曲目恢复第 384 首、进度 `0:00`、`audioVersion=人聲版` |
| M05 切版本后重启记忆 | **N/A（vocal）→ full 轮** | 单音频版无 `👥`（NG-12），vocal 下无法通过 UI 切版本；`audioVersion` 的记忆/恢复由 `M04` 验证（`人聲版` 落盘并恢复） |
| F08 手动→自动对齐 | **部分 OK** | 切回自动后立即随进度对齐（0:53 → 第 2 / 4 节）；「手动期间进度走过再切回」的极限对齐未单独构造 |
| **O08 息屏 30 分钟不断音** | **见 §五·附** | 15:59 起 soak |
| C07 歌单内队列推进 | **未执行** | 需先建个人歌单（时序成本高，piano 轮同样标范围外） |
| L05 再导 `piano-*` 变 full | **未执行** | 会污染 vocal 结论，按用例要求放最后且本轮不执行 |

### 五·附 O08 息屏 soak

| 项 | 值 |
| --- | --- |
| 起点 | 设备 **15:59**（主机 23:59），`mWakefulness=Asleep`（实测全程 `Asleep`） |
| 基线 | PID **29432** · `1 Tracks of which 1 are active` · `isForeground=true` · `lastStartId=6` · 通知带 `FOREGROUND_SERVICE` |
| 采样（设备时刻 / lastStartId / 当前曲目） | 16:02 → 7 / 386 · 16:08 → 9 / 388 · 16:13 → 11 / 390 · 16:18 → 12 / 391 · 16:23 → 14 / 393 · 16:28 → 16 / 395 · **16:31 → 17 / 396** |
| 终点 | 设备 **16:31**（**32 min**，跨越 14 次自动切歌）：`isForeground=true`、`lastStartId=17`、`1 Tracks of which 1 are active`、PID **29432 未变**、logcat `FATAL EXCEPTION` / `ForegroundServiceStartNotAllowed` / `Background started FGS: Disallowed` / `HardeningEnforcer … ignored` **各 0 条** |
| 界面 | 唤醒后 `第 396 首《我要真诚》` + `第 2 / 3 节` + 进度 **1:54**（UI 与音频一致）→ 截图 `O08_after_30min.png` |
| **结论** | **O08 通过**（NG-9 修复在 vocal 形态同样成立） |

---

## 六、NG 明细（本轮新增）

### NG-11［P1］vocal 形态「默认音频版本」硬编码 `鋼琴版` → 全库曲目标题都被标「（替代音频）」

- **现象（用户可见）**
  1. vocal 形态清空/首启状态后，`state.json.audioVersion` 落成 **`鋼琴版`**（应为 `人聲版`）；
  2. 播放日志逐首输出 `音频版本: 鋼琴版（替代：期望 人聲版）`，顶栏标题对**全部 474 首**追加「（替代音频）」
     （截图 `A02.png`：`第 1 首《颂赞独一真神》（替代…`；`l_main_hymn1.xml`）；
  3. 一旦真正播过一首，`_currentAudioVersion` 被纠正为人聲版，标题后缀随即消失（`l_g03_next3.xml` 第 383 首无后缀）
     → 证明是**初始默认值**取错，不是替代规则错。
- **根因（代码级）**：`hymn_app/lib/screens/home_screen.dart:215-216`
  ```dart
  _currentAudioVersion = state.audioVersion.isEmpty ? '鋼琴版' : state.audioVersion;
  ```
  而 `AudioService` 早已按变体给出默认值（`hymn_app/lib/services/audio_service.dart:44-47`）：
  ```dart
  static String _variantDefaultVersion() => switch (kAudioVariant) {
        AudioVariant.vocal => '人聲版',
        _ => '鋼琴版',
      };
  ```
  `home_screen` 未复用该口径 → 与 `ANDROID_PLAN §1.4 ④`「vocal 默认 `人聲版`」冲突（同一处硬编码的遗留，audio_service 已修、home_screen 漏改）。
- **影响面**：`A05`（`audioVersion=人聲版` 口径）、`M04`、`M05` 的「默认/记忆版本」语义；以及所有曲目的「（替代音频）」文案可信度。
- **复现步骤**：`audioVersion` 置空 → 冷启动 → 任意曲目标题带「（替代音频）」；`state.json.audioVersion == 鋼琴版`。
- **建议修法（1 行，待你批）**：把 `_variantDefaultVersion()` 提为公开（或新增 `AudioService.defaultVersion`）并在 `home_screen` 复用它。
- **是否修**：由你决定（本轮未改产品代码）。

- **✅ 修复 + 复测（2026-12-03 同会话，用户批准）**：
  - **改动（2 处根因，同一缺陷族）**
    1. `hymn_app/lib/app_feature.dart`：新增**唯一口径** `defaultAudioVersionFor(AudioVariant)` +
       运行期 `kDefaultAudioVersion`（`vocal` → `人聲版`；`full`/`piano`/`lite` → `鋼琴版`）；
       `audio_service.dart` 的 `_variantDefaultVersion()` 改为委托同一函数（原为各自写 switch）。
    2. `hymn_app/lib/screens/home_screen.dart:215-220`：`state.audioVersion` 为空时改用
       `kDefaultAudioVersion`（原硬编码 `'鋼琴版'`）。
    3. `hymn_app/lib/services/audio_service.dart`：新增 `_resolveActualVersion(hymn, preferred)`，
       `loadHymn` **不再**把「请求版本」直接当实际版本（原来只判断 `version != null` 就无条件赋值）——
       这是本缺陷的**第二处根因**：修复默认值后若不解析，真替代曲目（如第 3 首只有四部合唱版）
       反而**不显示**「（替代音频）」。现在 `记忆版本`（用户偏好）与 `实际版本`（顶栏标记依据）分离解析。
  - **单测**：新增 `hymn_app/test/audio_version_default_test.dart`（4 条：vocal→人聲版 / 其余→鋼琴版 /
    四种变体取值合法 / 运行期 getter 与纯函数一致）。
  - **验证**：`flutter analyze` **0 issue**；`flutter test` **87/87 全绿**（原 83 + 新 4）；
    重建 `AUDIO_VARIANT=full` x64 包（55.6 MB）→ `adb install -r`（保数据）→ 重新导入
    `vocal-0-237`（237/丢弃 0/失败 0）+ `vocal-238-474`（OK）。
  - **复测（确定性证据，设备 2026-12-04）**：
    | 场景 | 期望 | 实测 |
    | --- | --- | --- |
    | `audioVersion` 置空 → 冷启动 | `state.json.audioVersion = 人聲版` | **人聲版** ✅；日志 `音频版本: 人聲版`（13:36 / 13:39 两次启动） |
    | 第 1 首（有人聲版） | 标题**不带**「（替代音频）」 | `第 1 首《颂赞独一真神》` ✅ |
    | 第 3 首（只有四部合唱版） | 标题**带**「（替代音频）」 | `第 3 首《亚伯拉罕的神》（替代音频）` ✅ |
    | 第 389 首（5 个合唱版本） | 带后缀 + `👥` 可见 | `第 389 首《亲近，更亲近》（替代音频）` + `共 5 个人声版本` ✅；播放 `替代音频：第 389 首` + `PLAYING` + 1 active track |
    | 陈旧偏好（`audioVersion=鋼琴版`，只有人声素材） | 实际解析人聲版、**不**全库标替代 | 日志 `音频版本: 人聲版`、第 1 首无后缀 ✅ |
    | `M04` 播放中杀进程重启 | 不续播 + `audioVersion=人聲版` | `PAUSED` / 0 active / `0:00` / `人聲版` ✅（389 仍正确标替代） |
    | `M05` `👥` 切「四部合唱-3部版」后重启 | 记住具体版本 | `audioVersion = 四部合唱-3部版` ✅（切后 `PLAYING` + 1 active track） |
    | 脚本子集 18 条（A02/A04/A05/B01~B05/F07/J04/J05/J07/L02/M01/M02/N01~N03/O01） | 无回归 | **OK 17 / NG 1（A04 = NG-10 未修，预期）/ N/A 0** ✅ |
  - **NG-11 关闭**（标题误标 / 默认版本两处症状均消失；`A04` 的 NG 仍归 NG-10，与本次修复无关）。

### ~~NG-10［P2］用户手册「音频」节缺「👥 多人声版本」说明~~ → **❌ 撤回（2026-12-04，用户澄清设计口径）**

- **撤回原因**：`ANDROID_PLAN §1.4` 明确「单音频版**整行版本行移除**、`👥` 消失」（同 §1.4 表第 113 行、
  V8 走查第 379 行「无版本行、`👥` 消失」、2026-12-01 口径「版本切换=完整版含」）。**人声版只使用一种音频数据**，
  设计上不存在版本切换，因此手册「音频」节只写「本应用提供人声演唱音频。」**是正确的**，不应记缺陷。
- **原判定为何出错**：vocal 用例文件把 full 的 `👥` 特性写进了 vocal 口径（§1.4 表 / G06 / G07 / N06 / A04），
  看到 UI 上确实出现 `👥`（因打包缺陷，见 NG-12）后，反过来要求手册补充该说明 → **因果颠倒**。
- **处置**：用例文件已按设计改写（`👥` 一律标 full 专属 / N/A）；`Case_A04` 改为**反向断言**
  「手册不得出现『👥 多人声版本』」；2026-12-04 复测 **A04 → OK**（章节 10、含「阅读与浏览」、无该字样）。
- **历史证据保留**：`_shots/android/vocal/l_a04_audio_section.png`（手册「音频」节原文）、`A04.png`。

### NG-12［P2］vocal 形态出现设计外的 `👥`（版本切换）+ 数据包多打 4 个分部合唱文件

- **现象**：第 389 首（DB 记 `四部合唱版` + `四部合唱-1..4部版` 共 5 版）在人声版形态下，播放条右侧出现
  `共 5 个人声版本，可选择切换` / `人声版本列表`（`👥`）。按 §1.4 单音频版**不应**有版本切换。
- **两处根因**
  1. **数据包白名单过宽**：`tools/build_android_media_packs.py` 的 vocal 分支用
     `if '合唱' in version` → 把 `389_四部合唱-1..4部版.m4a`（4 个单声部伴奏，约 4.2 MB）也打进
     `vocal-238-474.zip`；§1.4 只允许 `3`/`389` 的**整曲** `四部合唱版`。
  2. **App 未按变体门控 `👥`**：`hymn_display.dart` 仅判 `voices.length > 1`，而 `voices` 来自 **DB 的版本表**
     （§1.4「DB 不裁剪」）→ 即使包内只剩 1 个文件，`389` 仍会显示 `👥`。
- **修复（2026-12-04）**
  - `tools/build_android_media_packs.py`：新增 `VOCAL_CHOIR_VERSION = '四部合唱版'`，vocal 分支改为
    `version == VOCAL_CHOIR_VERSION`；新增 `--kind` 参数（只重建某一类，不覆盖 `SHA256SUMS.txt`）。
    重建 `vocal-0-237` / `vocal-238-474`（**237 / 237** 条，389 文件夹只剩 `389_四部合唱版.m4a`），
    同步 `installer/output/android/SHA256SUMS.txt` 两行（其余 4 包哈希未变）。
  - `hymn_app/lib/widgets/hymn_display.dart`：`_buildControls` 与 `_buildControlsCompact` 的 `👥` 条件
    改为 `kFullAudioVariant && voices.length > 1`（版本切换 = 全量版专属）。
  - `tools/android_ui_action_test.ps1`：`Case_A04` 的 vocal 分支由「须含 👥 说明」改为**反向断言**（见 NG-10 撤回）。
- **复测（2026-12-04/05，确定性证据）**
  | 场景 | 期望 | 实测 |
  | --- | --- | --- |
  | 新包内容 | `vocal-238-474` 389 只含整曲合唱版 | 条目 **237**（原 241）、`389` 只剩 `389_四部合唱版.m4a` ✅ |
  | 干净重导（vocal×2） | 设备 474 个音频、389 目录 1 个音频 | `find` = **474**、`394_389.../` = 1 个 ✅ |
  | **vocal 形态**（`→ vocal`） | 389 无 `👥`、标题仍带「（替代音频）」、能出声 | 语义树无 `人声版本列表`；`第 389 首《亲近，更亲近》（替代音频）`；`PLAYING` + 1 active track ✅ |
  | **full 形态**（再导 `piano-0-237` → `→ full`） | 版本栏「钢琴 / 人声」双按钮 + 389 **有** `👥` | 语义树见 `钢琴` `人声` + `共 5 个人声版本`；标题**无**替代后缀（full 不标替代）✅ |
  | `A04` | OK（10 节、无 👥 说明） | **OK**（29 s）✅ |
- **口径修正联动**：`vocal_ui_action_test_cases.md` 的 §1.4 表 / §二 速查 / A04 / G06 / G07 / L02 / M05 / N06 已按设计改写，
  其中 `G06`、`M05`、`N06` → **N/A（full 专属）**，`G07` → **OK（扩展到 389）**。
- **追加收口（2026-12-05，方案 A）：Android full 的 `👥` 空壳**
  - 现象：`👥` 的显隐取自 **DB 版本表**（§1.4「DB 不裁剪」），而 Android full 只打包 `鋼琴版 + 人聲版`
    （合唱类不打包）→ Android full 上 `389` 等 46 首「DB 多版本」曲目仍会列出**没有文件**的版本项。
  - 修法：`AudioService.playableVersions()` = `availableVersions()` ∩ `_hasAudioFile()`（与 `playHymn` 同判据），
    UI 的 `voiceVersions` / `_cycleAudioVersion` 改用可播列表；`filterPlayableVersions()` 为纯函数并加单测。
  - **桌面零改动**：脚本核对 `data/Hymn_Downloads` → DB **1123 个版本条目全部有文件（缺失 0）** → 过滤在 Windows 是 no-op。
  - 复测：`flutter analyze` 0 / `flutter test` **91/91**；Android full（导入 piano + vocal 三包 → `→ full`）：
    `第 389 首` 显示「钢琴 / 人声」双按钮、**无 `👥`**；播放 `PLAYING` + 1 active track（走 `四部合唱版` 替代）。
- **遗留（观察，非缺陷）**：叠加导入（先人声包再钢琴包）时 `J01` 的「文件数增量 = 导入 − 丢弃」会小于导入数
  （同名文件覆盖，实测 474 → 708，增量 234 / 导入 237）——这是同目录覆盖的预期行为，测试脚本可加「已知同名数」白名单。

### 观察（非缺陷，避免误判）

- 第 389 首 `👥` 菜单只有 5 个**四部合唱**版本、没有「人聲版」——因为该曲数据本身只有合唱版本（`394_389親近更親近/` 5 个 `四部合唱*`），不是过滤 bug。
  > 2026-12-05 追加：`👥` 现按「可播文件」过滤（`playableVersions`），Android 侧人声可播版本恒为 1 → `👥` 不再出现（见 NG-12 追加收口）。
- `media_session.position` 长时间不变属正常（`speed=1.0` 由系统外推）；本轮所有「真出声」判据统一用 `dumpsys media.audio_flinger` 的 `Tracks of which N are active`（N≥1）。
- 首次启动 `POST_NOTIFICATIONS` 权限弹窗会**全屏遮挡**语义树（`com.google.android.permissioncontroller`），
  未授权时任何依赖 `uiautomator dump` 的用例都会读不到标题/手册 → 本轮先授权再跑脚本（`A03` 单独复验权限链）。

---

## 七、脚本增强与口径校准（本轮，**未放宽断言**）

| # | 改动（`tools/android_ui_action_test.ps1`） | 理由 |
| --- | --- | --- |
| 1 | `Get-TopTitleNode` / `Case_B02` 标题正则接受**文档化后缀**「（替代音频）」：`^第 \d+ 首《.+?》(（替代音频）)?$` | 该后缀是 B06 的正式功能；旧正则只认 `》$`，把 4 条用例判成假 NG |
| 2 | `Case_J07` 期望形态按 `-Round` 取（piano/vocal/full），并区分「无版本切换按钮」措辞 | 原实现写死 `→ piano`，vocal 轮必假 NG；piano 行为零变化 |
| 3 | `Case_A04` 章节数按形态取**精确值**（lite 9 / 音频 10），vocal 轮新增「手册含 👥 说明」断言 | 旧断言写死 9（piano 轮已记 P3 文档口径），音频形态实际 10 = lite + 「播放」一节 |
| 4 | `Case_A05` / `Case_B05` / `Case_F07` / `Case_M01` 在音频形态下**断言前先暂停** | 这些入口（列表点歌 / 搜索结果）在音频形态会**自动起播** → 播放中 `uiautomator` 必失败，旧实现会把后续用例连累成 N/A |
| 5 | `Case_J04` 日志扫描 `-Lines 2000 → 40000` | 导入发生在会话早段，日志按天累积（实测 3523 行），末尾 2000 行已不含导入日志 |
| 6 | `Get-Ui`：非播放态 dump 失败时做最长 ~12 s 退避重试（`Test-MediaPlaying` 判定） | 启动初始化动画会让 dump 短暂失败；**真在播放时仍抛 `UI_TREE_UNREADABLE` → 记 N/A**（口径不变） |
| 7 | `-Round vocal` 编排补 `J01/J04/J05`（与 `-Round piano` 对齐） | 形态轮一致性 |
| 8 | `vocal_ui_action_test_cases.md`：13 组区间行（B01~B05 / C03~C05 / D01~D04 / F01~F03 / F05~F07 / H01~H03 / H05~H06 / I01~I02 / I05~I07 / K01~K03 / N01~N05 / O01~O07 / `L02'`）展开为逐条行 | 脚本只解析「一条一行」，区间行会被判「不在用例清单中」；**期望文本未改**，解析数 47 → **91** |
| 9 | `Case_A04`（vocal）：断言由「手册须含『👥 多人声版本』」改为**反向断言**「不得出现」 | NG-10 撤回后（单音频版无版本切换），原断言方向错误；2026-12-04 复测 A04 → **OK** |
| 10 | `tools/build_android_media_packs.py`：vocal 合唱白名单精确到 `四部合唱版` + 新增 `--kind` 只重建单类 | NG-12：原 `'合唱' in version` 把 389 的 4 个分部版也打进包（多 4.2 MB）并诱发 `👥` |

> 注意：本次**没有**修改任何产品代码（Dart/Kotlin），因此无需 `flutter analyze` / `flutter test` 以外的构建复验；
> 本轮仅新增/调整测试脚本与用例清单（测试资产）。

---

## 八、与 piano 基线（2026-11-29 + 修复轮）对比

| 维度 | piano（2026-11-29 / 12-01 复测） | **vocal（本轮）** |
| --- | --- | --- |
| 形态判定 | `钢琴=true / 人声=false → piano` | `钢琴=false / 人声=true → vocal` |
| 播放条 | 三键 + 进度；无 `👥` | 三键 + 进度；**`👥` 仅多版本曲目出现（第 389 首）** |
| 版本栏左组 | 空 | 空（**无「钢琴 / 人声」双按钮**，full 专属） |
| 默认音频版本 | `鋼琴版` ✅ | **应为 `人聲版`，实测落成 `鋼琴版` → NG-11** |
| 替代音源 | 1 首（249） | **11 首全部出声**（3/389 合唱 + 9 首鋼琴），丢弃 0 / 自检 0 缺失 |
| 通知链（NG-8 修复后） | `PLAYING(3)` + `FOREGROUND_SERVICE` 通知 | 同（`channel=com.echohymn.app.playback`、`actions=3`） |
| 息屏保活（NG-9 修复后） | 32 min / 第 15 首 | 本轮 30 min soak（见 §五·附） |
| 旋屏进度（NG-5 修复后） | 保持 | `O07` OK（第 2 / 4 节保留，脚本断言） |
| 手册 | 10 节（多「播放」）→ P3 文档口径 | 10 节 ✅，但缺 `👥` 说明 → NG-10 |

---

## 九、遗留与下一步

| 项 | 说明 | 建议 |
| --- | --- | --- |
| **NG-11**（P1） | ~~vocal 默认版本硬编码 `鋼琴版`~~ → **✅ 2026-12-03 已修**（`defaultAudioVersionFor` 唯一口径 + `loadHymn` 解析实际版本；`flutter analyze` 0 / `flutter test` 87/87） | 已关闭；真机可抽查「旧钢琴安装切人声」 |
| **NG-12**（P2） | ~~vocal 出现设计外 `👥` + 数据包多打 4 个分部合唱~~ → **✅ 2026-12-04 已修**（打包白名单精确化 + `👥` 按 `kFullAudioVariant` 门控；vocal 复测无 👥、full 复测保留 👥 + 双按钮） | 已关闭 |
| ~~**NG-10**（P2）~~ | ~~手册缺 `👥` 说明~~ → **❌ 撤回**（单音频版设计上无版本切换，手册正确） | 已关闭 |
| full 轮（`G06` / `M05` / `N06` / `K11~K14` 等） | 本轮 vocal 口径修正后，这些**版本切换类**项均移交 full 轮 | 下一轮 full 验证 |
| K05 跨应用焦点抢占 | 模拟器无第二个播放器 | **真机**补验（与 piano 轮同一遗留） |
| NG-7 冷启动五线谱 ANR | 模拟器软 GPU 首帧超时 | 真机复核（沿用 piano 轮结论） |
| C07 歌单队列 | 未执行（需建歌单） | 下一轮或 full 轮补 |
| F08 极限对齐 | 只验「切回自动立即对齐」 | 需要时补「手动期间进度走过」对照 |
| O08 | 本轮 30 min soak | 结论见 §五·附 |
| full 轮 | 唯一未跑形态 | 双版本按钮（钢琴/人声）+ 合并循环，需 6 包全导 |

---

## 十、证据索引

| 类型 | 路径 |
| --- | --- |
| 自动段报告 | `reports/VOCAL_UI_TEST_REPORT_2026-12-03_auto.md` · `_auto2` · `_auto3` · `_auto4` · `_auto5`（分批） |
| 导入段报告 | `reports/VOCAL_UI_TEST_REPORT_2026-12-03_J01_vocal0.md` · `_J01_vocal238.md` · `_J01_scores0.md` · `_J01_scores238.md` |
| 脚本截图 | `_shots/android/<编号>.png`（A02…O07） |
| 手工截图 | `_shots/android/vocal/`：`G02_playing.png` · `K04_shade.png` · `E02_jianpu2.png` · `E03_staff2.png` · `E05b_restart_staff.png` · `H05_empty.png` · `I01_I02_theme_font.png` · `I03_I04_settings_material.png` · `a04`（= `l_a04_audio_section.png`）· `k07_<编号>.png`（11 张）· `l_*.xml/.png`（语义树快照） |
| 状态/日志副本 | `m04_state.json` · `m05_state.json` · `e_state4.json` · `app_2026-12-03.log` · `app_g03.log` · `app_g05b.log` · `app_m05.log` · `app_f08c.log` · `k07_app.log` |
| 文件清单 | `filelist.txt`（1426 条设备侧素材路径） |

### 十·附 O08 soak 采样（设备时钟）

| 时刻 | PID | lastStartId | active track | 当前曲目（日志） |
| --- | --- | --- | --- | --- |
| 15:59（起点） | 29432 | 6 | 1 | —（屏幕 `Asleep`） |
| 16:02 | 29432 | 7 | 1 | 386《我得一友》 |
| 16:08 | 29432 | 9 | 1 | 388《靠近耶穌慈懷》 |
| 16:13 | 29432 | 11 | 1 | 390《主！我願更親近》 |
| 16:18 | 29432 | 12 | 1 | 391《永不孤單》 |
| 16:23 | 29432 | 14 | 1 | 393《聽！良牧慈愛》 |
| 16:28 | 29432 | 16 | 1 | 395《向高處行》 |
| **16:31（跨 32 min）** | **29432** | **17** | **1** | **396《我要真誠》**（UI 1:54 / 第 2·3 节） |

- 全程 `mWakefulness=Asleep`、`isForeground=true`、通知带 `FOREGROUND_SERVICE`；
  logcat `FATAL EXCEPTION` / `ForegroundServiceStartNotAllowed` / `Background started FGS: Disallowed` /
  `HardeningEnforcer … ignored` **均 0 条** → **O08 通过**（NG-9 修复在 vocal 形态同样成立）。

