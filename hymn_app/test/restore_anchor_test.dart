import 'package:flutter_test/flutter_test.dart';
import 'package:echo_hymn/models/hymn.dart';
import 'package:echo_hymn/widgets/panels/left_panel_base.dart';

/// 2026-12-06 回归守卫：左栏面板「恢复锚点」的定位下标。
///
/// 背景：从默认歌单二级目录播放后，切到「诗歌列表」再切回「默认歌单」，
/// 面板 State 被重建 → `restoreSaved(anchor)` 恢复。锚点若用启动快照，
/// 就停在分类树 / 旧目录。修复后：
/// - `HomeScreen` 锚点在播放来源变化时实时刷新；
/// - 面板定位用 `resolveRestoreIndex`：**当前播放歌曲优先**，锚点索引兜底。
Hymn _h(int id, String number) => Hymn(
      id: id,
      hymnNumber: number,
      title: '第$number首',
      lyricist: '',
      composer: '',
      sourceInfo: '',
      verseCount: 1,
      verses: const ['歌词'],
      staffImgPath: '',
      numberedImgPath: '',
      staffPngPath: '',
      numberedPngPath: '',
      audioVersions: const {},
      audioVersionList: const [],
      downloadStatus: '',
      integrityStatus: '',
    );

void main() {
  final list = [_h(11, '1'), _h(12, '2'), _h(13, '3'), _h(14, '4')];

  test('当前播放歌曲在列表内 → 用它自己的位置（忽略陈旧锚点索引）', () {
    // 从第 4 首开始手动点播，但锚点仍记着启动时的第 1 首（index 0）
    expect(resolveRestoreIndex(list, list[3], anchorIndex: 0), 3);
  });

  test('当前播放歌曲不属于该列表 → 退回锚点索引', () {
    expect(resolveRestoreIndex(list, _h(99, '999'), anchorIndex: 2), 2);
  });

  test('无当前歌曲（未播放 / 加载中）→ 退回锚点索引', () {
    expect(resolveRestoreIndex(list, null, anchorIndex: 1), 1);
  });

  test('都没有 / 锚点索引越界或为 -1 → 返回 -1（调用方按 0 处理）', () {
    expect(resolveRestoreIndex(list, null), -1);
    expect(resolveRestoreIndex(list, null, anchorIndex: -1), -1);
    expect(resolveRestoreIndex(list, null, anchorIndex: 4), -1);
    expect(resolveRestoreIndex(const [], null, anchorIndex: 0), -1);
  });
}
