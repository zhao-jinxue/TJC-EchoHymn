import 'dart:async';

import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../models/hymn.dart';
import '../models/audio_complement.dart';
import '../models/autoplay_policy.dart';
import '../models/playback_prefs.dart';
import '../models/audio_route_policy.dart';
import '../models/audio_version_whitelist.dart';
import '../models/media_control_policy.dart';
import '../app_feature.dart';
import 'app_paths.dart';
import 'audio_handler.dart';
import 'log_service.dart';
import '../platform/audio_route_monitor.dart';
import '../platform/media_control_monitor.dart';
import '../platform/window_controls.dart';

/// 桌面系统能力（系统音量通道；Android 空实现）

/// 播放器状态
enum PlayerStatus { idle, loading, playing, paused, error }

/// 音频播放服务：封装 audioplayers
///
/// 用 `DeviceFileSource(path)` 直传本地文件路径（不经 URI 编码），
/// 根治中文/繁体路径经 `Uri.file` 编码导致的「Loading interrupted」问题。
/// 走 Windows Media Foundation 系统解码器（m4a/mp3 原生支持），零外部下载。
class AudioService {
  /// 全局唯一实例引用（供全局快捷键等场景使用；由 HomeScreen 创建后赋值，
  /// dispose 时清空）。与 LogService.instance 同一风格。
  static AudioService? instance;

  final AudioPlayer _player = AudioPlayer();
  final StreamController<PlayerStatus> _statusCtrl =
      StreamController<PlayerStatus>.broadcast();
  final StreamController<Duration> _positionCtrl =
      StreamController<Duration>.broadcast();
  final StreamController<Duration> _durationCtrl =
      StreamController<Duration>.broadcast();

  Hymn? _currentHymn;
  /// 当前变体的**默认音频版本**（`ANDROID_PLAN §1.4` ④）
  ///
  /// - 全量版 / 钢琴版 → `鋼琴版`
  /// - **人声版 → `人聲版`**（此前硬编码 `鋼琴版`，会导致人声版包优先播鋼琴音频，属真实缺陷）
  /// - 读谱版（lite）无播放能力，取 `鋼琴版` 占位即可
  ///
  /// 唯一口径见 `app_feature.dart` 的 [defaultAudioVersionFor]（`HomeScreen` 恢复
  /// `state.json` 时也用同一个函数，避免两处口径再次分叉 —— NG-11，2026-12-03）。
  static String _variantDefaultVersion() => defaultAudioVersionFor(kAudioVariant);

  String _currentAudioVersion = _variantDefaultVersion(); // 记忆版本（用户偏好，切歌选版本用）
  String _actualAudioVersion = _variantDefaultVersion(); // 实际播放版本（UI 高亮用，含降级场景）

  /// 实际取文件的 DB 版本键（**与呈现版本区分**，见 `playHymn` 的 `fileVersion`）
  ///
  /// 与 [currentAudioVersion] 仅在「缺口互补 / 真替代」时不同（如呈现 `人聲版`、
  /// 实际文件 `四部合唱版`）。歌词自动翻页取**前奏时长**（`tjc_hymn.audio_intros`）
  /// 必须用这个键，否则互补曲目查不到前奏。
  String _currentFileVersion = _variantDefaultVersion();

  /// 媒体会话（Android 通知栏/锁屏）；桌面为 null（D-2）
  EchoHymnAudioHandler? _mediaHandler;

  /// 最近一次播放位置（**媒体会话进度 + 播放条 `initialData` 回读**共用）
  Duration _lastPosition = Duration.zero;

  /// 最近一次音频总时长（播放条 `initialData` 回读用）
  ///
  /// `positionStream` / `durationStream` 是 **broadcast 流（无重放）**：旋屏等场景重建
  /// `StreamBuilder` 后收不到历史事件 → 播放条显示 `0:00 / 0:00`（NG-5）。
  /// 故 service 侧保留最后一次值，供 `hymn_display` 的 `initialData` 回填。
  Duration _lastDuration = Duration.zero;

  /// 上次向媒体会话推送的毫秒时间戳（**节流 1s**，避免高频跨平台调用）
  int _lastPushMs = 0;
  bool _disposed = false;
  String? lastError; // 最近一次播放错误（Toast 展示用）

  // 音量 / 静音（默认 100%）
  double _volume = 1.0;
  bool _muted = false;

  /// 音量状态通知（**UI 与快捷键共用的唯一数据源**）：
  /// 播放条音量控件（图标/滑条/百分比）与全局快捷键（Ctrl+↑↓ / Ctrl+M）
  /// 都通过 AudioService 读写，任何一方改变都经此通知刷新对方，避免各调各的。
  final ValueNotifier<double> volumeNotifier = ValueNotifier<double>(1.0);
  final ValueNotifier<bool> mutedNotifier = ValueNotifier<bool>(false);

  /// 上一次「上一首/下一首」切换时间（K17 快速连点防抖）
  DateTime _lastSwitchAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// 当前歌曲变化回调（播放新歌/加载恢复歌时触发，供上层保存状态）
  void Function()? onCurrentChanged;

  /// 播放列表（当前上下文：诗歌列表 / 默认歌单 / 个人歌单）
  List<Hymn> _playlist = const [];
  int _currentIndex = -1;

  AudioService() {
    instance = this;
    LogService.instance
        .info(LogTag.lib, '音频播放库加载完成（audioplayers 6.x / 系统原生解码器）');
    _init();
  }

