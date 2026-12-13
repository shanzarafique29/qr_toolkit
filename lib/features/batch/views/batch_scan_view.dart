import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/scan_item.dart';
import '../controllers/batch_controller.dart';

class BatchScanView extends StatefulWidget {
  const BatchScanView({super.key});

  /// Opens the batch screen on top of the current one.
  static void open() => Get.to(() => const BatchScanView());

  /// Replaces the current screen (used by the scanner's Batch chip, so two
  /// cameras are never open at the same time).
  static void replace() => Get.off(() => const BatchScanView());

  @override
  State<BatchScanView> createState() => _BatchScanViewState();
}

class _BatchScanViewState extends State<BatchScanView>
    with SingleTickerProviderStateMixin {
  late final BatchController c = Get.put(BatchController());

  /// Drives the target square pulse and the moving scan line.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    Get.delete<BatchController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;

    return AppScaffold(
      body: Column(
        children: [
          // Header
          Row(
            children: [
              IconButton(
                onPressed: () => Get.back(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              Expanded(child: Text('Batch scan', style: t.titleLarge)),
              Obx(() {
                final n = c.items.length;
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  // The number pops every time it changes.
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: Text(
                      '$n scanned',
                      key: ValueKey(n),
                      style: t.bodySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
          const Gap(AppSpacing.sm),

          // Small live camera with an animated target square
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 190,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    controller: c.camera,
                    onDetect: c.onDetect,
                  ),

                  // Pulsing target + moving scan line
                  Center(
                    child: AnimatedBuilder(
                      animation: _pulse,
                      builder: (_, __) {
                        final v = Curves.easeInOut.transform(_pulse.value);
                        return Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Color.lerp(
                                AppColors.mint.withAlpha(170),
                                AppColors.mint,
                                v,
                              )!,
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.mint.withAlpha(70 + (60 * v).round()),
                                blurRadius: 12 + 10 * v,
                              ),
                            ],
                          ),
                          child: Align(
                            alignment: Alignment(0, -0.85 + 1.7 * v),
                            child: Container(
                              height: 2,
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: AppColors.mint,
                                borderRadius: BorderRadius.circular(2),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.mint.withAlpha(150),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Green flash on every successful scan
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Obx(() {
                        final tick = c.scanTick.value;
                        if (tick == 0) return const SizedBox.shrink();
                        return TweenAnimationBuilder<double>(
                          key: ValueKey(tick),
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOut,
                          builder: (_, v, __) => ColoredBox(
                            color: AppColors.mint
                                .withAlpha((90 * (1 - v)).round()),
                          ),
                        );
                      }),
                    ),
                  ),

                  // Torch button is on top of the camera, so always dark style
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Obx(() {
                      final on = c.torchOn.value;
                      return GestureDetector(
                        onTap: c.toggleTorch,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: on
                                ? AppColors.amber.withAlpha(70)
                                : Colors.black45,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: on
                                  ? AppColors.amber
                                  : Colors.transparent,
                            ),
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              on
                                  ? Icons.flash_on_rounded
                                  : Icons.flash_off_rounded,
                              key: ValueKey(on),
                              size: 20,
                              color: on ? AppColors.amber : Colors.white70,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
          const Gap(AppSpacing.sm),

          // Duplicate banner (keeps its height so the list does not jump)
          SizedBox(
            height: 34,
            child: Obx(() {
              final d = c.duplicate.value;
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, -0.4),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: d == null
                    ? const SizedBox.expand(key: ValueKey('no-dup'))
                    : Container(
                        key: const ValueKey('dup'),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.amber.withAlpha(30),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppColors.amber.withAlpha(120)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.content_copy_rounded,
                                size: 14,
                                color: p.readable(AppColors.amber)),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Duplicate skipped: $d',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodySmall?.copyWith(
                                  color: p.readable(AppColors.amber),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              );
            }),
          ),
          const Gap(AppSpacing.sm),

          // Scanned list
          Expanded(
            child: Obx(() {
              final items = c.items;
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: items.isEmpty
                    ? _EmptyHint(key: const ValueKey('empty'), pulse: _pulse)
                    : ListView.builder(
                        key: const ValueKey('list'),
                        physics: const BouncingScrollPhysics(),
                        itemCount: items.length,
                        itemBuilder: (_, i) {
                          final item = items[i];
                          return Dismissible(
                            // swipe left to delete a wrong scan
                            key: ValueKey(item.id),
                            direction: DismissDirection.endToStart,
                            onDismissed: (_) => c.remove(item),
                            background: Container(
                              margin: const EdgeInsets.only(
                                  bottom: AppSpacing.sm),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              alignment: Alignment.centerRight,
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withAlpha(60),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.redAccent,
                              ),
                            ),
                            child: _ScanTile(
                              item: item,
                              number: items.length - i,
                              onRemove: () => c.remove(item),
                            ),
                          );
                        },
                      ),
              );
            }),
          ),

          // Finish
          Obx(() {
            final n = c.items.length;
            final busy = c.exporting.value;
            return SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: busy ? null : c.finish,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: busy
                        ? const SizedBox(
                            key: ValueKey('busy'),
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : Text(
                            n == 0 ? 'Close' : 'Finish and export CSV ($n)',
                            key: ValueKey(n == 0 ? 'close' : 'finish'),
                          ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

/// One scanned code. New tiles slide + fade + scale in.
class _ScanTile extends StatelessWidget {
  const _ScanTile({
    required this.item,
    required this.number,
    required this.onRemove,
  });
  final ScanItem item;
  final int number;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - v) * -18),
          child: Transform.scale(scale: 0.95 + 0.05 * v, child: child),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: GlassCard(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              TintIcon(
                icon: item.type.icon,
                color: item.type.color,
                tint: item.type.tint,
              ),
              const Gap(AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text('${item.type.label}  •  #$number',
                        style: t.bodySmall),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Remove',
                onPressed: onRemove,
                icon: Icon(Icons.close_rounded, color: p.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Empty state with a softly pulsing icon.
class _EmptyHint extends StatelessWidget {
  const _EmptyHint({super.key, required this.pulse});
  final Animation<double> pulse;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: pulse,
            builder: (_, child) => Transform.scale(
              scale: 0.92 + 0.12 * Curves.easeInOut.transform(pulse.value),
              child: child,
            ),
            child: Icon(Icons.qr_code_scanner_rounded,
                size: 40, color: p.textMuted),
          ),
          const SizedBox(height: 12),
          Text(
            'Point the camera at codes.\nEach new code is added here.',
            textAlign: TextAlign.center,
            style: t.bodySmall,
          ),
        ],
      ),
    );
  }
}