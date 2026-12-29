import 'dart:convert';
import 'dart:io';

import 'package:echo_hymn/services/app_state_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// `AppStateService` 回归测试（2026-11-26，P0-A05 修复配套）
///
/// 覆盖口径：
/// 1. `saveAll` → `load` 字段往返（标题 / 配色 / 字号 / `lyricScale` / 抽屉状态）；
/// 2. **并发写不再删掉 state.json**（原固定 `state.json.tmp` + 「先删目标再 rename」
///    的回退分支会把主文件删掉 → P0 数据丢失）；
/// 3. 损坏 / 缺字段的旧 state.json 仍回退默认值、不抛（M02 语义）；
/// 4. `updateManualOnStart` 只改单键、不动其它字段。
void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('echohymn_state_test_');
    AppStateService.debugSetDirForTest(tempDir.path);
  });

  tearDown(() async {
    await AppStateService.debugFlushWritesForTest();
    AppStateService.debugSetDirForTest(null);
    try {
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    } catch (_) {
      // 清理失败可忽略（系统临时目录）
    }
  });

  File stateFile() =>
      File('${tempDir.path}${Platform.pathSeparator}state.json');

  Future<void> save(
    AppStateService svc, {
    String hymnNumber = '3',
    String appTheme = 'warmGold',
    double lyricScale = 1.15,
  }) {
    return svc.saveAll(
      leftTab: 'hymnList',
      subcategory: '',
      playlistName: '',
      hymnNumber: hymnNumber,
      audioVersion: '鋼琴版',
      displayMode: 'lyrics',
      playlistIndex: 2,
      showLeft: true,
      showRight: false,
      appTheme: appTheme,
      fontSizeLevel: 'medium',
      scoreDarkMode: 'dim',
      lyricScale: lyricScale,
      manualOnStart: false,
      lyricAutoMode: false,
      autoPlay: false,
      closeAction: 'exit',
    );
  }

  test('saveAll → load 往返：标题/配色/字号/lyricScale/抽屉都保留', () async {
    final svc = AppStateService();
    await save(svc);
    final st = await svc.load();
    expect(st.hymnNumber, '3');
    expect(st.appTheme, 'warmGold');
    expect(st.fontSizeLevel, 'medium');
    expect(st.lyricScale, closeTo(1.15, 1e-9));
    expect(st.showLeft, isTrue);
    expect(st.showRight, isFalse);
    expect(st.playlistIndex, 2);
    expect(st.manualOnStart, isFalse);
    expect(st.lyricAutoMode, isFalse);
    expect(st.autoPlay, isFalse);
    expect(st.closeAction, 'exit');
  });

  test('A05 回归：多实例并发写 30 次后 state.json 仍存在且可解析', () async {
    final a = AppStateService();
    final b = AppStateService();
    final futures = <Future<void>>[];
    for (var i = 0; i < 15; i++) {
      futures.add(save(a, hymnNumber: '${i + 1}'));
      futures.add(save(b, hymnNumber: '${i + 1}'));
    }
    await Future.wait(futures);
    await AppStateService.debugFlushWritesForTest();

    expect(await stateFile().exists(), isTrue,
        reason: '并发写不得删除已存在的 state.json');
    final decoded = jsonDecode(await stateFile().readAsString());
    expect(decoded, isA<Map<String, dynamic>>());
    expect((decoded as Map<String, dynamic>)['hymnNumber'], '15');

    final leftovers = tempDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.tmp'))
        .toList();
    expect(leftovers, isEmpty, reason: '唯一临时文件应被 rename 消费或清理');
  });

  test('M02 语义：state.json 损坏 → 回退默认值且不抛', () async {
    await stateFile().writeAsString('{ 这不是 JSON');
    final st = await AppStateService().load();
    expect(st.hymnNumber, '');
    expect(st.playlistIndex, -1);
    expect(st.lyricScale, 1.0);
    expect(st.manualOnStart, isTrue);
    expect(st.scoreDarkMode, 'dim');
  });

  test('兼容旧 state.json：缺字段用默认值补齐', () async {
    await stateFile().writeAsString(jsonEncode({
      'hymnNumber': '42',
      'showLeft': true,
    }));
    final st = await AppStateService().load();
    expect(st.hymnNumber, '42');
    expect(st.showLeft, isTrue);
    expect(st.displayMode, '');
    expect(st.scoreDarkMode, 'dim');
    expect(st.lyricAutoMode, isTrue);
    expect(st.autoPlay, isTrue);
    expect(st.lyricScale, 1.0);
  });

  test('updateAutoPlay 只改 autoPlay 单键，其它字段保留', () async {
    final svc = AppStateService();
    await save(svc);
    await svc.updateAutoPlay(true);
    await AppStateService.debugFlushWritesForTest();
    final st = await svc.load();
    expect(st.autoPlay, isTrue);
    expect(st.hymnNumber, '3');
    expect(st.appTheme, 'warmGold');
    expect(st.manualOnStart, isFalse);
  });

  test('updateManualOnStart 只改单键，其它字段保留', () async {
    final svc = AppStateService();
    await save(svc);
    await svc.updateManualOnStart(true);
    await AppStateService.debugFlushWritesForTest();
    final st = await svc.load();
    expect(st.manualOnStart, isTrue);
    expect(st.hymnNumber, '3');
    expect(st.appTheme, 'warmGold');
  });

  test('损坏文件上 updateManualOnStart：落盘为合法 JSON（不崩）', () async {
    await stateFile().writeAsString('not-json');
    final svc = AppStateService();
    await svc.updateManualOnStart(false);
    await AppStateService.debugFlushWritesForTest();
    final decoded = jsonDecode(await stateFile().readAsString());
    expect(decoded, isA<Map<String, dynamic>>());
    expect((decoded as Map<String, dynamic>)['manualOnStart'], isFalse);
  });
}
