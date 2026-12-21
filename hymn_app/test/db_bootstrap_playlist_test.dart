import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:echo_hymn/services/db_bootstrap.dart';

/// 2026-12-21：覆盖安装时「内置库整库重拷不得丢个人歌单」守卫测试。
///
/// `DbBootstrap` 在 `assetVersion` 变化时会整库重拷（Android 应用私有目录）；
/// 个人歌单存在同一个库的 `playlist_hymn` 表里 → 必须先快照、装完再回写。
void main() {
  late Directory tmp;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('echohymn_db_keep_');
  });

  tearDown(() {
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  void createOldDb(String path) {
    final db = sqlite3.open(path);
    db.execute('''
      CREATE TABLE playlist_hymn (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        hymns TEXT NOT NULL DEFAULT '[]',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    db.execute(
      'INSERT INTO playlist_hymn (id, name, hymns, created_at, updated_at) '
      'VALUES (?, ?, ?, ?, ?)',
      [1, '主日敬拜', '[{"颂赞独一真神":"1"}]', '2026-12-01', '2026-12-20'],
    );
    db.execute(
      'INSERT INTO playlist_hymn (id, name, hymns, created_at, updated_at) '
      'VALUES (?, ?, ?, ?, ?)',
      [2, '晨祷', '[{"奇异恩典":"2"}]', '2026-12-02', '2026-12-02'],
    );
    db.dispose();
  }

  /// 模拟「出厂新库」：只有核心表，没有个人歌单（或空表）
  void createFreshDb(String path, {bool withPlaylistTable = true}) {
    final db = sqlite3.open(path);
    db.execute('CREATE TABLE tjc_hymn (id INTEGER PRIMARY KEY, title TEXT)');
    db.execute(
        "INSERT INTO tjc_hymn (id, title) VALUES (1, '颂赞独一真神')");
    if (withPlaylistTable) {
      db.execute('''
        CREATE TABLE playlist_hymn (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          hymns TEXT NOT NULL DEFAULT '[]',
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');
    }
    db.dispose();
  }

  List<Map<String, Object?>> readRows(String path) {
    final db = sqlite3.open(path);
    try {
      return db
          .select('SELECT id, name, hymns FROM playlist_hymn ORDER BY id')
          .map((r) => <String, Object?>{
                'id': r['id'],
                'name': r['name'],
                'hymns': r['hymns'],
              })
          .toList();
    } finally {
      db.dispose();
    }
  }

  test('快照 → 整库重拷 → 回写：个人歌单完整保留', () {
    final dbPath = '${tmp.path}${Platform.pathSeparator}tjc_hymn.db';
    createOldDb(dbPath);

    final keep = DbBootstrap.snapshotPlaylists(dbPath);
    expect(keep.length, 2);
    expect(keep.first['name'], '主日敬拜');

    // 模拟整库重拷（旧文件删除 + 新文件就位）
    File(dbPath).deleteSync();
    createFreshDb(dbPath);

    final restored = DbBootstrap.restorePlaylists(dbPath, keep);
    expect(restored, 2);
    final rows = readRows(dbPath);
    expect(rows.map((r) => r['name']).toList(), ['主日敬拜', '晨祷']);
    expect(rows.first['hymns'], '[{"颂赞独一真神":"1"}]');
  });

  test('新库没有 playlist_hymn 表 → 先建表再回写', () {
    final dbPath = '${tmp.path}${Platform.pathSeparator}fresh.db';
    createFreshDb(dbPath, withPlaylistTable: false);

    final restored = DbBootstrap.restorePlaylists(dbPath, [
      {
        'id': 7,
        'name': '复活节',
        'hymns': '[{"奇异恩典":"2"}]',
        'created_at': '2026-12-21',
        'updated_at': '2026-12-21',
      }
    ]);
    expect(restored, 1);
    final rows = readRows(dbPath);
    expect(rows.single['name'], '复活节');
  });

  test('旧库不存在 / 无歌单表 → 快照为空（不抛异常）', () {
    final missing = '${tmp.path}${Platform.pathSeparator}missing.db';
    expect(DbBootstrap.snapshotPlaylists(missing), isEmpty);

    final noTable = '${tmp.path}${Platform.pathSeparator}no_table.db';
    createFreshDb(noTable, withPlaylistTable: false);
    expect(DbBootstrap.snapshotPlaylists(noTable), isEmpty);
  });

  test('快照为空 → 回写为 0（新库保持出厂态）', () {
    final dbPath = '${tmp.path}${Platform.pathSeparator}empty.db';
    createFreshDb(dbPath);
    expect(DbBootstrap.restorePlaylists(dbPath, const []), 0);
    expect(readRows(dbPath), isEmpty);
  });
}
