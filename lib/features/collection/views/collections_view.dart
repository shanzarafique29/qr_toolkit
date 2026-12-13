import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/scan_collection.dart';
import '../../../data/repositories/collection_repository.dart';
import 'collection_detail_view.dart';
import 'widgets/collection_actions.dart';
import 'widgets/collection_editor.dart';
import 'widgets/collection_widgets.dart';

class CollectionsView extends StatelessWidget {
  const CollectionsView({super.key});

  static void open() => Get.to(() => const CollectionsView());

  static const _quick = ['Work', 'Personal', 'Wi-Fi', 'Receipts', 'Tickets', 'Ideas'];

  Future<void> _quickCreate(CollectionRepository repo, int i) async {
    final name = _quick[i];
    if (repo.items.any((c) => c.name.toLowerCase() == name.toLowerCase())) {
      return;
    }
    await repo.add(ScanCollection(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      colorIndex: i % CollectionStyle.colors.length,
      iconIndex: (i + 1) % CollectionStyle.icons.length,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final repo = Get.find<CollectionRepository>();
    final t = Theme.of(context).textTheme;

    return AppScaffold(
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        children: [
          // Header
          Obx(() {
            final total =
                repo.items.fold<int>(0, (a, c) => a + repo.countOf(c.id));
            final n = repo.items.length;
            return Row(
              children: [
                GlassCircleButton(
                    icon: Icons.arrow_back_rounded, onTap: () => Get.back()),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Collections',
                          style: t.titleLarge?.copyWith(
                              fontSize: 22, fontWeight: FontWeight.w800)),
                      Text(
                        n == 0
                            ? 'Keep your scans organized'
                            : '$n ${n == 1 ? 'collection' : 'collections'} · $total ${total == 1 ? 'scan' : 'scans'}',
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
                GradientCircleButton(
                  icon: Icons.add_rounded,
                  onTap: () => CollectionEditor.show(),
                ),
              ],
            );
          }),
          const Gap(AppSpacing.lg),

          Obx(() {
            final cols = repo.items;
            if (cols.isEmpty) {
              return _EmptyState(
                quick: _quick,
                onQuick: (i) => _quickCreate(repo, i),
                onCreate: () => CollectionEditor.show(),
              );
            }
            return GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: AppSpacing.sm,
                crossAxisSpacing: AppSpacing.sm,
                mainAxisExtent: 150, // fixed height: no overflow
              ),
              children: [
                for (final c in cols) _CollectionTile(col: c, repo: repo),
                _NewTile(onTap: () => CollectionEditor.show()),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _CollectionTile extends StatefulWidget {
  const _CollectionTile({required this.col, required this.repo});
  final ScanCollection col;
  final CollectionRepository repo;

  @override
  State<_CollectionTile> createState() => _CollectionTileState();
}

class _CollectionTileState extends State<_CollectionTile> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final col = widget.col;

    // Colored gradient with white text works in both light and dark mode.
    return GestureDetector(
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: () => CollectionDetailView.open(col.id),
      onLongPress: () {
        HapticFeedback.mediumImpact();
        CollectionActions.showMenu(col);
      },
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [col.color, Color.lerp(col.color, Colors.black, 0.55)!],
            ),
            boxShadow: [
              BoxShadow(
                color: col.color.withOpacity(0.28),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -14,
                bottom: -16,
                child: Icon(col.icon,
                    size: 92, color: Colors.white.withOpacity(0.12)),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(col.icon, size: 22, color: Colors.white),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          col.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodyMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        // Obx so the count updates when scans move in or out.
                        Obx(() {
                          final n = widget.repo.countOf(col.id);
                          return Text(
                            n == 1 ? '1 scan' : '$n scans',
                            style:
                                t.bodySmall?.copyWith(color: Colors.white70),
                          );
                        }),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewTile extends StatelessWidget {
  const _NewTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: CustomPaint(
        painter: _DashedBorderPainter(color: p.textFaint.withAlpha(170)),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.glassFill,
                  border: Border.all(color: p.glassBorderStrong),
                ),
                child: Icon(Icons.add_rounded, color: p.textPrimary),
              ),
              const SizedBox(height: 8),
              Text('New collection',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.quick,
    required this.onQuick,
    required this.onCreate,
  });
  final List<String> quick;
  final void Function(int index) onQuick;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return Column(
      children: [
        const SizedBox(height: 24),
        Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.glassFill,
            border: Border.all(color: p.glassBorder),
          ),
          child: Icon(Icons.folder_copy_rounded,
              size: 40, color: p.textMuted),
        ),
        const SizedBox(height: 18),
        Text('No collections yet',
            style: t.titleLarge
                ?.copyWith(fontSize: 19, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(
          'Group your scans by topic, like Work or Receipts.',
          textAlign: TextAlign.center,
          style: t.bodySmall,
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < quick.length; i++)
              ActionChip(
                label: Text(quick[i]),
                backgroundColor: p.glassFill,
                side: BorderSide(color: p.glassBorder),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onQuick(i);
                },
              ),
          ],
        ),
        const SizedBox(height: 18),
        TextButton.icon(
          onPressed: onCreate,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Create your own'),
        ),
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Offset.zero & size,
        const Radius.circular(22),
      ));
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
        d += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) => old.color != color;
}