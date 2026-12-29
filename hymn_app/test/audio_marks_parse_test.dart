import 'package:flutter_test/flutter_test.dart';
import 'package:echo_hymn/models/hymn.dart';

/// `tjc_hymn.audio_marks` 解析（2026-12-28 起为 ASR 强力模式写的形态）
///
/// 守卫：① 多出来的 `src` 字段不破坏解析；② 置信度门槛 `kMarksConfMin` 仍生效
/// （低于门槛 → `marksOf` 返回 null，App 退回「扣前奏等分」）。
void main() {
  test('解析 ASR 形态（含 src 字段）', () {
    const raw = '{"人聲版": {"marks": [46.6, 91.7], "conf": 0.95, "src": "asr"}}';
    final conf = <String, double>{};
    final marks = Hymn.parseAudioMarks(raw, conf: conf);
    expect(marks['人聲版'], [46.6, 91.7]);
    expect(conf['人聲版'], 0.95);
  });

  test('置信度低于门槛 → marksOf 返回 null（退回等分）', () {
    Hymn mk(Map<String, List<double>> marks, Map<String, double> conf) => Hymn(
          id: 1,
          hymnNumber: '393',
          title: '聽!良牧慈聲',
          lyricist: '',
          composer: '',
          sourceInfo: '',
          verseCount: 3,
          verses: const ['一', '二', '三'],
          staffImgPath: '',
          numberedImgPath: '',
          staffPngPath: '',
          numberedPngPath: '',
          audioVersions: const {},
          audioVersionList: const [],
          audioMarks: marks,
          audioMarksConf: conf,
          downloadStatus: '',
          integrityStatus: '',
        );

    final low = mk({'人聲版': [47.2, 89.8]}, {'人聲版': 0.2});
    expect(low.marksOf('人聲版'), isNull);
    final good = mk({'人聲版': [46.6, 91.7]}, {'人聲版': 0.95});
    expect(good.marksOf('人聲版'), [46.6, 91.7]);
  });
}
