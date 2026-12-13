import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';    
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;  
import 'package:qr/qr.dart';
import '../../data/models/qr_style.dart';

/// The dark/light grid of a QR code.
class QrMatrix {
  QrMatrix._(this.size, this._dark);

  final int size;
  final List<List<bool>> _dark;

  /// [highEc] raises error correction, needed when a logo covers the center.
  static QrMatrix build(String data, {required bool highEc}) {
    final code = QrCode.fromData(
      data: data,
      errorCorrectLevel:
          highEc ? QrErrorCorrectLevel.H : QrErrorCorrectLevel.M,
    );
    final img = QrImage(code);
    final n = img.moduleCount;
    return QrMatrix._(
      n,
      List.generate(n, (r) => List.generate(n, (c) => img.isDark(r, c))),
    );
  }

  bool dark(int r, int c) =>
      r >= 0 && c >= 0 && r < size && c < size && _dark[r][c];

  /// True for the three big corner squares (drawn separately).
  bool isFinder(int r, int c) =>
      (r < 7 && c < 7) || (r < 7 && c >= size - 7) || (r >= size - 7 && c < 7);
}

/// Draws a styled QR code. All geometry is in "module units" so the same
/// numbers are used for the screen preview, PNG and SVG.
class StyledQrPainter extends CustomPainter {
  StyledQrPainter({required this.matrix, required this.style, this.logo});

  final QrMatrix matrix;
  final QrStyle style;
  final ui.Image? logo;

  @override
  void paint(Canvas canvas, Size size) {
    final total = matrix.size + 2 * QrRender.quiet;
    canvas.save();
    canvas.scale(size.shortestSide / total);
    QrRender._draw(canvas, matrix, style, logo);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant StyledQrPainter old) =>
      old.matrix != matrix || old.style != style || old.logo != logo;
}

class QrRender {
  static const quiet = 2; // empty border around the code, in modules
  static const _logoFraction = 0.22; // logo width compared to the whole code

  /// Corner radii (top-left, top-right, bottom-right, bottom-left) of one
  /// module, as a fraction of the module size.
  static (double, double, double, double) _corners(
      QrMatrix m, QrShape shape, int r, int c) {
    switch (shape) {
      case QrShape.square:
        return (0.0, 0.0, 0.0, 0.0);
      case QrShape.dots:
        return (0.5, 0.5, 0.5, 0.5);
      case QrShape.rounded:
        return (0.32, 0.32, 0.32, 0.32);
      case QrShape.liquid:
        // Round a corner only when both neighbours next to it are empty.
        final up = m.dark(r - 1, c);
        final down = m.dark(r + 1, c);
        final left = m.dark(r, c - 1);
        final right = m.dark(r, c + 1);
        return (
          !up && !left ? 0.5 : 0.0,
          !up && !right ? 0.5 : 0.0,
          !down && !right ? 0.5 : 0.0,
          !down && !left ? 0.5 : 0.0,
        );
    }
  }

  static double _eyeRatio(QrEyeShape e) {
    switch (e) {
      case QrEyeShape.square:
        return 0.0;
      case QrEyeShape.rounded:
        return 0.26;
      case QrEyeShape.circle:
        return 0.5;
    }
  }

  static Rect _logoRect(double total) => Rect.fromCenter(
        center: Offset(total / 2, total / 2),
        width: total * _logoFraction,
        height: total * _logoFraction,
      );

  static List<(int, int)> _eyeOrigins(QrMatrix m) =>
      [(0, 0), (0, m.size - 7), (m.size - 7, 0)];

  // ---------------------------------------------------------------- canvas

