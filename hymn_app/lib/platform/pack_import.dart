import 'dart:async';

import 'package:flutter/services.dart';

/// 数据包导入进度（processed / accepted / rejected / corrupt）
///
/// **2026-12-10（用户要求）**：数据导入支持**多选**多个压缩包，逐个导入 ——
/// 因此新增 [packIndex] / [packCount]，进度框可显示「第 i / n 个包」。
class PackImportProgress {
  const PackImportProgress({
    required this.processed,
    required this.accepted,
    required this.rejected,
    this.corrupt = 0,
    this.packIndex = 0,
    this.packCount = 1,
  });

  final int processed;
  final int accepted;
  final int rejected;

  /// 哈希校验失败（已丢弃）
  final int corrupt;

  /// 当前是第几个包（0 基）／本次共几个包
  final int packIndex;
  final int packCount;

  /// 供 UI 显示：`第 2 / 3 个包`
  String get packLabel => '第 ${packIndex + 1} / $packCount 个包';
}

/// 数据包导入结果（**多选**时为所有包的合计）
class PackImportResult {
  const PackImportResult({
    required this.accepted,
    required this.rejected,
    required this.failed,
    this.corrupt = 0,
    this.verified = false,
    this.kinds = const <String>[],
    this.error,
  });

  /// 已导入（覆盖写）的文件数
  final int accepted;

  /// 规则外被丢弃（**不落盘**）的文件数
  final int rejected;

  /// 哈希校验失败（**已丢弃，不落盘**）
  final int corrupt;

  /// 本次包内是否带逐文件清单（true = 已逐文件校验 SHA-256）
  final bool verified;

  /// 实际识别到的类别：`scores` / `piano` / `vocal`
  /// （2026-12-06 起由清单 `kind` 自动识别；多选时可含多个；未识别则不含）
  final List<String> kinds;

  final int failed;
  final String? error;

  bool get ok => error == null && failed == 0 && corrupt == 0;

  /// 类别中文名（多选：`扫描图 / 钢琴音频`；未识别：`数据`）
  String get kindLabel => packKindsLabel(kinds);
}

/// 类别 → 中文名（唯一口径：设置页 / 结果提示 / 自检分类都用它）
String packKindLabel(String kind) => switch (kind) {
      'scores' => '扫描图',
      'piano' => '钢琴音频',
      'vocal' => '人声音频',
      // 2026-12-21：和弦谱图片包（每首 1 张，少数 2 页）
      'chords' => '和弦谱',
      _ => '数据',
    };

/// 多个类别 → 中文名（**多选导入**用）
///
/// 规则：去重、保持首次出现顺序、跳过未识别（`数据` 占位）；全空时返回 `数据`。
/// 例：`['scores','piano']` → `扫描图 / 钢琴音频`。
String packKindsLabel(List<String> kinds) {
  final labels = <String>[];
  for (final k in kinds) {
    final label = packKindLabel(k);
    if (label == '数据') continue; // 未识别的不参与拼接
    if (!labels.contains(label)) labels.add(label);
  }
  return labels.isEmpty ? '数据' : labels.join(' / ');
}

/// 导入结果 → SnackBar 文案（纯函数，便于单测）
///
/// 三种情形：
/// - 全部成功 → `…导入完成：N 个文件（已逐文件校验）…界面已自动更新`
/// - 部分成功（有文件已导入但也有失败/错误）→ `…导入部分完成：…；原因`
/// - 完全失败 → `…导入失败：原因`
///
/// [packCount] > 1（多选）时文案带「N 个包」。
String importSummaryText(PackImportResult r, {int packCount = 1}) {
  final label = r.kindLabel;
  final packs = packCount > 1 ? '$packCount 个包，' : '';
  if (r.ok) {
    return '$label导入完成：$packs${r.accepted} 个文件'
        '${r.verified ? '（已逐文件校验）' : ''}'
        '${r.rejected > 0 ? '，规则外丢弃 ${r.rejected}' : ''}；界面已自动更新';
  }
  if (r.accepted > 0) {
    final extra = <String>[
      if (r.error != null && r.error!.isNotEmpty) r.error!,
      if (r.failed > 0) '${r.failed} 个写入失败',
      if (r.corrupt > 0) '${r.corrupt} 个校验失败（已丢弃）',
    ];
    return '$label导入部分完成：$packs${r.accepted} 个文件'
        '${extra.isEmpty ? '' : '；${extra.join('，')}'}';
  }
  return '$label导入失败：${r.error ?? (r.corrupt > 0 ? '${r.corrupt} 个文件校验失败（已丢弃）' : '${r.failed} 个文件写入失败')}';
}

