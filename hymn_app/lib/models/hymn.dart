import 'dart:convert';

/// 诗歌数据模型（对应数据库 tjc_hymn 表）
class Hymn {
  final int id;
  final String hymnNumber;
  final String title;
  final String lyricist;
  final String composer;
  final String sourceInfo;
  final int verseCount;
  final List<String> verses;
  final String staffImgPath; // 五线谱 PDF
  final String numberedImgPath; // 简谱 PDF
  final String staffPngPath; // 五线谱 PNG
  final String numberedPngPath; // 简谱 PNG

  /// 「和弦谱」图片（2026-12-21：来源 `data/1-469和弦.pdf`，已去「試行本」水印 + 裁白边）
  ///
  /// **每首一张**：占 2 页的诗歌在构建图片时已上下拼成一张（无翻页）；空串 = 该首没有和弦谱
  ///（原 PDF 缺第 395 / 396 首）。DB 列 `chord_png2_path` 保留但恒 NULL（旧库兼容，不在模型里读）。
  final String chordPngPath;
  final Map<String, String> audioVersions; // 版本名 → 文件路径
  final List<String> audioVersionList;

  /// 副歌原文（`tjc_hymn.chorus`，繁体，行间以 \n 分隔；无副歌为空串）
  final String chorus;

  /// 各音频版本的时长（秒）：版本名 → seconds（`tjc_hymn.audio_durations`）
  final Map<String, double> audioDurations;

  /// 各人声版本的前奏时长（秒）：版本名 → seconds（`tjc_hymn.audio_intros`）
  ///
  /// **前奏 = 只有乐器、没有人声**的那一段（`tools/detect_audio_intro.py` 用 1–4 kHz
  /// 谱平坦度双峰判据检测）。自动翻页先扣掉前奏再等分（`autoPageIndexFor` 的
  /// `introSeconds`），否则前奏会被算进第一节 → 第一节提前翻页。
  /// 只记人声类版本（人聲版 / 四部合唱版 / 分部版）；鋼琴版是纯乐器、不参与。
  final Map<String, double> audioIntros;

  /// 各人声版本的**翻页时刻表**（秒）：版本名 → [第 1 次翻页时刻, 第 2 次, …]
  ///
  /// 来源 `tjc_hymn.audio_marks`（`tools/detect_page_marks.py` 生成）。比「前奏 + 等分」
  /// 更准：等分会把**节间停顿**与**尾奏**摊进每一页 → 每页晚约 1.5 s；时刻表把这些
  /// 非唱段剔除，翻页点直接对齐「这一节唱完」。
  /// 长度恒为 `页数 − 1`；**缺失或长度不符**（如歌词节数变了）→ 退回等分公式。
  final Map<String, List<double>> audioMarks;

  /// [audioMarks] 的**置信度**（`0~1`，缺失按 1.0）：实测停顿 1.0 / 无停顿（等分）0.6 /
  /// 顶到 2 s 上限（假设值）0.2，取各节界平均。**低于 [kMarksConfMin] 的时刻表不使用**。
  final Map<String, double> audioMarksConf;

  /// 时刻表置信度门槛：低于它就不用时刻表 → 退回「扣前奏等分」
  /// （与 `tools/detect_page_marks.py` 的 `CONF_MIN` 同值）
  static const double kMarksConfMin = 0.5;
  final String downloadStatus;
  final String integrityStatus;

  const Hymn({
    required this.id,
    required this.hymnNumber,
    required this.title,
    required this.lyricist,
    required this.composer,
    required this.sourceInfo,
    required this.verseCount,
    required this.verses,
    required this.staffImgPath,
    required this.numberedImgPath,
    required this.staffPngPath,
    required this.numberedPngPath,
    this.chordPngPath = '',
    required this.audioVersions,
    required this.audioVersionList,
    this.chorus = '',
    this.audioDurations = const {},
    this.audioIntros = const {},
    this.audioMarks = const {},
    this.audioMarksConf = const {},
    required this.downloadStatus,
    required this.integrityStatus,
  });

  // ---- 兼容字段（新版用 lyricist/composer，旧代码用 author） ----
  String get number => hymnNumber;
  String get author => lyricist;
  String get category => '';
  String get audio => '';

  /// 列表展示名：编号 · 标题
  String get nameWithNumber => '$hymnNumber · $title';

  /// 底部状态栏信息：第 N 首 · 标题 · 词：作词 · 曲：作曲
  String get statusMeta =>
      '第 $hymnNumber 首 · $title · 词：$lyricist · 曲：$composer';

