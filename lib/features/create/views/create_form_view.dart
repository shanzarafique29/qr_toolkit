import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/url_utils.dart';
import '../../../core/widgets/app_input.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/code_type.dart';
import '../../collection/views/widgets/collection_widgets.dart';
import '../../scanner/views/widgets/result_parts.dart';
import 'style_view.dart';
import 'widgets/create_parts.dart';

/// One form screen for every code type. Fields come from [CodeType.fields].
class CreateFormView extends StatefulWidget {
  const CreateFormView({super.key, required this.type});
  final CodeType type;

  static bool _busy = false;

  /// Opens the form once. Double taps and taps during the transition are
  /// ignored, and the keyboard is closed first so the animation stays smooth.
  static Future<void> open(CodeType type) async {
    if (_busy) return;
    _busy = true;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      await Get.to(
        () => CreateFormView(type: type),
        transition: Transition.cupertino,
        duration: const Duration(milliseconds: 250),
      );
    } finally {
      _busy = false;
    }
  }

  @override
  State<CreateFormView> createState() => _CreateFormViewState();
}

class _CreateFormViewState extends State<CreateFormView> {
  final _formKey = GlobalKey<FormState>();
  final _ctrls = <String, TextEditingController>{};
  final _values = <String, String>{}; // dropdown, toggle and date values
  String? _lastTextKey; // last text field: keyboard shows "Done"

  static const _textKinds = [
    FieldKind.text,
    FieldKind.multiline,
    FieldKind.phone,
    FieldKind.email,
    FieldKind.url,
    FieldKind.number,
  ];

  @override
  void initState() {
    super.initState();
    final soon = DateTime.now().add(const Duration(hours: 1));
    final start = DateTime(soon.year, soon.month, soon.day, soon.hour);
    var firstDate = true;

    for (final f in widget.type.fields) {
      if (_textKinds.contains(f.kind)) {
        _ctrls[f.key] = TextEditingController();
        _lastTextKey = f.key;
      } else if (f.kind == FieldKind.dropdown) {
        _values[f.key] = f.options.first;
      } else if (f.kind == FieldKind.toggle) {
        _values[f.key] = 'false';
      } else if (f.kind == FieldKind.dateTime) {
        _values[f.key] = (firstDate ? start : start.add(const Duration(hours: 1)))
            .toIso8601String();
        firstDate = false;
      }
    }
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> _collect() => {
        ..._values,
        for (final e in _ctrls.entries) e.key: e.value.text.trim(),
      };

  String? _validate(FieldSpec f, String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return f.required ? 'Required' : null;
    switch (f.kind) {
      case FieldKind.email:
        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
          return 'Enter a valid email';
        }
        break;
      case FieldKind.phone:
        if (t.replaceAll(RegExp(r'[^0-9]'), '').length < 7) {
          return 'Enter a valid phone number';
        }
        // WhatsApp needs the country code: no leading 0, e.g. 923001234567
        if (widget.type == CodeType.whatsapp) {
          final d = t.replaceAll(RegExp(r'[^0-9]'), '');
          if (d.startsWith('0') || d.length < 10) {
            return 'Use country code, e.g. 923001234567';
          }
        }
        break;
      case FieldKind.url:
        if (!UrlUtils.looksLikeUrl(t)) {
          return 'Enter a valid link, e.g. example.com';
        }
        break;
      case FieldKind.number:
        if (double.tryParse(t) == null) return 'Enter a number';
        break;
      default:
        break;
    }
    return null;
  }

