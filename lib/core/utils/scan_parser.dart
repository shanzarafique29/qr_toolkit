import 'package:mobile_scanner/mobile_scanner.dart';
import '../../data/models/scan_item.dart';
import '../../data/models/scan_type.dart';
import 'emv_qr.dart';
import 'payload_parsers.dart';
import 'url_utils.dart';

/// Turns a raw scanned string into a typed [ScanItem].
class ScanParser {
  static ScanItem build(String raw, BarcodeFormat format) {
    final value = raw.trim();
    final upper = value.toUpperCase();
    final now = DateTime.now();
    final id = now.microsecondsSinceEpoch.toString();

    ScanItem make(String title, ScanType type) =>
        ScanItem(id: id, title: title, raw: value, type: type, createdAt: now);

    String short(String s) => s.length > 40 ? '${s.substring(0, 40)}...' : s;

    if (upper.startsWith('WIFI:')) {
      return make(parseWifi(value)['S'] ?? 'Wi-Fi network', ScanType.wifi);
    }

    if (upper.startsWith('BEGIN:VCARD') || upper.startsWith('MECARD:')) {
      final c = PayloadParsers.contact(value);
      final name = (c['name'] ?? '').trim();
      return make(name.isEmpty ? 'Contact' : name, ScanType.contact);
    }

    if (upper.startsWith('BEGIN:VCALENDAR') ||
        upper.startsWith('BEGIN:VEVENT')) {
      final e = PayloadParsers.event(value);
      return make(e.title.isEmpty ? 'Event' : e.title, ScanType.event);
    }

    if (upper.startsWith('MAILTO:') || PayloadParsers.isEmail(value)) {
      final to = PayloadParsers.email(value)['to'] ?? value;
      return make(to.isEmpty ? 'Email' : to, ScanType.email);
    }

    if (upper.startsWith('SMSTO:') || upper.startsWith('SMS:')) {
      final number = PayloadParsers.sms(value)['number'] ?? '';
      return make(number.isEmpty ? 'SMS' : number, ScanType.sms);
    }

    if (upper.startsWith('TEL:')) {
      return make(PayloadParsers.phone(value), ScanType.phone);
    }

    if (upper.startsWith('GEO:')) {
      final g = PayloadParsers.geo(value);
      if (g != null) return make('${g.$1}, ${g.$2}', ScanType.location);
    }

    // Bank / wallet / Raast merchant QR (EMVCo).
    final emv = EmvQr.tryParse(value);
    if (emv != null) return make(emv.title, ScanType.payment);

    if (_isUrl(value)) return make(_hostOf(value), ScanType.url);

    // A QR that only holds a phone number.
    // A QR that only holds a phone number (7 to 15 digits, like a real number).
    if (format == BarcodeFormat.qrCode && _looksLikePhone(value)) {
      return make(PayloadParsers.phone(value), ScanType.phone);
    }

    // Any non-QR code (EAN, UPC, Code128...) is treated as a product code.
        // Only real product barcodes (EAN / UPC) are products. Other 1D codes are text.
    const productFormats = {
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
    };
    if (productFormats.contains(format)) return make(value, ScanType.product);

    return make(short(value), ScanType.text);
  }

  /// Parses "WIFI:T:WPA;S:MyNet;P:pass;;" into {T: WPA, S: MyNet, P: pass}.
  static Map<String, String> parseWifi(String raw) {
    final body = raw.substring(5);
    final result = <String, String>{};
    for (final part in body.split(RegExp(r'(?<!\\);'))) {
      final i = part.indexOf(':');
      if (i <= 0) continue;
      final key = part.substring(0, i);
      final val = part
          .substring(i + 1)
          .replaceAllMapped(RegExp(r'\\([\\;,:"])'), (m) => m.group(1)!);
      result[key] = val;
    }
    return result;
  }

  static bool _looksLikePhone(String v) {
    if (!RegExp(r'^\+?[0-9][0-9\s\-()]{6,}$').hasMatch(v)) return false;
    final digits = v.replaceAll(RegExp(r'\D'), '').length;
    return digits >= 7 && digits <= 15;
  }

  static bool _isUrl(String v) => UrlUtils.looksLikeUrl(v);

  static String _hostOf(String v) {
    final host = Uri.tryParse(UrlUtils.normalize(v))?.host ?? v;
    return host.replaceFirst(RegExp(r'^www\.'), '');
  }
}
