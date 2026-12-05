import 'package:flutter_test/flutter_test.dart';
import 'package:echo_hymn/services/audio_service.dart';

/// NG-12 守卫测试（2026-12-04）：**可播版本**过滤（DB 版本表 ∩ 文件存在）。
///
/// 背景：`ANDROID_PLAN §1.4`「DB 不裁剪」——DB 保留 11 种版本记录，但各变体只打包部分文件
/// （full = 鋼琴版 + 人聲版；合唱类不打包）。若 UI 直接用 DB 列表：
/// - Android full 的 `👥` 会列出没有文件的版本（点不出声）；
/// - 单音频版（vocal/piano）也可能因 DB 多版本而出现版本切换入口。
///
/// 规则：`filterPlayableVersions` 只保留「文件确实存在」的版本，顺序不变、不去重；
/// Windows 数据齐全 → 过滤是 no-op（行为零变化）。
void main() {
  test('只保留有文件的版本（顺序保持）', () {
    final versions = ['鋼琴版', '人聲版', '四部合唱版', '四部合唱-1部版'];
    final has = <String>{'鋼琴版', '四部合唱版'};
    expect(
      AudioService.filterPlayableVersions(versions, has.contains),
      ['鋼琴版', '四部合唱版'],
    );
  });

  test('全部有文件 → 原样返回（Windows 的 no-op 情形）', () {
    final versions = ['鋼琴版', '人聲版', '四部合唱版'];
    expect(
      AudioService.filterPlayableVersions(versions, (_) => true),
      versions,
    );
  });

  test('全部无文件 → 空列表（交给播放时报「无音频文件」）', () {
    expect(
      AudioService.filterPlayableVersions(['人聲版', '四部合唱版'], (_) => false),
      isEmpty,
    );
  });

  test('空输入安全；不因同名重复而合并', () {
    expect(AudioService.filterPlayableVersions(const [], (_) => true), isEmpty);
    expect(
      AudioService.filterPlayableVersions(['人聲版', '人聲版'], (_) => true),
      ['人聲版', '人聲版'],
    );
  });
}
