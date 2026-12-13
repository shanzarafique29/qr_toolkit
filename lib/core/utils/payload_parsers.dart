/// Reads the text inside special QR codes (vCard, email, SMS, geo, event).
class EventData {
  const EventData({
    required this.title,
    required this.location,
    required this.description,
    this.start,
    this.end,
  });

  final String title;
  final String location;
  final String description;
  final DateTime? start;
  final DateTime? end;
}

class PayloadParsers {
  static String _unfold(String raw) =>
      raw.replaceAll(RegExp(r'\r?\n[ \t]'), '').replaceAll('\r', '');

  static bool isEmail(String v) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());

  // --------------------------------------------------------------- contact

  /// Returns name, phone, email and org (any of them may be missing).
  static Map<String, String> contact(String raw) {
    final text = raw.trim();
    if (text.toUpperCase().startsWith('MECARD:')) return _meCard(text);
    return _vCard(text);
  }

  static Map<String, String> _vCard(String raw) {
    final out = <String, String>{};
    String? structuredName;

    for (final line in _unfold(raw).split('\n')) {
      final i = line.indexOf(':');
      if (i <= 0) continue;
      // "TEL;TYPE=CELL:+92..." -> key is TEL
      final key = line.substring(0, i).split(';').first.toUpperCase();
      final val = line.substring(i + 1).trim();
      switch (key) {
        case 'FN':
          out['name'] = val;
        case 'N':
          structuredName = val;
        case 'TEL':
          out.putIfAbsent('phone', () => val);
        case 'EMAIL':
          out.putIfAbsent('email', () => val);
        case 'ORG':
          out['org'] = val.split(';').first;
      }
    }

    // No FN: build the name from "last;first;..."
    if ((out['name'] ?? '').isEmpty && structuredName != null) {
      final p = structuredName.split(';');
      out['name'] = [if (p.length > 1) p[1], p[0]]
          .where((e) => e.trim().isNotEmpty)
          .join(' ')
          .trim();
    }
    return out;
  }

  static Map<String, String> _meCard(String raw) {
    final out = <String, String>{};
    final body = raw.substring(7);
    for (final part in body.split(RegExp(r'(?<!\\);'))) {
      final i = part.indexOf(':');
      if (i <= 0) continue;
      final key = part.substring(0, i).toUpperCase();
      final val = part
          .substring(i + 1)
          .replaceAllMapped(RegExp(r'\\([\\;,:"])'), (m) => m.group(1)!)
          .trim();
      switch (key) {
        case 'N':
          // MeCard stores "Last,First"
          final p = val.split(',');
          out['name'] = p.length > 1 ? '${p[1].trim()} ${p[0].trim()}' : val;
        case 'TEL':
          out.putIfAbsent('phone', () => val);
        case 'EMAIL':
          out.putIfAbsent('email', () => val);
        case 'ORG':
          out['org'] = val;
      }
    }
    return out;
  }
  /// Returns to, subject and body.
  static Map<String, String> email(String raw) {
    final t = raw.trim();
    if (!t.toUpperCase().startsWith('MAILTO:')) return {'to': t};

    final rest = t.substring(7);
    final q = rest.indexOf('?');
    var to = q == -1 ? rest : rest.substring(0, q);
    var params = <String, String>{};
    try {
      to = Uri.decodeComponent(to);
      if (q != -1) params = Uri.splitQueryString(rest.substring(q + 1));
    } catch (_) {
      // Keep the raw text if it is not valid percent-encoding.
    }
    return {
      'to': to,
      'subject': params['subject'] ?? '',
      'body': params['body'] ?? '',
    };
  }
  /// Returns number and message. Supports SMSTO:num:msg and sms:num?body=msg.
  static Map<String, String> sms(String raw) {
    final t = raw.trim();
    final rest = t.substring(t.indexOf(':') + 1);

    if (t.toUpperCase().startsWith('SMS:') && rest.contains('?')) {
      final q = rest.indexOf('?');
      var body = '';
      try {
        body = Uri.splitQueryString(rest.substring(q + 1))['body'] ?? '';
      } catch (_) {}
      return {'number': rest.substring(0, q), 'message': body};
    }

    final i = rest.indexOf(':');
    return {
      'number': i == -1 ? rest : rest.substring(0, i),
      'message': i == -1 ? '' : rest.substring(i + 1),
    };
  }

  static String phone(String raw) {
    final t = raw.trim();
    return t.toUpperCase().startsWith('TEL:') ? t.substring(4).trim() : t;
  }
  /// (latitude, longitude) or null if the text is not a valid geo link.
  static (double, double)? geo(String raw) {
    final m = RegExp(r'^geo:(-?\d+(?:\.\d+)?),(-?\d+(?:\.\d+)?)',
            caseSensitive: false)
        .firstMatch(raw.trim());
    if (m == null) return null;
    final lat = double.parse(m.group(1)!);
    final lng = double.parse(m.group(2)!);
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    return (lat, lng);
  }
  
  static EventData event(String raw) {
    final f = <String, String>{};
    for (final line in _unfold(raw).split('\n')) {
      final i = line.indexOf(':');
      if (i <= 0) continue;
      final key = line.substring(0, i).split(';').first.toUpperCase();
      f.putIfAbsent(key, () => line.substring(i + 1).trim());
    }
    return EventData(
      title: f['SUMMARY'] ?? '',
      location: f['LOCATION'] ?? '',
      description: f['DESCRIPTION'] ?? '',
      start: icalDate(f['DTSTART']),
      end: icalDate(f['DTEND']),
    );
  }

  /// Reads 20261008T140000, 20261008T140000Z or 20261008.
  static DateTime? icalDate(String? v) {
    if (v == null) return null;
    final m = RegExp(r'^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})?(Z)?)?$')
        .firstMatch(v.trim());
    if (m == null) return null;
    int g(int i) => int.tryParse(m.group(i) ?? '') ?? 0;
    final isUtc = m.group(7) != null;
    final d = isUtc
        ? DateTime.utc(g(1), g(2), g(3), g(4), g(5), g(6))
        : DateTime(g(1), g(2), g(3), g(4), g(5), g(6));
    return isUtc ? d.toLocal() : d;
  }
}