  /// 解析 audio_versions JSON 字符串 => Map
  static Map<String, String> parseAudioVersions(String raw) {
    if (raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded.map((k, v) => MapEntry(k, v.toString()));
      }
    } catch (_) {}
    return const {};
  }

  /// 解析 audio_version_list JSON 字符串 => List<String>
  static List<String> parseAudioVersionList(String raw) {
    if (raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return const [];
  }

  /// 指定版本名的音频文件路径（若有）
  String? audioPathOf(String version) => audioVersions[version];

  /// 指定版本名的音频时长（秒）；无记录返回 null
  double? durationOf(String version) => audioDurations[version];

  /// 指定版本名的前奏时长（秒）；无记录（如鋼琴版 / 旧库）返回 null
  double? introOf(String version) => audioIntros[version];

  /// 指定版本名的翻页时刻表（秒，长度 = 页数−1）
  ///
  /// **置信度低于 [kMarksConfMin] → 返回 null**（自动退回「扣前奏等分」）。
  List<double>? marksOf(String version) {
    final m = audioMarks[version];
    if (m == null) return null;
    return (audioMarksConf[version] ?? 1.0) >= kMarksConfMin ? m : null;
  }

  /// 指定版本名的时刻表置信度（诊断用）；无记录返回 null
  double? marksConfOf(String version) =>
      audioMarksConf[version] ?? (audioMarks.containsKey(version) ? 1.0 : null);

  /// 副歌（已去首尾空白）
  String get chorusText => chorus.trim();

  /// 歌词分页（**一页 = 一节完整歌词**）
  ///
  /// 数据库 `tjc_hymn.chorus` 是副歌文本；有副歌时每一节都要把副歌接在正歌后面
  /// 才构成完整的一节，因此分页单位是「节」而不是「首」。
  /// 无正歌但有副歌（罕见）→ 退化为单页副歌；两者皆空 → 空列表（UI 显示「暂无歌词」）。
  List<LyricPage> get lyricPages {
    final body = <String>[
      for (final v in verses)
        if (v.trim().isNotEmpty) v.trim(),
    ];
    final ch = chorusText;
    if (body.isEmpty) {
      return ch.isEmpty ? const [] : [LyricPage(0, '', ch)];
    }
    return [
      for (var i = 0; i < body.length; i++)
        LyricPage(i, body[i], ch),
    ];
  }

  /// 从 SQLite 行（按列名索引的 Map）构建
  factory Hymn.fromDbRow(Map<String, Object?> row) {
    String str(String key) => (row[key] as String?) ?? '';
    int intVal(String key) => (row[key] as int?) ?? 0;

    final verses = <String>[
      for (var i = 1; i <= 10; i++) str('verse_$i'),
    ].where((v) => v.trim().isNotEmpty).toList();

    // 翻页时刻表 + 置信度（同一次解析；旧库无该列 → 两张空表）
    final marksConf = <String, double>{};
    final marks = parseAudioMarks(str('audio_marks'), conf: marksConf);

    return Hymn(
      id: intVal('id'),
      hymnNumber: str('hymn_number'),
      title: str('title'),
      lyricist: str('lyricist'),
      composer: str('composer'),
      sourceInfo: str('source_info'),
      verseCount: intVal('verse_count'),
      verses: verses,
      staffImgPath: str('staff_img_path'),
      numberedImgPath: str('numbered_img_path'),
      staffPngPath: str('staff_png_path'),
      numberedPngPath: str('numbered_png_path'),
      chordPngPath: str('chord_png_path'),
      audioVersions: parseAudioVersions(str('audio_versions')),
      audioVersionList: parseVersionList(str('audio_version_list')),
      chorus: str('chorus').trim(),
      audioDurations: parseAudioDurations(str('audio_durations')),
      // 与 audio_durations 同构（{版本: 秒}），复用同一个解析器
      audioIntros: parseAudioDurations(str('audio_intros')),
      audioMarks: marks,
      audioMarksConf: marksConf,
      downloadStatus: str('download_status'),
      integrityStatus: str('integrity_status'),
    );
  }

  /// 解析 audio_version_list JSON 字符串 => List<String>（兼容旧字段名）
  static List<String> parseVersionList(String raw) =>
      parseAudioVersionList(raw);

  /// 解析 audio_marks JSON（秒）
  ///
  /// - 新形态：`{"人聲版": {"marks": [36.1, …], "conf": 0.83}}`
  /// - 旧形态：`{"人聲版": [36.1, …]}`（置信度按 1.0）
  ///
  /// [conf] 非空时把置信度一并写进去（键与返回值一致）。
  static Map<String, List<double>> parseAudioMarks(
    String raw, {
    Map<String, double>? conf,
  }) {
    if (raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final out = <String, List<double>>{};
        decoded.forEach((k, v) {
          List<dynamic>? rawMarks;
          double c = 1.0;
          if (v is List) {
            rawMarks = v;
          } else if (v is Map<String, dynamic>) {
            final m = v['marks'];
            if (m is List) rawMarks = m;
            final rawConf = v['conf'];
            c = rawConf is num ? rawConf.toDouble() : 1.0;
          }
          if (rawMarks == null) return;
          final list = <double>[
            for (final e in rawMarks)
              if (e is num) e.toDouble(),
          ];
          if (list.isEmpty) return;
          out[k] = list;
          conf?[k] = c;
        });
        return out;
      }
    } catch (_) {}
    return const {};
  }

  /// 解析 audio_durations JSON（`{"鋼琴版": 144.171, "人聲版": 167.163}`）
  static Map<String, double> parseAudioDurations(String raw) {
    if (raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded.map(
          (k, v) => MapEntry(k, (v as num?)?.toDouble() ?? 0),
        );
      }
    } catch (_) {}
    return const {};
  }
}

