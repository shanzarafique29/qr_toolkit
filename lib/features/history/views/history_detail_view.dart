import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:qr_toolkit/core/utils/smart_actions.dart';
import 'package:qr_toolkit/data/repositories/collection_repository.dart';
import 'package:qr_toolkit/features/collection/views/widgets/collection_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/url_utils.dart';
import '../../../core/widgets/app_input.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/scan_item.dart';
import '../../../data/models/scan_type.dart';
import '../../../data/repositories/scan_repository.dart';
import '../../scanner/views/product_result_view.dart';
import '../../scanner/views/widgets/result_parts.dart';

class HistoryDetailView extends StatefulWidget {
  const HistoryDetailView({super.key, required this.id});
  final String id;

  static void open(String id) => Get.to(() => HistoryDetailView(id: id));

  @override
  State<HistoryDetailView> createState() => _HistoryDetailViewState();
}

class _HistoryDetailViewState extends State<HistoryDetailView> {
  final _repo = Get.find<ScanRepository>();
  final _noteCtrl = TextEditingController();
  Timer? _debounce;
  Timer? _savedTimer;

  /// True for a moment after the note was saved (shows a small check).
  final _saved = ValueNotifier<bool>(false);
  bool _disposed = false;

  ScanItem? get _item => _repo.items.firstWhereOrNull((e) => e.id == widget.id);

  @override
  void initState() {
    super.initState();
    _noteCtrl.text = _item?.note ?? '';
  }

