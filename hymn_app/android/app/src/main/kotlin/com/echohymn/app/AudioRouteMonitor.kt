package com.echohymn.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.MethodChannel

/**
 * 蓝牙输出设备断开 → 通知 Dart 自动暂停播放（2026-12-25 首版；2026-12-25 v2.1.0 加固）。
 *
 * 通道：`echo_hymn/audio_route`（由 [MainActivity.configureFlutterEngine] 注册）
 * - Dart → Native：`startAudioRouteMonitor` / `stopAudioRouteMonitor` /
 *   `setPlaybackActive {active}`（播放中才启用轮询兜底，省电）
 * - Native → Dart：`onAudioOutputLost {reason, deviceName, platform}`
 *
 * **三路原生信号互补**（都可触发，Dart 侧按 2 秒去重）：
 * 1. [AudioManager.registerAudioDeviceCallback]`onAudioDevicesRemoved` —— 蓝牙输出设备被移除
 *    （**精准区分蓝牙 / 有线**：只看被移除设备的类型；2026-12-30 起还记录 `wasBt/nowBt` 日志，
 *    且「此前没有蓝牙输出时」不误报）；
 * 2. `ACTION_AUDIO_BECOMING_NOISY` —— 官方建议媒体应用响应的广播；**只要此前的输出里有蓝牙**
 *    就按蓝牙断开处理（2026-12-25 加固：原实现还要求「此刻已无蓝牙输出」，但广播常常先于
 *    设备列表更新到达 → 会被误跳过）；
 * 3. **播放中的轮询兜底**（[POLL_INTERVAL_MS]）：设备列表里蓝牙输出从「有」变「无」→ 通知
 *    （防个别 ROM 的设备回调 / 广播漏发），并且**每拍刷新 `bluetoothOutputConnected`**
 *    （2026-12-30：原先只在 start/added/removed 更新，漏掉一次 added 会造成 becoming-noisy
 *    分支被 `wasBt=false` 跳过 → 真实断开被误判为「忽略」）。仅播放中轮询。
 *
 * **2026-12-30 真机反馈「关闭系统蓝牙会暂停、但耳机 / 车载自己断开（系统蓝牙仍开）时不暂停」**：
 * 根因**不在本文件**——那一版的安装包误用了 lite flavor（`com.echohymn.app.lite`），
 * `main()` 判 `kHasAudio=false` → **媒体会话与前台服务没初始化** → 真机（HyperOS）在息屏 /
 * 后台时对进程限权，原生上报无法送达 Dart 侧；详见 `lib/services/media_session.dart` 与
 * `tools/build_android_installer.ps1`（已加 full flavor 护栏）。
 * 注：`AudioManager.getDevicesForAttributes()`（取「当前活动输出」）在 compileSdk 36 公开 SDK
 * 里不可用（编译报 Unresolved reference），故判据仍用 `getDevices(GET_DEVICES_OUTPUTS)`。
 *
 * **「蓝牙设备」类型（2026-12-25 加固：Android 17 新增了 3 个 BLE 类型）**：
 * 7 SCO / 8 A2DP / 23 HEARING_AID(ASHA) / 26 BLE_HEADSET / 27 BLE_SPEAKER / 30 BLE_BROADCAST /
 * 33 BLE_HEARING_AID / 34 BLE_CENTRAL / 35 BLE_CENTRAL_BROADCAST；对未知新类型再按系统
 * `AudioDeviceInfo.toString()` 里的类型名（`TYPE_BLUETOOTH*` / `TYPE_BLE*`）兜底。
 * 有线（耳机 / USB / HDMI）一律不算 → **拔有线耳机不暂停**（保持既有行为不变）。
 *
 * **生命期**：状态是应用级（object）+ 监听注册在 `applicationContext` 上 ——
 * 播放服务在后台时 Activity 可能被销毁 / 重建（返回键退出界面后音频仍在播），
 * 挂在 Activity 上会让监听随之消失。注销只由 Dart 侧 `stop`（`AudioService.dispose`）触发。
 */
internal object AudioRouteMonitor {
    private const val TAG = "EchoHymn"

    /** 播放中轮询兜底间隔（毫秒）—— 仅在 `setPlaybackActive(true)` 期间运行 */
    private const val POLL_INTERVAL_MS = 700L

    /**
     * 蓝牙音频输出设备类型（`AudioDeviceInfo.TYPE_*` 数值）。
     *
     * 33/34/35 是 Android 17 新增常量（`TYPE_BLE_HEARING_AID` / `TYPE_BLE_CENTRAL` /
     * `TYPE_BLE_CENTRAL_BROADCAST`），compileSdk 36 里没有符号 → 写数值（旧系统不会产出这些值）。
     */
    private val BLUETOOTH_AUDIO_TYPES = setOf(
        AudioDeviceInfo.TYPE_BLUETOOTH_SCO,   // 7
        AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,  // 8
        AudioDeviceInfo.TYPE_HEARING_AID,     // 23（ASHA，蓝牙助听器）
        AudioDeviceInfo.TYPE_BLE_HEADSET,     // 26
        AudioDeviceInfo.TYPE_BLE_SPEAKER,     // 27
        AudioDeviceInfo.TYPE_BLE_BROADCAST,   // 30
        33,                                   // TYPE_BLE_HEARING_AID（Android 17）
        34,                                   // TYPE_BLE_CENTRAL（Android 17）
        35,                                   // TYPE_BLE_CENTRAL_BROADCAST（Android 17）
    )

