import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/widgets.dart';
import '../../history/views/history_detail_view.dart';
import '../../history/views/widgets/scan_list_tile.dart';
import '../controllers/vault_controller.dart';

class VaultView extends StatelessWidget {
  const VaultView({super.key});

  static void open() => Get.to(() => const VaultView());

  @override
  Widget build(BuildContext context) {
    final c = Get.put(VaultController());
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
              Expanded(child: Text('Private vault', style: t.titleLarge)),
              Obx(() => c.unlocked.value
                  ? IconButton(
                      tooltip: 'Lock now',
                      onPressed: c.lock,
                      icon: Icon(Icons.lock_rounded, color: p.accent),
                    )
                  : const SizedBox.shrink()),
            ],
          ),
          Expanded(
            child: Obx(
              () => c.unlocked.value ? _Unlocked(c: c) : _Locked(c: c),
            ),
          ),
        ],
      ),
    );
  }
}

class _Locked extends StatelessWidget {
  const _Locked({required this.c});
  final VaultController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: c.unlock,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.accent.withAlpha(25),
                  border: Border.all(color: p.accent.withAlpha(120)),
                  boxShadow: [
                    BoxShadow(
                      color: p.accent.withAlpha(60),
                      blurRadius: 40,
                    ),
                  ],
                ),
                child: Icon(Icons.fingerprint_rounded,
                    size: 64, color: p.accent),
              ),
            ),
            const SizedBox(height: 24),
            Text('Unlock your vault',
                style: t.titleLarge?.copyWith(fontSize: 18)),
            const SizedBox(height: 6),
            Text('Touch the fingerprint sensor', style: t.bodySmall),
            const SizedBox(height: 12),
            Obx(() => c.message.value.isEmpty
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      c.message.value,
                      textAlign: TextAlign.center,
                      style: t.bodySmall?.copyWith(color: AppColors.danger),
                    ),
                  )),
            Obx(() => c.checking.value
                ? const Padding(
                    padding: EdgeInsets.all(8),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : Column(
                    children: [
                      TextButton(
                        onPressed: c.unlock,
                        child: const Text('Try again'),
                      ),
                      TextButton(
                        onPressed: () => c.unlock(pinOnly: true),
                        child: const Text('Use PIN instead'),
                      ),
                    ],
                  )),
          ],
        ),
      ),
    );
  }
}

class _Unlocked extends StatelessWidget {
  const _Unlocked({required this.c});
  final VaultController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Obx(() {
      final items = c.items;
      if (items.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Your vault is empty.\nOpen any scan in History and tap "Move to vault".',
              textAlign: TextAlign.center,
              style: t.bodySmall,
            ),
          ),
        );
      }
      return ListView(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        children: [
          for (final item in items)
            ScanListTile(
              item: item,
              onTap: () => HistoryDetailView.open(item.id),
            ),
        ],
      );
    });
  }
}