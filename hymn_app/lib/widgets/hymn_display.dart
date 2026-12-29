import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HardwareKeyboard;

import '../app.dart';
import '../app_feature.dart';
import '../models/hymn.dart';
import '../models/jianpu_grid.dart';
import '../models/jianpu_pagination.dart';
import '../platform/screen_awake.dart';
import '../services/audio_service.dart';
import '../services/app_paths.dart';
import '../services/chinese_convert_service.dart';
import '../services/log_service.dart';
import '../services/sqlite_repository.dart';
import '../theme/app_fonts.dart';
import '../theme/app_palette.dart';
import '../theme/lyric_scale.dart';
import '../theme/score_display_prefs.dart';
import 'jianpu_grid_view.dart';
import 'playbar_layout.dart';
import 'state_views.dart';

/// 歌词显示模式
///
/// `score` = 曲谱：**一页一节**的简谱网格（单声部主旋律 + 该节一行歌词；
///   数据源 `jianpu_*` 三表，APK 谱面 CSV 网格，列 = 拍点）；
/// `jianpu` = 简谱：**简谱扫描图片**（印刷四声部谱，作为参考图；可缩放拖动）；
/// `staff` = 五线谱扫描图片；`chord` = 和弦谱图片（2026-12-21 新增：来自和弦 PDF，去水印 + 裁白边）。
/// 旧名归一化：`scoreLyric` → `score`、`numbered` → `jianpu`、未知 → `歌词`。
enum DisplayMode { lyrics, score, jianpu, staff, chord }

/// 主内容区：版本切换 + 歌词/谱面 + 播放控制
class HymnDisplay extends StatefulWidget {
  final AudioService audio;

  /// 初始歌词模式（状态恢复用）
  final String? initialMode;

  /// 初始歌词翻页模式（true=自动，状态恢复用）
  final bool? initialAutoPaging;

  /// 选中歌词模式回调（供上层持久化）
  final ValueChanged<String>? onModeChanged;

  /// 选中音频版本回调（供上层持久化）
  final ValueChanged<String>? onAudioVersionChanged;

  /// 手/自动翻页切换回调（供上层持久化）
  final ValueChanged<bool>? onAutoPagingChanged;

  /// 数据仓库（读 `jianpu_*` 三表渲染简谱网格视图；可为 null=该模式不可用）
  final SqliteRepository? repo;

  /// 歌词字号缩放（**仅 Android**；固定 6 档，见 `LyricScale`，默认 100%）
  final double lyricScale;

  /// 歌词字号缩放变化回调（供上层持久化到 `state.json`）
  final ValueChanged<double>? onLyricScaleChanged;

  const HymnDisplay({
    super.key,
    required this.audio,
    this.initialMode,
    this.initialAutoPaging,
    this.onModeChanged,
    this.onAudioVersionChanged,
    this.onAutoPagingChanged,
    this.repo,
    this.lyricScale = 1.0,
    this.onLyricScaleChanged,
  });

  @override
  State<HymnDisplay> createState() => _HymnDisplayState();
}

class _HymnDisplayState extends State<HymnDisplay> {
  late DisplayMode _mode;

  /// 当前歌词页（0 基节号）
  int _page = 0;

  /// 曲谱分页结果（按小节；`_jianpu` 装载后计算，`ANDROID_PLAN §3.14`）
  JianpuPagination? _pagination;

  /// 「曲谱页渲染」日志去重键（每页只记一次，避免 build 刷屏）
  String? _lastPageLogKey;

  /// 模式不可用时的「回退歌词 + 回写状态」是否已调度
  ///
  /// E05：渲染期发现 `jianpu`/`staff`（移动端无扫描图）或 `score`（非 Windows）不可用时，
  /// 只替换内容为歌词但 `_mode` 不变 → 上层 `state.json` 仍存旧值。
  /// 这里用 post-frame **一次性**回写（见 [_scheduleLyricsFallback]），
  /// 本标记防止同一轮重建里重复调度 / 递归。
  bool _modeFallbackPending = false;

  /// 翻页模式：true=自动（跟随播放进度），false=手动（按钮翻页）
  late bool _auto;

  /// 播放进度 / 播放器上报时长（自动翻页的两个输入）
  Duration _pos = Duration.zero;
  Duration _playerDur = Duration.zero;

  /// 最近一次播放状态（屏幕常亮判定用，2026-12-29）
  PlayerStatus _status = PlayerStatus.idle;

  /// 上一次已下发给原生的「屏幕常亮」状态（去重，避免每次 build 都发通道消息）
  bool _awakeSent = false;

  /// 上一次分页归属的「诗歌 + 音频版本」键，变化即复位到第 1 页
  String? _pageKey;

  /// 简谱网格数据（按诗歌异步装载，避免 UI 线程同步查库）
  JianpuScore _jianpu = JianpuScore.empty;

  /// 简谱数据装载归属的诗歌编号
  String? _scoreLoadedFor;

  /// 简谱装载中（占位显示用）
  bool _jianpuLoading = false;

  StreamSubscription? _statusSub;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;

  @override
  void initState() {
    super.initState();
    LogService.instance.info(LogTag.ui, '主内容区 HymnDisplay 初始化');
    _auto = widget.initialAutoPaging ?? true;
    // 模式归一化：历史 state.json 可能存旧名 ——
    // `scoreLyric`（旧 PDF 管线曲谱）→ `score`（新网格整页曲谱）；
    // `numbered`（旧简谱扫描图）→ `jianpu`（新网格一页一节）；未知值 → 「歌词」。
    _mode = switch (widget.initialMode) {
      'score' || 'scoreLyric' => DisplayMode.score,
      'jianpu' || 'numbered' => DisplayMode.jianpu,
      'staff' => DisplayMode.staff,
      'chord' => DisplayMode.chord,
      _ => DisplayMode.lyrics,
    };
    _statusSub = widget.audio.statusStream.listen((s) {
      if (!mounted) return;
      _status = s;
      setState(() {});
      _syncScreenAwake();
      if (s == PlayerStatus.error) _showAudioError();
    });
    // 进度/时长驱动自动翻页。positionStream 每秒推送一次，
    // **仅当页码真的变化才 setState**——否则歌词/曲谱区每秒无谓整树重建。
    _posSub = widget.audio.positionStream.listen((p) {
      if (!mounted) return;
      final old = _page;
      _pos = p;
      _applyAutoPage();
      if (_page != old) setState(() {});
    });
    _durSub = widget.audio.durationStream.listen((d) {
      if (!mounted) return;
      final old = _page;
      _playerDur = d;
      _applyAutoPage();
      if (_page != old) setState(() {});
    });
  }

  @override
  void dispose() {
    _statusSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    // 离开主内容区（应用退出 / 页面销毁）→ 释放屏幕常亮
    if (_awakeSent) {
      _awakeSent = false;
      ScreenAwake.setEnabled(false);
    }
    super.dispose();
  }

  /// 屏幕常亮同步（**仅 Android**；2026-12-29 用户要求）
  ///
  /// 只在「歌词模式 + 翻页为自动 + 正在播放」时请求常亮（其余场景全部释放：
  /// 暂停、切到谱面模式、切到手动翻页、换歌待载等）。值未变化不发通道消息。
  void _syncScreenAwake() {
    if (!ScreenAwake.isSupportedPlatform) return;
    final want = kHasAudio &&
        _mode == DisplayMode.lyrics &&
        _auto &&
        _status == PlayerStatus.playing;
    if (want == _awakeSent) return;
    _awakeSent = want;
    ScreenAwake.setEnabled(want, reason: '歌词模式自动翻页播放中');
  }

  String get currentModeName => _mode.name;

  // ============ 分页（歌词模式按节翻页；简谱网格同页展示全部节） ============

  /// 当前诗歌的页数
  ///
  /// - **曲谱模式**：按**小节分页**（`ANDROID_PLAN §3.14` / B9 / C15）—— 页数来自 `JianpuPagination`；
  /// - 歌词模式：按节（`hymn.lyricPages.length`）。
  int _pageCount(Hymn? hymn) {
    if (hymn == null) return 0;
    if (_mode == DisplayMode.score) {
      // 曲谱：**一页一节**（节内按整小节折行，2026-10-27 定型）
      return _jianpu.stanzaCount > 1 ? _jianpu.stanzaCount : 1;
    }
    if (_mode == DisplayMode.chord) {
      // 和弦谱（2026-12-21）：**恒为 1 页** —— 占两页的诗歌在构建图片时已上下拼成一张，
      // 无翻页操作（也避免自动翻页在两页间来回切）。
      return 1;
    }
    return hymn.lyricPages.length;
  }

  /// 异步装载简谱网格（一首一次；单首数百行记录，microtask 中查库不阻塞 UI）
  void _ensureJianpu(Hymn? hymn) {
    if (hymn == null || _mode != DisplayMode.score) return;
    if (_scoreLoadedFor == hymn.hymnNumber) return;
    if (_jianpuLoading) return;
    _jianpuLoading = true;
    _jianpu = JianpuScore.empty;
    final repo = widget.repo;
    final number = hymn.hymnNumber;
    Future.microtask(() {
      JianpuScore score;
      try {
        // 「曲谱」= 单声部（第一声部）网格：四部合唱谱只取女高/主旋律行 + 歌词行
        score = repo?.loadJianpuScore(number, firstVoiceOnly: true) ??
            JianpuScore.empty;
      } catch (e) {
        LogService.instance.error(LogTag.error, '装载简谱网格失败',
            detail: '诗歌: $number\n异常: $e');
        score = JianpuScore.empty;
      }
      if (!mounted) return;
      setState(() {
        _jianpuLoading = false;
        _scoreLoadedFor = number;
        _jianpu = score;
        // 曲谱按小节分页（§3.14）：每页 2 小节（可在 C-6 设置项里改 2/3/4 或自适应）
        _pagination = JianpuPagination.build(score, barsPerPage: 2);
      });
    });
  }

  /// 有效总时长（秒）：优先播放器上报，回退数据库 audio_durations
  ///
  /// 回退时**先取实际取文件的版本**（[AudioService.currentFileVersion]）——
  /// 与 [_introSeconds] 同口径；缺口互补曲目（呈现 `人聲版`、实际播 `四部合唱版`）
  /// 才不会拿「呈现版本」的时长（可能没有记录 → 落到别的版本的时长，与真实音频对不上）。
  double? _effectiveDuration(Hymn hymn) {
    final pd = _playerDur.inMilliseconds / 1000.0;
    if (pd > 5) return pd;
    return hymn.durationOf(widget.audio.currentFileVersion) ??
        hymn.durationOf(widget.audio.currentAudioVersion) ??
        (hymn.audioDurations.isEmpty
            ? null
            : hymn.audioDurations.values.first);
  }

