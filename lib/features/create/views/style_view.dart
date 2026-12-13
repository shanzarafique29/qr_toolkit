import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/qr_render.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/code_type.dart';
import '../../../data/models/created_code.dart';
import '../../../data/models/qr_style.dart';
import '../../collection/views/widgets/collection_widgets.dart';
import '../../scanner/views/widgets/result_parts.dart';
import '../controllers/style_controller.dart';
import 'widgets/create_parts.dart';

class StyleView extends StatefulWidget {
  const StyleView({
    super.key,
    required this.payload,
    required this.type,
    required this.title,
    this.existing,
  });

  final String payload;
  final CodeType type;
  final String title;
  final CreatedCode? existing;

  static bool _busy = false;

  static Future<void> _push(StyleView page) async {
    if (_busy) return;
    _busy = true;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      await Get.to(
        () => page,
        transition: Transition.cupertino,
        duration: const Duration(milliseconds: 250),
      );
    } finally {
      _busy = false;
    }
  }

  /// Opens the editor for a new code.
  static Future<void> open({
    required String payload,
    required CodeType type,
    required String title,
  }) =>
      _push(StyleView(payload: payload, type: type, title: title));

  /// Opens the editor for a code from "Recently created".
  static Future<void> openSaved(CreatedCode item) => _push(StyleView(
        payload: item.payload,
        type: item.type,
        title: item.title,
        existing: item,
      ));

  @override
  State<StyleView> createState() => _StyleViewState();
}

class _StyleViewState extends State<StyleView> {
  // A unique tag per page, so a late dispose of an old page can never delete
  // the controller of a newly opened one.
  late final String _tag = identityHashCode(this).toString();

  late final StyleController c = Get.put(
    StyleController(
      payload: widget.payload,
      type: widget.type,
      title: widget.title,
      existing: widget.existing,
    ),
    tag: _tag,
  );

  static const _tabs = [
    ('Shape', Icons.grid_view_rounded),
    ('Eyes', Icons.visibility_rounded),
    ('Color', Icons.palette_rounded),
    ('Logo', Icons.add_photo_alternate_rounded),
  ];

  static const _fgColors = <Color>[
    Color(0xFF000000),
    Color(0xFF5B3DF5),
    Color(0xFF1F4FD8),
    Color(0xFF0F9D8A),
    Color(0xFFE8590C),
    Color(0xFFC92A2A),
  ];

  // null means a transparent background
  static const _bgColors = <Color?>[
    Color(0xFFFFFFFF),
    Color(0xFFFFF4E0),
    Color(0xFFE7F1FF),
    null,
  ];

  // name, code color, background
  static const _presets = [
    ('Classic', Color(0xFF000000), Color(0xFFFFFFFF)),
    ('Violet', Color(0xFF5B3DF5), Color(0xFFFFFFFF)),
    ('Ocean', Color(0xFF1F4FD8), Color(0xFFE7F1FF)),
    ('Mint', Color(0xFF0F9D8A), Color(0xFFFFFFFF)),
    ('Sunset', Color(0xFFE8590C), Color(0xFFFFF4E0)),
    ('Ruby', Color(0xFFC92A2A), Color(0xFFFFFFFF)),
  ];

  @override
  void dispose() {
    Get.delete<StyleController>(tag: _tag);
    super.dispose();
  }

