import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:echo_hymn/models/audio_route_policy.dart';
import 'package:echo_hymn/platform/audio_route_monitor.dart';

/// 2026-12-25：**蓝牙输出设备断开 → 自动暂停播放** 的自测。
///
/// 覆盖三层：
/// 1. 事件模型解析（`AudioOutputLostEvent.fromMap`）——原生入参不可信，非法一律丢弃；
/// 2. 暂停判定策略（`AudioRoutePolicy.shouldPause`）——只在播放中暂停 + 重复信号去重；
/// 3. 平台通道监听（`AudioRouteMonitor`）——start / stop 幂等、native 推送 → 回调转发。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('echo_hymn/audio_route');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  group('AudioOutputLostEvent.fromMap（原生入参容错）', () {
    test('完整参数 → 正常解析', () {
      final e = AudioOutputLostEvent.fromMap({
        'reason': AudioOutputLostReason.bluetoothDeviceRemoved,
        'deviceName': 'WH-1000XM4',
        'platform': 'android',
      });
      expect(e, isNotNull);
      expect(e!.reason, 'bluetooth-device-removed');
      expect(e.deviceName, 'WH-1000XM4');
      expect(e.platform, 'android');
    });

    test('缺 reason / reason 为空 / 类型不符 → null（不触发暂停）', () {
      expect(AudioOutputLostEvent.fromMap({'deviceName': 'x'}), isNull);
      expect(AudioOutputLostEvent.fromMap({'reason': '', 'platform': 'android'}),
          isNull);
      expect(AudioOutputLostEvent.fromMap({'reason': 123}), isNull);
      expect(AudioOutputLostEvent.fromMap('not-a-map'), isNull);
      expect(AudioOutputLostEvent.fromMap(null), isNull);
    });

    test('deviceName / platform 缺失或类型不符 → 空串（事件仍有效）', () {
      final e = AudioOutputLostEvent.fromMap(
          {'reason': AudioOutputLostReason.bluetoothBecomingNoisy});
      expect(e, isNotNull);
      expect(e!.deviceName, '');
      expect(e.platform, '');
      final e2 = AudioOutputLostEvent.fromMap({
        'reason': AudioOutputLostReason.bluetoothDeviceDisconnected,
        'deviceName': 42,
        'platform': false,
      });
      expect(e2!.deviceName, '');
      expect(e2.platform, '');
    });

    test('已知原因白名单与两端 native 的字符串一致', () {
      expect(
        AudioOutputLostReason.all,
        containsAll(<String>[
          'bluetooth-device-removed', // AudioRouteMonitor:onAudioDevicesRemoved
          'bluetooth-becoming-noisy', // AudioRouteMonitor:ACTION_AUDIO_BECOMING_NOISY
          'bluetooth-device-gone', // AudioRouteMonitor:播放中轮询兜底（v2.1.0）
          'bluetooth-device-disconnected', // flutter_window.cpp:EvaluateAudioRoute
        ]),
      );
    });
  });

  group('AudioRoutePolicy.shouldPause（暂停判定 + 去重）', () {
    final t0 = DateTime(2026, 12, 25, 20, 0, 0);

    test('正在播放 + 首次事件 → 暂停', () {
      expect(
        AudioRoutePolicy.shouldPause(isPlaying: true, now: t0),
        isTrue,
      );
    });

    test('未在播放（已暂停/已停止/无曲目）→ 不暂停', () {
      expect(AudioRoutePolicy.shouldPause(isPlaying: false, now: t0), isFalse);
      expect(
        AudioRoutePolicy.shouldPause(
          isPlaying: false,
          now: t0,
          lastHandledAt: t0.subtract(const Duration(minutes: 5)),
        ),
        isFalse,
      );
    });

    test('去重窗口内（< 2s）的重复事件 → 忽略', () {
      expect(
        AudioRoutePolicy.shouldPause(
          isPlaying: true,
          now: t0.add(const Duration(milliseconds: 500)),
          lastHandledAt: t0,
        ),
        isFalse,
      );
      expect(
        AudioRoutePolicy.shouldPause(
          isPlaying: true,
          now: t0.add(const Duration(milliseconds: 1999)),
          lastHandledAt: t0,
        ),
        isFalse,
      );
    });

    test('去重窗口到点（≥ 2s）→ 再次允许暂停', () {
      expect(
        AudioRoutePolicy.shouldPause(
          isPlaying: true,
          now: t0.add(AudioRoutePolicy.dedupeWindow),
          lastHandledAt: t0,
        ),
        isTrue,
      );
      expect(
        AudioRoutePolicy.shouldPause(
          isPlaying: true,
          now: t0.add(const Duration(seconds: 30)),
          lastHandledAt: t0,
        ),
        isTrue,
      );
    });

    test('时钟回拨（now 早于上次处理时刻）→ 按重复事件忽略', () {
      expect(
        AudioRoutePolicy.shouldPause(
          isPlaying: true,
          now: t0.subtract(const Duration(seconds: 1)),
          lastHandledAt: t0,
        ),
        isFalse,
      );
    });

    test('去重窗口为 2 秒（与 native 双信号间隔匹配）', () {
      expect(AudioRoutePolicy.dedupeWindow, const Duration(seconds: 2));
    });
  });

  group('AudioRouteMonitor 平台通道', () {
    final calls = <MethodCall>[];
    final received = <AudioOutputLostEvent>[];

    setUp(() async {
      calls.clear();
      received.clear();
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });
      await AudioRouteMonitor.stop();
      calls.clear();
    });

    tearDown(() async {
      await AudioRouteMonitor.stop();
      messenger.setMockMethodCallHandler(channel, null);
    });

    /// 模拟 native → Dart 推送
    Future<void> nativePush(Object? args) async {
      await messenger.handlePlatformMessage(
        channel.name,
        const StandardMethodCodec()
            .encodeMethodCall(MethodCall('onAudioOutputLost', args)),
        (_) {},
      );
      // 让通道回调的 microtask 完成
      await Future<void>.delayed(Duration.zero);
    }

    test('start → 调用 startAudioRouteMonitor 并进入监听态', () async {
      await AudioRouteMonitor.start(received.add);
      expect(calls.map((c) => c.method), contains('startAudioRouteMonitor'));
      expect(AudioRouteMonitor.isListening, isTrue);
      expect(AudioRouteMonitor.isSupportedPlatform, isTrue,
          reason: '测试宿主为 Windows（Android 亦为 true）');
    });

    test('native 推送有效事件 → 回调收到解析后的事件', () async {
      await AudioRouteMonitor.start(received.add);
      await nativePush({
        'reason': AudioOutputLostReason.bluetoothDeviceRemoved,
        'deviceName': 'Sony WH-1000XM4',
        'platform': 'android',
      });
      expect(received, hasLength(1));
      expect(received.single.reason, 'bluetooth-device-removed');
      expect(received.single.deviceName, 'Sony WH-1000XM4');
      expect(received.single.platform, 'android');
    });

    test('native 推送非法参数 → 丢弃（回调不触发）', () async {
      await AudioRouteMonitor.start(received.add);
      await nativePush('garbage');
      await nativePush(<String, Object?>{'deviceName': 'only-name'});
      expect(received, isEmpty);
    });

    test('其它方法名（未知推送）→ 不触发回调', () async {
      await AudioRouteMonitor.start(received.add);
      await messenger.handlePlatformMessage(
        channel.name,
        const StandardMethodCodec()
            .encodeMethodCall(const MethodCall('somethingElse', {'reason': 'x'})),
        (_) {},
      );
      await Future<void>.delayed(Duration.zero);
      expect(received, isEmpty);
    });

    test('stop → 调用 stopAudioRouteMonitor 且不再转发回调（幂等）', () async {
      await AudioRouteMonitor.start(received.add);
      await AudioRouteMonitor.stop();
      expect(calls.map((c) => c.method), contains('stopAudioRouteMonitor'));
      expect(AudioRouteMonitor.isListening, isFalse);

      // 停止后 native 再推送 → 不回调
      await nativePush({
        'reason': AudioOutputLostReason.bluetoothDeviceDisconnected,
        'deviceName': '',
        'platform': 'windows',
      });
      expect(received, isEmpty);

      // 再次 stop（未监听）→ 不再发通道调用（幂等）
      final before = calls.length;
      await AudioRouteMonitor.stop();
      expect(calls.length, before);
    });

    test('重复 start → 只注册一次原生监听（仍只发 1 次 start）', () async {
      await AudioRouteMonitor.start(received.add);
      await AudioRouteMonitor.start(received.add);
      final starts =
          calls.where((c) => c.method == 'startAudioRouteMonitor').length;
      expect(starts, 1);
      expect(AudioRouteMonitor.isListening, isTrue);
    });

    test('setPlaybackActive：未监听时忽略；监听后转发 {active} 给 native', () async {
      // 未监听 → 不发通道调用（省掉无意义的平台调用）
      await AudioRouteMonitor.setPlaybackActive(true);
      expect(calls, isEmpty);

      await AudioRouteMonitor.start(received.add);
      await AudioRouteMonitor.setPlaybackActive(true);
      await AudioRouteMonitor.setPlaybackActive(false);
      final actives = calls
          .where((c) => c.method == 'setPlaybackActive')
          .map((c) => (c.arguments as Map)['active'])
          .toList();
      expect(actives, [true, false]);
      // 轮询兜底事件（bluetooth-device-gone）也能正常回调
      await nativePush({
        'reason': AudioOutputLostReason.bluetoothDeviceGone,
        'deviceName': '',
        'platform': 'android',
      });
      expect(received, hasLength(1));
      expect(received.single.reason, 'bluetooth-device-gone');
    });
  });
}
