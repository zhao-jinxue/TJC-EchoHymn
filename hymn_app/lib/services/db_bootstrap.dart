import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:sqlite3/sqlite3.dart';

import 'app_paths.dart';
import 'log_service.dart';

/// 内置数据库资产的首启安装（Android / 鸿蒙等移动平台）
///
/// **背景（B-1）**：移动端没有「安装目录 + data/」这一形态，`AppPaths` 的 mobile
/// 分支把数据根定在 `getApplicationSupportDirectory()`，但那里一开始是空的
/// ——SQLite 打开时会新建一个 12 KB 的空库（无表），首屏只能显示「数据加载失败」。
/// 因此需要把打包进 APK 的 `assets/data/tjc_hymn.db`（474 首）在首启时拷到
/// 应用私有目录。
///
/// **判据**：私有目录旁另存 `db_version.txt`（内容为 [assetVersion]）。版本戳不一致
/// 或数据库文件缺失 → 整库重拷（先写 `.tmp` 再 rename，避免半写文件被 SQLite 打开）。
/// **改库必 bump**：`data/tjc_hymn.db` 更新后重新打包时，必须把 [assetVersion] +1，
/// 否则老用户不会收到新数据。
class DbBootstrap {
  DbBootstrap._();

  /// assets 内的数据库路径（须与 `pubspec.yaml` 的 assets 声明一致）
  static const String assetPath = 'assets/data/tjc_hymn.db';

  /// 资产库版本戳（更新数据库 → 重新打包前 +1）
  ///
  /// v2（2026-12-21）：新增 `chord_png_path` / `chord_png2_path`（和弦谱图片路径）列。
  /// v3（2026-12-21）：和弦谱改为**每首一张**（2 页上下拼图）→ `chord_png2_path` 恒 NULL。
  /// v4（2026-12-22）：以「简谱 PDF 印刷标题」为准修正 37 首标题 + 18 个素材目录改名（第 135 首
  /// `為甚麼忙` → `為什麼忙?` 等）。
  /// v5（2026-12-23）：新增 `audio_intros`（人声版前奏秒数，自动翻页扣前奏）。
  /// v6（2026-12-24）：新增 `audio_marks`（逐节翻页时刻表，翻页对齐「这一节唱完」）。
  /// v7（2026-12-25）：`audio_marks` 改为 `{版本: {marks, conf}}`（带置信度；`conf < 0.5` 不用表）。
  /// v8（2026-12-25）：`tools/refine_page_marks.py` 对齐校准 —— 16 个音频的 `audio_marks` 重算
  /// （第 11 首 人聲版 36.7/62.7/89.5 → **33.0/55.6/78.5** 等；修「歌词比声音晚约 3 s」）。
  /// v9（2026-12-26）：第 103 / 107 首补入 `人聲版`（`audio_versions` / `audio_version_list` /
  /// `audio_durations` 118.41 / 191.61；源自公众号 TJC-zms「赞美诗（四声部）」，
  /// 见 `tools/wechat_album_fetch.py`），缺口互补由 11 首降为 9 首。
  /// v10（2026-12-27）：第 249 首补入 `鋼琴版`（同一合集该首「伴奏」轨 → `249_鋼琴版.mp3`，
  /// `audio_durations` 134.33）→ 缺口互补再降为 9 首（钢琴版 0 互补、人声版 9 首）。
  /// v11（2026-12-27）：第 3 首补入 `人聲版`（合集 `003 演唱` → `3_人聲版.mp3`，
  /// `audio_durations` 122.93）→ 缺口互补 8 首（人声版 389 四部合唱 + 7 首鋼琴）。
  /// 重拷前会先快照个人歌单、装完回写（见 [snapshotPlaylists] / [restorePlaylists]）。
  static const int assetVersion = 11;

  static const String _versionFileName = 'db_version.txt';

  /// 同 isolate 内的并发调用复用同一 Future。
  ///
  /// 2026-11-11 走查实测：首启时 `HomeScreen` 会被创建两次（两个引擎/isolate 并发
  /// 执行 `main`），两个 `ensureDatabase()` 共用同一个 `.tmp` 路径 → 一个 rename
  /// 后另一个报 `PathNotFoundException`，SQLite 随即打开了一个**空库（无表）**，
  /// 诗歌数 0（lite 变体首启表现为左栏列表全空）。
  static Future<void>? _inflight;

  /// 确保移动端私有目录里有可用的数据库；桌面端直接返回（用安装目录的 data/）。
  ///
  /// [force] = true 时忽略版本戳强制重拷（供「库存在但无表」的自愈路径使用）。
  static Future<void> ensureDatabase({bool force = false}) {
    if (!AppPaths.isMobile) return Future.value();

    final existing = _inflight;
    if (existing != null) return existing;
    final future = _ensureDatabase(force: force);
    _inflight = future;
    future.whenComplete(() {
      if (identical(_inflight, future)) _inflight = null;
    });
    return future;
  }

