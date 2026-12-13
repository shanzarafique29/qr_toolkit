import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_toolkit/core/services/auth_service.dart';
import 'package:qr_toolkit/core/services/profile_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../../../core/widgets/widgets.dart';
import 'settings_parts.dart';

/// Photo, name, email, Change photo and Log out.
class AccountCard extends StatelessWidget {
  const AccountCard({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthService>();
    final profile = Get.find<ProfileService>();
    final t = Theme.of(context).textTheme;

    return Obx(() {
      final u = auth.user.value;
      if (u == null) return const SizedBox.shrink();
      final name = profile.displayName;
      final email = u.email ?? '';

      return GlassCard(
        gradient: AppColors.heroGradient,
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              children: [
                // Tap the photo to change it.
                GestureDetector(
                  onTap: ProfileSheets.photo,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const ProfileAvatar(size: 76, ring: true),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppColors.primaryGradient,
                            border: Border.all(
                                color: context.palette.sheetSolid, width: 2),
                          ),
                          child: const Icon(Icons.camera_alt_rounded,
                              size: 14, color: AppColors.onGradient),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: ProfileSheets.name,
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                name.isEmpty ? 'Your account' : name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.titleLarge?.copyWith(
                                    fontSize: 19, fontWeight: FontWeight.w800),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(Icons.edit_rounded,
                                size: 15, color: context.palette.textMuted),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _ChipButton(
                    icon: Icons.photo_camera_rounded,
                    label: 'Change photo',
                    onTap: ProfileSheets.photo,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ChipButton(
                    icon: Icons.logout_rounded,
                    label: 'Log out',
                    color: AppColors.danger,
                    onTap: () => auth.logoutWithConfirm(),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

class _ChipButton extends StatelessWidget {
  const _ChipButton(
      {required this.icon, required this.label, required this.onTap, this.color});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = color == null ? p.textPrimary : p.readable(color!);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: (color ?? p.textPrimary).withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: color == null ? p.glassBorderStrong : color!.withOpacity(0.4)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: c),
                const SizedBox(width: 8),
                Text(label,
                    style: TextStyle(
                        color: c, fontWeight: FontWeight.w600, fontSize: 13.5)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet for the photo, dialog for the name.
class ProfileSheets {
  static Future<void> photo() {
    final p = Get.context?.palette ?? AppPalette.dark;
    return Get.bottomSheet(
      const _PhotoSheet(),
      backgroundColor: p.sheetSolid,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    );
  }

  static Future<void> name() => Get.dialog(const _NameDialog());
}

class _PhotoSheet extends StatelessWidget {
  const _PhotoSheet();

  Future<void> _pick(ImageSource source) async {
    Get.back(); // close the sheet first
    await Get.find<ProfileService>().pickPhoto(source);
  }

  @override
  Widget build(BuildContext context) {
    final profile = Get.find<ProfileService>();
    final t = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SettingsSheetHandle(),
            const ProfileAvatar(size: 96, ring: true),
            const SizedBox(height: 12),
            Text('Profile photo',
                style: t.titleLarge
                    ?.copyWith(fontSize: 19, fontWeight: FontWeight.w600)),
            const SizedBox(height: 14),
            SettingsTile(
              icon: Icons.photo_camera_rounded,
              color: AppColors.violet,
              tint: AppColors.violetTint,
              title: 'Take a photo',
              onTap: () => _pick(ImageSource.camera),
            ),
            SettingsTile(
              icon: Icons.photo_library_rounded,
              color: AppColors.cyan,
              tint: AppColors.cyanTint,
              title: 'Choose from gallery',
              onTap: () => _pick(ImageSource.gallery),
            ),
            Obx(() => profile.photo.value == null
                ? const SizedBox.shrink()
                : SettingsTile(
                    icon: Icons.delete_outline_rounded,
                    color: AppColors.danger,
                    tint: AppColors.danger.withOpacity(0.14),
                    title: 'Remove photo',
                    titleColor: AppColors.danger,
                    onTap: () {
                      Get.back();
                      profile.removePhoto();
                    },
                  )),
          ],
        ),
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog();

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _profile = Get.find<ProfileService>();
  late final _ctrl = TextEditingController(text: _profile.displayName);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await _profile.setName(_ctrl.text);
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Your name'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        maxLength: 30,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _save(),
        decoration: const InputDecoration(hintText: 'Name'),
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
        TextButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}