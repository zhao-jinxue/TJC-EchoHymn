import 'dart:io' show Platform;

import 'package:flutter/services.dart';

import '../services/log_service.dart';

/// 屏幕常亮（**仅 Android**；其它平台一律空操作）
///
/// 2026-12-29（用户要求）：设置里写着「屏幕常亮」，但实际无操作（先前只是
/// `AudioContextAndroid.stayAwake: true`，那只保证息屏后**音频不中断**，
/// 并不阻止系统按「息屏时间」关屏）→ 用户反馈「歌词模式自动播放时无操作后照样息屏」。
///
/// 实现：原生 `FLAG_KEEP_SCREEN_ON`（`android/.../MainActivity.kt` 的
/// `echo_hymn/screen_awake` 通道，方法 `setKeepScreenOn {on, reason}`）。
/// 只由 `HymnDisplay` 在**歌词模式 + 翻页=自动 + 正在播放**时开启，其余场景关闭
/// （窗口/页面销毁、暂停、切到谱面模式、切到手动翻页都会释放）。
///
/// 约定：失败只记日志、不抛异常（不影响播放与界面）；重复设置同值不发通道消息。
class ScreenAwake {
  ScreenAwake._();

  static const MethodChannel _channel = MethodChannel('echo_hymn/screen_awake');

  /// 是否为本功能支持的平台（仅 Android）
  static bool get isSupportedPlatform => Platform.isAndroid;

  /// 当前是否已请求常亮（幂等去重用）
  static bool _on = false;

  static bool get isOn => _on;

  /// 请求 / 释放屏幕常亮（幂等：值未变化直接返回）
  ///
  /// [reason] 仅用于日志（例如「歌词自动翻页」）。
  static Future<void> setEnabled(bool enabled, {String reason = ''}) async {
    if (!isSupportedPlatform) return;
    if (enabled == _on) return;
    _on = enabled;
    try {
      await _channel.invokeMethod<void>('setKeepScreenOn', {
        'on': enabled,
        'reason': reason,
      });
      LogService.instance.info(
        LogTag.play,
        enabled ? '屏幕常亮：开启（$reason）' : '屏幕常亮：关闭',
      );
    } catch (e) {
      // 通道不可用（旧 native / 单测环境）→ 复位并忽略，不影响任何功能
      _on = !enabled;
      LogService.instance.warning(
        LogTag.play,
        '屏幕常亮设置失败（不影响播放）',
        detail: '$e',
      );
    }
  }
}
