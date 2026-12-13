import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/url_utils.dart';

class ShieldCheck {
  const ShieldCheck(this.label, this.ok);
  final String label;
  final bool ok;
}

class ShieldReport {
  const ShieldReport(this.score, this.checks, {this.complete = true});
  final int score; // 0 to 100
  final List<ShieldCheck> checks;

  /// false when the online checks could not run (offline, site unreachable).
  /// Incomplete reports are never cached and never score above 70.
  final bool complete;

  String get verdict => score >= 80 ? 'Safe' : (score >= 50 ? 'Caution' : 'Risky');
}

/// Checks a URL with local heuristics, a redirect check and Google Safe Browsing.
class LinkShieldService {
  // Passed with --dart-define=SAFE_BROWSING_KEY=...
  static const _apiKey = String.fromEnvironment('SAFE_BROWSING_KEY');

  static const _shorteners = {
    'bit.ly', 'tinyurl.com', 't.co', 'goo.gl', 'is.gd', 'ow.ly', 'buff.ly',
    'cutt.ly', 'rb.gy', 'shorturl.at', 'tiny.cc', 'rebrand.ly',
  };

  // One request per URL. Failed / incomplete reports are removed again, so
  // going back online gives a real result instead of a stuck one.
  static final _cache = <String, Future<ShieldReport>>{};

  Future<ShieldReport> analyze(String raw) {
    final url = UrlUtils.normalize(raw);
    final f = _cache.putIfAbsent(url, () => _run(url));
    f.then((r) {
      if (!r.complete) _cache.remove(url);
    }).catchError((_) {
      _cache.remove(url);
    });
    return f;
  }

  Future<ShieldReport> _run(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) {
      return const ShieldReport(0, [ShieldCheck('Invalid URL', false)]);
    }

    var score = 100;
    var complete = true;
    final checks = <ShieldCheck>[];

    // 1. HTTPS
    final https = uri.scheme == 'https';
    if (!https) score -= 25;
    checks.add(ShieldCheck(https ? 'HTTPS valid' : 'Not using HTTPS', https));

    // 2. Domain heuristics
    final host = uri.host.toLowerCase();
    final isIp = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(host);
    final punycode = host.contains('xn--');
    const badTlds = ['.zip', '.mov', '.click', '.loan', '.gq', '.tk', '.ml', '.cf'];
    final badTld = badTlds.any(host.endsWith);
    final tooManyParts = host.split('.').length > 4;
    final domainOk = !(isIp || punycode || badTld || tooManyParts);
    if (!domainOk) score -= 30;
    checks.add(ShieldCheck(
      domainOk ? 'Domain looks normal' : 'Suspicious domain',
      domainOk,
    ));

    // 2b. Fake brand sites (jazzcash-bonus.xyz, paypa1.com...). Works offline.
    final fake = _BrandGuard.check(host);
    if (fake != null) {
      score -= fake.strong ? 50 : 25;
      checks.add(ShieldCheck(
        fake.strong
            ? 'Looks like a fake ${fake.name} site'
            : 'Name resembles ${fake.name}, but it is not their site',
        false,
      ));
    }

    // 3. URL shortener: the real destination is hidden
    final shortener = _shorteners.contains(host.replaceFirst('www.', ''));
    if (shortener) {
      score -= 15;
      checks.add(const ShieldCheck('URL shortener hides the real site', false));
    }

    // 4. Redirects (followed manually, max 5 hops)
    final redirect = await _followRedirects(uri);
    if (redirect != null) {
      final (hops, finalHost) = redirect;
      final changedHost = finalHost != host;
      final ok = hops == 0 || (hops <= 2 && !changedHost);
      if (!ok) score -= 20;
      checks.add(ShieldCheck(
        hops == 0
            ? 'No redirects'
            : '$hops redirect${hops > 1 ? 's' : ''}${changedHost ? ' to $finalHost' : ''}',
        ok,
      ));
    } else {
      // Offline or site unreachable: we could not verify anything online.
      complete = false;
      if (score > 70) score = 70;
      checks.add(const ShieldCheck('Could not check the site online', false));
    }

    // 5. Google Safe Browsing (only if a key was provided)
    if (_apiKey.isNotEmpty) {
      final flagged = await _safeBrowsingFlagged(url);
      if (flagged != null) {
        if (flagged) score = score.clamp(0, 10);
        checks.add(ShieldCheck(
          flagged ? 'Flagged as dangerous by Google' : 'No known threats',
          !flagged,
        ));
      } else {
        complete = false;
      }
    } else {
      // Be honest: without a key the reputation check never ran.
      checks.add(const ShieldCheck('Online reputation check is off', false));
    }

