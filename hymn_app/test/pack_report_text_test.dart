import 'package:flutter_test/flutter_test.dart';
import 'package:echo_hymn/platform/pack_import.dart';

/// 素材自检「按类型」文案（2026-12-12 用户定稿格式）
///
/// 每条固定四行：
/// ```
/// • 扫描图(简谱/五线谱图片)
///     完整版应有948个·现有948个(100%)
///     缺失0个·损坏0个
///     状态:数据齐全
/// ```
///
/// 守卫点：
/// 1. `coverageLine` / `integrityLine` 分两行（不再四项挤一行）；
/// 2. 数字与括号用**半角、无空格**（紧凑）；
/// 3. 状态行**不再出现**「导入另一半数据包可补齐」这类推测性建议；
/// 4. 未导入时不虚报「现有 0 个」。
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
    expected: 658,
    present: 654,
    missing: 3,
    corrupt: 1,
  );
  const empty = PackCategoryReport(
    kind: 'vocal',
    expected: 658,
    present: 0,
    missing: 0,
    corrupt: 0,
  );

  test('标题写清各类型是什么文件（半角括号）', () {
    expect(full.title, '扫描图(简谱/五线谱图片)');
    expect(partial.title, '钢琴音频(每首一段鋼琴伴奏)');
    expect(broken.title, '人声音频(每首一段人声演唱)');
    for (final c in [full, partial, broken]) {
      expect(c.title, contains('('));
      expect(c.title, contains(')'));
    }
  });

  test('齐全：两行明细 + 状态「数据齐全」（与用户给的样例逐字一致）', () {
    expect(full.coverageLine, '完整版应有948个·现有948个(100%)');
    expect(full.integrityLine, '缺失0个·损坏0个');
    expect(full.statusLine, '数据齐全');
    expect(full.healthy, isTrue);
    expect(full.notImported, isFalse);
  });

  test('部分导入：给出覆盖比例与还差多少，且不再提示「导入另一半数据包」', () {
    expect(partial.coveragePercent, 50);
    expect(partial.coverageLine, '完整版应有474个·现有237个(50%)');
    expect(partial.statusLine, '部分导入:还差237个');
    expect(partial.statusLine, isNot(contains('另一半')));
    expect(partial.healthy, isTrue); // 没有缺失/损坏 → 不算异常
  });

  test('缺失 / 损坏：状态行只列事实，不给推测性建议', () {
    expect(broken.statusLine, '需处理:缺失3个、损坏1个');
    expect(broken.statusLine, isNot(contains('另一半')));
    expect(broken.statusLine, isNot(contains('可重新导入')));
    expect(broken.healthy, isFalse);
    expect(broken.integrityLine, '缺失3个·损坏1个');
  });

  test('未导入：不虚报「现有 0 个」', () {
    expect(empty.notImported, isTrue);
    expect(empty.coverageLine, '完整版应有658个·本机未导入');
    expect(empty.coverageLine, isNot(contains('现有')));
    expect(empty.statusLine, '未导入(该类型一个文件都没有)');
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
