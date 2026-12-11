import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../platform/desktop_pack_import.dart';
import '../platform/pack_import.dart';
import '../services/log_service.dart';
import '../services/media_capability_probe.dart';
import 'pack_verify_result_dialog.dart';

/// Windows 桌面「数据导入 / 素材自检」流程（入口：**用户手册弹窗底部**两个按钮）
///
/// 与 Android 设置页「数据」分组**同一套语义与文案**（`importSummaryText` /
/// `PackVerifyResultDialog`），差别只在包来源与核对方式：
/// - 包来源：安装包投放到 `%LOCALAPPDATA%\EchoHymn\packs\*.zip`（直接选中即可，无需文件选择器）
/// - 核对方式：清单 `bytes`（**存在性 + 字节数**），不做 SHA-256（素材 2.8 GB，全量哈希太慢）
class DesktopDataTools {
  DesktopDataTools._();

  /// 「数据导入」：选包 → `tar.exe` 解压到用户素材根 → 写 `pack_manifests` → SnackBar 三态
  static Future<void> importFlow(BuildContext context) async {
    final target = DesktopPackImport.writableRoot;
    if (target == null || target.isEmpty) {
      LogService.instance.warning(LogTag.action, '数据导入：素材目录未就绪');
      _snack(context, '数据导入不可用：素材目录未就绪');
      return;
    }
    final packs = DesktopPackImport.listPacks(manifestsRoot: target);
    if (packs.isEmpty) {
      LogService.instance.info(LogTag.action, '数据导入：未找到数据包',
          detail: DesktopPackImport.packsRoot);
      await showDialog<void>(
        context: context,
        builder: (_) => const _NoPacksDialog(),
      );
      return;
    }
    final selected = await showDialog<List<DesktopPack>>(
      context: context,
      builder: (_) => _PackPickerDialog(packs: packs),
    );
    if (selected == null || selected.isEmpty) {
      LogService.instance.info(LogTag.action, '数据导入：用户取消');
      return;
    }
    LogService.instance.info(
      LogTag.action,
      '数据导入开始（桌面：选中 ${selected.length} 个包）',
      detail: selected.map((p) => p.fileName).join('、'),
    );

    final progress = ValueNotifier<PackImportProgress?>(null);
    if (!context.mounted) return;
    final dialogFuture = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DesktopImportProgressDialog(
        progress: progress,
        packCount: selected.length,
      ),
    );
    PackImportResult result;
    try {
      result = await DesktopPackImport.importPacks(
        packs: selected,
        targetRoot: target,
        onProgress: (p) => progress.value = p,
      );
    } catch (e) {
      result = PackImportResult(
        accepted: 0,
        rejected: 0,
        failed: 1,
        error: '$e',
      );
    }
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop(); // 关进度框
    unawaited(dialogFuture);
    progress.dispose();

    LogService.instance.info(
      LogTag.action,
      '数据导入结束：${result.kindLabel}',
      detail: '包数 ${selected.length} / 类别 '
          '${result.kinds.isEmpty ? '（未识别）' : result.kinds.join('+')} / '
          '导入 ${result.accepted} / 规则外丢弃 ${result.rejected} / '
          '失败 ${result.failed}'
          '${result.error == null ? '' : ' / 错误 ${result.error}'}',
    );
    // 免重启刷新：主页重新探测素材能力（模式按钮 / 播放条即时更新，与 Android 一致）
    MediaCapabilityProbe.importTick.value++;
    _snack(
      context,
      importSummaryText(result, packCount: selected.length),
    );
  }

  /// 「素材自检」：读 `pack_manifests` → 存在性 + 字节数核对 → 按类型无序列表
  static Future<void> verifyFlow(BuildContext context) async {
    final roots = DesktopPackImport.assetRoots();
    if (roots.isEmpty) {
      LogService.instance.warning(LogTag.action, '素材自检：素材目录未就绪');
      _snack(context, '素材自检不可用：素材目录未就绪');
      return;
    }
    LogService.instance.info(
      LogTag.action,
      '素材自检开始（桌面：存在性 + 字节数）',
      detail: roots.join('\n'),
    );
    final watch = Stopwatch()..start();
    if (!context.mounted) return;
    final dialogFuture = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DesktopVerifyProgressDialog(),
    );
    PackVerifyReport? report;
    String? error;
    try {
      report = await DesktopPackImport.verifyInstalled(roots: roots);
    } catch (e) {
      error = '$e';
    }
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop(); // 关等待框
    unawaited(dialogFuture);
    LogService.instance.info(
      LogTag.action,
      '素材自检结束',
      detail: '耗时 ${watch.elapsed.inMilliseconds}ms / 错误 ${error ?? '无'}'
          '${report == null ? '' : ' / 已校验 ${report.checked} 个、'
              '正常 ${report.ok}、缺失 ${report.missing}、损坏 ${report.corrupt}'}',
    );
    if (error != null) {
      _snack(context, '素材自检失败：$error');
      return;
    }
    final done = report;
    if (done == null) return;
    await showDialog<void>(
      context: context,
      builder: (_) => PackVerifyResultDialog(
        report: done,
        note: '核对方式：按导入清单逐文件核对存在性与字节数（不做 SHA-256）',
      ),
    );
  }

  static void _snack(BuildContext context, String text) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

