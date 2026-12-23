/// 播放条（桌面）音量区块的布局解算 —— 纯函数，便于单测锁定。
///
/// **2026-12-23 缺陷（用户截图）**：Windows 上「音量调节的轨道消失」——
/// 只剩一个滑块圆点 + 百分比。
///
/// 根因（链路）：
/// 1. `_buildControls` 左区原本是「音量控件（Expanded）+ 与右簇等宽的镜像占位」；
///    2026-12-06 把「自动/手动」（66dp）与 👥（48dp+4dp）一起放进播放条最右 →
///    右簇 = 118dp → 左区被镜像吃掉 118dp；
/// 2. 音量区再扣掉静音图标 48dp 与百分比 38dp 后 `avail ≈ 21dp`，被
///    `avail.clamp(40 / s, 150)` 向上抬到下限 40dp；
/// 3. Flutter `Slider` 的轨道两端各让出 `overlayRadius`（20/s → 合计 40/s）→
///    画布 40dp 时**轨道长度 = 0**，只剩 trackLeft 处的滑块圆点。
///
/// 修法（两层）：
/// - `_buildControls` 左区**去掉镜像占位**（两侧 `Expanded` 等分本身已保证
///   播放按钮组严格居中，镜像只是把音量区挤窄）；
/// - 本文件：空间不足时**优先保滑轨**（先收起百分比这个辅助信息），
///   滑轨画布取「剩余全部宽」；连最小可见轨道都放不下时**隐藏滑轨**
///   （宁可没有滑条，也不要只留一个孤零零的圆点）。
library;

/// 静音图标画布宽（视觉恒 48px，随字号系数反向缩放）
const double kVolIconVisualW = 48;

/// 音量百分比文字画布宽（视觉恒 38px）
const double kVolPctVisualW = 38;

/// Slider 轨道两端内边距合计（`overlayRadius` 20 × 2 = 40，视觉恒定）
const double kSliderTrackPaddingVisual = 40;

/// 轨道可见下限（视觉 px）：低于此值视为「只剩滑块、没有轨道」
const double kMinVisibleTrackVisual = 48;

/// 滑轨画布宽上限（逻辑 px；默认字号下视觉 150px —— v1.3.1 定稿零回归）
const double kVolSliderMaxW = 150;

/// 解算音量区块布局。
///
/// - [maxWidth]：音量区可用宽（左区 `Expanded` 实际分配到的逻辑宽）
/// - [scale]：全局字号系数（`AppFonts.scale`，≤0 时按 1 兜底）
/// - [isNarrow]：窄屏（宽 < 600dp）—— 窄屏一律不显示百分比
///
/// 返回：
/// - `showSlider`：是否显示滑轨（放不下最小可见轨道时为 false）
/// - `sliderW`：滑轨画布逻辑宽（`showSlider` 为 true 时 > 0）
/// - `showPercent`：是否显示百分比文字
({bool showSlider, double sliderW, bool showPercent}) resolveVolumeLayout({
  required double maxWidth,
  required double scale,
  required bool isNarrow,
}) {
  final s = scale > 0 ? scale : 1.0;
  final iconW = kVolIconVisualW / s;
  final pctW = kVolPctVisualW / s;
  final minSliderW = (kSliderTrackPaddingVisual + kMinVisibleTrackVisual) / s;
  final raw = (maxWidth - iconW).clamp(0.0, double.infinity).toDouble();
  final withPct = raw - pctW;

  // 连最小可见轨道都放不下 → 隐藏滑轨（避免「只有滑块没有轨道」）
  if (raw < minSliderW) {
    return (showSlider: false, sliderW: 0.0, showPercent: false);
  }
  // 百分比是辅助信息：放得下才显示，放不下优先把宽度留给滑轨
  final showPercent = !isNarrow && withPct >= minSliderW;
  final avail = showPercent ? withPct : raw;
  final sliderW = avail.clamp(0.0, kVolSliderMaxW).toDouble();
  return (showSlider: true, sliderW: sliderW, showPercent: showPercent);
}

/// 由滑轨画布宽换算**可见轨道长度**（视觉 px）。
///
/// 与 Flutter `BaseSliderTrackShape.getPreferredRect` 一致：轨道左右各让出
/// `overlayRadius`（视觉 20px）→ 可见轨长 = 画布宽 × 字号系数 − 40（下限 0）。
double visibleTrackLength({required double sliderW, required double scale}) {
  final s = scale > 0 ? scale : 1.0;
  final len = sliderW * s - kSliderTrackPaddingVisual;
  return len < 0 ? 0 : len;
}
