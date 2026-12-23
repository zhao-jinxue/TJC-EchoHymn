import 'package:flutter_test/flutter_test.dart';

import 'package:echo_hymn/widgets/playbar_layout.dart';

/// 2026-12-23：Windows 播放条「音量轨道消失」回归守卫。
///
/// 现象：音量控件只剩蓝色滑块圆点 + 百分比（没有轨道）。
/// 根因：音量区被「镜像占位（👥+自动/手动=118dp）」挤窄 → 滑轨画布被
/// clamp 到下限 40dp，而 Slider 轨道两端内边距合计就是 40dp → 可见轨长 0。
///
/// 锁定三点：
/// 1. 现实宽度下可见轨道长度恒 > 0（且默认宽屏仍为 150 画布零回归）；
/// 2. 空间不足时先收起百分比、把宽度让给滑轨；再放不下就隐藏滑轨
///    （绝不出现「只有滑块没有轨道」的半截控件）；
/// 3. 字号缩放下几何不变形（内边距/图标/百分比反向缩放）。
void main() {
  group('resolveVolumeLayout', () {
    test('宽屏（默认字号）：滑轨 150 画布 + 百分比显示，可见轨长 110', () {
      final r = resolveVolumeLayout(maxWidth: 400, scale: 1.0, isNarrow: false);
      expect(r.showSlider, isTrue);
      expect(r.showPercent, isTrue);
      expect(r.sliderW, kVolSliderMaxW);
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.0), 110);
    });

    test('最小窗口 + 左栏展开（去镜像后）：百分比仍可显示，轨长足够', () {
      // 实测：最小窗口 1216px@125% → 内容 622dp；左右各分 ~197dp
      final r = resolveVolumeLayout(maxWidth: 197, scale: 1.0, isNarrow: false);
      expect(r.showSlider, isTrue);
      expect(r.showPercent, isTrue);
      expect(r.sliderW, 197 - 48 - 38); // 111
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.0), 71);
    });

    test('收紧场景（150dp）：收起百分比、把宽度让给滑轨（轨长 > 0）', () {
      final r = resolveVolumeLayout(maxWidth: 150, scale: 1.0, isNarrow: false);
      expect(r.showSlider, isTrue);
      expect(r.showPercent, isFalse, reason: '放不下百分比时优先保滑轨');
      expect(r.sliderW, 150 - 48); // 102
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.0), 62);
    });

    test('极窄（连最小可见轨道都放不下，如旧缺陷中被挤到 107dp）→ 隐藏滑轨，不留孤点',
        () {
      final r = resolveVolumeLayout(maxWidth: 107, scale: 1.0, isNarrow: false);
      expect(r.showSlider, isFalse);
      expect(r.sliderW, 0);
      expect(r.showPercent, isFalse);

      final r2 = resolveVolumeLayout(maxWidth: 0, scale: 1.0, isNarrow: false);
      expect(r2.showSlider, isFalse);
    });

    test('窄屏（<600dp）不显示百分比', () {
      final r = resolveVolumeLayout(maxWidth: 300, scale: 1.0, isNarrow: true);
      expect(r.showSlider, isTrue);
      expect(r.showPercent, isFalse);
      expect(r.sliderW, kVolSliderMaxW);
    });

    test('字号缩放（s=1.6）：图标/百分比/内边距同步反向缩放，轨长仍 > 0', () {
      final r = resolveVolumeLayout(maxWidth: 197, scale: 1.6, isNarrow: false);
      expect(r.showSlider, isTrue);
      // 画布逻辑宽按 1.6 放大后，视觉轨长应 ≥ 最小可见轨道
      expect(visibleTrackLength(sliderW: r.sliderW, scale: 1.6),
          greaterThanOrEqualTo(kMinVisibleTrackVisual));
    });
  });

  group('visibleTrackLength', () {
    test('画布 ≤ 40/s 时轨长为 0（这正是旧缺陷的判据）', () {
      expect(visibleTrackLength(sliderW: 40, scale: 1.0), 0);
      expect(visibleTrackLength(sliderW: 20, scale: 1.0), 0);
    });

    test('画布 > 40/s 时轨长 = 画布×s − 40', () {
      expect(visibleTrackLength(sliderW: 150, scale: 1.0), 110);
      expect(visibleTrackLength(sliderW: 60, scale: 1.0), 20);
    });
  });
}
