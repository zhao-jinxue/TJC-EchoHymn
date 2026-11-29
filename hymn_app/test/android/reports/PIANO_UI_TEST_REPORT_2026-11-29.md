# Android piano 轮测试报告（2026-11-29 · **未完成 · 阻塞于 P0**）

> 基线：commit `3402314` ｜ 设备 `emulator-5554`（Android 16 / 1080x2400 / 420dpi）｜ 目标形态：**piano**
> 被测包：`com.echohymn.app.lite` v1.9.12（本地 lite x64 包；形态由素材决定）

## 一、执行到哪一步

1. **门禁**：`git status` 空 ｜ HEAD `3402314` ｜ `adb shell id` = root ｜ 视口已复位 —— 通过
2. **干净基线**：`-Fresh -Cases A01` → **A01 OK**；首次启动形态 = lite（设备日志碎片含 `→ lite`）
3. **通道 A 准备**：4 个包 push 到 `/sdcard/Download/`（piano 545 + 601 MB、scores 238 + 250 MB，合计 ≈1.63 GB，耗时 ≈3 min）
4. **应用内导入「钢琴」前半包** → **崩溃（见 NG-1）**，连续 2 次复现
5. **未完成**：导入剩余 3 包、形态判定为 piano、piano 形态的 UI/播放条/通知/替代/版本项、
   `logcat` 全量自查、报告回填与用例文档回填

## 二、NG 明细

### NG-1［P0］导入钢琴数据包时应用崩溃（确定性复现 2/2）

- **操作**：⋮ → 设置 → 数据导入（压缩包）→「导入钢琴」→ DocumentsUI → Downloads → `piano-0-237.zip`
- **现象**：进度进行 **8~12 s**（已落盘 **50** 个文件）后进程被杀、回到桌面；应用日志只有
  `数据包导入开始：钢琴音频`，**没有**「导入结束」
- **复现**：2/2 —— ①导入开始 12:20:22（设备 UTC）→ 12:20:34 崩溃；②导入开始 12:24:08 → 12:24:16 崩溃
- **崩溃堆栈（logcat，设备 UTC 12:24:16）**：

  ```text
  E AndroidRuntime: FATAL EXCEPTION: Thread-5
  E AndroidRuntime: Process: com.echohymn.app.lite, PID: 20831
  E AndroidRuntime: java.lang.RuntimeException: Methods marked with @UiThread must be executed
                    on the main thread. Current thread: Thread-5
  E AndroidRuntime:  at io.flutter.embedding.engine.FlutterJNI.ensureRunningOnMainThread
  E AndroidRuntime:  at io.flutter.embedding.engine.FlutterJNI.dispatchPlatformMessage
  E AndroidRuntime:  at r0.i.b
  E AndroidRuntime:  at android.support.v4.media.i.b
  E AndroidRuntime:  at a1.o.d
  E AndroidRuntime:  at h0.b.run
  E AndroidRuntime:  at java.lang.Thread.run
  ```

- **崩溃后落盘**：`files/Hymn_Downloads/**` = **50 个文件**（第 1~50 首 `*_鋼琴版.m4a`）
- **已排除**：lite 形态**未**调用 `audio_service` 初始化（`main.dart` L27 有 `kHasAudio` 守卫，
  应用日志无「通知权限」「媒体会话初始化完成」）→ 该 media session 由插件**原生侧组件**创建
- **待定位**：谁创建了 session、为何从后台线程向 Flutter 派发平台消息
  （候选：`com.ryanheise.audioservice.MediaButtonReceiver` / `AudioService` 前台服务在 Android 16 上的回调线程）

### NG-2［P1］lite 形态仍存在 media session（口径不符 + 断言漏洞）

- **事实**：`adb shell dumpsys media_session` 含
  `media-session com.echohymn.app.lite/media-session/377 (userId=0)`，
  `mediaButtonReceiver=… com.ryanheise.audioservice.MediaButtonReceiver`
- **冲突**：项目定稿口径要求 lite「**无播放条 / 无媒体会话 / 无通知权限**」
- **测试漏洞**：`Case_A03` 只断言「**应用日志**无媒体会话 / 通知权限」→ 漏检平台侧 session。
  建议补一条 `dumpsys media_session` 断言（属**测试口径增强**，需你批准后再改）

## 三、结论与建议

- **piano 轮未完成，不宣布通过**；导入链路（J 组）在第一步即 P0，后续播放/通知/替代等项无法用真实素材验收
- 建议顺序：① 先定位并修复 **NG-1（P0）** → ② 确认 NG-2 是否同根因（同根因则一并修）
  → ③ 清空素材后重跑 piano 轮
