import 'package:flutter/material.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/scan_actions.dart';
import '../../../../data/models/code_type.dart';
import '../../../batch/views/batch_scan_view.dart';
import '../../../create/views/create_form_view.dart';
import 'tool_tile.dart';

class ToolsGrid extends StatelessWidget {
  const ToolsGrid({super.key, required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.sm,
        crossAxisSpacing: AppSpacing.sm,
        mainAxisExtent: 92, // fixed height: no overflow on small phones
      ),
      children: [
        ToolTile(
          icon: Icons.add_rounded,
          label: 'Create',
          color: AppColors.violet,
          tint: AppColors.violetTint,
          onTap: onCreate,
        ),
        ToolTile(
          icon: Icons.layers_rounded,
          label: 'Batch scan',
          color: AppColors.mint,
          tint: AppColors.mintTint,
          onTap: BatchScanView.open,
        ),
        ToolTile(
          icon: Icons.image_rounded,
          label: 'From image',
          color: AppColors.cyan,
          tint: AppColors.cyanTint,
          onTap: ScanActions.fromImage,
        ),
        ToolTile(
          icon: Icons.wifi_rounded,
          label: 'Wi-Fi share',
          color: AppColors.amber,
          tint: AppColors.amberTint,
          onTap: () => CreateFormView.open(CodeType.wifi),
        ),
      ],
    );
  }
}