/// 素材自检的**分类**统计（扫描图 / 钢琴音频 / 人声音频各一条）
///
/// 2026-12-06（用户要求）：自检不再只给一个总数，而是按类型分别显示
/// 「完整版应有 / 现有 / 缺失 / 损坏」——用户可以一眼看出缺的是哪一类数据包。
///
/// **2026-12-09（用户要求）**：改为**无序列表**呈现（每类型一条，可多行）。
///
/// **2026-12-12（用户要求，实机截图反馈）**：
/// 1. 呈现格式固定为「标题 / 总数行 / 完整性行 / 状态行」四行，
///    例：`完整版应有948个·现有948个(100%)` + `缺失0个·损坏0个` + `状态:数据齐全`；
/// 2. **状态不再提示「导入另一半数据包可补齐」** —— 数据包本身可能有问题，
///    这种推测性建议会误导用户；
/// 3. `expected` / `present` 一律按**数据包类别**（清单 `kind`）归属，**不按文件名**：
///    电脑/手机上都存在「缺口互补」的替代音源（`249` 的 `人聲版` 打进钢琴包、
///    9 首 `鋼琴版` 打进人声包），按文件名归类会虚报「钢琴缺 1、人声缺 9」。
class PackCategoryReport {
  const PackCategoryReport({
    required this.kind,
    required this.expected,
    required this.present,
    required this.missing,
    required this.corrupt,
  });

  /// `scores` / `piano` / `vocal`
  final String kind;

  /// **完整版应有文件数**（数据集口径：完整版数据包中该类型的文件总数）
  final int expected;

  /// 设备上**实际存在**的该类文件数（实体文件，不是导入记录条数）
  final int present;

  /// 清单登记但设备上不存在
  final int missing;

  /// 清单登记但 SHA-256 / 字节数不符
  final int corrupt;

  String get label => packKindLabel(kind);

  /// 无序列表**首行**：类型 + 该类型到底是什么文件（帮用户对号入座）
  String get title => switch (kind) {
        'scores' => '扫描图(简谱/五线谱图片)',
        'piano' => '钢琴音频(每首一段鋼琴伴奏)',
        'vocal' => '人声音频(每首一段人声演唱)',
        'chords' => '和弦谱(每首的和弦歌词图片)',
        _ => label,
      };

  /// 该类别一个文件都没有（也没登记过）→ 显示「未导入」而不是一串 0
  bool get notImported => present == 0 && missing == 0 && corrupt == 0;

  /// 覆盖度（0~100，四舍五入）；[expected] 为 0 时返回 0
  int get coveragePercent =>
      expected <= 0 ? 0 : ((present * 100) / expected).round().clamp(0, 100);

  /// 明细行一：完整 / 现有（+覆盖比例）；未导入时不虚报 0
  String get coverageLine => notImported
      ? '完整版应有$expected个·本机未导入'
      : '完整版应有$expected个·现有$present个($coveragePercent%)';

  /// 明细行二：缺失 / 损坏
  String get integrityLine => '缺失$missing个·损坏$corrupt个';

  /// 状态行：一眼看出「齐了 / 差多少 / 要修哪些 / 没导入」
  ///
  /// **不再给「导入另一半数据包可补齐」这类推测**（数据包可能本身有问题）。
  String get statusLine {
    if (notImported) return '未导入(该类型一个文件都没有)';
    if (missing > 0 || corrupt > 0) {
      final parts = <String>[
        if (missing > 0) '缺失$missing个',
        if (corrupt > 0) '损坏$corrupt个',
      ];
      return '需处理:${parts.join('、')}';
    }
    if (expected > 0 && present >= expected) return '数据齐全';
    return '部分导入:还差${expected - present}个';
  }

  /// 状态是否「一切正常」（齐全且无缺失/损坏）
  bool get healthy => !notImported && missing == 0 && corrupt == 0;
}

/// 素材自检报告
class PackVerifyReport {
  const PackVerifyReport({
    required this.checked,
    required this.ok,
    required this.missing,
    required this.corrupt,
    required this.details,
    this.categories = const <PackCategoryReport>[],
  });

  final int checked;
  final int ok;
  final int missing;
  final int corrupt;
  final List<String> details;

  /// 按类型拆分的统计（扫描图 / 钢琴音频 / 人声音频）
  final List<PackCategoryReport> categories;

  bool get healthy => checked > 0 && missing == 0 && corrupt == 0;
}

