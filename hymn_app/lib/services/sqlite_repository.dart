import 'dart:convert';
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import '../models/hymn.dart';
import '../models/hymn_category.dart';
import '../models/hymn_ref.dart';
import '../models/jianpu_grid.dart';
import '../models/playlist.dart';
import 'app_paths.dart';
import 'db_bootstrap.dart';
import 'desktop_db_sync.dart';
import 'log_service.dart';
import 'media_bootstrap.dart';

/// 歌单名称最大长度（与 `CreatePlaylistDialog` 的 `TextField.maxLength` 对齐）。
///
/// 仓储层作为**所有写入路径的最后一道防线**：UI 已做 trim/长度/重名校验，
/// 但导入、迁移、脚本等新调用方可能绕过 UI，故在此再兜底一次。
const int kPlaylistNameMaxLength = 30;

/// 规范化歌单名称：**去首尾空白 + 截断到 [kPlaylistNameMaxLength]**。
///
/// 逐字截断安全说明：Dart `String` 按 UTF-16 码元截断，汉字多在 BMP 内（1 码元），
/// 极端情况下截断到代理对中间会产生孤立代理项；但歌单名来自 `TextField`
/// （长度即字符数），实际不会出现该情况，且仅影响显示不影响存储完整性。
String normalizePlaylistName(String name) {
  final trimmed = name.trim();
  if (trimmed.length <= kPlaylistNameMaxLength) return trimmed;
  return trimmed.substring(0, kPlaylistNameMaxLength);
}

/// SQLite 数据仓库：tjc_hymn / hymn_category / playlist_hymn（个人歌单单表）
class SqliteRepository {
  final Database _db;

  /// 核心表（tjc_hymn / hymn_category）是否存在。
  ///
  /// 数据库文件缺失/被删除后由 sqlite3.open 重建的空库没有这些表；
  /// 此时各查询方法返回空列表（UI 显示空态），而不是抛异常导致初始化失败
  /// （UI 测试 K12/K13：删库后应显示「暂无分类/暂无诗歌」空态）。
  final bool hasCoreTables;

  SqliteRepository._(this._db) : hasCoreTables = _probeCoreTables(_db);

  static bool _probeCoreTables(Database db) {
    try {
      final rows = db.select(
          "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('tjc_hymn','hymn_category')");
      return rows.length == 2;
    } catch (_) {
      return false;
    }
  }

  /// 打开数据库并确保个人歌单表存在（含旧双表结构自动迁移）
  static Future<SqliteRepository> open() async {
    await AppPaths.init();
    // 移动端：先把打包进 APK 的内置库（474 首）装到应用私有目录；
    // 桌面端为 no-op（直接用安装目录 data/tjc_hymn.db）。见 DbBootstrap。
    await DbBootstrap.ensureDatabase();
    // 桌面端：升级安装后把安装包随带的出厂库内容并进用户库（**保留个人歌单**）——
    // 否则覆盖升级会一直沿用旧库，新列（audio_intros 等）与新数据永不生效。
    // 移动端 no-op（那条路走 DbBootstrap 整库重拷 + 歌单快照回写）。见 DesktopDbSync。
    DesktopDbSync.tryApply();
    // 移动端：再装内置音频样本（12 首，按变体裁剪）；桌面端 no-op。见 MediaBootstrap。
    await MediaBootstrap.ensureSamples();
    final path = AppPaths.databasePath ?? '';
    var db = sqlite3.open(path);
    var repo = SqliteRepository._(db);
    // 自愈（2026-11-11）：并发首装/中断可能留下**空库（无核心表）**——
    // 此前只记一条「数据库统计失败」，UI 就永远停在 0 首（lite 首启实测）。
    // 这里删库 + 强制重装一次，避免用户设备"一次失败永久不可用"。
    if (AppPaths.isMobile && !repo.hasCoreTables) {
      LogService.instance.warning(
        LogTag.lib,
        '数据库缺少核心表，尝试重新安装内置库',
        detail: path,
      );
      repo.dispose();
      try {
        final file = File(path);
        if (file.existsSync()) file.deleteSync();
      } catch (_) {}
      try {
        final root = AppPaths.dataRoot;
        if (root != null) {
          final vf = File('$root${Platform.pathSeparator}db_version.txt');
          if (vf.existsSync()) vf.deleteSync();
        }
      } catch (_) {}
      await DbBootstrap.ensureDatabase(force: true);
      db = sqlite3.open(path);
      repo = SqliteRepository._(db);
      LogService.instance.info(
        LogTag.lib,
        '数据库自愈完成',
        detail: '核心表存在: ${repo.hasCoreTables}',
      );
    }
    LogService.instance.info(LogTag.lib, '打开 SQLite 数据库', detail: path);
    repo._ensurePlaylistTable();
    // 统计已加载数据量
    try {
      final hymnCount =
          db.select('SELECT COUNT(*) AS c FROM tjc_hymn').first['c'];
      final catCount =
          db.select('SELECT COUNT(*) AS c FROM hymn_category').first['c'];
      final plCount =
          db.select('SELECT COUNT(*) AS c FROM playlist_hymn').first['c'];
      LogService.instance.info(
        LogTag.lib,
        '数据库数据加载完成',
        detail: '诗歌 $hymnCount 首 / 分类 $catCount 条 / 个人歌单 $plCount 个',
      );
    } catch (e) {
      LogService.instance.warning(LogTag.lib, '数据库统计失败', detail: '$e');
    }
    return repo;
  }

