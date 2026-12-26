# 🔵 蓝牙输出设备断开 → 自动暂停（实现 + 踩坑清单）

> 建立：2026-12-25（v2.0.10 首版 / v2.1.0 Android 修复 / v2.1.1 复验通过）。
> **新会话要动「蓝牙相关功能」前必须先读本文件**（踩过的坑全在这里，别再踩第二轮）。

## 一、现状（已实现并双端真机验证）

| 项 | 位置 |
| --- | --- |
| 纯逻辑（容错 + 暂停判定） | `hymn_app/lib/models/audio_route_policy.dart` |
| 平台通道封装（渠道 / 重试 / 幂等） | `hymn_app/lib/platform/audio_route_monitor.dart` |
| 接入点 | `hymn_app/lib/services/audio_service.dart`（`_init` 里 `kHasAudio` 才 `start`、`handleAudioOutputLost`、`dispose` 里 `stop`、`PlayerState.playing` 变化时 `setPlaybackActive`） |
| Windows 原生 | `hymn_app/windows/runner/flutter_window.{h,cpp}`（`IMMNotificationClient` + `EvaluateAudioRoute`）+ `runner/CMakeLists.txt`（`propsys.lib`） |
| Android 原生 | `hymn_app/android/app/src/main/kotlin/com/echohymn/app/AudioRouteMonitor.kt`（应用级 object）+ `MainActivity.kt`（只注册通道） |
| 测试 | `hymn_app/test/audio_route_test.dart`（16 条：事件解析 / 去重策略 / 通道与回调） |

**通道契约** `echo_hymn/audio_route`（两端方法名一致）：

| 方向 | Method | 说明 |
| --- | --- | --- |
| Dart→Native | `startAudioRouteMonitor` | 开始监听（`AudioRouteMonitor.start`，幂等） |
| Dart→Native | `stopAudioRouteMonitor` | 停止监听（`AudioRouteMonitor.stop`，幂等） |
| Dart→Native | `setPlaybackActive {active}` | 播放态（Android 仅播放中启用轮询兜底；Windows 空实现） |
| Native→Dart | `onAudioOutputLost {reason, deviceName, platform}` | 蓝牙设备已断开；Dart 侧 `AudioRoutePolicy.shouldPause` 判定后 `player.pause()` |

`reason`：`bluetooth-device-removed`（Android 设备移除回调）/ `bluetooth-becoming-noisy`（Android 广播）/
`bluetooth-device-gone`（Android 播放中轮询兜底）/ `bluetooth-device-disconnected`（Windows）。

**不变量**：只有「正在播放」才暂停；同一次断开多路信号按 `AudioRoutePolicy.dedupeWindow`（2 s）去重；
**拔有线耳机不暂停**；**Windows 手动切换输出设备不暂停**；查询失败按「未知」处理，绝不当作「已断开」。

## 二、Windows 踩坑

1. **判定蓝牙端点别用 FriendlyName**（中英文/厂商命名不可靠）。用默认渲染端点的
   `PKEY_Device_EnumeratorName` 以 `BTH` 开头 —— **该属性在音频端点上返回的是父设备枚举器**
   （实测本机 Realtek / 显示器音频都是 `HDAUDIO`，蓝牙是 `BTHENUM` / `BTHLE`）。
2. **`functiondiscoverykeys_devpkey.h` 与 `INITGUID` 冲突**（C2065 + `DEFINE_PROPERTYKEY` 重定义）→
   在 `.cpp` 里**手写 PROPERTYKEY 常量**：EnumeratorName = `{a45c254e-df1c-4efd-8020-67d146a850e0}, 24`；
   FriendlyName = 同 GUID, `14`。
3. **`IMMNotificationClient` 回调在 COM 线程** → 回调里**只 `PostMessage(hwnd, WM_APP+0x41, 0, 0)`**，
   所有 COM 查询放窗口主线程的 `EvaluateAudioRoute`。（`WM_APP + 0x33` 已被托盘占用，别撞。）
4. **区分「蓝牙断开」与「手动切换输出」**：记「上次默认渲染端点若是蓝牙」的 id；默认不再是它时，
   还要 `GetDevice + GetState == DEVICE_STATE_ACTIVE` 确认它**真的不在了**才算断开（仍 ACTIVE = 手动切换 → 不暂停）。
