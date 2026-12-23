import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import 'app_paths.dart';
import 'log_service.dart';

/// 桌面端「升级安装后数据库同步」：把随安装包出厂的库内容并进用户库（**保留个人歌单**）
///
/// ## 为什么需要它（2026-12-23 代码审查发现的隐藏问题）
///
/// Windows 覆盖升级的既有逻辑是「先备份 `data\tjc_hymn.db` → 解包新载荷
/// （含最新出厂库）→ **再把备份还原回去**」（`installer/echohymn.iss` 的
/// `CurStepChanged`）。这样用户库里的 `playlist_hymn` 个人歌单安全了，但
/// **出厂库被旧库整份覆盖**——于是 DB 侧的所有更新（新列 `audio_intros` /
/// `chord_png_path`、按 PDF 修正的标题、改名后的素材路径…）**对一个覆盖升级的
/// 老用户永远不生效**：功能静默失效，且没有任何报错。
///
/// 修法：安装程序在还原旧库**之前**先把刚解包出的出厂库另存为同目录的
/// `tjc_hymn.release.db`；应用启动时本类把出厂库的**内容表**（诗歌 / 分类 / 曲谱网格）
/// 整体覆盖进用户库，`playlist_hymn` 一字不动，成功后删除出厂副本。
///
/// - 失败（磁盘/占用等）→ 记日志并**保留出厂副本**，下次启动重试；启动流程不中断
///   （用户看到的是旧数据，不是崩溃）。
/// - 未升级（全新安装 / 无出厂副本）→ 直接返回，零开销。
/// - Android 走另一条路（`DbBootstrap` 整库重拷 + 快照歌单），本类只处理桌面。
class DesktopDbSync {
  DesktopDbSync._();

  /// 安装程序落下的出厂库副本文件名（与 `data\tjc_hymn.db` 同目录）
  static const String releaseFileName = 'tjc_hymn.release.db';

  /// 同步前给用户库留的整份备份后缀（`tjc_hymn.db.preSync.bak`，仅保留最近一份）
  static const String backupSuffix = '.preSync.bak';

  /// 从出厂库整体覆盖的**内容表**（顺序即依赖顺序：先主表再明细）
  ///
  /// **`playlist_hymn` 不在此表**——那是用户数据，同步时绝不触碰。
  static const List<String> contentTables = <String>[
    'tjc_hymn',
    'hymn_category',
    'jianpu_score',
    'jianpu_row',
    'jianpu_cell',
  ];

  /// 启动时调用（幂等）：找到出厂副本就执行同步并清理，否则立即返回。
  ///
  /// 返回 true 表示本次真的做了同步。
  static bool tryApply({String? dbPathOverride}) {
    if (dbPathOverride == null && AppPaths.isMobile) return false;
    final dbPath = dbPathOverride ?? AppPaths.databasePath;
    if (dbPath == null || dbPath.isEmpty) return false;
    final sep = Platform.pathSeparator;
    final dir = File(dbPath).parent.path;
    final releasePath = '$dir$sep$releaseFileName';
    if (!File(releasePath).existsSync()) return false;
    try {
      if (!File(dbPath).existsSync()) {
        // 异常态（用户库丢失、只剩出厂副本）→ 直接用它顶上，免得留下空库
        File(releasePath).renameSync(dbPath);
        LogService.instance.info(
          LogTag.lib,
          '数据库同步：用户库缺失，已用出厂库顶替',
          detail: dbPath,
        );
        return true;
      }
      final ok = applyFileSync(userDbPath: dbPath, releaseDbPath: releasePath);
      if (!ok) return false;
      try {
        File(releasePath).deleteSync();
      } catch (_) {/* 删不掉不影响本次结果，下次启动会再同步一遍（幂等） */}
      LogService.instance.info(
        LogTag.lib,
        '数据库同步完成（升级：内容表按出厂库刷新，个人歌单保留）',
        detail: 'user=$dbPath / 表=${contentTables.length} 张',
      );
      return true;
    } catch (e, st) {
      // 保留出厂副本 → 下次启动重试；本次以旧库继续工作（不阻塞启动）
      LogService.instance.exception('数据库同步失败（下次启动重试）', e, st);
      return false;
    }
  }

  /// 把 [releaseDbPath] 的 [contentTables] 覆盖到 [userDbPath]（`playlist_hymn` 不动）。
  ///
  /// 纯文件级操作、不依赖 `AppPaths`，便于单测直接喂临时库。
  /// 事务内执行：任一表失败整体回滚（用户库保持同步前状态）。
  static bool applyFileSync({
    required String userDbPath,
    required String releaseDbPath,
  }) {
    if (!File(releaseDbPath).existsSync()) return false;
    if (File(userDbPath).existsSync()) {
      try {
        File(userDbPath).copySync('$userDbPath$backupSuffix');
      } catch (_) {/* 备份失败不阻断同步（原库本身就在，同步是事务性的） */}
    }
    final db = sqlite3.open(userDbPath);
    try {
      final esc = releaseDbPath.replaceAll("'", "''");
      db.execute("ATTACH DATABASE '$esc' AS rel");
      try {
        db.execute('BEGIN IMMEDIATE');
        try {
          for (final t in contentTables) {
            _copyTable(db, t);
          }
          db.execute('COMMIT');
        } catch (_) {
          db.execute('ROLLBACK');
          rethrow;
        }
      } finally {
        db.execute('DETACH DATABASE rel');
      }
      return true;
    } finally {
      db.dispose();
    }
  }

  /// 用出厂库的同名表重建用户库里的表（DDL + 数据 + 索引）；出厂库没有该表 → 不动。
  static bool _copyTable(Database db, String table) {
    final ddl = db.select(
      "SELECT sql FROM rel.sqlite_master WHERE type='table' AND name = ?",
      [table],
    );
    if (ddl.isEmpty) return false;
    final createSql = ddl.first['sql'] as String?;
    if (createSql == null || createSql.trim().isEmpty) return false;

    db.execute('DROP TABLE IF EXISTS main."$table"');
    db.execute(createSql); // 在 main 建表（未限定库名）
    db.execute('INSERT INTO main."$table" SELECT * FROM rel."$table"');

    // 索引随 DROP TABLE 一起消失 → 按出厂库的定义重建（sql IS NULL 的是自动索引）
    final idx = db.select(
      "SELECT sql FROM rel.sqlite_master "
      "WHERE type='index' AND tbl_name = ? AND sql IS NOT NULL",
      [table],
    );
    for (final row in idx) {
      final sql = row['sql'] as String?;
      if (sql != null && sql.trim().isNotEmpty) db.execute(sql);
    }
    return true;
  }
}
