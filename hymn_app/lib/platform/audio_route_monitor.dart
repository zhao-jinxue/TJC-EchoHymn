import 'dart:io' show Platform;

import 'package:flutter/services.dart';

import '../models/audio_route_policy.dart';
import '../services/log_service.dart';

/// 音频输出路由监视（**蓝牙输出设备断开 → 自动暂停播放**，2026-12-25）
///
/// 通道：`echo_hymn/audio_route`
/// - **Android**：实现见 `android/.../AudioRouteMonitor.kt` ——
///   ① `AudioDeviceCallback.onAudioDevicesRemoved`（移除的是蓝牙设备，含 Android 17 新增的 BLE 类型）；
///   ② `ACTION_AUDIO_BECOMING_NOISY`（此前连着蓝牙输出即算）；
///   ③ 播放中轮询兜底（`getDevices(GET_DEVICES_OUTPUTS)` 蓝牙输出「有→无」）；
/// - **Windows**：`windows/runner/flutter_window.cpp` —— `IMMNotificationClient`
///   （默认输出原本是蓝牙端点 → 端点不再 ACTIVE，即「蓝牙设备断开」）；
/// - **其它平台 / lite 形态**：`start()` 直接返回（不注册、不产生任何副作用）。
///
/// 约定：`start` / `stop` 失败不抛异常（只记日志）；native 推送的非法参数被
/// [AudioOutputLostEvent.fromMap] 拦掉。真正的「是否暂停」判定在
/// `AudioService.handleAudioOutputLost` + `AudioRoutePolicy`。
class AudioRouteMonitor {
  AudioRouteMonitor._();

  static const MethodChannel _channel = MethodChannel('echo_hymn/audio_route');

  /// 当前是否有原生监视在跑（单测可断言 start/stop 幂等）
  static bool get isListening => _listening;
  static bool _listening = false;

  static void Function(AudioOutputLostEvent event)? _onOutputLost;

  /// 是否为本功能支持的平台（Android / Windows；鸿蒙 / iOS 占位不接）
  static bool get isSupportedPlatform => Platform.isAndroid || Platform.isWindows;

  /// 开始监听蓝牙输出设备断开
  ///
  /// [onOutputLost] 在 native 上报「蓝牙输出设备断开」时回调（任意时刻、主 isolate）。
  /// 重复调用只更新回调，不会重复注册原生监听。
  static Future<void> start(
      void Function(AudioOutputLostEvent event) onOutputLost) async {
    if (!isSupportedPlatform) return;
    // 已在监听：只更新回调（原生侧已注册，不重复发起 start）
    if (_listening) {
      _onOutputLost = onOutputLost;
      return;
    }
    _onOutputLost = onOutputLost;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onAudioOutputLost') {
        final event = AudioOutputLostEvent.fromMap(call.arguments);
        if (event == null) {
          LogService.instance.warning(
            LogTag.play,
            '输出设备事件参数非法，已忽略',
            detail: '${call.arguments}',
          );
          return null;
        }
        LogService.instance.info(
          LogTag.play,
          '原生上报：蓝牙输出设备断开',
          detail: '原因: ${event.reason} / 设备: '
              '${event.deviceName.isEmpty ? '（未知）' : event.deviceName}'
              ' / 平台: ${event.platform}',
        );
        _onOutputLost?.call(event);
      }
      return null;
    });
    // 与通知权限同一处理：首次调用可能早于原生通道注册（MissingPluginException）→ 重试 3 次
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        await _channel.invokeMethod<void>('startAudioRouteMonitor');
        _listening = true;
        LogService.instance.info(LogTag.play, '音频输出路由监视已启动（蓝牙断开自动暂停）');
        return;
      } on MissingPluginException {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      } catch (e, st) {
        LogService.instance.exception('启动音频输出路由监视失败', e, st);
        return;
      }
    }
    LogService.instance
        .warning(LogTag.play, '音频输出路由监视不可用（通道未就绪，蓝牙断开将不会自动暂停）');
  }

  /// 播放状态（Android 侧据此在**播放中**启用轮询兜底；不播放时零开销）
  ///
  /// 由 `AudioService` 在 `PlayerState.playing` 变化时调用；未支持平台 / 未监听时静默忽略。
  static Future<void> setPlaybackActive(bool active) async {
    if (!isSupportedPlatform || !_listening) return;
    try {
      await _channel
          .invokeMethod<void>('setPlaybackActive', {'active': active});
    } catch (_) {
      // 平台未实现（旧版本 native / 其它平台）→ 忽略（不影响播放）
    }
  }

  /// 停止监听并清空回调（`AudioService.dispose` 时调用；可重复调用）
  static Future<void> stop() async {
    _onOutputLost = null;
    _channel.setMethodCallHandler(null);
    if (!_listening) return;
    _listening = false;
    try {
      await _channel.invokeMethod<void>('stopAudioRouteMonitor');
      LogService.instance.info(LogTag.play, '音频输出路由监视已停止');
    } catch (e) {
      LogService.instance
          .warning(LogTag.play, '停止音频输出路由监视失败（不影响运行）', detail: '$e');
    }
  }
}
