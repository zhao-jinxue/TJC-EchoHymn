import 'dart:io' show Platform;

import 'package:flutter/services.dart';

import '../models/media_control_policy.dart';
import '../services/log_service.dart';

/// 蓝牙设备媒体控制（蓝牙耳机 / 音箱的播放·暂停·上一首·下一首按键，2026-12-26）
///
/// 通道：`echo_hymn/media_control`（**仅 Windows 使用本通道**）
/// - **Windows**：实现见 `windows/runner/flutter_window.cpp` —— 系统媒体控件（SMTC）
///   `ISystemMediaTransportControls::ButtonPressed`（蓝牙 AVRCP / 媒体键统一入口，
///   窗口在后台 / 最小化时同样生效）；`updateNowPlaying` 把当前曲目与播放状态写回
///   SMTC（系统媒体浮层 / 蓝牙设备显示曲名）；SMTC 不可用时退回窗口 `WM_APPCOMMAND`。
/// - **Android**：不用本通道 —— 既有 `audio_service` 媒体会话
///   （`services/audio_handler.dart`）已经承载通知栏 / 锁屏 / 蓝牙的播放控制；
/// - **其它平台 / lite 形态**：`start()` 直接返回（不注册、不产生任何副作用）。
///
/// 约定：`start` / `updateNowPlaying` / `stop` 失败不抛异常（只记日志）；
/// native 推送的非法参数被 [MediaControlPolicy.parseAction] 拦掉。
class MediaControlMonitor {
  MediaControlMonitor._();

  static const MethodChannel _channel = MethodChannel('echo_hymn/media_control');

  /// 当前是否有原生媒体控制会话在跑（单测可断言 start/stop 幂等）
  static bool get isListening => _listening;
  static bool _listening = false;

  static void Function(String action)? _onButton;

  /// 是否为本通道支持的平台（仅 Windows；Android 由 audio_service 媒体会话承载）
  static bool get isSupportedPlatform => Platform.isWindows;

  /// 开始接收蓝牙设备按键（Dart 侧 `if (kHasAudio)` 才调用 → lite 不注册）
  ///
  /// [onButton] 在 native 上报按键时回调（动作见 [MediaControlAction]）。重复调用只更新回调。
  static Future<void> start(void Function(String action) onButton) async {
    if (!isSupportedPlatform) return;
    if (_listening) {
      _onButton = onButton;
      return;
    }
    _onButton = onButton;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onMediaButton') {
        final action = MediaControlPolicy.parseAction(call.arguments);
        if (action == null) {
          LogService.instance.warning(
            LogTag.action,
            '媒体控制事件参数非法，已忽略',
            detail: '${call.arguments}',
          );
          return null;
        }
        LogService.instance.info(
          LogTag.action,
          '原生上报：蓝牙设备按键（${MediaControlPolicy.label(action)}）',
        );
        _onButton?.call(action);
      }
      return null;
    });
    // 与音频输出路由监视同一处理：首次调用可能早于原生通道注册（MissingPluginException）→ 重试 3 次
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        await _channel.invokeMethod<void>('startMediaControl');
        _listening = true;
        LogService.instance.info(LogTag.action, '蓝牙设备控制已启动（播放 / 暂停 / 上一首 / 下一首）');
        return;
      } on MissingPluginException {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      } catch (e, st) {
        LogService.instance.exception('启动蓝牙设备控制失败', e, st);
        return;
      }
    }
    LogService.instance
        .warning(LogTag.action, '蓝牙设备控制不可用（通道未就绪，蓝牙设备按键将不生效）');
  }

  /// 把当前曲目与播放状态同步给系统（Windows：SMTC 媒体浮层 / 蓝牙设备显示）
  ///
  /// 未监听 / 非支持平台时静默忽略；失败不抛异常（不影响播放）。
  static Future<void> updateNowPlaying({
    required String title,
    required String artist,
    required bool playing,
  }) async {
    if (!isSupportedPlatform || !_listening) return;
    try {
      await _channel.invokeMethod<void>('updateNowPlaying', {
        'title': title,
        'artist': artist,
        'playing': playing,
      });
    } catch (_) {
      // 平台未实现（旧版本 native / 其它平台）→ 忽略（不影响播放）
    }
  }

  /// 停止接收蓝牙设备按键并清空回调（`AudioService.dispose` 时调用；可重复调用）
  static Future<void> stop() async {
    _onButton = null;
    _channel.setMethodCallHandler(null);
    if (!_listening) return;
    _listening = false;
    try {
      await _channel.invokeMethod<void>('stopMediaControl');
      LogService.instance.info(LogTag.action, '蓝牙设备控制已停止');
    } catch (e) {
      LogService.instance
          .warning(LogTag.action, '停止蓝牙设备控制失败（不影响运行）', detail: '$e');
    }
  }
}
