import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemNavigator;

import '../app.dart';
import '../app_feature.dart';
import '../models/hymn.dart';
import '../models/playback_prefs.dart';
import '../services/app_state_service.dart';
import '../services/audio_handler.dart';
import '../services/audio_service.dart';
import '../services/chinese_convert_service.dart';
import '../services/log_service.dart';
import '../services/media_bootstrap.dart';
import '../services/media_capability_probe.dart';
import '../services/media_session.dart';
import '../services/sqlite_repository.dart';
import '../platform/window_controls.dart';
import '../theme/app_fonts.dart';
import '../theme/app_palette.dart';
import '../theme/lyric_scale.dart';
import '../theme/score_display_prefs.dart';
import '../widgets/hymn_display.dart';
import '../widgets/manual_launcher.dart';
import '../widgets/state_views.dart';
import '../widgets/system_bar_safe_panel.dart';
import '../widgets/panels/default_playlists_panel.dart';
import '../widgets/panels/hymn_list_panel.dart';
import '../widgets/panels/left_panel_base.dart';
import '../widgets/panels/my_playlists_panel.dart';
import '../widgets/user_manual_dialog.dart';

import 'search_page.dart';
import 'settings_page.dart';

/// 左侧栏视图模式
enum LeftTab { hymnList, defaultPlaylists, myPlaylists }

/// 桌面窗口能力（Windows 走通道 / Android 空实现，见 platform/window_controls.dart）

/// 基座画面物理像素尺寸（用户屏幕实际像素，不受 DPI 缩放影响）
const int kBaseWindowWidth = 850; // 基座宽度

/// 手机竖屏断点（dp）：宽度小于此值走移动壳（ANDROID_PLAN §3.1）。
/// 桌面最小客户区 850 宽，永不会落入此分支。
const double kMobileBreakpoint = 600;

/// 手机横屏 / 小平板的左栏常驻宽度（ANDROID_PLAN §3.0.6：600~839dp 左栏常驻 260dp）
const double kLandscapeLeftWidth = 260;
const int kBaseWindowHeight = 890; // 基座高度
const int kLeftPanelWidth = 350; // 歌单列表展开宽度（物理像素）
const int kRightPanelWidth = 600; // 诗歌源考展开宽度（物理像素）