    /** Dart 侧通道（由 MainActivity 在 configureFlutterEngine 中设置） */
    private var channelRef: MethodChannel? = null
    private var appContextRef: Context? = null
    private var monitoring = false
    private var playing = false
    /** 最近一次「输出列表里是否有蓝牙输出」——用于判断「有 → 无」的掉落 */
    private var bluetoothOutputConnected = false
    private var deviceCallback: AudioDeviceCallback? = null
    private var noisyReceiver: BroadcastReceiver? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    /** 当前是否已注册监听（调试 / 日志用） */
    fun isMonitoring(): Boolean = monitoring

    /** 类型是否属于蓝牙音频输出（已知枚举） */
    private fun isBluetoothAudioOutput(type: Int): Boolean = type in BLUETOOTH_AUDIO_TYPES

    /**
     * 是否为蓝牙设备：先查已知类型；**未知类型**再按系统类型名兜底
     * （`AudioDeviceInfo.toString()` 形如 `AudioDeviceInfo:[type:TYPE_BLE_CENTRAL ...]`，
     * 这样以后 Android 再加 BLE 类型也不会漏）。
     */
    private fun isBluetoothDevice(info: AudioDeviceInfo): Boolean {
        if (isBluetoothAudioOutput(info.type)) return true
        val text = try {
            info.toString()
        } catch (e: Exception) {
            return false
        }
        return text.contains("TYPE_BLUETOOTH") || text.contains("TYPE_BLE")
    }

    /** 设备列表的可读摘要（日志用，如 `8:A2DP|2:speaker`） */
    private fun devicesSummary(devices: Array<out AudioDeviceInfo>): String =
        devices.joinToString("|") { "${it.type}:${it.productName ?: ""}" }

    /**
     * 当前**输出设备列表**里是否有蓝牙设备。
     * **返回 null = 查询失败**（调用方按「未知」处理，绝不把失败当成「蓝牙已断开」）。
     *
     * 备注（2026-12-30）：`AudioManager.getDevicesForAttributes()`（「当前活动输出」）在
     * compileSdk 36 的公开 SDK 里**不可用**（编译报 Unresolved reference），故仍用
     * `getDevices(GET_DEVICES_OUTPUTS)`；真机「耳机 / 车载断开不暂停」的根因是
     * **没有前台服务导致后台进程被限权**（见 `media_session.dart`），不是本判据。
     */
    private fun hasBluetoothOutput(am: AudioManager): Boolean? {
        val devices = try {
            am.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
        } catch (e: Exception) {
            Log.w(TAG, "getDevices(GET_DEVICES_OUTPUTS) failed: $e")
            return null
        }
        return devices.any { isBluetoothDevice(it) }
    }

    /** 向 Dart 上报「蓝牙输出设备断开」（必须在主线程派发） */
    private fun notifyOutputLost(reason: String, deviceName: String) {
        val ch = channelRef ?: return
        val payload = mapOf(
            "reason" to reason,
            "deviceName" to deviceName,
            "platform" to "android",
        )
        if (Looper.myLooper() == Looper.getMainLooper()) {
            ch.invokeMethod("onAudioOutputLost", payload)
        } else {
            mainHandler.post { ch.invokeMethod("onAudioOutputLost", payload) }
        }
    }

    /**
     * 播放状态（Dart 侧在 `PlayerState.playing` 变化时调用）。
     * 只有在播放中才跑 [pollRunnable] 轮询兜底 —— 不播放时零开销。
     */
    fun setPlaybackActive(active: Boolean) {
        if (playing == active) return
        playing = active
        mainHandler.removeCallbacks(pollRunnable)
        if (active && monitoring) {
            mainHandler.postDelayed(pollRunnable, POLL_INTERVAL_MS)
        }
    }

    /** 播放中的轮询兜底：蓝牙输出「有 → 无」→ 通知（防个别 ROM 的设备回调 / 广播漏发） */
    private val pollRunnable = object : Runnable {
        override fun run() {
            if (!monitoring) return
            val app = appContextRef
            if (app != null) {
                val am = app.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                val btNow = hasBluetoothOutput(am)
                if (btNow != null) {
                    if (bluetoothOutputConnected && !btNow) {
                        Log.i(TAG, "audio route poll: bluetooth output gone")
                        notifyOutputLost("bluetooth-device-gone", "")
                    }
                    // 每拍刷新标志：既用于下一次「有→无」判定，也供 becoming-noisy 分支参考
                    bluetoothOutputConnected = btNow
                }
            }
            if (monitoring && playing) {
                mainHandler.postDelayed(this, POLL_INTERVAL_MS)
            }
        }
    }

