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
 * 蓝牙输出设备断开 → 通知 Dart 自动暂停播放（2026-12-25）。
 *
 * 通道：`echo_hymn/audio_route`（由 [MainActivity.configureFlutterEngine] 注册）
 * - Dart → Native：`startAudioRouteMonitor` / `stopAudioRouteMonitor`
 * - Native → Dart：`onAudioOutputLost {reason, deviceName, platform}`
 *
 * **两路原生信号互补**（都可能触发，Dart 侧按 2 秒去重）：
 * 1. [AudioManager.registerAudioDeviceCallback] —— 蓝牙输出设备被移除
 *    （**精准区分蓝牙 / 有线**：只看被移除设备的类型）；
 * 2. `ACTION_AUDIO_BECOMING_NOISY` —— 官方建议媒体应用响应的广播（部分机型 / ROM
 *    蓝牙断开只发它、不发设备移除回调）；仅在「此前连着蓝牙输出、此刻已无蓝牙输出」
 *    时才算蓝牙断开 → **拔有线耳机不会走到这里**（保持既有行为不变）。
 *
 * **生命期**：状态是应用级（object）+ 监听见注册在 `applicationContext` 上 ——
 * 播放服务在后台时 Activity 可能被销毁 / 重建（返回键退出界面后音频仍在播），
 * 挂在 Activity 上会让监听随之消失。注销只由 Dart 侧 `stop`（`AudioService.dispose`）触发。
 */
internal object AudioRouteMonitor {
    private const val TAG = "EchoHymn"

    /** Dart 侧通道（由 MainActivity 在 configureFlutterEngine 中设置） */
    private var channelRef: MethodChannel? = null
    private var monitoring = false
    private var bluetoothOutputConnected = false
    private var deviceCallback: AudioDeviceCallback? = null
    private var noisyReceiver: BroadcastReceiver? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    /** 当前是否已注册监听（调试 / 日志用） */
    fun isMonitoring(): Boolean = monitoring

    /**
     * 是否为「蓝牙音频输出设备」类型。
     *
     * A2DP（媒体播放）与 SCO（通话）是经典蓝牙；BLE 系列（API 31+）是低功耗蓝牙音频。
     * 有线（耳机 / USB / HDMI）一律返回 false —— 本功能只对蓝牙断开生效。
     */
    private fun isBluetoothAudioOutput(type: Int): Boolean = when (type) {
        AudioDeviceInfo.TYPE_BLUETOOTH_A2DP, AudioDeviceInfo.TYPE_BLUETOOTH_SCO -> true
        else -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            type == AudioDeviceInfo.TYPE_BLE_HEADSET ||
                type == AudioDeviceInfo.TYPE_BLE_SPEAKER ||
                type == AudioDeviceInfo.TYPE_BLE_BROADCAST
        } else {
            false
        }
    }

    /** 当前输出设备列表里是否还有蓝牙设备（异常时按 false 处理） */
    private fun hasBluetoothOutput(am: AudioManager): Boolean {
        val devices = try {
            am.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
        } catch (e: Exception) {
            Log.w(TAG, "getDevices(GET_DEVICES_OUTPUTS) failed: $e")
            return false
        }
        return devices.any { isBluetoothAudioOutput(it.type) }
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
     * 开始监听「蓝牙输出设备断开」（Dart 侧 `AudioRouteMonitor.start` 触发）。
     *
     * 重复调用安全：已启动时只更新通道引用（Activity 重建后通道对象会换新）。
     */
    fun start(appContext: Context, channel: MethodChannel) {
        channelRef = channel
        if (monitoring) return
        val am = appContext.getSystemService(Context.AUDIO_SERVICE) as AudioManager

        val cb = object : AudioDeviceCallback() {
            override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) {
                if (addedDevices.any { isBluetoothAudioOutput(it.type) }) {
                    bluetoothOutputConnected = true
                }
            }

            override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>) {
                val removedBt =
                    removedDevices.firstOrNull { isBluetoothAudioOutput(it.type) } ?: return
                bluetoothOutputConnected = hasBluetoothOutput(am)
                val name = removedBt.productName?.toString() ?: ""
                Log.i(TAG, "bluetooth output removed: type=${removedBt.type} name=$name")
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
                // 有线耳机拔出等场景：此前并没有蓝牙输出 → 不处理（既有行为不变）
                if (bluetoothOutputConnected && !btNow) {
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

        bluetoothOutputConnected = hasBluetoothOutput(am)
        monitoring = true
        Log.i(TAG, "audio route monitor started (bluetoothOutputConnected=$bluetoothOutputConnected)")
    }

    /** 停止监听（Dart 侧 `stopAudioRouteMonitor`：`AudioService.dispose`）——可重复调用 */
    fun stop(appContext: Context) {
        if (!monitoring) return
        monitoring = false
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
        bluetoothOutputConnected = false
        Log.i(TAG, "audio route monitor stopped")
    }
}
