import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:echo_hymn/services/desktop_db_sync.dart';

const _tjcOld = '''
  CREATE TABLE tjc_hymn (id INTEGER PRIMARY KEY, hymn_number TEXT, title TEXT);
''';
const _tjcNew = '''
  CREATE TABLE tjc_hymn (
    id INTEGER PRIMARY KEY, hymn_number TEXT, title TEXT, audio_intros TEXT
  );
''';
const _grid = '''
  CREATE TABLE jianpu_score (hymn_number TEXT PRIMARY KEY, source TEXT);
  CREATE TABLE jianpu_row (hymn_number TEXT, line_no INTEGER, PRIMARY KEY (hymn_number, line_no));
  CREATE TABLE jianpu_cell (hymn_number TEXT, line_no INTEGER, col INTEGER,
    PRIMARY KEY (hymn_number, line_no, col));
  CREATE INDEX idx_jianpu_cell_line ON jianpu_cell (hymn_number, line_no);
''';
const _category = '''
  CREATE TABLE hymn_category (id INTEGER PRIMARY KEY, name TEXT);
''';
const _playlist = '''
  CREATE TABLE playlist_hymn (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL, hymns TEXT NOT NULL DEFAULT '[]',
    created_at TEXT NOT NULL, updated_at TEXT NOT NULL
  );
''';

/// 造一个「旧版用户库」：tjc_hymn 没有 `audio_intros` 列 + 2 个个人歌单 + 曲谱网格
String _makeUserDb(Directory dir) {
  final path = '${dir.path}${Platform.pathSeparator}user.db';
  final db = sqlite3.open(path);
  db.execute('$_tjcOld $_grid $_category $_playlist');
  db.execute("INSERT INTO tjc_hymn (id, hymn_number, title) VALUES (1, '11', '舊標題')");
  db.execute("INSERT INTO hymn_category (id, name) VALUES (1, '舊分類')");
  db.execute("INSERT INTO jianpu_score VALUES ('11', 'old')");
  db.execute("INSERT INTO jianpu_row VALUES ('11', 1)");
  db.execute("INSERT INTO jianpu_cell VALUES ('11', 1, 1)");
  db.execute("INSERT INTO playlist_hymn (id, name, hymns, created_at, updated_at) "
      "VALUES (1, '我的最愛', '[]', '2026-01-01', '2026-01-01')");
  db.execute("INSERT INTO playlist_hymn (id, name, hymns, created_at, updated_at) "
      "VALUES (2, '主日', '[]', '2026-01-02', '2026-01-02')");
  db.dispose();
  return path;
}

/// 造一个「新版出厂库」：多了 `audio_intros` 列 / 新标题 / 新网格（playlist_hymn 为空）
String _makeReleaseDb(Directory dir, {String name = 'release.db'}) {
  final path = '${dir.path}${Platform.pathSeparator}$name';
  final db = sqlite3.open(path);
  db.execute('$_tjcNew $_grid $_category $_playlist');
  db.execute("INSERT INTO tjc_hymn (id, hymn_number, title, audio_intros) "
      "VALUES (1, '11', '在主內頂快樂', '{\"人聲版\":10.5}')");
  db.execute("INSERT INTO hymn_category (id, name) VALUES (1, '新分類')");
  db.execute("INSERT INTO jianpu_score VALUES ('11', 'new')");
  db.execute("INSERT INTO jianpu_row VALUES ('11', 2)");
  db.execute("INSERT INTO jianpu_cell VALUES ('11', 2, 1)");
  db.dispose();
  return path;
}