  /// 确保个人歌单表（playlist_hymn）存在
  ///
  /// v1.0.3 起由「playlist + playlist_hymn 双表」重构为「单表 playlist_hymn」，
  /// 字段：id / name / hymns(JSON) / created_at / updated_at，
  /// 与 hymn_category.hymns 的 JSON 格式一致（[{标题: 编号}]）。
  ///
  /// 若检测到旧双表结构，自动将其数据合并迁移后删除旧表。
  void _ensurePlaylistTable() {
    const newTableSql = '''
      CREATE TABLE IF NOT EXISTS playlist_hymn (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        hymns TEXT NOT NULL DEFAULT '[]',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''';

    final hasOldPlaylist = _tableExists('playlist');
    final hasPlaylistHymn = _tableExists('playlist_hymn');

    // 检测现有 playlist_hymn 是否为新结构（含 hymns 列）
    final currentIsNew =
        hasPlaylistHymn && _tableHasColumn('playlist_hymn', 'hymns');

    if (hasOldPlaylist && hasPlaylistHymn && !currentIsNew) {
      // 旧双表结构：将旧 playlist_hymn 改名备份，再建新表
      _db.execute('DROP TABLE IF EXISTS playlist_hymn_old');
      _db.execute('ALTER TABLE playlist_hymn RENAME TO playlist_hymn_old');
      _db.execute(newTableSql);
      _migrateFromOldTwoTables();
    } else if (hasOldPlaylist && !hasPlaylistHymn) {
      // 只有旧 playlist 表（playlist_hymn 缺失）：直接建新表并迁移
      _db.execute(newTableSql);
      _migrateFromOldTwoTables();
    } else if (!hasPlaylistHymn) {
      // 全新环境
      _db.execute(newTableSql);
    } else if (hasOldPlaylist && currentIsNew) {
      // 新表已存在且旧表残留：仅清理旧表（罕见的中断场景）
      _db.execute('DROP TABLE IF EXISTS playlist');
      _db.execute('DROP TABLE IF EXISTS playlist_hymn_old');
    }
    // 其余情况（已是新表，无旧表）：无需处理
  }

  bool _tableExists(String name) {
    final rows = _db.select(
        "SELECT name FROM sqlite_master WHERE type='table' AND name = ?",
        [name]);
    return rows.isNotEmpty;
  }

  bool _tableHasColumn(String table, String column) {
    // 注意：PRAGMA 的 $table 由 Dart 字符串插值填充（表名来自内部常量，安全）
    final info = _db.select('PRAGMA table_info($table)');
    return info.any((r) => (r['name'] as String?) == column);
  }

