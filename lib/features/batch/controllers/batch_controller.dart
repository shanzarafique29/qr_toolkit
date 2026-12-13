import 'dart:async';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_toolkit/core/services/settings_service.dart';
import '../../../core/utils/csv_export.dart';
import '../../../core/utils/scan_parser.dart';
import '../../../data/models/scan_item.dart';
import '../../../data/repositories/scan_repository.dart';

class BatchController extends GetxController {
  final _repo = Get.find<ScanRepository>();
  final _settings = Get.find<SettingsService>();

  // noDuplicates: the same code in front of the camera is reported only once.
  final camera = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  /// Scans of this session, newest first.
  final items = <ScanItem>[].obs;

  /// Last skipped duplicate, shown in the banner for a moment.
  final duplicate = RxnString();

  final torchOn = false.obs;

  /// Goes up by one on every successful scan (drives the green flash).
  final scanTick = 0.obs;

  /// True while the CSV is being created / the share sheet is open.
  final exporting = false.obs;

  final _seen = <String>{};
  Timer? _dupTimer;
  bool _paused = false; // true while the share sheet is open

  @override
  void onInit() {
    super.onInit();
    camera.addListener(_syncTorch);
  }

  void _syncTorch() {
    torchOn.value = camera.value.torchState == TorchState.on;
  }

  Future<void> toggleTorch() async {
    final state = camera.value;
    if (!state.isInitialized || state.torchState == TorchState.unavailable) {
      Get.snackbar('Torch', 'Flash is not available right now.');
      return;
    }
    HapticFeedback.selectionClick();
    try {
      await camera.toggleTorch();
    } catch (_) {
      Get.snackbar('Torch', 'Could not switch the flash.');
    }
  }

  void onDetect(BarcodeCapture capture) {
    if (_paused) return;

    for (final b in capture.barcodes) {
      final raw = b.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;

      if (_seen.contains(raw)) {
        _flagDuplicate(raw);
        continue;
      }

      _seen.add(raw);
      final item = ScanParser.build(raw, b.format);
      items.insert(0, item);
      _repo.add(item); // saved to History right away
      scanTick.value++;
      _feedback();
    }
  }

  /// Beep and vibration, controlled by the Settings screen.
  void _feedback() {
    if (_settings.beep.value) SystemSound.play(SystemSoundType.click);
    if (_settings.vibrate.value) HapticFeedback.mediumImpact();
  }

  void _flagDuplicate(String raw) {
    duplicate.value = raw;
    if (_settings.vibrate.value) HapticFeedback.lightImpact();
    _dupTimer?.cancel();
    _dupTimer = Timer(const Duration(seconds: 2), () {
      if (!isClosed) duplicate.value = null;
    });
  }

  /// Removes a wrong scan from this session and from History.
  /// The list is updated first (synchronously) so swipe-to-delete works.
  Future<void> remove(ScanItem item) async {
    items.removeWhere((e) => e.id == item.id);
    _seen.remove(item.raw);
    await _repo.delete(item.id);
  }

  /// Exports the session as CSV, then leaves the screen.
  /// FIX: if the export failed, `_paused` stayed true forever and the
  /// camera stopped adding scans. Now it is always reset.
  Future<void> finish() async {
    if (exporting.value) return;
    if (items.isEmpty) {
      Get.back();
      return;
    }
    exporting.value = true;
    _paused = true;
    try {
      // Oldest first reads better in a spreadsheet.
      await CsvExport.share(items.reversed.toList(), name: 'qr_toolkit_batch');
      Get.back();
    } catch (_) {
      Get.snackbar(
        'Export failed',
        'Could not create the CSV. Your scans are still saved in History.',
      );
    } finally {
      _paused = false;
      if (!isClosed) exporting.value = false;
    }
  }

  @override
  void onClose() {
    _dupTimer?.cancel();
    camera.removeListener(_syncTorch);
    camera.dispose();
    super.onClose();
  }
}