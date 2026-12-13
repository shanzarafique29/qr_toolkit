import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_toolkit/core/services/app_lock_service.dart';
import 'package:qr_toolkit/core/services/backup_service.dart';
import 'package:local_auth/local_auth.dart';

/// Dialogs and flow for the two backup buttons in Settings.
class BackupActions {
  static Future<bool> _confirm(String title, String message, String action) async {
    return await Get.dialog<bool>(
          AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Get.back(result: true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  static Future<void> exportBackup() async {
    // The file contains vault scans too, so check the user first.
    // Always ask for fingerprint / PIN (not only when App lock is on),
    // otherwise anyone holding the unlocked phone could read the vault.
    bool secured;
    try {
      secured = await LocalAuthentication().isDeviceSupported();
    } catch (_) {
      secured = false;
    }
    if (secured && !await Get.find<AppLockService>().confirmDeviceLock()) {
      return;
    }

    final ok = await _confirm(
      'Export backup',
      'The file contains all your scans (including the private vault), '
          'collections and created codes. It is not encrypted, so keep it '
          'somewhere safe.',
      'Export',
    );
    if (!ok) return;

    try {
      await BackupService.export();
    } catch (_) {
      Get.snackbar('Export failed', 'Could not create the backup file.');
    }
  }

  static Future<void> importBackup() async {
    final ok = await _confirm(
      'Import backup',
      'Items from the file are added to what you have now. Items that already '
          'exist are skipped. Your theme and scan settings are restored too.',
      'Choose file',
    );
    if (!ok) return;

    Map<String, dynamic>? data;
    try {
      data = await BackupService.pickBackup();
    } on BackupException catch (e) {
      Get.snackbar('Import failed', e.message);
      return;
    } catch (_) {
      Get.snackbar('Import failed', 'Could not open the file.');
      return;
    }
    if (data == null) return; // picker cancelled

    // Spinner only while the data is being added.
    Get.dialog(const Center(child: CircularProgressIndicator()),
        barrierDismissible: false);
    RestoreSummary? summary;
    try {
      summary = await BackupService.restore(data);
    } catch (_) {
      summary = null;
    } finally {
      Get.back(); // close the spinner
    }

    if (summary == null) {
      Get.snackbar('Import failed', 'Could not restore the backup.');
      return;
    }

    final lines = summary.nothingNew
        ? 'Nothing new: everything in this file is already in the app.'
        : 'Added ${summary.scans} scans, ${summary.collections} collections '
            'and ${summary.created} created codes.';
    final skipped = summary.skipped > 0
        ? '\n${summary.skipped} damaged entries were skipped.'
        : '';

    await Get.dialog(
      AlertDialog(
        title: const Text('Backup restored'),
        content: Text('$lines$skipped'),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('OK')),
        ],
      ),
    );
  }
}