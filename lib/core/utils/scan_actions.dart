import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../data/repositories/scan_repository.dart';
import '../../features/scanner/views/widgets/result_sheet.dart';
import 'scan_parser.dart';

class ScanActions {
  static bool _busy = false; // stops a double tap from opening two pickers

  /// Pick an image from the gallery, find a barcode/QR in it, save and show it.
  static Future<void> fromImage() async {
    if (_busy) return;
    _busy = true;
    // autoStart: false, so this analyzer never opens the camera.
    final analyzer = MobileScannerController(autoStart: false);
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return;

      final capture = await analyzer.analyzeImage(picked.path);
      final code = capture?.barcodes
          .firstWhereOrNull((b) => (b.rawValue ?? '').trim().isNotEmpty);
      if (code == null) {
        Get.snackbar('No code found', 'Try a clearer image.');
        return;
      }

      final item = ScanParser.build(code.rawValue!.trim(), code.format);
      await Get.find<ScanRepository>().add(item);
      await ResultSheet.show(item);
    } catch (_) {
      Get.snackbar('Error', 'Could not read this image.');
    } finally {
      await analyzer.dispose();
      _busy = false;
    }
  }
}