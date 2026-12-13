import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qr_toolkit/features/collection/views/collections_view.dart';
import 'package:qr_toolkit/features/collection/views/widgets/collection_widgets.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/app_input.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/scan_item.dart';
import '../../main/controllers/main_controller.dart';
import '../../scanner/views/widgets/result_parts.dart';
import '../../vault/views/vault_view.dart';
import '../controllers/history_controller.dart';
import 'history_detail_view.dart';
import 'widgets/scan_list_tile.dart';

enum _Menu { select, exportAll, exportSelected }

class HistoryView extends StatelessWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(HistoryController());
    // Back first leaves select mode, then leaves the screen.
    return Obx(() => PopScope(
          canPop: !c.selecting,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) c.clearSelection();
          },
          child: const _Body(),
        ));
  }
}

/// Fade + slide-up entrance. Later items take a little longer, which gives
/// a staggered effect without any controller.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + math.min(index, 10) * 50),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - v) * 18),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final c = Get.find<HistoryController>();
    // CustomScrollView + SliverList: only the visible rows are built, so
    // History stays smooth even with thousands of scans.
    return AppScaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: Obx(() => AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween(
                              begin: const Offset(0, -0.15),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        ),
                        child: c.selecting
                            ? _SelectBar(key: const ValueKey('sel'), c: c)
                            : _Header(key: const ValueKey('head'), c: c),
                      )),
                ),
                const Gap(AppSpacing.md),
                _Reveal(index: 1, child: _SearchField(c: c)),
                const Gap(AppSpacing.sm),
                _Reveal(index: 2, child: _FilterChips(c: c)),
                _ResultsInfo(c: c),
                const Gap(AppSpacing.md),
              ],
            ),
          ),
          _ListSliver(c: c),
          SliverToBoxAdapter(child: SizedBox(height: AppSpacing.navClearance)),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------- header

class _CircleIcon extends StatelessWidget {
  const _CircleIcon({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: p.glassFill,
        border: Border.all(color: p.glassBorder),
      ),
      child: Icon(icon, size: 20, color: p.textPrimary),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({super.key, required this.c});
  final HistoryController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('History',
                  style: t.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800, letterSpacing: -0.3)),
              // The number slides when a scan is added or deleted.
              Obx(() {
                final n = c.total;
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, 0.4),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: Align(
                    key: ValueKey(n),
                    alignment: Alignment.centerLeft,
                    child: Text(n == 1 ? '1 scan' : '$n scans',
                        style: t.bodySmall),
                  ),
                );
              }),
            ],
          ),
        ),
        GlassCircleButton(
            icon: Icons.folder_outlined, onTap: CollectionsView.open),
        const SizedBox(width: 8),
        GlassCircleButton(
            icon: Icons.lock_outline_rounded, onTap: VaultView.open),
        const SizedBox(width: 8),
        PopupMenuButton<_Menu>(
          tooltip: 'More',
          color: p.sheetSolid,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onSelected: (m) {
            if (m == _Menu.select) {
              // Start select mode with the first visible scan.
              final list = c.filtered;
              if (list.isEmpty) {
                Get.snackbar('No scans', 'Nothing to select.');
              } else {
                HapticFeedback.mediumImpact();
                c.toggle(list.first.id);
              }
            } else if (m == _Menu.exportAll) {
              c.exportCsv();
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: _Menu.select,
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.checklist_rounded),
                title: Text('Select scans'),
              ),
            ),
            PopupMenuItem(
              value: _Menu.exportAll,
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.table_chart_rounded),
                title: Text('Export list as CSV'),
              ),
            ),
          ],
          child: const _CircleIcon(icon: Icons.more_horiz_rounded),
        ),
      ],
    );
  }
}

