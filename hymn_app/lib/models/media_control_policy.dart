/// 蓝牙设备媒体控制（蓝牙耳机 / 音箱的播放·暂停·上一首·下一首按键，2026-12-26）
///
/// 需求：**蓝牙耳机 / 蓝牙音箱上的控制键（上一首 / 下一首 / 暂停 / 播放）可控制本应用**，
/// Windows + Android 全部带播放能力的形态（full / piano / vocal）都生效；lite 不注册。
///
/// 本文件只放**与平台 / 插件无关**的动作常量与入参解析（纯函数，便于单测）：
/// - Windows：`platform/media_control_monitor.dart` 走 `echo_hymn/media_control` 通道
///   （原生 = 系统媒体控件 SMTC `ButtonPressed`，蓝牙 AVRCP / 媒体键统一入口）；
/// - Android：沿用既有 `audio_service` 媒体会话（`services/audio_handler.dart`）——
///   AVRCP 的 play / pause / skipToNext / skipToPrevious 由插件直接回调 Dart；
/// - 实际执行在 `services/audio_service.dart` 的 `handleMediaControlAction`。
library;

/// 蓝牙设备按键动作（native → Dart 的 `action` 字段 / 内部派发用的统一取值）
abstract final class MediaControlAction {
  /// 播放（恢复当前曲目；无当前曲目时从列表首曲开始）
  static const String play = 'play';

  /// 暂停（仅正在播放时生效）
  static const String pause = 'pause';

  /// 播放 / 暂停切换（部分设备只发「播放暂停」单键，如 Windows `APPCOMMAND_MEDIA_PLAY_PAUSE`）
  static const String toggle = 'toggle';

  /// 下一首（列表内循环）
  static const String next = 'next';

  /// 上一首（列表内循环）
  static const String previous = 'previous';

  /// 已知动作集合（入参白名单）
  static const Set<String> all = {play, pause, toggle, next, previous};
}

/// 蓝牙设备按键的解析策略（纯函数）
abstract final class MediaControlPolicy {
  /// 解析原生推送的入参（**非可信边界**）：
  /// - 参数不是 Map / 缺 `action` / 类型不符 / 不在 [MediaControlAction.all] → `null`（忽略，不产生副作用）
  static String? parseAction(dynamic args) {
    if (args is! Map) return null;
    final action = args['action'];
    if (action is! String || action.isEmpty) return null;
    if (!MediaControlAction.all.contains(action)) return null;
    return action;
  }

  /// 动作的中文名（日志用）
  static String label(String action) {
    switch (action) {
      case MediaControlAction.play:
        return '播放';
      case MediaControlAction.pause:
        return '暂停';
      case MediaControlAction.toggle:
        return '播放 / 暂停';
      case MediaControlAction.next:
        return '下一首';
      case MediaControlAction.previous:
        return '上一首';
      default:
        return action;
    }
  }
}
