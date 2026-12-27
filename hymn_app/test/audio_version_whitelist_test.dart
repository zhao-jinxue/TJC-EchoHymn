import 'package:flutter_test/flutter_test.dart';

import 'package:echo_hymn/app_feature.dart';
import 'package:echo_hymn/models/audio_version_whitelist.dart';
import 'package:echo_hymn/models/hymn.dart';
import 'package:echo_hymn/services/audio_service.dart';

/// 变体「可播版本」白名单（2026-12-10）
///
/// 背景：设备开始装载**全量人声音频**（Windows 完整素材 / Android「全量人声」包），
/// 而 DB `audio_versions` 不裁剪（47 首有 `四部合唱版`、34 首有 `四部合唱-1~4部版`）。
/// 若「可播」只判文件是否存在，`389` 会突然多出 4 个单声部伴奏版本 → 播放条冒出 👥、
/// 还能切到伴唱，超出「474 首固定内容」口径（NG-12 的镜像问题）。
///
/// 本用例锁住三件事：
/// 1. 每个变体的白名单**只含设计内版本**（+ 缺口互补落地的文件版本）；
/// 2. `合唱-N部版` / `四部合唱-N部版` **在任何变体、任何曲目下都不出现**；
/// 3. 白名单与 [kAudioComplement] 一一对应（互补文件版本必须放行，否则会切不出声）。
void main() {
  group('各变体白名单', () {
    test('full：鋼琴版 + 人聲版；389 额外放行四部合唱版', () {
      expect(allowedAudioVersions(AudioVariant.full, '1'), {'鋼琴版', '人聲版'});
      expect(
        allowedAudioVersions(AudioVariant.full, '389'),
        {'鋼琴版', '人聲版', '四部合唱版'},
      );
    });

    test('piano：只有鋼琴版（2026-12-27 起 249 已补原版，无互补）', () {
      expect(allowedAudioVersions(AudioVariant.piano, '1'), {'鋼琴版'});
      expect(allowedAudioVersions(AudioVariant.piano, '249'), {'鋼琴版'});
    });

    test('vocal：只有人聲版；389 放行四部合唱版，7 首放行鋼琴版', () {
      expect(allowedAudioVersions(AudioVariant.vocal, '1'), {'人聲版'});
      expect(
        allowedAudioVersions(AudioVariant.vocal, '389'),
        {'人聲版', '四部合唱版'},
      );
      // 7 首「云端无演唱录音 → 用鋼琴音源」的编号（ANDROID_PLAN §1.4 ⑤）
      // 103 / 107 已于 2026-12-26 补入 人聲版 → 不再放行鋼琴音源
      for (final n in const [
        '178',
        '255',
        '268',
        '274_b',
        '308',
        '386',
        '387',
      ]) {
        expect(allowedAudioVersions(AudioVariant.vocal, n), {'人聲版', '鋼琴版'},
            reason: '第 $n 首应放行鋼琴音源（互补）');
      }
      for (final n in const ['103', '107']) {
        expect(allowedAudioVersions(AudioVariant.vocal, n), {'人聲版'},
            reason: '第 $n 首已有原版人聲版，不再放行鋼琴音源');
      }
      // 第 3 首 2026-12-27 补入原版人聲版 → 不再借 四部合唱版
      expect(allowedAudioVersions(AudioVariant.vocal, '3'), {'人聲版'});
    });

    test('lite：无播放能力 → 空白名单', () {
      expect(allowedAudioVersions(AudioVariant.lite, '1'), isEmpty);
    });
  });

  test('合唱分部版永不可播（任何变体 × 全库编号）', () {
    const hymns = [
      '1',
      '3',
      '6', // DB 里唯一用 `合唱-N部版` 命名的曲目
      '8',
      '25',
      '389', // 有 四部合唱版 + 四部合唱-1~4部版
      '274_b',
      '473',
    ];
    for (final v in AudioVariant.values) {
      for (final n in hymns) {
        final allowed = allowedAudioVersions(v, n);
        final parts = allowed.where(isChoirPartVersion).toList();
        expect(parts, isEmpty,
            reason: '${v.id} 第 $n 首白名单混入单声部伴奏：$parts');
      }
    }
    expect(isChoirPartVersion('四部合唱-1部版'), isTrue);
    expect(isChoirPartVersion('合唱-4部版'), isTrue);
    expect(isChoirPartVersion('四部合唱版'), isFalse);
    expect(isChoirPartVersion('人聲版'), isFalse);
  });

  test('全量素材场景：389 在 full 下只剩 2 个可播版本（不再有 4 个分部版）', () {
    // 389 的 DB 版本表（audio_version_list 顺序），设备上「全部文件都在」
    const dbVersions = [
      '鋼琴版',
      '四部合唱版',
      '四部合唱-1部版',
      '四部合唱-2部版',
      '四部合唱-3部版',
      '四部合唱-4部版',
    ];
    final allowed = allowedAudioVersions(AudioVariant.full, '389');
    final scoped =
        dbVersions.where(allowed.contains).toList(growable: false);
    expect(scoped, ['鋼琴版', '四部合唱版'],
        reason: '白名单过滤后不应再出现四部合唱-1~4部版');
    // 人声侧（👥 的取数口径：去掉鋼琴版）→ 恒为 1 → 不出现 👥
    expect(scoped.where((v) => !v.contains('鋼琴')).length, 1);
  });

  test('全量素材场景：vocal/8 只有 1 个人声版本（👥 不出现）', () {
    const dbVersions = [
      '鋼琴版',
      '人聲版',
      '四部合唱版',
      '四部合唱-1部版',
      '四部合唱-2部版',
      '四部合唱-3部版',
      '四部合唱-4部版',
    ];
    final allowed = allowedAudioVersions(AudioVariant.vocal, '8');
    final scoped =
        dbVersions.where(allowed.contains).toList(growable: false);
    expect(scoped, ['人聲版']);
    expect(scoped.where((v) => !v.contains('鋼琴')).length, 1);
  });

  test('替代候选不再包含单声部伴奏（389 全量素材场景）', () {
    // 模拟「设备上放满了 389 的全部音频版本」时的 DB 版本表
    final hymn = _hymn('389', const [
      '鋼琴版',
      '四部合唱版',
      '四部合唱-1部版',
      '四部合唱-2部版',
      '四部合唱-3部版',
      '四部合唱-4部版',
    ]);
    final order = AudioService.substitutionOrder(hymn, restrictChoirParts: true);
    expect(order.any(isChoirPartVersion), isFalse,
        reason: '替代候选混入单声部伴奏：$order');
    expect(order, ['鋼琴版', '四部合唱版'],
        reason: '只剩白名单内版本（顺序沿用 DB）');
  });

  test('第 3 首已补原版人聲版 → 移动端口径不再落到四部合唱版', () {
    final hymn = _hymn('3', const ['鋼琴版', '人聲版', '四部合唱版']);
    expect(AudioService.substitutionOrder(hymn, restrictChoirParts: true),
        ['鋼琴版', '人聲版']);
    expect(allowedAudioVersions(AudioVariant.vocal, '3'), {'人聲版'});
  });

  // ---- 2026-12-21：白名单只对移动端生效（Windows 支持多声部人声） ----

  test('桌面口径（不裁剪）：389 的多声部人声版本全部保留', () {
    const dbVersions = [
      '鋼琴版',
      '四部合唱版',
      '四部合唱-1部版',
      '四部合唱-2部版',
      '四部合唱-3部版',
      '四部合唱-4部版',
    ];
    // 桌面：不加白名单 → 「DB 版本 ∩ 文件存在」里能看到全部 6 个版本
    final scoped = applyChoirPartWhitelist(
      dbVersions,
      allowedAudioVersions(AudioVariant.full, '389'),
      enabled: false,
    );
    expect(scoped, dbVersions, reason: '桌面不得裁掉四部合唱-1~4部版');
    // 👥 的取数口径（去掉鋼琴版）→ 5 个可选 → 按钮出现
    expect(scoped.where((v) => !v.contains('鋼琴')).length, 5);

    // 桌面替代候选同样不裁：四部合唱分部版仍可作为候选
    final hymn = _hymn('389', dbVersions);
    final order = AudioService.substitutionOrder(hymn, restrictChoirParts: false);
    expect(order, unorderedEquals(dbVersions));
  });

  test('移动端口径（裁剪）：同一列表只剩 2 个版本', () {
    const dbVersions = [
      '鋼琴版',
      '四部合唱版',
      '四部合唱-1部版',
      '四部合唱-2部版',
      '四部合唱-3部版',
      '四部合唱-4部版',
    ];
    final scoped = applyChoirPartWhitelist(
      dbVersions,
      allowedAudioVersions(AudioVariant.full, '389'),
      enabled: true,
    );
    expect(scoped, ['鋼琴版', '四部合唱版']);
  });
}

/// 构造最小可用的 [Hymn]（只关心编号 + 音频版本表）
Hymn _hymn(String number, List<String> versions) => Hymn(
      id: 1,
      hymnNumber: number,
      title: 't',
      lyricist: '',
      composer: '',
      sourceInfo: '',
      verseCount: 1,
      verses: const [],
      staffImgPath: '',
      numberedImgPath: '',
      staffPngPath: '',
      numberedPngPath: '',
      audioVersions: {
        for (final v in versions) v: 'Hymn_Downloads/x/1_$v.m4a',
      },
      audioVersionList: versions,
      downloadStatus: '',
      integrityStatus: '',
    );