/// 数据包（zip）导入通道（2026-11-13 主体 APK 方案）
///
/// 用户在「设置 → 数据导入」选择压缩包；Android 侧流式解压，
/// **只接受符合现有 `Hymn_Downloads/<目录>/<编号>_<类型>.<ext>` 规则且属于本类别的文件**
/// （规则外一律丢弃、不落盘），同名文件直接覆盖。
///
/// **2026-12-06（用户要求）**：不再按类别分三个按钮 —— 只有一个「数据导入」，
/// 类别由**包内清单 `ECHOHYMN-MANIFEST.json` 的 `kind`** 自动识别
/// （清单缺失时回退为「按文件名规则识别」），导入结果里回报识别到的类别。
class PackImport {
  PackImport._();

  /// 自动识别类别（唯一入口用；Kotlin 侧按清单 `kind` 判定）
  static const String kindAuto = 'auto';

  static const MethodChannel _channel = MethodChannel('echohymn/pack');

  static final StreamController<PackImportProgress> _progressCtrl =
      StreamController<PackImportProgress>.broadcast();
  static final StreamController<PackImportResult> _doneCtrl =
      StreamController<PackImportResult>.broadcast();

  static bool _bound = false;

  static void _bind() {
    if (_bound) return;
    _bound = true;
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'packProgress':
          final args = call.arguments as Map<dynamic, dynamic>? ?? const {};
          _progressCtrl.add(PackImportProgress(
            processed: (args['processed'] as int?) ?? 0,
            accepted: (args['accepted'] as int?) ?? 0,
            rejected: (args['rejected'] as int?) ?? 0,
            corrupt: (args['corrupt'] as int?) ?? 0,
            packIndex: (args['packIndex'] as int?) ?? 0,
            packCount: (args['packCount'] as int?) ?? 1,
          ));
          break;
        case 'packDone':
          final args = call.arguments as Map<dynamic, dynamic>? ?? const {};
          // 多选：类别以逗号串回报，这里拆成列表
          final rawKinds = (args['kinds'] as String?) ??
              (args['kind'] as String?) ??
              '';
          final kinds = rawKinds
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList(growable: false);
          _doneCtrl.add(PackImportResult(
            accepted: (args['accepted'] as int?) ?? 0,
            rejected: (args['rejected'] as int?) ?? 0,
            failed: (args['failed'] as int?) ?? 0,
            corrupt: (args['corrupt'] as int?) ?? 0,
            verified: (args['verified'] as bool?) ?? false,
            kinds: kinds,
            error: args['error'] as String?,
          ));
          break;
      }
      return null;
    });
  }

  static Stream<PackImportProgress> get progressStream {
    _bind();
    return _progressCtrl.stream;
  }

  static Stream<PackImportResult> get doneStream {
    _bind();
    return _doneCtrl.stream;
  }

  /// 选择压缩包（**支持多选**；类别由包内清单自动识别），返回 URI 列表（取消为空列表）
  ///
  /// 2026-12-10（用户要求）：系统文件选择器允许一次勾选多个 zip，Kotlin 侧逐个导入。
  static Future<List<String>> pickZip() async {
    _bind();
    final raw = await _channel.invokeMethod<List<dynamic>>('pickZip');
    if (raw == null) return const <String>[];
    return raw
        .map((e) => e?.toString() ?? '')
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
  }

  /// 开始导入（异步，**按顺序逐个包**）：进度走 [progressStream]，结束走 [doneStream]
  ///
  /// [kind] 默认 [kindAuto]：Android 侧读清单 `kind` 自动判定类别（每个包各自识别）。
  static Future<bool> startImport({
    required List<String> uris,
    required String targetRoot,
    String kind = kindAuto,
  }) async {
    _bind();
    await _channel.invokeMethod<void>('importZips', {
      'uris': uris,
      'kind': kind,
      'targetRoot': targetRoot,
    });
    return true;
  }

  /// 素材自检：按已保存的清单核对已导入文件（存在性 + SHA-256），并按类型分类
  static Future<PackVerifyReport> verifyInstalled({
    required String targetRoot,
  }) async {
    _bind();
    final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'verifyInstalled',
      {'targetRoot': targetRoot},
    );
    final map = raw ?? const <dynamic, dynamic>{};
    final details = (map['details'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList();
    final categories = (map['categories'] as List<dynamic>? ?? const [])
        .whereType<Map<dynamic, dynamic>>()
        .map((m) => PackCategoryReport(
              kind: (m['id'] as String?) ?? '',
              expected: (m['expected'] as int?) ?? 0,
              present: (m['present'] as int?) ?? 0,
              missing: (m['missing'] as int?) ?? 0,
              corrupt: (m['corrupt'] as int?) ?? 0,
            ))
        .toList();
    return PackVerifyReport(
      checked: (map['checked'] as int?) ?? 0,
      ok: (map['ok'] as int?) ?? 0,
      missing: (map['missing'] as int?) ?? 0,
      corrupt: (map['corrupt'] as int?) ?? 0,
      details: details,
      categories: categories,
    );
  }
}
