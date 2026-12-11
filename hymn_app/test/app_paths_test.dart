import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:echo_hymn/services/app_paths.dart';

/// 素材双根解析（2026-12-11）
///
/// 背景：Windows 装到 `Program Files` 时安装目录**只读**，而「数据导入」必须能落盘
/// → 素材改为落到 `%LOCALAPPDATA%\EchoHymn\data`；`resolveAsset` 按
/// 「用户目录优先、安装目录兜底」查找，老用户已装在安装目录的素材行为零变化。
///
/// 本用例只测纯函数 [AppPaths.resolveInRoots]（注入 `exists`，不碰真实文件系统）。
void main() {
  final sep = Platform.pathSeparator;
  const userRoot = r'C:\Users\tester\AppData\Local\EchoHymn\data';
  const installRoot = r'C:\Program Files\EchoHymn\data';
  const rel = r'Hymn_Downloads\001_1頌讚獨一真神\1_鋼琴版.m4a';

  String join(String root) => '$root$sep$rel';

  test('用户目录命中 → 用用户目录（导入的新素材优先）', () {
    final exists = <String>{join(userRoot)};
    expect(
      AppPaths.resolveInRoots([userRoot, installRoot], rel, exists.contains),
      join(userRoot),
    );
  });

  test('用户目录没有、安装目录有 → 兜底到安装目录（老用户零变化）', () {
    final exists = <String>{join(installRoot)};
    expect(
      AppPaths.resolveInRoots([userRoot, installRoot], rel, exists.contains),
      join(installRoot),
    );
  });

  test('两处都没有 → 返回第一个根的候选路径（便于日志定位）', () {
    expect(
      AppPaths.resolveInRoots([userRoot, installRoot], rel, (_) => false),
      join(userRoot),
    );
  });

  test('空根被跳过；空列表原样返回相对路径', () {
    final exists = <String>{join(installRoot)};
    expect(
      AppPaths.resolveInRoots(['', installRoot], rel, exists.contains),
      join(installRoot),
    );
    expect(AppPaths.resolveInRoots(const [], rel, (_) => false), rel);
  });
}
