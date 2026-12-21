/// 个人歌单「长按排序」的纯逻辑（2026-12-21 用户要求）
///
/// 交互：进入个人歌单后**长按诗歌行 5 秒** → 进入排序状态，右侧出现排序按钮，
/// 按住它可拖动诗歌上下移动。
///
/// **限制**：只支持**单页**歌单 —— 与左栏「诗歌列表」同一分页口径
///（[kHymnPageSize] = 35 首/页）；超过一页（多页）的歌单不提供排序，
/// 长按 5 秒后弹小提示告知不支持。
library;

/// 左栏诗歌列表的分页口径（每页 35 首）
///
/// 唯一来源：`HymnListPanel._pageSize` 与「个人歌单排序是否可用」都引用它，
/// 避免两处分页口径分叉。
const int kHymnPageSize = 35;

/// 长按进入排序状态需要按住的时长（毫秒）
const int kPlaylistSortHoldMs = 5000;

/// 该歌单是否支持排序：**单页**（1 ~ [pageSize] 首）才支持，多页不支持
bool canSortPlaylistHymns(int hymnCount, {int pageSize = kHymnPageSize}) =>
    hymnCount >= 1 && hymnCount <= pageSize;

/// 纯函数：把 [items] 的 [oldIndex] 移到「移除后的目标下标」[targetIndex]
///
/// 语义 = `ReorderableListView.onReorderItem(oldIndex, newIndex)`
///（Flutter 3.41+ 的新回调：`newIndex` **已经**按「先移除 oldIndex 再插入」修正过）。
///
/// - 返回**新列表**（不改动入参，便于 `setState` 与单测）；
/// - 下标越界/非法时原样返回副本，绝不抛异常。
List<T> reorderItemsTo<T>(List<T> items, int oldIndex, int targetIndex) {
  final copy = List<T>.of(items);
  if (oldIndex < 0 || oldIndex >= copy.length) return copy;
  final target = targetIndex.clamp(0, copy.length - 1);
  final moved = copy.removeAt(oldIndex);
  copy.insert(target, moved);
  return copy;
}