  static void _draw(Canvas canvas, QrMatrix m, QrStyle st, ui.Image? logo) {
    final total = (m.size + 2 * quiet).toDouble();

    if (st.bg != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, total, total),
          Radius.circular(total * 0.04),
        ),
        Paint()..color = st.bg!,
      );
    }

    final paint = Paint()
      ..color = st.fg
      ..isAntiAlias = true;
    final hole = logo != null ? _logoRect(total).inflate(0.4) : null;
    final inset = st.shape == QrShape.dots ? 0.06 : 0.0;

    // Data modules
    for (var r = 0; r < m.size; r++) {
      for (var c = 0; c < m.size; c++) {
        if (!m.dark(r, c) || m.isFinder(r, c)) continue;
        final x = (c + quiet).toDouble();
        final y = (r + quiet).toDouble();
        final rect = Rect.fromLTWH(x, y, 1, 1);
        if (hole != null && hole.overlaps(rect)) continue;

        final k = _corners(m, st.shape, r, c);
        final w = 1 - 2 * inset;
        // A tiny overlap hides hairline gaps between neighbours.
        final bleed = inset == 0 ? 0.012 : 0.0;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(x + inset, y + inset, w, w).inflate(bleed),
            topLeft: Radius.circular(k.$1 * w),
            topRight: Radius.circular(k.$2 * w),
            bottomRight: Radius.circular(k.$3 * w),
            bottomLeft: Radius.circular(k.$4 * w),
          ),
          paint,
        );
      }
    }

    // The three corner "eyes"
    final ratio = _eyeRatio(st.eye);
    RRect rr(double x, double y, double w) => RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, w), Radius.circular(w * ratio));
    for (final (r, c) in _eyeOrigins(m)) {
      final x = (c + quiet).toDouble();
      final y = (r + quiet).toDouble();
      canvas.drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRRect(rr(x, y, 7))
          ..addRRect(rr(x + 1, y + 1, 5)),
        paint,
      );
      canvas.drawRRect(rr(x + 2, y + 2, 3), paint);
    }

    if (logo != null) {
      final box = _logoRect(total);
      canvas.drawRRect(
        RRect.fromRectAndRadius(box.inflate(0.3), const Radius.circular(0.8)),
        Paint()..color = st.bg ?? Colors.white,
      );
      canvas.save();
      canvas.clipRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(0.6)));
      paintImage(
        canvas: canvas,
        rect: box,
        image: logo,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
      );
      canvas.restore();
    }
  }

  static Future<Uint8List> png(
    QrMatrix m,
    QrStyle st,
    ui.Image? logo, {
    int px = 1024,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    StyledQrPainter(matrix: m, style: st, logo: logo)
        .paint(canvas, Size(px.toDouble(), px.toDouble()));
    final image = await recorder.endRecording().toImage(px, px);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  static String _f(double v) =>
      v.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  /// Rounded square as an SVG path, each corner with its own radius.
  static String _rrPath(double x, double y, double w, double tl, double tr,
      double br, double bl) {
    final h = w;
    return 'M${_f(x + tl)} ${_f(y)}H${_f(x + w - tr)}'
        'A${_f(tr)} ${_f(tr)} 0 0 1 ${_f(x + w)} ${_f(y + tr)}'
        'V${_f(y + h - br)}'
        'A${_f(br)} ${_f(br)} 0 0 1 ${_f(x + w - br)} ${_f(y + h)}'
        'H${_f(x + bl)}'
        'A${_f(bl)} ${_f(bl)} 0 0 1 ${_f(x)} ${_f(y + h - bl)}'
        'V${_f(y + tl)}'
        'A${_f(tl)} ${_f(tl)} 0 0 1 ${_f(x + tl)} ${_f(y)}Z';
  }

  static String _mime(Uint8List b) =>
      (b.length > 2 && b[0] == 0xFF && b[1] == 0xD8) ? 'image/jpeg' : 'image/png';

  static String svg(QrMatrix m, QrStyle st) {
    final total = (m.size + 2 * quiet).toDouble();
    final b = StringBuffer(
      '<svg xmlns="http://www.w3.org/2000/svg" '
      'viewBox="0 0 ${_f(total)} ${_f(total)}" width="1024" height="1024">',
    );
    if (st.bg != null) {
      b.write('<rect width="${_f(total)}" height="${_f(total)}" '
          'rx="${_f(total * 0.04)}" fill="${_hex(st.bg!)}"/>');
    }

    final fg = _hex(st.fg);
    final hole =
        st.logoBytes != null ? _logoRect(total).inflate(0.4) : null;
    final inset = st.shape == QrShape.dots ? 0.06 : 0.0;
    final w = 1 - 2 * inset;

    // All data modules in a single path
    final d = StringBuffer();
    for (var r = 0; r < m.size; r++) {
      for (var c = 0; c < m.size; c++) {
        if (!m.dark(r, c) || m.isFinder(r, c)) continue;
        final x = (c + quiet).toDouble();
        final y = (r + quiet).toDouble();
        if (hole != null && hole.overlaps(Rect.fromLTWH(x, y, 1, 1))) continue;
        final k = _corners(m, st.shape, r, c);
        d.write(_rrPath(x + inset, y + inset, w, k.$1 * w, k.$2 * w,
            k.$3 * w, k.$4 * w));
      }
    }
    b.write('<path fill="$fg" d="$d"/>');

    // Eyes
    final ratio = _eyeRatio(st.eye);
    String eyePath(double x, double y, double s) =>
        _rrPath(x, y, s, s * ratio, s * ratio, s * ratio, s * ratio);
    for (final (r, c) in _eyeOrigins(m)) {
      final x = (c + quiet).toDouble();
      final y = (r + quiet).toDouble();
      b.write('<path fill="$fg" fill-rule="evenodd" '
          'd="${eyePath(x, y, 7)}${eyePath(x + 1, y + 1, 5)}"/>');
      b.write('<path fill="$fg" d="${eyePath(x + 2, y + 2, 3)}"/>');
    }

    // Logo
    if (st.logoBytes != null) {
      final box = _logoRect(total);
      final back = box.inflate(0.3);
      b.write('<rect x="${_f(back.left)}" y="${_f(back.top)}" '
          'width="${_f(back.width)}" height="${_f(back.height)}" rx="0.8" '
          'fill="${_hex(st.bg ?? Colors.white)}"/>');
      b.write('<image x="${_f(box.left)}" y="${_f(box.top)}" '
          'width="${_f(box.width)}" height="${_f(box.height)}" '
          'preserveAspectRatio="xMidYMid slice" '
          'href="data:${_mime(st.logoBytes!)};base64,'
          '${base64Encode(st.logoBytes!)}"/>');
    }

    b.write('</svg>');
    return b.toString();
  }

 // ------------------------------------------------------------------- PDF

  static Future<Uint8List> pdf(Uint8List pngBytes) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) => pw.Center(
          child: pw.Image(
            pw.MemoryImage(pngBytes),
            width: 360,
            height: 360,
          ),
        ),
      ),
    );
    return doc.save();
  }
}