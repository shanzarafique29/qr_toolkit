import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qr_toolkit/core/services/app_lock_service.dart';
import 'package:qr_toolkit/core/services/profile_service.dart';
import 'package:qr_toolkit/core/services/settings_service.dart';
import 'package:qr_toolkit/core/utils/backup_actions.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/repositories/scan_repository.dart';
import '../../home/views/widgets/fade_slide.dart';
import 'widgets/account_card.dart';
import 'widgets/settings_parts.dart';

const _retention = <int, String>{
  0: 'Never',
  7: '7 days',
  30: '30 days',
  90: '90 days',
  365: '1 year',
};

String _retentionLabel(int days) => _retention[days] ?? '$days days';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  Future<void> _toggleLock(
      AppLockService lock, SettingsService s, bool want) async {
    // Verify the user before changing the lock.
    bool ok = false;
    try {
      ok = await lock.confirmDeviceLock();
    } catch (_) {}
    if (ok) {
      s.appLock.value = want;
    } else {
      Get.snackbar('App lock', 'Could not verify you, the lock was not changed.');
    }
  }

  Future<void> _clearHistory() async {
    final repo = Get.find<ScanRepository>();
    final list = repo.items.where((e) => !e.inVault).toList();
    if (list.isEmpty) {
      Get.snackbar('History', 'There is nothing to clear.');
      return;
    }
    final n = list.length;
    final ok = await Get.dialog<bool>(
          AlertDialog(
            title: const Text('Clear history?'),
            content: Text(
                '$n ${n == 1 ? 'scan' : 'scans'} will be deleted. Private vault scans are kept. This cannot be undone.'),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Cancel'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: () => Get.back(result: true),
                child: const Text('Clear'),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok) return;

    try {
      for (final e in list) {
        await repo.delete(e.id); // see note: rename if your repo differs
      }
      Get.snackbar('History cleared', '$n scans deleted',
          duration: const Duration(seconds: 2));
    } catch (_) {
      Get.snackbar('Error', 'Could not clear everything, try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Registered here if main.dart did not do it already.
    if (!Get.isRegistered<ProfileService>()) {
      Get.put(ProfileService(), permanent: true);
    }
    final s = Get.find<SettingsService>();
    final lock = Get.find<AppLockService>();
    final t = Theme.of(context).textTheme;
    final p = context.palette;

    final sections = <Widget>[
      const AccountCard(),
      SettingsSection(
        title: 'Appearance',
        children: [const _ThemePicker()],
      ),
      SettingsSection(
        title: 'Scanning',
        children: [
          SettingsSwitchTile(
            icon: Icons.volume_up_rounded,
            color: AppColors.cyan,
            tint: AppColors.cyanTint,
            title: 'Beep',
            subtitle: 'Sound when a code is scanned',
            value: s.beep,
            onChanged: (v) {
              s.beep.value = v;
              if (v) SystemSound.play(SystemSoundType.click); // preview
            },
          ),
          SettingsSwitchTile(
            icon: Icons.vibration_rounded,
            color: AppColors.violet,
            tint: AppColors.violetTint,
            title: 'Vibrate',
            subtitle: 'Short buzz on every scan',
            value: s.vibrate,
            onChanged: (v) {
              s.vibrate.value = v;
              if (v) HapticFeedback.mediumImpact(); // preview
            },
          ),
          SettingsSwitchTile(
            icon: Icons.open_in_new_rounded,
            color: AppColors.mint,
            tint: AppColors.mintTint,
            title: 'Auto-open links',
            subtitle: 'Only links Link Shield marks Safe',
            value: s.autoOpenLinks,
            onChanged: (v) => s.autoOpenLinks.value = v,
          ),
          SettingsSwitchTile(
            icon: Icons.repeat_rounded,
            color: AppColors.amber,
            tint: AppColors.amberTint,
            title: 'Continuous scan',
            subtitle: 'Keep scanning without stopping',
            value: s.continuousScan,
            onChanged: (v) => s.continuousScan.value = v,
          ),
          SettingsSwitchTile(
            icon: Icons.auto_awesome_rounded,
            color: AppColors.violet,
            tint: AppColors.violetTint,
            title: 'Auto-organize',
            subtitle: 'Wi-Fi, products and events go to their folder',
            value: s.autoOrganize,
            onChanged: (v) => s.autoOrganize.value = v,
          ),
        ],
      ),
      SettingsSection(
        title: 'Backup',
        children: [
          _BackupTile(
            icon: Icons.upload_file_rounded,
            color: AppColors.cyan,
            tint: AppColors.cyanTint,
            title: 'Export backup',
            subtitle: 'Save scans, collections and created codes to a file',
            action: BackupActions.exportBackup,
          ),
          _BackupTile(
            icon: Icons.download_rounded,
            color: AppColors.mint,
            tint: AppColors.mintTint,
            title: 'Import backup',
            subtitle: 'Add items from a backup file',
            action: BackupActions.importBackup,
          ),
        ],
      ),
      SettingsSection(
        title: 'Privacy',
        children: [
          SettingsSwitchTile(
            icon: Icons.fingerprint_rounded,
            color: AppColors.violet,
            tint: AppColors.violetTint,
            title: 'App lock',
            subtitle: 'Use your device lock to open the app',
            value: s.appLock,
            onChanged: (want) => _toggleLock(lock, s, want),
          ),
          SettingsTile(
            icon: Icons.auto_delete_rounded,
            color: AppColors.amber,
            tint: AppColors.amberTint,
            title: 'Delete history after',
            subtitle: 'Old scans are removed automatically',
            onTap: () => _pickRetention(s),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Obx(() => Text(_retentionLabel(s.deleteAfterDays.value),
                    style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600))),
                Icon(Icons.chevron_right_rounded, color: p.textMuted),
              ],
            ),
          ),
        ],
      ),
      SettingsSection(
        title: 'Data',
        children: [
          SettingsTile(
            icon: Icons.delete_sweep_rounded,
            color: AppColors.danger,
            tint: AppColors.danger.withOpacity(0.14),
            title: 'Clear history',
            titleColor: AppColors.danger,
            subtitle: 'Delete all scans. Private vault scans are kept',
            onTap: _clearHistory,
          ),
        ],
      ),
    ];

    return AppScaffold(
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpacing.navClearance),
        children: [
          FadeSlide(
            order: 0,
            child: Text('Settings',
                style: t.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800, letterSpacing: -0.3)),
          ),
          const Gap(AppSpacing.md),
          for (var i = 0; i < sections.length; i++) ...[
            FadeSlide(order: i + 1, child: sections[i]),
            const Gap(AppSpacing.lg),
          ],
          Center(
            child: Text('QR Toolkit',
                style: t.bodySmall?.copyWith(color: p.textFaint)),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Theme

IconData _themeIcon(AppThemeMode m) {
  final n = m.name.toLowerCase();
  if (n.contains('light')) return Icons.light_mode_rounded;
  if (n.contains('amoled') || n.contains('black')) return Icons.contrast_rounded;
  if (n.contains('system') || n.contains('auto')) {
    return Icons.brightness_auto_rounded;
  }
  return Icons.dark_mode_rounded;
}

class _ThemePicker extends StatelessWidget {
  const _ThemePicker();

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Obx(() => Row(
            children: [
              for (final m in AppThemeMode.values)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _ThemeTile(
                      mode: m,
                      selected: s.themeMode.value == m,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        s.themeMode.value = m; // applies instantly
                      },
                    ),
                  ),
                ),
            ],
          )),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile(
      {required this.mode, required this.selected, required this.onTap});
  final AppThemeMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = selected ? AppColors.onGradient : p.textPrimary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        height: 78,
        decoration: BoxDecoration(
          gradient: selected ? AppColors.primaryGradient : null,
          color: selected ? null : p.glassFill,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: selected ? Colors.transparent : p.glassBorder),
          boxShadow: selected
              ? [BoxShadow(color: AppColors.violetGlow, blurRadius: 14)]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(_themeIcon(mode), size: 24, color: fg),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  mode.label,
                  style: TextStyle(
                    color: fg,
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------- Backup

/// Backup row with a spinner and an error message.
class _BackupTile extends StatefulWidget {
  const _BackupTile({
    required this.icon,
    required this.color,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.action,
  });
  final IconData icon;
  final Color color;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback action;

  @override
  State<_BackupTile> createState() => _BackupTileState();
}

class _BackupTileState extends State<_BackupTile> {
  bool _busy = false;

  Future<void> _run() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await Future<void>.sync(widget.action);
    } catch (_) {
      Get.snackbar('Backup', 'Something went wrong, please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SettingsTile(
      icon: widget.icon,
      color: widget.color,
      tint: widget.tint,
      title: widget.title,
      subtitle: widget.subtitle,
      onTap: _busy ? null : _run,
      trailing: _busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(Icons.chevron_right_rounded,
              color: context.palette.textMuted),
    );
  }
}

