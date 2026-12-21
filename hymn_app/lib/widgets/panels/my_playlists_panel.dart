import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';

import '../../../models/hymn.dart';
import '../../../models/hymn_ref.dart';
import '../../../models/playlist.dart';
import '../../../models/playlist_sort.dart';
import '../../../services/app_state_service.dart';
import '../../../services/chinese_convert_service.dart';
import '../../../services/log_service.dart';
import '../../app.dart';
import '../playlist_editor_launcher.dart';
import 'left_panel_base.dart';

/// 个人歌单面板：歌单列表（新建/修改/删除）+ 点开歌单展示其诗歌列表
class MyPlaylistsPanel extends LeftPanel {
  const MyPlaylistsPanel({
    super.key,
    required super.audio,
    required super.repo,
    required super.onPlayback,
    super.anchor,
  });

  @override
  State<MyPlaylistsPanel> createState() => _MyPlaylistsPanelState();
}

class _MyPlaylistsPanelState extends LeftPanelState<MyPlaylistsPanel> {
  final ScrollController _listScroll = ScrollController();
  final ScrollController _contentScroll = ScrollController();

  /// 当前选中的歌单与其诗歌列表
  Playlist? _selectedPlaylist;
  List<Hymn> _selectedHymns = const [];
  bool _showContent = false;

  /// 排序状态（2026-12-21 用户要求）：长按诗歌名称 **5 秒**进入，
  /// 右侧出现排序按钮（拖动图标），按住可上下拖动；**只支持单页歌单**。
  bool _sortMode = false;

  /// 长按计时（按下开始计时，松手 / 滑动 / 取消即作废）
  Timer? _sortHoldTimer;
  Offset? _sortHoldOrigin;

  /// 长按排序只在移动端启用（Android 版需求；桌面左栏交互保持原样）
  bool get _sortEnabledPlatform => Platform.isAndroid || Platform.isIOS;

  List<Playlist> get _playlists => repo.getPlaylists();
  String display(String s) => ChineseConvertService.instance.toSimplified(s);

  @override
  void dispose() {
    _sortHoldTimer?.cancel();
    _listScroll.dispose();
    _contentScroll.dispose();
    super.dispose();
  }

