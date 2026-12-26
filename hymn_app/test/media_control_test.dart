import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:echo_hymn/models/media_control_policy.dart';
import 'package:echo_hymn/platform/media_control_monitor.dart';

/// 2026-12-26：**蓝牙设备媒体控制（蓝牙耳机 / 音箱的播放·暂停·上一首·下一首按键）** 的自测。
///
/// 覆盖三层：
/// 1. 动作解析（`MediaControlPolicy.parseAction`）——原生入参不可信，非法一律丢弃；
/// 2. 动作中文名（日志用）；
/// 3. 平台通道（`MediaControlMonitor`，Windows 侧 `echo_hymn/media_control`）——
///    start / stop 幂等、native 推送 → 回调转发、`updateNowPlaying` 同步曲目与播放状态。
///
/// Android 侧同类按键由既有 `audio_service` 媒体会话承载（`EchoHymnAudioHandler`），
/// 不经过本通道。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('echo_hymn/media_control');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  group('MediaControlPolicy.parseAction（原生入参容错）', () {
    test('五种已知动作 → 正常解析', () {
      for (final action in const [
        'play',
        'pause',
        'toggle',
        'next',
        'previous',
      ]) {
        expect(MediaControlPolicy.parseAction({'action': action}), action);
      }
    });

    test('缺 action / 空串 / 类型不符 / 未知动作 → null（忽略，不产生副作用）', () {
      expect(MediaControlPolicy.parseAction(null), isNull);
      expect(MediaControlPolicy.parseAction('play'), isNull);
      expect(MediaControlPolicy.parseAction(<String, Object?>{}), isNull);
      expect(MediaControlPolicy.parseAction({'action': ''}), isNull);
      expect(MediaControlPolicy.parseAction({'action': 123}), isNull);
      expect(MediaControlPolicy.parseAction({'action': 'stop'}), isNull);
      expect(MediaControlPolicy.parseAction({'action': 'NEXT'}), isNull);
    });

    test('白名单与两端 native / Dart 动作字符串一致', () {
      expect(
        MediaControlAction.all,
        containsAll(<String>[
          'play', // Windows SMTC SystemMediaTransportControlsButton.Play
          'pause', // Windows SMTC ...Pause
          'toggle', // Windows 兜底 WM_APPCOMMAND_MEDIA_PLAY_PAUSE
          'next', // Windows SMTC ...Next
          'previous', // Windows SMTC ...Previous
        ]),
      );
      expect(MediaControlAction.all.length, 5);
    });

    test('label → 中文动作名（日志用）', () {
      expect(MediaControlPolicy.label(MediaControlAction.play), '播放');
      expect(MediaControlPolicy.label(MediaControlAction.pause), '暂停');
      expect(MediaControlPolicy.label(MediaControlAction.toggle), '播放 / 暂停');
      expect(MediaControlPolicy.label(MediaControlAction.next), '下一首');
      expect(MediaControlPolicy.label(MediaControlAction.previous), '上一首');
      // 未知值原样返回（不抛异常）
      expect(MediaControlPolicy.label('mystery'), 'mystery');
    });
  });

  group('MediaControlMonitor 平台通道', () {
    final calls = <MethodCall>[];
    final received = <String>[];

    setUp(() async {
      calls.clear();
      received.clear();
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });
      await MediaControlMonitor.stop();
      calls.clear();
    });

    tearDown(() async {
      await MediaControlMonitor.stop();
      messenger.setMockMethodCallHandler(channel, null);
    });

    /// 模拟 native → Dart 推送
    Future<void> nativePush(Object? args) async {
      await messenger.handlePlatformMessage(
        channel.name,
        const StandardMethodCodec()
            .encodeMethodCall(MethodCall('onMediaButton', args)),
        (_) {},
      );
      // 让通道回调的 microtask 完成
      await Future<void>.delayed(Duration.zero);
    }

    test('start → 调用 startMediaControl 并进入监听态', () async {
      await MediaControlMonitor.start(received.add);
      expect(calls.map((c) => c.method), contains('startMediaControl'));
      expect(MediaControlMonitor.isListening, isTrue);
      expect(MediaControlMonitor.isSupportedPlatform, isTrue,
          reason: '测试宿主为 Windows（Android 不走本通道）');
    });

    test('native 推送有效按键 → 回调收到动作', () async {
      await MediaControlMonitor.start(received.add);
      await nativePush({'action': MediaControlAction.next});
      await nativePush({'action': MediaControlAction.previous});
      await nativePush({'action': MediaControlAction.play});
      await nativePush({'action': MediaControlAction.pause});
      await nativePush({'action': MediaControlAction.toggle});
      expect(received, ['next', 'previous', 'play', 'pause', 'toggle']);
    });

    test('native 推送非法参数 → 丢弃（回调不触发）', () async {
      await MediaControlMonitor.start(received.add);
      await nativePush('garbage');
      await nativePush(<String, Object?>{'action': 'stop'});
      await nativePush(<String, Object?>{'action': 42});
      await nativePush(null);
      expect(received, isEmpty);
    });

    test('其它方法名（未知推送）→ 不触发回调', () async {
      await MediaControlMonitor.start(received.add);
      await messenger.handlePlatformMessage(
        channel.name,
        const StandardMethodCodec()
            .encodeMethodCall(const MethodCall('somethingElse', {'action': 'next'})),
        (_) {},
      );
      await Future<void>.delayed(Duration.zero);
      expect(received, isEmpty);
    });

    test('updateNowPlaying：未监听时忽略；监听后转发 title / artist / playing', () async {
      await MediaControlMonitor.updateNowPlaying(
        title: '颂赞独一真神',
        artist: '鋼琴版',
        playing: true,
      );
      expect(calls, isEmpty);

      await MediaControlMonitor.start(received.add);
      await MediaControlMonitor.updateNowPlaying(
        title: '颂赞独一真神',
        artist: '鋼琴版',
        playing: true,
      );
      await MediaControlMonitor.updateNowPlaying(
        title: '颂赞独一真神',
        artist: '鋼琴版',
        playing: false,
      );
      final payloads = calls
          .where((c) => c.method == 'updateNowPlaying')
          .map((c) => Map<String, Object?>.from(c.arguments as Map))
          .toList();
      expect(payloads, hasLength(2));
      expect(payloads[0]['title'], '颂赞独一真神');
      expect(payloads[0]['artist'], '鋼琴版');
      expect(payloads[0]['playing'], isTrue);
      expect(payloads[1]['playing'], isFalse);
    });

    test('stop → 调用 stopMediaControl 且不再转发回调（幂等）', () async {
      await MediaControlMonitor.start(received.add);
      await MediaControlMonitor.stop();
      expect(calls.map((c) => c.method), contains('stopMediaControl'));
      expect(MediaControlMonitor.isListening, isFalse);

      // 停止后 native 再推送 → 不回调
      await nativePush({'action': MediaControlAction.next});
      expect(received, isEmpty);

      // 再次 stop（未监听）→ 不再发通道调用（幂等）
      final before = calls.length;
      await MediaControlMonitor.stop();
      expect(calls.length, before);
    });

    test('重复 start → 只注册一次原生会话（仍只发 1 次 startMediaControl）', () async {
      await MediaControlMonitor.start(received.add);
      await MediaControlMonitor.start(received.add);
      final starts = calls.where((c) => c.method == 'startMediaControl').length;
      expect(starts, 1);
      expect(MediaControlMonitor.isListening, isTrue);
    });
  });
}