/// Replaces the header while scans are selected.
class _SelectBar extends StatelessWidget {
  const _SelectBar({super.key, required this.c});
  final HistoryController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
      decoration: BoxDecoration(
        color: p.glassFill,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.accent.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: p.accent.withValues(alpha: 0.18),
            blurRadius: 18,
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Cancel selection',
            onPressed: c.clearSelection,
            icon: const Icon(Icons.close_rounded),
          ),
          Expanded(
            child: Obx(() {
              final n = c.selected.length;
              final all = c.allSelected;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      alignment: Alignment.centerLeft,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: Text('$n selected',
                        key: ValueKey(n),
                        overflow: TextOverflow.ellipsis,
                        style: t.titleLarge?.copyWith(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                  ),
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      c.toggleSelectAll();
                    },
                    child: Text(all ? 'Deselect all' : 'Select all',
                        style: t.bodySmall?.copyWith(
                            color: p.accent, fontWeight: FontWeight.w600)),
                  ),
                ],
              );
            }),
          ),
          IconButton(
            tooltip: 'Share',
            onPressed: c.shareSelected,
            icon: Icon(Icons.share_rounded, color: p.accent),
          ),
          IconButton(
            tooltip: 'Add to collection',
            onPressed: c.collectionForSelected,
            icon: Icon(Icons.folder_open_rounded, color: p.accent),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: c.deleteSelected,
            icon: const Icon(Icons.delete_outline_rounded,
                color: AppColors.danger),
          ),
          PopupMenuButton<_Menu>(
            tooltip: 'More',
            color: p.sheetSolid,
            icon: Icon(Icons.more_vert_rounded, color: p.accent),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            onSelected: (m) {
              if (m == _Menu.exportSelected) c.exportSelectedCsv();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: _Menu.exportSelected,
                child: Text('Export selected as CSV'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------ search + chips

class _SearchField extends StatelessWidget {
  const _SearchField({required this.c});
  final HistoryController c;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Obx(() => TextField(
          controller: c.searchCtrl,
          onChanged: c.setQuery,
          textInputAction: TextInputAction.search,
          decoration: appInputDecoration(
            context,
            hint: 'Search scans, links, notes',
            prefix: Icon(Icons.search_rounded, size: 20, color: p.textMuted),
            suffix: c.query.value.isEmpty
                ? null
                : IconButton(
                    onPressed: c.clearSearch,
                    icon: Icon(Icons.close_rounded,
                        size: 18, color: p.textMuted),
                  ),
          ),
        ));
  }
}

/// "N results" line, only while a search or filter is active.
class _ResultsInfo extends StatelessWidget {
  const _ResultsInfo({required this.c});
  final HistoryController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Obx(() {
      final show = c.isFiltering;
      final n = show ? c.filtered.length : 0;
      return AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: show
            ? Padding(
                padding: const EdgeInsets.only(top: 10, left: 2),
                child: Text(n == 1 ? '1 result' : '$n results',
                    style: t.bodySmall),
              )
            : const SizedBox(width: double.infinity),
      );
    });
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.c});
  final HistoryController c;

  IconData _icon(HistoryFilter f) {
    switch (f) {
      case HistoryFilter.all:
        return Icons.apps_rounded;
      case HistoryFilter.links:
        return Icons.link_rounded;
      case HistoryFilter.wifi:
        return Icons.wifi_rounded;
      case HistoryFilter.products:
        return Icons.shopping_bag_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Obx(() => Row(
            children: [
              for (final f in HistoryFilter.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _FilterChip(
                    label: f.label,
                    icon: _icon(f),
                    count: c.countOf(f),
                    selected: c.filter.value == f,
                    onTap: () => c.setFilter(f),
                  ),
                ),
            ],
          )),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.icon,
    required this.count,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = selected ? AppColors.onGradient : p.textPrimary;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedScale(
        scale: selected ? 1.04 : 1,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            gradient: selected ? AppColors.primaryGradient : null,
            color: selected ? null : p.glassFill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: selected ? Colors.transparent : p.glassBorder),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: p.accent.withValues(alpha: 0.30),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                      color: fg, fontSize: 13, fontWeight: FontWeight.w600)),
              if (count > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: (selected ? Colors.white : p.textMuted)
                        .withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('$count',
                      style: TextStyle(
                          color: fg,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------------------- list

class _GroupHeader {
  const _GroupHeader(this.label, this.count);
  final String label;
  final int count;
}

class _ListSliver extends StatelessWidget {
  const _ListSliver({required this.c});
  final HistoryController c;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Obx(() {
      final groups = c.grouped;
      // Read here so the list rebuilds when the selection changes.
      final sel = c.selected.toSet();
      final selecting = sel.isNotEmpty;

      if (groups.isEmpty) {
        return SliverToBoxAdapter(child: _Empty(c: c, noScans: !c.hasAny));
      }

      // Flat list of rows: a header, then its scans, and so on.
      final rows = <Object>[];
      for (final e in groups.entries) {
        rows.add(_GroupHeader(e.key, e.value.length));
        rows.addAll(e.value);
      }

      String keyOf(Object r) => r is _GroupHeader
          ? 'g_${r.label}'
          : 'h_${(r as ScanItem).id}';

      // Lets Flutter keep each row's state when rows move, so a new scan
      // at the top does not replay the entrance animation of every row.
      final indexByKey = <String, int>{
        for (var i = 0; i < rows.length; i++) keyOf(rows[i]): i,
      };

      return SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, i) {
            final r = rows[i];

            if (r is _GroupHeader) {
              return _GroupHeaderRow(key: ValueKey(keyOf(r)), group: r);
            }

            final item = r as ScanItem;
            final tile = ScanListTile(
              item: item,
              selected: sel.contains(item.id),
              onTap: () {
                if (selecting) {
                  HapticFeedback.selectionClick();
                  c.toggle(item.id);
                } else {
                  HistoryDetailView.open(item.id);
                }
              },
              onLongPress: () {
                HapticFeedback.mediumImpact();
                c.toggle(item.id);
              },
              trailing: selecting
                  ? Icon(
                      sel.contains(item.id)
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: sel.contains(item.id) ? p.accent : p.textMuted,
                    )
                  : null,
            );

            return Dismissible(
              key: ValueKey(keyOf(item)),
              direction: selecting
                  ? DismissDirection.none
                  : DismissDirection.endToStart,
              onDismissed: (_) => c.deleteOne(item),
              background: Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 22),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.delete_rounded, color: Colors.white),
              ),
              // Only the first rows animate in; rows that scroll into view
              // later appear normally.
              child: i < 12 ? _Reveal(index: i, child: tile) : tile,
            );
          },
          childCount: rows.length,
          findChildIndexCallback: (key) {
            if (key is ValueKey<String>) return indexByKey[key.value];
            return null;
          },
        ),
      );
    });
  }
}

