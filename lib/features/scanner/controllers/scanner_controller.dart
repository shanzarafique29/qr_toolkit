import 'dart:async';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_toolkit/core/services/link_shield_service.dart';
import 'package:qr_toolkit/core/services/settings_service.dart';
import 'package:qr_toolkit/core/utils/url_utils.dart';
import 'package:qr_toolkit/features/batch/views/batch_scan_view.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/utils/scan_actions.dart';
import '../../../core/utils/scan_parser.dart';
import '../../../data/models/scan_item.dart';
import '../../../data/models/scan_type.dart';
import '../../../data/repositories/scan_repository.dart';
import '../views/widgets/result_sheet.dart';

enum ScanMode {
  qr('QR'),
  barcode('Barcode'),
  batch('Batch'); // opens its own screen

  const ScanMode(this.label);
  final String label;
}

class ScannerController extends GetxController {
  final _repo = Get.find<ScanRepository>();
  final _settings = Get.find<SettingsService>();

  final camera = MobileScannerController(detectionSpeed: DetectionSpeed.normal);

  final mode = ScanMode.qr.obs;
  final zoom = 1.0.obs; // 1x to 5x
  final torchOn = false.obs;
  final autoDetect = true.obs;

  /// Last detected code (shown in the pill under the frame).
  final detected = Rxn<ScanItem>();

  bool _busy = false; // true while a result screen or picker is open
  bool _leavingToBatch = false;
  final _recent = <String>{}; // dedupe for continuous mode (short window)
  final _savedIds = <String>{}; // items already saved by continuous mode
  Timer? _clearTimer;
  double _zoomBase = 1;

  // Last time each code was seen by the camera. A code still in front of the
  // lens is not scanned again until it has been out of view for [_gap].
  final _lastSeen = <String, DateTime>{};
  static const _gap = Duration(seconds: 2);

  /// 2D matrix codes belong to QR mode, everything else to Barcode mode.
  static const _matrix = {
    BarcodeFormat.qrCode,
    BarcodeFormat.aztec,
    BarcodeFormat.dataMatrix,
  };

  @override
  void onInit() {
    super.onInit();
    final arg = Get.arguments;
    if (arg is ScanMode && arg != ScanMode.batch) mode.value = arg;
    camera.addListener(_syncTorch);
  }

  void _syncTorch() {
    torchOn.value = camera.value.torchState == TorchState.on;
  }