  /// 旧双表（playlist + playlist_hymn_old）→ 新单表（playlist_hymn）迁移
  void _migrateFromOldTwoTables() {
    // 读取旧 playlist 歌单
    final oldRows = _db
        .select('SELECT * FROM playlist ORDER BY id')
        .toList(growable: false);

    for (final row in oldRows) {
      final id = (row['id'] as int?) ?? 0;
      final name = (row['name'] as String?) ?? '';
      final createdAt = (row['created_at'] as String?) ?? '';

      // 读取该歌单的成员（旧表：playlist_hymn_old，playlist_id → hymn_id/name/sort_order）
      final items = _db.select(
        'SELECT * FROM playlist_hymn_old WHERE playlist_id = ? ORDER BY sort_order',
        [id],
      ).toList(growable: false);
      final hymnList = <Map<String, Object>>[];
      for (final it in items) {
        final hymnId = (it['hymn_id'] as int?) ?? 0;
        final itemName = (it['name'] as String?) ?? '';
        if (hymnId > 0) {
          hymnList.add({itemName: hymnId});
        }
      }

      _db.execute(
        'INSERT OR REPLACE INTO playlist_hymn (id, name, hymns, created_at, updated_at) VALUES (?, ?, ?, ?, ?)',
        [id, name, jsonEncode(hymnList), createdAt, createdAt],
      );
    }

    // 删除旧表
    _db.execute('DROP TABLE IF EXISTS playlist');
    _db.execute('DROP TABLE IF EXISTS playlist_hymn_old');
  }

  // ---------- 诗歌 ----------

  /// 按编号排序的全部诗歌
  List<Hymn> getAllHymns() {
    if (!hasCoreTables) return const [];
    final rows = _db.select(
        'SELECT * FROM tjc_hymn ORDER BY CAST(hymn_number AS INTEGER), hymn_number');
    return rows.map((r) => Hymn.fromDbRow(_rowToMap(r))).toList();
  }

  /// 按编号或标题搜索（不含作者/作曲，按需求限定范围）
  List<Hymn> searchHymns(String keyword) {
    if (!hasCoreTables) return const [];
    final kw = keyword.trim();
    if (kw.isEmpty) return getAllHymns();
    final like = '%$kw%';
    // 数字 → 优先匹配编号；其余仅匹配标题
    final isNum = int.tryParse(kw) != null;
    if (isNum) {
      final rows = _db.select(
        'SELECT * FROM tjc_hymn WHERE hymn_number = ? OR hymn_number LIKE ? ORDER BY CAST(hymn_number AS INTEGER)',
        [kw, '$kw%'],
      );
      return rows.map((r) => Hymn.fromDbRow(_rowToMap(r))).toList();
    }
    final rows = _db.select(
      'SELECT * FROM tjc_hymn WHERE title LIKE ? ORDER BY CAST(hymn_number AS INTEGER)',
      [like],
    );
    return rows.map((r) => Hymn.fromDbRow(_rowToMap(r))).toList();
  }

  /// 分页加载诗歌列表
  List<Hymn> getHymnsPage(int offset, int limit) {
    if (!hasCoreTables) return const [];
    final rows = _db.select(
      'SELECT * FROM tjc_hymn ORDER BY CAST(hymn_number AS INTEGER) LIMIT ? OFFSET ?',
      [limit, offset],
    );
    return rows.map((r) => Hymn.fromDbRow(_rowToMap(r))).toList();
  }

  Hymn? hymnByNumber(String number) {
    if (!hasCoreTables) return null;
    final rows = _db.select(
      'SELECT * FROM tjc_hymn WHERE hymn_number = ? LIMIT 1',
      [number],
    );
    if (rows.isEmpty) return null;
    return Hymn.fromDbRow(_rowToMap(rows.first));
  }

  Hymn? hymnById(int id) {
    if (!hasCoreTables) return null;
    final rows = _db.select(
      'SELECT * FROM tjc_hymn WHERE id = ? LIMIT 1',
      [id],
    );
    if (rows.isEmpty) return null;
    return Hymn.fromDbRow(_rowToMap(rows.first));
  }

  // ---------- 分类 ----------

  /// 全部分类（默认歌单目录）
  List<HymnCategory> getAllCategories() {
    if (!hasCoreTables) return const [];
    final rows = _db.select('SELECT * FROM hymn_category ORDER BY id');
    return rows.map((r) => HymnCategory.fromDbRow(_rowToMap(r))).toList();
  }

  /// 构建分级目录：category → [subcategory → hymns]
  Map<String, List<HymnCategory>> buildCategoryTree() {
    final map = <String, List<HymnCategory>>{};
    for (final c in getAllCategories()) {
      map.putIfAbsent(c.category, () => []).add(c);
    }
    return map;
  }

  // ---------- 个人歌单（单表 playlist_hymn） ----------

  /// 全部个人歌单（按 id 排序）
  List<Playlist> getPlaylists() {
    final rows = _db.select('SELECT * FROM playlist_hymn ORDER BY id');
    return rows.map((r) => Playlist.fromDbRow(_rowToMap(r))).toList();
  }

