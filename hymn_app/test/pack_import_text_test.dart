import 'package:flutter_test/flutter_test.dart';
import 'package:echo_hymn/platform/pack_import.dart';

/// 数据导入**多选**相关文案（2026-12-10 用户要求）
///
/// 守卫点：
/// 1. 多个包的类别名去重、保持顺序（`扫描图 / 钢琴音频`），未识别不污染文案；
/// 2. 结果文案区分「完成 / 部分完成 / 失败」，多包时带「N 个包」；
/// 3. 只有**每个包都带清单**才算「已逐文件校验」（由 Kotlin 侧汇总，文案据此显示）。
void main() {
  test('packKindsLabel：去重 / 保序 / 跳过未识别', () {
    expect(packKindsLabel(const []), '数据');
    expect(packKindsLabel(const ['scores']), '扫描图');
    expect(packKindsLabel(const ['scores', 'piano']), '扫描图 / 钢琴音频');
    expect(packKindsLabel(const ['piano', 'scores']), '钢琴音频 / 扫描图');
    expect(packKindsLabel(const ['scores', 'scores']), '扫描图');
    expect(packKindsLabel(const ['', 'xx']), '数据');
    expect(packKindsLabel(const ['vocal', '', 'piano']), '人声音频 / 钢琴音频');
  });

  test('importSummaryText：全部成功（单包 / 多包）', () {
    const ok = PackImportResult(
      accepted: 237,
      rejected: 0,
      failed: 0,
      verified: true,
      kinds: ['piano'],
    );
    final single = importSummaryText(ok);
    expect(single, contains('钢琴音频导入完成'));
    expect(single, contains('237 个文件'));
    expect(single, contains('已逐文件校验'));
    expect(single, contains('界面已自动更新'));
    expect(single, isNot(contains('个包')));

    final multi = importSummaryText(ok, packCount: 3);
    expect(multi, contains('3 个包，237 个文件'));
  });

  test('importSummaryText：丢弃数只在 >0 时出现', () {
    const clean = PackImportResult(
        accepted: 10, rejected: 0, failed: 0, kinds: ['scores']);
    const dropped = PackImportResult(
        accepted: 10, rejected: 4, failed: 0, kinds: ['scores']);
    expect(importSummaryText(clean), isNot(contains('规则外丢弃')));
    expect(importSummaryText(dropped), contains('规则外丢弃 4'));
  });

  test('importSummaryText：部分完成（有文件已导入 + 失败）', () {
    const partial = PackImportResult(
      accepted: 100,
      rejected: 0,
      failed: 3,
      corrupt: 1,
      kinds: ['vocal', 'piano'],
    );
    final text = importSummaryText(partial, packCount: 2);
    expect(text, contains('人声音频 / 钢琴音频导入部分完成'));
    expect(text, contains('2 个包，100 个文件'));
    expect(text, contains('3 个写入失败'));
    expect(text, contains('1 个校验失败（已丢弃）'));
  });

  test('importSummaryText：完全失败给出原因', () {
    const failed = PackImportResult(
      accepted: 0,
      rejected: 0,
      failed: 0,
      error: '无法读取压缩包',
      kinds: [],
    );
    final text = importSummaryText(failed);
    expect(text, contains('数据导入失败'));
    expect(text, contains('无法读取压缩包'));

    const corruptOnly = PackImportResult(
      accepted: 0,
      rejected: 0,
      failed: 0,
      corrupt: 2,
      kinds: ['scores'],
    );
    expect(importSummaryText(corruptOnly), contains('2 个文件校验失败'));
  });

  test('PackImportProgress.packLabel（多选进度行）', () {
    const p = PackImportProgress(
      processed: 50,
      accepted: 50,
      rejected: 0,
      packIndex: 1,
      packCount: 3,
    );
    expect(p.packLabel, '第 2 / 3 个包');
  });
}