- **备选（不改代码先拿覆盖）**：用**通道 B**（root 直接拷 `Hymn_Downloads`，跳过 SAF 导入）
  把 piano 形态除 J 组以外的项测完，J 组保持 NG
- **设备当前状态**：lite 包 + `/sdcard/Download` 4 个 zip + `files/Hymn_Downloads` 残留 50 个文件
  （前十首已有钢琴音频 → 冷启动会被判定为 **piano**；属"半成品素材"，51 首以后播放会失败）

## 五、更新（同日 21:0x）：P0 已定位并修复 → 形态已到 piano，但轮次仍未完成

### 5.1 根因（不是插件问题，是**我们自己的 Kotlin 代码**）

用 `build/app/outputs/mapping/liteRelease/mapping.txt` 还原崩溃帧：

| 崩溃帧 | 真实符号 |
| --- | --- |
| `h0.b` | **`com.echohymn.app.MainActivity$$ExternalSyntheticLambda3`**（我们的后台导入线程） |
| `a1.o` | `io.flutter.plugin.common.MethodChannel` |
| `r0.i` | `io.flutter.embedding.engine.dart.DartMessenger` |
| `android.support.v4.media.i` | R8 方法合并后的库类名（干扰项） |

即：`MainActivity.kt` 里 `Thread { importZip(...) }`（L123）在**后台线程**直接
`packChannelRef?.invokeMethod("packProgress", …)`（`processed % 50 == 0` 处）→ 新引擎要求主线程 → 崩溃。
**与「第 50 个文件必崩」完全吻合**；「导入完整素材（选择目录）」每 20 个文件同理（同一 bug）。

### 5.2 修复（`MainActivity.kt`，5 处通道回调）

- 新增 `postToFlutter { }`：主线程直接执行、否则 `Handler(Looper.getMainLooper()).post`
- 覆盖：`importProgress` / `importDone` / `packProgress` / `packDone`（早退 + 正常结束）共 5 处
- 修复范围**仅 Android 原生导入通道**；Dart 与 Windows 桌面零改动

### 5.3 验证

| 项 | 结果 |
| --- | --- |
| 重建 lite x64 包 | BUILT（55.6 MB，66.7 s） |
| `-Fresh -Cases A01` | **OK**，素材清零（残留 50 文件已随卸载清掉） |
| 导入 `piano-0-237.zip` | **成功**：`数据包导入结束：钢琴音频 ｜ 导入 237 / 规则外丢弃 0 / 失败 0`（49 s），无崩溃 |
| 落盘 | `files/Hymn_Downloads` = **237** 个文件 |
| 形态判定 | 冷启动日志 `抽样 10 首：钢琴=true / 人声=false / 扫描图=false → piano`；主界面出现「播放」控件 |

### 5.4 新发现（待跟进，未修）

- **导入大包时进度/收尾异常**：第二次「导入钢琴」交互后，进度对话框停在
  `已处理 201 个（导入 200 / 规则外丢弃 0）`、落盘文件数不再增长（仍 237），
  应用日志无「导入结束」；强杀重启后状态正常。**待确认**：是重复导入同一包（覆盖同名 → 计数不增）、
  还是大包在特定条目上卡住（需带进度日志复现）；本轮按「未完成」处理，不记 OK。

### 5.5 轮次状态

- **piano 轮仍未完成**（用户素材只导入了 `piano-0-237`；`piano-238-474` / 两个 `scores-*` 未导入）
  → J 组只验证了「单包导入成功」这一条，其余项（播放条 / 通知 / 替代 / 版本 / 扫描图模式）待继续
- `NG-2`（lite 仍有 media session）**仍未处理**，等你的修法选择

## 四、证据索引

| 项 | 位置 |
| --- | --- |
| 崩溃堆栈 | 本报告 §二 NG-1；`adb logcat -d | Select-String 'FATAL EXCEPTION'` |
| 应用日志（修复前导入中止） | 设备 `files/logs/app_2026-11-29.log`（12:20:22 / 12:24:08 两次「数据包导入开始」后无「导入结束」） |
| 落盘文件数（修复前） | `find files/Hymn_Downloads -type f | wc -l` → 50 |
| 修复后导入成功 | 同日志 12:55:13「导入 237 / 规则外丢弃 0 / 失败 0」；`find … | wc -l` → 237 |
| media session | `adb shell dumpsys media_session`（`com.echohymn.app.lite/media-session/377`） |