  static Future<void> _ensureDatabase({bool force = false}) async {

    await AppPaths.init();
    final dbPath = AppPaths.databasePath;
    final root = AppPaths.dataRoot;
    if (dbPath == null || dbPath.isEmpty || root == null) {
      LogService.instance.warning(
        LogTag.lib,
        '首启数据库安装跳过：数据根目录未定位',
        detail: 'dbPath=$dbPath root=$root',
      );
      return;
    }

    final sep = Platform.pathSeparator;
    final versionFile = File('$root$sep$_versionFileName');
    final dbFile = File(dbPath);

    // 版本戳一致 + 文件存在 → 已是当前版本，跳过（省掉 25 MB 级拷贝）
    var versionMatches = false;
    try {
      versionMatches = versionFile.existsSync() &&
          versionFile.readAsStringSync().trim() == '$assetVersion';
    } catch (_) {
      versionMatches = false;
    }
    if (!force && dbFile.existsSync() && versionMatches) {
      LogService.instance.info(
        LogTag.lib,
        '内置数据库已是最新（跳过拷贝）',
        detail: '版本 $assetVersion / $dbPath',
      );
      return;
    }

    try {
      final data = await rootBundle.load(assetPath);
      final bytes =
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);

      // 临时文件名**必须唯一**：两个 isolate 并发首装时，固定 `.tmp` 会被彼此
      // 删除/改名（2026-11-11 实测的 PathNotFoundException 正是如此）。
      final stamp = '${pid}_${DateTime.now().microsecondsSinceEpoch}';
      final tmp = File('$dbPath.$stamp.tmp');
      await tmp.writeAsBytes(bytes, flush: true);
      if (tmp.existsSync() && tmp.lengthSync() != bytes.length) {
        throw StateError('临时文件长度不符：${tmp.lengthSync()} != ${bytes.length}');
      }
      // 2026-12-21（覆盖安装）：内置库要整库重拷时，个人歌单在同库的 `playlist_hymn`
      // 表里 —— 不先快照就会**丢用户的个人歌单**。先读出来，装完再回写。
      final keepPlaylists = snapshotPlaylists(dbPath);
      if (dbFile.existsSync()) dbFile.deleteSync();
      try {
        tmp.renameSync(dbPath);
      } catch (_) {
        // 并发场景：另一个 isolate 已完成 rename → 目标就绪且长度一致即视为成功
        final ok = dbFile.existsSync() && dbFile.lengthSync() == bytes.length;
        if (!ok) rethrow;
        try {
          if (tmp.existsSync()) tmp.deleteSync();
        } catch (_) {}
      }
      versionFile.writeAsStringSync('$assetVersion', flush: true);
      final restored = restorePlaylists(dbPath, keepPlaylists);

      LogService.instance.info(
        LogTag.lib,
        '首启安装内置数据库完成',
        detail: '${bytes.length} 字节 → $dbPath（版本 $assetVersion）'
            '${restored > 0 ? '，已保留个人歌单 $restored 个' : ''}',
      );
    } catch (e, st) {
      LogService.instance.exception('首启安装内置数据库失败', e, st);
    }
  }

  /// 个人歌单表 DDL（与 `SqliteRepository._ensurePlaylistTable` 的新表保持一致）
  static const String _playlistTableSql = '''
    CREATE TABLE IF NOT EXISTS playlist_hymn (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      hymns TEXT NOT NULL DEFAULT '[]',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''';

  /// 读出旧库里的个人歌单（库/表不存在或读失败 → 空列表，绝不抛异常）
  ///
  /// 公开静态方法便于单测（用临时 SQLite 文件直接验证「快照 → 重装 → 回写」）。
  static List<Map<String, Object?>> snapshotPlaylists(String dbPath) {
    final out = <Map<String, Object?>>[];
    try {
      if (!File(dbPath).existsSync()) return out;
      final db = sqlite3.open(dbPath);
      try {
        final has = db.select(
            "SELECT name FROM sqlite_master WHERE type='table' AND name='playlist_hymn'");
        if (has.isEmpty) return out;
        final rows = db.select(
            'SELECT id, name, hymns, created_at, updated_at FROM playlist_hymn ORDER BY id');
        for (final row in rows) {
          out.add({
            'id': row['id'],
            'name': row['name'],
            'hymns': row['hymns'],
            'created_at': row['created_at'],
            'updated_at': row['updated_at'],
          });
        }
      } finally {
        db.dispose();
      }
    } catch (e) {
      LogService.instance
          .warning(LogTag.lib, '读取旧库个人歌单失败（跳过保留）', detail: '$e');
    }
    return out;
  }

  /// 把快照回写进新库（表不存在则先建表）；返回成功回写的条数
  static int restorePlaylists(
      String dbPath, List<Map<String, Object?>> rows) {
    if (rows.isEmpty) return 0;
    try {
      final db = sqlite3.open(dbPath);
      try {
        db.execute(_playlistTableSql);
        var n = 0;
        for (final r in rows) {
          db.execute(
            'INSERT OR REPLACE INTO playlist_hymn '
            '(id, name, hymns, created_at, updated_at) VALUES (?, ?, ?, ?, ?)',
            [r['id'], r['name'], r['hymns'], r['created_at'], r['updated_at']],
          );
          n++;
        }
        return n;
      } finally {
        db.dispose();
      }
    } catch (e) {
      LogService.instance
          .warning(LogTag.lib, '回写个人歌单失败（新库保持出厂态）', detail: '$e');
      return 0;
    }
  }
}
