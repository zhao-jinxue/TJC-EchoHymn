import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'log_service.dart';

/// 应用数据与资源路径解析
///
/// ## 两个「根」的分工（2026-12-11 起）
///
/// | 根 | 位置 | 用途 |
/// | --- | --- | --- |
/// | `_dataRoot`（DB 根） | 沿用旧逻辑（exe 同级/向上查找 `data`，移动端应用支持目录） | **数据库** `tjc_hymn.db` |
/// | [userAssetRoot] | 桌面：`%LOCALAPPDATA%\EchoHymn\data` | **素材**（数据导入写这里；安装包解包也到这里） |
/// | [installAssetRoot] | 桌面：exe 同级 `data`（安装目录，普通权限**只读**） | 素材**兜底**（老版本已装在这里的数据继续可读） |
///
/// 为什么分开：Windows 装到 `Program Files` 时安装目录不可写，而「数据导入」
/// 必须能落盘 → 素材改落到用户目录；`resolveAsset` 按「用户目录优先、安装目录兜底」
/// 查找，老用户已装在安装目录的素材**行为零变化**。
class AppPaths {
  static String? _dataRoot;
  static String? databasePath;

  /// 桌面：用户名下的素材根（`%LOCALAPPDATA%\EchoHymn\data`，可写）
  static String? userAssetRoot;

  /// 桌面：安装目录的素材根（exe 同级 `data`，只读兜底）
  static String? installAssetRoot;

  /// 初始化：定位数据根目录
  static Future<void> init() async {
    if (_dataRoot != null) return;

    if (!isMobile) {
      installAssetRoot = _locateDesktopDataRoot();
      userAssetRoot = _userDataRoot();
      final found = installAssetRoot;
      if (found != null) {
        _dataRoot = found;
        databasePath = '$_dataRoot/tjc_hymn.db';
        LogService.instance.info(
          LogTag.lib,
          '数据根目录定位（桌面向上查找）',
          detail: 'DB: $databasePath\n'
              '素材（用户目录，可写）: $userAssetRoot\n'
              '素材（安装目录，兜底）: $installAssetRoot',
        );
        return;
      }
    }

    try {
      final dir = await getApplicationSupportDirectory();
      _dataRoot = dir.path;
      databasePath = '$_dataRoot/tjc_hymn.db';
      LogService.instance
          .info(LogTag.lib, '数据根目录定位（应用支持目录）', detail: databasePath);
    } catch (e) {
      _dataRoot = Directory.current.path;
      databasePath = '$_dataRoot/data/tjc_hymn.db';
      LogService.instance.warning(
        LogTag.lib,
        '数据根目录定位失败，回退当前工作目录',
        detail: '$databasePath\n原因: $e',
      );
    }
  }

  static bool get isMobile =>
      !Platform.isWindows && !Platform.isLinux && !Platform.isMacOS;

  static String? get dataRoot => _dataRoot;

  /// 资源根目录（Hymn_Downloads 的父目录）
  static String get assetRoot => _dataRoot ?? '';

  /// 桌面：用户名下的可写素材根 `…\EchoHymn\data`
  ///
  /// 取 `LOCALAPPDATA`（无则退 `USERPROFILE`）；Android/iOS 不用（返回 `_dataRoot`）。
  static String _userDataRoot() {
    final env = Platform.environment;
    final base = (env['LOCALAPPDATA'] ?? '').isNotEmpty
        ? env['LOCALAPPDATA']!
        : ((env['USERPROFILE'] ?? '').isNotEmpty
            ? env['USERPROFILE']!
            : Directory.current.path);
    return '$base${Platform.pathSeparator}EchoHymn'
        '${Platform.pathSeparator}data';
  }

  /// 纯函数：按顺序在多个素材根里找**存在**的文件
  ///
  /// - 命中第一个存在的 → 返回它的绝对路径；
  /// - 都不存在 → 返回**第一个根**的候选路径（调用方按「文件不存在」处理，
  ///   但错误信息里给出的是用户目录，便于定位「素材没导入」）。
  ///
  /// 抽成纯函数是为了单测（`test/app_paths_test.dart` 注入 `exists`，不依赖真实文件系统）。
  static String resolveInRoots(
    List<String> roots,
    String relative,
    bool Function(String path) exists,
  ) {
    if (roots.isEmpty) return relative;
    String? first;
    for (final root in roots) {
      if (root.isEmpty) continue;
      final candidate = '$root${Platform.pathSeparator}$relative';
      first ??= candidate;
      if (exists(candidate)) return candidate;
    }
    return first ?? relative;
  }

  /// 将数据库相对路径（Linux 风格 `/` 分隔）解析为平台绝对路径
  ///
  /// 桌面：**用户目录优先、安装目录兜底**（见类注释）；
  /// 移动端：单一根（应用私有目录）。
  static String resolveAsset(String relative) {
    if (relative.isEmpty) return '';
    if (relative.contains(':\\')) return relative;
    if (relative.startsWith('file:')) return relative;

    String cleaned = relative.replaceFirst(RegExp(r'^\.?/'), '');
    if (Platform.isWindows) {
      cleaned = cleaned.replaceAll('/', '\\'); // Linux 分隔符 → Windows
    }

    if (!isMobile) {
      final roots = <String>[
        if ((userAssetRoot ?? '').isNotEmpty) userAssetRoot!,
        if ((installAssetRoot ?? '').isNotEmpty) installAssetRoot!,
        if ((_dataRoot ?? '').isNotEmpty) _dataRoot!,
      ];
      return resolveInRoots(roots, cleaned, (p) {
        try {
          return File(p).existsSync();
        } catch (_) {
          return false;
        }
      });
    }
    return '$assetRoot${Platform.pathSeparator}$cleaned';
  }

  /// 从当前目录向上查找 data/ 目录（最多 12 层）
  ///
  /// **判据**：只接受「含 `tjc_hymn.db` 的 data/ 目录」——Flutter Windows 构建产物
  /// 的 `data/` 是引擎资产目录（flutter_assets/icudtl.dat，无数据库），不能当作数据根。
  ///
  /// **发布包禁向上**：当前目录名以 `echohymn_win_` 开头（发布包目录）时，数据只允许
  /// 位于 exe 同级 `data/`，不再向上查找——否则发布包内删除数据库后会向上穿透到
  /// 仓库根误命中开发旧库（UI 测试 K12/K13）。
  static String? _locateDesktopDataRoot() {
    var dir = Directory.current;
    final dirName = dir.path.split(Platform.pathSeparator).last;
    final isBundleDir = dirName.startsWith('echohymn_win_');
    for (var i = 0; i < 12; i++) {
      final candidate = '${dir.path}${Platform.pathSeparator}data';
      if (File('$candidate${Platform.pathSeparator}tjc_hymn.db').existsSync()) {
        return candidate;
      }
      if (isBundleDir) return null; // 发布包内禁止向上查找
      final parent = dir.parent;
      if (parent.path == dir.path) break;
      dir = parent;
    }
    return null;
  }
}
