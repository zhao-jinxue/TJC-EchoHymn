import 'package:flutter/material.dart';

/// 手机覆盖层（左栏抽屉 / 右栏源考）的**系统导航栏避让**外壳。
///
/// ## 为什么需要
///
/// 手机壳是 `Scaffold(body: SafeArea(bottom: false))` —— 底部 inset 刻意
/// **留给内容自己消费**（播放条 / 浏览条用 `SafeArea` 吃掉，它们的底色因此能铺到
/// 屏幕最底，保持边到边观感）。左/右栏是 `Positioned(bottom: 0)` 的覆盖层，
/// 会一路铺到屏幕最底部 → 栏内最下面的「第 N/M 页 + 上一页 / 下一页」正好落进
/// 系统导航栏（三键导航 48dp）或手势条的触摸区域，点击被系统吞掉
/// （2026-12-09 用户截图反馈「左右栏底部的上下页按钮点不到」）。
///
/// ## 做法
///
/// 背景色照旧铺满整块（含导航栏所在的屏幕底部，视觉仍是边到边），
/// **只把内容让出 `MediaQuery.padding.bottom`**：
///
/// - 有系统导航栏 → 等于导航栏 / 手势条高度，内容整体上移，按钮不再被遮挡；
/// - 无导航栏（全屏手势、或桌面三栏）→ 0，行为与改动前完全一致；
/// - 三键 ↔ 手势导航切换、竖屏 ↔ 横屏切换 → 系统 inset 变化后自动跟随重建。
///
/// 检测走 `MediaQuery.padding`（系统直接给出），不做任何机型 / 版本猜测。
///
/// 抽成公开组件是为了让 `test/system_bar_safe_panel_test.dart` 能断言
/// 「背景铺满 + 内容让出底部 inset」这一口径，防止再退回全高内容。
class SystemBarSafePanel extends StatelessWidget {
  const SystemBarSafePanel({
    super.key,
    required this.background,
    required this.child,
  });

  /// 覆盖层底色（左栏 `AppColors.sidebarBg` / 右栏 `AppColors.rightPanelBg`）
  final Color background;

  /// 面板内容（tab 行 + 列表 + 底部翻页行等）
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // 软键盘弹起时 padding.bottom 会被 viewInsets 抵消为 0 —— 此时面板本就被
    // 键盘遮住，无需让位；键盘收起后系统 inset 自动恢复。
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ColoredBox(
      color: background,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: child,
      ),
    );
  }
}
