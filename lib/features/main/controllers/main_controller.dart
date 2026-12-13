import 'package:get/get.dart';
import '../../scanner/views/scanner_view.dart';

class MainController extends GetxController {
  final tab = 0.obs;

  void changeTab(int i) => tab.value = i;

  // Opens the live scanner as its own full screen (not a tab).
  void openScanner() => ScannerView.open();
}