  // Save the note shortly after the user stops typing.
  void _onNoteChanged(String _) {
    _saved.value = false;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _saveNote);
  }

  Future<void> _saveNote() async {
    final item = _item;
    final text = _noteCtrl.text; // read before any await (dispose-safe)
    if (item == null || item.note == text) return;
    await _repo.update(item.copyWith(note: text));
    if (_disposed) return;
    _saved.value = true;
    _savedTimer?.cancel();
    _savedTimer = Timer(const Duration(milliseconds: 1600), () {
      if (!_disposed) _saved.value = false;
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _saveNote(); // flush a pending edit (reads the text before dispose)
    _disposed = true;
    _savedTimer?.cancel();
    _saved.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  String _clock(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m ${d.hour >= 12 ? 'pm' : 'am'}';
  }

  Color _shieldColor(int s) =>
      s >= 80 ? AppColors.mint : (s >= 50 ? AppColors.amber : AppColors.danger);

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.selectionClick();
    Get.closeAllSnackbars();
    Get.snackbar('Copied', 'Copied to clipboard',
        duration: const Duration(seconds: 2));
  }

  Future<void> _openLink(ScanItem item) async {
    final uri = Uri.tryParse(UrlUtils.normalize(item.raw));
    if (uri == null) {
      Get.snackbar('Cannot open', 'This link is not valid.');
      return;
    }
    // Warn before opening a risky link (score saved when it was scanned).
    final s = item.shield;
    if (s != null && s < 50) {
      final ok = await Get.dialog<bool>(
            AlertDialog(
              title: const Text('This link looks risky'),
              content: Text('Link Shield score is $s. Open it anyway?'),
              actions: [
                TextButton(
                  onPressed: () => Get.back(result: false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Get.back(result: true),
                  child: const Text('Open anyway'),
                ),
              ],
            ),
          ) ??
          false;
      if (!ok) return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) Get.snackbar('Cannot open', 'No app found to open this link.');
    } catch (_) {
      Get.snackbar('Cannot open', 'No app found to open this link.');
    }
  }

  Future<void> _primaryAction(ScanItem item) async {
    if (item.type == ScanType.url) {
      await _openLink(item);
      return;
    }
    // Contact, email, SMS, call, map and calendar actions.
    final smart = SmartActions.primaryFor(item);
    if (smart != null) {
      try {
        await smart.run();
      } catch (_) {
        Get.snackbar('Cannot open', 'No app found for this action.');
      }
      return;
    }
    if (item.type == ScanType.product) {
      await Get.to(() => ProductResultView(item: item));
      return;
    }
    await _copy(item.raw);
  }

  Future<void> _toggleVault(ScanItem item) async {
    await _repo.update(item.copyWith(inVault: !item.inVault));
    Get.back();
    Get.snackbar(
      item.inVault ? 'Removed from vault' : 'Moved to vault',
      item.inVault
          ? 'Scan is back in History.'
          : 'Open it from the lock icon in History.',
    );
  }

  Future<void> _delete(ScanItem item) async {
    final ok = await Get.dialog<bool>(
          AlertDialog(
            title: const Text('Delete scan?'),
            content: const Text('You can undo this right after.'),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Cancel'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: () => Get.back(result: true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok) return;
    await _repo.delete(item.id);
    Get.back();
    Get.closeAllSnackbars();
    Get.snackbar(
      'Deleted',
      'Scan deleted',
      duration: const Duration(seconds: 5),
      mainButton: TextButton(
        onPressed: () {
          Get.closeAllSnackbars();
          _repo.add(item);
        },
        child: const Text('Undo'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;

    return AppScaffold(
      body: Obx(() {
        final item = _item;
        if (item == null) return const SizedBox.shrink();

        final d = item.createdAt.toLocal();
        final scanned = 'Scanned ${d.day}/${d.month}/${d.year}, ${_clock(d)}';
        final colName = Get.find<CollectionRepository>()
            .items
            .firstWhereOrNull((c) => c.id == item.collectionId)
            ?.name;

        final isUrl = item.type == ScanType.url;
        final isProduct = item.type == ScanType.product;
        final smart = isUrl || isProduct ? null : SmartActions.primaryFor(item);
        final primaryIsCopy = !isUrl && !isProduct && smart == null;
        final showQr = !isProduct && item.raw.length <= 1000;
        final shield = item.shield;

        final Widget primary = isUrl
            ? PrimaryButton(
                icon: Icons.open_in_new_rounded,
                label: 'Open link',
                onTap: () => _primaryAction(item))
            : isProduct
                ? PrimaryButton(
                    icon: Icons.shopping_bag_rounded,
                    label: 'View product',
                    onTap: () => _primaryAction(item))
                : smart != null
                    ? PrimaryButton(
                        icon: smart.icon,
                        label: smart.label,
                        onTap: () => _primaryAction(item))
                    : PrimaryButton(
                        icon: Icons.copy_rounded,
                        label: 'Copy',
                        onTap: () => _copy(item.raw));

        final others = <Widget>[
          if (!primaryIsCopy)
            SecondaryButton(
                icon: Icons.copy_rounded,
                label: 'Copy',
                onTap: () => _copy(item.raw)),
          SecondaryButton(
              icon: Icons.ios_share_rounded,
              label: 'Share',
              onTap: () => Share.share(item.raw)),
          SecondaryButton(
              icon: Icons.folder_open_rounded,
              label: colName ?? 'Collection',
              onTap: () => CollectionPicker.show(item)),
          SecondaryButton(
              icon: item.inVault
                  ? Icons.lock_open_rounded
                  : Icons.lock_outline_rounded,
              label: item.inVault ? 'Remove from vault' : 'Move to vault',
              onTap: () => _toggleVault(item)),
        ];

        return ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          children: [
            const _Reveal(index: 0, child: ResultTopBar(title: 'Scan details')),
            const Gap(AppSpacing.md),

            // Hero: QR (always black on white, so it stays scannable)
            _Reveal(
              index: 1,
              child: GlassCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    if (showQr)
                      // The QR pops in with a small overshoot.
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.85, end: 1),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutBack,
                        builder: (_, s, child) =>
                            Transform.scale(scale: s, child: child),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: QrImageView(
                            data: item.raw,
                            size: 190,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      )
                    else
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: item.type.tint,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Icon(item.type.icon,
                            size: 34, color: p.readable(item.type.color)),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: t.titleLarge?.copyWith(
                          fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ResultChip(
                            label: item.type.label,
                            fg: item.type.color,
                            bg: item.type.tint),
                        if (shield != null)
                          ResultChip(
                            label: 'Shield $shield',
                            fg: _shieldColor(shield),
                            bg: _shieldColor(shield).withValues(alpha: 0.14),
                            icon: Icons.shield_rounded,
                          ),
                        if (item.inVault)
                          ResultChip(
                            label: 'In vault',
                            fg: AppColors.violet,
                            bg: AppColors.violetTint,
                            icon: Icons.lock_rounded,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Gap(AppSpacing.sm),

            // Content and date
            _Reveal(
              index: 2,
              child: GlassCard(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('Content', style: t.bodySmall)),
                        IconButton(
                          tooltip: 'Copy',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _copy(item.raw),
                          icon: Icon(Icons.copy_rounded,
                              size: 18, color: p.textMuted),
                        ),
                      ],
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 180),
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child:
                              SelectableText(item.raw, style: t.bodyMedium),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.schedule_rounded,
                            size: 14, color: p.textMuted),
                        const SizedBox(width: 6),
                        Text(scanned, style: t.bodySmall),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Gap(AppSpacing.sm),

            // Note (a green check shows for a moment after it is saved)
            _Reveal(
              index: 3,
              child: TextField(
                controller: _noteCtrl,
                onChanged: _onNoteChanged,
                maxLines: 3,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                decoration: appInputDecoration(
                  context,
                  hint: 'Add a note',
                  prefix: Icon(Icons.edit_note_rounded, color: p.textMuted),
                  suffix: ValueListenableBuilder<bool>(
                    valueListenable: _saved,
                    builder: (_, saved, __) => AnimatedOpacity(
                      duration: const Duration(milliseconds: 250),
                      opacity: saved ? 1 : 0,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Icon(Icons.check_circle_rounded,
                            size: 18, color: p.readable(AppColors.mint)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const Gap(AppSpacing.md),

            _Reveal(
              index: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ActionGrid(primary: primary, others: others),
                  _DangerButton(
                      label: 'Delete scan', onTap: () => _delete(item)),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

/// Fade + slide-up entrance. Later sections take a little longer, which
/// gives a staggered effect without any controller.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 400 + math.min(index, 8) * 80),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - v) * 22),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _DangerButton extends StatelessWidget {
  const _DangerButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.08),
          borderRadius: radius,
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.4)),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: SizedBox(
            height: 50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.delete_outline_rounded,
                    size: 18, color: AppColors.danger),
                const SizedBox(width: 8),
                Text(label,
                    style: const TextStyle(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600,
                        fontSize: 14)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}