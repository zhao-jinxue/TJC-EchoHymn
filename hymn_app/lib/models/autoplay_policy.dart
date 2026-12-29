/// 自动播放判定（纯函数，便于单测；唯一口径）
///
/// 背景（2026-12-29，用户要求）：设置 → 播放 → 「自动播放」开关（默认开）。
/// 关闭后，「切换诗歌 / 切换音频版本 / 本首播完 / 搜索命中」都**不得自动起播**，
/// 只允许用户手动点播放键（含蓝牙媒体键的播放）才出声。
///
/// 两条规则：
/// 1. **手动起播**（播放键 / 恢复 / 重新播放）→ 恒允许（`userInitiated = true`）；
/// 2. **非手动路径**（列表点歌、搜索命中、切版本、上一首 / 下一首、播完自动下一首）
///    → 开关关闭时只有「此刻**正在播放**」才继续播放（保持播放状态，避免听歌中按
///    下一首突然静音的怪异行为）；否则只切换 / 停留，不起播。
class AutoPlayPolicy {
  AutoPlayPolicy._();

  /// 是否可以真正开始播放
  ///
  /// - [autoPlayEnabled]：设置里的「自动播放」开关（默认 true）
  /// - [playingNow]：本动作发起**之前**播放器是否处于播放中
  /// - [userInitiated]：是否来自用户明确的播放动作（播放键 / 媒体键播放）
  static bool shouldStart({
    required bool autoPlayEnabled,
    required bool playingNow,
    required bool userInitiated,
  }) {
    if (userInitiated) return true;
    if (autoPlayEnabled) return true;
    return playingNow;
  }

  /// 一首播完是否自动切下一首
  ///
  /// 关闭自动播放后**不自动切下一首**（停在本首，等用户点播放键）。
  static bool shouldAdvanceOnComplete({required bool autoPlayEnabled}) =>
      autoPlayEnabled;
}
