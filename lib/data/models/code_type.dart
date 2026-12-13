import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

enum FieldKind {
  text,
  multiline,
  phone,
  email,
  url,
  number,
  dropdown,
  dateTime,
  toggle,
}

class FieldSpec {
  const FieldSpec(
    this.key,
    this.label, {
    this.kind = FieldKind.text,
    this.required = false,
    this.options = const [],
    this.hint,
  });

  final String key;
  final String label;
  final FieldKind kind;
  final bool required;
  final List<String> options; // for dropdown
  final String? hint;
}

/// Kinds of codes the user can create. Each type knows its form fields
/// and how to turn the entered values into the text stored in the QR.
enum CodeType {
  link('Link', Icons.link_rounded, AppColors.cyan, AppColors.cyanTint, [
    FieldSpec('url', 'Website URL',
        kind: FieldKind.url, required: true, hint: 'example.com'),
  ]),
  wifi('Wi-Fi', Icons.wifi_rounded, AppColors.mint, AppColors.mintTint, [
    FieldSpec('ssid', 'Network name', required: true),
    FieldSpec('security', 'Security',
        kind: FieldKind.dropdown, options: ['WPA/WPA2', 'WEP', 'None']),
    FieldSpec('password', 'Password'),
    FieldSpec('hidden', 'Hidden network', kind: FieldKind.toggle),
  ]),
  contact('Contact', Icons.person_rounded, AppColors.violet,
      AppColors.violetTint, [
    FieldSpec('name', 'Full name', required: true),
    FieldSpec('phone', 'Phone', kind: FieldKind.phone),
    FieldSpec('email', 'Email', kind: FieldKind.email),
    FieldSpec('org', 'Company'),
  ]),
  email('Email', Icons.alternate_email_rounded, AppColors.amber,
      AppColors.amberTint, [
    FieldSpec('to', 'To', kind: FieldKind.email, required: true),
    FieldSpec('subject', 'Subject'),
    FieldSpec('body', 'Message', kind: FieldKind.multiline),
  ]),
  sms('SMS', Icons.sms_rounded, AppColors.cyan, AppColors.cyanTint, [
    FieldSpec('phone', 'Phone number', kind: FieldKind.phone, required: true),
    FieldSpec('message', 'Message', kind: FieldKind.multiline),
  ]),
  location('Location', Icons.place_rounded, AppColors.mint,
      AppColors.mintTint, [
    FieldSpec('lat', 'Latitude',
        kind: FieldKind.number, required: true, hint: '29.3955'),
    FieldSpec('lng', 'Longitude',
        kind: FieldKind.number, required: true, hint: '70.0735'),
  ]),
  whatsapp('WhatsApp', Icons.chat_rounded, AppColors.violet,
      AppColors.violetTint, [
    FieldSpec('phone', 'Phone with country code',
        kind: FieldKind.phone, required: true, hint: '923001234567'),
    FieldSpec('message', 'Message', kind: FieldKind.multiline),
  ]),
  payment('Payment', Icons.payments_rounded, AppColors.amber,
      AppColors.amberTint, [
    FieldSpec('payee', 'Pay to (name)', required: true),
    FieldSpec('account', 'Account / IBAN / wallet number', required: true),
    FieldSpec('amount', 'Amount (Rs)', kind: FieldKind.number),
    FieldSpec('note', 'Note'),
  ]),
  event('Event', Icons.event_rounded, AppColors.cyan, AppColors.cyanTint, [
    FieldSpec('title', 'Event title', required: true),
    FieldSpec('location', 'Location'),
    FieldSpec('start', 'Starts', kind: FieldKind.dateTime),
    FieldSpec('end', 'Ends', kind: FieldKind.dateTime),
  ]);

  const CodeType(this.label, this.icon, this.color, this.tint, this.fields);
  final String label;
  final IconData icon;
  final Color color;
  final Color tint;
  final List<FieldSpec> fields;

  static String _g(Map<String, String> v, String k) => (v[k] ?? '').trim();

  /// Escapes characters that have a special meaning in the Wi-Fi QR format.
  static String _esc(String s) => s.replaceAllMapped(
        RegExp(r'([\\;,:"])'),
        (m) => '\\${m[1]}',
      );

  static String _dt(String iso) {
    final d = DateTime.parse(iso);
    String p(int n) => n.toString().padLeft(2, '0');
    return '${d.year}${p(d.month)}${p(d.day)}T${p(d.hour)}${p(d.minute)}00';
  }

