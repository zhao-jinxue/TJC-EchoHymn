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
/// **定稿口径（2026-12-23 用户四轮意见）**：
/// - `_buildControls` 左区**去掉镜像占位**（两侧 `Expanded` 等分本身已保按钮组居中）；
/// - **滑轨任何情况下都可见**（不再有「隐藏滑轨」分支）；
/// - **标准（最小）可见轨道长度 = 200px**：旧版默认 110px → ×125% = 137.5px（第三轮）→
///   再按第四轮「以能平滑换算为准」上调到 **200px**：**每 1% 音量 = 2 逻辑 px**
///   （5% = 10px），鼠标/键盘（Ctrl+↑↓ ±5%）的移动距离与百分比都是整像素 ↔ 整百分比；
/// - 宽窗口取 200（更宽不再增长）；空间不足时**先收起百分比**（辅助信息）；
///   再不足则滑轨按可用宽收缩（**恒 > 0、可见**），绝不退化成「只有滑块」。
///
/// 平滑换算说明：`Slider.value` 是连续 double，thumb 位置 = 起点 + value × 轨长（线性）；
/// `AudioService.setVolume` 只 clamp 不取整；系统音量写回 `SetMasterVolumeLevelScalar`
/// 也是连续量（回读轮询仅偏差 > 2% 才覆盖，不会把滑条拉回）。因此只要轨长取整像素倍率，
/// 「距离 ↔ 百分比」就是整像素级的平滑换算。
library;

/// 静音图标画布宽（视觉恒 24px = 图标本身宽，随字号系数反向缩放）
///
/// 2026-12-23（用户截图）：图标与滑轨之间的间隔**减半**——原来画布 48 比 24 的图标
/// 多出 12px 空白 + IconButton 默认最小盒 40 → 可见间隔 ≈40px；现画布 = 图标宽 24、
/// 按钮盒 shrinkWrap 到 24 → 间隔只剩「图标内空 ~2px + 轨道左内边距」。
const double kVolIconVisualW = 24;

/// 音量百分比文字画布宽（视觉恒 38px）
const double kVolPctVisualW = 38;

/// Slider 的 overlay 半径（视觉 px）：2026-12-23 由 20 收到 **15**
/// （滑块本体仍是 10 → 视觉不变；只是 hover 光圈与轨道两端内边距缩小，
///  使「图标 → 滑轨」的可见间隔从 ~35px 减半到 ~17px）
const double kSliderOverlayRadiusVisual = 15;

/// Slider 轨道两端内边距合计（= `max(overlayRadius 15, thumbRadius 10)` × 2 = 30，视觉恒定）
const double kSliderTrackPaddingVisual = kSliderOverlayRadiusVisual * 2;

/// 旧版（v1.3.1 定稿）默认可见轨道长度（视觉 px = 画布 150 − 内边距 40）
const double kLegacyVisibleTrackVisual = 110;

/// 第三轮口径（现有长度 × 125%）—— 137.5px：线性连续但与整像素不对齐（1% = 1.375px），
/// 第四轮已被下面的 200px 取代（保留作历史/推导依据）。
const double kLegacyMinTrackVisual = kLegacyVisibleTrackVisual * 1.25;

/// **平滑换算倍率：每 1% 音量 = 2 逻辑 px**（5% = 10px，整像素 ↔ 整百分比）
const double kTrackPxPerPercent = 2;

/// **标准（最小）可见轨道长度（视觉 px）= 100% × 2px = 200px**
/// （> 137.5，满足「在 137.5 基础上增加、以能够平滑换算为准」）
const double kVolTrackVisual = 100 * kTrackPxPerPercent;

/// 滑轨画布宽上限（逻辑 px）= 轨道 200 + 内边距 30 = **230**
const double kVolSliderMaxW = kVolTrackVisual + kSliderTrackPaddingVisual;

/// 解算音量区块布局。
///
/// - [maxWidth]：音量区可用宽（左区 `Expanded` 实际分配到的逻辑宽）
/// - [scale]：全局字号系数（`AppFonts.scale`，≤0 时按 1 兜底）
/// - [isNarrow]：窄屏（宽 < 600dp）—— 窄屏一律不显示百分比
///
/// 返回：
/// - `sliderW`：滑轨画布逻辑宽（**恒 > 0**，只要 [maxWidth] 大于图标宽；
///   宽窗口 = 上限 240 → 可见轨长 200（1% = 2px）；紧窗口按可用宽收缩但绝不隐藏）
/// - `showPercent`：是否显示百分比文字（放不下「200 轨 + 百分比」时优先收起）
({double sliderW, bool showPercent}) resolveVolumeLayout({
  required double maxWidth,
  required double scale,
  required bool isNarrow,
}) {
  final s = scale > 0 ? scale : 1.0;
  final iconW = kVolIconVisualW / s;
  final pctW = kVolPctVisualW / s;
  final raw = (maxWidth - iconW).clamp(0.0, double.infinity).toDouble();
  final withPct = raw - pctW;
  // 百分比是辅助信息：放得下「200 轨 + 百分比」才显示，否则让位给滑轨
  final showPercent = !isNarrow && withPct >= kVolSliderMaxW;
  final avail = showPercent ? withPct : raw;
  final sliderW = avail.clamp(0.0, kVolSliderMaxW).toDouble();
  return (sliderW: sliderW, showPercent: showPercent);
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
