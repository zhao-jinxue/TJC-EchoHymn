import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:echo_hymn/theme/app_palette.dart';
import 'package:echo_hymn/widgets/playlist_dialog.dart';

/// 全屏歌单编辑器背景（2026-12-09 配色异常回归守卫）
///
/// 缺陷现象：静谧绿主题下点「个人歌单 → 新建」，全屏「个人歌单创建」整页**纯黑**，
/// 与其它窗口/弹窗配色完全不一致。
/// 根因：手机全屏页走 `MaterialPageRoute`（opaque 路由，自身不铺底），而共用的
/// `_buildInner` 是 `Scaffold(backgroundColor: Colors.transparent)`（给桌面 Dialog 用的）
/// → 背后没有任何 Material → 露出窗口黑底。
///
/// 本用例锁住三点：
/// 1. 外壳背景**不透明**（禁止再退回 transparent）；
/// 2. 背景 == 当前调色板的 `cardBg`（与桌面 Dialog / AlertDialog / 设置页卡片同一 token）；
/// 3. 五套配色（含暗夜墨 dark）切换后自动跟随 —— 换肤无需改这段代码。
void main() {
  setUp(() => ThemeController.instance.switchTo(kPaletteMorning));

  testWidgets('全屏歌单编辑器背景不透明且跟随调色板 cardBg', (tester) async {
    for (final palette in kThemes) {
      ThemeController.instance.switchTo(palette);
      // key 随配色变化：const 同实例会被框架判定"未变化"而不重建，
      // 导致读到上一个配色的颜色（本测试初版就踩了这个坑）
      await tester.pumpWidget(MaterialApp(
        key: ValueKey<String>(palette.id),
        home: const PlaylistEditorShell(child: SizedBox.expand()),
      ));
      await tester.pump();

      final material = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(PlaylistEditorShell),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, palette.cardBg,
          reason: '「${palette.name}」下背景应等于 cardBg');
      expect(material.color!.a, 1.0,
          reason: '「${palette.name}」下背景必须不透明（禁止透明 Scaffold 露黑底）');
      expect(material.color, isNot(Colors.transparent),
          reason: '「${palette.name}」下背景不能是 Colors.transparent');
    }
  });
}