void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('echohymn_db_sync_');
  });
  tearDown(() {
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  test('内容表按出厂库重建：新列/新数据到位，个人歌单一条不丢', () {
    final userPath = _makeUserDb(dir);
    final relPath = _makeReleaseDb(dir);

    expect(
      DesktopDbSync.applyFileSync(userDbPath: userPath, releaseDbPath: relPath),
      isTrue,
    );

    final db = sqlite3.open(userPath);
    final cols = db
        .select('PRAGMA table_info(tjc_hymn)')
        .map((r) => r['name'] as String)
        .toList();
    expect(cols, contains('audio_intros'), reason: '新列必须随出厂库到位');
    final row = db.select('SELECT title, audio_intros FROM tjc_hymn').first;
    expect(row['title'], '在主內頂快樂');
    expect(row['audio_intros'], '{"人聲版":10.5}');
    // 个人歌单完整保留（出厂库里的 playlist_hymn 是空的，绝不能覆盖）
    final pls = db.select('SELECT id, name FROM playlist_hymn ORDER BY id');
    expect(pls.length, 2);
    expect(pls[0]['name'], '我的最愛');
    expect(pls[1]['name'], '主日');
    // 曲谱网格跟着刷新 + 索引重建
    expect(db.select('SELECT source FROM jianpu_score').first['source'], 'new');
    expect(db.select('SELECT line_no FROM jianpu_row').first['line_no'], 2);
    expect(
      db.select("SELECT name FROM sqlite_master "
          "WHERE type='index' AND name='idx_jianpu_cell_line'"),
      isNotEmpty,
      reason: 'DROP TABLE 会带走索引，必须按出厂库定义重建',
    );
    db.dispose();
  });

  test('幂等：连跑两次结果一致，且不出现重复列', () {
    final userPath = _makeUserDb(dir);
    final relPath = _makeReleaseDb(dir);
    DesktopDbSync.applyFileSync(userDbPath: userPath, releaseDbPath: relPath);
    DesktopDbSync.applyFileSync(userDbPath: userPath, releaseDbPath: relPath);

    final db = sqlite3.open(userPath);
    expect(db.select('SELECT COUNT(*) AS c FROM tjc_hymn').first['c'], 1);
    expect(db.select('SELECT COUNT(*) AS c FROM playlist_hymn').first['c'], 2);
    final cols = db
        .select('PRAGMA table_info(tjc_hymn)')
        .map((r) => r['name'] as String)
        .where((n) => n == 'audio_intros')
        .length;
    expect(cols, 1);
    db.dispose();
  });

  test('出厂库缺某表 → 用户库该表原样保留（不误删）', () {
    final userPath = _makeUserDb(dir);
    final relPath = '${dir.path}${Platform.pathSeparator}rel_partial.db';
    final rdb = sqlite3.open(relPath);
    rdb.execute(_tjcNew);
    rdb.execute(
        "INSERT INTO tjc_hymn VALUES (1, '11', '新標題', '{\"人聲版\":1.0}')");
    rdb.dispose();

    expect(
      DesktopDbSync.applyFileSync(userDbPath: userPath, releaseDbPath: relPath),
      isTrue,
    );

    final db = sqlite3.open(userPath);
    expect(db.select('SELECT title FROM tjc_hymn').first['title'], '新標題');
    // 出厂库没有 jianpu_* / hymn_category → 用户库里的这些表保持原样
    expect(db.select('SELECT source FROM jianpu_score').first['source'], 'old');
    expect(db.select('SELECT name FROM hymn_category').first['name'], '舊分類');
    expect(db.select('SELECT COUNT(*) AS c FROM playlist_hymn').first['c'], 2);
    db.dispose();
  });

  test('tryApply：无出厂副本 → 直接返回 false（零副作用）', () {
    final userPath = _makeUserDb(dir);
    expect(DesktopDbSync.tryApply(dbPathOverride: userPath), isFalse);
    final db = sqlite3.open(userPath);
    expect(
      db.select('PRAGMA table_info(tjc_hymn)').map((r) => r['name']),
      isNot(contains('audio_intros')),
      reason: '没有出厂副本时不得改动用户库',
    );
    db.dispose();
  });

  test('tryApply：有出厂副本 → 同步 + 删副本；用户库缺失 → 用出厂库顶替', () {
    final sep = Platform.pathSeparator;
    final dirPath = dir.path;
    final userPath = _makeUserDb(dir);
    _makeReleaseDb(dir);
    File('$dirPath${sep}release.db')
        .copySync('$dirPath$sep${DesktopDbSync.releaseFileName}');

    expect(DesktopDbSync.tryApply(dbPathOverride: userPath), isTrue);
    expect(
      File('$dirPath$sep${DesktopDbSync.releaseFileName}').existsSync(),
      isFalse,
      reason: '同步成功后应删掉出厂副本（避免每次启动重复同步）',
    );
    final db = sqlite3.open(userPath);
    expect(db.select('SELECT COUNT(*) AS c FROM playlist_hymn').first['c'], 2);
    expect(
      db.select('PRAGMA table_info(tjc_hymn)').map((r) => r['name']),
      contains('audio_intros'),
    );
    db.dispose();

    // 用户库缺失 + 只剩出厂副本（异常态）→ 直接顶替，不留空库
    final gonePath = '$dirPath${sep}gone.db';
    File('$dirPath${sep}release.db')
        .copySync('$dirPath$sep${DesktopDbSync.releaseFileName}');
    expect(DesktopDbSync.tryApply(dbPathOverride: gonePath), isTrue);
    expect(File(gonePath).existsSync(), isTrue);
    expect(
      File('$dirPath$sep${DesktopDbSync.releaseFileName}').existsSync(),
      isFalse,
    );
  });
}
