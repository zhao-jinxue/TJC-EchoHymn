import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:echo_hymn/widgets/system_bar_safe_panel.dart';

/// 手机左/右栏底部与系统导航栏重叠（2026-12-09 回归守卫）
///
/// 缺陷现象：展开左侧栏目后，栏内最下面的「第 N/M 页 + 上一页 / 下一页」落在
/// 屏幕最底部，与系统导航栏重叠 → 翻页按钮点不到（用户真机截图反馈）。
/// 根因：手机壳是 `SafeArea(bottom: false)`（底部 inset 留给播放条），左/右栏
/// 又是 `Positioned(bottom: 0)` 的覆盖层，内容一路铺到屏幕最底。
///
/// 本用例锁住 [SystemBarSafePanel] 的口径：
/// 1. 背景**铺满整块**（含导航栏区域，保持边到边）；
/// 2. 内容**让出** `MediaQuery.padding.bottom`（导航栏 / 手势条高度）；
/// 3. 无导航栏（inset = 0）时行为与改动前完全一致。
void main() {
  Future<Rect> pumpPanel(WidgetTester tester, double bottomInset) async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: tester.view.physicalSize / tester.view.devicePixelRatio,
          padding: EdgeInsets.only(bottom: bottomInset),
          viewPadding: EdgeInsets.only(bottom: bottomInset),
        ),
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: SystemBarSafePanel(
            background: Colors.red,
            child: SizedBox.expand(key: ValueKey<String>('panel-content')),
          ),
        ),
      ),
    );
    await tester.pump();
    return tester.getRect(find.byKey(const ValueKey<String>('panel-content')));
  }

  testWidgets('有系统导航栏：内容让出底部 inset，背景仍铺满', (tester) async {
    final content = await pumpPanel(tester, 48);

    final panel = tester.getRect(find.byType(SystemBarSafePanel));
    final background = tester.getRect(find.byType(ColoredBox));

    // 背景铺满整块（含导航栏所在高度）——边到边观感不变
    expect(background, panel, reason: '背景必须铺满整块，否则导航栏处露出别的底色');
    // 内容底边 = 面板底边 - 48（导航栏高度），翻页按钮因此不再被系统栏吞掉点击
    expect(content.bottom, panel.bottom - 48,
        reason: '内容必须让出系统导航栏 inset（48dp），否则底部翻页按钮点不到');
    expect(content.height, panel.height - 48);
  });

  testWidgets('无系统导航栏：inset=0 时内容铺满，行为与改动前一致', (tester) async {
    final content = await pumpPanel(tester, 0);

    final panel = tester.getRect(find.byType(SystemBarSafePanel));
    expect(content, panel, reason: '无导航栏时不应产生任何额外留白');
  });
}