// ------------------------------------------------------------ Retention

Future<void> _pickRetention(SettingsService s) {
  final p = Get.context?.palette ?? AppPalette.dark;
  return Get.bottomSheet(
    _RetentionSheet(s: s),
    backgroundColor: p.sheetSolid,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
  );
}

Future<void> _chooseRetention(SettingsService s, int days) async {
  if (days == s.deleteAfterDays.value) {
    Get.back();
    return;
  }
  // Tell the user what will be deleted before it happens.
  if (days > 0) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    final n = Get.find<ScanRepository>()
        .items
        .where((e) => e.createdAt.isBefore(cutoff))
        .length;
    if (n > 0) {
      final ok = await Get.dialog<bool>(
            AlertDialog(
              title: Text('Delete $n old ${n == 1 ? 'scan' : 'scans'}?'),
              content: Text(
                  'Scans older than ${_retentionLabel(days)} are deleted right away. This cannot be undone.'),
              actions: [
                TextButton(
                  onPressed: () => Get.back(result: false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  style:
                      TextButton.styleFrom(foregroundColor: AppColors.danger),
                  onPressed: () => Get.back(result: true),
                  child: const Text('Delete'),
                ),
              ],
            ),
          ) ??
          false;
      if (!ok) return;
    }
  }
  s.deleteAfterDays.value = days;
  Get.back();
}

class _RetentionSheet extends StatelessWidget {
  const _RetentionSheet({required this.s});
  final SettingsService s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SettingsSheetHandle(),
            Text('Delete history after',
                style: t.titleLarge
                    ?.copyWith(fontSize: 19, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Scans older than this are deleted right away.',
                style: t.bodySmall),
            const SizedBox(height: 12),
            for (final e in _retention.entries)
              Obx(() {
                final on = s.deleteAfterDays.value == e.key;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Material(
                    color: on
                        ? AppColors.violet.withOpacity(0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _chooseRetention(s, e.key);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: on
                                  ? AppColors.violet.withOpacity(0.5)
                                  : p.glassBorder),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(e.value,
                                  style: t.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600)),
                            ),
                            if (on)
                              Icon(Icons.check_circle_rounded,
                                  color: p.accent),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}