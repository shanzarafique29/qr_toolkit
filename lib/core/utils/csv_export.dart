import 'dart:io';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/models/scan_item.dart';

/// Builds a CSV file from scans and opens the share sheet.
class CsvExport {
  /// Quotes the cell and neutralises spreadsheet formulas: scanned text that
  /// starts with = + - @ would otherwise run as a formula in Excel / Sheets.
  static String _esc(String v) {
    var s = v;
    if (RegExp(r'^[=+\-@\t\r]').hasMatch(s)) s = "'$s";
    return '"${s.replaceAll('"', '""')}"';
  }

  static Future<void> share(
    List<ScanItem> list, {
    String name = 'qr_toolkit_scans',
  }) async {
    final b = StringBuffer('\uFEFF'); // BOM so Excel reads UTF-8 correctly
    b.writeln('Date,Type,Title,Content,Note');
    for (final s in list) {
      b.writeln([
        _esc(s.createdAt.toIso8601String()),
        _esc(s.type.label),
        _esc(s.title),
        _esc(s.raw),
        _esc(s.note),
      ].join(','));
    }

    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$name.csv');
      await file.writeAsString(b.toString());
      await Share.shareXFiles([XFile(file.path)], text: 'QR Toolkit export');
    } catch (_) {
      Get.snackbar('Export failed', 'Could not create the CSV file.');
    }
  }
}