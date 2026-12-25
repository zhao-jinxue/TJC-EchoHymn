import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:echo_hymn/data/jianpu_metrics.dart';
import 'package:echo_hymn/models/hymn.dart';
import 'package:echo_hymn/models/jianpu_grid.dart';
import 'package:echo_hymn/models/jianpu_layout.dart';
import 'package:echo_hymn/widgets/jianpu_grid_view.dart';

/// 实库（`data/tjc_hymn.db`）——测试工作目录为 `hymn_app/`，故向上找 data/
File? _dbFile() {
  for (final p in ['../data/tjc_hymn.db', 'data/tjc_hymn.db']) {
    final f = File(p);
    if (f.existsSync()) return f;
  }
  return null;
}

/// 从库中构建一首的网格（与 `SqliteRepository.loadJianpuScore` 同口径）
JianpuScore loadScore(Database db, String hymn, {bool firstVoiceOnly = false}) {
  final rows = <JianpuRow>[];
  final cells = <int, Map<int, JianpuCell>>{};
  for (final r in db.select(
      'SELECT line_no, col, kind, sym, degree, accidental, dot_len, octave,'
      ' dots, beams, fermata, rowspan, text FROM jianpu_cell'
      ' WHERE hymn_number = ? ORDER BY line_no, col',
      [hymn])) {
    final ln = r['line_no'] as int;
    cells.putIfAbsent(ln, () => {})[r['col'] as int] = JianpuCell(
      col: r['col'] as int,
      kind: cellKindOf(r['kind'] as String),
      sym: r['sym'] as String,
      degree: r['degree'] as int?,
      accidental: r['accidental'] as String?,
      dotLen: r['dot_len'] as int?,
      octave: r['octave'] as int?,
      dots: r['dots'] as int?,
      beams: r['beams'] as int?,
      fermata: r['fermata'] as int?,
      rowspan: r['rowspan'] as int?,
      text: r['text'] as String?,
    );
  }
  var stanzas = 0;
  for (final r in db.select(
      'SELECT stanza_count FROM jianpu_score WHERE hymn_number = ?', [hymn])) {
    stanzas = r['stanza_count'] as int;
  }
  for (final r in db.select(
      'SELECT line_no, block_no, kind, stanza_no, col_count FROM jianpu_row'
      ' WHERE hymn_number = ? ORDER BY line_no',
      [hymn])) {
    rows.add(JianpuRow(
      lineNo: r['line_no'] as int,
      blockNo: r['block_no'] as int,
      kind: rowKindOf(r['kind'] as String),
      colCount: r['col_count'] as int,
      stanzaNo: r['stanza_no'] as int?,
      cells: cells[r['line_no'] as int] ?? const {},
    ));
  }
  return JianpuScore.build(
      hymnNumber: hymn,
      source: 'test',
      rows: rows,
      stanzaCount: stanzas,
      firstVoiceOnly: firstVoiceOnly);
}