/// 主界面：顶栏 + 左栏（三面板之一）+ 主内容区 + 右栏 + 底部状态栏
///
/// 本类是「协调者」：只负责
/// - 顶栏/主体/右栏/状态栏布局
/// - 左栏三 Tab 的切换与对应面板构建（面板各自持有显示/交互/恢复逻辑）
/// - 锚点状态保存（leftTab/诗歌/版本/歌词/播放列表位置）
/// - 播放来源状态同步（面板播放时回调）
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  SqliteRepository? _repo;
  AudioService? _audio;
  bool _initError = false;
  /// 与 ManualPrefs/手册勾选框单键更新**共用同一串行写队列**（shared 单例）——
  /// 各自实例会有独立 _writeChain，两条链并发写同一 state.json.tmp 时
  /// rename 冲突的 catch 分支可能误删主文件导致状态丢失
  final AppStateService _stateService = AppStateService.shared;

  // ---- 布局状态 ----
  // 默认收起两侧栏 = 基座画面（最简播放画面，窗口 850 宽）；
  // 需要歌单/源考时再展开（展开时窗口可手动加宽容纳）。
  bool _showLeft = false;

  /// 当前布局模式（桌面三栏 / 手机横屏双栏 / 手机竖屏单列）——仅变化时记日志
  String? _layoutMode;
  bool _showRight = false;

  // 窗口是否最大化（自定义标题栏「最大化/还原」按钮图标切换，native 推送）
  bool _windowMaximized = false;

  // 标题栏「换肤」按钮的锚点（弹出配色菜单定位用）
  final GlobalKey _themeButtonKey = GlobalKey();

  // 标题栏「字号」按钮的锚点（弹出字号菜单定位用）
  final GlobalKey _fontButtonKey = GlobalKey();

  /// 主内容区固定 GlobalKey（O07）：
  /// 手机竖屏（`Stack` → `Positioned.fill`）与横屏（`Stack` → `Row` → `Expanded`）
  /// 是**两套不同的父级结构**，旋屏时若没有 GlobalKey，`HymnDisplay` 的 Element
  /// 会被销毁重建 → 当前歌词节次（`_page`）丢失、回到第 1 节。加 GlobalKey 后
  /// Flutter 会把同一个 Element（连同 State）搬到新位置。
  final GlobalKey _displayKey = GlobalKey(debugLabel: 'hymnDisplay');

  // ---- 左栏视图状态 ----
  LeftTab _leftTab = LeftTab.hymnList;
  int _restoredPlaylistIndex = -1;

  // ---- 数据缓存（供状态保存/恢复判断来源） ----
  List<Hymn> _allHymns = const [];

  // ---- 播放来源（供保存 leftTab） ----
  String? _playSubcategory; // 当前播放来自默认歌单的二级目录
  String? _playPlaylistName; // 当前播放来自个人歌单名

  // 当前持久化值。**占位**：`_init()` 会用 `state.audioVersion` 或变体默认值
  // （`kDefaultAudioVersion`，vocal → 人聲版）覆盖；勿在此处写死版本口径（NG-11）。
  String _currentAudioVersion = '鋼琴版';
  String _currentDisplayMode = 'lyrics';

  /// 歌词翻页模式（true=自动跟随播放进度 / false=手动按钮翻页）
  bool _lyricAutoMode = true;

  /// 歌词字号缩放（**仅 Android**；1.0 默认，范围 0.8~2.0）
  double _lyricScale = 1.0;

  /// 关闭按钮行为：''=未选择（首次点击关闭时弹窗询问）、'exit'=直接关闭、
  /// 'tray'=最小化到系统托盘；持久化于 state.json `closeAction`（v1.8.0）
  String _closeAction = '';

  // 恢复锚点（传给左栏面板自动恢复）
  AppState? _anchor;

  @override
  void initState() {
    super.initState();
    LogService.instance.info(LogTag.ui, 'HomeScreen 初始化（initState）');
    WidgetsBinding.instance.addObserver(this);
    // 接收 native 推送的窗口最大化/还原状态（Android：空实现，不回调）
    WindowControls.instance.listenMaximizedChanged((zoomed) {
      if (mounted && zoomed != _windowMaximized) {
        setState(() => _windowMaximized = zoomed);
      }
    });
    // 导入完成 → 重新检测能力并刷新界面（免重启）
    MediaCapabilityProbe.importTick.addListener(_onImportTick);
    _init();
  }

  @override
  void dispose() {
    // 注销窗口事件回调：防止已销毁 State 被 handler 闭包滞留（泄漏），
    // 且应用退出流程中 native 不再向死对象推送最大化状态
    WindowControls.instance.disposeListener();
    MediaCapabilityProbe.importTick.removeListener(_onImportTick);
    WidgetsBinding.instance.removeObserver(this);
    _saveState(); // 关闭时保存
    _repo?.dispose();
    _audio?.dispose();
    LogService.instance.info(LogTag.system, 'HomeScreen 销毁（应用关闭）');
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      LogService.instance.info(LogTag.system, '应用生命周期变化: ${state.name}，保存状态');
      _saveState();
    }
  }

  /// 导入完成回调：重新检测能力 → `setState`（模式按钮 / 播放条 / 语义即时更新）
  Future<void> _onImportTick() async {
    if (_repo == null) return;
    // force: true —— 桌面也参与探测（导入的素材要立刻反映到界面）
    await MediaCapabilityProbe.detectAndApply(_allHymns, force: true);
    // 2026-12-30：导入素材后运行时形态可能由 lite 变成 piano/vocal/full →
    // 把媒体会话（通知 / 前台服务 / 蓝牙按键）补上，免重启生效。
    if (Platform.isAndroid && kHasAudio && kMediaHandler == null) {
      await ensureMediaSession();
      final h = kMediaHandler;
      if (h != null) {
        _audio?.attachMediaHandler(h);
        LogService.instance
            .info(LogTag.system, '素材导入后已接上媒体会话（通知栏/锁屏/蓝牙可控）');
      }
    }
    if (!mounted) return;
    setState(() {});
    LogService.instance.info(
      LogTag.ui,
      '素材导入后已刷新界面',
      detail: '能力: ${kAudioVariant.id} / 扫描图: ${AudioCapability.hasScores}',
    );
  }

  Future<void> _init() async {
    try {
      LogService.instance.info(LogTag.ui, 'HomeScreen 初始化数据中...');
      final repo = await SqliteRepository.open();
      final allHymns = repo.getAllHymns();
      // 2026-11-13：主体 APK 无内置素材 → 首启按前十首检测钢琴/人声/扫描图，
      // 据此决定 UI 形态（full / piano / vocal / lite）。桌面固定构建期变体。
      await MediaCapabilityProbe.detectAndApply(allHymns);
      // 2026-12-30：媒体会话按**运行时能力**初始化 —— 构建期若是 lite 等 flavor 但实际有
      // 音频素材（`main()` 的快路径会跳过），在此补初始化（通知 / 前台服务 / 蓝牙按键）。
      if (Platform.isAndroid && kHasAudio && kMediaHandler == null) {
        await ensureMediaSession();
      }
      final audio = AudioService();
      // Android：关联媒体会话（通知栏/锁屏/蓝牙；D-2）
      final mediaHandler = kMediaHandler;
      if (mediaHandler != null) audio.attachMediaHandler(mediaHandler);
      // 初始音量为系统默认输出设备音量（Windows Core Audio；非 Windows 保持 100%）
      await audio.loadSystemVolume();
      final state = await _stateService.load().catchError((_) => const AppState(
            leftTab: '',
            subcategory: '',
            playlistName: '',
            hymnNumber: '',
            audioVersion: '',
            displayMode: '',
            playlistIndex: -1,
          ));

      if (!mounted) return;
      // 切歌（上一首/下一首/播放完成）时自动保存状态 + 刷新顶栏当前歌曲信息
      audio.onCurrentChanged = () {
        _saveState();
        if (mounted) setState(() {});
      };
      setState(() {
        _repo = repo;
        _audio = audio;
        _allHymns = allHymns;
        // NG-11（2026-12-03 修）：`state.json` 未记录版本时用**变体默认值**
        // （vocal → 人聲版）。历史实现硬编码 `鋼琴版`，使人声版形态下
        // `loadHymn(version: 鋼琴版)` → 实际回退人聲版 → `isSubstitutedVersion`
        // 对**全部 474 首**成立 → 顶栏标题全被追加「（替代音频）」。
        _currentAudioVersion =
            state.audioVersion.isEmpty ? kDefaultAudioVersion : state.audioVersion;
        _currentDisplayMode =
            state.displayMode.isEmpty ? 'lyrics' : state.displayMode;
        _lyricAutoMode = state.lyricAutoMode;
        _lyricScale = LyricScale.snap(state.lyricScale);
        _restoredPlaylistIndex = state.playlistIndex;
        _playSubcategory = state.subcategory.isEmpty ? null : state.subcategory;
        _playPlaylistName =
            state.playlistName.isEmpty ? null : state.playlistName;
        // 恢复左栏视图
        if (state.leftTab == 'defaultPlaylists') {
          _leftTab = LeftTab.defaultPlaylists;
        } else if (state.leftTab == 'myPlaylists') {
          _leftTab = LeftTab.myPlaylists;
        }
        // 恢复左右侧栏展开/收起状态
        _showLeft = state.showLeft;
        _showRight = state.showRight;
        // 恢复"启动时显示用户手册"偏好（手册弹窗底部勾选框控制）
        ManualPrefs.instance.restoreFrom(state.manualOnStart);
        // 恢复"自动播放"开关（设置 → 播放；默认开；2026-12-29）
        PlaybackPrefs.instance.restoreFrom(state.autoPlay);
        // 恢复关闭按钮行为偏好（''=首次点击时弹窗询问）
        _closeAction = state.closeAction;
      });
      // 恢复侧栏状态后同步窗口宽度
      _syncWindowSize();

      // 首次默认/恢复一首诗歌（只加载不播放，进度条从 0 开始）
      // 播放列表按「播放来源」构建：默认歌单二级目录 / 个人歌单 / 全部诗歌
      var restoreList = _allHymns;
      if (_playSubcategory != null) {
        final list = _hymnsOfSubcategory(_playSubcategory!);
        if (list.isNotEmpty) restoreList = list;
      } else if (_playPlaylistName != null) {
        final list = _hymnsOfPlaylistName(_playPlaylistName!);
        if (list.isNotEmpty) restoreList = list;
      }
      Hymn? hymn;
      if (restoreList.isNotEmpty) {
        hymn = state.hymnNumber.isNotEmpty
            ? _findInList(restoreList, state.hymnNumber)
            : restoreList.first;
      }
      if (hymn != null) {
        // 索引：恢复的播放列表位置索引优先；否则按诗歌在列表中的位置
        var idx = _restoredPlaylistIndex;
        if (idx < 0 || idx >= restoreList.length) {
          idx = restoreList.indexOf(hymn);
        }
        if (idx < 0) idx = 0;
        audio.setPlaylist(restoreList, startIndex: idx);
        audio.loadHymn(hymn, index: idx, version: _currentAudioVersion);
      }

      // 组装恢复锚点，传给左栏面板自动恢复滚动/展开/分页
      // 2026-12-06：统一走 `_buildAnchor()`（**实时**来源/曲目口径），
      // 不再单独拼启动时的 `state` 快照——否则后续播放来源变化锚点不会更新。
      _anchor = _buildAnchor();
      setState(() {});
      // 启动时随恢复的配色同步窗口外观（暗夜墨顶部浅色边框带修复）
      _syncWindowAppearance();
      LogService.instance.info(
        LogTag.ui,
        'HomeScreen 初始化完成',
        detail: '诗歌总数: ${_allHymns.length}'
            ' / 锚点: ${state.hymnNumber.isEmpty ? '（无）' : '第 ${state.hymnNumber} 首'}'
            ' / 版本: ${_currentAudioVersion.isEmpty ? '（默认）' : _currentAudioVersion}'
            ' / 模式: ${_currentDisplayMode.isEmpty ? '（默认）' : _currentDisplayMode}'
            ' / 左侧栏: ${state.showLeft ? '展开' : '收起'}',
      );
      LogService.instance.info(LogTag.ui, 'HomeScreen 首帧构建完成');
      // 启动自动弹出用户手册（偏好为"启动时显示"时；手册底部勾选框可关闭/恢复）
      if (ManualPrefs.instance.showOnStart) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            LogService.instance.info(LogTag.ui, '启动自动弹出用户手册');
            // 手机走全屏手册页（§3.1.8），桌面仍走弹窗（带「重选关闭行为」）
            final isPhone =
                MediaQuery.sizeOf(context).shortestSide < kMobileBreakpoint;
            if (isPhone) {
              showManualPage(context);
            } else {
              UserManualDialog.show(context,
                  onRechooseCloseAction: _rechooseCloseAction);
            }
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      LogService.instance.error(LogTag.error, 'HomeScreen 初始化失败', detail: '$e');
      setState(() => _initError = true);
    }
  }

  Hymn? _findInList(List<Hymn> list, String number) {
    for (final h in list) {
      if (h.hymnNumber == number) return h;
    }
    return null;
  }

  List<Hymn> _hymnsOfSubcategory(String subcategory) {
    final cats = _repo?.getAllCategories() ?? const [];
    final list = <Hymn>[];
    for (final c in cats) {
      if (c.subcategory == subcategory) {
        for (final e in c.hymns) {
          final h = _repo?.hymnByNumber(e.value.toString());
          if (h != null) list.add(h);
        }
      }
    }
    return list;
  }

  List<Hymn> _hymnsOfPlaylistName(String name) {
    final pls = _repo?.getPlaylists() ?? const [];
    final list = <Hymn>[];
    for (final pl in pls) {
      if (pl.name == name) {
        for (final item in pl.hymns) {
          final h = _repo?.hymnByNumber(item.value.toString());
          if (h != null) list.add(h);
        }
      }
    }
    return list;
  }

  /// 保存状态到本地
  Future<void> _saveState() async {
    final hymn = _audio?.currentHymn;
    var leftTab = _leftTab.name;
    // 按「当前播放列表来源」优先（而非当前 UI 所在栏）
    final list = _audio?.playlist ?? const <Hymn>[];
    // 仅当播放列表 = 全部诗歌（逐 id 比对）时，索引才与全局定位一致；
    // 搜索结果/歌单子集由 hymnNumber 定位，索引不保存（-1）。
    var saveIndex = false;
    if (list.isNotEmpty) {
      if (_playSubcategory != null) {
        leftTab = LeftTab.defaultPlaylists.name;
      } else if (_playPlaylistName != null) {
        leftTab = LeftTab.myPlaylists.name;
      } else {
        leftTab = LeftTab.hymnList.name;
        saveIndex = _containsAllHymns(list);
      }
    }
    await _stateService.saveAll(
      leftTab: leftTab,
      subcategory: _playSubcategory ?? '',
      playlistName: _playPlaylistName ?? '',
      hymnNumber: hymn?.hymnNumber ?? '',
      audioVersion: _currentAudioVersion,
      displayMode: _currentDisplayMode,
      playlistIndex: saveIndex ? (_audio?.currentIndex ?? -1) : -1,
      showLeft: _showLeft,
      showRight: _showRight,
      appTheme: ThemeController.instance.current.id,
      fontSizeLevel: FontScaleController.instance.current.id,
      scoreDarkMode: ScoreDisplayPrefs.instance.mode,
      lyricScale: _lyricScale,
      manualOnStart: ManualPrefs.instance.showOnStart,
      lyricAutoMode: _lyricAutoMode,
      autoPlay: PlaybackPrefs.instance.autoPlay,
      closeAction: _closeAction,
    );
  }

  /// 构造左栏恢复锚点（**实时口径**）
  ///
  /// 左栏面板在「首次挂载 / 切换栏目重建 / 抽屉重新打开」时调用
  /// `restoreSaved(anchor)` 恢复自身展开状态：默认歌单要展开**当前正在播放**的
  /// 二级目录，个人歌单要展开当前播放所在的歌单。因此锚点必须反映**实时播放来源**，
  /// 而不能是启动时的 `state.json` 快照。
  ///
  /// 2026-12-06 回归修复：此前锚点只在 `_init()` 里构造一次且从不刷新 —— 从默认歌单
  /// 二级目录播放后切到「诗歌列表」再切回，面板重建时用陈旧锚点恢复，于是停在分类树
  /// （或启动时那个旧目录），不进入当前播放的二级目录。
  AppState _buildAnchor() => AppState(
        leftTab: _leftTab.name,
        subcategory: _playSubcategory ?? '',
        playlistName: _playPlaylistName ?? '',
        hymnNumber: _audio?.currentHymn?.hymnNumber ?? '',
        audioVersion: _currentAudioVersion,
        displayMode: _currentDisplayMode,
        playlistIndex: _audio?.currentIndex ?? -1,
      );

  /// 播放来源变化后刷新锚点（内容无变化时**保持原实例**）
  ///
  /// `AppState` 没有值相等语义（`LeftPanelState.didUpdateWidget` 按实例比较），
  /// 保持同一实例可避免已挂载面板反复触发 `restoreSaved`（每次都会重建列表并滚动）。
  void _refreshAnchor() {
    final next = _buildAnchor();
    final cur = _anchor;
    if (cur != null &&
        cur.leftTab == next.leftTab &&
        cur.subcategory == next.subcategory &&
        cur.playlistName == next.playlistName &&
        cur.hymnNumber == next.hymnNumber &&
        cur.audioVersion == next.audioVersion &&
        cur.displayMode == next.displayMode &&
        cur.playlistIndex == next.playlistIndex) {
      return;
    }
    _anchor = next;
  }

  /// 判断 [list] 是否为全部诗歌列表（长度 + 逐 id 比对）
  bool _containsAllHymns(List<Hymn> list) {
    if (list.length != _allHymns.length) return false;
    for (var i = 0; i < list.length; i++) {
      if (list[i].id != _allHymns[i].id) return false;
    }
    return true;
  }

  // ================= 构建 =================

  /// 侧栏展开/收起时同步窗口尺寸（物理像素）：
  /// 基座画面（850 宽）永远居中，左栏向左扩展、右栏向右扩展；
  /// 向上层传左右栏宽度，native 据此计算窗口位置。
  /// 同步窗口尺寸与画布宽度（native resize 完成后再重建一次，
  /// 保证 scale 按新窗口尺寸计算，避免【收缩/展开侧栏后画面与窗口
  /// 比例不匹配】的时序竞态）。
  Future<void> _syncWindowSize() async {
    if (!WindowControls.instance.isSupported) return; // 移动端无窗口能力
    try {
      // 侧栏宽度处理（v1.5.0）：
      // - 左栏宽度随字号等比缩放（350×系数，列表需更大空间）；
      // - 右栏宽度**固定 600 不缩放**（用户 2026-08-31：有滚动条无需加宽），
      //   native 扩展等宽窗口，Flutter 侧画布内反向缩放保持一致。
      final s = AppFonts.scale;
      await WindowControls.instance.setClientSize(
        width: kBaseWindowWidth,
        height: kBaseWindowHeight,
        leftPanelWidth: _showLeft ? (kLeftPanelWidth * s).round() : 0,
        rightPanelWidth: _showRight ? kRightPanelWidth : 0,
      );
      // native 窗口 resize 完成后强制重建：
      // LayoutBuilder 拿到最新 constraints，scale = 新窗口/新画布，等比正确。
      if (mounted) setState(() {});
    } catch (_) {
      // 非 Windows 平台无此通道，忽略
    }
  }

  @override
  Widget build(BuildContext context) {
    // K10：解除等比缩放限制（不再 Transform.scale 锁定 850:890 长宽比）。
    // 内容直接随窗口长宽铺满——放大时窗口多大内容多大，无顶部/底部空白；
    // 最小尺寸由 native WM_GETMINMAXINFO（SetMinClientSize）保证。
    //
    // 字号等级（v1.5.0）：全局等比缩放由 app.dart 的 MaterialApp.builder Transform
    // 统一完成（含弹窗/菜单/Toast）；本层 VLB 只负责让读取 AppFonts/字号状态的
    // UI（歌词 bodySize、字号按钮 Tooltip、菜单勾选、窗口尺寸同步）随等级重建。
    return ValueListenableBuilder<FontSizeLevel>(
      valueListenable: FontScaleController.instance.notifier,
      builder: (context, _, __) {
        // 换肤关键：本 build 外包 ValueListenableBuilder 监听调色板——主题切换时
        // 整棵 HomeScreen 重建，所有 AppColors 引用即时更新。
        // （不能依赖 MaterialApp 外层重建：其 home 为 const 实例，Element 复用不重跑 build。）
        return ValueListenableBuilder<AppPalette>(
          valueListenable: ThemeController.instance.notifier,
          builder: (context, _, __) {
            // 断点判据（ANDROID_PLAN §3.0.6）：**最短边 < 600dp = 手机**（竖屏与横屏都算）。
            // 平板/桌面最短边 ≥ 600（Windows 最小 850×890）→ 走桌面三栏，永不进移动壳。
            // 注意不能用「宽度 < 600」——手机横屏宽度 914dp 会被误判成桌面。
            final mq = MediaQuery.sizeOf(context);
            final isPhone = mq.shortestSide < kMobileBreakpoint;
            // 布局模式切换日志（仅在变化时记录）：C-2 旋屏验证的确定性证据
            final layoutMode = !isPhone
                ? '桌面三栏'
                : (mq.width >= kMobileBreakpoint ? '手机横屏双栏' : '手机竖屏单列');
            // 首帧 MediaQuery 可能为 0×0，此时不记（避免日志噪音）
            if (mq.width > 0 && _layoutMode != layoutMode) {
              _layoutMode = layoutMode;
              LogService.instance.info(
                LogTag.ui,
                '布局模式切换',
                detail: '$layoutMode（${mq.width.round()}×${mq.height.round()}dp，'
                    '最短边 ${mq.shortestSide.round()}dp）',
              );
            }
            Widget shell;
            if (isPhone) {
              // 手机骨架（ANDROID_PLAN §3.1）：
              //   系统状态栏（SafeArea.top）→ 顶栏 56/48 → 合并行 44 + 主体 + 播放条
              //   → 系统导航栏（播放条自吃 SafeArea.bottom）
              // 桌面自绘的 30px 标题栏 / 30px 状态栏是窗口语义（最小化·最大化·关闭），手机不出现。
              shell = Scaffold(
                body: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      _buildMobileTopBar(),
                      Divider(height: 1, color: AppColors.divider),
                      Expanded(child: _buildBody(mobile: true)),
                    ],
                  ),
                ),
              );
            }
            else {
              shell = Scaffold(
                body: Column(
                  children: [
                    // 自上而下：自绘窗口标题栏(30) → 顶栏(40) → 内容区 → 底部状态栏(30)
                    // 窗口最小客户区 850×890 不变，四部分在此高度内分配。
                    _buildTitleBar(),
                    Divider(height: 1, color: AppColors.divider),
                    _buildTopBar(),
                    Expanded(child: _buildBody()),
                    Divider(height: 1, color: AppColors.divider),
                    _buildStatusBar(),
                  ],
                ),
              );
            }

            // 系统返回优先级（ANDROID_PLAN §3.9，6 条）：
            // 1 软键盘 → 2 弹层（Flutter 弹层自带返回处理）→ 3 抽屉 → 4 页面栈
            // （搜索/设置/手册等尚未落地）→ 5 沉浸态（未落地）→ 6 主界面交给系统。
            // canPop 恒 false ⇒ 全部由这里裁决；无拦截项时手动 SystemNavigator.pop() 回桌面。
            return PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, result) {
                if (didPop) return;
                // 优先级 1：软键盘弹起 → 先收键盘。
                // **不能用 `focus.hasFocus` 判断**：Flutter 的 FocusScope 恒有焦点，
                // 那样会让返回键永远只"收键盘"、抽屉永远关不掉（C-3 实测踩到）。
                if (MediaQuery.viewInsetsOf(context).bottom > 0) {
                  FocusScope.of(context).unfocus();
                  LogService.instance.info(LogTag.action, '系统返回：收起软键盘');
                  return;
                }
                if (_showLeft || _showRight) {
                  LogService.instance.info(LogTag.action, '系统返回：关闭抽屉');
                  setState(() {
                    _showLeft = false;
                    _showRight = false;
                  });
                  _saveState();
                  return;
                }
                // 优先级 6：主界面 → 交给系统（回桌面 / 退到后台）
                SystemNavigator.pop();
              },
              child: shell,
            );
          },
        );
      },
    );
  }

  // ---------- 自绘窗口标题栏（30px，最顶部） ----------
  // 原生系统标题栏已移除（win32_window.cpp 去掉 WS_CAPTION），本栏自绘窗口标题栏：
  //  - 左侧：logo + 应用名称
  //  - 右侧：窗口按钮组 = 用户手册 / 最小化 / 最大化·还原 / 关闭（用户手册在最小化左侧）
  //  - 整条空白处：按住拖动窗口 / 双击最大化·还原
  Widget _buildTitleBar() {
    return Container(
      height: 30,
      color: AppColors.titleBarBg,
      child: Stack(
        children: [
          // 整条标题栏空白区 = 拖拽/双击区域（下层，按钮在上层可正常点击）
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onDoubleTap: _toggleMaximize,
              onPanStart: (_) => _startWindowDrag(),
            ),
          ),
          // 左侧：logo + 应用名称
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.music_note,
                        size: 14, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'EchoHymn · 聆听赞美诗',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // 右侧：窗口控制按钮组（用户手册在最小化左侧）
          Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 换肤按钮（调色盘）：切换 5 套配色
                _WindowButton(
                  key: _themeButtonKey,
                  icon: Icons.palette_outlined,
                  tooltip: '切换配色（${ThemeController.instance.current.name}）',
                  onTap: _showThemeMenu,
                ),
                // 字号按钮（大小写双T图标 format_size）：切换字号等级（全局等比缩放）
                _WindowButton(
                  key: _fontButtonKey,
                  icon: Icons.format_size,
                  tooltip:
                      '切换字号（${FontScaleController.instance.current.label}）',
                  onTap: _showFontSizeMenu,
                ),
                _WindowButton(
                  icon: Icons.help_outline,
                  tooltip: '用户手册（F1）',
                  onTap: _showManual,
                ),
                _WindowButton(
                  icon: Icons.minimize,
                  tooltip: '最小化',
                  onTap: _minimizeWindow,
                ),
                _WindowButton(
                  icon:
                      _windowMaximized ? Icons.filter_none : Icons.crop_square,
                  tooltip: _windowMaximized ? '还原' : '最大化',
                  onTap: _toggleMaximize,
                ),
                _WindowButton(
                  icon: Icons.close,
                  tooltip: '关闭',
                  danger: true,
                  onTap: _requestClose,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- 顶栏（40px 功能栏） ----------
  // 顶部已有自绘窗口标题栏，本栏为功能栏：
  // 左右两侧 = 侧栏展开/收起按钮；中央 = 当前播放/选中歌曲（无则显示应用名）。
  Widget _buildTopBar() {
    final hymn = _audio?.currentHymn;
    // 标题只显示「第 N 首《名称》」—— 不额外加任何前缀（2026-11-17 用户澄清：
    // lite 的「当前浏览」是语义，不应出现在标题文案里）。
    final centerText = hymn != null
        ? '第 ${hymn.hymnNumber} 首《'
            '${ChineseConvertService.instance.toSimplified(hymn.title)}》'
        : 'EchoHymn · 聆听赞美诗';
    return Container(
      height: 40,
      color: AppColors.topBarBg,
      child: Row(
        children: [
          SizedBox(
            width: 60,
            height: 30,
            child: _toggleButton(
              icon: _showLeft ? Icons.chevron_right : Icons.chevron_left,
              tooltip: _showLeft ? '收起左侧栏目' : '展开左侧栏目',
              active: !_showLeft,
              onTap: () {
                LogService.instance.info(
                  LogTag.action,
                  _showLeft ? '收起左侧栏目' : '展开左侧栏目',
                );
                setState(() => _showLeft = !_showLeft);
                _syncWindowSize();
                _saveState();
              },
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                centerText,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          SizedBox(
            width: 60,
            height: 30,
            child: _toggleButton(
              icon: _showRight ? Icons.chevron_left : Icons.chevron_right,
              tooltip: _showRight ? '收起右侧栏目' : '展开右侧栏目',
              active: !_showRight,
              onTap: () {
                LogService.instance.info(
                  LogTag.action,
                  _showRight ? '收起右侧栏目' : '展开右侧栏目',
                );
                setState(() => _showRight = !_showRight);
                _syncWindowSize();
                _saveState();
              },
            ),
          ),
        ],
      ),
    );
  }

  // ---------- 手机顶栏（56dp，ANDROID_PLAN §3.1） ----------
  // ≡（诗歌列表）/ 标题（当前诗歌；无则应用名）/ ⋮（更多：手册·配色·字号·源考）
  // 桌面自绘标题栏/功能栏/状态栏一律不出现（它们是窗口语义）。
  Widget _buildMobileTopBar() {
    final hymn = _audio?.currentHymn;
    // 单音频版的替代音频标记（§1.4 ⑤）：让用户知道这首不是本包的原生版本
    final substituted = _audio?.isSubstitutedVersion ?? false;
    // 标题格式（2026-12-29 用户要求，**仅手机壳**）：`1 颂赞独一真神`
    // （编号 + 空格 + 歌名，与左栏诗歌列表行同一形态；不再带「第 … 首《》」外壳）。
    // 桌面顶栏 `_buildTopBar()` 保持「第 N 首《名称》」，不受本改动影响。
    final title = hymn != null
        ? '${hymn.hymnNumber} '
            '${ChineseConvertService.instance.toSimplified(hymn.title)}'
            '${substituted ? '（替代音频）' : ''}'
        : 'EchoHymn · 聆听赞美诗';
    // 顶栏高度：竖屏 56 / 横屏 48（ANDROID_PLAN §3.0.1 令牌 bar.top）
    final mq = MediaQuery.sizeOf(context);
    final isLandscape = mq.width > mq.height;
    return Container(
      height: isLandscape ? 48 : 56,
      color: AppColors.topBarBg,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          IconButton(
            iconSize: 24,
            icon: Icon(_showLeft ? Icons.close : Icons.menu,
                color: AppColors.textPrimary),
            tooltip: _showLeft ? '关闭诗歌列表' : '打开诗歌列表',
            onPressed: () {
              LogService.instance.info(
                LogTag.action,
                _showLeft ? '收起左侧栏目' : '展开左侧栏目',
              );
              setState(() {
                _showLeft = !_showLeft;
                if (_showLeft) _showRight = false; // 左右抽屉互斥（§3.9）
              });
              _saveState();
            },
          ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          IconButton(
            iconSize: 24,
            icon: Icon(Icons.search, color: AppColors.textPrimary),
            tooltip: '搜索（编号 / 歌名 / 歌词）',
            onPressed: _openSearch,
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: AppColors.textPrimary),
            tooltip: '更多',
            onSelected: (v) {
              LogService.instance.info(LogTag.action, '顶栏菜单：$v');
              if (v == 'settings') {
                _openSettings();
              } else if (v == 'manual') {
                // 2026-12-29：「关于」并入用户手册（手册底部「关于」段）
                LogService.instance.info(LogTag.action, '顶栏菜单：打开用户手册');
                showManualPage(context);
              } else if (v == 'source') {
                LogService.instance.info(LogTag.action,
                    _showRight ? '收起右侧栏目' : '展开右侧栏目');
                setState(() {
                  _showRight = !_showRight;
                  if (_showRight) _showLeft = false; // 左右抽屉互斥（§3.9）
                });
                _saveState();
              }
            },
            // 2026-12-29 用户要求：⋮ 菜单 = 诗歌源考 / 设置 / 用户手册
            // （原「关于」与「设置」打开同一画面 → 「关于」改为「用户手册」，
            //   帮助与关于内容并入手册页；设置页不再有「帮助」「关于」分组）
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'source', child: Text('诗歌源考')),
              PopupMenuItem(value: 'settings', child: Text('设置')),
              PopupMenuItem(value: 'manual', child: Text('用户手册')),
            ],
          ),
        ],
      ),
    );
  }

  /// 打开设置页（`ANDROID_PLAN §3.1.7`）：点选即生效，持久化走 `_saveState`
  Future<void> _openSettings() async {
    LogService.instance.info(LogTag.action, '打开设置页');
    final preview = _audio?.currentHymn ??
        (_allHymns.isNotEmpty ? _allHymns.first : null);
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => SettingsPage(
        previewHymn: preview,
        audioVersion: _currentAudioVersion,
        onAudioVersionChanged: (v) => setState(() => _currentAudioVersion = v),
        onSaveState: _saveState,
      ),
    ));
    if (mounted) setState(() {});
  }

  /// 打开全屏搜索页（`ANDROID_PLAN §3.1.6`）：选中即**进入并播放**
  Future<void> _openSearch() async {
    if (_allHymns.isEmpty) return;
    LogService.instance.info(LogTag.action, '打开搜索页');
    final picked = await Navigator.of(context).push<Hymn>(
      MaterialPageRoute(builder: (_) => SearchPage(hymns: _allHymns)),
    );
    if (!mounted || picked == null) return;
    final audio = _audio;
    if (audio == null) return;
    final idx = _allHymns.indexWhere((h) => h.hymnNumber == picked.hymnNumber);
    if (idx < 0) return;
    LogService.instance.info(
      LogTag.play,
      kHasAudio
          ? '搜索命中播放：第 ${picked.hymnNumber} 首《${picked.title}》'
          : '搜索命中浏览：第 ${picked.hymnNumber} 首《${picked.title}》',
      detail: '全库位置 $idx / ${_allHymns.length}',
    );
    setState(() => _leftTab = LeftTab.hymnList);
    // 搜索页播放的来源 = 全库：清掉歌单来源（否则 `state.json` 仍记旧歌单，
    // 下次启动/切栏目会按旧歌单恢复）+ 刷新左栏恢复锚点（2026-12-06）
    _playSubcategory = null;
    _playPlaylistName = null;
    _refreshAnchor();
    audio.setPlaylist(_allHymns, startIndex: idx);
    if (kHasAudio) {
      await audio.playAt(idx);
    } else {
      // 无音频形态：只切换到该首（不播放）
      await audio.loadHymn(picked, index: idx);
    }
    _saveState();
  }

  Widget _toggleButton({
    required IconData icon,
    required String tooltip,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: active ? AppColors.primary : AppColors.controlBg,
          // 未选中态加 1px 语义边框色（与预览一致），形成直观边界对比；
          // 选中态无边框（靠主色背景区分）。
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(
              color: active ? Colors.transparent : AppColors.controlBorder,
              width: 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: onTap,
            child: Center(
              child: Icon(
                icon,
                size: 18,
                color: active ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------- 窗口控制（自定义标题栏，native 通道） ----------

  /// 打开用户手册弹窗
  void _showManual() {
    LogService.instance.info(LogTag.action, '打开用户手册');
    UserManualDialog.show(context,
        onRechooseCloseAction: _rechooseCloseAction);
  }

  /// 打开换肤菜单：在调色盘按钮下方弹出 5 套配色列表
  Future<void> _showThemeMenu() async {
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    final btnBox =
        _themeButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (overlay == null || btnBox == null) return;
    final current = ThemeController.instance.current;
    final chosen = await showMenu<String>(
      context: context,
      // v1.5.0 全局缩放兼容：全局 Transform.scale 会把 localToGlobal 结果放大
      // （app 根坐标），而菜单定位在 overlay 本地坐标系内——必须用 ancestor 取
      // overlay 本地坐标，否则大字号下菜单会错位/超出屏幕。
      position: RelativeRect.fromRect(
        Rect.fromPoints(
          btnBox.localToGlobal(Offset.zero, ancestor: overlay),
          btnBox.localToGlobal(btnBox.size.bottomRight(Offset.zero),
              ancestor: overlay),
        ),
        Offset.zero & overlay.size,
      ),
      items: kThemes.map((t) {
        return PopupMenuItem<String>(
          value: t.id,
          height: 36,
          child: Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: t.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              // 皮肤名称统一字重（v1.5.0 修复"加粗设置不均匀"）：
              // 小号文本经全局等比缩放放大后笔画易发虚、粗细不均，
              // 显式统一 w500 让名称整体字重一致。
              Text(
                t.name,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const Spacer(),
              if (t.id == current.id)
                Icon(Icons.check, size: 16, color: AppColors.textSecondary),
            ],
          ),
        );
      }).toList(),
    );
    if (chosen != null && mounted) _switchTheme(themeById(chosen));
  }

  /// 切换配色并持久化（state.json appTheme）
  void _switchTheme(AppPalette palette) {
    if (palette.id == ThemeController.instance.current.id) return;
    LogService.instance.info(LogTag.action, '切换配色: ${palette.name}');
    ThemeController.instance.switchTo(palette);
    _syncWindowAppearance();
    _saveState();
  }

  /// 打开字号菜单：在字号按钮下方弹出 4 级字号列表（默认/中号/大号/最大）
  Future<void> _showFontSizeMenu() async {
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    final btnBox =
        _fontButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (overlay == null || btnBox == null) return;
    final current = FontScaleController.instance.current;
    final chosen = await showMenu<FontSizeLevel>(
      context: context,
      // 与 _showThemeMenu 相同的 ancestor 修正（全局缩放兼容）
      position: RelativeRect.fromRect(
        Rect.fromPoints(
          btnBox.localToGlobal(Offset.zero, ancestor: overlay),
          btnBox.localToGlobal(btnBox.size.bottomRight(Offset.zero),
              ancestor: overlay),
        ),
        Offset.zero & overlay.size,
      ),
      items: FontSizeLevel.values.map((l) {
        return PopupMenuItem<FontSizeLevel>(
          value: l,
          height: 36,
          child: Row(
            children: [
              Icon(
                l == FontSizeLevel.normal
                    ? Icons.format_size
                    : Icons.text_fields,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 10),
              Text(l.label, style: const TextStyle(fontSize: 13)),
              const Spacer(),
              if (l == current)
                Icon(Icons.check, size: 16, color: AppColors.textSecondary),
            ],
          ),
        );
      }).toList(),
    );
    if (chosen != null && mounted) _switchFontSize(chosen);
  }

  /// 切换字号等级：全局等比缩放 + 同步窗口尺寸（侧栏宽度随系数）+ 持久化
  void _switchFontSize(FontSizeLevel level) {
    if (level == FontScaleController.instance.current) return;
    FontScaleController.instance.switchTo(level);
    LogService.instance.info(
      LogTag.action,
      '切换字号: ${level.label}（×${level.scale}）',
    );
    // 侧栏已展开时窗口扩展宽度需随字号系数重新同步
    if (_showLeft || _showRight) _syncWindowSize();
    _saveState();
  }

  /// 随主题同步窗口外观：DWM 沉浸式深色模式（暗夜墨 → 深色边框）
  /// + 窗口边框色（Win11 22H2+），修复暗夜墨等深色主题下顶部
  /// 残留系统浅色边框带（#F1F3F9，系统浅色模式下 DWM 默认浅边框）。
  Future<void> _syncWindowAppearance() async {
    try {
      final c = AppColors.titleBarBg;
      final isDark =
          ThemeController.instance.current.brightness == Brightness.dark;
      LogService.instance.info(
        LogTag.action,
        '同步窗口外观',
        detail: '主题: ${ThemeController.instance.current.name} / isDark: '
            '$isDark / 边框色: #'
            '${c.r.toInt().toRadixString(16).padLeft(2, '0')}'
            '${c.g.toInt().toRadixString(16).padLeft(2, '0')}'
            '${c.b.toInt().toRadixString(16).padLeft(2, '0')}',
      );
      await WindowControls.instance.setWindowAppearance(
        isDark: isDark,
        borderColor: (c.r.toInt() << 16) | (c.g.toInt() << 8) | c.b.toInt(),
      );
    } catch (e) {
      LogService.instance.error(LogTag.error, '同步窗口外观失败', detail: '$e');
    }
  }

  /// 最小化窗口（等价系统最小化，播放不中断）
  Future<void> _minimizeWindow() async {
    LogService.instance.info(LogTag.action, '窗口最小化');
    try {
      await WindowControls.instance.minimize();
    } catch (_) {
      // 非 Windows 平台无此通道，忽略
    }
  }

  /// 最大化 / 还原窗口
  Future<void> _toggleMaximize() async {
    LogService.instance
        .info(LogTag.action, _windowMaximized ? '窗口还原' : '窗口最大化');
    try {
      await WindowControls.instance.maximizeToggle();
    } catch (_) {
      // 非 Windows 平台无此通道，忽略
    }
  }

  /// 关闭窗口（走 WM_CLOSE 正常关闭，状态落盘）
  Future<void> _closeWindow() async {
    LogService.instance.info(LogTag.action, '点击关闭按钮');
    try {
      await WindowControls.instance.close();
    } catch (_) {
      // 非 Windows 平台无此通道，忽略
    }
  }

  /// 关闭按钮入口（v1.8.0）：首次点击弹窗询问「直接关闭 / 进入系统托盘」，
  /// 选择写入 state.json 后立即执行；之后点击直接按已保存的选择执行，不再询问。
  Future<void> _requestClose() async {
    if (_closeAction.isEmpty) {
      final choice = await _askCloseAction();
      if (choice == null) return; // 取消：什么都不做
      setState(() => _closeAction = choice);
      await _saveState();
    }
    if (_closeAction == 'tray') {
      await _hideToTray();
    } else {
      await _closeWindow();
    }
  }

  /// 弹窗询问关闭行为；返回 'exit' / 'tray' / null（取消）
  Future<String?> _askCloseAction() {
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBg,
        title: Text('关闭 EchoHymn',
            style: TextStyle(color: AppColors.textPrimary)),
        content: Text(
          '请选择点击关闭按钮时的行为（选择后自动记住，下次直接执行；'
          '可在用户手册中重新选择）：',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('exit'),
            child: const Text('直接关闭'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('tray'),
            child: const Text('进入系统托盘'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
        ],
      ),
    );
  }

  /// 最小化到系统托盘：窗口隐藏、播放不中断；托盘图标双击恢复、右键菜单可退出
  Future<void> _hideToTray() async {
    LogService.instance.info(LogTag.action, '关闭按钮：进入系统托盘');
    try {
      await WindowControls.instance.hideToTray();
    } catch (_) {
      // 非 Windows 平台无托盘通道：退化为直接关闭
      await _closeWindow();
    }
  }

  /// 用户手册「重选关闭行为」：重新弹窗选择并立即生效（v1.8.0）
  Future<void> _rechooseCloseAction() async {
    final choice = await _askCloseAction();
    if (choice == null) return;
    setState(() => _closeAction = choice);
    await _saveState();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(choice == 'tray'
            ? '已设置：点击关闭按钮时进入系统托盘'
            : '已设置：点击关闭按钮时直接关闭'),
        duration: const Duration(seconds: 2),
      ));
    }
  }

  /// 标题栏拖拽：native 进入系统标题栏拖拽循环（ReleaseCapture + HTCAPTION）
  Future<void> _startWindowDrag() async {
    try {
      await WindowControls.instance.startWindowDrag();
    } catch (_) {
      // 非 Windows 平台无此通道，忽略
    }
  }

  // ---------- 主体 ----------
  Widget _buildBody({bool mobile = false}) {
    if (_initError) {
      return ErrorView(
        message: '数据加载失败',
        detail: '未能打开诗歌数据库（data/tjc_hymn.db 或应用私有目录）',
        onRetry: () {
          LogService.instance.info(LogTag.action, '数据加载失败 → 用户点击重试');
          setState(() => _initError = false);
          _init();
        },
      );
    }
    if (_repo == null || _audio == null) {
      // 首启全量素材迁移（2026-11-13：最多 1800+ 个文件 / 2.5 GB）会在这里等待，
      // 显示百分比而非干转圈，避免用户以为卡死。
      return ValueListenableBuilder<double?>(
        valueListenable: MediaBootstrap.progress,
        builder: (context, p, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 14),
              Text(
                p == null
                    ? '正在加载数据…'
                    : '正在安装内置素材 ${(p * 100).round()}%（首次启动，请稍候）',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    final repo = _repo!;
    final audio = _audio!;
    // K10：歌词区不再固定 850 逻辑宽，改填满剩余空间——
    // 窗口放大时歌词区随之变宽变高（配合 HymnDisplay 的 LayoutBuilder 自适应字号）。
    final display = HymnDisplay(
      // 固定 GlobalKey：旋屏（竖屏覆盖层 ↔ 横屏双栏）时保留歌词节次（O07）
      key: _displayKey,
      audio: audio,
      repo: repo,
      initialMode: _currentDisplayMode,
      initialAutoPaging: _lyricAutoMode,
      lyricScale: _lyricScale,
      onLyricScaleChanged: (v) {
        // 6 档（`LyricScale`）：落盘前吸附，避免中间值写进 state.json
        setState(() => _lyricScale = LyricScale.snap(v));
        _saveState();
      },
      onModeChanged: (mode) {
        _currentDisplayMode = mode;
        _saveState();
      },
      onAutoPagingChanged: (auto) {
        _lyricAutoMode = auto;
        _saveState();
      },
      onAudioVersionChanged: (v) {
        _currentAudioVersion = v;
        _saveState();
      },
    );

    if (mobile) {
      final size = MediaQuery.sizeOf(context);
      // 覆盖层宽度按**视觉**屏宽比例算，再除以全局字号缩放系数：
      // 全局 Transform.scale 会把画布放大 s 倍，若宽度不补偿，视觉宽 = 0.92×屏宽×s
      // → 字号档 >100% 时右栏/左栏会超出屏幕（2026-11-18 用户截图反馈）。
      final rightVisual = (size.width * 0.92).clamp(260.0, 480.0);
      final rightW = rightVisual / AppFonts.scale;

      // ---------- 横屏 / 小平板（width ≥ 600，ANDROID_PLAN §3.1.10）----------
      // 双栏：左栏**常驻 260dp**（可关），内容占余；源考仍为覆盖层。
      if (size.width >= kMobileBreakpoint) {
        return Stack(
          children: [
            Positioned.fill(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_showLeft) ...[
                    SizedBox(
                      width: kLandscapeLeftWidth,
                      child: _buildLeftPanel(repo, audio,
                          width: kLandscapeLeftWidth),
                    ),
                    VerticalDivider(width: 1, color: AppColors.divider),
                  ],
                  Expanded(child: display),
                ],
              ),
            ),
            if (_showRight) ...[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    setState(() => _showRight = false);
                    _saveState();
                  },
                  child: Container(color: Colors.black45),
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: rightW,
                child: _buildRightPanel(width: rightW),
              ),
            ],
          ],
        );
      }

      // ---------- 竖屏（ANDROID_PLAN §3.1.1）----------
      // 内容区**始终满宽**，左/右栏为覆盖层——桌面 Row 挤压式在 411dp 屏上只剩 ~60dp。
      final leftVisual = (size.width * 0.84).clamp(240.0, 420.0);
      final leftW = leftVisual / AppFonts.scale;
      return Stack(
        children: [
          Positioned.fill(child: display),
          if (_showLeft) ...[
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() => _showLeft = false);
                  _saveState();
                },
                child: Container(color: Colors.black45),
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: leftW,
              child: _buildLeftPanel(repo, audio, width: leftW),
            ),
          ],
          if (_showRight) ...[
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() => _showRight = false);
                  _saveState();
                },
                child: Container(color: Colors.black45),
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: rightW,
              child: _buildRightPanel(width: rightW),
            ),
          ],
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_showLeft) ...[
          _buildLeftPanel(repo, audio),
          VerticalDivider(width: 1, color: AppColors.divider),
        ],
        Expanded(child: display),
        if (_showRight) ...[
          VerticalDivider(width: 1, color: AppColors.divider),
          _buildRightPanel(),
        ],
      ],
    );
  }

  // ---------- 左侧栏：tab + 对应面板 ----------
  Widget _buildLeftPanel(SqliteRepository repo, AudioService audio,
      {double? width}) {
    // 桌面：物理 350px ÷ devicePixelRatio（保证各 DPI 下物理宽度恒为 350）
    // 手机：调用方按屏宽比例传入（84%），作为覆盖层浮在内容之上
    final leftWidth =
        width ?? (kLeftPanelWidth / MediaQuery.devicePixelRatioOf(context));
    return SizedBox(
      width: leftWidth,
      child: SystemBarSafePanel(
        background: AppColors.sidebarBg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildLeftTabBar(),
            Divider(height: 1, color: AppColors.divider),
            // 三 Tab 面板分发：各自持有显示/交互/恢复逻辑，互不影响
            Expanded(
              child: switch (_leftTab) {
                LeftTab.hymnList => HymnListPanel(
                    key: const ValueKey('hymnList'),
                    audio: audio,
                    repo: repo,
                    anchor: _anchor,
                    onPlayback: _onPlayback,
                  ),
                LeftTab.defaultPlaylists => DefaultPlaylistsPanel(
                    key: const ValueKey('defaultPlaylists'),
                    audio: audio,
                    repo: repo,
                    anchor: _anchor,
                    onPlayback: _onPlayback,
                  ),
                LeftTab.myPlaylists => MyPlaylistsPanel(
                    key: const ValueKey('myPlaylists'),
                    audio: audio,
                    repo: repo,
                    anchor: _anchor,
                    onPlayback: _onPlayback,
                  ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeftTabBar() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          _tabButton('诗歌列表', LeftTab.hymnList, Icons.list),
          const SizedBox(width: 4),
          _tabButton('默认歌单', LeftTab.defaultPlaylists, Icons.library_music),
          const SizedBox(width: 4),
          _tabButton('个人歌单', LeftTab.myPlaylists, Icons.favorite),
        ],
      ),
    );
  }

  Widget _tabButton(String label, LeftTab tab, IconData icon) {
    final selected = _leftTab == tab;
    return Expanded(
      child: Material(
        color: selected ? AppColors.selectedBg : AppColors.sidebarBg,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () {
            LogService.instance.info(
              LogTag.action,
              '切换左侧栏目: $label',
            );
            setState(() => _leftTab = tab);
            _saveState();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 16,
                    color:
                        selected ? AppColors.primary : AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                    color:
                        selected ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 面板内点击播放回调：同步播放来源并保存状态
  void _onPlayback(PlaybackEvent e) {
    LogService.instance.info(
      LogTag.play,
      '面板点击播放：第 ${e.hymn.hymnNumber} 首《${e.hymn.title}》',
      detail: '来源子目录: ${e.sourceSubcategory ?? '无'}\n'
          '来源个人歌单: ${e.sourcePlaylistName ?? '无'}\n'
          '列表位置: ${e.index}',
    );
    _playSubcategory = e.sourceSubcategory;
    _playPlaylistName = e.sourcePlaylistName;
    if (e.sourceSubcategory != null) {
      _leftTab = LeftTab.defaultPlaylists;
    } else if (e.sourcePlaylistName != null) {
      _leftTab = LeftTab.myPlaylists;
    } else {
      _leftTab = LeftTab.hymnList;
    }
    // 手机**竖屏**：左栏是覆盖层抽屉，选歌后自动收起（C02/C06），否则遮住
    // 刚切到的歌词。横屏（≥600dp）左栏是常驻 260dp 双栏、桌面三栏同理 ——
    // 两种形态都保持常驻，选歌不收起（布局语义不同，行为不变）。
    final mq = MediaQuery.sizeOf(context);
    if (mq.width < kMobileBreakpoint && mq.shortestSide < kMobileBreakpoint) {
      if (_showLeft) {
        LogService.instance.info(LogTag.action, '选歌后自动收起左侧抽屉');
      }
      _showLeft = false;
    }
    // 播放来源已变化 → 刷新左栏恢复锚点：切到别的栏目再切回来时，
    // 面板重建后能自动进入**当前播放**的二级目录 / 个人歌单（2026-12-06）
    _refreshAnchor();
    setState(() {});
    _saveState();
  }

  // ---------- 右侧栏（源考） ----------
  Widget _buildRightPanel({double? width}) {
    final hymn = _audio?.currentHymn;
    final isMobile = Platform.isAndroid || Platform.isIOS;
    // 移动端源考正文**显式随字号档位放大**（全局缩放之外再乘一次）：
    // 固定 13sp 在 1.0/1.12/1.26 档位下视觉差异太小（用户 2026-11-18 反馈）。
    final titleFont = isMobile ? 15 * AppFonts.scale : 14.0;
    final bodyFont = isMobile ? 14 * AppFonts.scale : 13.0;
    // 右栏宽度**不随字号缩放**（用户 2026-08-31：右栏有滚动条，无需加宽）。
    // 全局 Transform.scale 会把整树视觉放大为 画布宽×系数，这里用
    // 反向系数抵消：画布宽 = 600 / 系数 / dpr → 视觉物理宽恒为 600。
    // 手机（覆盖层）：调用方按屏宽比例传入（92%）。
    final rightWidth = width ??
        (kRightPanelWidth /
            AppFonts.scale /
            MediaQuery.devicePixelRatioOf(context));
    return SizedBox(
      width: rightWidth,
      child: SystemBarSafePanel(
        background: AppColors.rightPanelBg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                '诗歌源考',
                style: TextStyle(
                  fontSize: titleFont,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Divider(height: 1, color: AppColors.divider),
            Expanded(
              child: hymn == null
                  ? const _EmptyHint(text: '请选择一首诗歌')
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        ChineseConvertService.instance.toSimplified(
                            hymn.sourceInfo.isEmpty
                                ? '暂无源考资料'
                                : hymn.sourceInfo),
                        style: TextStyle(
                          fontSize: bodyFont,
                          height: 1.6,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- 底部状态栏 ----------
  Widget _buildStatusBar() {
    final hymn = _audio?.currentHymn;
    return Container(
      height: 30,
      color: AppColors.statusBarBg,
      child: Row(
        children: [
          const SizedBox(width: 16),
          if (hymn != null)
            Expanded(
              child: Text(
                ChineseConvertService.instance.toSimplified(hymn.statusMeta),
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                overflow: TextOverflow.ellipsis,
              ),
            )
          else
            Expanded(
              child: Text(
                '就绪',
                style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
              ),
            ),
          // C02：播放进度（位置 / 总时长 · 百分比）
          StreamBuilder<Duration>(
            stream: _audio?.positionStream ?? const Stream<Duration>.empty(),
            builder: (context, posSnap) {
              final pos = posSnap.data ?? Duration.zero;
              return StreamBuilder<Duration>(
                stream:
                    _audio?.durationStream ?? const Stream<Duration>.empty(),
                builder: (context, durSnap) {
                  final dur = durSnap.data ?? Duration.zero;
                  final pct = dur.inMilliseconds > 0
                      ? (pos.inMilliseconds * 100 / dur.inMilliseconds).floor()
                      : 0;
                  return Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Text(
                      '${formatTime(pos)} / ${formatTime(dur)} · $pct%',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

/// 标题栏窗口控制按钮（用户手册 / 最小化 / 最大化 / 关闭）
///
/// 风格仿系统窗口按钮：无边框、悬停变灰；关闭按钮悬停变红白字。
class _WindowButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool danger;

  const _WindowButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.danger = false,
  });

  @override
  State<_WindowButton> createState() => _WindowButtonState();
}

class _WindowButtonState extends State<_WindowButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: SizedBox(
        width: 42,
        height: 30,
        child: Tooltip(
          message: widget.tooltip,
          child: InkWell(
            onTap: widget.onTap,
            child: Container(
              color: _hover
                  ? (widget.danger
                      ? const Color(0xFFE81123)
                      : AppColors.windowBtnHover)
                  : Colors.transparent,
              child: Icon(
                widget.icon,
                size: 16,
                color: _hover && widget.danger
                    ? Colors.white
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 空状态提示
class _EmptyHint extends StatelessWidget {
  final String text;
  const _EmptyHint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.music_off, size: 48, color: AppColors.textTertiary),
          const SizedBox(height: 12),
          Text(text,
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
