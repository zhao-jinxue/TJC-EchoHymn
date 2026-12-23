import 'package:flutter_test/flutter_test.dart';

import 'package:echo_hymn/widgets/playbar_layout.dart';

/// 2026-12-23：Windows 播放条「音量轨道消失」回归守卫 + 用户定的新几何口径。
///
/// 现象：音量控件只剩蓝色滑块圆点 + 百分比（没有轨道）。
/// 根因：音量区被「镜像占位（👥+自动/手动=118dp）」挤窄 → 滑轨画布被
/// clamp 到下限 40dp，而 Slider 轨道两端内边距合计就是 40dp → 可见轨长 0。
///
/// 定稿口径（用户 2026-12-23 四轮）：
/// 1. **滑轨任何情况下都可见**（不再有隐藏分支）；
/// 2. 旧版默认 110px → ×125% = 137.5px（第三轮）→ 因 1% = 1.375px 非整像素，
///    第四轮「以能平滑换算为准」上调到 **200px（1% = 2 逻辑 px、5% = 10px）**；
/// 3. 宽窗口取 200（更宽不再增长）；空间不足先收起百分比（辅助信息），
///    再不足按可用宽收缩但恒 > 0。
void main() {
  group('常数（137.5 → 200：以平滑换算为准）', () {
    test('历史值 110 × 1.25 = 137.5 保留；新标准轨长 200 = 100% × 2px；画布 230', () {
      expect(kLegacyVisibleTrackVisual, 110);
      expect(kLegacyMinTrackVisual, 137.5);
      expect(kTrackPxPerPercent, 2);
      expect(kVolTrackVisual, 200);
      expect(kVolTrackVisual, greaterThan(kLegacyMinTrackVisual));
      // 2026-12-23：图标↔滑轨间隔减半 → 图标画布 24、overlay 15（内边距 30）
      expect(kVolIconVisualW, 24);
      expect(kSliderOverlayRadiusVisual, 15);
      expect(kSliderTrackPaddingVisual, 30);
      expect(kVolSliderMaxW, 230);
    });

    test('平滑换算：每 1% 恰好 2 个逻辑 px（5% = 10px）', () {
      // 宽窗口的可见轨长 ÷ 100 必须等于整倍率
      expect(kVolTrackVisual / 100, kTrackPxPerPercent);
      expect(visibleTrackLength(sliderW: kVolSliderMaxW, scale: 1.0) / 100,
          kTrackPxPerPercent);
      // 5% 键盘步进（Ctrl+↑/↓）= 整数 10px
      expect(kTrackPxPerPercent * 5, 10);
    });

  });

  group('resolveVolumeLayout', () {
    test('宽屏（默认字号）：滑轨达上限 230 → 可见轨长 200（1% = 2px），百分比显示', () {
      final r = resolveVolumeLayout(maxWidth: 400, scale: 1.0, isNarrow: false);
      expect(r.sliderW, kVolSliderMaxW);
      expect(r.showPercent, isTrue);
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.0), 200);
    });

    test('最小窗口 + 左栏展开（实测 maxWidth≈197）：收起百分比，滑轨仍可见', () {
      final r = resolveVolumeLayout(maxWidth: 197, scale: 1.0, isNarrow: false);
      expect(r.showPercent, isFalse, reason: '197 放不下 230+38 的百分比版本');
      expect(r.sliderW, 197 - 24); // 173（图标画布 24）
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.0), 143);
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.0),
          greaterThan(0));
    });

    test('收紧场景（150dp）：滑轨吃满剩余宽，轨长 96 > 0', () {
      final r = resolveVolumeLayout(maxWidth: 150, scale: 1.0, isNarrow: false);
      expect(r.showPercent, isFalse);
      expect(r.sliderW, 150 - 24); // 126
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.0), 96);
    });

    test('极窄（旧缺陷场景 107dp）：不隐藏滑轨（轨长 53 > 0）', () {
      final r = resolveVolumeLayout(maxWidth: 107, scale: 1.0, isNarrow: false);
      expect(r.showPercent, isFalse);
      expect(r.sliderW, 107 - 24); // 83
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.0), 53);
    });

    test('任何 > 图标宽的可用宽：滑轨画布恒 > 0（不再出现「只有滑块」）', () {
      for (final w in [60.0, 80.0, 107.0, 120.0, 150.0, 197.0, 300.0, 600.0]) {
        final r =
            resolveVolumeLayout(maxWidth: w, scale: 1.0, isNarrow: false);
        expect(r.sliderW, greaterThan(0), reason: 'maxWidth=$w');
      }
    });

    test('窄屏（<600dp）不显示百分比，滑轨达标准轨长 200', () {
      final r = resolveVolumeLayout(maxWidth: 300, scale: 1.0, isNarrow: true);
      expect(r.showPercent, isFalse);
      expect(r.sliderW, kVolSliderMaxW);
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.0), 200);
    });

    test('字号缩放（s=1.6）：图标/百分比反向缩放；轨长不小于标准轨长 200', () {
      final r = resolveVolumeLayout(maxWidth: 197, scale: 1.6, isNarrow: false);
      expect(r.showPercent, isFalse);
      expect(r.sliderW, 197 - 24 / 1.6); // 182
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.6),
          greaterThanOrEqualTo(kVolTrackVisual));
    });
  });

  group('visibleTrackLength', () {
    test('画布 ≤ 30/s 时轨长为 0（旧缺陷判据）', () {
      expect(visibleTrackLength(sliderW: 30, scale: 1.0), 0);
      expect(visibleTrackLength(sliderW: 20, scale: 1.0), 0);
    });

    test('画布 > 30/s 时轨长 = 画布×s − 30', () {
      expect(visibleTrackLength(sliderW: 230, scale: 1.0), 200);
      expect(visibleTrackLength(sliderW: 177.5, scale: 1.0), 147.5);
      expect(visibleTrackLength(sliderW: 150, scale: 1.0), 120);
      expect(visibleTrackLength(sliderW: 60, scale: 1.0), 30);
    });
  });
}