5. `EvaluateAudioRoute` 末尾必须更新/清空 `last_bt_default_id_`，否则重复通知。
6. `CoInitializeEx` 主线程返回 `S_FALSE`（`main.cpp` 已初始化）→ `need_uninit = (hr == S_OK)` 平衡 `CoUninitialize`。
7. `encodable_value.h` 的 `EncodableValue` **只支持 UTF-8 `std::string`**（没有 `std::wstring` 构造）→ `WideToUtf8()`。
8. `/W4 /WX` 编译：别用 `_wcsnicmp`（弃用告警），手写 `StartsWithNoCase`；别把 `IMMDeviceEnumerator` 塞进头文件
   （`flutter_window.h` 只做前向声明 `struct IMMDeviceEnumerator; struct IMMNotificationClient;`）。
9. 真机验证看 `D:\Program Files\EchoHymn\logs\app_*.log`：`原生上报：蓝牙输出设备断开` →
   `蓝牙输出设备已断开 → 自动暂停播放`（2026-12-25 蓝牙音箱 `CF-星际X9 Pro` 实测通过）。

## 三、Android 踩坑（最坑的都在这）

1. **Android 17 新增 3 个 BLE 音频类型**：`TYPE_BLE_HEARING_AID = 33`、`TYPE_BLE_CENTRAL = 34`、
   `TYPE_BLE_CENTRAL_BROADCAST = 35`（compileSdk 36 没有这些符号 → 用 `javap -constants` 从
   `D:\Android\Sdk\platforms\android-37.0\android.jar` 取数值，代码里写好注释）。
   **白名单必须覆盖 7 / 8 / 23(ASHA) / 26 / 27 / 30 / 33 / 34 / 35**，并对**未知类型**用
   `AudioDeviceInfo.toString()` 含 `TYPE_BLUETOOTH` / `TYPE_BLE` 兜底。
   → 旧白名单只有 7/8/26/27/30 造成 **用户 Redmi K70 Ultra（Android 17）真机「断开不暂停」**（v2.1.0 修）。
2. **不要在 `onAudioDevicesRemoved` 里 `firstOrNull{…} ?: return`**（类型不匹配就整个回调静默 return，
   查起来极难）。日志必须先打在过滤之前（`audio devices removed: …`）。
3. **`ACTION_AUDIO_BECOMING_NOISY` 的时序**：广播**常常先于设备列表更新到达** → 不要写
   `蓝牙在前 && !hasBluetoothOutput(now)` 这种条件（会把真实断开误跳过）；用「**此前有蓝牙输出**」
   （`bluetoothOutputConnected` 标志）即算。
4. **区分有线耳机拔出**：只有「此前有蓝牙输出」时 becoming-noisy 才算蓝牙断开（有线-only → 不处理）。
5. **监听必须挂 `applicationContext`（不是 Activity）**，状态放 `object`（应用级）：
   播放服务在后台时 Activity 可能销毁 / 重建，挂 Activity 会让监听**静默失效**。
6. Android 13+ 动态注册必须显式给导出属性：用 `Context.RECEIVER_NOT_EXPORTED`（系统广播仍可达）。
7. **播放中轮询兜底**：`setPlaybackActive` 由 Dart 在 `PlayerState.playing` 变化时调用 → 每 700 ms 查
   `getDevices(GET_DEVICES_OUTPUTS)`，蓝牙输出「有 → 无」→ `bluetooth-device-gone`；不播放时零开销。
   （`hasBluetoothOutput` 返回 **`Boolean?`**：查询异常 = 未知，绝不当「已断开」。）
8. **`AudioDeviceCallback` 是 top-level 类**（`android.media.AudioDeviceCallback`），不是
   `AudioManager.AudioDeviceCallback`（写成后者会编译报 `Unresolved reference`）。
