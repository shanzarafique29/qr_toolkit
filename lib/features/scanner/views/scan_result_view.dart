import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qr_toolkit/core/services/link_shield_service.dart';
import 'package:qr_toolkit/features/collection/views/widgets/collection_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/payload_parsers.dart';
import '../../../core/utils/scan_parser.dart';
import '../../../core/utils/smart_actions.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/utils/emv_qr.dart';
import '../../../core/utils/url_utils.dart';
import '../../../data/models/scan_item.dart';
import '../../../data/models/scan_type.dart';
import '../../../data/repositories/scan_repository.dart';
import 'widgets/link_shield_card.dart';
import 'widgets/result_parts.dart';

/// Full screen shown right after a scan (products use ProductResultView).
class ScanResultView extends StatefulWidget {
  const ScanResultView({super.key, required this.item});
  final ScanItem item;

  @override
  State<ScanResultView> createState() => _ScanResultViewState();
}

class _ScanResultViewState extends State<ScanResultView> {
  final _repo = Get.find<ScanRepository>();
  final _noteCtrl = TextEditingController();
  Timer? _debounce;
  bool _showPass = false;

  // One Link Shield request, shared by the chip, the card and the Open button.
  late final Future<ShieldReport>? _report = widget.item.type == ScanType.url
      ? LinkShieldService().analyze(widget.item.raw)
      : null;

  ScanItem? get _current =>
      _repo.items.firstWhereOrNull((e) => e.id == widget.item.id);

  @override
  void initState() {
    super.initState();
    _noteCtrl.text = _current?.note ?? '';
  }

