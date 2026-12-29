import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'log_service.dart';

/// 应用状态持久化：记住上次选择（锚点 = 当前播放/选择的诗歌及其上下文）
///
/// v1.0.4：存储位置从 `%APPDATA%\com.example\echo_hymn\shared_preferences.json`
/// 改为 **echo_hymn.exe 同级目录下的 `state.json`**（便携，随程序一起拷贝）。
///
/// 移动端（2026-10-24）：`Platform.resolvedExecutable` 指向系统进程路径
/// （写不进去 → 状态永远保存不了），改用应用私有目录，见 [ensurePath]。
///
/// 容错：文件不存在/损坏时返回默认状态，绝不抛出导致启动失败。
class AppStateService {
  static const _fileName = 'state.json';

  /// 状态文件所在目录（由 [ensurePath] 初始化）
  static String? _dir;

  /// 初始化状态目录（幂等）。
  ///
  /// **移动端必须在 `load()` 之前 `await` 一次**；桌面端可选（未初始化时回退
  /// exe 同级目录）。
  static Future<void> ensurePath() async {
    if (_dir != null) return;
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        _dir = (await getApplicationSupportDirectory()).path;
        return;
      } catch (_) {
        // 落到下面的桌面逻辑（极端情况：插件不可用）
      }
    }
    try {
      _dir = File(Platform.resolvedExecutable).parent.path;
    } catch (_) {
      _dir = Directory.current.path;
    }
  }

  /// 全局共享实例（跨模块单键更新时共用同一串行写队列）
  static final AppStateService shared = AppStateService();

  /// **仅单元测试用**：直接指定状态目录（跳过 `path_provider`），
  /// 传 `null` 复位为「未初始化」。生产代码不调用。
  static void debugSetDirForTest(String? dir) {
    _dir = dir;
  }

  /// **仅单元测试用**：等待当前写队列全部落盘。
  static Future<void> debugFlushWritesForTest() => _writeChain;

  /// **进程级**写队列（static）：所有实例共用一条串行链。
  ///
  /// 2026-11-26（P0-A05）：原队列是**实例字段**——`main.dart` 里的
  /// `AppStateService()` 与界面里的 `AppStateService.shared` 各持一条链，
  /// 并发写同一个 `state.json.tmp`；rename 失败的回退分支又会「先删主文件
  /// 再 rename」，于是 `state.json` 在启动后被整个删掉（数据丢失）。
  static Future<void> _writeChain = Future.value();

  /// rename 重试次数：全部失败即**放弃本次写入**（绝不动已存在的 state.json）
  static const int _renameAttempts = 3;

  /// 状态文件路径（桌面 = exe 同级；移动端 = 应用私有目录）
  static String get _statePath => _dir == null
      ? _fileName
      : '$_dir${Platform.pathSeparator}$_fileName';

  /// 本次写入专用的临时文件名：`state.json.<pid>_<microseconds>.tmp`
  ///
  /// **必须唯一**：固定 `state.json.tmp` 时，双引擎 / 双 isolate 并发写会互相
  /// 覆盖、互相消费对方刚写好的临时文件（同类问题见 [DbBootstrap]）。
  static String get _uniqueTmpPath =>
      '$_statePath.${pid}_${DateTime.now().microsecondsSinceEpoch}.tmp';

  /// 原子落盘：写唯一临时文件 → rename 覆盖目标。
  ///
  /// **失败绝不删除已存在的目标文件**：宁可本次不写（保留旧状态），也不能把
  /// `state.json` 变成「不存在」（P0-A05 的教训）。
  static Future<void> _writeAtomically(String json) async {
    final target = File(_statePath);
    final tmp = File(_uniqueTmpPath);
    try {
      await tmp.writeAsString(json, flush: true);
    } catch (e) {
      LogService.instance.warning(
        LogTag.system,
        'state.json 临时文件写入失败（放弃本次写入，保留原文件）',
        detail: '$e',
      );
      await _deleteQuietly(tmp);
      return;
    }
    for (var attempt = 1; attempt <= _renameAttempts; attempt++) {
      try {
        // POSIX（Android/iOS/Linux/macOS）rename 原子覆盖；Windows 由 Dart
        // 内部转成覆盖式 MoveFileEx。
        await tmp.rename(target.path);
        return;
      } catch (e) {
        if (attempt >= _renameAttempts) {
          LogService.instance.warning(
            LogTag.system,
            'state.json 写入失败（保留原文件，放弃本次写入）',
            detail: '已重试 $attempt 次\n$e',
          );
          await _deleteQuietly(tmp);
          return;
        }
        // 并发写者可能正在 rename：短暂等待后重试（**不删目标文件**）
        await Future<void>.delayed(const Duration(milliseconds: 30));
      }
    }
  }

  /// 清理本次写入的临时文件（失败可忽略，不影响下次启动）
  static Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {
      // 忽略
    }
  }

  Future<void> saveAll({
    required String leftTab,
    required String subcategory,
    required String playlistName,
    required String hymnNumber,
    required String audioVersion,
    required String displayMode,
    required int playlistIndex,
    bool showLeft = false,
    bool showRight = false,
    String appTheme = '',
    String fontSizeLevel = '',
    /// 深色下谱面显示：'dim'（默认）/ 'original' / 'invert'（§3.10）
    String scoreDarkMode = 'dim',
    /// 歌词字号缩放系数（仅 Android；1.0 = 默认，范围 0.8~2.0）
    double lyricScale = 1.0,
    bool manualOnStart = true,
    bool lyricAutoMode = true,
    /// 自动播放（设置 → 播放；默认 true；2026-12-29）
    bool autoPlay = true,
    String closeAction = '',
  }) {
    final data = <String, Object>{
      'leftTab': leftTab,
      'subcategory': subcategory,
      'playlistName': playlistName,
      'hymnNumber': hymnNumber,
      'audioVersion': audioVersion,
      'displayMode': displayMode,
      'playlistIndex': playlistIndex,
      'showLeft': showLeft,
      'showRight': showRight,
      'appTheme': appTheme,
      'fontSizeLevel': fontSizeLevel,
      'scoreDarkMode': scoreDarkMode,
      'lyricScale': lyricScale,
      'manualOnStart': manualOnStart,
      'lyricAutoMode': lyricAutoMode,
      'autoPlay': autoPlay,
      'closeAction': closeAction,
    };
    // 排队执行（进程级串行），且异常不影响后续写入
    final json = const JsonEncoder.withIndent('  ').convert(data);
    _writeChain = _writeChain.then((_) => _writeAtomically(json)).catchError((_) {});
    return _writeChain;
  }

  /// 仅更新 manualOnStart 单键：读文件 → 改该键 → 原子写回。
  /// 挂接同一串行写队列，不影响其他字段（用户手册弹窗独立持久化用）。
  Future<void> updateManualOnStart(bool value) => _updateSingleKey('manualOnStart', value);

  /// 仅更新 `autoPlay` 单键（设置页「自动播放」开关即时落盘，2026-12-29）
  Future<void> updateAutoPlay(bool value) => _updateSingleKey('autoPlay', value);

  /// 单键更新（读 → 改 → 原子写回，挂同一串行写队列；不影响其它字段）
  Future<void> _updateSingleKey(String key, Object value) {
    _writeChain = _writeChain.then((_) async {
      final file = File(_statePath);
      Map<String, Object> data = {};
      if (await file.exists()) {
        try {
          final json = jsonDecode(await file.readAsString());
          if (json is Map<String, dynamic>) data = Map<String, Object>.from(json);
        } catch (_) {
          // 旧文件损坏：按空对象处理后补上本次键（M02 语义：不崩、回退默认）
        }
      }
      data[key] = value;
      const encoder = JsonEncoder.withIndent('  ');
      await _writeAtomically(encoder.convert(data));
    }).catchError((_) {});
    return _writeChain;
  }

  Future<AppState> load() async {
    try {
      final file = File(_statePath);
      if (!await file.exists()) {
        // 无状态文件 = 全新环境：返回默认状态（首次运行默认第 1 首、收起侧栏）。
        // 不再从旧版本 %APPDATA% shared_preferences.json 迁移——
        // 迁移逻辑已被旧版本（v1.0.4 前）完成使命；若继续迁移，
        // 会污染「首次启动 / 删除 state.json 后启动」的默认行为
        // （测试实测：删除 state.json 后从 Roaming 迁出旧状态导致
        //  恢复异常，见 UI 测试 A01/A03/A04/J04）。
        return _defaultState;
      }
      final text = await file.readAsString();
      final json = jsonDecode(text);
      if (json is! Map<String, dynamic>) return _defaultState;
      return AppState(
        leftTab: (json['leftTab'] as String?) ?? '',
        subcategory: (json['subcategory'] as String?) ?? '',
        playlistName: (json['playlistName'] as String?) ?? '',
        hymnNumber: (json['hymnNumber'] as String?) ?? '',
        audioVersion: (json['audioVersion'] as String?) ?? '',
        displayMode: (json['displayMode'] as String?) ?? '',
        playlistIndex: (json['playlistIndex'] as num?)?.toInt() ?? -1,
        showLeft: (json['showLeft'] as bool?) ?? false,
        showRight: (json['showRight'] as bool?) ?? false,
        appTheme: (json['appTheme'] as String?) ?? '',
        fontSizeLevel: (json['fontSizeLevel'] as String?) ?? '',
        scoreDarkMode: (json['scoreDarkMode'] as String?) ?? 'dim',
        lyricScale: (json['lyricScale'] as num?)?.toDouble() ?? 1.0,
        manualOnStart: (json['manualOnStart'] as bool?) ?? true,
        lyricAutoMode: (json['lyricAutoMode'] as bool?) ?? true,
        autoPlay: (json['autoPlay'] as bool?) ?? true,
        closeAction: (json['closeAction'] as String?) ?? '',
      );
    } catch (_) {
      return _defaultState;
    }
  }

  static const _defaultState = AppState(
    leftTab: '',
    subcategory: '',
    playlistName: '',
    hymnNumber: '',
    audioVersion: '',
    displayMode: '',
    playlistIndex: -1,
  );
}

