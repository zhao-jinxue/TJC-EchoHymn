import 'package:echo_hymn/models/autoplay_policy.dart';
import 'package:flutter_test/flutter_test.dart';

/// 「自动播放」判定回归测试（2026-12-29）
///
/// 口径（设置 → 播放 → 自动播放，默认开）：
/// - 开：一切路径都允许起播；
/// - 关：只有「用户手动点播放键」或「本就在播放中（保持播放状态）」才起播；
///   播完不自动切下一首。
void main() {
  test('自动播放开启：非手动路径也允许起播', () {
    expect(
      AutoPlayPolicy.shouldStart(
        autoPlayEnabled: true,
        playingNow: false,
        userInitiated: false,
      ),
      isTrue,
    );
  });

  test('自动播放关闭：未播放时的非手动路径一律不起播（切换诗歌 / 搜索 / 切版本）', () {
    expect(
      AutoPlayPolicy.shouldStart(
        autoPlayEnabled: false,
        playingNow: false,
        userInitiated: false,
      ),
      isFalse,
    );
  });

  test('自动播放关闭：正在播放时保持播放状态（下一首 / 切版本不静音）', () {
    expect(
      AutoPlayPolicy.shouldStart(
        autoPlayEnabled: false,
        playingNow: true,
        userInitiated: false,
      ),
      isTrue,
    );
  });

  test('手动点播放键：无论开关如何都允许起播', () {
    for (final on in [true, false]) {
      for (final playing in [true, false]) {
        expect(
          AutoPlayPolicy.shouldStart(
            autoPlayEnabled: on,
            playingNow: playing,
            userInitiated: true,
          ),
          isTrue,
          reason: 'autoPlay=$on playingNow=$playing 时手动播放必须生效',
        );
      }
    }
  });

  test('播完自动下一首：仅在自动播放开启时成立', () {
    expect(AutoPlayPolicy.shouldAdvanceOnComplete(autoPlayEnabled: true), isTrue);
    expect(
      AutoPlayPolicy.shouldAdvanceOnComplete(autoPlayEnabled: false),
      isFalse,
    );
  });
}