    /**
     * 开始监听「蓝牙输出设备断开」（Dart 侧 `AudioRouteMonitor.start` 触发）。
     *
     * 重复调用安全：已启动时只更新通道引用（Activity 重建后通道对象会换新）。
     */
    fun start(appContext: Context, channel: MethodChannel) {
        channelRef = channel
        if (monitoring) return
        appContextRef = appContext
        val am = appContext.getSystemService(Context.AUDIO_SERVICE) as AudioManager

        val cb = object : AudioDeviceCallback() {
            override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) {
                Log.i(TAG, "audio devices added: ${devicesSummary(addedDevices)}")
                if (addedDevices.any { isBluetoothDevice(it) }) {
                    bluetoothOutputConnected = true
                }
            }

            override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>) {
                Log.i(TAG, "audio devices removed: ${devicesSummary(removedDevices)}")
                val removedBt = removedDevices.firstOrNull { isBluetoothDevice(it) } ?: return
                val wasBt = bluetoothOutputConnected
                hasBluetoothOutput(am)?.let { bluetoothOutputConnected = it }
                val name = removedBt.productName?.toString() ?: ""
                Log.i(TAG, "bluetooth output removed: type=${removedBt.type} name=$name" +
                    " wasBt=$wasBt nowBt=$bluetoothOutputConnected")
                // 只有「此前输出里有蓝牙」才算蓝牙断开（有线耳机拔出 → wasBt=false → 不暂停）
                if (!wasBt) {
                    Log.i(TAG, "bluetooth output removed but wasBt=false: ignored")
                    return
                }
                notifyOutputLost("bluetooth-device-removed", name)
            }
        }
        try {
            am.registerAudioDeviceCallback(cb, mainHandler)
            deviceCallback = cb
        } catch (e: Exception) {
            Log.w(TAG, "registerAudioDeviceCallback failed: $e")
        }

        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent?.action != AudioManager.ACTION_AUDIO_BECOMING_NOISY) return
                val btNow = hasBluetoothOutput(am)
                Log.i(TAG, "ACTION_AUDIO_BECOMING_NOISY: wasBt=$bluetoothOutputConnected nowBt=$btNow")
                // 有线耳机拔出等场景：此前并没有蓝牙输出 → 不处理（既有行为不变）。
                // 2026-12-25 v2.1.0：不再要求「此刻已无蓝牙输出」—— 广播常常先于设备列表
                // 更新到达（此刻 btNow 仍为 true），原条件会把真实的蓝牙断开误跳过。
                if (bluetoothOutputConnected) {
                    bluetoothOutputConnected = false
                    Log.i(TAG, "ACTION_AUDIO_BECOMING_NOISY: bluetooth output lost")
                    notifyOutputLost("bluetooth-becoming-noisy", "")
                }
            }
        }
        val filter = IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY)
        try {
            // Android 13+ 动态注册必须显式声明导出属性；系统广播用 RECEIVER_NOT_EXPORTED 仍可收到
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                appContext.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                appContext.registerReceiver(receiver, filter)
            }
            noisyReceiver = receiver
        } catch (e: Exception) {
            Log.w(TAG, "registerReceiver(ACTION_AUDIO_BECOMING_NOISY) failed: $e")
        }

        bluetoothOutputConnected = hasBluetoothOutput(am) ?: false
        monitoring = true
        Log.i(TAG, "audio route monitor started (bluetoothOutputConnected=$bluetoothOutputConnected)")
        // 若开始监听时已在播放，立刻挂上轮询兜底
        mainHandler.removeCallbacks(pollRunnable)
        if (playing) mainHandler.postDelayed(pollRunnable, POLL_INTERVAL_MS)
    }

    /** 停止监听（Dart 侧 `stopAudioRouteMonitor`：`AudioService.dispose`）——可重复调用 */
    fun stop(appContext: Context) {
        if (!monitoring) return
        monitoring = false
        mainHandler.removeCallbacks(pollRunnable)
        val am = appContext.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        deviceCallback?.let {
            try {
                am.unregisterAudioDeviceCallback(it)
            } catch (e: Exception) {
                Log.w(TAG, "unregisterAudioDeviceCallback failed: $e")
            }
        }
        deviceCallback = null
        noisyReceiver?.let {
            try {
                appContext.unregisterReceiver(it)
            } catch (e: Exception) {
                Log.w(TAG, "unregisterReceiver(ACTION_AUDIO_BECOMING_NOISY) failed: $e")
            }
        }
        noisyReceiver = null
        appContextRef = null
        bluetoothOutputConnected = false
        Log.i(TAG, "audio route monitor stopped")
    }
}
