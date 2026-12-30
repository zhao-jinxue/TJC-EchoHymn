import 'dart:io';

import 'package:audio_service/audio_service.dart' as media;

import '../platform/notification_permission.dart';
import 'audio_handler.dart';
import 'log_service.dart';

/// 媒体会话初始化（媒体通知 / 锁屏 / 蓝牙按键 / **前台服务**）—— 唯一入口
///
/// ## 2026-12-30 事故修复（v2.1.5 → v2.1.6）
///
/// v2.1.5 把这段初始化写在 `main()` 里、判据是**构建期变体** `kHasAudio`。主体包若误用
/// **lite flavor**（`applicationId` 带 `.lite`、`--dart-define=AUDIO_VARIANT=lite`），
/// 启动时 `kHasAudio == false` → **媒体会话 / 前台服务 / 通知权限全部被跳过**：
/// - ① 播放时没有常驻媒体通知（系统通知栏 / 锁屏都没有播放卡片）；
/// - ② 没有前台服务 → 真机（HyperOS 等）在息屏 / 后台时对进程限权或冻结 →
///   蓝牙耳机 / 车载蓝牙断开时，原生上报（设备移除 / coming-noisy / 轮询）无法送达
///   Dart 侧执行暂停（只有「关闭系统蓝牙」这种前台打断场景能暂停）。
///
/// 现在改为**按运行时能力懒初始化**（构建期包名/变体不再决定能力）：
/// - `main()`：构建期 `kHasAudio == true`（full 主体包）→ 先初始化（快路径，与原行为一致）；
/// - `HomeScreen`：素材能力探测（`MediaCapabilityProbe.detectAndApply`）之后，若运行时
///   形态不是 lite 且尚未初始化 → 补初始化；「导入素材」后同样补一次（免重启生效）。
/// lite 形态（无音频能力）仍然**不注册**媒体会话（`ANDROID_PLAN §3.1.15`）。
///
/// 幂等：已有 `kMediaHandler` 或正在初始化 → 直接返回同一个 Future。
Future<void>? _initing;

Future<void> ensureMediaSession() {
  if (!Platform.isAndroid) return Future.value();
  if (kMediaHandler != null) return Future.value();
  final pending = _initing;
  if (pending != null) return pending;
  final f = _init().whenComplete(() => _initing = null);
  _initing = f;
  return f;
}

Future<void> _init() async {
  try {
    // Android 13+ 必须**运行时**授予通知权限，否则媒体通知 importance=NONE 不显示
    // （走自建通道 echohymn/permission；不用 permission_handler —— 它会破坏 Windows 构建）
    final granted = await NotificationPermission.ensureGranted();
    LogService.instance.info(
      LogTag.system,
      '通知权限: ${granted ? '已授予' : '未授予（已发起请求，允许后下次启动生效）'}',
    );
  } catch (e, st) {
    LogService.instance.exception('请求通知权限失败', e, st);
  }
  try {
    kMediaHandler = await media.AudioService.init<EchoHymnAudioHandler>(
      builder: EchoHymnAudioHandler.new,
      config: const media.AudioServiceConfig(
        androidNotificationChannelId: 'com.echohymn.app.playback',
        androidNotificationChannelName: 'EchoHymn 播放',
        // NG-9（2026-12-03）：`true` 会在切歌瞬时的 PAUSED 触发 stopForeground →
        // 新曲 PLAYING 时插件再 startForegroundService，但此时应用已在后台，
        // 被 Android 12+ 的后台 FGS 启动限制拒绝（ForegroundServiceStartNotAllowedException）
        // → 无 FGS 的后台应用取不到音频焦点 → 后续曲目被系统静音（息屏约 6 分钟即无声）。
        // 改为 false：暂停/切歌不退出前台，FGS 常驻，焦点与播放保持。
        // 注意：插件断言 `!androidNotificationOngoing || androidStopForegroundOnPause`，
        // 故 androidNotificationOngoing 必须同置 false（前台服务下通知本来就不可划掉）。
        androidNotificationOngoing: false,
        androidStopForegroundOnPause: false,
      ),
    );
    LogService.instance
        .info(LogTag.system, '媒体会话初始化完成（通知栏/锁屏/蓝牙可控）');
  } catch (e, st) {
    LogService.instance.exception('媒体会话初始化失败（不影响播放）', e, st);
  }
}