  Future<void> setMode(ScanMode m) async {
    if (m == ScanMode.batch) {
      // Release this camera first, otherwise Batch opens with a black preview.
      if (_leavingToBatch) return;
      _leavingToBatch = true;
      try {
        await camera.stop();
      } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 200));
      BatchScanView.replace();
      return;
    }
    mode.value = m;
    detected.value = null;
  }

  void toggleAutoDetect() => autoDetect.toggle();

  Future<void> toggleTorch() async {
    final state = camera.value;
    if (!state.isInitialized) {
      Get.snackbar('Torch', 'Camera is starting, try again.');
      return;
    }
    if (state.torchState == TorchState.unavailable) {
      Get.snackbar('Torch', 'Flash is not available on this device.');
      return;
    }
    try {
      await camera.toggleTorch();
    } catch (_) {
      Get.snackbar('Torch', 'Could not switch the flash.');
    }
  }

  /// Slider gives 1..5, the camera expects 0..1.
  Future<void> setZoom(double x) async {
    final v = x.clamp(1.0, 5.0);
    zoom.value = v;
    try {
      await camera.setZoomScale(((v - 1) / 4).clamp(0.0, 1.0));
    } catch (_) {}
  }

  // Pinch to zoom on the preview.
  void zoomStart() => _zoomBase = zoom.value;
  void zoomUpdate(double scale) => setZoom(_zoomBase * scale);

  /// Gallery button: look for a QR/barcode inside a picked image.
  Future<void> pickFromGallery() async {
    if (_busy) return;
    _busy = true;
    try {
      await ScanActions.fromImage();
    } finally {
      _busy = false;
    }
  }

  void onDetect(BarcodeCapture capture) {
    // Always record what the camera sees, even while busy.
    final now = DateTime.now();
    final fresh = <String>{};
    for (final b in capture.barcodes) {
      final raw = b.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;
      final prev = _lastSeen[raw];
      _lastSeen[raw] = now;
      if (prev == null || now.difference(prev) >= _gap) fresh.add(raw);
    }
    if (_lastSeen.length > 60) {
      _lastSeen.removeWhere(
          (_, t) => now.difference(t) > const Duration(minutes: 1));
    }

    if (_busy) return;

    for (final b in capture.barcodes) {
      final raw = b.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;
      if (!fresh.contains(raw)) continue; // same code still in view

      final isMatrix = _matrix.contains(b.format);
      if (mode.value == ScanMode.qr && !isMatrix) continue;
      if (mode.value == ScanMode.barcode && isMatrix) continue;

      _handle(raw, b.format);
      break;
    }
  }

  /// Beep and vibration, controlled by the Settings screen.
  void _feedback() {
    if (_settings.beep.value) SystemSound.play(SystemSoundType.click);
    if (_settings.vibrate.value) HapticFeedback.mediumImpact();
  }

  void _scheduleClear([Duration d = const Duration(seconds: 3)]) {
    _clearTimer?.cancel();
    _clearTimer = Timer(d, () => detected.value = null);
  }

  Future<void> _handle(String raw, BarcodeFormat format) async {
    final item = ScanParser.build(raw, format);
    final continuous = _settings.continuousScan.value;

    // Continuous: ignore the same code for a few seconds.
    if (continuous) {
      if (!_recent.add(raw)) return;
      Timer(const Duration(seconds: 4), () => _recent.remove(raw));
    }

    _feedback();

    // Auto-open only when Link Shield verified the link as Safe.
    if (item.type == ScanType.url && _settings.autoOpenLinks.value) {
      if (await _autoOpen(item)) return;
    }

    // Continuous: save right away, keep the camera running.
    if (continuous) {
      await _repo.add(item);
      _savedIds.add(item.id);
      detected.value = item;
      _scheduleClear(const Duration(seconds: 4));
      return;
    }

    detected.value = item;
    if (autoDetect.value) {
      await openDetected();
    } else {
      // Manual mode: user taps the pill to open the result.
      _scheduleClear();
    }
  }

  /// Returns true if the link was opened. Returns false (nothing opened,
  /// nothing saved) when the link is not verified Safe.
  Future<bool> _autoOpen(ScanItem item) async {
    _busy = true;
    try {
      ShieldReport report;
      try {
        report = await LinkShieldService()
            .analyze(item.raw)
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        Get.snackbar(
            'Link not auto-opened', 'Could not check it, see the result.');
        return false;
      }
      if (!report.complete || report.score < 80) {
        Get.snackbar('Link not auto-opened',
            'Link Shield score ${report.score}. Check the result first.');
        return false;
      }

      await _repo.add(item);
      final uri = Uri.tryParse(UrlUtils.normalize(item.raw));
      if (uri != null) {
        try {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } catch (_) {
          Get.snackbar('Cannot open', 'No app found to open this link.');
        }
      }
      await Future<void>.delayed(const Duration(seconds: 2));
      return true;
    } finally {
      _busy = false;
    }
  }

  /// Saves the detected code (if not saved yet) and shows the result screen.
  Future<void> openDetected() async {
    final item = detected.value;
    if (item == null || _busy) return;
    _busy = true;
    _clearTimer?.cancel();
    try {
      // Continuous mode already saved this item.
      if (!_savedIds.remove(item.id)) {
        await _repo.add(item);
      }
      await ResultSheet.show(item);
      detected.value = null;
      // Small cooldown so the same code does not re-trigger instantly.
      await Future<void>.delayed(const Duration(milliseconds: 1200));
    } finally {
      // Even if saving or the result screen throws, the scanner must recover.
      _busy = false;
    }
  }

  @override
  void onClose() {
    _clearTimer?.cancel();
    camera.removeListener(_syncTorch);
    camera.dispose();
    super.onClose();
  }
}