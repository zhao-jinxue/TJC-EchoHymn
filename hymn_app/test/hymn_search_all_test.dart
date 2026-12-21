import 'package:flutter_test/flutter_test.dart';

import 'package:echo_hymn/models/hymn.dart';
import 'package:echo_hymn/services/hymn_search_service.dart';

/// 2026-12-21：统一搜索入口 `HymnSearchService.searchAll` 守卫测试。
///
/// 用途：主搜索页与「个人歌单编辑器」共用同一搜索能力 ——
/// **编号定位 / 歌名 / 歌词** 都能命中（此前歌单里只能按编号或歌名搜）。
Hymn _hymn({
  required int id,
  required String number,
  required String title,
  List<String> verses = const [],
}) {
  return Hymn(
    id: id,
    hymnNumber: number,
    title: title,
    lyricist: '',
    composer: '',
    sourceInfo: '',
    verseCount: verses.length,
    verses: verses,
    staffImgPath: '',
    numberedImgPath: '',
    staffPngPath: '',
    numberedPngPath: '',
    audioVersions: const {},
    audioVersionList: const [],
    downloadStatus: '',
    integrityStatus: '',
  );
}

List<Hymn> _corpus() => [
      _hymn(id: 1, number: '1', title: '頌主恩名', verses: ['奇异恩典，何等甘甜']),
      _hymn(id: 2, number: '51_a', title: '萬古靈磐', verses: ['我心堅定']),
      _hymn(id: 3, number: '3', title: '十架的愛', verses: ['各各他山上', '十字架是我的光荣']),
    ];

void main() {
  test('纯数字 → 编号定位（精确命中该首）', () {
    final hits = HymnSearchService.searchAll(_corpus(), '1');
    expect(hits.length, 1);
    expect(hits.first.hymn.hymnNumber, '1');
    expect(hits.first.titleMatched, isTrue);
    expect(hits.first.verseMatched, isFalse);
  });

  test('纯数字但库里没有该编号 → 空结果（不退回文字搜索）', () {
    expect(HymnSearchService.searchAll(_corpus(), '999'), isEmpty);
  });

  test('中文关键字 → 歌名 + 歌词都命中', () {
    // 歌名命中：十架
    final byTitle = HymnSearchService.searchAll(_corpus(), '十架');
    expect(byTitle.any((h) => h.hymn.hymnNumber == '3' && h.titleMatched), isTrue);
    // 歌词命中：各各他（只在歌词里）
    final byVerse = HymnSearchService.searchAll(_corpus(), '各各他');
    expect(byVerse.length, 1);
    expect(byVerse.first.hymn.hymnNumber, '3');
    expect(byVerse.first.verseMatched, isTrue);
    expect(byVerse.first.titleMatched, isFalse);
  });

  test('带字母的编号（51_a）按文字搜索，仍能搜到该首', () {
    final hits = HymnSearchService.searchAll(_corpus(), '51_a');
    expect(hits.any((h) => h.hymn.hymnNumber == '51_a'), isTrue);
  });

  test('空关键字 → 空结果', () {
    expect(HymnSearchService.searchAll(_corpus(), '   '), isEmpty);
  });
}