/// 一页歌词 = 一节正歌 + 副歌（副歌为空时仅正歌）
///
/// 数据库里 `verse_N` 存正歌各节、`chorus` 存副歌；实际演唱每节都要接副歌，
/// 故「节」才是歌词翻页的单位。`stanzaIndex` 为 0 基节号（显示时 +1）。
class LyricPage {
  const LyricPage(this.stanzaIndex, this.verse, this.chorus);

  /// 第几节（0 基）
  final int stanzaIndex;

  /// 正歌文本（可含 \n 分行）
  final String verse;

  /// 副歌文本（可含 \n 分行；无副歌为空串）
  final String chorus;

  bool get hasChorus => chorus.trim().isNotEmpty;

  /// 正歌行（去空行）
  List<String> get verseLines =>
      verse.split('\n').where((l) => l.trim().isNotEmpty).toList();

  /// 副歌行（去空行）
  List<String> get chorusLines => hasChorus
      ? chorus.split('\n').where((l) => l.trim().isNotEmpty).toList()
      : const [];

  /// 本页总行数（字号铺满算法用：正歌行 + 副歌行 + 副歌间隔留白）
  ///
  /// 2026-09-21：歌词页已删除「副歌」标题行，副歌仅以颜色区分；
  /// 此处仍按 1 行折算副歌前后的间隔留白（宁小不大，避免字号溢出）。
  int get lineCount =>
      verseLines.length + chorusLines.length + (hasChorus ? 1 : 0);

  /// 本页最长行的显示宽度（CJK 记 2、拉丁记 1；用于「不换行」的宽度约束）
  int get maxDisplayWidth {
    var w = 0;
    for (final l in [...verseLines, ...chorusLines]) {
      final lw = displayWidthOf(l);
      if (lw > w) w = lw;
    }
    return w;
  }

  /// 东亚显示宽度（汉字/全角标点 = 2 列，其余 = 1 列）
  static int displayWidthOf(String s) {
    var w = 0;
    for (final r in s.runes) {
      w += _cjkWidth(r) ? 2 : 1;
    }
    return w;
  }

  static bool _cjkWidth(int rune) =>
      (rune >= 0x1100 && rune <= 0x115F) ||
      rune == 0x2329 ||
      rune == 0x232A ||
      (rune >= 0x2E80 && rune <= 0xA4CF && rune != 0x303F) ||
      (rune >= 0xAC00 && rune <= 0xD7A3) ||
      (rune >= 0xF900 && rune <= 0xFAFF) ||
      (rune >= 0xFE30 && rune <= 0xFE6F) ||
      (rune >= 0xFF00 && rune <= 0xFF60) ||
      (rune >= 0xFFE0 && rune <= 0xFFE6);
}

