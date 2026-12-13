import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/services/product_service.dart';

/// Product details from Open Food Facts for a scanned barcode.
class ProductCard extends StatefulWidget {
  const ProductCard({super.key, required this.barcode});
  final String barcode;

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  late final Future<ProductInfo?> _future =
      ProductService().fetch(widget.barcode);

  static const _gradeColors = {
    'a': Color(0xFF2ECC71),
    'b': Color(0xFF9BD93C),
    'c': Color(0xFFF4C430),
    'd': Color(0xFFF08A24),
    'e': Color(0xFFE5484D),
  };

  Future<void> _search(String query, {bool shop = false}) async {
    final uri = Uri.https('www.google.com', '/search', {
      'q': query,
      if (shop) 'tbm': 'shop',
    });
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = context.palette; 
    return FutureBuilder<ProductInfo?>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
              Text('Looking up product...', style: t.bodySmall),
            ],
          );
        }

        final p = snap.data;
        if (p == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Barcode ${widget.barcode}', style: t.bodyMedium),
              const SizedBox(height: 4),
              Text(
                'Product not found in the database (or you are offline).',
                style: t.bodySmall,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _search(widget.barcode),
                icon: const Icon(Icons.search_rounded, size: 18),
                label: const Text('Search online'),
              ),
            ],
          );
        }

        final query = '${p.brand} ${p.name}'.trim();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 72,
                    height: 72,
                    child: p.imageUrl == null
                        ? Container(
                            color: pal.glassBorderStrong,
                            child: const Icon(Icons.shopping_bag_rounded),
                          )
                        : Image.network(
                            p.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: pal.glassBorderStrong,
                              child: const Icon(Icons.shopping_bag_rounded),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name,
                          style: t.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      if (p.brand.isNotEmpty || p.quantity.isNotEmpty)
                        Text(
                          [p.brand, p.quantity]
                              .where((e) => e.isNotEmpty)
                              .join(' - '),
                          style: t.bodySmall,
                        ),
                      Text(widget.barcode, style: t.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            if (p.nutriScore != null) ...[
              const SizedBox(height: 14),
              Text('Nutrition score', style: t.bodySmall),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (final g in ['a', 'b', 'c', 'd', 'e'])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _GradeDot(
                        grade: g,
                        color: _gradeColors[g]!,
                        selected: g == p.nutriScore,
                      ),
                    ),
                ],
              ),
            ],
            if (p.ingredients.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text('Ingredients', style: t.bodySmall),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final i in p.ingredients)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: pal.glassFill,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: pal.glassBorder),
                      ),
                      child: Text(i, style: t.bodySmall),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => _search(query, shop: true),
                    child: const Text('Compare price'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _search(query),
                    child: const Text('Search online'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _GradeDot extends StatelessWidget {
  const _GradeDot(
      {required this.grade, required this.color, required this.selected});
  final String grade;
  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    return Container(
      width: selected ? 38 : 32,
      height: selected ? 38 : 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? color : color.withAlpha(60),
        shape: BoxShape.circle,
        border: selected ? Border.all(color: pal.textPrimary, width: 2) : null,
      ),
      child: Text(
        grade.toUpperCase(),
        style: TextStyle(
          color: selected ? Colors.black : pal.textMuted,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}