import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_toolkit/data/models/created_code.dart';
import 'package:qr_toolkit/data/models/scan_collection.dart';
import 'package:qr_toolkit/data/models/scan_item.dart';
import 'package:qr_toolkit/data/repositories/collection_repository.dart';
import 'package:qr_toolkit/data/repositories/created_repository.dart';
import 'package:qr_toolkit/data/repositories/scan_repository.dart';
import 'package:share_plus/share_plus.dart';
import 'settings_service.dart';

/// Error with a message that is safe to show to the user.
class BackupException implements Exception {
  BackupException(this.message);
  final String message;
}

class RestoreSummary {
  const RestoreSummary({
    required this.scans,
    required this.collections,
    required this.created,
    required this.skipped,
  });

  final int scans;
  final int collections;
  final int created;
  final int skipped; // entries in the file that could not be read

  bool get nothingNew => scans == 0 && collections == 0 && created == 0;
}

class BackupService {
  static const _appId = 'qr_toolkit';
  static const _version = 1;
  static const _maxBytes = 50 * 1024 * 1024; // 50 MB

  // ---------------------------------------------------------------- export

  /// Builds the backup file and opens the share sheet.
  static Future<void> export() async {
    final data = <String, dynamic>{
      'app': _appId,
      'version': _version,
      'exportedAt': DateTime.now().toIso8601String(),
      'scans':
          Get.find<ScanRepository>().items.map((e) => e.toJson()).toList(),
      'collections': Get.find<CollectionRepository>()
          .items
          .map((e) => e.toJson())
          .toList(),
      'created':
          Get.find<CreatedRepository>().items.map((e) => e.toJson()).toList(),
      'settings': Get.find<SettingsService>().toBackup(),
    };

    final text = const JsonEncoder.withIndent('  ').convert(data);

    final d = DateTime.now();
    String p(int n) => n.toString().padLeft(2, '0');
    final stamp = '${d.year}${p(d.month)}${p(d.day)}';

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/qr_toolkit_backup_$stamp.json');
    await file.writeAsString(text);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      text: 'QR Toolkit backup',
    );
  }

  // --------------------------------------------------------------- restore

  /// Lets the user pick a backup file and checks it.
  /// Returns null if the picker was cancelled.
  static Future<Map<String, dynamic>?> pickBackup() async {
    // FileType.any: the "json" filter hides files on some Android phones.
    // file_picker v12: static API, pickFile() returns a single PlatformFile?
    // and the data is read on demand with readAsBytes().
    final f = await FilePicker.pickFile(type: FileType.any);
    if (f == null) return null;

    List<int> bytes;
    try {
      bytes = await f.readAsBytes();
    } catch (_) {
      throw BackupException('Could not read the file.');
    }
    if (bytes.length > _maxBytes) throw BackupException('This file is too big.');

    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      data = decoded;
    } catch (_) {
      throw BackupException('This is not a valid backup file.');
    }

    if (data['app'] != _appId) {
      throw BackupException('This file is not a QR Toolkit backup.');
    }
    final v = data['version'];
    if (v is! int || v > _version) {
      throw BackupException(
          'This backup was made by a newer version of the app. Please update the app first.');
    }
    return data;
  }

  /// Adds everything from [data] that is not in the app yet.
  static Future<RestoreSummary> restore(Map<String, dynamic> data) async {
    var skipped = 0;

    List<T> parse<T>(dynamic raw, T Function(Map<String, dynamic>) from) {
      final out = <T>[];
      if (raw is! List) return out;
      for (final e in raw) {
        try {
          out.add(from(Map<String, dynamic>.from(e as Map)));
        } catch (_) {
          skipped++; // one broken entry must not stop the whole restore
        }
      }
      return out;
    }

    final collections =
        parse<ScanCollection>(data['collections'], ScanCollection.fromJson);
    final scans = parse<ScanItem>(data['scans'], ScanItem.fromJson);
    final created = parse<CreatedCode>(data['created'], CreatedCode.fromJson);

    // Collections first, so restored scans can point to them.
    final addedCollections =
        await Get.find<CollectionRepository>().mergeAll(collections);
    final addedScans = await Get.find<ScanRepository>().mergeAll(scans);
    final addedCreated = await Get.find<CreatedRepository>().mergeAll(created);

    final s = data['settings'];
    if (s is Map) {
      Get.find<SettingsService>().applyBackup(Map<String, dynamic>.from(s));
    }

    return RestoreSummary(
      scans: addedScans,
      collections: addedCollections,
      created: addedCreated,
      skipped: skipped,
    );
  }
}