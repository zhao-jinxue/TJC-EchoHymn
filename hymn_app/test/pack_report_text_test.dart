import 'package:flutter_test/flutter_test.dart';
import 'package:echo_hymn/platform/pack_import.dart';

/// 素材自检「按类型」文案（2026-12-09 用户要求：无序列表 + 解释「完整」含义）
///
/// 守卫点：
/// 1. 明细行**四项齐全**（完整版应有 / 现有（含覆盖%）/ 缺失 / 损坏）；
/// 2. 未导入时不虚报「现有 0 个」，而是明确写「本机未导入」；
/// 3. 状态行能区分「数据齐全 / 部分导入（还差 N）/ 需处理（缺失·损坏）/ 未导入」；
/// 4. 首行标题写清该类型到底是什么文件（无序列表的可读性来源）。
void main() {
  const full = PackCategoryReport(
    kind: 'scores',
    expected: 948,
    present: 948,
    missing: 0,
    corrupt: 0,
  );
  const partial = PackCategoryReport(
    kind: 'piano',
    expected: 474,
    present: 237,
    missing: 0,
    corrupt: 0,
  );
  const broken = PackCategoryReport(
    kind: 'vocal',
    expected: 474,
    present: 470,
    missing: 3,
    corrupt: 1,
  );
  const empty = PackCategoryReport(
    kind: 'vocal',
    expected: 474,
    present: 0,
    missing: 0,
    corrupt: 0,
  );

  test('标题写清各类型是什么文件', () {
    expect(full.title, contains('扫描图'));
    expect(full.title, contains('简谱'));
    expect(partial.title, contains('鋼琴'));
    expect(broken.title, contains('人声'));
    // 三类都必须带括号说明，避免"不知道是哪堆文件"
    for (final c in [full, partial, broken]) {
      expect(c.title, contains('（'));
    }
  });

  test('齐全：四项齐全 + 覆盖 100% + 状态「数据齐全」', () {
    expect(full.detailLine, contains('完整版应有 948 个'));
    expect(full.detailLine, contains('现有 948 个（100%）'));
    expect(full.detailLine, contains('缺失 0 个'));
    expect(full.detailLine, contains('损坏 0 个'));
    expect(full.statusLine, '数据齐全');
    expect(full.healthy, isTrue);
    expect(full.notImported, isFalse);
  });

  test('部分导入：给出覆盖比例与还差多少', () {
    expect(partial.coveragePercent, 50);
    expect(partial.detailLine, contains('现有 237 个（50%）'));
    expect(partial.statusLine, contains('还差 237 个'));
    expect(partial.healthy, isTrue); // 没有缺失/损坏 → 不算异常
  });

  test('缺失 / 损坏：状态行明确列出待处理项', () {
    expect(broken.statusLine, contains('需处理'));
    expect(broken.statusLine, contains('缺失 3 个'));
    expect(broken.statusLine, contains('损坏 1 个'));
    expect(broken.healthy, isFalse);
  });

  test('未导入：不虚报「现有 0 个」，状态为未导入', () {
    expect(empty.notImported, isTrue);
    expect(empty.detailLine, contains('本机未导入'));
    expect(empty.detailLine, isNot(contains('现有')));
    expect(empty.statusLine, contains('未导入'));
    expect(empty.healthy, isFalse);
    expect(empty.coveragePercent, 0);
  });

  test('expected 为 0（异常数据）不除零', () {
    const zero = PackCategoryReport(
      kind: 'scores',
      expected: 0,
      present: 0,
      missing: 0,
      corrupt: 0,
    );
    expect(zero.coveragePercent, 0);
    expect(zero.notImported, isTrue);
  });

  test('packKindLabel 唯一口径不变', () {
    expect(packKindLabel('scores'), '扫描图');
    expect(packKindLabel('piano'), '钢琴音频');
    expect(packKindLabel('vocal'), '人声音频');
    expect(packKindLabel(''), '数据');
  });
}
