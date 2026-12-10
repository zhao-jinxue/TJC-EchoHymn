import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../app.dart';
import '../app_feature.dart';
import '../generated/app_version.dart';
import '../models/hymn.dart';
import '../platform/pack_import.dart';
import '../services/app_paths.dart';
import '../services/chinese_convert_service.dart';
import '../services/log_service.dart';
import '../services/media_capability_probe.dart';
import '../theme/app_fonts.dart';
import '../theme/app_palette.dart';
import '../theme/score_display_prefs.dart';
import '../widgets/manual_launcher.dart';
import '../widgets/user_manual_dialog.dart';

/// 设置页（`ANDROID_PLAN §3.1.7` / 确认单 3.1.7）
///
/// 决策：Android 把**配色 / 字号 / 播放选项 / 用户手册**集中到**一个全屏设置页**
/// （顶栏 `⋮` → 设置）。**点选即生效，没有"保存"按钮** —— 与 Windows 标题栏
/// 调色盘 / 字号按钮的即时生效语义一致；持久化由调用方写回 `state.json`。
///
/// 分组：外观（配色 / 字号）· 实时预览 · 播放 · 帮助 · 关于。
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.previewHymn,
    required this.audioVersion,
    required this.onAudioVersionChanged,
    required this.onSaveState,
  });

  /// 预览用的诗歌（当前播放/选中；null 时显示占位文案）
  final Hymn? previewHymn;

  /// 当前默认音频版本（`鋼琴版` / `人聲版`）
  final String audioVersion;

  final ValueChanged<String> onAudioVersionChanged;

  /// 让调用方把当前状态写回 `state.json`（配色 / 字号 / 版本变了就落盘）
  final VoidCallback onSaveState;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lyricsBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context),
            Divider(height: 1, color: AppColors.divider),
            Expanded(
              // 监听「导入完成」信号：导入后本页分组（播放/素材文案）立即按新能力刷新
              child: ValueListenableBuilder<int>(
                valueListenable: MediaCapabilityProbe.importTick,
                builder: (context, _, __) => ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    _buildAppearanceSection(),
                    _buildDisplaySection(),
                    _buildPreviewSection(context),
                    // 无音频版（lite）没有播放能力 → 不显示「播放」分组（§3.1.15）
                    if (kHasAudio) _buildPlaybackSection(),
                    // 素材导入（SAF；仅 Android 且有音频能力的变体才有意义，
                    // 但 lite 也需要扫描图 → 全部 Android 变体都显示）
                    if (Platform.isAndroid) const _DataToolsSection(),
                    _buildHelpSection(context),
                    _buildAboutSection(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- 顶栏 56：← / 设置 / 完成 ----------
  Widget _buildTopBar(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          IconButton(
            iconSize: 24,
            tooltip: '返回',
            icon: Icon(Icons.arrow_back, color: AppColors.textPrimary),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Text(
              '设置',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: Text(
              '完成',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  // ---------- 分组标题（40dp，13sp 二级色）----------
  Widget _sectionTitle(String title) {
    return SizedBox(
      height: 40,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _divider() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Divider(height: 1, color: AppColors.divider),
      );

  // ---------- 外观（配色 / 字号）----------
  Widget _buildAppearanceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('外观'),
        _rowLabel('配色'),
        SizedBox(
          height: 32,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: kThemes.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final p = kThemes[i];
              return _chip(
                label: p.name,
                active: ThemeController.instance.current.id == p.id,
                onTap: () {
                  ThemeController.instance.switchTo(p);
                  LogService.instance
                      .info(LogTag.action, '设置页切换配色：${p.name}');
                  onSaveState();
                },
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        _rowLabel('字号'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              // 手机只显示 3 档（标准/大/特大；2026-10-25 用户要求档间差异温和）
              for (final l in FontSizeLevel.values.take(3))
                _chip(
                  label: _fontLabel(l),
                  active: FontScaleController.instance.current.id == l.id,
                  onTap: () {
                    FontScaleController.instance.switchTo(l);
                    LogService.instance
                        .info(LogTag.action, '设置页切换字号：${_fontLabel(l)}');
                    onSaveState();
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _divider(),
      ],
    );
  }

  /// 字号档位文案（§3.1.7：标准 / 大 / 特大 / 最大）
  String _fontLabel(FontSizeLevel l) => switch (l) {
        FontSizeLevel.normal => '标准',
        FontSizeLevel.medium => '大',
        FontSizeLevel.large => '特大',
        FontSizeLevel.xlarge => '最大',
      };

  Widget _rowLabel(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Text(
          text,
          style: TextStyle(fontSize: 14, color: AppColors.textPrimary),
        ),
      );

  Widget _chip({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Material(
      color: active ? AppColors.primary : AppColors.controlBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: active ? Colors.transparent : AppColors.controlBorder,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: active ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  /// 一行等宽 chip 组（2026-12-10 用户要求）
  ///
  /// 原先用 `Wrap(spacing: 8)`：412dp 手机上「深色下谱面显示」的 3 个选项会挤成
  /// 上中下三行、「默认音频版本」的 2 个也会换行。改为 `Row + Expanded(等宽) + 8dp 间距`：
  /// **始终一行**、按钮等宽、间距一致；文案只有 2~3 字，不会溢出。
  /// （字号档位仍保留 `Wrap` —— 其文案更宽且属"允许换行"的一组。）
  Widget _chipRow(List<Widget> chips) {
    final children = <Widget>[];
    for (var i = 0; i < chips.length; i++) {
      if (i > 0) children.add(const SizedBox(width: 8));
      children.add(Expanded(child: chips[i]));
    }
    return Row(children: children);
  }

  // ---------- 显示（深色下谱面，§3.10）----------
  Widget _buildDisplaySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('显示'),
        _rowLabel('深色下谱面显示'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _chipRow([
            for (final m in ScoreDisplayPrefs.modes)
              _chip(
                label: ScoreDisplayPrefs.labelOf(m),
                active: ScoreDisplayPrefs.instance.mode == m,
                onTap: () {
                  ScoreDisplayPrefs.instance.set(m);
                  LogService.instance.info(
                    LogTag.action,
                    '设置页切换谱面显示：${ScoreDisplayPrefs.labelOf(m)}',
                  );
                  onSaveState();
                },
              ),
          ]),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '仅深色配色下生效：暗化 = 原色 + 20% 黑遮罩（默认）；反色为实验项',
            style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
          ),
        ),
        const SizedBox(height: 16),
        _divider(),
      ],
    );
  }

  // ---------- 实时预览（200dp 卡片；按 0.55 缩放，用真实配色/字号令牌）----------
  Widget _buildPreviewSection(BuildContext context) {
    final hymn = previewHymn;
    final scale = 0.55 * AppFonts.scale;
    final cardW = MediaQuery.sizeOf(context).width;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('实时预览（改动立即生效）'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            height: 200,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.playBarBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.controlBorder),
            ),
            child: hymn == null
                ? Center(
                    child: Text(
                      '暂无预览（先选一首诗歌）',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.textTertiary),
                    ),
                  )
                : ClipRect(
                    child: Transform.scale(
                      scale: scale,
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                        width: cardW / scale,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '第 ${hymn.hymnNumber} 首《'
                                '${ChineseConvertService.instance.toSimplified(hymn.title)}》',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                ChineseConvertService.instance.toSimplified(
                                  hymn.verses.isNotEmpty
                                      ? hymn.verses.first
                                      : '',
                                ),
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  height: 1.8,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '预览按 0.55 缩放渲染，使用当前配色与字号令牌（非另画一套假预览）',
            style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
          ),
        ),
        const SizedBox(height: 16),
        _divider(),
      ],
    );
  }

  // ---------- 播放 ----------
  Widget _buildPlaybackSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('播放'),
        _rowLabel('默认音频版本'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _chipRow([
            for (final v in const ['鋼琴版', '人聲版'])
              _chip(
                label: v,
                active: audioVersion == v,
                onTap: () {
                  onAudioVersionChanged(v);
                  LogService.instance
                      .info(LogTag.action, '设置页切换默认音频版本：$v');
                  onSaveState();
                },
              ),
          ]),
        ),
        const SizedBox(height: 12),
        // NG-6 方案 A（2026-12-01）：这两项能力**没有开关**，播放时自动生效
        // （前台服务 + 通知卡片见 main.dart 的 AudioServiceConfig；常亮见
        // AudioService._applyAndroidAudioContext 的 stayAwake=true）
        // → 不再画置灰的假 Switch，只用只读行说明实态。
        _autoRow(
          title: '后台播放 / 媒体通知',
          subtitle: '播放时自动启用（前台服务 + 通知卡片）',
        ),
        _autoRow(
          title: '屏幕常亮（歌词 / 谱面页）',
          subtitle: '播放时自动常亮',
        ),
        const SizedBox(height: 8),
        _divider(),
      ],
    );
  }

  /// 只读信息行（NG-6 方案 A）：该能力没有开关 → 不渲染 Switch，只说明实态。
  Widget _autoRow({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 14, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }

  // 「数据导入 / 素材自检」整组已抽到文件末尾的 `_DataToolsSection`（stateful，
  // 需要存「自检进行中」状态来禁用按钮、展示等待态）。

  // 「数据导入」实现已移至 `_DataToolsSectionState._startImport`（文件末尾）。

  // 素材自检实现同样在 `_DataToolsSectionState._verify`（文件末尾）。

  // ---------- 帮助 ----------
  Widget _buildHelpSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('帮助'),
        SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '用户手册',
                    style: TextStyle(fontSize: 14, color: AppColors.textPrimary),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    LogService.instance.info(LogTag.action, '设置页打开用户手册');
                    showManualPage(context);
                  },
                  child: const Text('打开'),
                ),
              ],
            ),
          ),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: ManualPrefs.instance.showOnStartNotifier,
          builder: (context, on, _) => SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '启动时显示手册',
                      style:
                          TextStyle(fontSize: 14, color: AppColors.textPrimary),
                    ),
                  ),
                  Switch(
                    value: on,
                    onChanged: (v) {
                      ManualPrefs.instance.set(v);
                      onSaveState();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _divider(),
      ],
    );
  }

  // ---------- 关于 ----------
  Widget _buildAboutSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('关于'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 版本号来自 pubspec 单源（tools/gen_app_version.ps1 生成），禁止再硬编码
              Text(
                'EchoHymn · 聆听赞美诗   v$kAppVersion（build $kAppBuild）',
                style: TextStyle(fontSize: 14, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              // 形态（I06 口径）：运行时能力检测优先（lite=读谱版 / piano / vocal / full）
              // 本页整体在 MediaCapabilityProbe.importTick 的 ValueListenableBuilder 内 → 导入后即时刷新
              Text(
                '形态：${kAudioVariant.displayName}（${kAudioVariant.id}）'
                '${kHasAudio ? '' : ' · 无播放功能'}',
                style: TextStyle(fontSize: 14, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                '数据来源与致谢：《生命诗歌》诗歌数据与音频；简谱/五线谱扫描图与网格'
                '由第三方 TJC APK 逆向复原，仅用于个人学习与敬拜。',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}


/// 数据包（zip）导入进度：`packDone` 到达后自动关闭
///
/// 2026-12-10（用户要求）：支持**多选**多个包 → 标题显示总包数，
/// 进度行显示「第 i / n 个包：已处理 …」。
class _PackProgressDialog extends StatefulWidget {
  const _PackProgressDialog({this.packCount = 1});

  /// 本次选了几个包（>1 时显示包序号）
  final int packCount;

  @override
  State<_PackProgressDialog> createState() => _PackProgressDialogState();
}

class _PackProgressDialogState extends State<_PackProgressDialog> {
  StreamSubscription<PackImportResult>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = PackImport.doneStream.listen((result) {
      if (!mounted) return;
      // 用 `pop` 而非 `maybePop`：本弹窗包在 `PopScope(canPop: false)` 里，
      // `maybePop` 会因 `popDisposition == doNotPop` 直接返回 → 弹窗永不关闭（NG-3，3/3 复现）；
      // `pop` 不受 `canPop` 限制，`PopScope` 仍能挡住返回键。
      Navigator.of(context).pop(result);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(widget.packCount > 1
            ? '正在导入数据包（共 ${widget.packCount} 个）'
            : '正在导入数据包'),
        content: StreamBuilder<PackImportProgress>(
          stream: PackImport.progressStream,
          builder: (context, snap) {
            final p = snap.data;
            final multi = (p?.packCount ?? widget.packCount) > 1;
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
                          '已处理 ${p.processed} 个（导入 ${p.accepted} / 规则外丢弃 ${p.rejected}'
                          '${p.corrupt > 0 ? ' / 校验失败 ${p.corrupt}' : ''}）',
                ),
                const SizedBox(height: 6),
                Text(
                  '规则外的文件会被丢弃，不会写入存储。',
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



/// 数据分组（Android）：「数据导入」+「素材自检」
///
/// **2026-12-09（用户要求）**：素材多时自检耗时可达数十秒到数分钟，而原实现按钮
/// 一直可点 → 用户会重复点击、触发**多次并发自检**。现在：
/// - 点一次即进入**等待态**：按钮禁用（文案变「自检中…」）+ 行内旋转小圈 + 模态进度框；
/// - 逻辑层 `_verifying` 守卫做双保险（即使误触也只跑一次）；
/// - 进度框 `PopScope(canPop:false)`，结束后由代码关闭，再弹结果（按类型**无序列表**）。
///
/// 之所以抽成 StatefulWidget：`SettingsPage` 是 Stateless，无处存「进行中」状态。
class _DataToolsSection extends StatefulWidget {
  const _DataToolsSection();

  @override
  State<_DataToolsSection> createState() => _DataToolsSectionState();
}

class _DataToolsSectionState extends State<_DataToolsSection> {
  /// 自检进行中（禁用按钮 + 防重复触发）
  bool _verifying = false;

  /// 导入进行中（与自检互斥，避免两条重活并发）
  bool _importing = false;

  bool get _busy => _verifying || _importing;

  Widget _sectionTitle(String title) => SizedBox(
        height: 40,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('数据'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '安装包附带三类压缩文件：扫描图 / 人声 / 钢琴。'
            '点「数据导入」选择任意一个压缩文件即可 —— 程序会自动识别类型，'
            '只导入符合既有目录与文件名规则的文件（规则外一律丢弃、不写入存储），'
            '同名文件直接覆盖。导入完成后界面自动更新，无需重启。',
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppColors.textTertiary,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : _startImport,
                  child: const Text('数据导入'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  // 自检中按钮禁用（不可再触发）；文案给出进行中语义
                  onPressed: _busy ? null : _verify,
                  child: Text(_verifying ? '自检中…' : '素材自检'),
                ),
              ),
            ],
          ),
        ),
        if (_verifying) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '正在逐文件核对，请稍候（无需再次点击）',
                    style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Divider(height: 1, color: AppColors.divider),
        ),
      ],
    );
  }

  /// 选择压缩包 → 流式导入（**类别自动识别**，规则外丢弃）→ 提示结果
  Future<void> _startImport() async {
    if (_busy) return;
    final target = AppPaths.dataRoot;
    if (target == null || target.isEmpty) {
      LogService.instance.warning(LogTag.action, '数据导入：数据根目录未就绪');
      return;
    }
    final uris = await PackImport.pickZip();
    if (uris.isEmpty) {
      LogService.instance.info(LogTag.action, '数据导入：用户取消');
      return;
    }
    // 2026-12-10（用户要求）：支持**多选**多个包，按顺序逐个导入
    LogService.instance.info(
      LogTag.action,
      '数据导入开始（多选 ${uris.length} 个包，类别自动识别）',
    );
    if (!mounted) return;
    setState(() => _importing = true);
    StreamSubscription<PackImportResult>? sub;
    sub = PackImport.doneStream.listen((r) async {
      await sub?.cancel();
      // 类别由包内清单 `kind` 决定（多选时可能有多类；未识别时文案退化为「数据」）
      final label = r.kindLabel;
      LogService.instance.info(
        LogTag.action,
        '数据导入结束：$label',
        detail: '包数 ${uris.length} / 类别 '
            '${r.kinds.isEmpty ? '（未识别）' : r.kinds.join('+')} / 导入 ${r.accepted} / '
            '规则外丢弃 ${r.rejected} / 失败 ${r.failed}'
            '${r.error == null ? '' : ' / 错误 ${r.error}'}',
      );
      // 免重启刷新：通知主页重新检测能力（模式按钮 / 播放条 / 语义即时更新）；
      // 本页由 ValueListenableBuilder 监听同一信号自动重建。
      MediaCapabilityProbe.importTick.value++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(importSummaryText(r, packCount: uris.length))),
      );
    });
    try {
      await PackImport.startImport(uris: uris, targetRoot: target);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _PackProgressDialog(packCount: uris.length),
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  /// 素材自检：**单次进入**（等待态）→ 全量核对 → 关进度框 → 显示无序列表结果
  Future<void> _verify() async {
    if (_verifying) return; // 双保险：逻辑层挡住重复触发
    final root = AppPaths.dataRoot;
    if (root == null || root.isEmpty) return;
    setState(() => _verifying = true);
    LogService.instance.info(LogTag.action, '素材自检开始（等待态：按钮已禁用）');
    final watch = Stopwatch()..start();
    // 先弹进度框（不 await：稍后由代码 pop 关闭）
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _VerifyProgressDialog(),
    );
    PackVerifyReport? report;
    String? error;
    try {
      report = await PackImport.verifyInstalled(targetRoot: root);
    } catch (e) {
      error = e.toString();
    }
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop(); // 关进度框
    setState(() => _verifying = false);
    LogService.instance.info(
      LogTag.action,
      '素材自检结束',
      detail: '耗时 ${watch.elapsed.inSeconds}s / 错误 ${error ?? '无'}'
          '${report == null ? '' : ' / 已校验 ${report.checked} 个、'
              '正常 ${report.ok}、缺失 ${report.missing}、损坏 ${report.corrupt}'}',
    );
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('素材自检失败：$error')),
      );
      return;
    }
    final done = report;
    if (done == null) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _VerifyResultDialog(report: done),
    );
  }
}

