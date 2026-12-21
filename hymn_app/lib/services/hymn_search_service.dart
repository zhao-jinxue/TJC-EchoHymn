import '../models/hymn.dart';
import 'chinese_convert_service.dart';

/// 歌名+歌词统一模糊搜索的单条命中（每首诗歌一条）
class HymnSearchHit {
  final Hymn hymn;

  /// 歌名（标题）是否命中
  final bool titleMatched;

  /// 歌词是否命中
  final bool verseMatched;

  /// 歌词列显示内容（简体）：歌词命中 = 第一个命中节；仅歌名命中 = 默认第一节
  final String displayVerse;

  const HymnSearchHit({
    required this.hymn,
    required this.titleMatched,
    required this.verseMatched,
    required this.displayVerse,
  });
}

/// 歌名+歌词统一模糊搜索服务。
///
/// 库内标题/歌词为繁体，显示层统一转简体（简繁逐字 1:1 映射，等长）。
/// 命中判定沿用标题搜索的**繁简双向匹配**逻辑：
/// - 用户输入简体 → 库文本转简后 contains（简体关键字）
/// - 用户输入繁体 → 关键字转繁后 contains 于库原文
class HymnSearchService {
  HymnSearchService._();

  /// 关键字的简体形式（单元格显示为简体，加粗定位统一使用简体关键字）
  static String normalizedKeyword(String keyword) =>
      ChineseConvertService.instance.toSimplified(keyword.trim());

  /// 单条文本（库原文，繁体）是否命中关键字
  static bool _matches(String rawText, String kwS, String kwT) {
    if (kwS.isNotEmpty &&
        ChineseConvertService.instance.toSimplified(rawText).contains(kwS)) {
      return true;
    }
    return kwT.isNotEmpty && kwT != kwS && rawText.contains(kwT);
  }

  /// 统一搜索入口（**主搜索页与个人歌单编辑器共用**，2026-12-21 用户要求）
  ///
  /// 规则与主搜索页一致，并补齐「带字母的变体编号」：
  /// - **纯数字** → 编号定位（`hymnNumber` 精确命中；无命中即空结果，不退回文字搜索）；
  /// - 其它 → 先看**编号精确命中**（`51_a` 这类甲乙变体编号），再走 [search]
  ///   （歌名 + 歌词模糊搜索，繁简双向）；同一首只出现一次（编号命中优先）。
  ///
  /// 抽成同一函数是为了保证「右上角搜索按钮」与「歌单里搜索诗歌」的能力**不会分叉**
  /// （此前歌单用的是 SQL `title LIKE`，只能按编号/歌名，搜不到歌词）。
  static List<HymnSearchHit> searchAll(List<Hymn> all, String keyword) {
    final kw = keyword.trim();
    if (kw.isEmpty) return const [];
    if (int.tryParse(kw) != null) {
      for (final h in all) {
        if (h.hymnNumber == kw) {
          return [_numberHit(h)];
        }
      }
      return const [];
    }
    final lower = kw.toLowerCase();
    final numberHits = <HymnSearchHit>[];
    for (final h in all) {
      if (h.hymnNumber.toLowerCase() == lower) numberHits.add(_numberHit(h));
    }
    final textHits = search(all, kw)
        .where((hit) => !numberHits.any((n) => n.hymn.id == hit.hymn.id))
        .toList(growable: false);
    return [...numberHits, ...textHits];
  }

  /// 编号命中的单条结果（与搜索页「编号定位」同形态：算歌名命中、显示第一节）
  static HymnSearchHit _numberHit(Hymn h) => HymnSearchHit(
        hymn: h,
        titleMatched: true,
        verseMatched: false,
        displayVerse: h.verses.isNotEmpty ? h.verses.first : '',
      );

  /// 全量搜索歌名+歌词，返回命中列表。
  ///
  /// 排序：**歌名命中在前、歌词命中在后**，组内保持 [all] 的编号升序。
  /// 每首歌只产出一条：歌词命中多节时取**第一个命中节**作为显示内容。
  static List<HymnSearchHit> search(List<Hymn> all, String keyword) {
    final kw = keyword.trim();
    if (kw.isEmpty) return const [];
    final kwS = ChineseConvertService.instance.toSimplified(kw);
    final kwT = ChineseConvertService.instance.toTraditional(kw);
    final titleHits = <HymnSearchHit>[];
    final verseHits = <HymnSearchHit>[];
    for (final h in all) {
      final titleMatched = _matches(h.title, kwS, kwT);
      // 歌词：找第一个命中节
      var matchedVerse = -1;
      for (var i = 0; i < h.verses.length; i++) {
        if (_matches(h.verses[i], kwS, kwT)) {
          matchedVerse = i;
          break;
        }
      }
      final verseMatched = matchedVerse >= 0;
      if (!titleMatched && !verseMatched) continue;
      // 歌词列显示内容：命中节优先（从关键字所在行开窗，保证加粗关键字可见），
      // 仅歌名命中则显示第一节开头
      final rawVerse = verseMatched
          ? h.verses[matchedVerse]
          : (h.verses.isNotEmpty ? h.verses.first : '');
      var display =
          rawVerse.trim().isEmpty ? '' : _toSimplifiedMultiline(rawVerse);
      if (verseMatched && display.isNotEmpty) {
        display = _windowAroundKeyword(display, kwS);
      }
      final hit = HymnSearchHit(
        hymn: h,
        titleMatched: titleMatched,
        verseMatched: verseMatched,
        displayVerse: display,
      );
      (titleMatched ? titleHits : verseHits).add(hit);
    }
    return [...titleHits, ...verseHits];
  }

  /// 歌词命中节可能整节超一屏（单元格只 3 行），关键字在靠后行时被省略号截断、
  /// 用户看不到加粗处（S27 NG）。窗口化：从**关键字所在行**起截取显示，
  /// 前面有截断时以「…」提示；关键字在第一行则原样。
  static String _windowAroundKeyword(String simplified, String kwS) {
    if (kwS.isEmpty) return simplified;
    var i = simplified.indexOf(kwS);
    if (i < 0) return simplified; // 繁体分支命中而简体形未命中：保持原文
    if (i == 0) return simplified;
    final lineStart = simplified.lastIndexOf('\n', i - 1) + 1;
    if (lineStart == 0) return simplified;
    return '…${simplified.substring(lineStart)}';
  }

  /// 多行歌词逐行转简（转换映射为按字符处理，整段直接转即可）
  static String _toSimplifiedMultiline(String text) =>
      ChineseConvertService.instance.toSimplified(text);
}
