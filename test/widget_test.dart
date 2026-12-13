import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_toolkit/core/utils/scan_parser.dart';
import 'package:qr_toolkit/core/utils/url_utils.dart';
import 'package:qr_toolkit/data/models/code_type.dart';
import 'package:qr_toolkit/data/models/scan_type.dart';

void main() {
  group('UrlUtils', () {
    test('real links', () {
      expect(UrlUtils.looksLikeUrl('example.com'), isTrue);
      expect(UrlUtils.looksLikeUrl('https://a.pk/x'), isTrue);
      expect(UrlUtils.looksLikeUrl('www.site.xyz'), isTrue);
    });
    test('not links', () {
      expect(UrlUtils.looksLikeUrl('README.md'), isFalse);
      expect(UrlUtils.looksLikeUrl('3.14'), isFalse);
      expect(UrlUtils.looksLikeUrl('john.doe'), isFalse);
      expect(UrlUtils.looksLikeUrl('hello world'), isFalse);
    });
    test('normalize', () {
      expect(UrlUtils.normalize('httpsecure.com'), 'https://httpsecure.com');
      expect(UrlUtils.normalize('http://a.com'), 'http://a.com');
    });
  });

  group('ScanParser', () {
    test('wifi', () {
      final i = ScanParser.build('WIFI:T:WPA;S:Home;P:pw;;', BarcodeFormat.qrCode);
      expect(i.type, ScanType.wifi);
      expect(i.title, 'Home');
    });
    test('plain text file name stays text', () {
      final i = ScanParser.build('README.md', BarcodeFormat.qrCode);
      expect(i.type, ScanType.text);
    });
    test('EAN is a product', () {
      final i = ScanParser.build('8901234567890', BarcodeFormat.ean13);
      expect(i.type, ScanType.product);
    });
  });

  group('CodeType.build', () {
    test('link adds https', () {
      expect(CodeType.link.build({'url': 'example.com'}), 'https://example.com');
    });
    test('wifi payload', () {
      expect(
        CodeType.wifi.build({'ssid': 'Home', 'security': 'WPA/WPA2', 'password': 'pw'}),
        'WIFI:T:WPA;S:Home;P:pw;;',
      );
    });
  });
}