/// 自检等待框：**旋转指示** + 说明；不可关闭（避免"自检没跑完就点掉"的错觉）
///
/// 2026-12-09（用户要求）：点一次后立即进入这个等待态，屏幕不再可重复触发自检。
class _VerifyProgressDialog extends StatelessWidget {
  const _VerifyProgressDialog();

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
              '核对每个文件是否在位、SHA-256 是否与导入清单一致。'
              '素材越多耗时越久（全量约 1900 个文件，可能需要数分钟），期间请勿退出应用。',
              style: TextStyle(fontSize: 12, height: 1.5),
            ),
          ],
        ),
        actions: [],
      ),
    );
  }
}

/// 自检结果：总量 + 按类型**无序列表**（每类型多行：是什么 / 完整·现有·缺失·损坏 / 状态结论）
///
/// 2026-12-09（用户要求）：不再一行挤一类；并解释「完整」的含义，内容更丰富。
class _VerifyResultDialog extends StatelessWidget {
  const _VerifyResultDialog({required this.report});

  final PackVerifyReport report;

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
            Text('正常 ${report.ok} / 缺失 ${report.missing} / 损坏 ${report.corrupt}'),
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
                '「完整」= 完整版数据包中该类型应有的文件总数；'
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
                Text(
                  c.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  c.detailLine,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '状态：${c.statusLine}',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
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