class AppState {
  final String leftTab;
  final String subcategory;
  final String playlistName;
  final String hymnNumber;
  final String audioVersion;
  final String displayMode;

  /// 当前诗歌在播放列表中的位置索引（-1 表示未记录）
  final int playlistIndex;

  /// 左栏（歌单列表）是否展开
  final bool showLeft;

  /// 右栏（诗歌源考）是否展开
  final bool showRight;

  /// 当前配色 id（对应 [theme/app_palette.dart] 的 AppPalette.id；空串 = 默认）
  final String appTheme;

  /// 当前字号等级 id（对应 [theme/app_fonts.dart] 的 FontSizeLevel.id；空串 = 默认）
  final String fontSizeLevel;

  /// 启动时是否自动弹出用户手册（默认 true；手册底部勾选框控制）
  final bool manualOnStart;

  /// 歌词翻页模式：true=自动（跟随播放进度），false=手动（按钮翻页）
  final bool lyricAutoMode;

  /// 自动播放（设置 → 播放；默认 true；2026-12-29）
  final bool autoPlay;

  /// 关闭按钮行为：''=未选择（首次点击关闭时弹窗询问）、
  /// 'exit'=直接关闭、'tray'=最小化到系统托盘（v1.8.0）
  final String closeAction;

  /// 深色主题下**扫描谱面**的显示方式（`ANDROID_PLAN §3.10`）：
  /// `'dim'`（默认，原色 + 20% 黑遮罩）/ `'original'`（原色）/ `'invert'`（反色，实验）
  final String scoreDarkMode;

  /// 歌词字号缩放系数（**仅 Android**；1.0 = 默认，0.8~2.0，步进 0.15）
  final double lyricScale;

  const AppState({
    required this.leftTab,
    required this.subcategory,
    required this.playlistName,
    required this.hymnNumber,
    required this.audioVersion,
    required this.displayMode,
    required this.playlistIndex,
    this.showLeft = false,
    this.showRight = false,
    this.appTheme = '',
    this.fontSizeLevel = '',
    this.manualOnStart = true,
    this.lyricAutoMode = true,
    this.autoPlay = true,
    this.closeAction = '',
    this.scoreDarkMode = 'dim',
    this.lyricScale = 1.0,
  });
}
