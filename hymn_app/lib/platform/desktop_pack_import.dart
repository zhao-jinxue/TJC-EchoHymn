import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;

import '../services/app_paths.dart';
import '../services/log_service.dart';
import 'pack_import.dart';

/// Windows（桌面）侧的数据导入 / 素材自检 —— **纯 Dart 实现，无平台通道**
///
/// | 能力 | Android | Windows（本文件） |
/// | --- | --- | --- |
/// | 包来源 | 系统文件选择器（SAF，可多选） | 扫描安装包投放到 `%LOCALAPPDATA%\EchoHymn\packs\*.zip` |
/// | 解压 | Kotlin `ZipInputStream` 流式写盘 | 调系统 `C:\Windows\System32\tar.exe -xf` |
/// | 校验 | 逐文件 SHA-256 | 清单 `bytes` 逐文件核对（存在性 + 字节数） |
/// | 清单 | `files/pack_manifests/<name>.json` | `%LOCALAPPDATA%\EchoHymn\data\pack_manifests\<name>.json` |
///
/// 为什么用 `tar.exe` 而不是 `archive` 包：项目 `PUB_CACHE = E:\EchoHymn\external\pub-cache` 里没有该依赖，
/// 且 Windows 10 1803+ 自带 bsdtar（支持 zip）。包内路径本身已含 `Hymn_Downloads/` 前缀，
/// 因此 `-C <素材根>` 直接解压即得到 `<素材根>\Hymn_Downloads\<目录>\<文件>`。
///
/// **文案与分类口径完全复用** `pack_import.dart`（`importSummaryText` / `packKindsLabel` /
/// `PackCategoryReport`），保证 Windows 与 Android 提示语一字不差。
class DesktopPackImport {
  DesktopPackImport._();

  /// 包内清单文件名（与 `tools/build_android_media_packs.py` 一致，是 zip 的**第一个**条目）
  static const String manifestName = 'ECHOHYMN-MANIFEST.json';

  /// 清单副本目录名（相对素材根；与 Android 同结构）
  static const String manifestsDirName = 'pack_manifests';

  /// 素材目录名（相对素材根）
  static const String mediaDirName = 'Hymn_Downloads';

  /// 允许的扩展名（与 Android `packAllowed` 一致）
  static const Set<String> allowedExt = {'m4a', 'mp3', 'png'};

  /// 可识别的类别
  static const Set<String> knownKinds = {'scores', 'piano', 'vocal', 'chords'};

  /// 结果明细最多列多少条（与 Android 自检一致）
  static const int detailLimit = 20;

  // ---------------------------------------------------------------- 目录定位

  /// `%LOCALAPPDATA%\EchoHymn`（无 LOCALAPPDATA 时退 USERPROFILE / 当前目录）
  static String get userBase {
    final env = Platform.environment;
    final base = (env['LOCALAPPDATA'] ?? '').isNotEmpty
        ? env['LOCALAPPDATA']!
        : ((env['USERPROFILE'] ?? '').isNotEmpty
            ? env['USERPROFILE']!
            : Directory.current.path);
    return '$base${Platform.pathSeparator}EchoHymn';
  }

  /// 数据包投放目录（安装包在这里放 5 个 `*.zip`；也是「数据导入」的包来源）
  static String get packsRoot => '$userBase${Platform.pathSeparator}packs';

  /// 安装目录下的包目录（用户手工把 zip 放到 exe 同级 `packs\` 也认）
  static String get installPacksRoot {
    try {
      final exeDir = File(Platform.resolvedExecutable).parent.path;
      return '$exeDir${Platform.pathSeparator}packs';
    } catch (_) {
      return '';
    }
  }

  /// 当前可用的素材根（**用户目录优先、安装目录兜底**，与 `AppPaths.resolveAsset` 一致）
  static List<String> assetRoots() => <String>[
        if ((AppPaths.userAssetRoot ?? '').isNotEmpty) AppPaths.userAssetRoot!,
        if ((AppPaths.installAssetRoot ?? '').isNotEmpty)
          AppPaths.installAssetRoot!,
      ];

  /// 导入的**写入目标**：用户目录（安装目录在 `Program Files` 下只读）
  static String? get writableRoot {
    final root = AppPaths.userAssetRoot;
    return (root == null || root.isEmpty) ? null : root;
  }