  /// 配置 Android 音频上下文（`ANDROID_PLAN §6` **D-1 音频焦点**）
  ///
  /// - `audioFocus: gain` → 来电 / 其他 App 播放时**系统要求本播放器让出焦点**，
  ///   `audioplayers` 的 Android 实现会自动暂停，恢复后由 App 的播放状态机续播；
  /// - `usageType: media` + `contentType: music` → 被系统识别为媒体音频
  ///   （音量键调"媒体音量"、通知栏分组正确、蓝牙路由按媒体音频选择）；
  /// - `stayAwake: true` → 息屏时不因屏幕锁定被静音（`AudioManager` 层面）。
  ///
  /// 桌面（Windows）无此概念，直接跳过。
  Future<void> _applyAndroidAudioContext() async {
    if (!Platform.isAndroid) return;
    try {
      await _player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            audioMode: AndroidAudioMode.normal,
            stayAwake: true,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
        ),
      );
      LogService.instance.info(
        LogTag.play,
        '音频上下文已配置（Android）',
        detail: 'audioFocus=gain / usage=media / contentType=music / stayAwake=true',
      );
    } catch (e, st) {
      LogService.instance.exception('配置音频上下文失败', e, st);
    }
  }

  /// 关联媒体会话并立即推送一次当前状态（Android；桌面为 null 时无操作）
  void attachMediaHandler(EchoHymnAudioHandler handler) {
    _mediaHandler = handler;
    handler.attach(this);
    _pushMediaSession();
    LogService.instance.info(LogTag.play, '媒体会话已就绪（通知栏/锁屏可控）');
  }

  /// 把「当前曲目 + 播放状态 + 进度」推给系统（通知栏/锁屏/蓝牙）
  void _pushMediaSession() {
    final h = _mediaHandler;
    final hymn = _currentHymn;
    if (h != null) {
      if (hymn != null) {
        h.pushItem(
          id: hymn.hymnNumber,
          title: hymn.title,
          artist: _actualAudioVersion,
          duration: null,
        );
      }
      h.pushState(playing: isPlaying, position: _lastPosition);
    }
    // Windows：把当前曲目 / 播放状态同步给系统媒体控件（SMTC，蓝牙设备控制用）
    if (hymn != null) {
      unawaited(MediaControlMonitor.updateNowPlaying(
        title: hymn.title,
        artist: _actualAudioVersion,
        playing: isPlaying,
      ));
    }
  }

  Future<void> _init() async {
    // D-1 音频焦点（ANDROID_PLAN §6）：先配置音频上下文，再挂事件监听
    await _applyAndroidAudioContext();
    // 时长 / 进度
    _player.onDurationChanged.listen((d) {
      _lastDuration = d;
      if (!_durationCtrl.isClosed) _durationCtrl.add(d);
    });
    _player.onPositionChanged.listen((p) {
      if (!_positionCtrl.isClosed) _positionCtrl.add(p);
      _lastPosition = p;
      // 通知栏/锁屏进度：**最多每秒推一次**（避免高频跨平台调用）
      if (_mediaHandler != null) {
        final now = DateTime.now().millisecondsSinceEpoch;
        if (now - _lastPushMs >= 1000) {
          _lastPushMs = now;
          _pushMediaSession();
        }
      }
    });

    // 状态
    _player.onPlayerStateChanged.listen((state) {
      // 蓝牙断开监视：播放中才启用原生轮询兜底（Android；2026-12-25 v2.1.0 加固）
      unawaited(AudioRouteMonitor.setPlaybackActive(state == PlayerState.playing));
      switch (state) {
        case PlayerState.playing:
          _emitStatus(PlayerStatus.playing);
          break;
        case PlayerState.paused:
        case PlayerState.stopped:
        case PlayerState.completed:
          _emitStatus(PlayerStatus.paused);
          break;
        case PlayerState.disposed:
          break;
      }
    });

    // 播放完成 → 自动下一首（唯一通道，避免与状态流双触发）
    _player.onPlayerComplete.listen((_) {
      // 「自动播放」关闭时**不自动切下一首**（停在本首，等用户点播放键；2026-12-29）
      if (!AutoPlayPolicy.shouldAdvanceOnComplete(
        autoPlayEnabled: PlaybackPrefs.instance.autoPlay,
      )) {
        final h = _currentHymn;
        LogService.instance.info(
          LogTag.play,
          '播放结束：自动播放已关闭 → 不自动播放下一首',
          detail: '停在第 ${h?.hymnNumber ?? '-'} 首《${h?.title ?? '-'}》',
        );
        return;
      }
      playNext();
    });

    // 蓝牙输出设备断开 → 自动暂停（2026-12-25；Windows / Android 全部带播放能力的形态）
    // lite 无播放能力（kHasAudio == false）→ 不注册监视，不产生任何平台调用。
    if (kHasAudio) {
      unawaited(AudioRouteMonitor.start(handleAudioOutputLost));
      // 蓝牙设备媒体控制（上一首 / 下一首 / 暂停 / 播放，2026-12-26）：
      // Android 由既有 audio_service 媒体会话承载（本调用直接返回）；
      // Windows 走 SMTC 通道（本调用注册系统媒体控件）。
      unawaited(MediaControlMonitor.start(handleMediaControlAction));
    }
  }

  // ---- 对外接口 ----

  Stream<PlayerStatus> get statusStream => _statusCtrl.stream;
  Stream<Duration> get positionStream => _positionCtrl.stream;
  Stream<Duration> get durationStream => _durationCtrl.stream;

  /// 最近一次播放位置（broadcast 流无重放 → 部件重建时用 `initialData` 回读，NG-5）
  Duration get currentPosition => _lastPosition;

  /// 最近一次总时长（同上；换歌/加载失败时被 [_resetProgress] 清零）
  Duration get currentDuration => _lastDuration;

  Hymn? get currentHymn => _currentHymn;

  /// 当前**实际播放**的音频版本（UI 版本栏高亮用；降级场景显示实际版本，C14）
  String get currentAudioVersion => _actualAudioVersion;

  /// 当前**实际取文件**的版本键（`audio_versions` 的键；缺口互补 / 替代时与呈现版本不同）
  String get currentFileVersion => _currentFileVersion;

  /// 该首在 [version] 下**是否真有可播文件**（`ANDROID_PLAN §1.4` ⑤）
  ///
  /// 不能只看 `audioVersions.containsKey`：DB 里可能残留"有记录但文件未下载/未打包"的版本
  /// （实测第 `249` 首在钢琴版包里 DB 仍记着 `鋼琴版` 键，但文件不存在）——
  /// 那种情况下必须走**替代**，否则用户点播放只会得到「无音频文件」。
  bool _hasAudioFile(Hymn hymn, String version) {
    final rel = hymn.audioVersions[version];
    if (rel == null || rel.isEmpty) return false;
    final abs = AppPaths.resolveAsset(rel);
    if (abs.isEmpty) return false;
    try {
      return File(abs).existsSync();
    } catch (_) {
      return false;
    }
  }

  /// 替代候选顺序（`ANDROID_PLAN §1.4` ⑤）
  ///
  /// 单音频版缺本版音频时，优先挑**最接近本版音**的版本：
  /// - 人声版：`人聲版` > `四部合唱版` > `四部合唱-N部版` > 其它合唱 > 其它（鋼琴版垫底）
  /// - 钢琴版：`鋼琴版` > 含「人聲」的版本 > 其它
  ///
  /// **不能直接用 DB 的 `audio_version_list` 顺序**：人声版的该列表是
  /// `[鋼琴版, 四部合唱版, ...]`，取首个有文件的会落到鋼琴版 ——
  /// 而计划明确「人声版 `3`/`389` → 四部合唱版」（2026-11-11 实测发现的规则缺陷）。
  ///
  /// 2026-12-10：候选**先过变体白名单**（[allowedAudioVersionsNow]）——
  /// 设备装了全量人声音频后，替代不允许再落到 `四部合唱-N部版`（单声部伴奏）。
  ///
  /// **2026-12-21（Windows 多声部修复）**：白名单只对移动端生效
  /// （[kChoirPartWhitelistEnabled]）；桌面保留 DB 全版本，多声部人声照旧可选。
  /// [restrictChoirParts] 供单测显式指定平台口径（缺省读运行期平台）。
  static List<String> substitutionOrder(Hymn hymn, {bool? restrictChoirParts}) {
    final all = <String>[
      if (hymn.audioVersionList.isNotEmpty) ...hymn.audioVersionList,
      ...hymn.audioVersions.keys,
    ];
    final restrict = restrictChoirParts ?? kChoirPartWhitelistEnabled;
    final allowed = restrict ? allowedAudioVersionsNow(hymn.hymnNumber) : null;
    final unique = <String>[];
    for (final v in all) {
      if (allowed != null && !allowed.contains(v)) continue;
      if (!unique.contains(v)) unique.add(v);
    }
    int rank(String v) {
      if (kAudioVariant == AudioVariant.vocal) {
        if (v == '人聲版') return 0;
        if (v == '四部合唱版') return 1;
        if (v.startsWith('四部合唱')) return 2;
        if (v.contains('合唱')) return 3;
        if (v.contains('鋼琴')) return 9;
        return 5;
      }
      if (kAudioVariant == AudioVariant.piano) {
        if (v == '鋼琴版') return 0;
        if (v.contains('人聲')) return 1;
        return 5;
      }
      return 0;
    }

    unique.sort((a, b) => rank(a).compareTo(rank(b)));
    return unique;
  }

  /// 当前播放是否用了**替代音频**（`ANDROID_PLAN §1.4` ⑤）
  ///
  /// **2026-12-06 起互补音源不算替代**：`3`/`389`（四部合唱）、7 首（鋼琴版）等
  /// 有限枚举的「缺口互补」由 [kAudioComplement] 解析，**按本类型呈现**
  /// （`_actualAudioVersion` 仍是 `人聲版` / `鋼琴版`）→ 本判据自然为 `false`，
  /// 顶栏不再追加「（替代音频）」。
  ///
  /// 判据：变体期望版本 ≠ 实际播放版本（仅单音频版可能有值）。
  bool get isSubstitutedVersion {
    if (!kSingleAudioVariant) return false;
    final expected =
        kAudioVariant == AudioVariant.piano ? '鋼琴版' : '人聲版';
    return _currentHymn != null && _actualAudioVersion != expected;
  }

  /// 用户**记忆**的音频版本（切歌选版本用；降级不覆盖记忆）
  String get preferredAudioVersion => _currentAudioVersion;

  int get currentIndex => _currentIndex;
  bool get isPlaying => _player.state == PlayerState.playing;

  /// 当前播放列表（用于 UI 显示）
  List<Hymn> get playlist => _playlist;

  /// 当前可用的音频版本（按数据库 audio_version_list）
  ///
  /// ⚠️ 这是 **DB 视图**（`ANDROID_PLAN §1.4`：DB 不裁剪，保留 11 种版本记录）。
  /// UI 需要「用户真能切过去并出声」的列表时请用 [playableVersions]。
  List<String> availableVersions(Hymn hymn) {
    if (hymn.audioVersionList.isNotEmpty) return hymn.audioVersionList;
    if (hymn.audioVersions.isNotEmpty) return hymn.audioVersions.keys.toList();
    return const [];
  }

  /// **可播**版本 = DB 版本表 ∩ **变体白名单** ∩ 文件存在
  ///
  /// 三层判据缺一不可（2026-12-10 补第 2 层）：
  /// 1. **变体白名单**（[allowedAudioVersionsNow]）：只承认本变体设计内的版本，
  ///    把 `合唱-N部版` / `四部合唱-N部版` 这类单声部伴奏挡在呈现层之外 ——
  ///    设备现在可能装载**全量人声音频**（Windows 素材 / Android「全量人声」包），
  ///    若只靠「文件存在」，`389` 会冒出 5 个可播版本（NG-12 的镜像问题）。
  /// 2. **文件存在**（`_hasAudioFile`）：DB 可能残留「有记录但包内无文件」的版本
  ///   （Android full 不打包合唱类），点过去只会报「无音频文件」。
  /// 3. 顺序沿用 DB 的 `audio_version_list`（不重排、不去重）。
  ///
  /// 判据与 [playHymn] / [_resolveActualVersion] 完全一致。
  List<String> playableVersions(Hymn hymn) => filterPlayableVersions(
        _variantScopedVersions(hymn),
        (v) => _hasAudioFile(hymn, v),
      );

  /// DB 版本列表 ∩ 变体白名单（见 [allowedAudioVersionsNow]）
  ///
  /// 2026-12-21：白名单只对移动端生效（[kChoirPartWhitelistEnabled]）——
  /// Windows 端不做裁剪，`四部合唱版` / `四部合唱-1~4部版` 等多声部人声照旧可播
  /// （资源拆分时人声数据包已含全量多声部）。
  List<String> _variantScopedVersions(Hymn hymn) {
    return applyChoirPartWhitelist(
      availableVersions(hymn),
      allowedAudioVersionsNow(hymn.hymnNumber),
      enabled: kChoirPartWhitelistEnabled,
    );
  }

  /// 纯函数：按 [exists] 过滤版本列表（保持原顺序、不去重；便于单测）
  static List<String> filterPlayableVersions(
    List<String> versions,
    bool Function(String version) exists,
  ) =>
      versions.where(exists).toList(growable: false);

  /// 播放列表下标钳制（v1.8.0 入参防御）：
  /// 仅接受落在 `[0, _playlist.length)` 的合法下标，越界/未设置时返回 `null`，
  /// 由调用方保持原 `_currentIndex` 不变——避免越界值污染当前索引
  /// （`playAt` 已守卫，但 `playHymn`/`loadHymn` 的 `index` 此前未校验）。
  int? _validIndex(int? index) {
    if (index == null) return null;
    if (index < 0 || index >= _playlist.length) return null;
    return index;
  }

  /// 换歌 / 加载失败：**缓存与流一起清零**
  ///
  /// 只清缓存不够——`StreamBuilder` 仍持有上一首的最后一次事件（加载失败时不会再有新事件），
  /// 界面会残留上一首的 `2:00 / 2:24`（NG-5 的附带现象）。
  void _resetProgress() {
    _lastPosition = Duration.zero;
    _lastDuration = Duration.zero;
    if (!_positionCtrl.isClosed) _positionCtrl.add(Duration.zero);
    if (!_durationCtrl.isClosed) _durationCtrl.add(Duration.zero);
  }

  void setPlaylist(List<Hymn> hymns, {int? startIndex}) {
    _playlist = hymns;
    if (startIndex != null && startIndex >= 0 && startIndex < hymns.length) {
      _currentIndex = startIndex;
    }
  }

  /// 解析该首在 [preferred] 下**实际会播放**的版本（**呈现版本**）
  ///
  /// - [preferred] 真有文件 → 用它
  /// - 否则命中 [kAudioComplement]（有限枚举缺口互补）→ **仍返回 [preferred]**
  ///   （按本类型呈现；实际文件由 `playHymn` 落到表内版本，2026-12-06 定稿）
  /// - 否则按 [substitutionOrder] 找该首**首个真有文件**的版本（真替代，`ANDROID_PLAN §1.4` ⑤）
  /// - 一个文件都没有 → 仍返回 [preferred]（保持记忆值，交给播放时报「无音频文件」）
  ///
  /// **必须与 `playHymn` 的解析口径一致**：`loadHymn` 只加载不播放，但顶栏「（替代音频）」
  /// 标记取自 `isSubstitutedVersion`（期望版本 vs 实际版本），若这里不做解析就会：
  /// - 把「请求但不存在」的版本当成实际版本 → 真替代曲目**不显示**标记（NG-11 第二处根因）；
  /// - 历史缺陷里 `HomeScreen` 硬编码 `鋼琴版` + 这里无条件赋值 → 全库 474 首**全部**误标。
  String _resolveActualVersion(Hymn hymn, String preferred) {
    if (_hasAudioFile(hymn, preferred)) return preferred;
    // 缺口互补（有限枚举）：按本类型呈现，不算替代
    final complement = complementFileVersion(preferred, hymn.hymnNumber);
    if (complement != null && _hasAudioFile(hymn, complement)) return preferred;
    for (final v in AudioService.substitutionOrder(hymn)) {
      if (v != preferred && _hasAudioFile(hymn, v)) return v;
    }
    return preferred;
  }

  /// 实际取文件的 DB 版本键（与 [_resolveActualVersion] **同一套解析口径**）
  ///
  /// 只在「缺口互补（呈现本类型、文件用互补音源）」时与呈现版本不同：
  /// 呈现 `人聲版` → 文件 `四部合唱版`；呈现 `鋼琴版` → 文件 `人聲版`。
  String _resolveFileVersion(Hymn hymn, String preferred) {
    if (_hasAudioFile(hymn, preferred)) return preferred;
    final complement = complementFileVersion(preferred, hymn.hymnNumber);
    if (complement != null && _hasAudioFile(hymn, complement)) return complement;
    for (final v in AudioService.substitutionOrder(hymn)) {
      if (v != preferred && _hasAudioFile(hymn, v)) return v;
    }
    return preferred;
  }

  /// 仅加载诗歌（设置当前歌曲与上下文，**不播放**，进度条从 0 开始）。
  /// 用于应用重启后恢复上次状态但静默待播。
  /// [version] 指定音频版本（同时记忆为当前版本，供版本栏高亮）。
  Future<void> loadHymn(Hymn hymn, {int? index, String? version}) async {
    _currentHymn = hymn;
    _resetProgress(); // 换歌：进度/总时长归零（缓存 + 流）
    final loadedIndex = _validIndex(index);
    if (loadedIndex != null) _currentIndex = loadedIndex;
    if (version != null) {
      // 记忆用户/状态指定的版本，但**实际版本要解析**（该首可能缺这版文件 → 替代）
      _currentAudioVersion = version;
      _actualAudioVersion = _resolveActualVersion(hymn, version);
    } else {
      _actualAudioVersion =
          _resolveActualVersion(hymn, _currentAudioVersion);
    }
    _currentFileVersion = _resolveFileVersion(hymn, _currentAudioVersion);
    onCurrentChanged?.call();
    await _player.stop(); // 停止旧源，确保进度归零
    _emitStatus(PlayerStatus.idle);
    LogService.instance.info(
      LogTag.play,
      '加载诗歌（不播放）：第 ${hymn.hymnNumber} 首《${hymn.title}》',
      detail: '音频版本: $_actualAudioVersion'
          '${isSubstitutedVersion ? '（替代：期望 ${_variantDefaultVersion()}）' : ''}'
          ' / 列表位置: $index',
    );
  }

  /// 播放指定诗歌；[version] 指定音频版本（缺省用当前版本或默认）
  ///
  /// [userInitiated] = true 表示**用户明确要播放**（播放条播放键 / 蓝牙媒体键播放）：
  /// 此时忽略「自动播放」开关。非手动路径（列表点歌 / 搜索命中 / 切版本 / 上一首·下一首）
  /// 在开关关闭时按 [AutoPlayPolicy] 处理：只切换、不起播（2026-12-29）。
  Future<void> playHymn(
    Hymn hymn, {
    int? index,
    String? version,
    bool userInitiated = false,
  }) async {
    // 「自动播放」开关（设置 → 播放；默认开）：关闭后不得自动起播
    final playingNow = _player.state == PlayerState.playing;
    if (!AutoPlayPolicy.shouldStart(
      autoPlayEnabled: PlaybackPrefs.instance.autoPlay,
      playingNow: playingNow,
      userInitiated: userInitiated,
    )) {
      LogService.instance.info(
        LogTag.play,
        '自动播放已关闭 → 只切换到该首（不自动起播）：第 ${hymn.hymnNumber} 首《${hymn.title}》',
        detail: '（设置 → 播放 → 自动播放，需手动点播放键才出声）',
      );
      await loadHymn(hymn, index: index, version: version);
      return;
    }
    _currentHymn = hymn;
    // 换歌 / 重播 / 加载失败：进度与总时长先归零（缓存 + 流），避免 UI 残留上一首（NG-5）
    _resetProgress();
    final playedIndex = _validIndex(index);
    if (playedIndex != null) _currentIndex = playedIndex;
    onCurrentChanged?.call();

    // 版本选择（2026-12-06 定稿）：
    //   `audioVersion` = **呈现版本**（记忆 / 按钮 / 通知元数据）—— 就是用户选的类型；
    //   `fileVersion`  = **文件版本**（真正取路径用的 DB 键）。
    // 两者仅在「缺口互补」时不同（人聲版 → `3_四部合唱版.m4a`），且呈现仍是本类型：
    // 不标「替代」、切歌不改变类型（用户反馈：第 2 首 → 第 3 首应仍为人声版）。
    var audioVersion = version ?? _currentAudioVersion;
    var fileVersion = audioVersion;

    if (_hasAudioFile(hymn, audioVersion)) {
      _currentAudioVersion = audioVersion;
      _actualAudioVersion = audioVersion;
    }
    else {
      // ① 缺口互补（有限枚举 `kAudioComplement`）：按**本类型**呈现
      final complement = complementFileVersion(audioVersion, hymn.hymnNumber);
      if (complement != null && _hasAudioFile(hymn, complement)) {
        fileVersion = complement;
        _currentAudioVersion = audioVersion; // 记忆保持本类型
        _actualAudioVersion = audioVersion; // 呈现保持本类型（→ 不标替代）
        LogService.instance.info(
          LogTag.play,
          '缺口互补音源：第 ${hymn.hymnNumber} 首《${hymn.title}》',
          detail: '按 $audioVersion 呈现 → 实际文件 $complement（不标「替代」）',
        );
      } else {
        // ② 真替代（§1.4 ⑤）：按候选顺序找**首个真有文件**的版本
        //    （不能信 DB 的键：可能有记录但文件未打包，例如钢琴版包里的 `249`）
        final candidates = AudioService.substitutionOrder(hymn);
        var found = '';
        for (final v in candidates) {
          if (_hasAudioFile(hymn, v)) {
            found = v;
            break;
          }
        }
        if (found.isNotEmpty) {
          audioVersion = found;
          fileVersion = found;
          _actualAudioVersion = found;
          if (kSingleAudioVariant) {
            LogService.instance.info(
              LogTag.play,
              '替代音频：第 ${hymn.hymnNumber} 首《${hymn.title}》',
              detail: '期望 ${_variantDefaultVersion()} → 实际 $found',
            );
          }
        }
        else if (hymn.audioVersionList.isNotEmpty) {
          audioVersion = hymn.audioVersionList.first;
          fileVersion = audioVersion;
          _actualAudioVersion = audioVersion;
        }
      }
    }

    _currentFileVersion = fileVersion;
    final rel = hymn.audioVersions[fileVersion];
    if (rel == null || rel.isEmpty) {
      lastError = '无音频文件';
      _emitStatus(PlayerStatus.error);
      LogService.instance.error(
        LogTag.play,
        '播放失败：第 ${hymn.hymnNumber} 首《${hymn.title}》无音频文件',
        detail: '呈现版本: $audioVersion / 文件版本: $fileVersion'
            ' / 可用版本: ${hymn.audioVersionList}',
      );
      return;
    }
    final abs = AppPaths.resolveAsset(rel);
    if (abs.isEmpty) {
      lastError = '音频路径为空';
      _emitStatus(PlayerStatus.error);
      LogService.instance.error(
        LogTag.play,
        '播放失败：第 ${hymn.hymnNumber} 首《${hymn.title}》音频路径为空',
        detail: '音频版本: $audioVersion / 文件版本: $fileVersion / 相对路径: $rel',
      );
      return;
    }
    // 本地文件存在性校验（2026-12-06）
    //
    // Android 主体 APK 不带素材，且**允许只导入少量音频**（首启按前十首探测形态）。
    // 此时 DB 里仍有全部版本的相对路径，但文件不存在 —— 直接交给播放器只会得到
    // 平台异常原文（如 `Source error`）。这里提前判定，给出明确原因
    // （界面 SnackBar：「音频加载失败：音频源文件不存在」），
    // 播放失败不影响其它功能（列表/歌词/读谱照常可用）。
    if (!abs.startsWith('http://') && !abs.startsWith('https://')) {
      var fileExists = false;
      try {
        fileExists = File(abs).existsSync();
      } catch (_) {
        fileExists = false;
      }
      if (!fileExists) {
        lastError = '音频源文件不存在';
        _emitStatus(PlayerStatus.error);
        LogService.instance.error(
          LogTag.play,
          '播放失败：第 ${hymn.hymnNumber} 首《${hymn.title}》音频源文件不存在',
          detail: '音频版本: $audioVersion\n文件路径: $abs\n'
              '（素材未导入或只导入了部分素材，请在「设置 → 数据导入」补充）',
        );
        return;
      }
    }

    LogService.instance.info(
      LogTag.play,
      '播放诗歌：第 ${hymn.hymnNumber} 首《${hymn.title}》',
      detail: '音频版本: $audioVersion\n文件路径: $abs',
    );
    _emitStatus(PlayerStatus.loading);
    try {
      await _player.stop(); // 先停止旧源，避免资源占用
      if (abs.startsWith('http://') || abs.startsWith('https://')) {
        await _player.play(UrlSource(abs));
      } else {
        await _player.play(DeviceFileSource(abs));
      }
      lastError = null;
      _emitStatus(PlayerStatus.playing);
      LogService.instance.info(
        LogTag.play,
        '播放成功：第 ${hymn.hymnNumber} 首《${hymn.title}》',
        detail: '音频版本: $audioVersion',
      );
    } catch (e) {
      lastError = e.toString();
      _emitStatus(PlayerStatus.error);
      LogService.instance.error(
        LogTag.play,
        '播放异常：第 ${hymn.hymnNumber} 首《${hymn.title}》',
        detail: '音频版本: $audioVersion\n文件路径: $abs\n异常: $e',
      );
    }
  }

  /// 切换当前诗歌的音频版本（不改变歌曲）
  Future<void> switchAudioVersion(String version) async {
    final h = _currentHymn;
    if (h == null) return;
    await playHymn(h, index: _currentIndex, version: version);
  }

  Future<void> playAt(int index, {bool userInitiated = false}) async {
    // K17：快速连续点击「上一首/下一首」防抖（250ms），避免并发播放操作错乱
    final now = DateTime.now();
    if (now.difference(_lastSwitchAt) < const Duration(milliseconds: 250)) {
      return;
    }
    _lastSwitchAt = now;
    if (index < 0 || index >= _playlist.length) return;
    await playHymn(_playlist[index], index: index, userInitiated: userInitiated);
  }

  Future<void> togglePlayPause() async {
    if (_currentHymn == null) {
      if (_playlist.isNotEmpty) {
        // 用户手动点播放键：忽略「自动播放」开关
        await playAt(0, userInitiated: true);
      }
      return;
    }
    final h = _currentHymn!;
    if (_player.state == PlayerState.playing) {
      await _player.pause();
      LogService.instance
          .info(LogTag.play, '暂停播放：第 ${h.hymnNumber} 首《${h.title}》');
    } else {
      // stop/completed 状态 resume 无效 → 需重新加载当前源
      if (_player.state == PlayerState.stopped ||
          _player.state == PlayerState.completed) {
        LogService.instance
            .info(LogTag.play, '重新播放：第 ${h.hymnNumber} 首《${h.title}》');
        // 用户手动点播放键：忽略「自动播放」开关
        await playHymn(h, index: _currentIndex, userInitiated: true);
      } else {
        await _player.resume();
        LogService.instance
            .info(LogTag.play, '继续播放：第 ${h.hymnNumber} 首《${h.title}》');
      }
    }
  }

  /// 最近一次处理「输出设备丢失」事件的时刻（同一次断开的多路信号去重用）
  DateTime? _lastOutputLostAt;

  /// native 上报「蓝牙输出设备断开」→ **正在播放**则自动暂停（2026-12-25）
  ///
  /// 所有带播放能力的形态共用（Windows / Android；lite 不注册监视）。
  /// 判定走纯函数 [AudioRoutePolicy.shouldPause]：
  /// - 未在播放（已暂停 / 已停止 / 无当前曲目）→ 忽略（不产生副作用）；
  /// - 同一次断开被多条原生信号先后上报 → 去重窗口内只处理第一条。
  ///
  /// 暂停走 `_player.pause()`：状态变化由既有 `onPlayerStateChanged` 监听
  /// → `_emitStatus(paused)` → 媒体会话（通知栏/锁屏）与 UI 播放条同步刷新。
  Future<void> handleAudioOutputLost(AudioOutputLostEvent event) async {
    final now = DateTime.now();
    if (!AudioRoutePolicy.shouldPause(
      isPlaying: isPlaying,
      now: now,
      lastHandledAt: _lastOutputLostAt,
    )) {
      LogService.instance.info(
        LogTag.play,
        '输出设备断开事件已忽略',
        detail: '原因: ${event.reason} / 正在播放: $isPlaying',
      );
      return;
    }
    _lastOutputLostAt = now;
    final h = _currentHymn;
    LogService.instance.info(
      LogTag.play,
      '蓝牙输出设备已断开 → 自动暂停播放',
      detail: '第 ${h?.hymnNumber ?? '-'} 首《${h?.title ?? '-'}》'
          ' / 原因: ${event.reason}'
          '${event.deviceName.isEmpty ? '' : ' / 设备: ${event.deviceName}'}',
    );
    try {
      await _player.pause();
      lastError = null;
    } catch (e, st) {
      LogService.instance.exception('蓝牙断开自动暂停失败', e, st);
    }
  }

  /// 蓝牙设备（耳机 / 音箱）媒体按键 → 播放控制（2026-12-26）
  ///
  /// Windows 走 `MediaControlMonitor`（SMTC）；Android 由 `audio_service` 媒体会话直接
  /// 回调 `EchoHymnAudioHandler`（`audio_handler.dart`），两条路径最终执行同一套动作：
  /// - 播放：恢复 / 重新开始当前曲目（已在播放则无操作）；无当前曲目时从列表首曲开始；
  /// - 暂停：仅正在播放时暂停；已暂停 / 未播放 → 无操作（不产生副作用）；
  /// - 上一首 / 下一首：既有 [playPrev] / [playNext]（列表内循环）。
  Future<void> handleMediaControlAction(String action) async {
    LogService.instance.info(
      LogTag.action,
      '蓝牙设备按键：${MediaControlPolicy.label(action)}',
    );
    try {
      switch (action) {
        case MediaControlAction.play:
          await _playFromMediaButton();
          break;
        case MediaControlAction.pause:
          await _pauseFromMediaButton();
          break;
        case MediaControlAction.toggle:
          await togglePlayPause();
          break;
        case MediaControlAction.next:
          await playNext();
          break;
        case MediaControlAction.previous:
          await playPrev();
          break;
        default:
          LogService.instance
              .warning(LogTag.action, '未知的蓝牙设备按键动作，已忽略', detail: action);
      }
    } catch (e, st) {
      LogService.instance.exception('蓝牙设备按键处理失败（不影响播放）', e, st);
    }
  }

  /// 媒体按键「播放」：无当前曲目 → 列表首曲；已播放 → 无操作；暂停 → 恢复
  Future<void> _playFromMediaButton() async {
    final h = _currentHymn;
    if (h == null) {
      if (_playlist.isNotEmpty) {
        // 媒体键「播放」= 用户明确要播放 → 忽略「自动播放」开关
        await playAt(0, userInitiated: true);
      } else {
        LogService.instance.info(LogTag.play, '蓝牙设备按键：播放已忽略（列表为空）');
      }
      return;
    }
    if (isPlaying) return;
    if (_player.state == PlayerState.stopped ||
        _player.state == PlayerState.completed) {
      LogService.instance
          .info(LogTag.play, '蓝牙设备按键：重新播放第 ${h.hymnNumber} 首《${h.title}》');
      await playHymn(h, index: _currentIndex, userInitiated: true);
    } else {
      await _player.resume();
      LogService.instance
          .info(LogTag.play, '蓝牙设备按键：继续播放第 ${h.hymnNumber} 首《${h.title}》');
    }
  }

  /// 媒体按键「暂停」：仅正在播放时暂停（未播放 / 已暂停 → 无副作用）
  Future<void> _pauseFromMediaButton() async {
    if (!isPlaying) return;
    await _player.pause();
    final h = _currentHymn;
    LogService.instance.info(
      LogTag.play,
      '蓝牙设备按键：暂停播放（第 ${h?.hymnNumber ?? '-'} 首《${h?.title ?? '-'}》）',
    );
  }

  /// 当前列表内循环切换：下一首
  Future<void> playNext() async {
    if (_playlist.isEmpty) return;
    final next = _currentIndex < 0 ? 0 : (_currentIndex + 1) % _playlist.length;
    LogService.instance
        .info(LogTag.play, '切换下一首 → 列表位置 $next/${_playlist.length - 1}');
    await playAt(next);
  }

  /// 当前列表内循环切换：上一首
  Future<void> playPrev() async {
    if (_playlist.isEmpty) return;
    final prev = _currentIndex < 0
        ? 0
        : (_currentIndex - 1 + _playlist.length) % _playlist.length;
    LogService.instance
        .info(LogTag.play, '切换上一首 → 列表位置 $prev/${_playlist.length - 1}');
    await playAt(prev);
  }

  /// **浏览切换（无音频形态）**：只加载上一首 / 下一首，不播放。
  ///
  /// lite 没有播放能力，`playAt` 会走到 `playHymn`（找不到音频文件 → 报错），
  /// 因此浏览导航条使用本方法（`loadHymn` 只切当前曲目与状态）。
  Future<void> browsePrev() => _browseBy(-1);

  Future<void> browseNext() => _browseBy(1);

  Future<void> _browseBy(int delta) async {
    if (_playlist.isEmpty) return;
    final next = _currentIndex < 0
        ? 0
        : (_currentIndex + delta + _playlist.length) % _playlist.length;
    if (next == _currentIndex) return;
    LogService.instance.info(
      LogTag.play,
      delta > 0 ? '浏览下一首 → 列表位置 $next' : '浏览上一首 → 列表位置 $next',
    );
    await loadHymn(_playlist[next], index: next);
  }

  Future<void> seek(Duration position) async {
    // 未加载音轨时拖动进度条（刚启动 / 未选曲）会走这里 —— 直接忽略。
    // audioplayers 在无 source 时 seek 会抛异常（C 阶段实机实测：日志出现异步异常栈，
    // 「谱面/进度条」类自动化点击很容易碰到，属真实缺陷而非测试噪声）。
    if (_currentHymn == null) return;
    try {
      await _player.seek(position);
    } catch (e, st) {
      LogService.instance.exception('跳转播放位置失败', e, st);
      return;
    }
    LogService.instance.info(
      LogTag.play,
      '跳转播放位置',
      detail: '→ ${(position.inMilliseconds / 1000).toStringAsFixed(1)} 秒',
    );
  }

  /// 音量 / 静音状态（快捷键控制用）
  ///
  /// **音量模型（2026-09-01 修复双重衰减）**：`_volume` 即**系统音量**，是唯一响度旋钮——
  /// 播放器增益恒 1.0（静音时 0），不再叠加 `_player.setVolume(_volume)`。
  /// 修复前系统音量与应用增益各乘一次（实际输出 = v²，如 50% 变 25%，
  /// 听感比系统默认播放器轻约 12dB）；修复后与应用外播放同一音量语义。
  double get volume => _volume;
  bool get muted => _muted;

  /// 系统音量通道是否可用（Windows=true；loadSystemVolume 成功探测后置真）
  bool _systemVolumeAvailable = false;

  /// 播放器增益：
  /// - 有系统音量通道：增益恒 1.0（静音 0），响度只由系统音量决定，防 v² 双重衰减；
  /// - 无通道平台（Android/鸿蒙预留）：退化为应用增益模式，滑条直接调 player。
  double get _gain =>
      _muted ? 0 : (_systemVolumeAvailable ? 1.0 : _volume);

  /// 绝对设置音量（0.0~1.0）；设置非零音量时自动取消静音
  Future<void> setVolume(double volume) async {
    final v = volume.clamp(0.0, 1.0);
    // 调非零音量 = 用户明确要出声 → 自动取消静音（拖动滑条 / 快捷键调高均生效）
    if (v > 0 && _muted) {
      _muted = false;
      mutedNotifier.value = false;
    }
    _volume = v;
    volumeNotifier.value = v; // 通知播放条音量控件刷新（滑条/百分比/图标）
    // 播放器增益恒 1.0：响度只由系统音量决定（避免 v² 双重衰减）
    await _player.setVolume(_gain);
    LogService.instance
        .info(LogTag.play, '音量设置为 ${(_volume * 100).round()}%');
    _syncToSystem(); // 音量 → 写回系统音量（系统音量为唯一响度旋钮）
  }

  /// 相对调节音量（快捷键 Ctrl+↑/↓ 使用）
  Future<void> changeVolume(double delta) => setVolume(_volume + delta);

  /// 静音 / 取消静音切换（快捷键 Ctrl+M / 播放条音量图标使用）
  Future<void> toggleMute() async {
    _muted = !_muted;
    mutedNotifier.value = _muted; // 通知播放条音量控件刷新（图标/百分比）
    // 静音只切增益（0/1.0），音量数值不动（响度旋钮仍是系统音量）
    await _player.setVolume(_gain);
    LogService.instance.info(LogTag.play,
        _muted ? '静音开启' : '静音取消（音量 ${(_volume * 100).round()}%）');
    _syncToSystem(); // 静音状态 → 写回系统（双向同步）
  }

  /// 初始化音量为**系统默认输出设备音量**（Windows Core Audio）。
  /// 由 HomeScreen 启动时调用；非 Windows 平台无该通道时保持默认 100%。
  Future<void> loadSystemVolume() async {
    try {
      final snapshot = await WindowControls.instance.getSystemVolume();
      if (snapshot == null) return;
      final v = snapshot.volume;
      final m = snapshot.muted;
      _volume = v.clamp(0.0, 1.0);
      volumeNotifier.value = _volume; // 通知播放条音量控件刷新
      _muted = m;
      mutedNotifier.value = _muted;
      // 系统音量已是当前响度，增益无需衰减（修复前此处 setVolume(v) 与系统音量叠乘）
      _systemVolumeAvailable = true; // 自此刻起滑条=系统音量镜像，增益恒 1.0
      await _player.setVolume(_gain);
      LogService.instance.info(LogTag.play,
          '初始化为系统音量 ${(_volume * 100).round()}%'
          '${_muted ? '（系统静音）' : ''}');
      // 有系统音量通道 → 启动轮询：系统音量面板变化实时同步到应用
      _startSystemVolumePoll();
    } catch (_) {
      // 非 Windows 平台无该通道，保持默认 100%
    }
  }

  /// 系统音量轮询（每 1s）：系统面板/媒体键改音量后，应用实时跟随。
  Timer? _sysVolPollTimer;

  void _startSystemVolumePoll() {
    _sysVolPollTimer?.cancel();
    _sysVolPollTimer =
        Timer.periodic(const Duration(seconds: 1), (_) => _pollSystemVolume());
  }

  Future<void> _pollSystemVolume() async {
    try {
      final snapshot = await WindowControls.instance.getSystemVolume();
      if (snapshot == null) return;
      final v = snapshot.volume;
      final m = snapshot.muted;
      // 仅当系统值与应用显著不同（±2%）或静音状态不同才同步，
      // 避免与应用自身写回系统产生的回读冲突。
      if ((v - _volume).abs() > 0.02 || m != _muted) {
        _volume = v.clamp(0.0, 1.0);
        volumeNotifier.value = _volume;
        _muted = m;
        mutedNotifier.value = _muted;
        // 系统音量变化只回显滑条 + 同步静音，增益不再叠加（防 v² 衰减）
        await _player.setVolume(_gain);
        LogService.instance.info(LogTag.play,
            '跟随系统音量 ${(_volume * 100).round()}%'
            '${_muted ? '（静音）' : ''}');
      }
    } catch (_) {
      // 非 Windows 平台无该通道，忽略
    }
  }

  /// 应用音量/静音变化 → 写回系统（双向同步；非 Windows 平台忽略失败）
  void _syncToSystem() {
    unawaited(WindowControls.instance
        .setSystemVolume(volume: _volume, muted: _muted)
        .catchError((_) {}));
  }

  Future<void> stop() async {
    await _player.stop();
    _emitStatus(PlayerStatus.idle);
    final h = _currentHymn;
    if (h != null) {
      LogService.instance
          .info(LogTag.play, '停止播放：第 ${h.hymnNumber} 首《${h.title}》');
    }
  }

  void _emitStatus(PlayerStatus status) {
    if (!_statusCtrl.isClosed) _statusCtrl.add(status);
    // 同步到媒体会话（通知栏播放键状态）
    _pushMediaSession();
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    if (instance == this) instance = null;
    _sysVolPollTimer?.cancel();
    await AudioRouteMonitor.stop();
    await MediaControlMonitor.stop();
    volumeNotifier.dispose();
    mutedNotifier.dispose();
    await _player.dispose();
    await _statusCtrl.close();
    await _positionCtrl.close();
    await _durationCtrl.close();
  }
}

/// 格式化时间 mm:ss
String formatTime(Duration d) {
  final m = d.inMinutes;
  final s = d.inSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}
