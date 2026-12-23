import 'package:flutter_test/flutter_test.dart';

import 'package:echo_hymn/widgets/playbar_layout.dart';

/// 2026-12-23：Windows 播放条「音量轨道消失」回归守卫 + 用户定的新几何口径。
///
/// 现象：音量控件只剩蓝色滑块圆点 + 百分比（没有轨道）。
/// 根因：音量区被「镜像占位（👥+自动/手动=118dp）」挤窄 → 滑轨画布被
/// clamp 到下限 40dp，而 Slider 轨道两端内边距合计就是 40dp → 可见轨长 0。
///
/// 定稿口径（用户 2026-12-23）：
/// 1. **滑轨任何情况下都可见**（不再有隐藏分支）；
/// 2. **最小可见轨道长度 = 旧版默认长度 110px × 125% = 137.5px**
///    （`kMinVisibleTrackVisual`；宽窗口即达该值，更宽不再增长）；
/// 3. 空间不足时先收起百分比（辅助信息），把剩余宽度全给滑轨；
///    极端窄时按可用宽收缩但恒 > 0。
void main() {
  group('常数（用户口径：现有长度 × 125%）', () {
    test('最小可见轨长 = 110 × 1.25 = 137.5；画布上限 = 137.5 + 40 = 177.5', () {
      expect(kLegacyVisibleTrackVisual, 110);
      expect(kMinVisibleTrackVisual, 137.5);
      expect(kSliderTrackPaddingVisual, 40);
      expect(kVolSliderMaxW, 177.5);
    });
  });

  group('resolveVolumeLayout', () {
    test('宽屏（默认字号）：滑轨达上限 177.5 → 可见轨长 = 最小值 137.5，百分比显示', () {
      final r = resolveVolumeLayout(maxWidth: 400, scale: 1.0, isNarrow: false);
      expect(r.sliderW, kVolSliderMaxW);
      expect(r.showPercent, isTrue);
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.0),
          kMinVisibleTrackVisual);
    });

    test('最小窗口 + 左栏展开（实测 maxWidth≈197）：收起百分比，滑轨仍可见', () {
      final r = resolveVolumeLayout(maxWidth: 197, scale: 1.0, isNarrow: false);
      expect(r.showPercent, isFalse, reason: '197 放不下 177.5+38 的百分比版本');
      expect(r.sliderW, 197 - 48); // 149
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.0), 109);
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.0),
          greaterThan(0));
    });

    test('收紧场景（150dp）：滑轨吃满剩余宽，轨长 62 > 0', () {
      final r = resolveVolumeLayout(maxWidth: 150, scale: 1.0, isNarrow: false);
      expect(r.showPercent, isFalse);
      expect(r.sliderW, 150 - 48); // 102
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.0), 62);
    });

    test('极窄（旧缺陷场景 107dp）：不隐藏滑轨（轨长 19 > 0）', () {
      final r = resolveVolumeLayout(maxWidth: 107, scale: 1.0, isNarrow: false);
      expect(r.showPercent, isFalse);
      expect(r.sliderW, 107 - 48); // 59
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.0), 19);
    });

    test('任何 > 图标宽的可用宽：滑轨画布恒 > 0（不再出现「只有滑块」）', () {
      for (final w in [90.0, 107.0, 120.0, 150.0, 197.0, 300.0, 600.0]) {
        final r =
            resolveVolumeLayout(maxWidth: w, scale: 1.0, isNarrow: false);
        expect(r.sliderW, greaterThan(0), reason: 'maxWidth=$w');
      }
    });

    test('窄屏（<600dp）不显示百分比，滑轨仍尽量吃满', () {
      final r = resolveVolumeLayout(maxWidth: 300, scale: 1.0, isNarrow: true);
      expect(r.showPercent, isFalse);
      expect(r.sliderW, kVolSliderMaxW);
    });

    test('字号缩放（s=1.6）：图标/百分比反向缩放；轨长不小于最小值 137.5', () {
      final r = resolveVolumeLayout(maxWidth: 197, scale: 1.6, isNarrow: false);
      expect(r.showPercent, isFalse);
      expect(r.sliderW, 197 - 48 / 1.6); // 167
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.6),
          greaterThanOrEqualTo(kMinVisibleTrackVisual));
    });
  });

  group('visibleTrackLength', () {
    test('画布 ≤ 40/s 时轨长为 0（旧缺陷判据）', () {
      expect(visibleTrackLength(sliderW: 40, scale: 1.0), 0);
      expect(visibleTrackLength(sliderW: 20, scale: 1.0), 0);
    });

    test('画布 > 40/s 时轨长 = 画布×s − 40', () {
      expect(visibleTrackLength(sliderW: 177.5, scale: 1.0), 137.5);
      expect(visibleTrackLength(sliderW: 150, scale: 1.0), 110);
      expect(visibleTrackLength(sliderW: 60, scale: 1.0), 20);
    });
  });
}
