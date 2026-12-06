/// 歌词字号档位（**仅移动端**；落盘字段 `state.json.lyricScale`）
///
/// 2026-12-06（用户要求）：右上 / 工具行右端的 `A− / A+` 由「0.8~2.0、步进
/// 0.15（共 8 级）」改为 **固定 6 档** —— 级数过多时连点多次看不出差别，
/// 反而难找回常用字号；6 档覆盖面不变（80% ~ 200%）。
///
/// 与 `state.json` 的关系：
/// - 存储仍是**系数**（对旧版本状态天然兼容）；
/// - 读盘后 / 送进 UI 前用 [snap] 吸附到最近档位（旧值 1.15 → 1.25、1.45 → 1.5）；
/// - `A− / A+` 走 [step]：一次一格，到端点不再变化（按钮相应置灰）。
class LyricScale {
  LyricScale._();

  /// 6 档：80% / 100% / 125% / 150% / 175% / 200%
  static const List<double> levels = <double>[0.8, 1.0, 1.25, 1.5, 1.75, 2.0];

  /// 最小 / 最大档系数
  static double get min => levels.first;
  static double get max => levels.last;

  /// 默认档（100%）
  static const double defaultValue = 1.0;

  /// 最近档位下标（等距时取较小档，保证行为确定）
  static int indexOf(double value) {
    var best = 0;
    var bestDiff = double.infinity;
    for (var i = 0; i < levels.length; i++) {
      final d = (levels[i] - value).abs();
      if (d < bestDiff - 1e-9) {
        best = i;
        bestDiff = d;
      }
    }
    return best;
  }

  /// 吸附到最近档位（旧状态 / 异常值容错）
  static double snap(double value) => levels[indexOf(value)];

  /// 相对当前系数移动 [delta] 档（越界钳在两端）
  static double step(double current, int delta) {
    final next = (indexOf(current) + delta).clamp(0, levels.length - 1);
    return levels[next];
  }

  /// 是否还能向 [delta] 方向继续调整（按钮置灰用）
  static bool canStep(double current, int delta) {
    final next = indexOf(current) + delta;
    return next >= 0 && next < levels.length;
  }

  /// 档位文案：`80% / 100% / 125% / 150% / 175% / 200%`
  static String label(double value) => '${(value * 100).round()}%';
}
