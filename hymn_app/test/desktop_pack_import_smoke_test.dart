import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:echo_hymn/platform/desktop_pack_import.dart';

/// 用平台分隔符拼路径（避免字符串插值里 `${sep}` 与变量相邻的歧义）
String p(List<String> parts) => parts.join(Platform.pathSeparator);

/// Windows 数据导入**端到端冒烟**（真实调用系统 `tar.exe`，2026-12-11）
///
/// 覆盖：`tar -tf` 列条目校验 → `tar -xf` 解压到素材根 → 清单落到
/// `pack_manifests/<name>.json` 并清掉解压出的原始清单 → 自检按清单核对通过。
/// 同时在中文目录名上验证「tar 输出编码不影响规则判定」。
///
/// 只在 Windows 且系统带 `tar.exe` 时执行（其余环境自动跳过）。
void main() {
  final sysRoot = Platform.environment['SystemRoot'] ?? r'C:\Windows';
  final tar = p([sysRoot, 'System32', 'tar.exe']);
  final available = Platform.isWindows && File(tar).existsSync();
  const relPath = 'Hymn_Downloads/簡譜/1_简谱.png';

  test('导入本机 zip → 落盘 + 清单归档 + 自检通过', () async {
    final root = Directory.systemTemp.createTempSync('eh_pack_smoke_');
    try {
      // 1) 造一个符合口径的包（清单 + 一个 png），用 tar 打成 zip
      final src = Directory(p([root.path, 'src']))..createSync(recursive: true);
      final media = Directory(p([src.path, 'Hymn_Downloads', '簡譜']))
        ..createSync(recursive: true);
      File(p([media.path, '1_简谱.png'])).writeAsBytesSync(List.filled(64, 7));
      File(p([src.path, DesktopPackImport.manifestName])).writeAsStringSync(
        jsonEncode({
          'name': 'scores-all',
          'kind': 'scores',
          'files': [
            {'path': relPath, 'sha256': 'a' * 64, 'bytes': 64},
          ],
        }),
      );
      final zipPath = p([root.path, 'scores-all.zip']);
      final packed = await Process.run(
        tar,
        ['-a', '-cf', zipPath, '-C', src.path, '.'],
      );
      expect(packed.exitCode, 0, reason: 'tar 打包失败：${packed.stderr}');

      // 2) 导入
      final target = Directory(p([root.path, 'data']))
        ..createSync(recursive: true);
      var progressSeen = 0;
      final result = await DesktopPackImport.importPacks(
        packs: [
          DesktopPack(
            path: zipPath,
            name: 'scores-all',
            sizeBytes: File(zipPath).lengthSync(),
            imported: false,
          ),
        ],
        targetRoot: target.path,
        onProgress: (pr) => progressSeen = pr.processed,
      );
      expect(result.error, isNull);
      expect(result.accepted, 1);
      expect(result.kinds, ['scores']);
      expect(progressSeen, 1);

      // 3) 文件落盘 + 清单归档 + 原始清单被清掉
      expect(
        File(p([target.path, 'Hymn_Downloads', '簡譜', '1_简谱.png'])).existsSync(),
        isTrue,
      );
      expect(
        File(p([target.path, 'pack_manifests', 'scores-all.json'])).existsSync(),
        isTrue,
      );
      expect(
        File(p([target.path, DesktopPackImport.manifestName])).existsSync(),
        isFalse,
      );

      // 4) 自检：1 个文件、字节数一致 → 正常
      final report =
          await DesktopPackImport.verifyInstalled(roots: [target.path]);
      expect(report.checked, 1);
      expect(report.ok, 1);
      expect(report.missing, 0);
      expect(report.corrupt, 0);
      expect(report.categories.first.present, 1);
    } finally {
      try {
        root.deleteSync(recursive: true);
      } catch (_) {}
    }
  }, skip: available ? false : '本机无 tar.exe（仅 Windows 10 1803+ 自带）');
}