/// 没有找到数据包：告诉用户包应该放在哪里
class _NoPacksDialog extends StatelessWidget {
  const _NoPacksDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('数据导入'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('没有找到可导入的数据包。'),
          const SizedBox(height: 8),
          Text(
            '请把数据包（.zip）放到下面的目录，然后再点一次「数据导入」：',
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          SelectableText(
            DesktopPackImport.packsRoot,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '数据包共 5 个：扫描图 1 个、钢琴音频 2 个、人声音频 2 个。',
            style: TextStyle(
              fontSize: 11,
              height: 1.5,
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('知道了'),
        ),
      ],
    );
  }
}

/// 选包：列出 `packs` 目录下的 zip（已导入过的默认不勾选）
class _PackPickerDialog extends StatefulWidget {
  const _PackPickerDialog({required this.packs});

  final List<DesktopPack> packs;

  @override
  State<_PackPickerDialog> createState() => _PackPickerDialogState();
}

class _PackPickerDialogState extends State<_PackPickerDialog> {
  late final Set<String> _selected = {
    // 未导入过的包默认勾选；全部已导入时默认全不选（避免误触重复解压 2.8 GB）
    for (final p in widget.packs)
      if (!p.imported) p.path,
  };

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('数据导入'),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '勾选要导入的数据包（已导入过的默认不勾选；重导会覆盖同名文件）。',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.packs.length,
                itemBuilder: (context, i) {
                  final pack = widget.packs[i];
                  final checked = _selected.contains(pack.path);
                  return CheckboxListTile(
                    dense: true,
                    value: checked,
                    activeColor: AppColors.primary,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      pack.fileName,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      '${pack.sizeLabel}'
                      '${pack.imported ? ' · 已导入过（重导会覆盖同名文件）' : ''}',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    onChanged: (v) => setState(() {
                      if (v ?? false) {
                        _selected.add(pack.path);
                      } else {
                        _selected.remove(pack.path);
                      }
                    }),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: _selected.isEmpty
              ? null
              : () => Navigator.of(context).pop(
                    widget.packs
                        .where((p) => _selected.contains(p.path))
                        .toList(growable: false),
                  ),
          child: const Text('开始导入'),
        ),
      ],
    );
  }
}


/// 导入进度框：显示「第 i / N 个包：已处理 …」（不可关闭，导入结束由代码关闭）
class _DesktopImportProgressDialog extends StatelessWidget {
  const _DesktopImportProgressDialog({
    required this.progress,
    required this.packCount,
  });

  final ValueNotifier<PackImportProgress?> progress;
  final int packCount;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(packCount > 1 ? '正在导入数据包（共 $packCount 个）' : '正在导入数据包'),
        content: ValueListenableBuilder<PackImportProgress?>(
          valueListenable: progress,
          builder: (context, p, _) {
            final multi = (p?.packCount ?? packCount) > 1;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LinearProgressIndicator(),
                const SizedBox(height: 12),
                Text(
                  p == null
                      ? '正在读取压缩包…'
                      : '${multi ? '${p.packLabel}：' : ''}'
                          '已处理 ${p.processed} 个（导入 ${p.accepted}'
                          '${p.rejected > 0 ? ' / 规则外丢弃 ${p.rejected}' : ''}）',
                ),
                const SizedBox(height: 6),
                Text(
                  '解压与写入需要一些时间（单个包最大 600 MB），期间请勿退出应用。',
                  style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 自检等待框：旋转指示 + 说明；不可关闭（避免「没跑完就点掉」的错觉）
class _DesktopVerifyProgressDialog extends StatelessWidget {
  const _DesktopVerifyProgressDialog();

  @override
  Widget build(BuildContext context) {
    return const PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text('素材自检'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                SizedBox(width: 14),
                Expanded(child: Text('正在逐文件核对，请稍候…')),
              ],
            ),
            SizedBox(height: 12),
            Text(
              '核对每个文件是否在位、字节数是否与导入清单一致。'
              '素材越多耗时越久（全量约 2.8 GB），期间请勿退出应用。',
              style: TextStyle(fontSize: 12, height: 1.5),
            ),
          ],
        ),
        actions: [],
      ),
    );
  }
}

