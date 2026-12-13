/// Reads EMVCo merchant QR codes (the standard behind Raast and most bank /
/// wallet QR payments). Shows who you are about to pay and checks the
/// checksum, so a tampered code can be spotted before paying.
class EmvQr {
  EmvQr._(this._tags, this.crcOk);

  final Map<String, String> _tags;

  /// false when the code's checksum does not match (damaged or edited).
  final bool crcOk;

  static EmvQr? tryParse(String raw) {
    final s = raw.trim();
    if (s.length < 24 || !s.startsWith('000201')) return null;
    if (s.substring(s.length - 8, s.length - 4) != '6304') return null;

    final tags = _tlv(s);
    if (tags == null || !tags.containsKey('63')) return null;
    final hasAccount = tags.keys.any((k) {
      final n = int.tryParse(k);
      return n != null && n >= 26 && n <= 51;
    });
    if (!hasAccount && !tags.containsKey('59')) return null;

    final crc = _crc16(s.substring(0, s.length - 4));
    final ok = crc == s.substring(s.length - 4).toUpperCase();
    return EmvQr._(tags, ok);
  }

  String get merchant => (_tags['59'] ?? '').trim();

  String get title => merchant.isEmpty ? 'Payment QR' : 'Pay $merchant';

  /// Label / value rows for the result screen.
  List<(String, String)> get details {
    final out = <(String, String)>[];
    void add(String label, String? v) {
      if (v != null && v.trim().isNotEmpty) out.add((label, v.trim()));
    }

    add('Merchant', _tags['59']);
    add('City', _tags['60']);

    final amount = _tags['54'];
    add(
      'Amount',
      amount == null || amount.isEmpty
          ? 'Not fixed, you enter it'
          : '${_currency(_tags['53'])} $amount',
    );
    add(
      'Type',
      _tags['01'] == '12'
          ? 'Dynamic, for one payment'
          : (_tags['01'] == '11' ? 'Static, reusable' : null),
    );
    add('Country', _tags['58']);

    final extra = _tlv(_tags['62'] ?? '');
    if (extra != null) {
      add('Bill no.', extra['01']);
      add('Reference', extra['05']);
      add('Terminal', extra['07']);
      add('Purpose', extra['08']);
    }

    // Account templates (tags 26 to 51): who receives the money.
    for (final e in _tags.entries) {
      final n = int.tryParse(e.key);
      if (n == null || n < 26 || n > 51) continue;
      final sub = _tlv(e.value);
      if (sub == null) continue;
      add('Provider', sub['00']);
      for (final x in sub.entries) {
        if (x.key != '00') add('Account ID', x.value);
      }
    }

    add('Checksum', crcOk ? 'Valid' : 'Invalid, do not pay');
    return out;
  }

  // ---------- helpers ----------

  /// Reads "tag(2) length(2) value" blocks. Null if the data is broken.
  static Map<String, String>? _tlv(String s) {
    final out = <String, String>{};
    var i = 0;
    while (i < s.length) {
      if (i + 4 > s.length) return null;
      final tag = s.substring(i, i + 2);
      final len = int.tryParse(s.substring(i + 2, i + 4));
      if (len == null) return null;
      i += 4;
      if (i + len > s.length) return null;
      out[tag] = s.substring(i, i + len);
      i += len;
    }
    return out;
  }

  /// CRC-16/CCITT-FALSE, as required by the EMVCo spec.
  static String _crc16(String data) {
    var crc = 0xFFFF;
    for (final u in data.codeUnits) {
      crc ^= u << 8;
      for (var i = 0; i < 8; i++) {
        crc = (crc & 0x8000) != 0
            ? ((crc << 1) ^ 0x1021) & 0xFFFF
            : (crc << 1) & 0xFFFF;
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }

  static String _currency(String? code) {
    switch (code) {
      case '586':
        return 'PKR';
      case '840':
        return 'USD';
      case '784':
        return 'AED';
      case '682':
        return 'SAR';
      case '826':
        return 'GBP';
      case '978':
        return 'EUR';
      case '356':
        return 'INR';
      default:
        return code ?? '';
    }
  }
}