  Playlist? getPlaylistById(int id) {
    final rows =
        _db.select('SELECT * FROM playlist_hymn WHERE id = ? LIMIT 1', [id]);
    if (rows.isEmpty) return null;
    return Playlist.fromDbRow(_rowToMap(rows.first));
  }

  /// 创建歌单（名称+成员**单次 INSERT 原子落库**，杜绝"先建空表再补成员"
  /// 双写中断留下半创建歌单的中间态），返回新 id
  int createPlaylist(String name, [List<HymnRef> hymns = kEmptyHymnRefs]) {
    // 入参防御（v1.8.0）：名称归一化（trim + 长度上限）；空白名视为编程错误直接抛出
    final safeName = normalizePlaylistName(name);
    if (safeName.isEmpty) {
      throw ArgumentError.value(name, 'name', '歌单名称不能为空');
    }
    final now = DateTime.now().toIso8601String();
    final json = Playlist.hymnsToJson(hymns);
    _db.execute(
      'INSERT INTO playlist_hymn (name, hymns, created_at, updated_at) VALUES (?, ?, ?, ?)',
      [safeName, json, now, now],
    );
    final id = _db.lastInsertRowId;
    LogService.instance.info(
      LogTag.playlist,
      '创建个人歌单',
      detail: '歌单ID: $id\n歌单名称: $safeName\n诗歌数量: ${hymns.length}\n成员明细: $json\n创建时间: $now',
    );
    return id;
  }

  /// 更新歌单（名称 + 诗歌列表 + 更新时间）
  void updatePlaylist(
    int id,
    String name,
    List<HymnRef> hymns,
  ) {
    // 入参防御（v1.8.0）：名称归一化；空白名抛出；id 不存在仅告警不改库
    final safeName = normalizePlaylistName(name);
    if (safeName.isEmpty) {
      throw ArgumentError.value(name, 'name', '歌单名称不能为空');
    }
    if (getPlaylistById(id) == null) {
      LogService.instance.warning(
        LogTag.playlist,
        '修改歌单失败：歌单不存在',
        detail: '歌单ID: $id',
      );
      return;
    }
    final now = DateTime.now().toIso8601String();
    final json = Playlist.hymnsToJson(hymns);
    _db.execute(
      'UPDATE playlist_hymn SET name = ?, hymns = ?, updated_at = ? WHERE id = ?',
      [safeName, json, now, id],
    );
    LogService.instance.info(
      LogTag.playlist,
      '修改个人歌单',
      detail: '歌单ID: $id\n歌单名称: $safeName\n诗歌数量: ${hymns.length}\n'
          '成员明细: $json\n更新时间: $now',
    );
  }

  /// 重命名歌单（保留成员）
  void renamePlaylist(int id, String newName) {
    // 入参防御（v1.8.0）：名称归一化；空白名抛出；id 不存在仅告警不改库
    final safeName = normalizePlaylistName(newName);
    if (safeName.isEmpty) {
      throw ArgumentError.value(newName, 'newName', '歌单名称不能为空');
    }
    if (getPlaylistById(id) == null) {
      LogService.instance.warning(
        LogTag.playlist,
        '重命名歌单失败：歌单不存在',
        detail: '歌单ID: $id',
      );
      return;
    }
    final now = DateTime.now().toIso8601String();
    _db.execute(
      'UPDATE playlist_hymn SET name = ?, updated_at = ? WHERE id = ?',
      [safeName, now, id],
    );
    LogService.instance.info(
      LogTag.playlist,
      '重命名个人歌单',
      detail: '歌单ID: $id\n新名称: $safeName\n更新时间: $now',
    );
  }

  /// 删除歌单
  void deletePlaylist(int id) {
    final before = getPlaylistById(id);
    if (before == null) {
      // 入参防御（v1.8.0）：id 不存在仅告警（DELETE 本身幂等，仍执行）
      LogService.instance.warning(
        LogTag.playlist,
        '删除歌单：歌单不存在（忽略）',
        detail: '歌单ID: $id',
      );
    }
    _db.execute('DELETE FROM playlist_hymn WHERE id = ?', [id]);
    LogService.instance.info(
      LogTag.playlist,
      '删除个人歌单',
      detail: before == null
          ? '歌单ID: $id（删除前未能读取到歌单信息）'
          : '歌单ID: $id\n歌单名称: ${before.name}\n'
              '诗歌数量: ${before.hymns.length}\n成员明细: ${Playlist.hymnsToJson(before.hymns)}',
    );
  }