  /// 前奏时长（秒）：`tjc_hymn.audio_intros`（`Hymn.audioIntros`，`tools/detect_audio_intro.py`
  /// 检测的「只有乐器、没有人声」的开头段）
  ///
  /// 取值键 = **实际取文件的版本**（[AudioService.currentFileVersion]）：缺口互补曲目
  /// （呈现 `人聲版`、实际播 `四部合唱版`）才有前奏记录 → 直接命中；`鋼琴版` 是纯乐器、
  /// 没有前奏记录 → 返回 0（等分算法不变）。
  double _introSeconds(Hymn hymn) {
    final fileVer = widget.audio.currentFileVersion;
    return hymn.introOf(fileVer) ??
        hymn.introOf(widget.audio.currentAudioVersion) ??
        0;
  }

  /// 翻页时刻表（秒）：`tjc_hymn.audio_marks`（`Hymn.audioMarks`）
  ///
  /// 第 k 节唱完的时刻 → 翻到第 k+1 页。取值键与实际文件版本一致；没有记录 → null
  /// （退回「扣前奏等分」）。
  List<double>? _pageMarks(Hymn hymn) {
    final fileVer = widget.audio.currentFileVersion;
    return hymn.marksOf(fileVer) ?? hymn.marksOf(widget.audio.currentAudioVersion);
  }

  /// 自动模式下按「翻页时刻表」（首选）或「(进度 − 前奏) / ((总时长 − 前奏)/页数)」
  /// 重算当前页（**只改状态，不 setState**，由调用方统一 setState，避免嵌套 setState）
  ///
  /// 2026-12-23：扣掉前奏再等分（修「前奏被算进第一节 → 第一节提前翻页」）。
  /// 2026-12-24：**翻页时刻表优先** —— 等分会把节间停顿与尾奏摊进每页（实测每页晚
  /// 约 1.5 s），时刻表把这些非唱段剔除，直接对齐「这一节唱完」。
  void _applyAutoPage() {
    if (!_auto) return;
    final hymn = widget.audio.currentHymn;
    if (hymn == null) return;
    final pages = _pageCount(hymn);
    if (pages <= 1) return;
    _page = autoPageIndexFor(
      position: _pos,
      totalSeconds: _effectiveDuration(hymn) ?? 0,
      pageCount: pages,
      introSeconds: _introSeconds(hymn),
      pageMarks: _pageMarks(hymn),
    );
  }

  /// 切歌/切版本 → 复位第 1 页；进度缓存清零（新歌的 position 流尚未推送时不用旧值）
  void _resetPageIfNeeded(Hymn? hymn) {
    final key = hymn == null ? null : '${hymn.hymnNumber}|${widget.audio.currentAudioVersion}';
    if (key == _pageKey) return;
    _pageKey = key;
    _page = 0;
    _pos = Duration.zero;
    _playerDur = Duration.zero;
  }

  void _turnPage(int delta) {
    final hymn = widget.audio.currentHymn;
    final pages = _pageCount(hymn);
    if (pages == 0) return;
    final next = (_page + delta).clamp(0, pages - 1);
    if (next == _page) return;
    if (_mode == DisplayMode.score) {
      final pg = _pagination;
      final bar = (pg != null && !pg.isEmpty)
          ? '，${pg.pages[next].barRangeLabel}'
          : '';
      LogService.instance
          .info(LogTag.action, '曲谱翻到第 ${next + 1}/$pages 页$bar');
    } else {
      LogService.instance.info(
        LogTag.action,
        delta > 0 ? '歌词翻到下一页（第 ${next + 1} 节）' : '歌词翻到上一页（第 ${next + 1} 节）',
      );
    }
    setState(() => _page = next);
  }

  void _toggleAutoPaging() {
    setState(() => _auto = !_auto);
    widget.onAutoPagingChanged?.call(_auto);
    LogService.instance
        .info(LogTag.action, _auto ? '歌词翻页切换为自动模式' : '歌词翻页切换为手动模式');
    if (_auto) {
      setState(_applyAutoPage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hymn = widget.audio.currentHymn;
    _resetPageIfNeeded(hymn);
    _ensureJianpu(hymn);
    // 模式 / 翻页方式变化后同步屏幕常亮（值未变时不发通道消息；仅 Android 生效）
    _syncScreenAwake();
    return Container(
      color: AppColors.pageBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildVersionBar(hymn),
          Divider(height: 1, color: AppColors.divider),
          Expanded(child: _buildContent(hymn)),
          // 无音频版（lite）：**不显示播放条**（ANDROID_PLAN §3.1.15）；
          // 改为「浏览导航条」——只提供上一首 / 下一首，不出现播放、进度与音量。
          if (kHasAudio) ...[
            Divider(height: 1, color: AppColors.divider),
            _buildPlayerBar(hymn),
          ] else ...[
            Divider(height: 1, color: AppColors.divider),
            _buildBrowseBar(hymn),
          ],
        ],
      ),
    );
  }