    return ShieldReport(score.clamp(0, 100), checks, complete: complete);
  }

  /// Returns (number of hops, final host) or null if the site is unreachable.
  Future<(int, String)?> _followRedirects(Uri start) async {
    final client = http.Client();
    try {
      var current = start;
      var hops = 0;
      while (hops < 5) {
        final req = http.Request('HEAD', current)..followRedirects = false;
        final res = await client.send(req).timeout(const Duration(seconds: 5));
        final loc = res.headers['location'];
        if (res.statusCode >= 300 && res.statusCode < 400 && loc != null) {
          current = current.resolve(loc);
          hops++;
        } else {
          break;
        }
      }
      return (hops, current.host.toLowerCase());
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  /// true = flagged, false = clean, null = request failed.
  Future<bool?> _safeBrowsingFlagged(String url) async {
    try {
      final res = await http
          .post(
            Uri.parse(
                'https://safebrowsing.googleapis.com/v4/threatMatches:find?key=$_apiKey'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'client': {'clientId': 'qr_toolkit', 'clientVersion': '1.0.0'},
              'threatInfo': {
                'threatTypes': [
                  'MALWARE',
                  'SOCIAL_ENGINEERING',
                  'UNWANTED_SOFTWARE',
                  'POTENTIALLY_HARMFUL_APPLICATION',
                ],
                'platformTypes': ['ANY_PLATFORM'],
                'threatEntryTypes': ['URL'],
                'threatEntries': [
                  {'url': url},
                ],
              },
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body);
      return data is Map && data['matches'] != null;
    } catch (_) {
      return null;
    }
  }
}


class _Brand {
  const _Brand(this.name, this.keys, this.domains);
  final String name;
  final List<String> keys; // names scammers copy
  final List<String> domains; // the real sites
}

class _BrandHit {
  const _BrandHit(this.name, this.strong);
  final String name;
  final bool strong;
}

/// Spots look-alike domains of popular Pakistani and global brands.
/// Needs no internet.
class _BrandGuard {
  static const _brands = [
    _Brand('JazzCash', ['jazzcash'], ['jazzcash.com.pk', 'jazz.com.pk']),
    _Brand('Easypaisa', ['easypaisa'], ['easypaisa.com.pk', 'telenor.com.pk']),
    _Brand('HBL', ['hbl'], ['hbl.com']),
    _Brand('UBL', ['ubl'], ['ubl.com.pk', 'ubldigital.com']),
    _Brand('Meezan Bank', ['meezanbank', 'meezan'], ['meezanbank.com']),
    _Brand('Bank Alfalah', ['bankalfalah', 'alfalah'],
        ['bankalfalah.com', 'alfalah.com']),
    _Brand('SadaPay', ['sadapay'], ['sadapay.pk']),
    _Brand('NayaPay', ['nayapay'], ['nayapay.com']),
    _Brand('Daraz', ['daraz'],
        ['daraz.pk', 'daraz.com', 'daraz.com.bd', 'daraz.lk', 'daraz.com.np']),
    _Brand('NADRA', ['nadra'], ['nadra.gov.pk']),
    _Brand('PayPal', ['paypal'], ['paypal.com', 'paypal.me']),
    _Brand('WhatsApp', ['whatsapp'], ['whatsapp.com', 'whatsapp.net', 'wa.me']),
  ];

  static _BrandHit? check(String host) {
    final h = host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');

    // The real site of a brand: nothing to warn about.
    for (final b in _brands) {
      if (b.domains.any((d) => h == d || h.endsWith('.$d'))) return null;
    }

    // Words in the domain: "secure-jazzcash.xyz" -> secure, jazzcash, xyz.
    final labels = h.split('.');
    final words = <String>{
      for (final l in labels) ...[
        l.replaceAll('-', ''),
        ...l.split(RegExp(r'[-_]')),
      ],
    }..removeWhere((w) => w.isEmpty);

    _BrandHit? weak;
    for (final b in _brands) {
      for (final key in b.keys) {
        for (final w in words) {
          final n = _norm(w);
          if (n == key) return _BrandHit(b.name, true);
          if (key.length >= 6 && _oneEdit(n, key)) {
            return _BrandHit(b.name, true);
          }
          if (key.length >= 5 && n.contains(key)) {
            weak ??= _BrandHit(b.name, false);
          }
        }
      }
    }
    return weak;
  }

  /// Digits and symbols used instead of letters: paypa1, g00gle.
  static String _norm(String w) => w
      .replaceAll('0', 'o')
      .replaceAll('1', 'l')
      .replaceAll('3', 'e')
      .replaceAll('4', 'a')
      .replaceAll('5', 's')
      .replaceAll(r'$', 's');

  /// True when [a] and [b] differ by exactly one edit
  /// (one letter changed, added or removed).
  static bool _oneEdit(String a, String b) {
    if (a == b) return false;
    if ((a.length - b.length).abs() > 1) return false;
    var i = 0, j = 0, edits = 0;
    while (i < a.length && j < b.length) {
      if (a[i] == b[j]) {
        i++;
        j++;
        continue;
      }
      if (++edits > 1) return false;
      if (a.length > b.length) {
        i++;
      } else if (a.length < b.length) {
        j++;
      } else {
        i++;
        j++;
      }
    }
    return edits + (a.length - i) + (b.length - j) <= 1;
  }
}