  // ---------- 工具 ----------

  /// sqlite3 的 Row 即实现 Map<String, Object?>，此处仅在需要时转为普通 Map
  Map<String, Object?> _rowToMap(Row row) => Map<String, Object?>.from(row);

  // ---------- 简谱网格（jianpu_score / jianpu_row / jianpu_cell） ----------
  //
  // 数据来源（2026-09-22 定稿）：`tools/import_apk_csv.py` 把第三方 TJC 赞美诗 APK 的
  // 474 份 `assets/NNN.csv` 谱面**网格**导入本库 —— 列 = 拍点，音符 / 记号 /
  // 小节线 / 歌词音节同列对齐（详见 docs/knowledge/TJC_APK_JIANPU_RENDER.md）。
  // 旧的 PDF 抽取管线（`hymn_score*` / `hymn_codepoint_map`）已停用且数据已删除。

  /// 简谱三表是否存在（老库/空库没有）
  bool get hasJianpuTables {
    if (_jianpuChecked) return _hasJianpu;
    _jianpuChecked = true;
    try {
      final rows = _db.select(
          "SELECT name FROM sqlite_master WHERE type='table' AND name IN "
          "('jianpu_score','jianpu_row','jianpu_cell')");
      _hasJianpu = rows.length == 3;
    } catch (_) {
      _hasJianpu = false;
    }
    return _hasJianpu;
  }

  bool _jianpuChecked = false;
  bool _hasJianpu = false;

  /// 装载一首诗的简谱网格（无表/无数据 → [JianpuScore.empty]）
  ///
  /// 单元格按 `line_no` 分组、按列号稀疏存放；空单元格与「被小节线跨行覆盖」
  /// 的占位格不入库（渲染层按 `barline` 的 `rowspan` 自行补画竖线）。
  ///
  /// [firstVoiceOnly]：四部合唱谱（S,A,词,T,B）只取**第一声部**（女高/主旋律）
  /// + 歌词行 —— 「曲谱」模式使用（用户 2026-09-23 红框口径）；
  /// false = 全声部（组件快照/自测用）。
  JianpuScore loadJianpuScore(String hymnNumber, {bool firstVoiceOnly = false}) {
    if (!hasJianpuTables) return JianpuScore.empty;

    final cells = <int, Map<int, JianpuCell>>{};
    for (final r in _db.select(
        'SELECT line_no, col, kind, sym, degree, accidental, dot_len, octave,'
        ' dots, beams, fermata, rowspan, text FROM jianpu_cell'
        ' WHERE hymn_number = ? ORDER BY line_no, col',
        [hymnNumber])) {
      final ln = (r['line_no'] as int?) ?? 0;
      final col = (r['col'] as int?) ?? 0;
      cells.putIfAbsent(ln, () => {})[col] = JianpuCell(
        col: col,
        kind: cellKindOf((r['kind'] as String?) ?? ''),
        sym: (r['sym'] as String?) ?? '',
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

    final rows = <JianpuRow>[];
    for (final r in _db.select(
        'SELECT line_no, block_no, kind, stanza_no, col_count FROM jianpu_row'
        ' WHERE hymn_number = ? ORDER BY line_no',
        [hymnNumber])) {
      final ln = (r['line_no'] as int?) ?? 0;
      rows.add(JianpuRow(
        lineNo: ln,
        blockNo: (r['block_no'] as int?) ?? 0,
        kind: rowKindOf((r['kind'] as String?) ?? ''),
        colCount: (r['col_count'] as int?) ?? 0,
        stanzaNo: r['stanza_no'] as int?,
        cells: cells[ln] ?? const {},
      ));
    }
    if (rows.isEmpty) return JianpuScore.empty;

    var source = '';
    var stanzas = 0;
    for (final r in _db.select(
        'SELECT source, stanza_count FROM jianpu_score WHERE hymn_number = ?',
        [hymnNumber])) {
      source = (r['source'] as String?) ?? '';
      stanzas = (r['stanza_count'] as int?) ?? 0;
    }
    return JianpuScore.build(
      hymnNumber: hymnNumber,
      source: source,
      rows: rows,
      stanzaCount: stanzas,
      firstVoiceOnly: firstVoiceOnly,
    );
  }

  void dispose() {
    _db.dispose();
  }
}
