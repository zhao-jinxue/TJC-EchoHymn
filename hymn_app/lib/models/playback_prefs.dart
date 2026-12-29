import 'package:flutter/foundation.dart';

import '../services/app_state_service.dart';
import '../services/log_service.dart';

/// 播放偏好（全局单例，与 `ManualPrefs` / `ScoreDisplayPrefs` 同模式）
///
/// 目前只有一项：**自动播放**（2026-12-29 用户要求，默认开）。
/// - 开（默认）：切换诗歌、切换音频版本、本首播完自动播下一首、搜索命中 → 自动起播；
/// - 关：以上场景都不自动起播，只能手动点播放键。
///
/// 值持久化到 `state.json` 的 `autoPlay`（`HomeScreen._saveState` 全量写 +
/// [AppStateService.shared] 单键写，与 `manualOnStart` 同一口径）。
class PlaybackPrefs {
  PlaybackPrefs._();
  static final PlaybackPrefs instance = PlaybackPrefs._();

  final ValueNotifier<bool> autoPlayNotifier = ValueNotifier<bool>(true);

  bool get autoPlay => autoPlayNotifier.value;

  /// 启动恢复：从 state.json 读初始值（`HomeScreen._init` 调用）
  void restoreFrom(bool value) => autoPlayNotifier.value = value;

  /// 设置页开关切换：即时更新内存值 + 持久化 + 记日志
  void set(bool value) {
    if (value == autoPlayNotifier.value) return;
    autoPlayNotifier.value = value;
    LogService.instance.info(
      LogTag.action,
      value ? '自动播放：开启' : '自动播放：关闭（仅手动点播放键才出声）',
    );
    AppStateService.shared.updateAutoPlay(value);
  }
}
