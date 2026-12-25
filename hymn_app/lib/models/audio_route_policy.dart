/// 蓝牙输出设备断开 → 自动暂停（纯逻辑，便于单测）
///
/// 需求（2026-12-25）：**播放设备是蓝牙设备时，蓝牙设备断开连接后自动暂停播放**。
/// 本文件只放**与平台 / 插件无关**的事件模型与判定策略：
/// - 平台事件由 `platform/audio_route_monitor.dart` 上报（Android / Windows 原生实现）；
/// - 实际暂停动作由 `services/audio_service.dart` 的 `handleAudioOutputLost` 执行。
///
/// 这样拆分的理由：判定条件（只在播放中暂停、重复信号去重）是纯函数，可直接单测；
/// 两端 native 只负责「发现蓝牙设备断开」这一个信号，不承载业务判定。
library;

/// 平台上报的「输出设备丢失」原因（native → Dart 的 `reason` 字段）
///
/// 两端各自的原生信号（见 `platform/audio_route_monitor.dart` 顶部说明）。
abstract final class AudioOutputLostReason {
  /// Android：`AudioDeviceCallback.onAudioDevicesRemoved` 移除的是蓝牙输出设备
  static const String bluetoothDeviceRemoved = 'bluetooth-device-removed';

  /// Android：`ACTION_AUDIO_BECOMING_NOISY`（蓝牙断开时的兜底信号，部分机型只发它）
  static const String bluetoothBecomingNoisy = 'bluetooth-becoming-noisy';

  /// Android：播放中轮询兜底发现「蓝牙输出有→无」（2026-12-25 v2.1.0 加固：
  /// 防个别 ROM 的设备回调 / 广播漏发）
  static const String bluetoothDeviceGone = 'bluetooth-device-gone';

  /// Windows：默认输出原本是蓝牙设备，现该端点已断开（不再 ACTIVE）
  static const String bluetoothDeviceDisconnected = 'bluetooth-device-disconnected';

  /// 已知原因集合（入参白名单）
  static const Set<String> all = {
    bluetoothDeviceRemoved,
    bluetoothBecomingNoisy,
    bluetoothDeviceGone,
    bluetoothDeviceDisconnected,
  };
}

/// 一次「输出设备丢失」事件（native → Dart）
class AudioOutputLostEvent {
  const AudioOutputLostEvent({
    required this.reason,
    required this.deviceName,
    required this.platform,
  });

  /// 原因（见 [AudioOutputLostReason]）
  final String reason;

  /// 设备名（平台给不出时为空串）
  final String deviceName;

  /// 上报平台（`android` / `windows`）
  final String platform;

  /// 解析通道回调参数；**非法 / 缺关键字段返回 null**（上层据此忽略，不暂停）
  ///
  /// 原生侧为非可信边界：字段缺失、类型不符、原因为未知值都按「无效事件」处理，
  /// 避免将来某端多传/少传字段导致误暂停。
  static AudioOutputLostEvent? fromMap(dynamic args) {
    if (args is! Map) return null;
    final reason = args['reason'];
    if (reason is! String || reason.isEmpty) return null;
    final device = args['deviceName'];
    final platform = args['platform'];
    return AudioOutputLostEvent(
      reason: reason,
      deviceName: device is String ? device : '',
      platform: platform is String ? platform : '',
    );
  }

  @override
  String toString() =>
      'AudioOutputLostEvent(reason: $reason, device: $deviceName, platform: $platform)';
}

/// 蓝牙断开自动暂停的判定策略（纯函数）
abstract final class AudioRoutePolicy {
  /// 重复上报去重窗口
  ///
  /// 同一次蓝牙断开可能被 native 用多个信号先后上报（Android：设备移除回调 +
  /// `ACTION_AUDIO_BECOMING_NOISY`），窗口内只处理第一条（第二条到达时已不在播放，
  /// 本就不会重复暂停；窗口用于防「快速切歌后又有事件」造成的误触发）。
  static const Duration dedupeWindow = Duration(seconds: 2);

  /// 是否应当暂停：
  /// - 仅**正在播放**时才暂停（已暂停 / 已停止 / 无当前曲目 → 返回 false，不产生副作用）；
  /// - 距离上次处理不足 [dedupeWindow] 的重复事件忽略；
  /// - 时钟回拨（`now` 早于 [lastHandledAt]）按重复事件处理，避免误触发。
  static bool shouldPause({
    required bool isPlaying,
    required DateTime now,
    DateTime? lastHandledAt,
  }) {
    if (!isPlaying) return false;
    if (lastHandledAt == null) return true;
    final elapsed = now.difference(lastHandledAt);
    if (elapsed.isNegative) return false;
    return elapsed >= dedupeWindow;
  }
}
