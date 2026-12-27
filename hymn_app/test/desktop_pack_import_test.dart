import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:echo_hymn/platform/desktop_pack_import.dart';

/// Windows 数据导入 / 素材自检的**纯函数**用例（2026-12-11）
///
/// 只测不碰文件系统的部分：包内路径规则、类别判定、体积文案、分类报告聚合，
/// 以及与 Android 对齐的「完整版应有」常量。
void main() {
  group('desktopPackEntryAllowed（包内路径规则）', () {
    test('接受 Hymn_Downloads/<目录>/<编号>_<类型>.<ext>', () {
      expect(desktopPackEntryAllowed('Hymn_Downloads/簡譜/1_简谱.png'), isTrue);
      expect(
          desktopPackEntryAllowed('Hymn_Downloads/钢琴/274_b_鋼琴版.m4a'), isTrue);
      expect(
          desktopPackEntryAllowed('Hymn_Downloads/人聲/8_四部合唱-1部版.MP3'),
          isTrue);
      // Windows 分隔符 / `./` 前缀都归一化
      expect(desktopPackEntryAllowed(r'Hymn_Downloads\简谱\1_五线谱.png'), isTrue);
      expect(desktopPackEntryAllowed('./Hymn_Downloads/简谱/1_简谱.png'), isTrue);
    });

    test('拒绝清单、越界路径、盘符、其它目录、非法扩展名', () {
      expect(desktopPackEntryAllowed('ECHOHYMN-MANIFEST.json'), isFalse);
      expect(desktopPackEntryAllowed('Hymn_Downloads/../evil.png'), isFalse);
      expect(desktopPackEntryAllowed('/Hymn_Downloads/简谱/1_简谱.png'), isFalse);
      expect(
          desktopPackEntryAllowed(r'C:\Hymn_Downloads\简谱\1_简谱.png'), isFalse);
      expect(desktopPackEntryAllowed('data/Hymn_Downloads/简谱/1_简谱.png'),
          isFalse);
      expect(desktopPackEntryAllowed('Hymn_Downloads/简谱/1_简谱.txt'), isFalse);
      // 必须落在子目录里（不能直接在 Hymn_Downloads 根上）
      expect(desktopPackEntryAllowed('Hymn_Downloads/1_简谱.png'), isFalse);
      // 文件名必须以「编号_」开头
      expect(desktopPackEntryAllowed('Hymn_Downloads/简谱/简谱_1.png'), isFalse);
      expect(desktopPackEntryAllowed(''), isFalse);
    });

    test('字节保真视图（normalizeSeparators: false）不把本地代码页尾字节当分隔符', () {
      // `tar -tf` 输出 GBK 字节时，中文末字尾字节可能是 0x5C（`\`）——
      // 真实包 `025_25神言純潔真誠/25_简谱.png` 曾因此被切成空路径段而整包误拒。
      const gbkLike = 'Hymn_Downloads/025_25\u00cb\u00c3\u00d5\u00e6\u00d5\\'
          '/25_\u00bc\u00f2.png';
      expect(desktopPackEntryAllowed(gbkLike, normalizeSeparators: false),
          isTrue);
      // 默认（把 `\` 当分隔符）在这条上会切出空路径段 → 正是当初「整包误拒」的原因
      expect(desktopPackEntryAllowed(gbkLike), isFalse);
      // 真正的越界仍被拒
      expect(
          desktopPackEntryAllowed(r'Hymn_Downloads/..\evil.png',
              normalizeSeparators: false),
          isFalse);
    });
  });

  group('desktopPackCategoryOf（类别判定，与 Android categoryOf 同口径）', () {
    test('扫描图 / 钢琴 / 人声（含合唱分部版）', () {
      expect(desktopPackCategoryOf('Hymn_Downloads/簡譜/1_简谱.png'), 'scores');
      expect(desktopPackCategoryOf('Hymn_Downloads/五線譜/1_五线谱.png'), 'scores');
      expect(desktopPackCategoryOf('Hymn_Downloads/鋼琴/1_鋼琴版.m4a'), 'piano');
      expect(desktopPackCategoryOf('Hymn_Downloads/人聲/1_人聲版.m4a'), 'vocal');
      expect(desktopPackCategoryOf('Hymn_Downloads/合唱/8_四部合唱-1部版.m4a'),
          'vocal');
      expect(desktopPackCategoryOf(r'Hymn_Downloads\人聲\3_四部合唱版.mp3'),
          'vocal');
    });

    test('不认识的返回 null', () {
      expect(desktopPackCategoryOf('Hymn_Downloads/简谱/1_封面.png'), isNull);
      expect(desktopPackCategoryOf('Hymn_Downloads/鋼琴/1_伴奏.m4a'), isNull);
      expect(desktopPackCategoryOf('Hymn_Downloads/简谱/readme.txt'), isNull);
      expect(desktopPackCategoryOf(''), isNull);
    });
  });

  group('formatPackSize', () {
    test('B / KB / MB / GB', () {
      expect(formatPackSize(0), '0 B');
      expect(formatPackSize(1536), '1.5 KB');
      expect(formatPackSize(487 * 1024 * 1024 + 512 * 1024), '487.5 MB');
      expect(formatPackSize(3 * 1024 * 1024 * 1024), '3.00 GB');
    });
  });

  group('buildPackVerifyReport（存在性 + 字节数 → 分类报告）', () {
    final sep = Platform.pathSeparator;
    final userRoot = '${Directory.systemTemp.path}${sep}user${sep}data';
    final installRoot = '${Directory.systemTemp.path}${sep}install${sep}data';

    /// 清单路径（`/` 分隔）→ 绝对路径
    String abs(String root, String rel) =>
        '$root$sep${rel.replaceAll('/', sep)}';

    test('缺失 / 大小不符 / 正常 分别计数，并按类型归集', () {
      final entries = <DesktopPackEntry>[
        const DesktopPackEntry(path: 'Hymn_Downloads/A/1_简谱.png', kind: 'scores', bytes: 100),
        const DesktopPackEntry(path: 'Hymn_Downloads/A/1_五线谱.png', kind: 'scores', bytes: 200),
        const DesktopPackEntry(path: 'Hymn_Downloads/B/2_鋼琴版.m4a', kind: 'piano', bytes: 300),
        // 清单没记字节数（老口径清单）→ 只核存在性
        const DesktopPackEntry(path: 'Hymn_Downloads/C/3_人聲版.m4a', kind: 'vocal'),
        // 2026-12-27：和弦谱（第 4 类）—— 设备上没有 → 应归到 chords 的「缺失」
        const DesktopPackEntry(path: 'Hymn_Downloads/A/1_和弦.png', kind: 'chords', bytes: 90),
      ];
      // 实际存在：1_简谱.png（大小对） / 2_鋼琴版.m4a（大小不符） / 3_人聲版.m4a
      final present = <String, int>{
        abs(userRoot, 'Hymn_Downloads/A/1_简谱.png'): 100,
        abs(userRoot, 'Hymn_Downloads/B/2_鋼琴版.m4a'): 999,
        abs(userRoot, 'Hymn_Downloads/C/3_人聲版.m4a'): 12345,
      };

      final report = buildPackVerifyReport(
        entries: entries,
        presentByCat: const {'scores': 1, 'piano': 0, 'vocal': 1, 'chords': 0},
        roots: [userRoot, installRoot],
        exists: present.containsKey,
        sizeOf: (p) => present[p] ?? -1,
      );

      expect(report.checked, 5);
      expect(report.ok, 2);
      expect(report.missing, 2);
      expect(report.corrupt, 1);

      final byKind = {for (final c in report.categories) c.kind: c};
      expect(byKind['scores']!.missing, 1);
      expect(byKind['scores']!.corrupt, 0);
      expect(byKind['piano']!.corrupt, 1);
      expect(byKind['piano']!.missing, 0);
      expect(byKind['vocal']!.missing, 0);
      expect(byKind['vocal']!.corrupt, 0);
      // 2026-12-27：和弦谱自检（第 4 类）
      expect(byKind['chords']!.missing, 1);
      expect(byKind['chords']!.corrupt, 0);
      // 分类口径与 Android 一致（948 / 474 / 769 / 472）
      expect(byKind['scores']!.expected, 948);
      expect(byKind['piano']!.expected, 474);
      expect(byKind['vocal']!.expected, 769);
      expect(byKind['chords']!.expected, 472);

      expect(report.details, contains('缺失：Hymn_Downloads/A/1_五线谱.png'));
      expect(report.details, contains('大小不符：Hymn_Downloads/B/2_鋼琴版.m4a'));
      expect(report.details, contains('缺失：Hymn_Downloads/A/1_和弦.png'));
    });

    test('用户目录没有、安装目录有 → 兜底命中（老用户零变化）', () {
      final entries = <DesktopPackEntry>[
        const DesktopPackEntry(path: 'Hymn_Downloads/A/1_简谱.png', kind: 'scores', bytes: 100),
      ];
      final present = <String, int>{
        abs(installRoot, 'Hymn_Downloads/A/1_简谱.png'): 100,
      };
      final report = buildPackVerifyReport(
        entries: entries,
        presentByCat: const {'scores': 1},
        roots: [userRoot, installRoot],
        exists: present.containsKey,
        sizeOf: (p) => present[p] ?? -1,
      );
      expect(report.ok, 1);
      expect(report.missing, 0);
      expect(report.corrupt, 0);
    });

    test('没有任何导入记录 → checked 0（界面提示「暂无导入记录」）', () {
      final report = buildPackVerifyReport(
        entries: const [],
        presentByCat: const {},
        roots: [userRoot],
        exists: (_) => false,
        sizeOf: (_) => -1,
      );
      expect(report.checked, 0);
      expect(report.healthy, isFalse);
      expect(report.categories.length, 4);
      expect(report.categories.every((c) => c.notImported), isTrue);
    });
  });

  test('kDesktopPackExpectedCounts 与 Android CATEGORY_META 同口径', () {
    expect(kDesktopPackExpectedCounts['scores'], 948);
    expect(kDesktopPackExpectedCounts['piano'], 474);
    expect(kDesktopPackExpectedCounts['vocal'], 769);
    // 2026-12-27：补 chords（Windows 自检此前漏了和弦谱）
    expect(kDesktopPackExpectedCounts['chords'], 472);
  });

  test('tallyPresentByKind：同文件属两个包 → 两类别各算一次；跨根不重复', () {
    final keys = <String>{
      'scores|hymn_downloads/a/1_简谱.png',
      'scores|hymn_downloads/a/1_五线谱.png',
      'piano|hymn_downloads/b/249_人聲版.m4a',
      // 互补音源：同一文件同时属于钢琴包与人声包 → 两个类别各算一次
      'vocal|hymn_downloads/b/249_人聲版.m4a',
      'vocal|hymn_downloads/c/3_四部合唱版.m4a',
    };
    final tally = tallyPresentByKind(keys);
    expect(tally['scores'], 2);
    expect(tally['piano'], 1);
    expect(tally['vocal'], 2);
    expect(tallyPresentByKind(const <String>[]), isEmpty);
  });

  group('缺口互补的类别归属（2026-12-12 用户实机截图反馈）', () {
    final sep = Platform.pathSeparator;
    final root = '${Directory.systemTemp.path}${sep}attr${sep}data';
    String absPath(String rel) => '$root$sep${rel.replaceAll('/', sep)}';

    test('钢琴包的 249_人聲版 / 人声包的 9 首鋼琴版 都在 → 不报缺失', () {
      final entries = <DesktopPackEntry>[
        const DesktopPackEntry(
            path: 'Hymn_Downloads/p/249_人聲版.m4a', kind: 'piano', bytes: 10),
        for (var i = 0; i < 9; i++)
          DesktopPackEntry(
              path: 'Hymn_Downloads/v/${i}_鋼琴版.m4a', kind: 'vocal', bytes: 10),
      ];
      final present = <String, int>{
        for (final e in entries) absPath(e.path): 10,
      };
      final counted = <String>{
        for (final e in entries) '${e.kind}|${e.path.toLowerCase()}',
      };
      final report = buildPackVerifyReport(
        entries: entries,
        presentByCat: tallyPresentByKind(counted),
        roots: [root],
        exists: present.containsKey,
        sizeOf: (p) => present[p] ?? -1,
      );
      // 关键结论：文件全在时**不允许**再报「钢琴缺 1 / 人声缺 9」
      expect(report.checked, 10);
      expect(report.missing, 0);
      expect(report.corrupt, 0);
      final byKind = {for (final c in report.categories) c.kind: c};
      expect(byKind['piano']!.present, 1); // 249_人聲版 归钢琴
      expect(byKind['vocal']!.present, 9); // 9 首鋼琴版 归人声
      expect(byKind['piano']!.missing, 0);
      expect(byKind['vocal']!.missing, 0);
    });

    test('互补音源缺失 → 两个类别各记缺失，但 checked 只算一次', () {
      final entries = <DesktopPackEntry>[
        const DesktopPackEntry(
            path: 'Hymn_Downloads/p/249_人聲版.m4a', kind: 'piano', bytes: 10),
        const DesktopPackEntry(
            path: 'Hymn_Downloads/p/249_人聲版.m4a', kind: 'vocal', bytes: 10),
      ];
      final report = buildPackVerifyReport(
        entries: entries,
        presentByCat: const {'piano': 0, 'vocal': 0},
        roots: [root],
        exists: (_) => false,
        sizeOf: (_) => -1,
      );
      expect(report.checked, 1);
      expect(report.missing, 1);
      final byKind = {for (final c in report.categories) c.kind: c};
      expect(byKind['piano']!.missing, 1);
      expect(byKind['vocal']!.missing, 1);
    });
  });
}
