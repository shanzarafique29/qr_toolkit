import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../insight/views/insights_view.dart';
import '../../main/controllers/main_controller.dart';
import '../controllers/home_controller.dart';
import 'widgets/fade_slide.dart';
import 'widgets/home_header.dart';
import 'widgets/quick_scan_card.dart';
import 'widgets/recent_empty.dart';
import 'widgets/recent_scan_tile.dart';
import 'widgets/tools_grid.dart';
import 'widgets/weekly_activity_card.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  // Keep in sync with the bottom navigation order.
  static const _createTab = 1;
  static const _historyTab = 2;

  /// First stagger slot used by the recent list.
  static const _recentStart = 4;

  /// Stagger never goes past this slot, so late items don't feel slow.
  static const _maxOrder = 8;

  int _order(int i) => math.min(i, _maxOrder);

  @override
  Widget build(BuildContext context) {
    final main = Get.find<MainController>();
    return AppScaffold(
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpacing.navClearance),
        children: [
          FadeSlide(
            order: 0,
            child: Obx(() => HomeHeader(
                  greeting: controller.greeting,
                  streak: controller.streak,
                )),
          ),
          const Gap(AppSpacing.lg),
          FadeSlide(
            order: 1,
            child: QuickScanCard(
              onTap: () {
                HapticFeedback.mediumImpact();
                main.openScanner();
              },
            ),
          ),
          const Gap(AppSpacing.lg),
          FadeSlide(
            order: 2,
            child: ToolsGrid(
              onCreate: () {
                HapticFeedback.selectionClick();
                main.changeTab(_createTab);
              },
            ),
          ),
          const Gap(AppSpacing.xl),
          FadeSlide(
            order: 3,
            child: SectionTitle(
              'Recent scans',
              action: 'See all',
              onAction: () {
                HapticFeedback.selectionClick();
                main.changeTab(_historyTab);
              },
            ),
          ),
          const Gap(AppSpacing.md),

          // Empty state <-> list cross-fade instead of a hard swap.
          Obx(() {
            final items = controller.recent;
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeIn,
              child: items.isEmpty
                  ? const RecentEmpty(key: ValueKey('recent-empty'))
                  : Column(
                      key: const ValueKey('recent-list'),
                      children: [
                        for (var i = 0; i < items.length; i++)
                          FadeSlide(
                            order: _order(_recentStart + i),
                            child: RecentScanTile(item: items[i]),
                          ),
                      ],
                    ),
            );
          }),
          const Gap(AppSpacing.sm),

          // FIX: this used a fixed `order: 7`, which collided with the 4th
          // recent tile (4 + 3). It now always comes right after the list.
          Obx(() => FadeSlide(
                order: _order(_recentStart + controller.recent.length),
                child: WeeklyActivityCard(
                  stats: controller.weekly,
                  onTap: InsightsView.open,
                ),
              )),
        ],
      ),
    );
  }
}