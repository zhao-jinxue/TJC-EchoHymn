import 'package:flutter/material.dart';

import '../app.dart';
import '../platform/pack_import.dart';

/// 素材自检结果弹窗：总量 + 按类型**无序列表**（每类型多行：是什么 / 完整·现有·缺失·损坏 / 状态结论）
///
/// 2026-12-09（用户要求）：不再一行挤一类；并解释「完整」的含义，内容更丰富。
/// 2026-12-11：从设置页私有实现抽成公用组件 —— Android（SHA-256 逐文件）与
/// Windows（存在性 + 字节数）**共用同一套结果文案**，只通过 [note] 说明核对方式差异。
class PackVerifyResultDialog extends StatelessWidget {
  const PackVerifyResultDialog({super.key, required this.report, this.note});

  final PackVerifyReport report;

  /// 核对方式说明（Android：逐文件 SHA-256；Windows：存在性 + 字节数）
  final String? note;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('素材自检'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('已校验 ${report.checked} 个文件'),
            const SizedBox(height: 6),
            Text(
                '正常 ${report.ok} / 缺失 ${report.missing} / 损坏 ${report.corrupt}'),
            if (note != null && note!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                note!,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.5,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
            if (report.checked == 0) ...[
              const SizedBox(height: 8),
              Text(
                '暂无导入记录（只有通过本应用导入的包才有校验清单）',
                style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
              ),
            ],
            if (report.categories.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                '按类型',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '「完整」= 该类型数据包里的文件总数（含缺口互补的替代音源）；'
                '「现有」= 本机实际存在的文件数（括号内为覆盖比例）。',
                style: TextStyle(
                  fontSize: 11,
                  height: 1.5,
                  color: AppColors.textTertiary,
                ),
              ),
              ...report.categories.map(_bullet),
            ],
            if (report.details.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                '明细（前 20 条）',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              ...report.details.map(
                (line) => Text(
                  line,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
      ],
    );
  }

  /// 单条无序列表项：`• 标题` + 明细行 + 状态行（多行，不挤成一行）
  Widget _bullet(PackCategoryReport c) {
    final statusColor = c.notImported
        ? AppColors.textTertiary
        : (c.healthy ? AppColors.success : AppColors.danger);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '•',
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 首行：类型（短横线括号，紧凑）
                Text(
                  c.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                // 以下三行统一缩进，形成「标题 + 明细」的层级
                const SizedBox(height: 3),
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: Text(
                    c.coverageLine,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: Text(
                    c.integrityLine,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 1),
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: Text(
                    '状态:${c.statusLine}',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