  void _continue() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.mediumImpact();
      return;
    }
    final data = _collect();
    final err = widget.type.crossCheck(data);
    if (err != null) {
      Get.snackbar('Check your input', err);
      return;
    }
    StyleView.open(
      payload: widget.type.build(data),
      type: widget.type,
      title: widget.type.titleOf(data),
    );
  }

  String _fmt(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '${d.day}/${d.month}/${d.year}, $h:$m ${d.hour >= 12 ? 'pm' : 'am'}';
  }

  Future<void> _pickDateTime(FieldSpec f) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final cur = DateTime.parse(_values[f.key]!);
    final d = await showDatePicker(
      context: context,
      initialDate: cur,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(cur),
    );
    if (t == null || !mounted) return;
    setState(() => _values[f.key] =
        DateTime(d.year, d.month, d.day, t.hour, t.minute).toIso8601String());
  }

  Future<void> _paste(TextEditingController c) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) {
      Get.snackbar('Clipboard', 'Nothing to paste.');
      return;
    }
    c.text = text;
    c.selection = TextSelection.collapsed(offset: text.length);
  }

  /// Paste when the field is empty, clear when it has text.
  Widget? _suffix(FieldSpec f, TextEditingController c, bool empty) {
    if (f.kind == FieldKind.number) return null;
    final p = context.palette;
    return IconButton(
      tooltip: empty ? 'Paste' : 'Clear',
      onPressed: empty ? () => _paste(c) : c.clear,
      icon: Icon(
        empty ? Icons.content_paste_rounded : Icons.close_rounded,
        size: 20,
        color: p.textMuted,
      ),
    );
  }

  Widget _field(FieldSpec f) {
    final p = context.palette;
    switch (f.kind) {
      case FieldKind.dropdown:
        return DropdownButtonFormField<String>(
          initialValue: _values[f.key],
          decoration: appInputDecoration(context, label: f.label, hint: f.hint),
          dropdownColor: p.sheetSolid,
          borderRadius: BorderRadius.circular(16),
          items: [
            for (final o in f.options) DropdownMenuItem(value: o, child: Text(o)),
          ],
          onChanged: (v) => setState(() => _values[f.key] = v ?? f.options.first),
        );

      case FieldKind.toggle:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: p.glassFill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.glassBorder),
          ),
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(f.label),
            activeTrackColor: AppColors.violet,
            value: _values[f.key] == 'true',
            onChanged: (v) => setState(() => _values[f.key] = v.toString()),
          ),
        );

      case FieldKind.dateTime:
        return InkWell(
          onTap: () => _pickDateTime(f),
          borderRadius: BorderRadius.circular(16),
          child: InputDecorator(
            decoration: appInputDecoration(
              context,
              label: f.label,
              suffix: Icon(Icons.calendar_month_rounded,
                  size: 20, color: p.textMuted),
            ),
            child: Text(_fmt(DateTime.parse(_values[f.key]!))),
          ),
        );

      default:
        final ctrl = _ctrls[f.key]!;
        final isLast = f.key == _lastTextKey;
        final isMulti = f.kind == FieldKind.multiline;
        return ValueListenableBuilder<TextEditingValue>(
          valueListenable: ctrl,
          builder: (_, v, _) => TextFormField(
            controller: ctrl,
            decoration: appInputDecoration(
              context,
              label: f.label,
              hint: f.hint,
              suffix: _suffix(f, ctrl, v.text.isEmpty),
            ),
            validator: (v) => _validate(f, v),
            minLines: isMulti ? 2 : 1,
            maxLines: isMulti ? 5 : 1,
            textInputAction: isMulti
                ? TextInputAction.newline
                : (isLast ? TextInputAction.done : TextInputAction.next),
            onFieldSubmitted: isLast && !isMulti ? (_) => _continue() : null,
            keyboardType: switch (f.kind) {
              FieldKind.phone => TextInputType.phone,
              FieldKind.email => TextInputType.emailAddress,
              FieldKind.url => TextInputType.url,
              FieldKind.number => const TextInputType.numberWithOptions(
                  decimal: true, signed: true),
              FieldKind.multiline => TextInputType.multiline,
              _ => TextInputType.text,
            },
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final type = widget.type;

    return AppScaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: Column(
          children: [
            // Header
            Row(
              children: [
                GlassCircleButton(
                    icon: Icons.arrow_back_rounded, onTap: () => Get.back()),
                const SizedBox(width: 12),
                TintIcon(icon: type.icon, color: type.color, tint: type.tint),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('New ${type.label} code',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleLarge?.copyWith(
                              fontSize: 18, fontWeight: FontWeight.w700)),
                      Text('Step 1 of 2: fill in the details',
                          style: t.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const StepBar(step: 1),
            const SizedBox(height: AppSpacing.sm),

            // Fields
            Expanded(
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.only(
                      top: AppSpacing.sm, bottom: AppSpacing.md),
                  children: [
                    for (final f in type.fields) ...[
                      _field(f),
                      const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
            ),

            // Always-visible action
            PrimaryButton(
              icon: Icons.arrow_forward_rounded,
              label: 'Continue to style',
              onTap: _continue,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}