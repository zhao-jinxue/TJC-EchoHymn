import 'package:flutter_test/flutter_test.dart';
import 'package:echo_hymn/models/audio_complement.dart';

/// 「缺口互补」有限枚举表（2026-12-06 用户定稿）
///
/// 守卫三点：
/// 1. 表与打包白名单**一一对应**（钢琴 0 首、人声 8 首 = 1 首四部合唱 + 7 首鋼琴）；
/// 2. 命中表即视为**本类型音频**（`isComplementSource` 为 true）→ UI 不标「替代」；
/// 3. 未命中的曲目/版本返回 null（走原有替代逻辑，不会被误当互补）。
void main() {
  test('钢琴版无缺口（2026-12-27 起：第 249 首已补入原版 鋼琴版）', () {
    expect(kAudioComplement['鋼琴版']!.length, 0);
    expect(complementFileVersion('鋼琴版', '249'), isNull);
    expect(complementFileVersion('鋼琴版', '1'), isNull);
    expect(complementFileVersion('鋼琴版', '274_b'), isNull);
  });

  test('人声版缺口：8 首（389 四部合唱 + 7 首鋼琴）', () {
    final vocal = kAudioComplement['人聲版']!;
    expect(vocal.length, 8);
    expect(complementFileVersion('人聲版', '389'), '四部合唱版');
    // 7 首「云端无演唱录音 → 鋼琴版」（103 / 107 已于 2026-12-26 补入 人聲版）
    const pianoFallback = [
      '178', '255', '268', '274_b', '308', '386', '387',
    ];
    for (final n in pianoFallback) {
      expect(complementFileVersion('人聲版', n), '鋼琴版', reason: '第 $n 首应为鋼琴互补');
    }
    // 103 / 107 / 3 原版人聲版已在库 → 不再是互补
    expect(complementFileVersion('人聲版', '103'), isNull);
    expect(complementFileVersion('人聲版', '107'), isNull);
    expect(complementFileVersion('人聲版', '3'), isNull);
    // 计数自洽：四部合唱 1 + 鋼琴 7 = 8
    final choir =
        vocal.values.where((v) => v == '四部合唱版').length;
    final piano = vocal.values.where((v) => v == '鋼琴版').length;
    expect(choir, 1);
    expect(piano, 7);
    expect(choir + piano, vocal.length);
  });

  test('命中表即本类型音频（不标替代）；未命中返回 null', () {
    expect(isComplementSource('人聲版', '389'), isTrue);
    expect(isComplementSource('人聲版', '3'), isFalse); // 2026-12-27 已补原版
    expect(isComplementSource('鋼琴版', '249'), isFalse); // 2026-12-27 已补原版
    expect(isComplementSource('人聲版', '4'), isFalse);
    expect(isComplementSource('四部合唱版', '3'), isFalse);
    // 未知版本名 → 不命中（避免把用户显式选的声部当互补）
    expect(complementFileVersion('四部合唱-1部版', '3'), isNull);
  });
}
