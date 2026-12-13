/// One place for "is this a link?" and "add https if missing".
class UrlUtils {
  static final _scheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://');

  // Bare domains (no www, no path) are accepted only for these endings,
  // so "README.md" or "john.doe" are not treated as websites.
  static const _tlds = {
    'com', 'net', 'org', 'edu', 'gov', 'io', 'co', 'pk', 'in', 'uk', 'us',
    'app', 'dev', 'me', 'info', 'biz', 'ai', 'tv', 'ly', 'to', 'cc', 'ae',
    'sa', 'ca', 'au', 'de', 'fr', 'it', 'es', 'nl', 'ru', 'cn', 'jp', 'bd',
    'xyz', 'site', 'online', 'store', 'shop', 'tech', 'page', 'link', 'live',
  };

  static bool hasScheme(String v) => _scheme.hasMatch(v.trim());

  /// Adds https:// only when the text really has no scheme
  /// ("httpsecure.com" is a domain, not a scheme).
  static String normalize(String raw) {
    final v = raw.trim();
    return hasScheme(v) ? v : 'https://$v';
  }

  static bool looksLikeUrl(String v) {
    final s = v.trim();
    if (s.isEmpty || RegExp(r'\s').hasMatch(s)) return false;
    final lower = s.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return Uri.tryParse(s)?.host.isNotEmpty ?? false;
    }
    if (hasScheme(s)) return false;

    if (RegExp(r'^\d{1,3}(\.\d{1,3}){3}(:\d+)?(/.*)?$').hasMatch(lower)) {
      return true;
    }
    final m = RegExp(r'^((?:[a-z0-9-]+\.)+([a-z]{2,}))(?::\d+)?(/.*)?$')
        .firstMatch(lower);
    if (m == null) return false;
    final host = m.group(1)!;
    final tld = m.group(2)!;
    final path = m.group(3);
    if (host.startsWith('www.') || (path != null && path.length > 1)) {
      return true;
    }
    return _tlds.contains(tld);
  }
}