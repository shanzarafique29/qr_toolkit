import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_toolkit/features/create/views/create_view.dart';
import 'package:qr_toolkit/features/history/controllers/history_controller.dart';
import 'package:qr_toolkit/features/history/views/history_view.dart';
import 'package:qr_toolkit/features/settings/views/settings_view.dart';
import '../../../core/widgets/widgets.dart';
import '../../home/views/home_view.dart';
import '../controllers/main_controller.dart';

class MainView extends GetView<MainController> {
  const MainView({super.key});

  static const _tabs = <Widget>[
    HomeView(),
    CreateView(),
    HistoryView(),
    SettingsView(),
  ];

  static const _historyTab = 2;

  @override
  Widget build(BuildContext context) {
    return Obx(() => PopScope(
          // Back: leave History select mode first, then go Home,
          // and on Home the app exits.
          canPop: controller.tab.value == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (controller.tab.value == _historyTab &&
                Get.isRegistered<HistoryController>()) {
              final h = Get.find<HistoryController>();
              if (h.selecting) {
                h.clearSelection();
                return;
              }
            }
            controller.changeTab(0);
          },
          child: Scaffold(
            extendBody: true,
            body: IndexedStack(index: controller.tab.value, children: _tabs),
            bottomNavigationBar: GlassBottomNav(
              index: controller.tab.value,
              onChanged: controller.changeTab,
              onScan: controller.openScanner,
            ),
          ),
        ));
  }
}