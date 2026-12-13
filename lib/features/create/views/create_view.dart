import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/app_input.dart';
import '../../../core/widgets/press_scale.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/code_type.dart';
import '../../../data/models/created_code.dart';
import '../../../data/repositories/created_repository.dart';
import '../controllers/create_controller.dart';
import 'create_form_view.dart';
import 'style_view.dart';

class CreateView extends StatelessWidget {
  const CreateView({super.key});

  /// Delete with an Undo, for swipe and for the delete button.
  void _delete(CreatedRepository repo, CreatedCode item) {
    repo.delete(item.id); // first call is immediate (Dismissible needs it)
    Get.closeAllSnackbars();
    Get.snackbar(
      'Deleted',
      '"${item.title}" was removed',
      duration: const Duration(seconds: 5),
      mainButton: TextButton(
        onPressed: () {
          Get.closeAllSnackbars();
          repo.add(item);
        },
        child: const Text('Undo'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.put(CreateController());
    final repo = Get.find<CreatedRepository>();
    final t = Theme.of(context).textTheme;
    final p = context.palette;

    return AppScaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Create a code',
                      style: t.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800, letterSpacing: -0.3)),
                  const SizedBox(height: 2),
                  Text('Pick a type to get started', style: t.bodySmall),
                  const SizedBox(height: AppSpacing.md),
                  Obx(() => TextField(
                        controller: c.searchCtrl,
                        onChanged: c.setQuery,
                        textInputAction: TextInputAction.search,
                        decoration: appInputDecoration(
                          context,
                          hint: 'Search types',
                          prefix: Icon(Icons.search_rounded,
                              size: 20, color: p.textMuted),
                          suffix: c.query.value.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: c.clearSearch,
                                  icon: Icon(Icons.close_rounded,
                                      size: 18, color: p.textMuted),
                                ),
                        ),
                      )),
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),

            // Type grid (lazy sliver, no blur, so taps stay instant)
            Obx(() {
              final types = c.types;
              if (types.isEmpty) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                    child: Column(
                      children: [
                        Icon(Icons.search_off_rounded,
                            size: 34, color: p.textFaint),
                        const SizedBox(height: 8),
                        Text('No type found.', style: t.bodySmall),
                        TextButton(
                            onPressed: c.clearSearch,
                            child: const Text('Clear search')),
                      ],
                    ),
                  ),
                );
              }
              return SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: AppSpacing.sm,
                  crossAxisSpacing: AppSpacing.sm,
                  mainAxisExtent: 108, // fixed height: no overflow
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) => _TypeTile(
                      key: ValueKey(types[i].name), type: types[i]),
                  childCount: types.length,
                ),
              );
            }),

            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),

            // Recently created
            SliverToBoxAdapter(
              child: Obx(() => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      children: [
                        Text('Recently created',
                            style: t.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(width: 8),
                        if (repo.items.isNotEmpty)
                          Text('${repo.items.length}',
                              style:
                                  t.bodySmall?.copyWith(color: p.textFaint)),
                        const Spacer(),
                        if (repo.items.isNotEmpty)
                          Text('Swipe to delete', style: t.bodySmall),
                      ],
                    ),
                  )),
            ),
            Obx(() {
              final items = repo.items;
              if (items.isEmpty) {
                return SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: p.glassFill,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: p.glassBorder),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.qr_code_2_rounded,
                            size: 30, color: p.textMuted),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'Codes you save will show up here, ready to edit and export again.',
                            style: t.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final item = items[i];
                    return Padding(
                      key: ValueKey(item.id),
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Dismissible(
                        key: ValueKey('dismiss_${item.id}'),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => _delete(repo, item),
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 22),
                          decoration: BoxDecoration(
                            color: AppColors.danger.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Icon(Icons.delete_rounded,
                              color: Colors.white),
                        ),
                        child: PressScale(
                          child: _Surface(
                            onTap: () => StyleView.openSaved(item),
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            child: Row(
                              children: [
                                TintIcon(
                                  icon: item.type.icon,
                                  color: item.type.color,
                                  tint: item.type.tint,
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.bodyMedium?.copyWith(
                                            fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        '${item.type.label} · ${item.ago}',
                                        style: t.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete',
                                  onPressed: () => _delete(repo, item),
                                  icon: Icon(Icons.delete_outline_rounded,
                                      color: p.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: items.length,
                ),
              );
            }),

            const SliverToBoxAdapter(
              child: SizedBox(height: AppSpacing.navClearance),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeTile extends StatelessWidget {
  const _TypeTile({super.key, required this.type});
  final CodeType type;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return PressScale(
      scale: 0.95,
      child: _Surface(
        onTap: () => CreateFormView.open(type),
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: type.tint,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(type.icon,
                  size: 24, color: p.readable(type.color)),
            ),
            const SizedBox(height: 8),
            Text(
              type.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: t.bodySmall
                  ?.copyWith(fontWeight: FontWeight.w600, color: p.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Flat tappable card with a real ripple. No BackdropFilter, so it is cheap
/// to draw and the tap response is immediate.
class _Surface extends StatelessWidget {
  const _Surface({
    required this.child,
    required this.onTap,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.glassFill,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: p.glassBorder),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}