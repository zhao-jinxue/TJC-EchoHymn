import 'package:flutter_test/flutter_test.dart';
import 'package:echo_hymn/theme/lyric_scale.dart';

/// 歌词字号 6 档（2026-12-06 用户要求：原 8 级 → 6 级）
///
/// 守卫三点：
/// 1. 档位表固定为 6 档且首末为 80% / 200%（界面上不会再多也不会少）；
/// 2. `A+ / A−` 一次一格，到端点钳住（连点不会把系数顶出范围）；
/// 3. 旧 `state.json` 里的中间值（1.15 / 1.45 等）吸附到最近档，不残留非法档位。
void main() {
  test('6 档固定：80% / 100% / 125% / 150% / 175% / 200%', () {
    expect(LyricScale.levels.length, 6);
    expect(LyricScale.levels.first, 0.8);
    expect(LyricScale.levels.last, 2.0);
    expect(LyricScale.levels, [0.8, 1.0, 1.25, 1.5, 1.75, 2.0]);
    expect(LyricScale.defaultValue, 1.0);
  });

  test('A+ / A− 一次一格，端点钳住', () {
    var v = LyricScale.defaultValue;
    v = LyricScale.step(v, 1);
    expect(v, 1.25);
    v = LyricScale.step(v, 1);
    expect(v, 1.5);
    // 连点 10 次也只到顶 2.0
    for (var i = 0; i < 10; i++) {
      v = LyricScale.step(v, 1);
    }
    expect(v, 2.0);
    // 连点 10 次到底 0.8
    for (var i = 0; i < 10; i++) {
      v = LyricScale.step(v, -1);
    }
    expect(v, 0.8);
  });

  test('端点时 canStep 为 false（按钮置灰口径）', () {
    expect(LyricScale.canStep(2.0, 1), isFalse);
    expect(LyricScale.canStep(2.0, -1), isTrue);
    expect(LyricScale.canStep(0.8, -1), isFalse);
    expect(LyricScale.canStep(0.8, 1), isTrue);
    expect(LyricScale.canStep(1.0, 1), isTrue);
  });

  test('旧状态中间值吸附到最近档', () {
    // 旧实现 0.15 步进的残留值
    expect(LyricScale.snap(1.15), 1.25);
    expect(LyricScale.snap(1.30), 1.25);
    expect(LyricScale.snap(1.45), 1.5);
    expect(LyricScale.snap(1.60), 1.5);
    expect(LyricScale.snap(0.85), 0.8);
    expect(LyricScale.snap(1.90), 2.0);
    // 异常值（0 / 超大 / 负）也落在 6 档内
    expect(LyricScale.snap(0), 0.8);
    expect(LyricScale.snap(-3), 0.8);
    expect(LyricScale.snap(99), 2.0);
    // 等距时取较小档（1.125 距 1.0 / 1.25 各 0.125）
    expect(LyricScale.snap(1.125), 1.0);
  });

  test('文案百分比取整', () {
    expect(LyricScale.label(0.8), '80%');
    expect(LyricScale.label(1.25), '125%');
    expect(LyricScale.label(2.0), '200%');
  });
}