  Future<bool> _confirmDiscard() async {
    return await Get.dialog<bool>(
          AlertDialog(
            title: const Text('Discard changes?'),
            content: const Text('Your style changes were not saved.'),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Keep editing'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: () => Get.back(result: true),
                child: const Text('Discard'),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;

    // An edited saved code asks before it is thrown away.
    return Obx(() => PopScope(
          canPop: !(widget.existing != null && c.dirty.value),
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            if (await _confirmDiscard()) Get.back();
          },
          child: AppScaffold(
            body: Column(
              children: [
                // Header
                Row(
                  children: [
                    GlassCircleButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Style',
                              style: t.titleLarge?.copyWith(
                                  fontSize: 20, fontWeight: FontWeight.w800)),
                          Text(
                            widget.existing == null
                                ? 'Step 2 of 2: make it yours'
                                : 'Edit saved code',
                            style: t.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    GlassCircleButton(
                      icon: Icons.restart_alt_rounded,
                      onTap: c.reset,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                StepBar(step: widget.existing == null ? 2 : 2),
                const SizedBox(height: AppSpacing.sm),

                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(
                        top: AppSpacing.sm, bottom: AppSpacing.md),
                    children: [
                      _preview(p),
                      _warning(p, t),
                      const SizedBox(height: AppSpacing.md),
                      _segmented(p),
                      const SizedBox(height: AppSpacing.md),

                      // Tab content, with a short fade between tabs
                      Obx(() {
                        final index = c.tab.value;
                        final s = c.style.value;
                        return AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          layoutBuilder: (current, previous) => Stack(
                            alignment: Alignment.topLeft,
                            children: [...previous, ?current],
                          ),
                          child: KeyedSubtree(
                            key: ValueKey(index),
                            child: _tabBody(index, s, t, p),
                          ),
                        );
                      }),
                      const SizedBox(height: AppSpacing.lg),

                      // Export
                      Text('Export',
                          style: t.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      Obx(() => Row(
                            children: [
                              for (final f in ExportFormat.values) ...[
                                Expanded(
                                  child: _ExportButton(
                                    format: f,
                                    enabled: !c.exporting.value &&
                                        c.matrix.value != null,
                                    onTap: () => c.export(f),
                                  ),
                                ),
                                if (f != ExportFormat.values.last)
                                  const SizedBox(width: 10),
                              ],
                            ],
                          )),
                      Obx(() => c.exporting.value
                          ? const Padding(
                              padding: EdgeInsets.only(top: 10),
                              child: LinearProgressIndicator(minHeight: 2),
                            )
                          : const SizedBox.shrink()),
                    ],
                  ),
                ),

                // Always-visible action
                Obx(() {
                  final blocked = c.saving.value || c.matrix.value == null;
                  return Opacity(
                    opacity: blocked ? 0.6 : 1,
                    child: IgnorePointer(
                      ignoring: blocked,
                      child: PrimaryButton(
                        icon: Icons.check_rounded,
                        label: c.saving.value
                            ? 'Saving...'
                            : (widget.existing == null
                                ? 'Save code'
                                : 'Save changes'),
                        onTap: c.save,
                      ),
                    ),
                  );
                }),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ));
  }

  // Live preview. The light plate is fixed on purpose:
  // the QR must always sit on a light background, whatever the theme.
  Widget _preview(AppPalette p) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: p.glassFill,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: p.glassBorder),
      ),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFEDEDF2),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: RepaintBoundary(
            child: Obx(() {
              final m = c.matrix.value;
              if (m == null) {
                return SizedBox(
                  width: 240,
                  height: 240,
                  child: Center(
                    child: Text(
                      c.error.value ?? 'Preparing...',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.black87),
                    ),
                  ),
                );
              }
              return CustomPaint(
                size: const Size.square(240),
                painter: StyledQrPainter(
                  matrix: m,
                  style: c.style.value,
                  logo: c.logo.value,
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _warning(AppPalette p, TextTheme t) {
    return Obx(() {
      final w = c.warning;
      if (w == null) return const SizedBox(height: 4);
      final col = p.readable(AppColors.amber);
      return Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.amber.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.warning_amber_rounded, size: 18, color: col),
            const SizedBox(width: 8),
            Expanded(
              child: Text(w, style: t.bodySmall?.copyWith(color: col)),
            ),
          ],
        ),
      );
    });
  }

  Widget _segmented(AppPalette p) {
    return Obx(() => Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.glassFill,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.glassBorder),
          ),
          child: Row(
            children: [
              for (var i = 0; i < _tabs.length; i++)
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      c.tab.value = i;
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        gradient: c.tab.value == i
                            ? AppColors.primaryGradient
                            : null,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            _tabs[i].$2,
                            size: 18,
                            color: c.tab.value == i
                                ? AppColors.onGradient
                                : p.textMuted,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _tabs[i].$1,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: c.tab.value == i
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: c.tab.value == i
                                  ? AppColors.onGradient
                                  : p.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ));
  }

  Widget _tabBody(int index, QrStyle s, TextTheme t, AppPalette p) {
    switch (index) {
      case 0:
        return SizedBox(
          width: double.infinity,
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final shape in QrShape.values)
              _Pill(
                label: shape.label,
                selected: s.shape == shape,
                onTap: () => c.setShape(shape),
              ),
          ]),
        );
      case 1:
        return SizedBox(
          width: double.infinity,
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final eye in QrEyeShape.values)
              _Pill(
                label: eye.label,
                selected: s.eye == eye,
                onTap: () => c.setEye(eye),
              ),
          ]),
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Presets',
                style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            SizedBox(
              height: 84,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _presets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final pr = _presets[i];
                  final on = s.fg.toARGB32() == pr.$2.toARGB32() &&
                      s.bg?.toARGB32() == pr.$3.toARGB32();
                  return _PresetCard(
                    name: pr.$1,
                    fg: pr.$2,
                    bg: pr.$3,
                    selected: on,
                    onTap: () => c.applyPreset(pr.$2, pr.$3),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            Text('Code color',
                style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Wrap(spacing: 12, runSpacing: 12, children: [
              for (final col in _fgColors)
                _Swatch(
                  color: col,
                  selected: s.fg.toARGB32() == col.toARGB32(),
                  onTap: () => c.setFg(col),
                ),
            ]),
            const SizedBox(height: 18),
            Text('Background',
                style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Wrap(spacing: 12, runSpacing: 12, children: [
              for (final col in _bgColors)
                _Swatch(
                  color: col,
                  selected: col == null
                      ? s.bg == null
                      : s.bg?.toARGB32() == col.toARGB32(),
                  onTap: () => c.setBg(col),
                ),
            ]),
          ],
        );
      default:
        final logo = s.logoBytes;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: p.glassFill,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.glassBorder),
                  ),
                  child: logo == null
                      ? Icon(Icons.image_outlined,
                          size: 30, color: p.textFaint)
                      : Image.memory(logo, fit: BoxFit.cover),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: c.pickLogo,
                        icon: const Icon(Icons.image_rounded, size: 18),
                        label:
                            Text(logo == null ? 'Choose logo' : 'Change logo'),
                      ),
                      if (logo != null)
                        TextButton(
                          onPressed: c.removeLogo,
                          child: const Text('Remove'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'A logo covers the center, so the code gets more error '
              'correction. Scan it once before sharing.',
              style: t.bodySmall,
            ),
          ],
        );
    }
  }
}