class _GroupHeaderRow extends StatelessWidget {
  const _GroupHeaderRow({super.key, required this.group});
  final _GroupHeader group;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8, left: 2),
      child: Row(
        children: [
          Text(group.label,
              style: t.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700, color: p.textPrimary)),
          const SizedBox(width: 8),
          Text('${group.count}',
              style: t.bodySmall?.copyWith(color: p.textFaint)),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 1,
              color: p.glassBorder,
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.c, required this.noScans});
  final HistoryController c;
  final bool noScans;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.9 + 0.1 * v, child: child),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
        child: Column(
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.glassFill,
                border: Border.all(color: p.glassBorder),
              ),
              child: Icon(
                noScans ? Icons.history_rounded : Icons.search_off_rounded,
                size: 38,
                color: p.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Text(noScans ? 'No scans yet' : 'No scans found',
                style: t.titleLarge
                    ?.copyWith(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              noScans
                  ? 'Scan a QR code or barcode and it will show up here.'
                  : 'Try a different word or filter.',
              textAlign: TextAlign.center,
              style: t.bodySmall,
            ),
            const SizedBox(height: 20),
            if (noScans)
              SizedBox(
                width: 220,
                child: PrimaryButton(
                  icon: Icons.qr_code_scanner_rounded,
                  label: 'Start scanning',
                  onTap: () => Get.find<MainController>().openScanner(),
                ),
              )
            else
              TextButton(
                onPressed: c.resetFilters,
                child: const Text('Clear filters'),
              ),
          ],
        ),
      ),
    );
  }
}