void main() {
  group('简谱网格模型', () {
    test('行/单元格类型映射', () {
      expect(rowKindOf('note'), JianpuRowKind.note);
      expect(rowKindOf('mark_up'), JianpuRowKind.markUp);
      expect(rowKindOf('mark_down'), JianpuRowKind.markDown);
      expect(rowKindOf('lyric'), JianpuRowKind.lyric);
      expect(rowKindOf('unknown-thing'), JianpuRowKind.blank);
      expect(cellKindOf('barline'), JianpuCellKind.barline);
      expect(cellKindOf('mark'), JianpuCellKind.mark);
      expect(cellKindOf('???'), JianpuCellKind.unknown);
    });

    test('单元格显示文本（音符含变音/附点；记号与小节线不显示）', () {
      const note = JianpuCell(
          col: 0, kind: JianpuCellKind.note, sym: '1', degree: 1, dotLen: 0);
      expect(note.displayText, '1');
      const dotted = JianpuCell(
          col: 0,
          kind: JianpuCellKind.note,
          sym: '3.',
          degree: 3,
          accidental: '#',
          dotLen: 1);
      expect(dotted.displayText, '#3.');
      const rest = JianpuCell(col: 0, kind: JianpuCellKind.rest, sym: '0');
      expect(rest.displayText, '0');
      const dash = JianpuCell(col: 0, kind: JianpuCellKind.dash, sym: '-');
      expect(dash.displayText, '-');
      const mark =
          JianpuCell(col: 0, kind: JianpuCellKind.mark, sym: 'MEN', text: 'E');
      expect(mark.displayText, '');
      const bar = JianpuCell(
          col: 0, kind: JianpuCellKind.barline, sym: 'L6', rowspan: 6);
      expect(bar.displayText, '');
      const syllable =
          JianpuCell(col: 0, kind: JianpuCellKind.text, sym: '普', text: '普');
      expect(syllable.displayText, '普');
    });

    test('分块：K 换表 → 独立块，块宽取块内最大列数；小节线跨行展开', () {
      final rows = [
        const JianpuRow(
            lineNo: 0,
            blockNo: 0,
            kind: JianpuRowKind.markUp,
            colCount: 5,
            cells: {
              1: JianpuCell(
                  col: 1, kind: JianpuCellKind.barline, sym: 'L3', rowspan: 3),
            }),
        const JianpuRow(
            lineNo: 1,
            blockNo: 0,
            kind: JianpuRowKind.note,
            colCount: 5,
            cells: {
              0: JianpuCell(
                  col: 0, kind: JianpuCellKind.note, sym: '1', degree: 1),
            }),
        const JianpuRow(
            lineNo: 2,
            blockNo: 1,
            kind: JianpuRowKind.note,
            colCount: 9,
            cells: {
              7: JianpuCell(
                  col: 7, kind: JianpuCellKind.note, sym: '2', degree: 2),
            }),
      ];
      final score = JianpuScore.build(
          hymnNumber: 'x', source: 't', rows: rows, stanzaCount: 1);
      expect(score.blocks.length, 2);
      expect(score.maxCols, 9);
      expect(score.blocks[0].colCount, 5);
      expect(score.blocks[1].colCount, 9);
      final barCols = score.blocks[0].barColsByLine();
      expect(barCols[0], {1});
      expect(barCols[1], {1});
      // 跨行 = 块内连续乐谱行数（本块 2 行），不跨块/不跨歌词行
      expect(barCols.containsKey(2), isFalse);
    });

    test('节数推导与副歌块判定（歌词行数 < 节数 ⇒ 各节共用）', () {
      JianpuRow lyric(int line, int block, int stanza, {bool labelled = false}) =>
          JianpuRow(
            lineNo: line,
            blockNo: block,
            kind: JianpuRowKind.lyric,
            colCount: 2,
            stanzaNo: stanza,
            cells: {
              if (labelled)
                0: JianpuCell(
                    col: 0,
                    kind: JianpuCellKind.stanza,
                    sym: '($stanza)',
                    text: '($stanza)'),
              1: const JianpuCell(
                  col: 1, kind: JianpuCellKind.text, sym: '字', text: '字'),
            },
          );
      final rows = <JianpuRow>[
        lyric(0, 0, 1, labelled: true),
        lyric(1, 0, 2, labelled: true),
        lyric(2, 0, 3, labelled: true),
        lyric(3, 1, 1),
        lyric(4, 1, 2),
        lyric(5, 1, 3),
        lyric(6, 2, 1), // 副歌块：只有 1 行词
        lyric(7, 3, 1), // 副歌块
      ];
      // 兜底值故意给错（模拟数据库被重复句虚增的 stanza_count = 6）
      final score = JianpuScore.build(
          hymnNumber: 'x', source: 't', rows: rows, stanzaCount: 6);
      expect(score.stanzaCount, 3, reason: '带节号的行数 = 真节数');
      expect(score.blocks.map((b) => b.lyricCount).toList(), [3, 3, 1, 1]);
      expect(score.blocks[0].sharesLyricsAcrossStanzas(3), isFalse);
      expect(score.blocks[1].sharesLyricsAcrossStanzas(3), isFalse);
      expect(score.blocks[2].sharesLyricsAcrossStanzas(3), isTrue);
      expect(score.blocks[3].sharesLyricsAcrossStanzas(3), isTrue);
      // 单节 (=1)：不构成「各节共用」，也不翻页
      expect(score.blocks[2].sharesLyricsAcrossStanzas(1), isFalse);
    });

    test('第一声部过滤：只留最上面那一行音符（第 1 首 / 111 首 / 102 首形态）', () {
      const downDots = {
        0: JianpuCell(
            col: 0, kind: JianpuCellKind.mark, sym: 'MDN', text: 'D', dots: 1),
      };
      const upDots = {
        0: JianpuCell(
            col: 0, kind: JianpuCellKind.mark, sym: 'MUDN', text: 'UD', dots: 1),
      };
      JianpuRow row(int line, JianpuRowKind kind, [Map<int, JianpuCell>? cells]) =>
          JianpuRow(
              lineNo: line,
              blockNo: 0,
              kind: kind,
              colCount: 2,
              cells: cells ?? const {});

      List<int> kept(List<JianpuRow> rows) => JianpuScore.build(
            hymnNumber: 'x',
            source: 't',
            rows: rows,
            stanzaCount: 1,
            firstVoiceOnly: true,
          ).blocks[0].rows.map((r) => r.lineNo).toList();

      // ① 第 1 首形态：S、A 两行音符 + A 的低音点行 + 歌词 + T、B（对比修订前会多留 A 行）
      expect(
          kept([
            row(0, JianpuRowKind.note), // S ★
            row(1, JianpuRowKind.note), // A → 丢弃
            row(2, JianpuRowKind.markDown, downDots), // A 的低音点 → 丢弃
            row(3, JianpuRowKind.lyric),
            row(4, JianpuRowKind.markUp),
            row(5, JianpuRowKind.note), // T → 丢弃
            row(6, JianpuRowKind.note), // B → 丢弃
          ]),
          [0, 3]);

      // ② 第 111 首形态：两声部之间那行是**低音点**（D）→ 属上方声部 → 保留
      expect(
          kept([
            row(0, JianpuRowKind.note), // S ★
            row(1, JianpuRowKind.markUp, downDots), // S 的低音点 → 保留
            row(2, JianpuRowKind.note), // A → 丢弃
            row(3, JianpuRowKind.markDown, downDots), // A 的低音点 → 丢弃
            row(4, JianpuRowKind.lyric),
          ]),
          [0, 1, 4]);

      // ③ 第 9/102 首形态：两声部之间那行是**高音点**（U）→ 属下方声部 → 丢弃
      expect(
          kept([
            row(0, JianpuRowKind.markUp, upDots), // S 的高音点 → 保留
            row(1, JianpuRowKind.note), // S ★
            row(2, JianpuRowKind.markUp, upDots), // A 的高音点 → 丢弃
            row(3, JianpuRowKind.note), // A → 丢弃
            row(4, JianpuRowKind.lyric),
          ]),
          [0, 1, 4]);
    });

    test('记谱字形明显小于歌词（noteFontEm 论证）', () {
      // 数字字形墨迹高（lib/data/jianpu_metrics.dart，1~7 码位）
      var sum = 0.0;
      for (final cp in kJianpuDigitCodepoints.values) {
        final m = kJianpuGlyphMetrics[cp.toRadixString(16).padLeft(4, '0')];
        expect(m, isNotNull, reason: '码位 ${cp.toRadixString(16)} 应有度量');
        sum += m![3] - m[2];
      }
      final digitInk = sum / kJianpuDigitCodepoints.length; // ≈ 0.345 em
      const cjkInk = 0.766; // 楷体汉字墨迹高（golden 像素实测）
      final noteInk = JianpuGridView.noteFontEm * digitInk;
      const lyricInk = JianpuGridView.lyricFontEm * cjkInk;
      // 调参历史：1.0 → 83 %（等同，用户反馈「歌词显小」）；0.60 → 51 %；
      // 2026-10-13 二次调小 0.50 → 42 %。允许区间内可自由微调，
      // 越界说明「记谱与歌词的比例」被破坏（论证见 SCORE_SELFTEST.md）。
      expect(noteInk / lyricInk, inInclusiveRange(0.30, 0.55),
          reason: '记谱字形墨迹高应为歌词汉字的 30%~55%（用户 2026-10-13 要求「明显更小」）');
    });

    test('节数推导：无节号 ⇒ 单节（印刷本对单节诗不标节号）', () {
      JianpuRow lyric(int line, int block) => JianpuRow(
          lineNo: line,
          blockNo: block,
          kind: JianpuRowKind.lyric,
          colCount: 1,
          stanzaNo: 1,
          cells: {
            0: const JianpuCell(
                col: 0, kind: JianpuCellKind.text, sym: '字', text: '字'),
          });
      final score = JianpuScore.build(
        hymnNumber: 'x',
        source: 't',
        rows: [lyric(0, 0), lyric(1, 0), lyric(2, 1), lyric(3, 1)],
        stanzaCount: 9,
      );
      // 无节号 = 单节（第 460 首形态）→ 不分页、歌词全部同页显示
      expect(score.stanzaCount, 1);
    });

    test('空网格判定', () {
      expect(JianpuScore.empty.isEmpty, isTrue);
      expect(
          JianpuScore.build(
                  hymnNumber: 'x', source: 't', rows: const [], stanzaCount: 0)
              .isEmpty,
          isTrue);
    });
  });

  final dbFile = _dbFile();

  group('实库数据：第 9 首「向主欢呼」网格（列 = 拍点）', () {
    late Database db;
    late JianpuScore score;
    setUpAll(() {
      db = sqlite3.open(dbFile!.path);
      score = loadScore(db, '9');
    });
    tearDownAll(() => db.dispose());

    test('结构：30 行 / 25 列 / 2 块，首行为上方记号行', () {
      expect(score.rowCount, 30);
      expect(score.maxCols, 25);
      expect(score.blocks.length, 2);
      expect(score.blocks[0].rows.first.kind, JianpuRowKind.markUp);
      expect(score.stanzaCount, 3);
    });

    test('小节线：第 2/7/12/17 列，跨 6 行（竖线视觉连续）', () {
      final bars = score.blocks[0].bars;
      // 同一块内两个乐句组各有 4 条小节线（第 0 行与第 9 行各起一组，各跨 6 行）
      expect(bars.length, 8);
      expect(bars.map((b) => b.col).toSet(), {2, 7, 12, 17});
      expect(bars.every((b) => b.span == 6), isTrue);
      expect(bars.map((b) => b.startLine).toSet(), {0, 9});
      final byLine = score.blocks[0].barColsByLine();
      expect(byLine[0], {2, 7, 12, 17});
      expect(byLine[5], {2, 7, 12, 17});
      expect(byLine[9], {2, 7, 12, 17});
      expect(byLine[14], {2, 7, 12, 17});
      expect(byLine.containsKey(15), isFalse); // 第 15 行属下一块
    });

    test('延长记号（fermata）：第 0 行第 10/20 列', () {
      final row0 = score.blocks[0].rows[0];
      final marks =
          row0.cells.values.where((c) => (c.fermata ?? 0) > 0).toList();
      expect(marks.map((c) => c.col).toList()..sort(), [10, 20]);
      expect(marks.first.kind, JianpuCellKind.mark);
    });

    test('音符行：16 个音符 + 低八度点派生正确', () {
      final note = score.blocks[0].rows[1];
      expect(note.kind, JianpuRowKind.note);
      final degrees = note.cols.map((c) => note.cells[c]!.degree).toList();
      expect(degrees.join(), '1176512333321432');
      // 第 4/5/6 列的 7/6/5 下一记号行为 MDN → 低八度
      expect(note.cells[4]!.octave, -1);
      expect(note.cells[5]!.octave, -1);
      expect(note.cells[6]!.octave, -1);
      expect(note.cells[1]!.octave, isNull); // 弱起 1 无八度点
    });

    test('**同步不变式**：歌词音节列 == 音符列（列 = 拍点）', () {
      final note = score.blocks[0].rows[1];
      final noteCols = note.cols
          .where((c) => note.cells[c]!.kind == JianpuCellKind.note)
          .toList();
      final lyric = score.blocks[0].rows.firstWhere((r) => r.stanzaNo == 1);
      final sylCols = lyric.cols
          .where((c) => lyric.cells[c]!.kind == JianpuCellKind.text)
          .toList();
      expect(lyric.cells[0]!.kind, JianpuCellKind.stanza);
      expect(lyric.cells[0]!.displayText, '(1)');
      // 末尾标点（！）可超出最后一个音符 → 取前 N 个音节逐列对应
      expect(sylCols.take(noteCols.length).toList(), noteCols);
      expect(lyric.cells[sylCols.first]!.displayText, '普');
      expect(sylCols.length >= noteCols.length, isTrue);
    });

    test('单声部（第一声部）：每块仅 1 组音符行 + 歌词行；小节线跨 3 行', () {
      final db = sqlite3.open(dbFile!.path);
      final all = loadScore(db, '9');
      final sv = loadScore(db, '9', firstVoiceOnly: true);
      db.dispose();

      // 全声部：每块 4 个音符行（S,A,T,B 四部合唱谱）
      expect(
          all.blocks[0].rows.where((r) => r.kind == JianpuRowKind.note).length,
          4);
      // 单声部：每块 = 记号上+音符+记号下 + 3 行歌词
      final b0 = sv.blocks[0];
      expect(b0.rows.map((r) => r.kind).toList(), [
        JianpuRowKind.markUp,
        JianpuRowKind.note,
        JianpuRowKind.markDown,
        JianpuRowKind.lyric,
        JianpuRowKind.lyric,
        JianpuRowKind.lyric,
      ]);
      for (final b in sv.blocks) {
        expect(b.rows.where((r) => r.kind == JianpuRowKind.note).length, 1);
      }
      // 小节线跨行随声部过滤缩短为 3（全声部为 6）
      expect(all.blocks[0].bars.every((b) => b.span == 6), isTrue);
      expect(b0.bars.isNotEmpty, isTrue);
      expect(b0.bars.every((b) => b.span == 3), isTrue);
      // 第一声部旋律与全声部的第一音符行一致（红框 = 第一行简谱）
      expect(
          b0.rows.firstWhere((r) => r.kind == JianpuRowKind.note).cells.values
              .where((c) => c.kind == JianpuCellKind.note)
              .map((c) => c.degree)
              .toList(),
          all.blocks[0].rows
              .firstWhere((r) => r.kind == JianpuRowKind.note)
              .cells
              .values
              .where((c) => c.kind == JianpuCellKind.note)
              .map((c) => c.degree)
              .toList());
    });
  }, skip: dbFile == null ? '缺 data/tjc_hymn.db' : null);

  group('实库数据：副歌 / 块内叠句的按节显示（2026-10-12 修复「副歌块没词」）', () {
    /// 逐节渲染（与实机同参数：单声部 + 一页一节）
    Future<void> pump(
        WidgetTester tester, JianpuScore score, int? stanza) async {
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'EchoSans'),
        home: Scaffold(
          body: JianpuGridView(
            score: score,
            constraints: const BoxConstraints(maxWidth: 900, maxHeight: 1800),
            stanza: stanza,
          ),
        ),
      ));
    }

    test('第 283 首《为主收庄稼》：节数 3、副歌两块各 1 行词', () {
      final db = sqlite3.open(dbFile!.path);
      final score = loadScore(db, '283', firstVoiceOnly: true);
      db.dispose();
      expect(score.stanzaCount, 3);
      expect(score.blocks.length, 4);
      expect(score.blocks.map((b) => b.lyricCount).toList(), [3, 3, 1, 1]);
      expect(score.blocks[0].sharesLyricsAcrossStanzas(3), isFalse);
      expect(score.blocks[1].sharesLyricsAcrossStanzas(3), isFalse);
      expect(score.blocks[2].sharesLyricsAcrossStanzas(3), isTrue);
      expect(score.blocks[3].sharesLyricsAcrossStanzas(3), isTrue);
    });

    testWidgets('第 283 首：副歌歌词在每一节都显示（第 3 节必须不空）',
        (tester) async {
      final db = sqlite3.open(dbFile!.path);
      final score = loadScore(db, '283', firstVoiceOnly: true);
      db.dispose();

      // 第 1 节：正歌「举」+ 副歌两句（「谨」「伸」）
      await pump(tester, score, 1);
      expect(find.text('举'), findsOneWidget);
      expect(find.text('谨'), findsOneWidget);
      expect(find.text('伸'), findsOneWidget);
      expect(find.text('欣'), findsNothing);
      // 2026-10-25 用户要求：曲谱改「一页一节」后**逐节不显示节号 `(k)`**
      expect(find.text('(1)'), findsNothing);

      // 第 3 节（用户截图那一页）：正歌「自…欣」+ 副歌两句仍在
      await pump(tester, score, 3);
      expect(find.text('欣'), findsOneWidget);
      expect(find.text('谨'), findsOneWidget, reason: '副歌「谨遵主命…」');
      expect(find.text('伸'), findsOneWidget, reason: '副歌「伸出鎌刀…」');
      expect(find.text('举'), findsNothing);
      expect(find.text('欠'), findsNothing);
      expect(find.text('(3)'), findsNothing);
    });

    testWidgets('第 18 首：块内叠句一律抛弃（节数 3，不虚增为 6）', (tester) async {
      final db = sqlite3.open(dbFile!.path);
      final score = loadScore(db, '18', firstVoiceOnly: true);
      db.dispose();
      expect(score.stanzaCount, 3, reason: '块 2 有 6 行 = 3 节 + 3 行叠句');
      expect(score.blocks[1].lyricCount, 6);

      // 第 1 节：只显示第 1 行正歌；叠句「安宅要再来」抛弃 →「安」仅 1 次
      await pump(tester, score, 1);
      expect(find.text('安'), findsOneWidget);
      expect(find.text('叹'), findsNothing);

      // 第 2 节：只显示第 2 行正歌；叠句「叹息和忧苦」抛弃 →「叹」仅 1 次
      await pump(tester, score, 2);
      expect(find.text('叹'), findsOneWidget);
      expect(find.text('安'), findsNothing);
    });

    testWidgets('第 242 首：块内叠句（四声部合唱歌词）不显示', (tester) async {
      final db = sqlite3.open(dbFile!.path);
      final score = loadScore(db, '242', firstVoiceOnly: true);
      db.dispose();
      expect(score.stanzaCount, 3);
      expect(score.blocks[0].lyricCount, 4, reason: '3 节 + 1 行叠句');

      await pump(tester, score, 1);
      expect(find.text('贵'), findsOneWidget, reason: '第 1 节正歌「有贵客今在门外」');
      expect(find.text('救'), findsNothing, reason: '叠句「请救主进来…」已抛弃');
      expect(find.text('进'), findsNothing, reason: '叠句「请救主进来…」已抛弃');
    });

    testWidgets('第 460 首：源数据只有一节 → 不分页、歌词全部显示', (tester) async {
      final db = sqlite3.open(dbFile!.path);
      final score = loadScore(db, '460', firstVoiceOnly: true);
      db.dispose();
      // 无节号 ⇒ 单节（该首谱面 4 块，歌词按乐句分散在多块）
      expect(score.stanzaCount, 1);
      expect(score.blocks.map((b) => b.lyricCount).toList(), [2, 2, 2, 1]);

      await pump(tester, score, null);
      expect(find.text('福'), findsOneWidget, reason: '首块首句');
      expect(find.text('仰'), findsOneWidget, reason: '第 2 块');
      expect(find.text('并'), findsOneWidget, reason: '第 3 块');
      expect(find.text('阿'), findsOneWidget, reason: '末块「…阿们。」');
    });

    testWidgets('第 111 首：首块节号全是 (1)，按位置归节且不显示错节号',
        (tester) async {
      final db = sqlite3.open(dbFile!.path);
      final score = loadScore(db, '111', firstVoiceOnly: true);
      db.dispose();
      expect(score.stanzaCount, 3);

      // 第 2 节：首块第 2 行必须显示（修订前按节号过滤 → 该行整行丢失）
      await pump(tester, score, 2);
      expect(find.text('深'), findsOneWidget, reason: '首块第 2 行「…深入黑暗的迷途」');
      expect(find.text('(1)'), findsNothing, reason: '节号与本节不符 → 不显示');
      expect(find.text('(2)'), findsNothing, reason: '源数据无 (2) 节号');
      // 副歌（各节共用）仍在
      expect(find.text('魔'), findsOneWidget);
    });

    testWidgets('第 103 首：副歌块 2 行词 < 节数 3 → 每节都显示',
        (tester) async {
      final db = sqlite3.open(dbFile!.path);
      final score = loadScore(db, '103', firstVoiceOnly: true);
      db.dispose();
      expect(score.stanzaCount, 3);
      expect(score.blocks.map((b) => b.lyricCount).toList(), [3, 3, 2, 2]);

      await pump(tester, score, 3);
      expect(find.text('耽'), findsOneWidget, reason: '第 3 节正歌');
      expect(find.text('倾'), findsNWidgets(2), reason: '副歌两句都在');
    });
  }, skip: dbFile == null ? '缺 data/tjc_hymn.db' : null);

  group('谱面数据源已切换（旧 PDF 管线表已删除）', () {
    test('hymn_score* / hymn_codepoint_map 不存在；jianpu_* 存在', () {
      final db = sqlite3.open(dbFile!.path);
      final names = db
          .select("SELECT name FROM sqlite_master WHERE type='table'")
          .map((r) => r['name'] as String)
          .toSet();
      db.dispose();
      for (final t in [
        'hymn_score',
        'hymn_score_line',
        'hymn_score_lyric',
        'hymn_score_char',
        'hymn_codepoint_map',
      ]) {
        expect(names.contains(t), isFalse, reason: '$t 应已删除');
      }
      for (final t in ['jianpu_score', 'jianpu_row', 'jianpu_cell']) {
        expect(names.contains(t), isTrue, reason: '$t 应存在');
      }
    });

    test('谱面与库内诗歌编号一一对应（474 首，无「库外」）', () {
      final db = sqlite3.open(dbFile!.path);
      final orphans = db
          .select('SELECT hymn_number FROM jianpu_score WHERE hymn_number NOT IN '
              '(SELECT hymn_number FROM tjc_hymn)')
          .map((r) => r['hymn_number'] as String)
          .toList();
      final cnt = db.select('SELECT COUNT(*) AS n FROM jianpu_score')
          .first['n'] as int;
      final noScore = db.select(
          'SELECT hymn_number FROM tjc_hymn WHERE hymn_number NOT IN '
          '(SELECT hymn_number FROM jianpu_score)');
      db.dispose();
      // APK 有 474 份 CSV；本库 474 首（第 349 首 2026-10-11 已回到 tjc_hymn，
      // 曲名「救主正在等待」）→ 谱面与库内编号一一对应、无「库外」缺口
      expect(cnt, 474);
      expect(orphans, isEmpty);
      expect(noScore.length, 0);
    });
  }, skip: dbFile == null ? '缺 data/tjc_hymn.db' : null);

  group('渲染：JianpuGridView（列 = 拍点 → 同列必然同一 x）', () {
    testWidgets('第 9 首：弱起音符与首个歌词音节落在同一列（x 相同）',
        (tester) async {
      final db = sqlite3.open(dbFile!.path);
      final score = loadScore(db, '9');
      db.dispose();

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: JianpuGridView(
            score: score,
            constraints: const BoxConstraints(maxWidth: 900, maxHeight: 700),
          ),
        ),
      ));
      // 说明（2026-12-06）：高度收紧到 700 后「条件折行」不会启用
      // （折行只会把总高翻倍、字号反被压小）→ 本用例校验的是**单段版式**的
      // 「同列同 x」不变量；折行版式的判据见下面两个用例。

      // 渲染成功 + 内容齐全
      expect(find.text('普'), findsOneWidget);
      expect(find.text('(1)'), findsOneWidget);
      expect(find.byType(Text).evaluate().length, greaterThan(200));

      // 「同列 → 同一 x」：弱起音符（第 1 列，最左的音符，印刷字形码位 0x4e52）
      // 与歌词「普」（第 1 列）
      final ones = find.text(String.fromCharCode(0x4e52));
      expect(ones.evaluate().isNotEmpty, isTrue);
      var leftmost = double.infinity;
      for (var i = 0; i < ones.evaluate().length; i++) {
        final dx = tester.getCenter(ones.at(i)).dx;
        if (dx < leftmost) leftmost = dx;
      }
      final pu = tester.getCenter(find.text('普')).dx;
      expect((leftmost - pu).abs() < 0.6, isTrue,
          reason: '弱起音符 x=$leftmost 与歌词「普」x=$pu 应同列');

      // 小节线由自绘容器绘制：块内 8 条（2 组 × 4 列）
      expect(score.blocks.first.bars.length, 8);
    });

    test('折行切片：按整小节对齐 + 尾巴均衡（避免 15+5 这类极短尾）', () {
      final db = sqlite3.open(dbFile!.path);
      final score = loadScore(db, '9');
      db.dispose();
      final block = score.blocks.first;
      final segs = JianpuGridView.barAlignedSegments(block, 20);
      expect(segs.length, greaterThan(1));
      expect(segs.first.$1, 0);
      expect(segs.last.$2, block.colCount);
      for (var i = 1; i < segs.length; i++) {
        expect(segs[i].$1, segs[i - 1].$2, reason: '各段必须首尾衔接');
      }
      for (final s in segs) {
        expect(s.$2 - s.$1, lessThanOrEqualTo(20), reason: '每段不超过 20 列');
      }
      // 均衡（用户 2026-12-06「折行观感」）：每段至少 45% × 20 = 9 列
      for (final s in segs) {
        expect(s.$2 - s.$1, greaterThanOrEqualTo(9),
            reason: '段长 ${s.$2 - s.$1} 过短（尾巴未均衡）');
      }
    });

    test('桌面条件折行：只在字号变大时启用，否则保持整行', () {
      final db = sqlite3.open(dbFile!.path);
      final score = loadScore(db, '9');
      db.dispose();
      double rowEm(JianpuRowKind k, int gap) => switch (k) {
            JianpuRowKind.note => 1.34 * JianpuGridView.noteFontEmFor,
            JianpuRowKind.markUp => 0.50 * JianpuGridView.noteFontEmFor,
            JianpuRowKind.markDown => 0.58 * JianpuGridView.noteFontEmFor,
            JianpuRowKind.lyric => JianpuGridView.lyricFontEmFor * 1.7,
            JianpuRowKind.blank => 0.30,
          };
      final cols = score.blocks.first.colCount;
      final baseline = 880 / cols;
      // 高度充裕 → 折行把槽宽从 ≈35.2 提到 43+（字号 +24%）→ 采用
      final (slot, per) =
          JianpuGridView.fitByFontSize(score, 880, 1780, const [1, 1], rowEm);
      expect(slot, greaterThan(baseline), reason: '折行必须让槽宽（字号）变大');
      expect(per, lessThan(cols), reason: '每行列数必须少于整块列数');
      // 高度紧张 → 折行只会把字压小 → 返回 (0,0) 保持整行版式
      final (slot2, per2) =
          JianpuGridView.fitByFontSize(score, 880, 680, const [1, 1], rowEm);
      expect(slot2, 0);
      expect(per2, 0);
    });

    testWidgets('按节显示：只保留该节歌词行（谱行不随节变化）', (tester) async {
      final db = sqlite3.open(dbFile!.path);
      final score = loadScore(db, '9');
      db.dispose();
      expect(score.stanzaCount, 3);

      Future<void> pump(int? stanza) async {
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(useMaterial3: true, fontFamily: 'EchoSans'),
          home: Scaffold(
            body: JianpuGridView(
              score: score,
              constraints:
                  const BoxConstraints(maxWidth: 900, maxHeight: 1800),
              stanza: stanza,
            ),
          ),
        ));
      }

      // 整页：三节歌词行都在（每块各 1 行/节）；节号标签只在第 1 块给出（同印刷本）
      for (final s in [1, 2, 3]) {
        final n = score.blocks
            .expand((b) => b.rows)
            .where((r) => r.kind == JianpuRowKind.lyric && r.stanzaNo == s)
            .length;
        expect(n, score.blocks.length, reason: '每块各有第 $s 节歌词行');
      }
      int labels(int s) => score.blocks
          .expand((b) => b.rows)
          .where((r) =>
              r.kind == JianpuRowKind.lyric &&
              r.stanzaNo == s &&
              r.cells[0]?.kind == JianpuCellKind.stanza)
          .length;

      await pump(null);
      for (final s in [1, 2, 3]) {
        expect(find.text('($s)'), findsNWidgets(labels(s)));
      }
      final allText = find.byType(Text).evaluate().length;

      // 第 2 节：只剩第 2 节歌词行（其余节的音节与标签都不在树上）
      await pump(2);
      // 2026-10-25 用户要求：**逐节显示时不显示任何节号**（整页形态仍显示，见上）
      expect(find.text('(1)'), findsNothing);
      expect(find.text('(2)'), findsNothing);
      expect(find.text('(3)'), findsNothing);
      // 谱行不随节变化（音符字形仍在），但总文本量变少
      expect(find.text(String.fromCharCode(0x4e52)).evaluate().isNotEmpty, isTrue);
      expect(find.byType(Text).evaluate().length, lessThan(allText));
    });
  });

  group('自动翻页与字号上限（歌词模式按节翻页）', () {
    test('4 分钟 4 节 → 每分钟切一节', () {
      const total = 240.0;
      expect(
          autoPageIndexFor(
              position: Duration.zero, totalSeconds: total, pageCount: 4),
          0);
      expect(
          autoPageIndexFor(
              position: const Duration(seconds: 61),
              totalSeconds: total,
              pageCount: 4),
          1);
      expect(
          autoPageIndexFor(
              position: const Duration(seconds: 181),
              totalSeconds: total,
              pageCount: 4),
          3);
    });

    test('进度超出总时长 → 钳在最后一页', () {
      expect(
          autoPageIndexFor(
              position: const Duration(seconds: 999),
              totalSeconds: 100,
              pageCount: 3),
          2);
    });

    test('单节 / 无时长 → 恒第 0 页（不翻页）', () {
      expect(
          autoPageIndexFor(
              position: const Duration(seconds: 50),
              totalSeconds: 0,
              pageCount: 3),
          0);
      expect(
          autoPageIndexFor(
              position: const Duration(seconds: 50),
              totalSeconds: 100,
              pageCount: 1),
          0);
    });

    test('前奏校正：先扣前奏再等分（第一节不再提前翻页）', () {
      // 总 120 s、4 节、前奏 10 s → 每节真实时长 (120-10)/4 = 27.5 s
      const total = 120.0;
      const intro = 10.0;
      int page(int sec) => autoPageIndexFor(
            position: Duration(seconds: sec),
            totalSeconds: total,
            pageCount: 4,
            introSeconds: intro,
          );
      expect(page(0), 0); // 前奏中
      expect(page(9), 0);
      expect(page(10), 0); // 刚开唱仍在第 1 节
      expect(page(30), 0); // 旧算法这里已经翻到第 2 节（提前翻页）
      expect(page(37), 0);
      expect(page(38), 1); // 10 + 27.5 = 37.5 → 第 2 节
      expect(page(65), 2); // 10 + 55 = 65
      expect(page(93), 3); // 10 + 82.5 = 92.5
      expect(page(119), 3); // 末节不越界
      // 旧算法（不扣前奏）对照：30 s → 第 2 节
      expect(
          autoPageIndexFor(
              position: const Duration(seconds: 30),
              totalSeconds: total,
              pageCount: 4),
          1);
    });

    test('翻页时刻表优先：按「第 k 节唱完」的时刻翻页', () {
      const total = 119.2; // 第 11 首
      const marks = [36.1, 61.4, 88.7];
      int page(int ms) => autoPageIndexFor(
            position: Duration(milliseconds: ms),
            totalSeconds: total,
            pageCount: 4,
            introSeconds: 10.5,
            pageMarks: marks,
          );
      expect(page(10000), 0); // 前奏里
      expect(page(36099), 0); // 差 1 ms 还没到第 1 个时刻
      expect(page(36100), 1);
      expect(page(61400), 2);
      expect(page(88700), 3);
      expect(page(119000), 3); // 末页不越界
      // 同一位置走「扣前奏等分」：36 s 还在第 1 页（等分点 37.7 s 更晚）
      expect(
          autoPageIndexFor(
              position: const Duration(seconds: 36),
              totalSeconds: total,
              pageCount: 4,
              introSeconds: 10.5),
          0);
    });

    test('时刻表非法（长度不符 / 非递增）→ 忽略时刻表，退回扣前奏等分', () {
      const total = 120.0;
      int fallback(int sec) => autoPageIndexFor(
            position: Duration(seconds: sec),
            totalSeconds: total,
            pageCount: 4,
            introSeconds: 10,
          );
      // 长度应为 3，给了 2 个
      expect(
          autoPageIndexFor(
              position: const Duration(seconds: 60),
              totalSeconds: total,
              pageCount: 4,
              introSeconds: 10,
              pageMarks: const [20.0, 40.0]),
          fallback(60));
      // 非递增
      expect(
          autoPageIndexFor(
              position: const Duration(seconds: 60),
              totalSeconds: total,
              pageCount: 4,
              introSeconds: 10,
              pageMarks: const [40.0, 20.0, 60.0]),
          fallback(60));
    });

    test('audio_marks 解析：Hymn.marksOf 取翻页时刻表', () {
      final hymn = Hymn.fromDbRow({
        'id': 11,
        'hymn_number': '11',
        'title': '在主內頂快樂',
        'audio_versions': '{"人聲版":"Hymn_Downloads/011/11_人聲版.mp3"}',
        'audio_marks': '{"人聲版":[36.1, 61.4, 88.7]}',
      });
      expect(hymn.marksOf('人聲版'), [36.1, 61.4, 88.7]);
      expect(hymn.marksOf('鋼琴版'), isNull);
      final old = Hymn.fromDbRow({'id': 1, 'hymn_number': '1', 'title': '舊庫'});
      expect(old.audioMarks, isEmpty);
      expect(old.marksOf('人聲版'), isNull);
      // 脏数据（非数组 / 含非数字）→ 安全忽略
      final bad = Hymn.fromDbRow({
        'id': 2,
        'hymn_number': '2',
        'title': 'x',
        'audio_marks': '{"人聲版":"oops","四部合唱版":[1,"a",2]}',
      });
      expect(bad.marksOf('人聲版'), isNull);
      expect(bad.marksOf('四部合唱版'), [1.0, 2.0]);
    });

    test('audio_marks 新形态（含 conf）：低置信度时刻表自动作废', () {
      // conf 0.83 ≥ 门槛 → 正常使用
      final ok = Hymn.fromDbRow({
        'id': 11,
        'hymn_number': '11',
        'title': '在主內頂快樂',
        'audio_marks': '{"人聲版":{"marks":[36.1,61.4,88.7],"conf":0.83}}',
      });
      expect(ok.marksOf('人聲版'), [36.1, 61.4, 88.7]);
      expect(ok.marksConfOf('人聲版'), 0.83);
      // conf 0.2 < 门槛 → 视为不可用（App 退回「扣前奏等分」）
      final weak = Hymn.fromDbRow({
        'id': 457,
        'hymn_number': '457',
        'title': 'x',
        'audio_marks': '{"人聲版":{"marks":[85.7,163.0],"conf":0.2}}',
      });
      expect(weak.marksOf('人聲版'), isNull);
      expect(weak.marksConfOf('人聲版'), 0.2);
      // 旧形态（数组）→ conf 默认 1.0，仍然可用
      final legacy = Hymn.fromDbRow({
        'id': 9,
        'hymn_number': '9',
        'title': 'y',
        'audio_marks': '{"人聲版":[33.7,67.8]}',
      });
      expect(legacy.marksOf('人聲版'), [33.7, 67.8]);
      expect(legacy.marksConfOf('人聲版'), 1.0);
    });

    test('前奏缺省 / 非法 → 与旧的等分算法完全一致', () {
      const total = 240.0;
      expect(
          autoPageIndexFor(
              position: const Duration(seconds: 61),
              totalSeconds: total,
              pageCount: 4,
              introSeconds: 0),
          1);
      expect(
          autoPageIndexFor(
              position: const Duration(seconds: 61),
              totalSeconds: total,
              pageCount: 4,
              introSeconds: -5),
          1);
      // 前奏 ≥ 总时长（脏数据）→ 当没有前奏
      expect(
          autoPageIndexFor(
              position: const Duration(seconds: 61),
              totalSeconds: total,
              pageCount: 4,
              introSeconds: 999),
          1);
    });

    test('audio_intros 解析：Hymn.introOf 取前奏秒数', () {
      final hymn = Hymn.fromDbRow({
        'id': 11,
        'hymn_number': '11',
        'title': '在主內頂快樂',
        'audio_versions': '{"人聲版":"Hymn_Downloads/011/11_人聲版.mp3"}',
        'audio_durations': '{"人聲版":119.203}',
        'audio_intros': '{"人聲版":10.5}',
      });
      expect(hymn.introOf('人聲版'), 10.5);
      expect(hymn.introOf('鋼琴版'), isNull);
      // 旧库（无该列 / 空串）→ 空表，introOf 返回 null（自动翻页退化为等分）
      final old = Hymn.fromDbRow({'id': 1, 'hymn_number': '1', 'title': '舊庫'});
      expect(old.audioIntros, isEmpty);
      expect(old.introOf('人聲版'), isNull);
    });

    test('字号上限：高度按行数换算 / 宽度保证不换行', () {
      expect(lyricMaxFontByHeight(400, 4), 50);
      expect(lyricMaxFontByHeight(400, 0), 40);
      expect(lyricMaxFontByWidth(800, 40), closeTo(38.8, 0.01));
      expect(lyricMaxFontByWidth(800, 0), 40);
    });
  });
}
