import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/scan_collection.dart';
import '../../../../data/repositories/collection_repository.dart';
import '../../../scanner/views/widgets/result_parts.dart';
import 'collection_widgets.dart';

/// Bottom sheet to create or edit a collection.
class CollectionEditor {
  /// Returns the saved collection, or null if the sheet was dismissed.
  static Future<ScanCollection?> show({ScanCollection? existing}) {
    final p = Get.context?.palette ?? AppPalette.dark;
    return Get.bottomSheet<ScanCollection>(
      _EditorSheet(existing: existing),
      backgroundColor: p.sheetSolid,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    );
  }
}

class _EditorSheet extends StatefulWidget {
  const _EditorSheet({this.existing});
  final ScanCollection? existing;

  @override
  State<_EditorSheet> createState() => _EditorSheetState();
}

class _EditorSheetState extends State<_EditorSheet> {
  final _repo = Get.find<CollectionRepository>();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late int _color = (widget.existing?.colorIndex ?? 0)
      .clamp(0, CollectionStyle.colors.length - 1);
  late int _icon = (widget.existing?.iconIndex ?? 4)
      .clamp(0, CollectionStyle.icons.length - 1);
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a name');
      return;
    }
    final taken = _repo.items.any((c) =>
        c.id != widget.existing?.id &&
        c.name.toLowerCase() == name.toLowerCase());
    if (taken) {
      setState(() => _error = 'A collection with this name already exists');
      return;
    }

    setState(() => _saving = true);
    final col = ScanCollection(
      id: widget.existing?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      colorIndex: _color,
      iconIndex: _icon,
    );
    try {
      if (widget.existing == null) {
        await _repo.add(col);
      } else {
        await _repo.update(col);
      }
      Get.back(result: col);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save, try again';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final accent = CollectionStyle.colors[_color];
    final editing = widget.existing != null;
    final name = _name.text.trim();

    return Padding(
      // Keeps the sheet above the keyboard.
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              Text(editing ? 'Edit collection' : 'New collection',
                  style: t.titleLarge
                      ?.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),

              // Live preview
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.glassFill,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.glassBorder),
                ),
                child: Row(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: CollectionBadge(
                        key: ValueKey('$_color-$_icon'),
                        color: accent,
                        icon: CollectionStyle.icons[_icon],
                        size: 50,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        name.isEmpty ? 'Collection name' : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: name.isEmpty ? p.textFaint : p.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              TextField(
                controller: _name,
                maxLength: 24,
                autofocus: !editing,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                onChanged: (_) => setState(() => _error = null),
                decoration: InputDecoration(
                  hintText: 'Name',
                  hintStyle: TextStyle(color: p.textFaint),
                  counterText: '',
                  errorText: _error,
                  filled: true,
                  fillColor: p.glassFill,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: p.glassBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: accent, width: 1.6),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text('Color',
                  style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 0; i < CollectionStyle.colors.length; i++)
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _color = i);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: CollectionStyle.colors[i],
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _color == i
                                ? p.textPrimary
                                : Colors.transparent,
                            width: 2.5,
                          ),
                          boxShadow: _color == i
                              ? [
                                  BoxShadow(
                                    color: CollectionStyle.colors[i]
                                        .withOpacity(0.5),
                                    blurRadius: 10,
                                  ),
                                ]
                              : null,
                        ),
                        child: _color == i
                            ? const Icon(Icons.check_rounded,
                                size: 18, color: Colors.white)
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),

              Text('Icon',
                  style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (var i = 0; i < CollectionStyle.icons.length; i++)
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _icon = i);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _icon == i ? accent : p.glassFill,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _icon == i ? accent : p.glassBorder,
                          ),
                        ),
                        child: Icon(
                          CollectionStyle.icons[i],
                          size: 22,
                          color: _icon == i ? Colors.white : p.textPrimary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 22),

              Opacity(
                opacity: _saving ? 0.6 : 1,
                child: PrimaryButton(
                  icon: Icons.check_rounded,
                  label: editing ? 'Save changes' : 'Create collection',
                  onTap: _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}