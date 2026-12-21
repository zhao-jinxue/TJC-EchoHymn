import 'package:flutter_test/flutter_test.dart';

import 'package:echo_hymn/models/playlist_sort.dart';

/// 2026-12-21：个人歌单「长按 5 秒排序」纯逻辑守卫测试。
///
/// - 只有**单页**歌单（≤ 每页 35 首）才支持排序；多页不支持（弹小提示）；
/// - [reorderItems] 按 `ReorderableListView` 的 (oldIndex, newIndex) 语义搬动元素。
void main() {
  group('排序门槛（单页才支持）', () {
    test('1 ~ 35 首 = 单页 → 支持', () {
      expect(canSortPlaylistHymns(1), isTrue);
      expect(canSortPlaylistHymns(2), isTrue);
      expect(canSortPlaylistHymns(35), isTrue);
    });

    test('超过一页（36 首起）与空歌单 → 不支持', () {
      expect(canSortPlaylistHymns(0), isFalse);
      expect(canSortPlaylistHymns(36), isFalse);
      expect(canSortPlaylistHymns(100), isFalse);
    });

    test('分页口径与左栏诗歌列表一致（35 首/页）', () {
      expect(kHymnPageSize, 35);
      expect(kPlaylistSortHoldMs, 5000);
    });
  });

  group('拖动排序（reorderItemsTo，onReorderItem 语义：newIndex 已修正）', () {
    test('向下拖：newIndex 即移除后的目标下标', () {
      final src = ['A', 'B', 'C', 'D'];
      // 把 A（0）拖到第 2 位（C 之后）：onReorderItem 传 newIndex = 2
      expect(reorderItemsTo(src, 0, 2), ['B', 'C', 'A', 'D']);
      // 原列表不被修改
      expect(src, ['A', 'B', 'C', 'D']);
    });

    test('向上拖', () {
      final src = ['A', 'B', 'C', 'D'];
      expect(reorderItemsTo(src, 3, 1), ['A', 'D', 'B', 'C']);
    });

    test('拖到末尾 / 开头', () {
      final src = ['A', 'B', 'C'];
      expect(reorderItemsTo(src, 0, 2), ['B', 'C', 'A']);
      expect(reorderItemsTo(src, 2, 0), ['C', 'A', 'B']);
    });

    test('下标越界/非法 → 原样返回副本（不抛异常）', () {
      final src = ['A', 'B'];
      expect(reorderItemsTo(src, 5, 0), ['A', 'B']);
      expect(reorderItemsTo(src, -1, 0), ['A', 'B']);
      expect(reorderItemsTo(src, 1, 99), ['A', 'B']);
      expect(reorderItemsTo(src, 0, 0), ['A', 'B']);
      expect(reorderItemsTo(src, 1, -5), ['B', 'A']);
    });
  });
}
