/// 「缺口互补」音源表（**有限枚举**，2026-12-06 用户定稿）
///
/// ## 为什么需要
///
/// 数据集里**个别诗歌**在某一音频类型下没有原生录音，只有「另一种命名的录音」：
/// - 人声版：第 `3` / `389` 首只有 `四部合唱版`（**同样是演唱**，听感一致，仅文件名不同）；
///   另有 9 首只有 `鋼琴版`（云端无演唱录音）；
/// - 钢琴版：第 `249` 首没有 `鋼琴版`，只有 `人聲版`。
///
/// 之前的实现把这类「互补音源」当成**替代（substitution）**处理：`_actualAudioVersion`
/// 记为实际文件版本 → 顶栏加「（替代音频）」、版本按钮显示成 `四部合唱版`、
/// 切歌时"人声版"这一类型被打破（用户 2026-12-06 反馈：第 2 首 → 第 3 首应**仍是人声版**）。
///
/// ## 定稿口径
///
/// 互补音源**就是该类型在本项目数据下的音频**：请求 `人聲版` 就始终以 `人聲版` 呈现
/// （按钮 / 记忆 / 通知元数据都是 `人聲版`），只是**取文件时**落到表里那一版；
/// 因此**不再**标「（替代音频）」，切歌也不改变类型。
///
/// ## 维护
///
/// 表与打包白名单严格一一对应（`tools/build_android_media_packs.py` 的
/// `PIANO_VOCAL_FALLBACK` / `VOCAL_CHOIR_FALLBACK` / `VOCAL_PIANO_FALLBACK`）：
/// 数据包重建后若缺口清单变化，本表与 `test/audio_complement_test.dart` 的计数断言一起改。
const Map<String, Map<String, String>> kAudioComplement = {
  /// 请求「鋼琴版」时的互补音源
  '鋼琴版': {'249': '人聲版'},

  /// 请求「人聲版」时的互补音源
  /// （`3`/`389` 四部合唱 = 演唱音源；9 首为云端无演唱录音时的鋼琴音源）
  '人聲版': {
    '3': '四部合唱版',
    '389': '四部合唱版',
    '103': '鋼琴版',
    '107': '鋼琴版',
    '178': '鋼琴版',
    '255': '鋼琴版',
    '268': '鋼琴版',
    '274_b': '鋼琴版',
    '308': '鋼琴版',
    '386': '鋼琴版',
    '387': '鋼琴版',
  },
};

/// 该首在「请求版本」下实际应取的**文件版本**（无互补条目 → `null`）
///
/// 纯函数（便于单测）；调用方仍需自行确认该文件确实存在。
String? complementFileVersion(String requestedVersion, String hymnNumber) =>
    kAudioComplement[requestedVersion]?[hymnNumber];

/// 该首 + 请求版本是否属于「缺口互补」（命中枚举表即视为**本类型音频**，不标替代）
bool isComplementSource(String requestedVersion, String hymnNumber) =>
    complementFileVersion(requestedVersion, hymnNumber) != null;
