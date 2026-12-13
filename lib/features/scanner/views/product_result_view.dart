import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_toolkit/core/services/product_service.dart';
import 'package:qr_toolkit/features/collection/views/widgets/collection_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/scan_item.dart';
import 'widgets/result_parts.dart';

/// Product result screen: details from Open Food Facts for a barcode.
class ProductResultView extends StatefulWidget {
  const ProductResultView({super.key, required this.item});
  final ScanItem item;

  @override
  State<ProductResultView> createState() => _ProductResultViewState();
}

class _ProductResultViewState extends State<ProductResultView> {
  late final Future<ProductInfo?> _future =
      ProductService().fetch(widget.item.raw);

  static const _grades = {
    'a': Color(0xFF2ECC71),
    'b': Color(0xFF3DFFB0),
    'c': Color(0xFFF4C430),
    'd': Color(0xFFF08A24),
    'e': Color(0xFFE5484D),
  };

  static const _gradeText = {
    'a': 'Excellent',
    'b': 'Good',
    'c': 'Average',
    'd': 'Poor',
    'e': 'Bad',
  };

  /// Barcode type guessed from the number of digits.
  String get _format {
    final digits = widget.item.raw.replaceAll(RegExp(r'[^0-9]'), '');
    switch (digits.length) {
      case 13:
        return 'EAN-13';
      case 8:
        return 'EAN-8';
      case 12:
        return 'UPC-A';
      default:
        return 'Barcode';
    }
  }

  Future<void> _search(String query, {bool shop = false}) async {
    final uri = Uri.https('www.google.com', '/search', {
      'q': query,
      if (shop) 'tbm': 'shop',
    });
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) Get.snackbar('Cannot open', 'No browser found.');
    } catch (_) {
      Get.snackbar('Cannot open', 'No browser found.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = context.palette; // `p` below is the ProductInfo
    final code = widget.item.raw;

    return AppScaffold(
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        children: [
          const ResultTopBar(title: 'Product result'),
          const Gap(AppSpacing.md),

          Wrap(
            spacing: 8,
            children: [
              ResultChip(
                label: 'Product',
                fg: AppColors.amber,
                bg: AppColors.amberTint,
                icon: Icons.shopping_bag_rounded,
              ),
              ResultChip(
                label: _format,
                fg: pal.textPrimary,
                bg: pal.glassFill,
              ),
            ],
          ),
          const Gap(AppSpacing.md),

          FutureBuilder<ProductInfo?>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      ),
                      const SizedBox(width: 14),
                      Text('Looking up product...', style: t.bodyMedium),
                    ],
                  ),
                );
              }

              final p = snap.data;

              // Not found or offline
              if (p == null) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GlassCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.search_off_rounded,
                                  color: pal.textMuted),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(code,
                                    style: t.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w800)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'This product is not in the database yet, or you are offline.',
                            style: t.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Gap(AppSpacing.md),
                    ActionGrid(
                      primary: PrimaryButton(
                        icon: Icons.sell_rounded,
                        label: 'Compare price',
                        onTap: () => _search(code, shop: true),
                      ),
                      others: [
                        SecondaryButton(
                          icon: Icons.search_rounded,
                          label: 'Search online',
                          onTap: () => _search(code),
                        ),
                        SecondaryButton(
                          icon: Icons.ios_share_rounded,
                          label: 'Share',
                          onTap: () => Share.share(code),
                        ),
                        SecondaryButton(
                          icon: Icons.folder_open_rounded,
                          label: 'Collection',
                          onTap: () => CollectionPicker.show(widget.item),
                        ),
                      ],
                    ),
                  ],
                );
              }

              final query = '${p.brand} ${p.name}'.trim();
              final grade = p.nutriScore?.toLowerCase();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product card
                  GlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: SizedBox(
                            width: 96,
                            height: 96,
                            child: p.imageUrl == null
                                ? const _ImagePlaceholder()
                                : Image.network(
                                    p.imageUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const _ImagePlaceholder(),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.quantity.isEmpty
                                    ? p.name
                                    : '${p.name} ${p.quantity}',
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: t.titleLarge?.copyWith(
                                    fontSize: 17, fontWeight: FontWeight.w700),
                              ),
                              if (p.brand.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(p.brand, style: t.bodySmall),
                              ],
                              const SizedBox(height: 8),
                              Text(code,
                                  style: t.bodySmall?.copyWith(
                                      color: pal.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Nutrition score
                  if (grade != null && _grades.containsKey(grade)) ...[
                    const Gap(AppSpacing.sm),
                    GlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Nutrition score', style: t.bodySmall),
                              Text(
                                '${grade.toUpperCase()} · ${_gradeText[grade]}',
                                style: t.bodySmall?.copyWith(
                                  color: pal.readable(_grades[grade]!),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (final g in _grades.entries)
                                _GradeTile(
                                  grade: g.key,
                                  color: g.value,
                                  selected: g.key == grade,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Ingredients
                  if (p.ingredients.isNotEmpty) ...[
                    const Gap(AppSpacing.md),
                    Text('Ingredients',
                        style: t.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final i in p.ingredients)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: pal.glassFill,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: pal.glassBorder),
                            ),
                            child: Text(i, style: t.bodySmall),
                          ),
                      ],
                    ),
                  ],
                  const Gap(AppSpacing.md),

                  ActionGrid(
                    primary: PrimaryButton(
                      icon: Icons.sell_rounded,
                      label: 'Compare price',
                      onTap: () => _search(query, shop: true),
                    ),
                    others: [
                      SecondaryButton(
                        icon: Icons.search_rounded,
                        label: 'Search online',
                        onTap: () => _search(query),
                      ),
                      SecondaryButton(
                        icon: Icons.ios_share_rounded,
                        label: 'Share',
                        onTap: () => Share.share('$query\n$code'),
                      ),
                      SecondaryButton(
                        icon: Icons.folder_open_rounded,
                        label: 'Collection',
                        onTap: () => CollectionPicker.show(widget.item),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFB347), Color(0xFFFF4E83)],
        ),
      ),
      child: const Icon(Icons.shopping_bag_rounded,
          size: 38, color: Colors.white),
    );
  }
}

/// One A-E tile. The product's grade is bright, larger and glows.
class _GradeTile extends StatelessWidget {
  const _GradeTile(
      {required this.grade, required this.color, required this.selected});
  final String grade;
  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    return AnimatedScale(
      scale: selected ? 1.12 : 1,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color : color.withAlpha(55),
          borderRadius: BorderRadius.circular(14),
          boxShadow: selected
              ? [BoxShadow(color: color.withAlpha(150), blurRadius: 18)]
              : null,
        ),
        child: Text(
          grade.toUpperCase(),
          style: TextStyle(
            color: selected ? Colors.black : pal.textMuted,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}