  // ---------------------------------------------------------------- 包扫描

  /// 扫描 [packsRoot] + 安装目录 `packs\` 下的 `*.zip`（同名只取第一个）
  ///
  /// [manifestsRoot] 用于判断「该包是否已导入过」（读 `pack_manifests/<name>.json`），
  /// 默认取用户目录素材根。
  static List<DesktopPack> listPacks({String? manifestsRoot}) {
    final manifestDir = manifestsRoot ?? writableRoot ?? '';
    final seen = <String>{};
    final packs = <DesktopPack>[];
    for (final dir in <String>[packsRoot, installPacksRoot]) {
      if (dir.isEmpty) continue;
      final folder = Directory(dir);
      if (!folder.existsSync()) continue;
      List<FileSystemEntity> items;
      try {
        items = folder.listSync(followLinks: false);
      } catch (e) {
        LogService.instance
            .warning(LogTag.lib, '扫描数据包目录失败', detail: '$dir\n原因: $e');
        continue;
      }
      for (final item in items) {
        if (item is! File) continue;
        final base = _baseName(item.path);
        if (!base.toLowerCase().endsWith('.zip')) continue;
        final name = base.substring(0, base.length - 4);
        if (name.isEmpty || !seen.add(name.toLowerCase())) continue;
        var size = 0;
        try {
          size = item.lengthSync();
        } catch (_) {}
        final imported = manifestDir.isNotEmpty &&
            File('$manifestDir${Platform.pathSeparator}$manifestsDirName'
                    '${Platform.pathSeparator}${_safeManifestName(name)}.json')
                .existsSync();
        packs.add(DesktopPack(
          path: item.path,
          name: name,
          sizeBytes: size,
          imported: imported,
        ));
      }
    }
    packs.sort((a, b) => a.name.compareTo(b.name));
    return packs;
  }

  // ---------------------------------------------------------------- 数据导入

  /// 按顺序导入多个包；[onProgress] 复用 Android 的进度模型
  ///
  /// 任一包失败**不中断**其余包（与 Android 多选行为一致），结果里带上首个错误原因。
  static Future<PackImportResult> importPacks({
    required List<DesktopPack> packs,
    required String targetRoot,
    void Function(PackImportProgress)? onProgress,
  }) async {
    var accepted = 0;
    var rejected = 0;
    var failed = 0;
    String? firstError;
    final kinds = <String>[];

    for (var i = 0; i < packs.length; i++) {
      final pack = packs[i];
      onProgress?.call(PackImportProgress(
        processed: 0,
        accepted: accepted,
        rejected: rejected,
        packIndex: i,
        packCount: packs.length,
      ));
      final tally = await _importOne(
        pack,
        targetRoot,
        (processed) => onProgress?.call(PackImportProgress(
          processed: processed,
          accepted: accepted + processed,
          rejected: rejected,
          packIndex: i,
          packCount: packs.length,
        )),
      );
      accepted += tally.accepted;
      rejected += tally.rejected;
      failed += tally.failed;
      if (tally.kind.isNotEmpty && !kinds.contains(tally.kind)) {
        kinds.add(tally.kind);
      }
      if (tally.error != null && firstError == null) firstError = tally.error;
      LogService.instance.info(
        LogTag.action,
        '数据包导入：${pack.name}',
        detail: '导入 ${tally.accepted} / 规则外丢弃 ${tally.rejected} / '
            '失败 ${tally.failed} / 清单 ${tally.verified ? '有' : '无'}'
            '${tally.kind.isEmpty ? '' : ' / 类别 ${tally.kind}'}'
            '${tally.error == null ? '' : ' / 错误 ${tally.error}'}',
      );
    }

    return PackImportResult(
      accepted: accepted,
      rejected: rejected,
      failed: failed,
      // 桌面按「存在性 + 字节数」核对（用户 2026-12-11 定），不做 SHA-256
      verified: false,
      kinds: kinds,
      error: firstError,
    );
  }

