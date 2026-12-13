import 'package:get/get.dart';
import '../../../../data/models/scan_item.dart';
import '../../../../data/models/scan_type.dart';
import '../product_result_view.dart';
import '../scan_result_view.dart';

/// Shows the result of a scan. Completes when the user leaves the screen.
class ResultSheet {
  static Future<void> show(ScanItem item) async {
    await Get.to(
      () => item.type == ScanType.product
          ? ProductResultView(item: item)
          : ScanResultView(item: item),
      transition: Transition.cupertino,
      duration: const Duration(milliseconds: 280),
    );
  }
}