class _Pill extends StatelessWidget {
  const _Pill(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = selected ? Colors.white : p.textPrimary;
    return Material(
      color: selected ? AppColors.violet : p.glassFill,
      shape: StadiumBorder(
        side: BorderSide(
            color: selected ? AppColors.violet : p.glassBorderStrong),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(Icons.check_rounded, size: 15, color: Colors.white),
                const SizedBox(width: 6),
              ],
              Text(label, style: TextStyle(color: fg, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(
      {required this.color, required this.selected, required this.onTap});
  final Color? color; // null shows the "no color" swatch
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color ?? Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? p.accent : p.glassBorderStrong,
            width: selected ? 3 : 1,
          ),
        ),
        child: color == null
            ? Icon(Icons.block_rounded, size: 18, color: p.textMuted)
            : (selected
                ? Icon(Icons.check_rounded,
                    size: 18,
                    color: color!.computeLuminance() > 0.5
                        ? Colors.black87
                        : Colors.white)
                : null),
      ),
    );
  }
}

class _PresetCard extends StatelessWidget {
  const _PresetCard({
    required this.name,
    required this.fg,
    required this.bg,
    required this.selected,
    required this.onTap,
  });
  final String name;
  final Color fg;
  final Color bg;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? p.accent : p.glassBorderStrong,
                width: selected ? 3 : 1,
              ),
            ),
            child: Icon(Icons.qr_code_2_rounded, size: 32, color: fg),
          ),
          const SizedBox(height: 6),
          Text(name,
              style: TextStyle(
                  fontSize: 11.5,
                  color: selected ? p.textPrimary : p.textMuted,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
        ],
      ),
    );
  }
}

class _ExportButton extends StatelessWidget {
  const _ExportButton(
      {required this.format, required this.enabled, required this.onTap});
  final ExportFormat format;
  final bool enabled;
  final VoidCallback onTap;

  IconData get _icon => switch (format) {
        ExportFormat.png => Icons.image_rounded,
        ExportFormat.svg => Icons.code_rounded,
        ExportFormat.pdf => Icons.picture_as_pdf_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = BorderRadius.circular(16);
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: p.glassFill,
            borderRadius: radius,
            border: Border.all(color: p.glassBorderStrong),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: enabled
                ? () {
                    HapticFeedback.selectionClick();
                    onTap();
                  }
                : null,
            child: SizedBox(
              height: 62,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_icon, size: 20, color: p.textPrimary),
                  const SizedBox(height: 4),
                  Text(
                    format.name.toUpperCase(),
                    style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}