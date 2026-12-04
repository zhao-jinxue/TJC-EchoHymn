import 'package:flutter_test/flutter_test.dart';
import 'package:echo_hymn/app_feature.dart';

/// NG-11 守卫测试（2026-12-03，vocal 轮）：**变体默认音频版本**的唯一口径。
///
/// 背景：人声版形态下 `state.json` 没有 `audioVersion` 时应落到 `人聲版`；
/// 历史实现 `HomeScreen` 硬编码 `鋼琴版` → `loadHymn(version: 鋼琴版)` 回退到人聲版
/// → `AudioService.isSubstitutedVersion` 对全部 474 首成立 → 顶栏标题全被标「（替代音频）」。
///
/// 本测试锁死映射表；`HomeScreen` 与 `AudioService` 都必须引用同一函数。
void main() {
  test('vocal → 人聲版（NG-11 回归点）', () {
    expect(defaultAudioVersionFor(AudioVariant.vocal), '人聲版');
  });

  test('full / piano / lite → 鋼琴版', () {
    expect(defaultAudioVersionFor(AudioVariant.full), '鋼琴版');
    expect(defaultAudioVersionFor(AudioVariant.piano), '鋼琴版');
    expect(defaultAudioVersionFor(AudioVariant.lite), '鋼琴版');
  });

  test('四种变体的默认版本都有明确取值（无空值 / 无未知版本）', () {
    const known = {'鋼琴版', '人聲版'};
    for (final v in AudioVariant.values) {
      final def = defaultAudioVersionFor(v);
      expect(def.isNotEmpty, isTrue, reason: '${v.id} 的默认版本不能为空');
      expect(known.contains(def), isTrue,
          reason: '${v.id} 的默认版本必须落在已知版本集合内，实测 $def');
    }
  });

  test('运行期 getter 与纯函数一致（同一口径，不分叉）', () {
    expect(kDefaultAudioVersion, defaultAudioVersionFor(kAudioVariant));
  });
}