  /// 单个包：**整包校验通过才解压**（规则外文件不落盘）
  static Future<_PackTally> _importOne(
    DesktopPack pack,
    String targetRoot,
    void Function(int processed) onProgress,
  ) async {
    final tar = _tarExe();
    if (tar == null) {
      return const _PackTally(
        failed: 1,
        error: r'系统缺少 tar.exe（Windows 10 1803 及以上自带，'
            r'请检查 C:\Windows\System32\tar.exe）',
      );
    }

    // 1) 列条目 + 规则校验（tar 输出可能被转成本地代码页 → 只用 ASCII 判据）
    final listing = await _run(tar, ['-tf', pack.path]);
    if (listing.code != 0) {
      return _PackTally(
        failed: 1,
        error: '无法读取压缩包（tar 退出码 ${listing.code}）'
            '${_tailText(listing.err)}',
      );
    }
    var files = 0;
    var invalid = 0;
    final samples = <String>[];
    for (final raw in const LineSplitter().convert(listing.out)) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (line.endsWith('/')) continue; // 目录条目
      final normalized = _stripDotSlash(line);
      if (normalized == manifestName) continue; // 清单本身
      // 注意：这里是 `tar -tf` 的字节保真视图 → **不归一化分隔符**
      if (!desktopPackEntryAllowed(normalized, normalizeSeparators: false)) {
        invalid++;
        if (samples.length < 3) samples.add(normalized);
        continue;
      }
      files++;
    }
    if (invalid > 0) {
      return _PackTally(
        rejected: invalid,
        error: '包内有 $invalid 个文件不符合目录 / 文件名规则，'
            '已整包跳过（未写入任何文件）'
            '${samples.isEmpty ? '' : '；例如：${samples.join(' ， ')}'}',
      );
    }

    // 2) 解压：包内路径已含 Hymn_Downloads/ 前缀 → 直接落到素材根
    try {
      Directory(targetRoot).createSync(recursive: true);
    } catch (e) {
      return _PackTally(failed: 1, error: '无法创建素材目录：$e');
    }
    final extract = await _run(tar, ['-xf', pack.path, '-C', targetRoot]);
    if (extract.code != 0) {
      return _PackTally(
        failed: 1,
        error: '解压失败（tar 退出码 ${extract.code}）'
            '${_tailText(extract.err)}',
      );
    }
    onProgress(files);

    // 3) 清单落到 pack_manifests/<包名>.json（与 Android 同结构），清掉解压出的原始清单
    var kind = '';
    var verified = false;
    final manifestFile =
        File('$targetRoot${Platform.pathSeparator}$manifestName');
    if (manifestFile.existsSync()) {
      try {
        final text =
            utf8.decode(manifestFile.readAsBytesSync(), allowMalformed: true);
        final map = json.decode(text);
        if (map is Map<String, dynamic>) {
          final rawName = (map['name'] as String?)?.trim() ?? '';
          final safe = _safeManifestName(rawName.isEmpty ? pack.name : rawName);
          final dir = Directory(
              '$targetRoot${Platform.pathSeparator}$manifestsDirName');
          dir.createSync(recursive: true);
          File('${dir.path}${Platform.pathSeparator}$safe.json')
              .writeAsStringSync(text);
          verified = true;
          final k = (map['kind'] as String?)?.trim() ?? '';
          if (knownKinds.contains(k)) kind = k;
        }
      } catch (e) {
        LogService.instance
            .warning(LogTag.action, '数据包清单读取失败（不影响素材落盘）', detail: '$e');
      }
      try {
        manifestFile.deleteSync();
      } catch (_) {}
    }