  /// Checks rules that involve more than one field. Returns an error or null.
  String? crossCheck(Map<String, String> v) {
    switch (this) {
      case CodeType.wifi:
        if (_g(v, 'security') != 'None' && _g(v, 'password').isEmpty) {
          return 'Password is required for this security type.';
        }
        return null;
      case CodeType.location:
        final lat = double.tryParse(_g(v, 'lat'));
        final lng = double.tryParse(_g(v, 'lng'));
        if (lat == null || lat < -90 || lat > 90) {
          return 'Latitude must be between -90 and 90.';
        }
        if (lng == null || lng < -180 || lng > 180) {
          return 'Longitude must be between -180 and 180.';
        }
        return null;
      case CodeType.event:
        final s = DateTime.parse(v['start']!);
        final e = DateTime.parse(v['end']!);
        return e.isAfter(s) ? null : 'End time must be after the start time.';
      default:
        return null;
    }
  }

  /// The text that goes inside the QR code.
  String build(Map<String, String> v) {
    String g(String k) => _g(v, k);
    switch (this) {
      case CodeType.link:
        final u = g('url');
        return RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(u)
            ? u
            : 'https://$u';

      case CodeType.wifi:
        final sec = g('security');
        final t = sec == 'None' ? 'nopass' : (sec == 'WEP' ? 'WEP' : 'WPA');
        final b = StringBuffer('WIFI:T:$t;S:${_esc(g('ssid'))};');
        if (t != 'nopass' && g('password').isNotEmpty) {
          b.write('P:${_esc(g('password'))};');
        }
        if (g('hidden') == 'true') b.write('H:true;');
        b.write(';');
        return b.toString();

      case CodeType.contact:
        final lines = <String>[
          'BEGIN:VCARD',
          'VERSION:3.0',
          'N:;${g('name')};;;',
          'FN:${g('name')}',
          if (g('org').isNotEmpty) 'ORG:${g('org')}',
          if (g('phone').isNotEmpty) 'TEL:${g('phone')}',
          if (g('email').isNotEmpty) 'EMAIL:${g('email')}',
          'END:VCARD',
        ];
        return lines.join('\n');

      case CodeType.email:
        final q = <String>[
          if (g('subject').isNotEmpty)
            'subject=${Uri.encodeComponent(g('subject'))}',
          if (g('body').isNotEmpty) 'body=${Uri.encodeComponent(g('body'))}',
        ];
        return 'mailto:${g('to')}${q.isEmpty ? '' : '?${q.join('&')}'}';

      case CodeType.sms:
        return 'SMSTO:${g('phone')}:${g('message')}';

      case CodeType.location:
        return 'geo:${g('lat')},${g('lng')}';

      case CodeType.whatsapp:
        final digits = g('phone').replaceAll(RegExp(r'[^0-9]'), '');
        final text = g('message');
        return 'https://wa.me/$digits'
            '${text.isEmpty ? '' : '?text=${Uri.encodeComponent(text)}'}';

      case CodeType.payment:
        // A plain text payment request. It is not tied to any wallet app.
        return [
          'Payment request',
          'To: ${g('payee')}',
          'Account: ${g('account')}',
          if (g('amount').isNotEmpty) 'Amount: Rs ${g('amount')}',
          if (g('note').isNotEmpty) 'Note: ${g('note')}',
        ].join('\n');

      case CodeType.event:
        return [
          'BEGIN:VCALENDAR',
          'VERSION:2.0',
          'BEGIN:VEVENT',
          'SUMMARY:${g('title')}',
          if (g('location').isNotEmpty) 'LOCATION:${g('location')}',
          'DTSTART:${_dt(v['start']!)}',
          'DTEND:${_dt(v['end']!)}',
          'END:VEVENT',
          'END:VCALENDAR',
        ].join('\n');
    }
  }

  /// Short name used in the Recently created list.
  String titleOf(Map<String, String> v) {
    String g(String k) => _g(v, k);
    switch (this) {
      case CodeType.link:
        final host = Uri.tryParse(build(v))?.host ?? '';
        return host.isEmpty ? g('url') : host.replaceFirst('www.', '');
      case CodeType.wifi:
        return g('ssid');
      case CodeType.contact:
        return g('name');
      case CodeType.email:
        return g('to');
      case CodeType.sms:
      case CodeType.whatsapp:
        return g('phone');
      case CodeType.location:
        return '${g('lat')}, ${g('lng')}';
      case CodeType.payment:
        return g('payee');
      case CodeType.event:
        return g('title');
    }
  }
}