9. `stop()` 要 `removeCallbacks(pollRunnable)`；`unregisterReceiver` 用 applicationContext 且 try/catch。
10. **诊断日志（tag = `EchoHymn`）**：`audio route monitor started (bluetoothOutputConnected=…)`、
    `audio devices added/removed: …`、`ACTION_AUDIO_BECOMING_NOISY: wasBt=… nowBt=…`、
    `audio route poll: bluetooth output gone`、`bluetooth output removed: …`。
    真机取日志：`adb logcat -s EchoHymn`（App 自己的日志在 `/data/data/<pkg>/files/logs/`，非 root 读不到）。

### Android 测试环境坑

- **`adb push` 中文路径会被 Windows 参数编码破坏** → 需要中文路径时：写一个 **UTF-8、LF 行尾** 的 `.sh`，
  `adb push` 到 `/data/local/tmp/x.sh` 再 `adb shell sh /data/local/tmp/x.sh`（`editor` 默认 CRLF，要转换）。
- **模拟器没有蓝牙设备** → 只能验证「监视启动 / 设备回调日志 / 收 becoming-noisy 不误暂停」；
  全链路要**临时强制触发**（`if (true || …)`，验证完**立刻回退并重新编译**，别忘）。
- `adb shell am broadcast -a android.media.AUDIO_BECOMING_NOISY` 需先 `adb root`（root → 按 system uid，
  才能送达 `RECEIVER_NOT_EXPORTED` 的 receiver）。
- 模拟器 x64 测试包：`flutter build apk --release --flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=full`
  （55~56 MB）；要让 App 判为 full 需往 `/data/data/com.echohymn.app.lite/files/Hymn_Downloads/001_<歌名>/`
  放第 1 首的双版本音频（`1_鋼琴版.m4a` + `1_人聲版.mp3`）。
- 首次启动权限框会挡住界面：先 `adb shell pm grant <pkg> android.permission.POST_NOTIFICATIONS`。

## 四、Dart 侧踩坑

1. 通道回调入参**不可信**：`AudioOutputLostEvent.fromMap` 缺 `reason` → 返回 null（丢弃）；
   `deviceName` / `platform` 类型不符 → 空串（事件仍有效）。
2. `setPlaybackActive` 只能在已监听、且支持平台时发；`catch (_)` 吞异常（Windows 旧 native 未实现也不影响）。
3. 暂停走 `_player.pause()`：既有 `onPlayerStateChanged` → `_emitStatus(paused)` → 媒体会话 / 播放条自动同步，
   **不要新建状态机**。
4. Windows 的 `echo_hymn/audio_route` 通道要**应答 `setPlaybackActive`**（返回 true），否则 Dart 收到
   `NotImplemented`。

## 五、验证方法（新功能照抄）

```powershell
cd hymn_app; flutter analyze ; flutter test            # 应为 0 / 206+
cd hymn_app/android; .\gradlew.bat --offline :app:compileLiteReleaseKotlin   # Kotlin 编译
cd hymn_app; flutter build windows --release           # Windows（/W4 /WX）
```

- Windows 真机：装 `installer/output/windows/EchoHymn_Setup_v*.exe` → 播放中拔蓝牙 → 看
  `D:\Program Files\EchoHymn\logs\app_*.log` 是否出现 `蓝牙输出设备已断开 → 自动暂停播放`。
- Android 真机：装 `installer/output/android/EchoHymn-v*.apk` → 播放中关蓝牙 → 应暂停；
  异常时 USB 调试 + `adb logcat -s EchoHymn`。
- **单测别只测纯函数**：`test/audio_route_test.dart` 已示范用 `TestDefaultBinaryMessengerBinding`
  模拟 native 推送与 `setPlaybackActive` 通道调用。

## 六、发布相关（每轮都要做）

- 版本号：`pwsh -NoProfile -File tools/next_version.ps1 -Apply`（**0~10 逐级进位**，规则在 `.clinerules`；
  v2.1.1 之后的下一个是 **v2.1.2**）。
- 新功能若改 UI / 交互 → 两端手册同步（`user_manual_dialog.dart` / `android_manual_sections.dart`，
  Android 章数受 UI 自动化 `A04` 断言：lite 9 节 / 音频形态 10 节）。
- 手册 / 文档措辞只写「当前实态」，不写「新增 / v1.x / 新版」。
- `CODE_REFERENCE.md §2.2.1` 是通道契约的权威记录，改通道必须同步它。