    return _PackTally(accepted: files, verified: verified, kind: kind);
  }

  // ---------------------------------------------------------------- 素材自检

  /// 读 `pack_manifests/*.json` → 存在性 + 字节数核对 → 按**数据包类别**分类
  ///
  /// 核对范围覆盖**两个素材根**（用户目录 + 安装目录兜底），因此老用户把素材装在
  /// 安装目录时也能自检通过。
  ///
  /// **类别归属按清单 `kind`（2026-12-12）**：不能按文件名归类 —— 缺口互补的替代音源
  /// 会让口径错位（`249_人聲版` 打进钢琴包、9 首 `鋼琴版` 打进人声包，按文件名算
  /// 会虚报「钢琴缺 1、人声缺 9」，而实际一个文件都不缺）。
  static Future<PackVerifyReport> verifyInstalled({List<String>? roots}) async {
    final useRoots = roots ?? assetRoots();
    // 不按路径去重：同一文件可以同时属于两个包（互补音源），两个类别的「应有」都要算它
    final entries = <DesktopPackEntry>[];
    for (final root in useRoots) {
      final dir = Directory('$root${Platform.pathSeparator}$manifestsDirName');
      if (!dir.existsSync()) continue;
      List<FileSystemEntity> files;
      try {
        files = dir.listSync(followLinks: false);
      } catch (_) {
        continue;
      }
      for (final f in files) {
        if (f is! File || !f.path.toLowerCase().endsWith('.json')) continue;
        try {
          final map = json
              .decode(utf8.decode(f.readAsBytesSync(), allowMalformed: true));
          if (map is! Map<String, dynamic>) continue;
          final list = map['files'];
          if (list is! List) continue;
          // 该包整体一个类别（`scores` / `piano` / `vocal`）；缺失时回退按文件名
          final packKind = (map['kind'] as String?)?.trim() ?? '';
          for (final item in list) {
            if (item is! Map) continue;
            final path = (item['path'] as String?)?.trim() ?? '';
            if (path.isEmpty) continue;
            final bytes = item['bytes'];
            final kind = DesktopPackImport.knownKinds.contains(packKind)
                ? packKind
                : (desktopPackCategoryOf(path) ?? '');
            if (kind.isEmpty) continue;
            entries.add(DesktopPackEntry(
              path: path.replaceAll('\\', '/'),
              kind: kind,
              bytes: bytes is int ? bytes : null,
              sha256: (item['sha256'] as String?)?.trim(),
            ));
          }
        } catch (e) {
          LogService.instance.warning(LogTag.action, '自检：清单解析失败',
              detail: '${f.path}\n原因: $e');
        }
      }
    }

    // 清单：路径 → 该路径所属的类别集合（互补音源会同时属于两类）
    final kindsByPath = <String, Set<String>>{};
    for (final e in entries) {
      kindsByPath
          .putIfAbsent(e.path.toLowerCase(), () => <String>{})
          .add(e.kind);
    }

    // 「现有」统计：磁盘上的文件先按**清单 kind** 归属；不在任何清单里的文件
    // 才退回按文件名规则。跨素材根按「类别 + 相对路径」去重（升级安装会两边各存一份）。
    final counted = <String>{};
    for (final root in useRoots) {
      final media = Directory('$root${Platform.pathSeparator}$mediaDirName');
      if (!media.existsSync()) continue;
      try {
        for (final f in media.listSync(recursive: true, followLinks: false)) {
          if (f is! File) continue;
          final base = _baseName(f.path);
          if (base.endsWith('.tmp')) continue;
          final rel = _relativeTo(root, f.path).replaceAll('\\', '/');
          final key = rel.toLowerCase();
          final kinds = kindsByPath[key] ??
              <String>{
                if (desktopPackCategoryOf(base) case final fallback?) fallback,
              };
          for (final kind in kinds) {
            counted.add('$kind|$key');
          }
        }
      } catch (e) {
        LogService.instance.warning(LogTag.action, '自检：统计实体文件失败',
            detail: '$root\n原因: $e');
      }
    }
    final presentByCat = tallyPresentByKind(counted);

    return buildPackVerifyReport(
      entries: entries,
      presentByCat: presentByCat,
      roots: useRoots,
      exists: (p) {
        try {
          return File(p).existsSync();
        } catch (_) {
          return false;
        }
      },
      sizeOf: (p) {
        try {
          return File(p).lengthSync();
        } catch (_) {
          return -1;
        }
      },
    );
  }


  // ---------------------------------------------------------------- 进程调用

  static String? _tarExe() {
    final sysRoot = (Platform.environment['SystemRoot'] ?? r'C:\Windows');
    final path = '$sysRoot${Platform.pathSeparator}System32'
        '${Platform.pathSeparator}tar.exe';
    try {
      return File(path).existsSync() ? path : null;
    } catch (_) {
      return null;
    }
  }

  /// 运行 tar：**按字节收集输出**，列表用 latin1（字节保真视图）返回
  ///
  /// 为什么不用 UTF-8 解码：Windows 上 bsdtar 把非 ASCII 名字转成**本地代码页**
  /// （中文系统 GBK）。若按 UTF-8 解码，GBK 的双字节序列会和后面的 ASCII
  /// （`_` / `/` / 数字）拼成一个字符 → 路径规则判定误判（实测真实包 948 条里有
  /// 8 条被误拒）。latin1 把每个字节映射成一个码点，ASCII 字符**原样保留**，
  /// 因此前缀 / 扩展名 / 编号这些 ASCII 判据永远可靠。
  static Future<({int code, String out, String err})> _run(
    String exe,
    List<String> args,
  ) async {
    final process = await Process.start(exe, args, runInShell: false);
    final outBuf = BytesBuilder(copy: false);
    final errBuf = BytesBuilder(copy: false);
    final outDone = process.stdout.listen(outBuf.add).asFuture<void>();
    final errDone = process.stderr.listen(errBuf.add).asFuture<void>();
    final code = await process.exitCode;
    await Future.wait<void>([outDone, errDone]);
    return (
      code: code,
      out: latin1.decode(outBuf.takeBytes()),
      // 错误信息只用于提示（可能被转码，仅作线索）
      err: utf8.decode(errBuf.takeBytes(), allowMalformed: true),
    );
  }

  static String _tailText(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return '';
    final line = trimmed.split(RegExp(r'[\r\n]+')).last;
    return '；$line';
  }

  // ---------------------------------------------------------------- 小工具

  static String _baseName(String path) {
    final parts = path.split(RegExp(r'[/\\]'));
    return parts.isEmpty ? path : parts.last;
  }

  /// `path` 相对 `root` 的部分（用于跨根去重；不是同一根下就返回原路径）
  static String _relativeTo(String root, String path) {
    final prefix = root.endsWith(Platform.pathSeparator)
        ? root
        : '$root${Platform.pathSeparator}';
    return (path.length > prefix.length && path.startsWith(prefix))
        ? path.substring(prefix.length)
        : path;
  }

  /// 清单文件名：只保留 `[A-Za-z0-9._-]`（与 Android `saveManifest` 的过滤一致）
  static String _safeManifestName(String name) =>
      name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

  /// 去掉 `./` 前缀（**不动分隔符**：字节保真视图里的 `\` 可能是中文的尾字节）
  static String _stripDotSlash(String raw) {
    var p = raw.trim();
    while (p.startsWith('./')) {
      p = p.substring(2);
    }
    return p;
  }
}