/// 自动翻页的页码换算：**翻页时刻表优先**，没有时刻表时退回「扣前奏等分」
///
/// 用户口径示例：一首歌 4 分钟、共 4 节 → 第 1 分钟第 1 节，进度到第 2 分钟切第 2 节。
///
/// **① 翻页时刻表**（[pageMarks]，来自 `tjc_hymn.audio_marks`）：
/// `pageMarks[k-1]` = 第 k 节唱完、该翻到第 k+1 页的时刻（秒）。
/// 等分会把**节间停顿 / 尾奏**摊进每一页（实测每页晚约 1.5 s），时刻表把这些非唱段剔除，
/// 翻页点直接对齐「这一节唱完」——**这是首选路径**。
/// 合法条件：长度恰为 `pageCount − 1` 且严格递增（否则视为脏数据 → 走 ②）。
///
/// **② 扣前奏等分**（[introSeconds]，来自 `tjc_hymn.audio_intros`）：旧算法把前奏算进
/// 第一节 → 第一节提前翻页；现在「每页 = (总时长 − 前奏) ÷ 页数」，前奏内恒停第 1 页。
/// [introSeconds] <= 0 时与最初版本完全一致。
///
/// 返回 0 基页码；[totalSeconds] <= 0 或 [pageCount] <= 1 时恒返回 0（不翻页）。
int autoPageIndexFor({
  required Duration position,
  required double totalSeconds,
  required int pageCount,
  double introSeconds = 0,
  List<double>? pageMarks,
}) {
  if (pageCount <= 1 || totalSeconds <= 0) return 0;
  // ① 翻页时刻表（长度必须 = 页数−1、严格递增；否则忽略，退回等分）
  if (pageMarks != null && pageMarks.length == pageCount - 1) {
    var sorted = true;
    for (var i = 1; i < pageMarks.length; i++) {
      if (pageMarks[i] <= pageMarks[i - 1]) {
        sorted = false;
        break;
      }
    }
    if (sorted) {
      final t = position.inMilliseconds / 1000.0;
      var page = 0;
      for (final m in pageMarks) {
        if (t >= m) {
          page++;
        } else {
          break;
        }
      }
      return page.clamp(0, pageCount - 1);
    }
  }
  // ② 扣前奏等分
  // 前奏非法（负 / ≥ 总时长）→ 当没有前奏，避免算出 ≤0 的每页时长
  final intro = (introSeconds > 0 && introSeconds < totalSeconds)
      ? introSeconds
      : 0.0;
  final per = (totalSeconds - intro) / pageCount;
  if (per <= 0) return 0;
  final elapsed = position.inMilliseconds / 1000.0 - intro;
  if (elapsed <= 0) return 0;
  final idx = (elapsed / per).floor();
  return idx.clamp(0, pageCount - 1);
}

/// 歌词铺满算法的高度上限：`lineCount` 行 × 2.0 倍字号 ≤ 可用高
/// （行距 1.8 → 每行约占 2.0 倍字号）
double lyricMaxFontByHeight(double availH, int lineCount) =>
    lineCount > 0 ? availH / (lineCount * 2.0) : 40.0;

/// 歌词铺满算法的宽度上限（**保证每行不换行**）：
/// 一个汉字占位 ≈ 1 个字号宽，`displayWidth` 以「半角=1 / 全角=2」计，
/// 故字号 ≤ 可用宽 × 2 ÷ 最长行 displayWidth，再留 3% 余量防标点字距误差。
double lyricMaxFontByWidth(double availW, int maxDisplayWidth) {
  if (maxDisplayWidth <= 0) return 40.0;
  return availW * 2.0 / maxDisplayWidth * 0.97;
}

/// **允许折行**的字号上限（移动端专用）：按「折行后的总行数」估算总高，
/// 从大字号向下试，取第一个「总高 ≤ 可用高」的字号 → 上下填满、无明显空白。
///
/// 背景（2026-11-18 用户反馈）：原算法按「单行不换行」求宽度上限，
/// 但中文长句实际会折成多行 → 高度有富余却没用上，字号偏小、上下留白大。
///
/// [lineHeightEm] 与 [lyricMaxFontByHeight] 一致（按 2.0em 保守估算）。
double lyricMaxFontByWrap({
  required double availW,
  required double availH,
  required List<String> lines,
  double lineHeightEm = 2.0,
  double minFont = 12.0,
  double maxFont = 96.0,
}) {
  if (lines.isEmpty || availW <= 0 || availH <= 0) return 40.0;
  for (var size = maxFont; size >= minFont; size -= 0.5) {
    // 每行可容纳的 displayWidth 列数（全角=2 / 半角=1）
    final cols = availW * 2.0 / size;
    if (cols < 2) continue;
    var rows = 0;
    for (final line in lines) {
      final w = LyricPage.displayWidthOf(line);
      rows += (w / cols).ceil();
    }
    if (rows * size * lineHeightEm <= availH) return size;
  }
  return minFont;
}
