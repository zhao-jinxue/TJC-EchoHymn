/// 变体「可播版本」白名单（2026-12-10 用户定稿）
///
/// ## 为什么需要
///
/// 数据库 `audio_versions` **不裁剪**（`ANDROID_PLAN §1.4`：保留 11 种版本记录 ——
/// 鋼琴版 474 / 人聲版 465 / 四部合唱版 47 / 四部合唱-1~4部版 各 34 / 合唱-1~4部版 各 1），
/// 而 [AudioService.playableVersions] 的原判据是「DB 版本 ∩ **文件存在**」。
/// 一旦设备上放了**全量人声音频**（Windows 完整素材，或 Android 的「全量人声」数据包），
/// `389` 这类曲目会突然多出 `四部合唱-1~4部版` → 播放条冒出 `👥`、还能切到**单声部伴奏**，
/// 与设计口径冲突（474 首固定内容；这正是 NG-12「有记录没文件」的镜像问题）。
///
/// ## 口径
///
/// 每个变体只承认**设计内**的版本，外加「缺口互补」实际落地的文件版本
/// （[kAudioComplement]，与 `tools/build_android_media_packs.py` 的白名单一一对应）：
///
/// | 变体 | 白名单 |
/// | --- | --- |
/// | `full` | `鋼琴版` / `人聲版`（+ 互补文件版本，如 `3`/`389` 的 `四部合唱版`）|
/// | `piano` | `鋼琴版`（2026-12-27 起无互补：`249` 已补入原版 `鋼琴版`）|
/// | `vocal` | `人聲版`（+ `3`/`389` 的 `四部合唱版`、7 首的 `鋼琴版`）|
/// | `lite` | 无（无播放能力）|
///
/// `合唱-N部版` / `四部合唱-N部版`（单声部伴奏）**永不**进入白名单 ——
/// 即使设备上有这些文件，也不会出现在版本列表里、也不会被当成替代音源。
///
/// ## 与「可用版本」的区别
///
/// [AudioService.availableVersions] 仍是 **DB 视图**（不裁剪，供「DB 不裁剪」口径与调试使用）；
/// 本白名单只作用于**呈现 / 切换 / 替代**这三处。
///
/// ## 平台口径（2026-12-21 用户定稿）
///
/// 白名单**只对移动端生效**：Android 遵循「人声版 = 单一音频」口径（合唱分部版不可播）。
/// **桌面（Windows）不裁剪** —— 资源拆分时人声数据包已含**全量多声部**
///（`四部合唱版` + `四部合唱-1~4部版`），Windows 支持多声部人声播放，
/// 播放条 `👥` 要能选到这些版本（见 [kChoirPartWhitelistEnabled]）。
library;

import 'dart:io' show Platform;

import '../app_feature.dart';
import 'audio_complement.dart';

/// 是否对「可播版本 / 替代候选」施加单声部白名单裁剪
///
/// - 移动端（Android / iOS）：`true` —— 人声版只用一种音频，合唱分部版不呈现；
/// - 桌面（Windows 等）：`false` —— 保留 v1.8.0 口径「DB 版本 ∩ 文件存在」，
///   支持多声部人声（`👥` 列出 `四部合唱版` / `四部合唱-1~4部版`）。
bool get kChoirPartWhitelistEnabled => Platform.isAndroid || Platform.isIOS;

/// 变体「设计内」的音频版本（不含缺口互补落地的文件版本）
const Map<AudioVariant, List<String>> kBaseAudioVersions = {
  AudioVariant.full: ['鋼琴版', '人聲版'],
  AudioVariant.piano: ['鋼琴版'],
  AudioVariant.vocal: ['人聲版'],
  AudioVariant.lite: <String>[],
};

/// 是否为「合唱分部版」（`合唱-N部版` / `四部合唱-N部版`，单声部伴奏）
///
/// 数据集里这两种命名指向**同一份音频**（135 组字节级重复），且都不属于
/// 474 首固定播放内容，任何变体都不呈现。
bool isChoirPartVersion(String version) => version.contains('部版');

/// 变体 × 该首 → **可播版本白名单**（纯函数，便于单测）
///
/// - 先取变体的设计内版本；
/// - 再补上 [complementFileVersion]（该首该类型实际落到的文件版本）；
/// - 最后剔除合唱分部版（防御性：互补表里不应出现，但避免将来误加）。
Set<String> allowedAudioVersions(AudioVariant variant, String hymnNumber) {
  final out = <String>{};
  for (final v in kBaseAudioVersions[variant] ?? const <String>[]) {
    out.add(v);
    final complement = complementFileVersion(v, hymnNumber);
    if (complement != null) out.add(complement);
  }
  out.removeWhere(isChoirPartVersion);
  return out;
}

/// 运行期封装：读 [kAudioVariant]（运行期检测后的生效变体）
Set<String> allowedAudioVersionsNow(String hymnNumber) =>
    allowedAudioVersions(kAudioVariant, hymnNumber);

/// 纯函数：按 [enabled] 决定是否对版本列表施加白名单（便于单测）
///
/// - `enabled = true`（移动端）→ 只保留 [allowed] 内的版本；
/// - `enabled = false`（桌面）→ **原样返回**（DB 版本 ∩ 文件存在由调用方负责），
///   从而保留 `四部合唱版` / `四部合唱-1~4部版` 等多声部人声版本。
List<String> applyChoirPartWhitelist(
  List<String> versions,
  Set<String> allowed, {
  required bool enabled,
}) {
  if (!enabled) return versions;
  return versions.where(allowed.contains).toList(growable: false);
}