/// 一个可导入的数据包（安装包投放到 `packs\` 的 zip）
class DesktopPack {
  const DesktopPack({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.imported,
  });

  /// 绝对路径
  final String path;

  /// 不含扩展名的包名（= 清单 `name`，如 `scores-all`）
  final String name;

  final int sizeBytes;

  /// 是否已导入过（`pack_manifests/<name>.json` 存在）
  final bool imported;

  String get fileName => '$name.zip';

  String get sizeLabel => formatPackSize(sizeBytes);
}

/// 清单里的一条记录（`path` / `kind` / `bytes` / `sha256`）
class DesktopPackEntry {
  const DesktopPackEntry({
    required this.path,
    required this.kind,
    this.bytes,
    this.sha256,
  });

  /// 包内（= 素材根下）相对路径，`/` 分隔
  final String path;

  /// 所属**数据包类别**（清单 `kind`：`scores` / `piano` / `vocal`）
  ///
  /// 同一路径可能同时出现在两个包（缺口互补的替代音源）→ 会出现两条 kind 不同的条目，
  /// 自检的「应有 / 现有」都按这个字段归类，而不是文件名。
  final String kind;

  final int? bytes;
  final String? sha256;
}

/// 体积 → 人类可读（`487.5 MB` / `2.80 GB`）
String formatPackSize(int bytes) {
  if (bytes >= 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '$bytes B';
}


/// 包内路径是否落在数据规则内
///
/// 判据与 Android `packAllowed` 对齐：`Hymn_Downloads/<目录>/<编号>_<类型>.<ext>`，
/// 拒绝 `..` / 绝对路径 / 盘符 / 不认识的扩展名。
///
/// **注意**：这里**不比对中文字样**（`简谱` / `鋼琴版` 等）——`tar -tf` 的输出是
/// 本地代码页字节（`_run` 用 latin1 转成「字节保真视图」），中文会变成乱码字符。
/// ASCII 判据（前缀 / 扩展名 / 编号）不受影响；类别判定交给清单（`kind`）与
/// [desktopPackCategoryOf]（自检时读的是真实文件名）。
///
/// [normalizeSeparators]：`true`（默认）把 `\` 当路径分隔符（对外 API 友好）；
/// 校验 `tar -tf` 的**字节保真视图**时必须传 `false` —— 中文名的本地代码页尾字节
/// 可能是 `0x5C`（`\`），归一化会凭空切出一段空路径（实测真实包 8 条被误拒）。
bool desktopPackEntryAllowed(
  String rawPath, {
  bool normalizeSeparators = true,
}) {
  var p = rawPath.trim();
  while (p.startsWith('./')) {
    p = p.substring(2);
  }
  if (normalizeSeparators) p = p.replaceAll('\\', '/');
  if (p.isEmpty) return false;
  if (p.startsWith('/')) return false;
  if (p.contains(':')) return false;
  if (p.contains('..')) return false;
  const prefix = '${DesktopPackImport.mediaDirName}/';
  if (!p.startsWith(prefix)) return false;
  final rest = p.substring(prefix.length);
  final segments = rest.split('/');
  if (segments.length < 2) return false; // 必须落在子目录内
  for (final s in segments) {
    if (s.isEmpty) return false;
  }
  final fileName = segments.last;
  final dot = fileName.lastIndexOf('.');
  if (dot <= 0) return false;
  final ext = fileName.substring(dot + 1).toLowerCase();
  if (!DesktopPackImport.allowedExt.contains(ext)) return false;
  // 编号取第 1 组（`274_b` 的 `_b` 是 DB 里独立的曲目编号，不能丢）
  return RegExp(r'^([0-9]+(_b)?)_').hasMatch(fileName);
}

/// 文件 → 类别（`scores` / `piano` / `vocal`；不认识返回 `null`）
///
/// 与 Android `categoryOf` 同一口径：扫描图看 `简谱 / 五线谱`，
/// 音频看 `鋼琴版` / `人聲版`·`合唱`（合唱分部版也归人声，口径 659 = 人声全量）。
String? desktopPackCategoryOf(String pathOrName) {
  final parts = pathOrName.split(RegExp(r'[/\\]'));
  final name = parts.isEmpty ? pathOrName : parts.last;
  if (name.isEmpty) return null;
  final dot = name.lastIndexOf('.');
  final ext = dot <= 0 ? '' : name.substring(dot + 1).toLowerCase();
  if (ext == 'png') {
    // 2026-12-21：和弦谱（`<编号>_和弦.png` / `_和弦_2.png`）
    if (name.contains('和弦')) return 'chords';
    return (name.contains('简谱') || name.contains('五线谱')) ? 'scores' : null;
  }
  if (ext == 'm4a' || ext == 'mp3') {
    if (name.contains('鋼琴版')) return 'piano';
    if (name.contains('人聲版') || name.contains('合唱')) return 'vocal';
  }
  return null;
}


/// 纯函数：`类别|相对路径` 集合 → 「类别 → 现有文件数」
///
/// 键里带类别，因此同一文件同时属于两个包时（互补音源）**两个类别各算一次** ——
/// 这正是「完整版应有」的口径（钢琴 474、人声 659 含 7 首 `鋼琴版`）。
/// 键里带相对路径，因此跨素材根（用户目录 + 安装目录）不会重复计数。
Map<String, int> tallyPresentByKind(Iterable<String> kindPathKeys) {
  final out = <String, int>{};
  for (final key in kindPathKeys) {
    final sep = key.indexOf('|');
    if (sep <= 0 || sep == key.length - 1) continue;
    final kind = key.substring(0, sep);
    out[kind] = (out[kind] ?? 0) + 1;
  }
  return out;
}

/// 自检分类口径：`类别 → 完整版应有文件数`
///
/// 数值与 Android `CATEGORY_META` 完全一致（**改数据包口径必须两边同步**）：
/// - 扫描图 **948** = 474 首 × （简谱 + 五线谱），单包 `scores-all`
/// - 钢琴音频 **474** = `piano-0-237` + `piano-238-474`
/// - 人声音频 **769** = `vocal-part1` 486 + `vocal-part2` 283（**全量**：人聲版 +
///   四部合唱版 + 四部合唱-1~4部版 + 7 首鋼琴音源替代，同曲内容去重后；
///   2026-12-27 官网新增 22 首四部合唱类 5 条音频 → 659 → 769）；
///   其中**可播**只有 474 条（合唱分部版不进可播白名单）
/// - 和弦谱 **472** = 单包 `chords-all`（每首 1 张；8 首占 2 页的已上下拼成一张）
///   —— 2026-12-27 补：Windows 自检此前只列 3 类、漏和弦谱（Android `CATEGORY_META` 已有）
const Map<String, int> kDesktopPackExpectedCounts = {
  'scores': 948,
  'piano': 474,
  'vocal': 769,
  'chords': 472,
};

/// 纯函数：清单条目 + 各根目录的存在性/大小 → 分类自检报告（便于单测）
///
/// 判定顺序：**不存在 → 缺失**；**字节数不符 → 损坏**；否则算正常。
///
/// - `checked/ok/missing/corrupt` 按**唯一路径**计数（同一文件被两个包登记只核一次，
///   与「已校验 N 个文件」一致；实测全量 2080 条目去重后 2070）；
/// - `missing/corrupt` 归类时，该路径**属于哪几个类别就各记一次**
///   （替代音源缺失 → 钢琴和人声都缺）；
/// - [presentByCat] 由调用方按清单 `kind` 扫真实目录得到（见 `tallyPresentByKind`）。
PackVerifyReport buildPackVerifyReport({
  required List<DesktopPackEntry> entries,
  required Map<String, int> presentByCat,
  required List<String> roots,
  required bool Function(String absPath) exists,
  required int Function(String absPath) sizeOf,
  int detailLimit = DesktopPackImport.detailLimit,
}) {
  var checked = 0;
  var ok = 0;
  var missing = 0;
  var corrupt = 0;
  final details = <String>[];
  final missByCat = <String, int>{};
  final badByCat = <String, int>{};

  // 路径（小写） → 该路径所属的类别集合
  final kindsByPath = <String, Set<String>>{};
  for (final e in entries) {
    final rel = e.path.replaceAll('\\', '/');
    kindsByPath.putIfAbsent(rel.toLowerCase(), () => <String>{}).add(e.kind);
  }

  final seenPaths = <String>{};
  for (final entry in entries) {
    final rel = entry.path.replaceAll('\\', '/');
    final key = rel.toLowerCase();
    if (!seenPaths.add(key)) continue; // 同一文件被两个包登记 → 只核一次
    // 桌面统一 `\` 分隔（清单里是 `/`）
    final candidate = rel.replaceAll('/', Platform.pathSeparator);
    final abs = AppPaths.resolveInRoots(roots, candidate, exists);
    final kinds = kindsByPath[key] ?? <String>{entry.kind};
    checked++;
    if (!exists(abs)) {
      missing++;
      for (final kind in kinds) {
        missByCat[kind] = (missByCat[kind] ?? 0) + 1;
      }
      if (details.length < detailLimit) details.add('缺失：$rel');
      continue;
    }
    final expect = entry.bytes;
    if (expect != null && expect >= 0 && sizeOf(abs) != expect) {
      corrupt++;
      for (final kind in kinds) {
        badByCat[kind] = (badByCat[kind] ?? 0) + 1;
      }
      if (details.length < detailLimit) details.add('大小不符：$rel');
      continue;
    }
    ok++;
  }

  final categories = <PackCategoryReport>[
    for (final kind in const ['scores', 'piano', 'vocal', 'chords'])
      PackCategoryReport(
        kind: kind,
        expected: kDesktopPackExpectedCounts[kind] ?? 0,
        present: presentByCat[kind] ?? 0,
        missing: missByCat[kind] ?? 0,
        corrupt: badByCat[kind] ?? 0,
      ),
  ];

  return PackVerifyReport(
    checked: checked,
    ok: ok,
    missing: missing,
    corrupt: corrupt,
    details: details,
    categories: categories,
  );
}

/// 单包导入计数（内部用）
class _PackTally {
  const _PackTally({
    this.accepted = 0,
    this.rejected = 0,
    this.failed = 0,
    this.verified = false,
    this.kind = '',
    this.error,
  });

  final int accepted;
  final int rejected;
  final int failed;
  final bool verified;
  final String kind;
  final String? error;
}