  // ============ 版本栏 ============
  /// 顶栏按钮行（2026-10-28 用户定稿，三条规则；2026-12-23 用户最终口径）：
  ///
  /// 1. **音频区**：
  ///    - **移动端（Android/iOS）恒为「单个音频类型按钮」**（显示当前版本：钢琴版 / 人声版，
  ///      点一下在可播版本间循环切换）—— 2026-12-23 用户明确：音频类型切换不常用，
  ///      早期设计就是**单按钮为主**，**任何尺寸都不出现双按钮**（旧实现按
  ///      `constraints.maxWidth >= 380` 在「双按钮 / 合并单按钮」间切换，导致 360dp 手机与
  ///      411dp 手机形态不一致；该阈值分支已删除，统一走单按钮）。
  ///    - **桌面（Windows）保持两个独立按钮**「钢琴版 / 人声版」（选中高亮，v1.8.0 定稿）。
  /// 2. **文案**：移动端单按钮显示「钢琴版 / 人声版」（当前版本）；桌面双按钮「钢琴版 / 人声版」。
  /// 3. **对齐**：移动端保持「左音频 / 右模式」两组分明（`spaceBetween`）。
  Widget _buildVersionBar(Hymn? hymn) {
    final isMobile = Platform.isAndroid || Platform.isIOS;
    // **纯文本歌词模式**（2026-11-17 用户要求）：移动端既无音频、也无扫描图时，
    // 音频按钮与「简谱/五线谱」按钮都没有可选项 → 整行隐藏，把 44dp 高度让给歌词。
    if (isMobile && !kHasAudio && !AudioCapability.hasScores) {
      return const SizedBox.shrink();
    }
    return Container(
      height: 44,
      color: AppColors.versionBarBg,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          // **两平台统一规则**（2026-10-28 用户澄清）：
          //   音频切换按钮组 → 靠左
          //   歌词模式按钮组 → 靠右
          // 中间自然留出空白，形成两个区域。（我上一轮把桌面改成"全部左对齐"是理解错了）
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // ---- 左组：音频（**整组包成一个 child**）----
            // 关键：若把按钮直接展开在外层 children，`spaceBetween` 会把音频按钮推散到两端。
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (kFullAudioVariant) ...[
                  if (isMobile)
                    // **移动端恒单按钮**（2026-12-23 用户口径）：显示当前版本，点按循环切换
                    _versionBtn(
                      label: _voiceLabel(widget.audio.currentAudioVersion),
                      icon: widget.audio.currentAudioVersion.contains('鋼琴')
                          ? Icons.piano
                          : Icons.record_voice_over,
                      active: true,
                      onTap: hymn == null
                          ? null
                          : () => _cycleAudioVersion(hymn),
                    )
                  else ...[
                    // **桌面保持双按钮**（Windows 定稿）
                    _versionBtn(
                      label: '钢琴版',
                      icon: Icons.piano,
                      active: hymn != null &&
                          widget.audio.currentAudioVersion.contains('鋼琴'),
                      onTap: hymn == null
                          ? null
                          : () => _switchVersion(hymn, '鋼琴版'),
                    ),
                    const SizedBox(width: 6),
                    _versionBtn(
                      label: '人声版',
                      icon: Icons.record_voice_over,
                      active: hymn != null &&
                          !widget.audio.currentAudioVersion.contains('鋼琴'),
                      onTap: hymn == null
                          ? null
                          : // 2026-12-06：按**类型**切换（不再取"首个可播人声版本"）——
                            // 缺口互补（第 3 首 → `3_四部合唱版.m4a`）由 AudioService
                            // 落到文件，呈现仍是「人声版」；按钮名称/高亮与切歌都不再跳变。
                            () => _switchVersion(hymn, '人聲版'),
                    ),
                  ],
                ],
              ],
            ),
            // ---- 右组：模式（靠右） ----
            // 2026-12-21：新增「和弦」后可多达 4~5 个模式按钮（手机 393dp 会挤）→
            // 用 Flexible + 横向滚动兜底（不裁切、不溢出；内容不满时仍靠右）。
            Flexible(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _modeBtn('歌词', DisplayMode.lyrics, Icons.lyrics_outlined),
                    const SizedBox(width: 2),
                    // 「曲谱」**仅 Windows**（2026-11-17 收紧：Android/iOS/Linux/macOS 均不提供）
                    if (Platform.isWindows) ...[
                      _modeBtn('曲谱', DisplayMode.score, Icons.queue_music),
                      const SizedBox(width: 2),
                    ],
                    // 「简谱 / 五线谱」：Windows 始终显示；移动端仅在**检测到扫描图**时显示
                    // （2026-11-17：无扫描图时点开只会是"暂无"，故不显示）
                    if (Platform.isWindows || AudioCapability.hasScores) ...[
                      _modeBtn('简谱', DisplayMode.jianpu, Icons.music_note),
                      const SizedBox(width: 2),
                      _modeBtn('五线谱', DisplayMode.staff, Icons.graphic_eq),
                    ],
                    // 「和弦」：仅当该首有和弦谱图片（2026-12-21，来源「和弦数据包」）
                    if (hymn != null && hymn.chordPngPath.isNotEmpty) ...[
                      const SizedBox(width: 2),
                      _modeBtn('和弦', DisplayMode.chord, Icons.library_music),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 合并（单）按钮：在该首的**可播**版本之间循环切换（2026-10-25 用户要求；
  /// 2026-12-23 用户口径：**移动端任何尺寸都只显示这一个按钮**，不出现双按钮）。
  ///
  /// 原来的「鋼琴版 / 人聲版」两个 chip + 👥 占满一行；合并后点按钮即切，宽度省下约 80dp。
  ///
  /// ⚠️ 2026-10-25 实机 bug：此处原先用 [voiceVersions]（**只含人声版**，已滤掉
  /// 鋼琴版）→ 长度恒为 1 → 命中 `length < 2` 直接 return，点按钮**毫无反应**。
  /// 现改用 `AudioService.playableVersions`（全部**有文件**的版本，含鋼琴版）——
  /// 不再纳入「DB 有记录但包内无文件」的版本（Android full 的合唱类），避免切到空版本。
  void _cycleAudioVersion(Hymn hymn) {
    final versions = widget.audio.playableVersions(hymn);
    final current = widget.audio.currentAudioVersion;
    if (versions.length < 2) {
      // 只有一个版本时明确提示，避免"点了没反应"的错觉
      final only = versions.isEmpty ? '鋼琴版' : versions.first;
      LogService.instance.info(
        LogTag.action,
        '切换音频版本（合并按钮）：该首只有一个版本',
        detail: '可用版本: ${versions.join(' / ')} / 当前: $current',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('该首只有「${_voiceLabel(only)}」音频'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    var idx = versions.indexOf(current);
    if (idx < 0) {
      // 记忆/实际版本不在列表里（降级替代、旧数据）→ 优先从人声版接着切
      idx = versions.indexWhere((v) => !v.contains('鋼琴'));
      if (idx < 0) idx = 0;
    }
    final next = versions[(idx + 1) % versions.length];
    LogService.instance.info(
      LogTag.action,
      '切换音频版本（合并按钮）',
      detail: '$current → $next（该首共 ${versions.length} 个版本）',
    );
    _switchVersion(hymn, next);
  }

  Widget _versionBtn({
    required String label,
    required IconData icon,
    required bool active,
    VoidCallback? onTap,
  }) {
    return Material(
      color: active ? AppColors.primary : AppColors.controlBg,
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
        child: Padding(
          // 2026-10-25 用户要求：按钮内除图标/文字外的留白尽量小
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 14,
                  color: active ? Colors.white : AppColors.textSecondary),
              const SizedBox(width: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: active ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 人声版本 = **可播**音频版本中除「钢琴版」外
  ///
  /// 用 [AudioService.playableVersions]（DB 版本表 ∩ 文件存在）：Android full 只打包
  /// 鋼琴版 + 人聲版 → 每首人声可播版本恒为 1 → `👥` 自然不出现（2026-12-04 NG-12 收口）；
  /// Windows 数据齐全 → 与 DB 列表一致，行为零变化。
  List<String> voiceVersions(Hymn hymn) {
    final all = widget.audio.playableVersions(hymn);
    return all.where((v) => !v.contains('鋼琴')).toList();
  }

  String _voiceLabel(String v) =>
      ChineseConvertService.instance.toSimplified(v);

  /// 人声版切换按钮（切到第一个人声版本；多版本列表在播放条）
  Widget _modeBtn(String label, DisplayMode mode, IconData icon) {
    final selected = _mode == mode;
    return Material(
      color: selected ? AppColors.selectedBg : AppColors.controlBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(
          color: selected ? Colors.transparent : AppColors.controlBorder,
          width: 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => _setMode(mode),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 14,
                  color:
                      selected ? AppColors.primary : AppColors.textSecondary),
              const SizedBox(width: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _setMode(DisplayMode mode) {
    if (mode == _mode) return;
    setState(() {
      _mode = mode;
      _page = 0; // 模式切换回到第一节
    });
    _modeFallbackPending =
        false; // 用户显式选择后允许重新判定（E05 回退回写）
    widget.onModeChanged?.call(mode.name);
    LogService.instance.info(
      LogTag.action,
      '切换歌词显示模式: ${mode.name}',
    );
  }

  /// 该模式在当前平台 / 素材形态下是否可用（不可用时 [build] 内容回退为歌词）
  bool _isModeAvailable(DisplayMode mode) {
    switch (mode) {
      case DisplayMode.lyrics:
        return true;
      case DisplayMode.score:
        // 「曲谱」= 简谱网格（`jianpu_*` 三表），**仅 Windows** 提供
        return Platform.isWindows;
      case DisplayMode.jianpu:
      case DisplayMode.staff:
        // 扫描图模式：移动端需检测到扫描图；桌面保持 v1.8.x 行为
        return Platform.isWindows || AudioCapability.hasScores;
      case DisplayMode.chord:
        // 和弦谱（2026-12-21）：按「该首有没有和弦图片」逐首决定（按钮也按此显隐）；
        // 这里恒可用 —— 真的没有时 _buildChord 显示「暂无和弦谱」空态。
        return true;
    }
  }

  /// 模式不可用 → 回退歌词并**回写状态**（E05 修复，2026-11-28）
  ///
  /// 背景：`state.json` 残留 `displayMode=jianpu`（无扫描图）时，内容层回退歌词但
  /// `_mode` 保持 `jianpu`，而回写入口 `onModeChanged` 只由用户点模式按钮触发 →
  /// 状态与实际形态长期不一致（后续导入扫描图会直接进「简谱」）。
  ///
  /// 做法（方案 A）：渲染期检测到不可用时，**post-frame 一次性**把 `_mode` 归一到
  /// `lyrics` 并通知上层持久化；用 [_modeFallbackPending] 防重复调度、防重建递归。
  void _scheduleLyricsFallback(DisplayMode from) {
    if (_modeFallbackPending) return;
    _modeFallbackPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _modeFallbackPending = false;
        return;
      }
      _modeFallbackPending = false;
      if (_mode == DisplayMode.lyrics) return; // 期间已切换（用户/上层）
      setState(() {
        _mode = DisplayMode.lyrics;
        _page = 0;
      });
      widget.onModeChanged?.call(DisplayMode.lyrics.name);
      LogService.instance.info(
        LogTag.ui,
        '显示模式不可用 → 回退歌词并回写状态',
        detail: '原模式: ${from.name}（非 Windows 且未检测到扫描图时不可用）',
      );
    });
  }

  Future<void> _switchVersion(Hymn hymn, String version) async {
    try {
      LogService.instance.info(
        LogTag.action,
        '切换音频版本: ${ChineseConvertService.instance.toSimplified(version)}',
        detail: '诗歌: 第 ${hymn.hymnNumber} 首《${hymn.title}》',
      );
      await widget.audio.switchAudioVersion(version);
      widget.onAudioVersionChanged?.call(version);
      if (mounted) setState(() {});
    } catch (e) {
      LogService.instance.error(
        LogTag.error,
        '切换音频版本异常',
        detail: '版本: $version\n异常: $e',
      );
      _showAudioError();
    }
  }

  // ============ 内容区 ============
  Widget _buildContent(Hymn? hymn) {
    if (hymn == null) {
      return Center(
        child: Text(
          '请在左侧选择一首诗歌',
          style: TextStyle(fontSize: 14, color: AppColors.textTertiary),
        ),
      );
    }

    // 模式不可用（非 Windows 的「曲谱」/ 移动端无扫描图的「简谱·五线谱」）→ 内容回退歌词，
    // 并 post-frame 把状态归一到 lyrics 回写 `state.json`（E05 修复，2026-11-28）。
    if (!_isModeAvailable(_mode)) {
      _scheduleLyricsFallback(_mode);
      return _buildLyrics(hymn);
    }

    switch (_mode) {
      case DisplayMode.lyrics:
        return _buildLyrics(hymn);
      case DisplayMode.score:
        // **仅 Windows 提供「曲谱」模式**（2026-11-17 收紧：移动端与其它桌面平台均不提供）。
        // 若 state.json 里残留 score（旧状态/跨平台同步）→ 回退歌词页。
        return _buildJianpu(hymn);
      case DisplayMode.jianpu:
        // 移动端未检测到扫描图 → 回退歌词（纯文本模式，避免露出"暂无简谱"空页）
        return _buildScore(hymn.numberedPngPath, isEmpty: '暂无简谱');
      case DisplayMode.staff:
        return _buildScore(hymn.staffPngPath, isEmpty: '暂无五线谱');
      case DisplayMode.chord:
        return _buildChord(hymn);
    }
  }

  /// 「和弦谱」：和弦标记 + 简谱数字 + 歌词的印刷页图片（2026-12-21）
  ///
  /// **每首一张**：占 2 页的诗歌在构建图片时已**上下拼成一张**（同 `317_简谱.png` 的做法）→
  /// 这里没有翻页条、也不参与自动翻页（`_pageCount` 恒返回 1）。
  Widget _buildChord(Hymn hymn) {
    if (hymn.chordPngPath.isEmpty) {
      return const FallbackView(message: '暂无和弦谱');
    }
    return _buildScore(hymn.chordPngPath, isEmpty: '暂无和弦谱');
  }
  /// 「曲谱」：**一页一节 + 节内按整小节折行**（单声部主旋律 + 该节歌词行）
  ///
  /// 数据源 `jianpu_*` 三表（列 = 拍点）；**无网格数据时回退**该首简谱扫描图
  /// （老库、未收录、数据异常时不留空白）。
  ///
  /// **2026-10-27 定型**（用户多轮反馈后的最终形态）：
  /// - **一页只显示一节**（`stanza: 当前节`）—— 多节同屏会让 2~3 行歌词混在一起，用户明确不要；
  /// - **节内按整小节折行**（见 `JianpuGridView` 移动端折行）→ 一行 1~2 小节、歌词约 26.5sp；
  /// - 节数 > 1 时叠加「上一节/下一节 + 手自切换」控件。
  ///
  /// 轨迹：C-4「按小节分页 + 全部节同页」→ 2026-10-25「一页一节」→
  /// 2026-10-27 中途误改为「整页形态（全部节同页）」以对齐参考 APK，实机是多节混排
  /// → 定型为「**一页一节 + 折行**」：既拿到大字，又不让多节歌词挤在一起。
  Widget _buildJianpu(Hymn hymn) {
    final stanzas = _jianpu.stanzaCount;
    final total = stanzas > 1 ? stanzas : 1;
    final perStanza = total > 1;
    return Container(
      color: AppColors.lyricsBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 顶部工具行：多节时显示翻页条（曲谱无字号按钮）。
          // 2026-12-06：原为底部 overlay，会压住最后一块小节/歌词行 → 改为独立占位，
          // LayoutBuilder 的可用高随之减少，曲谱字号自动适配。
          if (perStanza) _buildContentToolbar(pageCount: total),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (_jianpu.isEmpty) {
                  if (!_jianpuLoading) {
                    return _buildScore(hymn.numberedPngPath,
                        isEmpty: '暂无简谱');
                  }
                  return const LoadingView(message: '简谱加载中…');
                }
                final stanzaNo =
                    perStanza ? _page.clamp(0, stanzas - 1) + 1 : null;
                final key = 'stanza=$stanzaNo';
                if (_lastPageLogKey != key) {
                  _lastPageLogKey = key;
                  // 字号可测量化（2026-10-27）：折行后的真实列数 / 槽宽 / 字号
                  var maxCols = 0;
                  for (final b in _jianpu.blocks) {
                    if (b.colCount > maxCols) maxCols = b.colCount;
                  }
                  final availW =
                      (constraints.maxWidth - JianpuGridView.padX * 2);
                  final gaps = <int>[
                    for (final b in _jianpu.blocks)
                      JianpuGridView.minLyricColGap(b),
                  ];
                  final gap =
                      gaps.isEmpty ? 1 : gaps.reduce((a, b) => a > b ? a : b);
                  final lyricEm = gap <= 1
                      ? JianpuGridView.lyricFontEmFor
                      : (gap * 0.92).clamp(JianpuGridView.lyricFontEmFor, 2.6);
                  // 平衡点（与渲染同一函数）→ 日志给出**真实每段小节数与字号**
                  final availH = (constraints.maxHeight -
                          JianpuGridView.padTop -
                          JianpuGridView.padBottom)
                      .clamp(60.0, 100000.0);
                  final (bpsLog, slotLog) = JianpuGridView.fitFullPage(
                    _jianpu,
                    availW,
                    availH,
                    gaps,
                    (kind, g) => switch (kind) {
                      JianpuRowKind.note => 1.27,
                      JianpuRowKind.markUp => 0.48,
                      JianpuRowKind.markDown => 0.55,
                      JianpuRowKind.lyric => 1.5,
                      JianpuRowKind.blank => 0.30,
                    },
                  );
                  final slot = slotLog > 0 ? slotLog : availW / 10;
                  LogService.instance.info(
                    LogTag.ui,
                    '曲谱页渲染（一页一节 + 整小节折行）',
                    detail: '第 ${stanzaNo ?? 1} / $stanzas 节'
                        '（块数 ${_jianpu.blocks.length}，最大列数 $maxCols，'
                        '歌词列距 $gap）\n'
                        '可用宽 ${availW.toStringAsFixed(0)}dp / 可用高 ${availH.toStringAsFixed(0)}dp\n'
                        '基准：歌词 ≥18sp（折行优先，允许轻微滚动）；'
                        '估算每段 $bpsLog 小节 / 槽宽 ${slot.toStringAsFixed(1)}dp'
                        ' → 音符 ${(slot * JianpuGridView.noteFontEmFor).toStringAsFixed(1)}sp'
                        ' / 歌词 ${(slot * lyricEm).toStringAsFixed(1)}sp'
                        '（${lyricEm.toStringAsFixed(2)} em）',
                  );
                }
                // **曲谱不跟随「设置 → 字号」与系统字体缩放**（2026-10-27 用户要求）：
                // 曲谱字号由本算法按「列数 / 行数 / 最小可读字号」严格计算，
                // 任何外部缩放都会破坏列对齐与折行结果 → 这里强制关闭文本缩放。
                return MediaQuery.withNoTextScaling(
                  child: JianpuGridView(
                    score: _jianpu,
                    constraints: constraints,
                    // **一页一节**：只显示该节歌词行；节内由组件按整小节折行
                    stanza: stanzaNo,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 文字歌词页（**一页 = 一节**：正歌 + 副歌）
  ///
  /// 2026-12-06（用户选择方案 B）：翻页条与 Android 字号按钮合并进**顶部工具行**，
  /// 不再以 overlay 浮在歌词上 —— 大字号 / 内容可滚动时也不会遮挡。
  Widget _buildLyrics(Hymn hymn) {
    final pages = hymn.lyricPages;
    if (pages.isEmpty) {
      return const EmptyView(
        icon: Icons.lyrics_outlined,
        message: '暂无歌词',
      );
    }
    final page = pages[_page.clamp(0, pages.length - 1)];
    final isMobile = Platform.isAndroid || Platform.isIOS;
    final multiPage = pages.length > 1;

    // 歌词显示区：暖白背景（与左右侧栏冷灰形成轻微色差，便于感知区域大小）
    return Container(
      color: AppColors.lyricsBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 顶部工具行：多页 → 翻页条；Android → 字号 A−/A+（单页也要能调字号）
          if (multiPage || isMobile)
            _buildContentToolbar(
              pageCount: multiPage ? pages.length : null,
              showLyricScale: isMobile,
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final pageView = _buildLyricPage(hymn, page, constraints);
                // 2026-12-29（用户要求，**仅移动端**）：歌词翻页切到「手动」后，在歌词区
                // 左右滑动即可翻页（只换小节，不切诗歌）；「自动」模式下仍由播放进度驱动，
                // 滑动无效（Windows 桌面保持原样，不挂手势）。
                final swipe = !_auto && multiPage && isMobile;
                if (!swipe) return pageView;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    // 向左滑（速度 < 0）= 下一页；向右滑 = 上一页
                    if (v <= -_swipeVelocity) {
                      LogService.instance
                          .info(LogTag.action, '歌词区左滑 → 下一页（手动翻页）');
                      _turnPage(1);
                    } else if (v >= _swipeVelocity) {
                      LogService.instance
                          .info(LogTag.action, '歌词区右滑 → 上一页（手动翻页）');
                      _turnPage(-1);
                    }
                  },
                  child: pageView,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 单页歌词渲染：字号受「铺满显示区」与「每行不换行」双约束
  Widget _buildLyricPage(
      Hymn hymn, LyricPage page, BoxConstraints constraints) {
    final conv = ChineseConvertService.instance;
    // 底部留白：2026-12-06 起翻页条已移出内容区（顶部工具行），
    // 不再需要 56dp 的「避让预留」，两端统一 24dp 呼吸留白。
    const padX = 24.0;
    const padTop = 24.0;
    const padBottom = 24.0;
    final availH =
        (constraints.maxHeight - padTop - padBottom).clamp(100.0, 4000.0);
    final availW = constraints.maxWidth - padX * 2;

    // 总行数：标题 + 本页歌词行
    // （2026-09-21 二轮反馈：「第 N 首」标题已删除——标题栏已有该信息）
    // （2026-09-21 五轮反馈：「第 N 节」标签也已删除——底部翻页条已给出节号）
    // 移动端**不显示诗歌名称**（标题栏已有该信息，2026-11-18 用户要求省出篇幅）
    final isMobile = Platform.isAndroid || Platform.isIOS;
    final showTitle = !isMobile;
    final lineCount = (showTitle ? 1 : 0) + page.lineCount;
    final maxByH = lyricMaxFontByHeight(availH, lineCount);
    final maxByW = lyricMaxFontByWidth(availW, page.maxDisplayWidth);

    // K10c：字号完全由窗口尺寸决定（maxByH/maxByW），不再被固定 baseBody 卡住
    // （否则窗口放大后字号被卡死、无法铺满）。整体 +4 改善最小尺寸可读性，
    // 但**宽度上限是不可破的硬约束**——超过 maxByW 必须回钳，否则长句会被折行
    // （实测 343 首第 1 节 34 字全角句被折成两行，正是用户要求根治的现象）。
    // v1.5.0 字号等级：系数只作用于**高度方向**（行数少时字可更大），
    // 宽度受限的长句不会被放大到折行。
    //
    // 2026-11-11 布局走查修正（仅移动端）：**高度才是瓶颈时不叠加字号系数**。
    // 横屏（914×411dp）实测：availH 仅 ~151dp，maxByH（≈16.8sp）< maxByW，
    // 若仍 ×1.26 再 +4，内容总高必然超出可用高 → 歌词整段滚出可视区（只看得到标题）。
    // 此系数本是"高度有余量时把字放大"，高度不足时放大只会牺牲可见性。
    // 桌面（ls=1.0 且版式基准固定）不进入该分支，golden 基准不变。
    final ls = AppFonts.lyricsScale;
    double size;
    if (isMobile) {
      // **移动端允许折行**（2026-11-18 用户要求）：按折行后的真实行数求字号，
      // 把上下两端的空白吃掉（原「单行不换行」的宽度上限会让字号偏小）。
      final lines = [...page.verseLines, ...page.chorusLines];
      size = lyricMaxFontByWrap(
        availW: availW,
        availH: availH,
        lines: lines,
      );
    } else {
      // 桌面：保持原算法（不折行；golden 基准不变）
      size = maxByH * ls;
      if (size > maxByW) size = maxByW;
      size = size + 4.0 > maxByW ? maxByW : size + 4.0;
    }
    // 歌词字号缩放（**仅 Android**，用户按钮调节，持久化到 state.json）
    // 2026-12-06：改为固定 6 档（`LyricScale`）→ 旧状态的中间值先吸附到最近档
    final userScale = isMobile ? LyricScale.snap(widget.lyricScale) : 1.0;
    final bodySize = (size * userScale).clamp(12.0, 160.0);
    final titleSize = (bodySize * 1.4).clamp(16.0, 40.0);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(padX, padTop, padX, padBottom),
      // 2026-09-22（用户反馈）：内容整体**垂直居中**。
      // 此前用 spaceBetween 把内容摊开铺满（标题贴顶、末行贴底），
      // 结果标题与歌词之间被拉出巨大空隙、整块内容偏上，用户要求居中；
      // 这里保留 minHeight（滚动与居中两不误）并把主轴改为 center——
      // 内容不足显示区时整块居中，超过时正常滚动（顶部不会被裁）。
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: (constraints.maxHeight - padTop - padBottom)
              .clamp(0.0, double.infinity),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (showTitle) ...[
              Text(
                conv.toSimplified(hymn.title),
                style: TextStyle(
                  fontSize: titleSize,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
            ],
            for (final line in page.verseLines)
              Text(
                conv.toSimplified(line),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: bodySize,
                  height: 1.8,
                  color: AppColors.textPrimary,
                ),
              ),
            if (page.hasChorus) ...[
              const SizedBox(height: 18),
              for (final line in page.chorusLines)
                Text(
                  conv.toSimplified(line),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: bodySize,
                    height: 1.8,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  /// 顶部工具行右端的**歌词字号**按钮（A− / A+，仅 Android）
  ///
  /// 2026-12-06：从「歌词区右上角浮层」改为**内容区顶部工具行**的一部分
  /// （与左端翻页条同一行），浮层不再压住歌词。
  ///
  /// 2026-12-06 二次调整（用户要求）：**8 级 → 6 级**（`LyricScale.levels`），
  /// 一次点击移动**一格**；到端点时按钮置灰（不再"点了没反应"）。
  /// 谱面（简谱 / 五线谱扫描图）**不再提供 ＋/－ 按钮**——双指捏合即可缩放，
  /// 原来的浮层按钮会挡住谱面/歌词。
  Widget _buildLyricToolbar() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _lyricScaleBtn(
          icon: Icons.text_decrease,
          tooltip: '缩小歌词字号',
          delta: -1,
        ),
        const SizedBox(width: 4),
        _lyricScaleBtn(
          icon: Icons.text_increase,
          tooltip: '放大歌词字号',
          delta: 1,
        ),
      ],
    );
  }

  /// 字号缩放按钮（`LyricScale` 6 档，一次一格）
  Widget _lyricScaleBtn({
    required IconData icon,
    required String tooltip,
    required int delta,
  }) {
    final current = LyricScale.snap(widget.lyricScale);
    final enabled = LyricScale.canStep(current, delta);
    return Tooltip(
      message: enabled
          ? tooltip
          : '$tooltip（已是${delta > 0 ? '最大' : '最小'}档 '
              '${LyricScale.label(delta > 0 ? LyricScale.max : LyricScale.min)}）',
      child: Material(
        color: AppColors.controlBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: AppColors.controlBorder, width: 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: enabled
              ? () {
                  final next = LyricScale.step(current, delta);
                  if (next == current) return;
                  LogService.instance.info(
                    LogTag.action,
                    '歌词字号缩放: ${LyricScale.label(next)}'
                        '（第 ${LyricScale.indexOf(next) + 1} / '
                        '${LyricScale.levels.length} 档）',
                  );
                  widget.onLyricScaleChanged?.call(next);
                }
              : null,
          child: SizedBox(
            width: 30,
            height: 30,
            child: Icon(
              icon,
              size: 18,
              color: enabled
                  ? AppColors.textPrimary
                  : AppColors.textTertiary.withValues(alpha: 0.6),
            ),
          ),
        ),
      ),
    );
  }

  /// 「手动 / 自动」翻页切换按钮（默认自动：歌词随播放进度切节）
  ///
  /// 2026-12-06（用户要求）：**只出现在播放条最右侧**——原来浮在歌词/曲谱区右上角，
  /// 字号调大后会遮挡内容。桌面与 Android 同一套代码，位置一致；
  /// 无音频形态（lite）没有播放条 → 放在 28dp 浏览条右端，功能入口不丢失。
  ///
  /// [width] 给定时按钮占满该固定宽度（播放条用固定宽度，便于左右配重镜像对称）。
  Widget _buildPagingModeButton({double? width}) {
    final auto = _auto;
    return SizedBox(
      width: width,
      child: Material(
        color: auto ? AppColors.primary : AppColors.controlBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(
            color: auto ? Colors.transparent : AppColors.controlBorder,
            width: 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: _toggleAutoPaging,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: width == null ? 10 : 6,
              vertical: width == null ? 5 : 4,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  auto ? Icons.autorenew : Icons.touch_app_outlined,
                  size: 14,
                  color: auto ? Colors.white : AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  auto ? '自动' : '手动',
                  style: TextStyle(
                    fontSize: 12,
                    color: auto ? Colors.white : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 内容区顶部工具行高度（翻页条胶囊 + Android 字号按钮都能放下）
  static const double _contentToolbarHeight = 38;

  /// 歌词区左右滑动翻页的最小速度（px/s，2026-12-29）：轻扫即翻，
  /// 慢拖 / 纵向滚动不触发（纵向滚动仍由内部 SingleChildScrollView 处理）。
  static const double _swipeVelocity = 250;

  /// 内容区顶部工具行（2026-12-06 用户选择「方案 B」）
  ///
  /// 布局：左 = 翻页条「‹ 第 N / M 节 ›」（多页才出现）；右 = Android 歌词字号 A− / A+。
  /// **2026-12-06 二次修正**：桌面（Windows）没有字号按钮 → 翻页条**居中显示**；
  /// Android 有右侧字号按钮 → 保持「翻页条靠左 + 字号靠右」。
  ///
  /// **独立占位在内容之上**，不再以 overlay 浮在歌词/曲谱上 → 字号调到「大号/最大」
  /// 也不会遮挡；曲谱的 `LayoutBuilder` 因此拿到更小的 `maxHeight`，
  /// `JianpuGridView` 自动按剩余高度排版，无需任何手工补偿。
  Widget _buildContentToolbar({
    int? pageCount,
    bool showLyricScale = false,
  }) {
    final nav = (pageCount != null && pageCount > 1)
        ? _buildPageNav(pageCount, compact: true)
        : null;
    return Container(
      height: _contentToolbarHeight,
      color: AppColors.lyricsBg,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: showLyricScale
          ? Row(
              children: [
                if (nav != null) nav,
                const Spacer(),
                _buildLyricToolbar(),
              ],
            )
          : Center(child: nav ?? const SizedBox.shrink()),
    );
  }

  /// 翻页条胶囊：◀ 上一页 · 第 N / M 节 · 下一页 ▶
  ///
  /// 2026-12-06：不再是底部浮层，改为**放入内容区顶部工具行**（左端）；
  /// 胶囊自带歌词区底色，放在工具行里不需要再为「压字」做背景处理。
  Widget _buildPageNav(int total, {bool byBar = false, bool compact = false}) {
    final current = _page.clamp(0, total - 1);
    final unit = byBar ? '页' : '节';
    final barText = (byBar && _pagination != null && !_pagination!.isEmpty)
        ? '（${_pagination!.pages[current].barRangeLabel}）'
        : '';
    return Container(
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 4)
          : const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.lyricsBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _pageBtn(
            icon: Icons.chevron_left,
            tooltip: current > 0 ? '上一页：第 $current $unit' : '已是第一$unit',
            enabled: current > 0,
            onTap: () => _turnPage(-1),
            compact: compact,
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 8),
            child: Text(
              '第 ${current + 1} / $total $unit$barText',
              style: TextStyle(
                fontSize: compact ? 12 : 13,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _pageBtn(
            icon: Icons.chevron_right,
            tooltip: current < total - 1
                ? '下一页：第 ${current + 2} $unit'
                : '已是最后一$unit',
            enabled: current < total - 1,
            onTap: () => _turnPage(1),
            compact: compact,
          ),
        ],
      ),
    );
  }

  Widget _pageBtn({
    required IconData icon,
    required String tooltip,
    required bool enabled,
    required VoidCallback onTap,
    bool compact = false,
  }) {
    // 移动端紧凑版：32dp 热区（原 48dp）→ 翻页条整体高度≈原来的 2/3
    if (compact) {
      return SizedBox(
        width: 32,
        height: 32,
        child: IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          iconSize: 20,
          icon: Icon(
            icon,
            color: enabled ? AppColors.textPrimary : AppColors.textTertiary,
          ),
          tooltip: tooltip,
          onPressed: enabled ? onTap : null,
        ),
      );
    }
    return IconButton(
      icon: Icon(
        icon,
        size: 26,
        color: enabled ? AppColors.textPrimary : AppColors.textTertiary,
      ),
      tooltip: tooltip,
      onPressed: enabled ? onTap : null,
    );
  }

  Widget _buildScore(String path, {required String isEmpty}) {
    final abs = AppPaths.resolveAsset(path);
    // 网络来源判定与 _ScoreImageView 统一用 startsWith('http')——
    // contains 会让中段含 "http" 的本地路径跳过存在性检查，显示破图
    // 而非「暂无谱面」空态
    if (abs.isEmpty || !(abs.startsWith('http') || _fileExists(abs))) {
      // §3.0 Fallback：无谱面属**静默降级**，不弹错、不给重试
      return FallbackView(message: isEmpty);
    }
    return _ScoreImageView(path: abs);
  }

  bool _fileExists(String path) {
    try {
      return File(path).existsSync();
    } catch (_) {
      return false;
    }
  }

  // ============ 播放条（两层） ============
  /// 浏览导航条（无音频形态）：上一首 / 当前诗歌 / 下一首。
  ///
  /// **高度 28dp**（2026-11-18 用户要求：原 56dp 太高，取一半即可）；
  /// 不出现播放、暂停、进度、时间、音量 —— lite 没有播放能力（§3.1.15）。
  Widget _buildBrowseBar(Hymn? hymn) {
    // 2026-12-29：标题格式与主界面一致（`1 颂赞独一真神`；无音频形态同样口径）
    final title = hymn == null
        ? '未选择诗歌'
        : '${hymn.hymnNumber} '
            '${ChineseConvertService.instance.toSimplified(hymn.title)}';
    return Container(
      color: AppColors.playBarBg,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 28,
          child: Row(
            children: [
              _browseBtn(
                icon: Icons.skip_previous,
                tooltip: '上一首',
                onTap: () => widget.audio.browsePrev(),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              _browseBtn(
                icon: Icons.skip_next,
                tooltip: '下一首',
                onTap: () => widget.audio.browseNext(),
              ),
              const SizedBox(width: 4),
              // 无音频形态（lite）没有播放条 → 自动/手动入口放**浏览条最右端**
              // （与音频形态「播放条最右」位置一致，功能入口不丢失；2026-12-06）
              _buildPagingModeButton(width: _pagingBtnWidth),
              const SizedBox(width: 2),
            ],
          ),
        ),
      ),
    );
  }

  /// 浏览条按钮（28dp 紧凑热区）
  Widget _browseBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 28,
      height: 28,
      child: IconButton(
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
        iconSize: 18,
        icon: Icon(icon, color: AppColors.textPrimary),
        tooltip: tooltip,
        onPressed: onTap,
      ),
    );
  }

  Widget _buildPlayerBar(Hymn? hymn) {
    // 手机判定与 HomeScreen 保持一致：最短边 < 600dp = 手机（横屏也算）
    final size = MediaQuery.sizeOf(context);
    final isPhone = size.shortestSide < 600;
    // 手机横屏（ANDROID_PLAN §3.1.10）：播放条 **64dp 单行**（进度 + 控制同行）
    if (isPhone && size.width > size.height) {
      return Container(
        color: AppColors.playBarBg,
        padding: const EdgeInsets.fromLTRB(12, 0, 6, 0),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                Expanded(child: _buildProgress()),
                const SizedBox(width: 8),
                _buildControlsCompact(hymn),
              ],
            ),
          ),
        ),
      );
    }
    // 手机竖屏（ANDROID_PLAN §3.1）：播放条 72dp 目标，横向留白收紧；
    // 底部手势条 inset 由 SafeArea 吃掉（HomeScreen 的 SafeArea 只管到顶栏）。
    final isNarrow = size.width < 600;
    return Container(
      color: AppColors.playBarBg,
      padding: EdgeInsets.fromLTRB(
        isNarrow ? 10 : 24,
        isNarrow ? 2 : 4,
        isNarrow ? 10 : 24,
        isNarrow ? 0 : 8,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 上层：进度条
            _buildProgress(),
            // 2026-12-23（Android 专属调整，不影响其他平台）：进度行与控制行之间的
            // 间距收窄为现有的一半 —— 窄屏 2 → 1dp、宽屏 6 → 3dp（手机屏更紧凑）。
            // 2026-12-25（用户要求「再缩小一半」）：Android/iOS 窄屏 1 → 0.5dp、宽屏 3 → 1.5dp；
            // 同时把滑轨的上下留白与播放键的图标内边距各收窄（见 _buildProgress / _buildControls），
            // 使「轨道底边 ↔ 播放按钮圆顶」的可见间隔由 ≈35dp 降到 ≈19dp（约一半）。
            SizedBox(
                height: (Platform.isAndroid || Platform.isIOS)
                    ? (isNarrow ? 0.5 : 1.5)
                    : (isNarrow ? 2.0 : 6.0)),
            // 下层：控制按钮 + 人声版本列表（>1 时显示）
            _buildControls(hymn),
          ],
        ),
      ),
    );
  }

  // ============ 播放条右侧按钮簇（2026-12-06） ============
  /// 「自动 / 手动」翻页按钮的固定宽度（播放条最右侧）
  static const double _pagingBtnWidth = 66;

  /// 「人声版本 👥」按钮的固定宽度（紧挨在翻页按钮左侧；仅全量音频版出现）
  static const double _voiceBtnWidth = 48;

  /// 右簇内部间距
  static const double _clusterGap = 4;

  Widget _buildControls(Hymn? hymn) {
    final voices = hymn == null ? <String>[] : voiceVersions(hymn);
    // **版本切换是「全量音频版」专属**（`ANDROID_PLAN §1.4`：单音频版「整行版本行移除」、
    // `👥` 消失）。单音频版的 DB 仍记录多版本（§1.4「DB 不裁剪」，如 `389` 的
    // `四部合唱版` + `四部合唱-1..4部版`），若只按 `voices.length > 1` 判断，
    // 人声版/钢琴版形态会出现设计外的版本切换入口（NG-12，2026-12-04）。
    final showVoices = kFullAudioVariant && voices.length > 1;
    // 右簇固定内容 = 👥（可选）+ 自动/手动。
    // 2026-12-06（用户要求）：自动/手动从内容区右上角移入**播放条最右侧**，
    // 👥 放在它**左侧**（多版本人声切换保持可用）。
    // v1.5.0 方案 B（音量百分比与上一首重叠的结构性根治）+ 2026-12-06 扩展：
    // **左右两侧都用 Expanded（各占 1 份剩余宽）** → 中间播放按钮组严格居中；
    // 左区 = 音量控件（直接占满本区），右区 = 固定宽簇**右对齐**。
    // ⚠️ 2026-12-23 缺陷修复（用户截图：Windows 音量轨道消失）：左区曾额外放
    //   「与右簇等宽的镜像占位」，2026-12-06 右簇从 66dp 涨到 118dp（多了 👥）后，
    //   音量区被挤到只剩 ~107dp → 滑轨画布被 clamp 到下限 40dp → 轨道长度 0（只剩滑块）。
    //   镜像占位对「按钮组居中」毫无作用（两侧 Expanded 等宽已然居中）→ **删除**，
    //   音量区直接拿满本区宽度；几何解算见 `playbar_layout.dart` + 单测
    //   `test/playbar_layout_test.dart`。
    return Row(
      children: [
        // 左区：**Android/iOS 不显示音量控件**（2026-10-28 用户要求：
        // 四个变体都不要音量调节按钮与音量图标 —— 手机用系统音量键即可）。
        // 桌面保留音量滑轨；移动端用空占位，保证中间按钮组仍绝对居中。
        Expanded(
          child: (Platform.isAndroid || Platform.isIOS)
              ? const SizedBox.shrink()
              : _buildVolumeControl(),
        ),
        IconButton(
          icon: Icon(Icons.skip_previous, color: AppColors.textPrimary),
          tooltip: '上一首',
          onPressed: () => widget.audio.playPrev(),
        ),
        StreamBuilder<PlayerStatus>(
          stream: widget.audio.statusStream,
          builder: (context, snap) {
            final status = snap.data ?? PlayerStatus.idle;
            final playing = status == PlayerStatus.playing;
            return IconButton(
              iconSize: 42,
              // 2026-12-25（Android/iOS）：图标上下内边距 8 → 3dp —— 按钮盒 58 → 48dp（与上一首/下一首
              // 同高，触控目标仍 ≥48dp；该按钮占位也决定整行高度）。配合滑轨留白收窄，
              // 「轨道底边 ↔ 播放按钮圆顶」的可见间隔由 ≈35dp → ≈19dp（约一半）。
              padding: (Platform.isAndroid || Platform.isIOS)
                  ? const EdgeInsets.symmetric(horizontal: 8, vertical: 3)
                  : null,
              icon: Icon(
                playing
                    ? Icons.pause_circle_filled
                    : Icons.play_circle_filled,
                color: AppColors.primary,
              ),
              tooltip: playing ? '暂停' : '播放',
              onPressed: () {
                LogService.instance.info(
                  LogTag.action,
                  playing ? '点击播放条：暂停' : '点击播放条：播放',
                );
                widget.audio.togglePlayPause();
              },
            );
          },
        ),
        IconButton(
          icon: Icon(Icons.skip_next, color: AppColors.textPrimary),
          tooltip: '下一首',
          onPressed: () => widget.audio.playNext(),
        ),
        // 右区：与左区**等分**，内部右对齐固定宽簇
        // 👥（全量音频版且有多个可播人声版本）→ 自动/手动（最右）
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (showVoices)
                SizedBox(
                  width: _voiceBtnWidth,
                  child: _buildVoiceListButton(hymn!, voices),
                ),
              if (showVoices) const SizedBox(width: _clusterGap),
              _buildPagingModeButton(width: _pagingBtnWidth),
            ],
          ),
        ),
      ],
    );
  }

  /// 手机横屏播放条（64dp 单行）用的紧凑控制组：
  /// 只保留图标（静音 / 上一首 / 播放·暂停 / 下一首 / 人声版本 / 自动·手动），
  /// 不含滑轨与百分比 —— 横向空间要留给进度条（`ANDROID_PLAN §3.1.10`）。
  Widget _buildControlsCompact(Hymn? hymn) {
    final voices = hymn == null ? <String>[] : voiceVersions(hymn);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 移动端不显示音量/静音图标（2026-10-28 用户定稿：四个变体都不要音量
        // 调节按钮与图标，手机用系统音量键）；桌面横屏保留。
        if (!(Platform.isAndroid || Platform.isIOS))
          ValueListenableBuilder<bool>(
            valueListenable: widget.audio.mutedNotifier,
            builder: (context, muted, _) => IconButton(
              iconSize: 24,
              tooltip: muted ? '取消静音' : '静音',
              icon: Icon(
                muted ? Icons.volume_off : Icons.volume_up,
                color: AppColors.textPrimary,
              ),
              onPressed: () => widget.audio.toggleMute(),
            ),
          ),
        IconButton(
          iconSize: 26,
          tooltip: '上一首',
          icon: Icon(Icons.skip_previous, color: AppColors.textPrimary),
          onPressed: () => widget.audio.playPrev(),
        ),
        StreamBuilder<PlayerStatus>(
          stream: widget.audio.statusStream,
          builder: (context, snap) {
            final playing =
                (snap.data ?? PlayerStatus.idle) == PlayerStatus.playing;
            return IconButton(
              iconSize: 38,
              icon: Icon(
                playing ? Icons.pause_circle_filled : Icons.play_circle_filled,
                color: AppColors.primary,
              ),
              tooltip: playing ? '暂停' : '播放',
              onPressed: () {
                LogService.instance.info(
                  LogTag.action,
                  playing ? '点击播放条：暂停' : '点击播放条：播放',
                );
                widget.audio.togglePlayPause();
              },
            );
          },
        ),
        IconButton(
          iconSize: 26,
          tooltip: '下一首',
          icon: Icon(Icons.skip_next, color: AppColors.textPrimary),
          onPressed: () => widget.audio.playNext(),
        ),
        // 版本切换入口同手机竖屏：**全量版专属**（单音频版 `👥` 消失，§1.4 / NG-12）
        if (kFullAudioVariant && voices.length > 1)
          _buildVoiceListButton(hymn!, voices),
        // 自动/手动翻页：与竖屏一致放在**最右侧**（2026-12-06 用户要求）
        const SizedBox(width: 4),
        _buildPagingModeButton(width: _pagingBtnWidth),
      ],
    );
  }

  /// 播放条左侧音量控件：静音图标 + 滑条 + 音量百分比
  ///
  /// 数据源为 `AudioService.volumeNotifier/mutedNotifier`（ValueNotifier）：
  /// 拖动滑条 / 点击静音 / 快捷键调节，都会更新同一来源并互相刷新。
  ///
  /// v1.5.0 方案 B（结构性根治，叠加于方案 A 的反向缩放策略之上）：
  /// 容器由 Stack+leftMax 手工预算改为 _buildControls 左 Expanded 实分配宽，
  /// 与按钮组由 Flex 布局天然隔离，百分比永不与上一首重叠——
  /// - 图标/百分比反向缩放（画布宽 = 48/系数、38/系数），**视觉恒为 48px/38px**，
  ///   不随字号挤占滑轨空间；
  /// - 滑轨宽度 = 剩余可用画布，上限 150 画布（默认档保持 150 零回归）；
  /// - 滑块/轨道经 SliderTheme 反向缩放（/系数），**视觉恒为 20px/4px**，
  ///   避免「轨道变短、滑块变大」的比例失调。
  ///
  /// ⚠️ 2026-12-23 缺陷修复（用户截图：Windows 上「音量调节的轨道消失」，只剩滑块
  /// 圆点 + 百分比）：原 `avail.clamp(40 / s, 150)` 的下限 40/s 恰好等于 Slider 轨道
  /// 两端内边距之和（overlayRadius 20/s × 2）→ 音量区被挤到下限时**可见轨长 = 0**。
  /// 现改用 `playbar_layout.dart` 的 [resolveVolumeLayout] 纯函数解算：空间不足先
  /// 收起百分比、优先保滑轨；连最小可见轨道都放不下就隐藏滑轨（不留孤点）。
  /// 另：显式指定 `inactiveTrackColor`（原缺省取 M3 派生色，浅底对比过弱）。
  Widget _buildVolumeControl() {
    return ValueListenableBuilder<double>(
      valueListenable: widget.audio.volumeNotifier,
      builder: (context, volume, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: widget.audio.mutedNotifier,
          builder: (context, muted, _) {
            final effective = muted ? 0.0 : volume;
            return LayoutBuilder(
              builder: (context, constraints) {
                final s = AppFonts.scale;
                final iconW = kVolIconVisualW / s; // 视觉恒 24（与图标等宽，无多余空白）
                // 手机竖屏（ANDROID_PLAN §3.1 播放条）：不显示百分比，把 38 画布让给滑轨。
                final isNarrow = MediaQuery.sizeOf(context).width < 600;
                final layout = resolveVolumeLayout(
                  maxWidth: constraints.maxWidth,
                  scale: s,
                  isNarrow: isNarrow,
                );
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: iconW,
                      height: 48,
                      child: Center(
                        // 2026-12-23（用户截图）：图标与滑轨的间隔减半 —— 按钮盒
                        // shrinkWrap 到图标本身（24 × 24），不再有默认 40 最小盒/画布留白。
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          style: IconButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(24, 24),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          iconSize: 24 / s, // 视觉恒 24
                          icon: Icon(
                            muted ? Icons.volume_off : Icons.volume_up,
                            color: AppColors.textPrimary,
                          ),
                          tooltip: muted ? '取消静音（Ctrl+M）' : '静音（Ctrl+M）',
                          onPressed: () => widget.audio.toggleMute(),
                        ),
                      ),
                    ),
                    // 2026-12-23：滑轨**任何情况下都显示**（不再有隐藏分支）
                    SliderTheme(
                        data: SliderThemeData(
                          activeTrackColor: AppColors.primary,
                          // 未激活轨道显式取调色板分隔线色：不依赖 Material 派生色，
                          // 五套配色（含暗夜墨）下轨道都清晰可见。
                          inactiveTrackColor: AppColors.divider,
                          thumbColor: AppColors.primary,
                          // 滑块/轨道反向缩放 → 视觉恒 20px/4px，不随字号变形
                          trackHeight: 4 / s,
                          thumbShape: RoundSliderThumbShape(
                              enabledThumbRadius: 10 / s),
                          // 2026-12-23：overlay 20 → 15（图标↔滑轨间隔减半；滑块本体不变）
                          overlayShape: RoundSliderOverlayShape(
                              overlayRadius: kSliderOverlayRadiusVisual / s),
                        ),
                        child: SizedBox(
                          width: layout.sliderW,
                          child: Slider(
                            value: effective,
                            onChanged: (v) => widget.audio.setVolume(v),
                            semanticFormatterCallback: (v) =>
                                '音量 ${(v * 100).round()}%',
                          ),
                        ),
                      ),
                    if (layout.showPercent)
                      SizedBox(
                        width: kVolPctVisualW / s, // 视觉恒 38
                        child: Center(
                          child: Text(
                            '${(effective * 100).round()}%',
                            textAlign: TextAlign.left,
                            style: TextStyle(
                              fontSize: 12 / s, // 视觉恒 12
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildVoiceListButton(Hymn hymn, List<String> voices) {
    final currentVoice = widget.audio.currentAudioVersion;
    return Tooltip(
      message: '共 ${voices.length} 个人声版本，可选择切换',
      waitDuration: Duration.zero,
      showDuration: const Duration(seconds: 10),
      child: PopupMenuButton<String>(
        tooltip: '人声版本列表',
        initialValue:
            voices.contains(currentVoice) ? currentVoice : voices.first,
        onSelected: (v) => _switchVersion(hymn, v),
        icon: Icon(Icons.groups, size: 22, color: AppColors.textPrimary),
        itemBuilder: (ctx) => [
          for (final v in voices)
            PopupMenuItem(value: v, child: Text(_voiceLabel(v))),
        ],
      ),
    );
  }

  Widget _buildProgress() {
    // `positionStream/durationStream` 是 broadcast 流（无重放）：旋屏/重建部件后收不到历史
    // 事件 → 播放条会显示 0:00 / 0:00（NG-5）。用 service 缓存值作 initialData 回填。
    return StreamBuilder<Duration>(
      initialData: widget.audio.currentPosition,
      stream: widget.audio.positionStream,
      builder: (context, posSnap) {
        final pos = posSnap.data ?? Duration.zero;
        return StreamBuilder<Duration>(
          initialData: widget.audio.currentDuration,
          stream: widget.audio.durationStream,
          builder: (context, durSnap) {
            final dur = durSnap.data ?? Duration.zero;
            return Row(
              children: [
                Text(formatTime(pos),
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
                Expanded(
                  child: Slider(
                    // 2026-12-25（Android/iOS，用户要求「进度条与下方按钮间隔再缩小一半」）：
                    // 显式给上下留白 4dp —— 默认是「浮层高度（48dp）」，轨道上下各留 ~22dp 空白。
                    // 指定后 Slider 高度按「拇指高度 20 + 上下 4」= 28dp 布局 → 轨道下方空白 22 → 12dp。
                    // ⚠️ 一旦指定 padding，Flutter 会把滑轨的**水平内缩**也归零
                    // （slider_parts.dart: `sliderTheme.padding == null ? max(overlay/2, thumb/2) : 0`）
                    // → 必须显式补回 24dp（= 默认浮层半径 24），否则拇指会压到「0:00」文字上。
                    padding: (Platform.isAndroid || Platform.isIOS)
                        ? const EdgeInsets.symmetric(horizontal: 24, vertical: 4)
                        : null,
                    value: dur.inMilliseconds > 0
                        ? pos.inMilliseconds
                            .clamp(0, dur.inMilliseconds)
                            .toDouble()
                        : 0,
                    max: dur.inMilliseconds > 0
                        ? dur.inMilliseconds.toDouble()
                        : 1,
                    onChanged: (v) =>
                        widget.audio.seek(Duration(milliseconds: v.toInt())),
                    // 无障碍（§3.0.5）：TalkBack 读到「播放进度 1 分 23 秒」
                    semanticFormatterCallback: (v) =>
                        '播放进度 ${formatTime(Duration(milliseconds: v.toInt()))}',
                  ),
                ),
                Text(formatTime(dur),
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
              ],
            );
          },
        );
      },
    );
  }

  void _showAudioError() {
    if (!mounted) return;
    final err = widget.audio.lastError;
    final msg = (err == null || err.isEmpty) ? '音频加载失败' : '音频加载失败：$err';
    LogService.instance.error(LogTag.error, '音频加载失败（Toast）', detail: msg);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// 谱面图片查看器（简谱/五线谱）——宽度驱动缩放。
///
/// 替代旧 `InteractiveViewer`（默认 maxScale=2.5，纵向长图放大后宽度仍到不了
/// 歌词区边缘，两侧空白无法利用）。新语义：
/// - **最小宽度** = 初始 contain 显示宽度（不放大不缩小，即原默认视图）；
/// - **最大宽度** = 歌词区当前显示宽度（`LayoutBuilder` 实时取值，窗口拉伸/
///   最大化/字号等级变化自动跟随）；
/// - 滚轮语义（两条固定规则，消除缩放与滚动的双响应冲突）：
///   · **Ctrl+滚轮 = 缩放**：宽度在 [初始宽, 歌词区宽] 间连续变化，高度按
///     图片宽高比同步变大；
///   · 普通滚轮 = 上下滚动（内容不足一屏时无滚动空间，自然不动）；
///   · 缩放时经 `PointerSignalResolver` 认领事件，阻止 Scrollable 同时滚动；
///   · 认领 Listener 必须置于滚动内容**内部**（命中测试路径深者先注册
///     resolver，外层 Listener 会输给 Scrollable 内部监听器）；
/// - 横向图（初始宽度已=歌词区宽）缩放区间退化为 [1,1]，只剩纵向滚动，
///   与"放大宽度不超过歌词区"约束一致；
/// - 换歌/换谱面（path 变化）时缩放自动复位为初始。
///
/// **2026-12-06（用户要求）**：不再提供右上角 ＋/－ 浮层按钮（会压住谱面/歌词），
/// 只用标准触摸手势：**双指捏合缩放 / 单指拖动 / 双击复位**。
class _ScoreImageView extends StatefulWidget {
  final String path;

  const _ScoreImageView({required this.path});

  @override
  State<_ScoreImageView> createState() => _ScoreImageViewState();
}

class _ScoreImageViewState extends State<_ScoreImageView> {
  /// 滚轮缩放速度：每像素滚动量对应的指数缩放因子
  static const double _wheelZoomSpeed = 0.0015;

  /// 解码分辨率倍率：**视口宽 × 设备像素比 × 该系数**
  ///
  /// 扫描图常见 2480×3508（A4 300dpi），全尺寸解码 ≈35 MB/张；连开几首即 OOM。
  /// 按 2 倍余量解码（手机约 4~8 MB/张）既够「铺满放大」查看，也不撑爆内存。
  static const double _decodeScale = 2.0;

  Size? _natural; // 解码后的像素尺寸（等比缩放，比例与原图一致）
  double _zoom = 1.0; // 1=初始宽度；上限=歌词区宽/初始宽（build 内钳制）
  final ScrollController _scroll = ScrollController();
  ImageStream? _stream;
  ImageStreamListener? _listener;

  /// 当前解码宽度（0 = 尚未确定，见 build 的首帧调度）
  int _decodeWidth = 0;

  /// 是否已排入首帧后的解码调度（防重复）
  bool _resolveScheduled = false;

  /// 缩放上限（ANDROID_PLAN §3.11：`maxScale = 3.0×`，相对 contain 宽度）
  static const double _maxScale = 3.0;

  /// 手机触摸缩放/平移的变换控制器（桌面走原有滚轮 + 滚动逻辑，不受影响）
  final TransformationController _ivController = TransformationController();

  bool get _isNetwork => widget.path.startsWith('http');

  @override
  void initState() {
    super.initState();
    // 解码在首帧布局后按视口宽度决定（需要 constraints 才能算出解码尺寸），见 build。
  }

  /// 按解码宽度构造 provider（`_resolve` 与 `_buildImage` **必须用同一参数**，
  /// 否则 `ImageCache` 键不同 → 同一张图被解码两次，内存翻倍）。
  ImageProvider _provider(int decodeW) {
    if (_isNetwork) return NetworkImage(widget.path);
    final file = File(widget.path);
    if (decodeW <= 0) return FileImage(file);
    return ResizeImage(FileImage(file), width: decodeW, allowUpscaling: false);
  }

  String _baseName() {
    final p = widget.path;
    final i = p.lastIndexOf(RegExp(r'[/\\]'));
    return i >= 0 ? p.substring(i + 1) : p;
  }

  void _resolve(int decodeW) {
    _decodeWidth = decodeW;
    _stream = _provider(decodeW).resolve(ImageConfiguration.empty);
    _listener = ImageStreamListener(
      (info, _) {
        if (!mounted) return;
        final w = info.image.width;
        final h = info.image.height;
        LogService.instance.info(
          LogTag.ui,
          '谱面图片解码完成',
          detail: '${_baseName()} → ${w}x$h（目标宽 $decodeW）',
        );
        setState(() => _natural = Size(w.toDouble(), h.toDouble()));
      },
      onError: (e, s) {
        LogService.instance.error(LogTag.ui, '谱面图片解码失败',
            detail: '${widget.path}\n$e');
      },
    );
    _stream!.addListener(_listener!);
  }

  @override
  void didUpdateWidget(covariant _ScoreImageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      _detachStream();
      _natural = null;
      _zoom = 1.0;
      // 换谱面除复位缩放外，滚动位置也回顶部——否则停在谱尾切歌时，
      // 旧 offset 被钳位到新内容的随机位置（排帧：等新图布局完成后生效）
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
      });
      // 重新解码交给 build 的首帧调度（_stream == null 时会按新视口宽重算）。
    }
  }

  void _detachStream() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    _stream = null;
    _listener = null;
  }

  @override
  void dispose() {
    _detachStream();
    _scroll.dispose();
    _ivController.dispose();
    super.dispose();
  }

  // ============ 手机缩放包络（§3.11） ============

  /// 双击复位到 contain（§3.11「双击 → 复位到 contain」）
  ///
  /// 2026-12-06：谱面 ＋/－ 按钮已移除（用户要求，双指捏合足够），
  /// 双击复位是唯一保留的显式缩放手势。
  void _resetZoom() {
    _ivController.value = Matrix4.identity();
    LogService.instance
        .info(LogTag.ui, '谱面缩放复位', detail: '双击 → 1.00×（contain）');
  }

  void _logZoom() {
    final s = _ivController.value.getMaxScaleOnAxis();
    LogService.instance.info(
      LogTag.ui,
      '谱面缩放',
      detail: '${s.toStringAsFixed(2)}×（范围 1.00~${_maxScale.toStringAsFixed(2)}×）',
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final vpW = constraints.maxWidth;
      final vpH = constraints.maxHeight;

      // 首帧后按视口宽决定解码尺寸。
      // 不能在 build 里直接 resolve：若该图已在 ImageCache，listener 会**同步**回调
      // setState → 触发 "setState() called during build"。
      if (_stream == null && !_resolveScheduled && vpW > 0) {
        final dpr = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 1.0;
        final decodeW = (vpW * dpr * _decodeScale).round().clamp(320, 2048);
        _resolveScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _resolveScheduled = false;
          if (!mounted) return;
          _resolve(decodeW);
        });
      }
      else if (_stream != null && !_resolveScheduled && _decodeWidth > 0) {
        // 视口宽度**显著变化**（旋屏 / 收起侧栏 / 改字号等级）→ 重新按新宽度解码。
        // 实测：字号 ×1.9 + 左栏展开时内容区仅 ~82dp，解码宽被压到 432px；
        // 若此后视口变宽而沿用该图，放大查看会明显模糊。
        final dpr = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 1.0;
        final decodeW = (vpW * dpr * _decodeScale).round().clamp(320, 2048);
        if ((decodeW - _decodeWidth).abs() > _decodeWidth * 0.5) {
          _resolveScheduled = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _resolveScheduled = false;
            if (!mounted) return;
            _detachStream();
            _resolve(decodeW);
          });
        }
      }

      final natural = _natural;

      // 初始显示宽高：图片 contain 进可视区且不放大的结果。
      // 纵向长图 → 受高度限制，baseW < vpW（两侧留白）；横向宽图 → 受宽度限制。
      double baseW = vpW;
      double baseH = vpH;
      if (natural != null && natural.width > 0 && natural.height > 0) {
        final fit = math.min(vpW / natural.width, vpH / natural.height);
        final f = math.min(fit, 1.0);
        baseW = natural.width * f;
        baseH = natural.height * f;
      }

      // ---------- 手机：标准触摸缩放包络（ANDROID_PLAN §3.11）----------
      // minScale = contain 宽（1.0×）；maxScale = 3.0×；双击复位到 contain；
      // 边界回弹 24dp；横竖屏切换时交互矩阵保持不变（比例自然延续）。
      //
      // 2026-12-06（用户要求）：**去掉右上角的 ＋/－ 浮层按钮** ——
      // 双指捏合已能完成缩放，而那两个圆按钮正好压在谱面/歌词上。
      // 双击复位保留（标准手势，不占视觉空间）。
      // 桌面仍走下方的「滚轮缩放 + 纵向滚动」逻辑，行为零改动。
      final mq = MediaQuery.sizeOf(context);
      if (mq.shortestSide < 600 && natural != null) {
        return GestureDetector(
          onDoubleTap: _resetZoom,
          child: InteractiveViewer(
            transformationController: _ivController,
            minScale: 1.0,
            maxScale: _maxScale,
            boundaryMargin: const EdgeInsets.all(24), // §3.11 边界回弹 24dp
            onInteractionEnd: (_) => _logZoom(),
            child: SizedBox(
              width: baseW,
              height: baseH,
              child: _buildImage(baseW, baseH),
            ),
          ),
        );
      }
      // 放大上限：图片宽度恰好铺满歌词区当前显示宽度
      final maxZoom = baseW > 0 ? vpW / baseW : 1.0;
      final zoom = _zoom.clamp(1.0, maxZoom);
      final dispW = baseW * zoom;
      final dispH = natural != null && natural.width > 0
          ? dispW * natural.height / natural.width
          : vpH;
      final canScrollV = dispH > vpH + 1;

      Widget child = SingleChildScrollView(
        controller: _scroll,
        physics: const ClampingScrollPhysics(),
        child: SizedBox(
          // 不足一屏时等高居中；超出时按放大后真实高度供滚动条向下查看
          height: canScrollV ? dispH : vpH,
          // 滚轮监听必须放在滚动内容内部：Scrollable 经
          // PointerSignalResolver「先注册者赢」处理滚轮，而命中路径
          // 深者优先——放外层会被 Scrollable 抢走，Ctrl+滚轮缩放时会同时滚动
          child: Listener(
            onPointerSignal: (e) => _onWheel(e, maxZoom),
            child: Center(child: _buildImage(dispW, dispH)),
          ),
        ),
      );
      if (canScrollV) {
        child = Scrollbar(
          controller: _scroll,
          thumbVisibility: true,
          child: child,
        );
      }
      return child;
    });
  }

  /// 滚轮语义：普通滚轮 = 上下滚动（交给 Scrollable）；
  /// Ctrl+滚轮 = 缩放（并向 resolver 认领事件，阻止滚动视图同时滚动）
  void _onWheel(PointerSignalEvent e, double maxZoom) {
    if (e is! PointerScrollEvent || _natural == null) return;
    if (!HardwareKeyboard.instance.isControlPressed) return; // 普通滚轮 = 滚动
    // 先于 Scrollable 注册（本 Listener 命中路径更深），
    // 空回调仅用于占住 resolver，使 Scrollable 的注册被忽略
    GestureBinding.instance.pointerSignalResolver
        .register(e, (PointerSignalEvent _) {});
    final factor = math.exp(-e.scrollDelta.dy * _wheelZoomSpeed);
    setState(() => _zoom = (_zoom * factor).clamp(1.0, maxZoom));
  }

  Widget _buildImage(double w, double h) {
    final img = _isNetwork
        ? Image.network(widget.path,
            width: w, height: h, fit: BoxFit.contain, errorBuilder: _imageError)
        : Image(
            // 与 _resolve 使用同一 provider（ResizeImage 以解码宽为键）→ 共享 ImageCache，
            // 同一张图只解码一次；`cacheWidth` 也在此生效，避免全尺寸解码撑爆内存。
            image: _provider(_decodeWidth),
            width: w,
            height: h,
            fit: BoxFit.contain,
            errorBuilder: _imageError,
          );
    return _applyDarkTreatment(img);
  }

  /// 深色主题下的扫描谱面处理（`ANDROID_PLAN §3.10` **定稿**）
  ///
  /// - 浅色主题：原样（白底图本来就合适）
  /// - 深色 + `dim`（默认）：原色 + **20% 黑遮罩** —— 保留白底可读性、只降亮度
  ///   （反色会丢印刷谱细节，不采用；强制浅色违背用户选择）
  /// - 深色 + `invert`：反色（实验项，供用户自行对比）
  /// - 深色 + `original`：原样
  ///
  /// 曲谱网格不受影响（自绘 + `AppColors` 语义色）。
  Widget _applyDarkTreatment(Widget image) {
    final isDark =
        ThemeController.instance.current.brightness == Brightness.dark;
    if (!isDark) return image;
    return ValueListenableBuilder<String>(
      valueListenable: ScoreDisplayPrefs.instance.modeNotifier,
      builder: (context, mode, _) {
        if (mode == 'invert') {
          return ColorFiltered(
            colorFilter: const ColorFilter.matrix(<double>[
              -1, 0, 0, 0, 255, //
              0, -1, 0, 0, 255, //
              0, 0, -1, 0, 255, //
              0, 0, 0, 1, 0, //
            ]),
            child: image,
          );
        }
        if (mode == 'dim') {
          return Stack(
            fit: StackFit.passthrough,
            children: [
              image,
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    color: Colors.black
                        .withValues(alpha: ScoreDisplayPrefs.dimAlpha),
                  ),
                ),
              ),
            ],
          );
        }
        return image;
      },
    );
  }

  Widget _imageError(BuildContext context, Object error, StackTrace? stack) =>
      const Icon(Icons.broken_image);
}
