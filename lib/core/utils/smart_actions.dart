import 'dart:io';
import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/models/scan_item.dart';
import '../../data/models/scan_type.dart';
import 'payload_parsers.dart';

/// A button the result screen can show for a scanned code.
class SmartAction {
  const SmartAction(this.label, this.icon, this.run);
  final String label;
  final IconData icon;
  final Future<void> Function() run;
}

class SmartActions {
  /// Main action for this scan, or null if it is a plain copy-only type.
  static SmartAction? primaryFor(ScanItem item) {
    final raw = item.raw.trim();
    switch (item.type) {
      case ScanType.contact:
        return SmartAction('Save contact', Icons.person_add_alt_1_rounded,
            () => _saveContact(raw));
      case ScanType.email:
        return SmartAction(
            'Send email', Icons.mail_rounded, () => _email(raw));
      case ScanType.sms:
        return SmartAction('Send SMS', Icons.sms_rounded, () => _sms(raw));
      case ScanType.phone:
        return SmartAction('Call', Icons.call_rounded, () => _call(raw));
      case ScanType.location:
        return SmartAction(
            'Open in Maps', Icons.map_rounded, () => _openMap(raw));
      case ScanType.event:
        return SmartAction('Add to calendar', Icons.event_available_rounded,
            () => _addEvent(raw));
      default:
        return null;
    }
  }

  static void _fail([String msg = 'No app found for this action.']) =>
      Get.snackbar('Cannot open', msg);

  static Future<void> _launch(Uri uri) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) _fail();
    } catch (_) {
      _fail();
    }
  }

  static Future<void> _email(String raw) async {
    final e = PayloadParsers.email(raw);
    final q = <String>[
      if ((e['subject'] ?? '').isNotEmpty)
        'subject=${Uri.encodeComponent(e['subject']!)}',
      if ((e['body'] ?? '').isNotEmpty)
        'body=${Uri.encodeComponent(e['body']!)}',
    ];
    await _launch(
        Uri.parse('mailto:${e['to']}${q.isEmpty ? '' : '?${q.join('&')}'}'));
  }

  static Future<void> _sms(String raw) async {
    final s = PayloadParsers.sms(raw);
    final number = (s['number'] ?? '').replaceAll(RegExp(r'\s'), '');
    final msg = s['message'] ?? '';
    await _launch(Uri.parse(
        'sms:$number${msg.isEmpty ? '' : '?body=${Uri.encodeComponent(msg)}'}'));
  }

  static Future<void> _call(String raw) async {
    final number =
        PayloadParsers.phone(raw).replaceAll(RegExp(r'[^0-9+]'), '');
    await _launch(Uri.parse('tel:$number'));
  }

  static Future<void> _openMap(String raw) async {
    final g = PayloadParsers.geo(raw);
    if (g == null) return _fail('This location is not valid.');
    try {
      final ok = await launchUrl(
        Uri.parse('geo:${g.$1},${g.$2}?q=${g.$1},${g.$2}'),
        mode: LaunchMode.externalApplication,
      );
      if (ok) return;
    } catch (_) {}
    // No maps app: open Google Maps in the browser.
    await _launch(Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${g.$1},${g.$2}'));
  }

  /// Opens the phone's contacts app with the fields already filled in.
  static Future<void> _saveContact(String raw) async {
    if (!Platform.isAndroid) return _fail('Only available on Android.');
    final c = PayloadParsers.contact(raw);
    try {
      await AndroidIntent(
        action: 'android.intent.action.INSERT',
        type: 'vnd.android.cursor.dir/contact',
        arguments: <String, dynamic>{
          if ((c['name'] ?? '').isNotEmpty) 'name': c['name'],
          if ((c['phone'] ?? '').isNotEmpty) 'phone': c['phone'],
          if ((c['email'] ?? '').isNotEmpty) 'email': c['email'],
          if ((c['org'] ?? '').isNotEmpty) 'company': c['org'],
        },
      ).launch();
    } catch (_) {
      _fail('Could not open the contacts app.');
    }
  }

  /// Opens the phone's calendar with the event already filled in.
  static Future<void> _addEvent(String raw) async {
    if (!Platform.isAndroid) return _fail('Only available on Android.');
    final e = PayloadParsers.event(raw);
    final start = e.start ?? DateTime.now().add(const Duration(hours: 1));
    final end = e.end ?? start.add(const Duration(hours: 1));
    try {
      await AndroidIntent(
        action: 'android.intent.action.INSERT',
        data: 'content://com.android.calendar/events',
        arguments: <String, dynamic>{
          'title': e.title,
          if (e.location.isNotEmpty) 'eventLocation': e.location,
          if (e.description.isNotEmpty) 'description': e.description,
          'beginTime': start.millisecondsSinceEpoch,
          'endTime': end.millisecondsSinceEpoch,
        },
      ).launch();
    } catch (_) {
      _fail('Could not open the calendar app.');
    }
  }
}