  // Save the note shortly after the user stops typing.
  void _onNoteChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _saveNote);
  }

  Future<void> _saveNote() async {
    final cur = _current;
    if (cur == null || cur.note == _noteCtrl.text) return;
    await _repo.update(cur.copyWith(note: _noteCtrl.text));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _saveNote(); // flush a pending edit (reads the text before it is disposed)
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.selectionClick();
    Get.snackbar('Copied', 'Copied to clipboard',
        duration: const Duration(seconds: 2));
  }

  Future<void> _open() async {
    final uri = Uri.tryParse(UrlUtils.normalize(widget.item.raw));
    if (uri == null) {
      Get.snackbar('Cannot open', 'This link is not valid.');
      return;
    }

    // Warn before opening a risky link. Do not wait forever for the check.
    try {
      final r = await _report?.timeout(const Duration(seconds: 6));
      if (r != null && r.score < 50) {
        final ok = await Get.dialog<bool>(
              AlertDialog(
                title: const Text('This link looks risky'),
                content:
                    Text('Link Shield score is ${r.score}. Open it anyway?'),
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
    } catch (_) {
      // Check failed or timed out: still allow the user to open the link.
    }

    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) Get.snackbar('Cannot open', 'No app found to open this link.');
    } catch (_) {
      Get.snackbar('Cannot open', 'No app found to open this link.');
    }
  }

  Color _verdictColor(int score) => score >= 80
      ? AppColors.mint
      : (score >= 50 ? AppColors.amber : AppColors.danger);

  String _fmt(DateTime? d) {
    if (d == null) return '';
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '${d.day}/${d.month}/${d.year}, $h:$m ${d.hour >= 12 ? 'pm' : 'am'}';
  }

  /// Label/value rows for the special types. Null means "show raw text".
  List<(String, String)>? _details(ScanItem item) {
    final raw = item.raw;
    switch (item.type) {
      case ScanType.contact:
        final c = PayloadParsers.contact(raw);
        return [
          ('Name', c['name'] ?? ''),
          ('Phone', c['phone'] ?? ''),
          ('Email', c['email'] ?? ''),
          ('Company', c['org'] ?? ''),
        ];
      case ScanType.email:
        final e = PayloadParsers.email(raw);
        return [
          ('To', e['to'] ?? ''),
          ('Subject', e['subject'] ?? ''),
          ('Message', e['body'] ?? ''),
        ];
      case ScanType.sms:
        final s = PayloadParsers.sms(raw);
        return [('Number', s['number'] ?? ''), ('Message', s['message'] ?? '')];
      case ScanType.phone:
        return [('Number', PayloadParsers.phone(raw))];
      case ScanType.location:
        final g = PayloadParsers.geo(raw);
        return g == null
            ? null
            : [('Latitude', '${g.$1}'), ('Longitude', '${g.$2}')];
      case ScanType.event:
        final e = PayloadParsers.event(raw);
        return [
          ('Title', e.title),
          ('Starts', _fmt(e.start)),
          ('Ends', _fmt(e.end)),
          ('Location', e.location),
        ];
      case ScanType.payment:
        return EmvQr.tryParse(raw)?.details;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final isUrl = item.type == ScanType.url;
    final isWifi = item.type == ScanType.wifi;
    final isText = item.type == ScanType.text;

    final wifi =
        isWifi ? ScanParser.parseWifi(item.raw) : const <String, String>{};
    final password = wifi['P'] ?? '';
    final hasPassword = isWifi && password.isNotEmpty;

    final smart = SmartActions.primaryFor(item);
    final details =
        _details(item)?.where((e) => e.$2.trim().isNotEmpty).toList();
    final primaryIsCopy = !isUrl && smart == null && !hasPassword;
    final host = isUrl ? (Uri.tryParse(UrlUtils.normalize(item.raw))?.host ?? '') : '';

    final Widget primary = isUrl
        ? PrimaryButton(
            icon: Icons.open_in_new_rounded, label: 'Open link', onTap: _open)
        : smart != null
            ? PrimaryButton(
                icon: smart.icon, label: smart.label, onTap: smart.run)
            : hasPassword
                ? PrimaryButton(
                    icon: Icons.key_rounded,
                    label: 'Copy password',
                    onTap: () => _copy(password))
                : PrimaryButton(
                    icon: Icons.copy_rounded,
                    label: isText ? 'Copy all' : 'Copy',
                    onTap: () => _copy(item.raw));

    final others = <Widget>[
      if (!primaryIsCopy)
        SecondaryButton(
          icon: Icons.copy_rounded,
          label: 'Copy',
          onTap: () => _copy(item.raw),
        ),
      SecondaryButton(
        icon: Icons.ios_share_rounded,
        label: 'Share',
        onTap: () => Share.share(item.raw),
      ),
      SecondaryButton(
        icon: Icons.folder_open_rounded,
        label: 'Collection',
        onTap: () => CollectionPicker.show(item),
      ),
    ];

    return AppScaffold(
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        children: [
          const ResultTopBar(title: 'Scan result'),
          const Gap(AppSpacing.md),

          // Hero: type icon, title, chips
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: item.type.tint,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Icon(item.type.icon,
                      size: 27, color: p.readable(item.type.color)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleLarge?.copyWith(
                            fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ResultChip(
                            label: item.type.label,
                            fg: item.type.color,
                            bg: item.type.tint,
                          ),
                          if (_report != null)
                            FutureBuilder<ShieldReport>(
                              future: _report,
                              builder: (_, snap) {
                                if (!snap.hasData) {
                                  return const SizedBox.shrink();
                                }
                                final r = snap.data!;
                                final col = _verdictColor(r.score);
                                return ResultChip(
                                  label: '${r.verdict} ${r.score}',
                                  fg: col,
                                  bg: col.withAlpha(35),
                                  icon: Icons.shield_rounded,
                                );
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Gap(AppSpacing.sm),

          // Content
          if (isWifi)
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _Field(label: 'Network', value: wifi['S'] ?? '-'),
                  _Field(label: 'Security', value: wifi['T'] ?? 'None'),
                  if (hasPassword)
                    _Field(
                      label: 'Password',
                      value: _showPass ? password : '••••••••',
                      selectable: _showPass,
                      trailing: IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() => _showPass = !_showPass),
                        icon: Icon(
                          _showPass
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          size: 20,
                          color: p.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
            )
          else if (details != null && details.isNotEmpty)
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  for (final d in details) _Field(label: d.$1, value: d.$2),
                ],
              ),
            )
          else ...[
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(isUrl ? 'Website' : 'Scanned content',
                      style: t.bodySmall),
                  const SizedBox(height: 6),
                  if (host.isNotEmpty) ...[
                    Text(host,
                        style: t.titleLarge?.copyWith(
                            fontSize: 20, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                  ],
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        item.raw,
                        style: host.isNotEmpty ? t.bodySmall : t.bodyMedium,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isUrl) ...[
              const Gap(AppSpacing.sm),
              LinkShieldCard(url: item.raw, future: _report),
            ],
          ],
          const Gap(AppSpacing.md),

          ActionGrid(primary: primary, others: others),
          const Gap(AppSpacing.xs),

          // Note
          TextField(
            controller: _noteCtrl,
            onChanged: _onNoteChanged,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'Add a note',
              hintStyle: TextStyle(color: p.textFaint),
              prefixIcon:
                  Icon(Icons.edit_note_rounded, color: p.textMuted),
              filled: true,
              fillColor: p.glassFill,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(color: p.glassBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: AppColors.violet),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => Get.back(),
              child: const Text('Scan again'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    this.trailing,
    this.selectable = true,
  });
  final String label;
  final String value;
  final Widget? trailing;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(width: 90, child: Text(label, style: t.bodySmall)),
          Expanded(
            child: selectable
                ? SelectableText(value,
                    style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600))
                : Text(value,
                    style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}