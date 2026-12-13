import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/utils/qr_render.dart';
import '../../../data/models/code_type.dart';
import '../../../data/models/created_code.dart';
import '../../../data/models/qr_style.dart';
import '../../../data/repositories/created_repository.dart';

enum ExportFormat { png, svg, pdf }

class StyleController extends GetxController {
  StyleController({
    required this.payload,
    required this.type,
    required this.title,
    this.existing,
  });

  final String payload; // text inside the QR
  final CodeType type;
  final String title;
  final CreatedCode? existing; // set when opened from "Recently created"

  final _repo = Get.find<CreatedRepository>();

  final style = const QrStyle().obs;
  final matrix = Rxn<QrMatrix>();
  final logo = Rxn<ui.Image>();
  final error = RxnString();
  final tab = 0.obs;
  final exporting = false.obs;
  final saving = false.obs;

  /// True once the user changed something (used to ask before leaving).
  final dirty = false.obs;

  String? _savedId;

  @override
  void onInit() {
    super.onInit();
    _init();
  }

  Future<void> _init() async {
    final e = existing;
    if (e != null) {
      style.value = e.style;
      _savedId = e.id;
      final bytes = e.style.logoBytes;
      if (bytes != null) {
        try {
          logo.value = await _decode(bytes);
        } catch (_) {
          logo.value = null; // damaged logo: show the code without it
        }
      }
    }
    _rebuild();
  }

  Future<ui.Image> _decode(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 256);
    return (await codec.getNextFrame()).image;
  }

  /// Rebuilds the QR grid. A logo needs higher error correction.
  void _rebuild() {
    try {
      matrix.value = QrMatrix.build(
        payload,
        highEc: style.value.logoBytes != null,
      );
      error.value = null;
    } catch (_) {
      matrix.value = null;
      error.value = 'Too much data for one QR code. Please shorten it.';
    }
  }

  void setShape(QrShape s) {
    style.value = style.value.copyWith(shape: s);
    dirty.value = true;
  }

  void setEye(QrEyeShape e) {
    style.value = style.value.copyWith(eye: e);
    dirty.value = true;
  }

  void setFg(Color c) {
    style.value = style.value.copyWith(fg: c);
    dirty.value = true;
  }

  void setBg(Color? c) {
    style.value = c == null
        ? style.value.copyWith(transparentBg: true)
        : style.value.copyWith(bg: c);
    dirty.value = true;
  }

  /// One tap sets both colors.
  void applyPreset(Color fg, Color bg) {
    setFg(fg);
    setBg(bg);
  }

  /// Back to the default look (no logo).
  void reset() {
    style.value = const QrStyle();
    logo.value = null;
    _rebuild();
    dirty.value = true;
  }

  Future<void> pickLogo() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final image = await _decode(bytes);
      style.value = style.value.copyWith(logoBytes: bytes);
      logo.value = image;
      _rebuild();
      dirty.value = true;
    } catch (_) {
      Get.snackbar('Logo', 'Could not use this image. Try another one.');
    }
  }

  void removeLogo() {
    style.value = style.value.copyWith(clearLogo: true);
    logo.value = null;
    _rebuild();
    dirty.value = true;
  }

  /// Warns when the colors may make the code hard to scan.
  String? get warning {
    final s = style.value;
    final bg = s.bg ?? Colors.white;
    final l1 = s.fg.computeLuminance();
    final l2 = bg.computeLuminance();
    if (l1 > l2) {
      return 'Light code on a dark background: some scanners cannot read it.';
    }
    final ratio = (l2 + 0.05) / (l1 + 0.05);
    if (ratio < 3) return 'Low contrast: this code may be hard to scan.';
    return null;
  }

  /// Saves, then returns the user to where they came from:
  /// a new code goes back to the Create screen, an edited one goes back one step.
  Future<void> save() async {
    if (saving.value || matrix.value == null) return;
    saving.value = true;
    try {
      final now = DateTime.now();
      final wasNew = existing == null;
      final item = CreatedCode(
        id: _savedId ?? now.microsecondsSinceEpoch.toString(),
        typeName: type.name,
        title: title,
        payload: payload,
        style: style.value,
        createdAt: existing?.createdAt ?? now,
      );
      if (_savedId == null) {
        await _repo.add(item);
      } else {
        await _repo.update(item);
      }
      _savedId = item.id;
      dirty.value = false;

      if (wasNew) {
        Get.until((r) => r.isFirst);
      } else {
        Get.back();
      }
      Get.snackbar(
        'Saved',
        wasNew ? 'Added to Recently created.' : 'Changes saved.',
        duration: const Duration(seconds: 2),
      );
    } catch (_) {
      Get.snackbar('Save failed', 'Could not save this code.');
    } finally {
      saving.value = false;
    }
  }

  Future<void> export(ExportFormat format) async {
    final m = matrix.value;
    if (m == null || exporting.value) return;
    exporting.value = true;
    File? file;
    try {
      final st = style.value;
      late final Uint8List bytes;
      late final String ext;
      late final String mime;

      switch (format) {
        case ExportFormat.png:
          bytes = await QrRender.png(m, st, logo.value);
          ext = 'png';
          mime = 'image/png';
        case ExportFormat.svg:
          bytes = Uint8List.fromList(utf8.encode(QrRender.svg(m, st)));
          ext = 'svg';
          mime = 'image/svg+xml';
        case ExportFormat.pdf:
          final png = await QrRender.png(m, st, logo.value);
          bytes = await QrRender.pdf(png);
          ext = 'pdf';
          mime = 'application/pdf';
      }

      final dir = await getTemporaryDirectory();
      file = File(
          '${dir.path}/qr_toolkit_${DateTime.now().millisecondsSinceEpoch}.$ext');
      await file.writeAsBytes(bytes);
      await Share.shareXFiles([XFile(file.path, mimeType: mime)]);
    } catch (_) {
      Get.snackbar('Export failed', 'Could not create the file.');
    } finally {
      exporting.value = false;
      // The shared copy is no longer needed.
      try {
        await file?.delete();
      } catch (_) {}
    }
  }

  @override
  void onClose() {
    logo.value?.dispose();
    super.onClose();
  }
}