  /// 诗歌行渲染：编号 + 标题（来源 = 当前个人歌单）
  ///
  /// 2026-12-21：移动端支持「长按诗歌名称 5 秒进入排序状态」——
  /// 这里用 [Listener] 记录按下时刻起算 5 秒，松手 / 滑动 / 取消即作废
  /// （不会与点击播放、列表滚动冲突）。
  @override
  Widget buildHymnTile(Hymn hymn, int index, List<Hymn> contextList) {
    final isCurrent = currentHymn?.id == hymn.id;
    final tile = Material(
      color: isCurrent ? AppColors.selectedBg : AppColors.sidebarBg,
      child: InkWell(
        onTap: () => playHymn(
          hymn,
          index,
          contextList,
          sourcePlaylistName: _selectedPlaylist?.name,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                width: 3,
                color: isCurrent ? AppColors.primary : Colors.transparent,
              ),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 56,
                child: Text(
                  hymn.hymnNumber,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color:
                        isCurrent ? AppColors.primary : AppColors.textPrimary,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  display(hymn.title),
                  style: TextStyle(
                      fontSize: 13, color: AppColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!_sortEnabledPlatform) return tile;
    return Listener(
      onPointerDown: (e) => _beginSortHold(e.position),
      onPointerMove: (e) {
        final origin = _sortHoldOrigin;
        if (origin != null && (e.position - origin).distance > 12) {
          _cancelSortHold(); // 滑动 = 滚动列表，不进入排序
        }
      },
      onPointerUp: (_) => _cancelSortHold(),
      onPointerCancel: (_) => _cancelSortHold(),
      child: tile,
    );
  }

  // ============ 长按 5 秒排序（2026-12-21） ============

  void _beginSortHold(Offset origin) {
    if (_sortMode) return;
    _cancelSortHold();
    _sortHoldOrigin = origin;
    _sortHoldTimer = Timer(const Duration(milliseconds: kPlaylistSortHoldMs), () {
      _sortHoldTimer = null;
      _sortHoldOrigin = null;
      if (!mounted) return;
      _enterSortMode();
    });
  }

  void _cancelSortHold() {
    _sortHoldTimer?.cancel();
    _sortHoldTimer = null;
    _sortHoldOrigin = null;
  }

  /// 长按满 5 秒：单页歌单 → 进入排序状态；多页歌单 → 小弹窗提示不支持
  void _enterSortMode() {
    if (_sortMode) return;
    final count = _selectedHymns.length;
    if (!canSortPlaylistHymns(count)) {
      LogService.instance.info(
        LogTag.action,
        '个人歌单排序：多页歌单不支持',
        detail: '诗歌数量: $count / 单页上限: $kHymnPageSize',
      );
      _showSortUnsupportedDialog();
      return;
    }
    setState(() => _sortMode = true);
    LogService.instance.info(
      LogTag.action,
      '个人歌单进入排序状态',
      detail: '歌单: ${_selectedPlaylist?.name}\n诗歌数量: $count',
    );
    _showToast('已进入排序状态：按住右侧「☰」按钮拖动调整顺序');
  }

  /// 多页歌单不支持排序的小弹窗
  Future<void> _showSortUnsupportedDialog() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('暂不支持排序'),
        content: const Text('该歌单超过一页（每页 $kHymnPageSize 首），不支持长按排序。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  void _exitSortMode() {
    if (!_sortMode) return;
    setState(() => _sortMode = false);
  }

  /// 排序结果落地：更新内存列表 → 写回数据库 → 同步播放队列顺序
  void _onReorder(int oldIndex, int newIndex) {
    final before = _selectedHymns;
    // 用 Flutter 3.41+ 的 `onReorderItem` 语义（newIndex 已修正为移除后的目标下标）
    final next = reorderItemsTo(before, oldIndex, newIndex);
    var changed = false;
    for (var i = 0; i < next.length && i < before.length; i++) {
      if (next[i].id != before[i].id) {
        changed = true;
        break;
      }
    }
    if (!changed) return;
    setState(() {
      _selectedHymns = next;
      _persistOrder(next);
    });
  }

  /// 把新顺序写回 `playlist_hymn.hymns`，并在「当前播放列表就是这个歌单」时同步队列
  void _persistOrder(List<Hymn> ordered) {
    final pl = _selectedPlaylist;
    if (pl == null) return;
    final refs = <HymnRef>[
      for (final h in ordered) MapEntry(display(h.title), h.hymnNumber),
    ];
    repo.updatePlaylist(pl.id, pl.name, refs);
    final updated = _playlists.where((p) => p.id == pl.id).toList();
    if (updated.isNotEmpty) _selectedPlaylist = updated.first;

    // 同步播放上下文：当前队列正是这个歌单（旧顺序）→ 换成新顺序，保持当前曲目
    final playing = currentHymn;
    final active = currentPlaylist;
    if (playing != null && active.isNotEmpty) {
      final oldNumbers = pl.hymns.map((e) => e.value).toSet();
      final activeNumbers = active.map((h) => h.hymnNumber).toSet();
      final sameSet = oldNumbers.length == activeNumbers.length &&
          oldNumbers.containsAll(activeNumbers);
      if (sameSet) {
        final idx = ordered.indexWhere((h) => h.id == playing.id);
        final fallback = (currentIndex >= 0 && currentIndex < ordered.length)
            ? currentIndex
            : null;
        audio.setPlaylist(ordered, startIndex: idx >= 0 ? idx : fallback);
      }
    }
    LogService.instance.info(
      LogTag.playlist,
      '个人歌单排序已保存',
      detail: '歌单: ${pl.name}\n新顺序: ${ordered.map((h) => h.hymnNumber).join(', ')}',
    );
  }

  void _showToast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// 切歌联动：当前歌曲属于展开的个人歌单时，滚动到可视区域（避开歌单标题栏）。
  @override
  void syncWithPlayback() {
    final hymn = currentHymn;
    if (hymn == null || !_showContent || _selectedPlaylist == null) return;
    final idx = _selectedHymns.indexWhere((h) => h.id == hymn.id);
    if (idx < 0) return;
    scrollCurrentIntoView(_contentScroll, idx, headerHeight: 47);
  }

  /// 按锚点恢复：选中歌单并展开其诗歌列表，滚动到当前诗歌
  ///
  /// 锚点由 `HomeScreen` 在**播放来源变化时实时刷新**，因此「切到别的栏目再切回
  /// 个人歌单」会自动回到当前播放所在的个人歌单（2026-12-06 回归修复）。
  @override
  void restoreSaved(AppState anchor) {
    if (anchor.playlistName.isEmpty) return;
    final pl = _playlists.where((p) => p.name == anchor.playlistName).toList();
    if (pl.isEmpty) return;
    final sel = pl.first;
    final hymns = _buildPlaylistHymns(sel);
    if (hymns.isEmpty) return;
    // 当前播放歌曲优先（G11 口径），锚点索引兜底
    final idx = resolveRestoreIndex(hymns, currentHymn,
        anchorIndex: anchor.playlistIndex);
    final target = idx < 0 ? 0 : idx;
    setState(() {
      _selectedPlaylist = sel;
      _selectedHymns = hymns;
      _showContent = true;
      _sortMode = false;
    });
    // 延后一帧等列表重建后再滚动
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      scrollToCurrent(_contentScroll, target);
    });
  }

  List<Hymn> _buildPlaylistHymns(Playlist pl) {
    final list = <Hymn>[];
    for (final item in pl.hymns) {
      final h = repo.hymnByNumber(item.value.toString());
      if (h != null) list.add(h);
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    if (_showContent && _selectedPlaylist != null) {
      return _buildContent();
    }
    return _buildList();
  }

  /// 歌单列表视图（顶部新建按钮）
  Widget _buildList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 顶部：新建按钮（固定位置，类似搜索框）
        Padding(
          padding: const EdgeInsets.all(8),
          child: SizedBox(
            width: double.infinity,
            child: _newPlaylistButton(),
          ),
        ),
        Divider(height: 1, color: AppColors.divider),
        Expanded(
          child: _playlists.isEmpty
              ? const _EmptyHint(text: '暂无个人歌单')
              : ListView.builder(
                  controller: _listScroll,
                  itemCount: _playlists.length,
                  itemBuilder: (context, i) {
                    final pl = _playlists[i];
                    final selected = _selectedPlaylist?.name == pl.name;
                    return Material(
                      color: selected ? AppColors.selectedBg : AppColors.sidebarBg,
                      child: InkWell(
                        onTap: () {
                          LogService.instance.info(
                            LogTag.action,
                            '打开个人歌单: ${pl.name}',
                            detail: '诗歌数量: ${pl.hymns.length}',
                          );
                          setState(() {
                            _selectedPlaylist = pl;
                            _selectedHymns = _buildPlaylistHymns(pl);
                            _showContent = true;
                            _sortMode = false; // 换歌单：退出排序状态
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            border: Border(
                              left: BorderSide(
                                width: 3,
                                color: selected
                                    ? AppColors.primary
                                    : Colors.transparent,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.queue_music,
                                  size: 18, color: AppColors.textSecondary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  pl.name,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.textPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                '${pl.count}首',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textTertiary),
                              ),
                              // 修改按钮：打开复用弹窗（含删除歌单）
                              IconButton(
                                icon: Icon(Icons.edit_outlined,
                                    size: 16, color: AppColors.textTertiary),
                                tooltip: '修改歌单',
                                onPressed: () => _openEditDialog(pl),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  /// 顶部新建按钮
  Widget _newPlaylistButton() {
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: _openCreateDialog,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add, size: 16, color: Colors.white),
              SizedBox(width: 2),
              Text('新建', style: TextStyle(fontSize: 12, color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }

  /// 歌单诗歌列表视图（排序状态下改为可拖动排序列表）
  Widget _buildContent() {
    final pl = _selectedPlaylist!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, size: 18),
                tooltip: _sortMode ? '完成排序' : '返回歌单列表',
                onPressed: () {
                  if (_sortMode) {
                    _exitSortMode();
                    return;
                  }
                  LogService.instance.info(
                    LogTag.action,
                    '返回歌单列表（关闭歌单内容）',
                  );
                  setState(() => _showContent = false);
                },
              ),
              Expanded(
                child: Text(
                  _sortMode ? '排序：${display(pl.name)}' : display(pl.name),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${_selectedHymns.length}首',
                style: TextStyle(
                    fontSize: 11, color: AppColors.textTertiary),
              ),
              if (_sortMode)
                TextButton(
                  onPressed: _exitSortMode,
                  child: const Text('完成'),
                ),
            ],
          ),
        ),
        Divider(height: 1, color: AppColors.divider),
        if (_sortMode)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text(
              '按住右侧「☰」拖动可上下调整顺序，顺序自动保存',
              style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
            ),
          ),
        Expanded(
          child: _selectedHymns.isEmpty
              ? const _EmptyHint(text: '暂无诗歌')
              : (_sortMode
                  ? _buildSortList()
                  : ListView.builder(
                      controller: _contentScroll,
                      itemCount: _selectedHymns.length,
                      itemBuilder: (context, index) => buildHymnTile(
                          _selectedHymns[index], index, _selectedHymns),
                    )),
        ),
      ],
    );
  }

  /// 排序状态下的可拖动列表：右侧出现排序按钮（按住即可上下拖动）
  Widget _buildSortList() {
    return ReorderableListView.builder(
      // 默认拖动把手只在桌面/长按整行触发 —— 这里统一用**右侧固定按钮**
      // （[ReorderableDragStartListener]）作为唯一的拖动入口。
      buildDefaultDragHandles: false,
      padding: EdgeInsets.zero,
      itemCount: _selectedHymns.length,
      onReorderItem: _onReorder,
      itemBuilder: (context, index) {
        final hymn = _selectedHymns[index];
        final isCurrent = currentHymn?.id == hymn.id;
        return Material(
          key: ValueKey('playlist-sort-${hymn.id}'),
          color: isCurrent ? AppColors.selectedBg : AppColors.sidebarBg,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  width: 3,
                  color: isCurrent ? AppColors.primary : Colors.transparent,
                ),
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 56,
                  child: Text(
                    hymn.hymnNumber,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color:
                          isCurrent ? AppColors.primary : AppColors.textPrimary,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    display(hymn.title),
                    style: TextStyle(
                        fontSize: 13, color: AppColors.textPrimary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 6),
                    child: Icon(
                      Icons.drag_handle,
                      size: 20,
                      color: AppColors.textSecondary,
                      semanticLabel: '拖动排序',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 编辑保存后同步播放上下文：
  /// 若当前播放列表正是被编辑的歌单（旧顺序），用新顺序更新 AudioService，
  /// 并保持当前歌曲位置——之后「下一首/上一首」立即按新顺序切换。
  void _syncEditedPlaylist(Playlist oldPl, Playlist newPl) {
    final hymn = currentHymn;
    if (hymn == null) return;
    // 当前歌曲必须属于该歌单（新列表）
    final newIdx = _selectedHymns.indexWhere((h) => h.id == hymn.id);
    if (newIdx < 0) return;
    final active = currentPlaylist;
    if (active.isEmpty) return;
    // 判断 active 是否就是被编辑歌单的旧列表：等长 + 编号集合一致
    final oldNumbers = oldPl.hymns.map((e) => e.value.toString()).toSet();
    final activeNumbers = active.map((h) => h.hymnNumber).toSet();
    if (oldNumbers.length != activeNumbers.length) return;
    if (!oldNumbers.containsAll(activeNumbers)) return;
    // 同一歌单 → 用新顺序同步 AudioService，保持当前歌曲位置
    audio.setPlaylist(_selectedHymns, startIndex: newIdx);
  }

  Future<void> _openCreateDialog() async {
    LogService.instance.info(LogTag.action, '打开「新建歌单」弹窗');
    // 手机全屏 / 桌面弹窗统一入口（§3.1.9）
    final result = await showPlaylistEditor(context, repo);
    LogService.instance.info(
      LogTag.playlist,
      '「新建歌单」弹窗关闭',
      detail: '结果: ${result ?? '取消'}',
    );
    if (result == 'create' && mounted) {
      setState(() {
        _selectedPlaylist = null;
        _selectedHymns = const [];
        _showContent = false;
        _sortMode = false;
      });
    }
  }

  Future<void> _openEditDialog(Playlist pl) async {
    LogService.instance.info(
      LogTag.action,
      '打开「修改歌单」弹窗',
      detail: '歌单ID: ${pl.id}\n歌单名称: ${pl.name}',
    );
    final result = await showPlaylistEditor(context, repo, existing: pl);
    if (!mounted) return;
    LogService.instance.info(
      LogTag.playlist,
      '「修改歌单」弹窗关闭',
      detail: '歌单ID: ${pl.id}\n结果: ${result ?? '取消'}',
    );
    if (result == 'save') {
      setState(() {
        _sortMode = false; // 编辑后成员可能变化：退出排序状态重新判定
        // 若正在展示该歌单内容，刷新选中歌单
        if (_selectedPlaylist?.id == pl.id) {
          final updated = _playlists.where((p) => p.id == pl.id).toList();
          _selectedPlaylist = updated.isNotEmpty ? updated.first : null;
          if (_selectedPlaylist != null) {
            _selectedHymns = _buildPlaylistHymns(_selectedPlaylist!);
            // 同步播放上下文：若当前播放列表正是这个歌单（旧列表），
            // 用新顺序更新 AudioService 播放列表，并保持当前歌曲位置，
            // 使「下一首/上一首」立即按新顺序切换。
            _syncEditedPlaylist(pl, _selectedPlaylist!);
          }
        }
      });
    } else if (result == 'delete') {
      // I14：真正删除数据库记录（此前只清空 UI 选中态，歌单仍留在数据库中）
      repo.deletePlaylist(pl.id);
      setState(() {
        if (_selectedPlaylist?.id == pl.id) {
          _selectedPlaylist = null;
          _selectedHymns = const [];
          _showContent = false;
          _sortMode = false;
        }
      });
    }
  }
}

class _EmptyHint extends StatelessWidget {
  final String text;
  const _EmptyHint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.music_off, size: 48, color: AppColors.textTertiary),
          const SizedBox(height: 12),
          Text(text,
              style: TextStyle(
                  fontSize: 14, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
