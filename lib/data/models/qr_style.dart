import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Color;

enum QrShape {
  square('Square'),
  dots('Dots'),
  rounded('Rounded'),
  liquid('Liquid');

  const QrShape(this.label);
  final String label;
}

enum QrEyeShape {
  square('Square'),
  rounded('Rounded'),
  circle('Circle');

  const QrEyeShape(this.label);
  final String label;
}

/// Look of a generated QR code.
class QrStyle {
  const QrStyle({
    this.shape = QrShape.rounded,
    this.eye = QrEyeShape.rounded,
    this.fg = const Color(0xFF000000),
    this.bg = const Color(0xFFFFFFFF), // null means transparent
    this.logoBytes,
  });

  final QrShape shape;
  final QrEyeShape eye;
  final Color fg;
  final Color? bg;
  final Uint8List? logoBytes;

  QrStyle copyWith({
    QrShape? shape,
    QrEyeShape? eye,
    Color? fg,
    Color? bg,
    bool transparentBg = false,
    Uint8List? logoBytes,
    bool clearLogo = false,
  }) =>
      QrStyle(
        shape: shape ?? this.shape,
        eye: eye ?? this.eye,
        fg: fg ?? this.fg,
        bg: transparentBg ? null : (bg ?? this.bg),
        logoBytes: clearLogo ? null : (logoBytes ?? this.logoBytes),
      );

  Map<String, dynamic> toJson() => {
        'shape': shape.name,
        'eye': eye.name,
        'fg': fg.toARGB32(),
        'bg': bg?.toARGB32(),
        'logo': logoBytes == null ? null : base64Encode(logoBytes!),
      };

  factory QrStyle.fromJson(Map<String, dynamic> j) => QrStyle(
        shape: QrShape.values.firstWhere(
          (e) => e.name == j['shape'],
          orElse: () => QrShape.rounded,
        ),
        eye: QrEyeShape.values.firstWhere(
          (e) => e.name == j['eye'],
          orElse: () => QrEyeShape.rounded,
        ),
        fg: Color((j['fg'] as int?) ?? 0xFF000000),
        bg: j['bg'] == null ? null : Color(j['bg'] as int),
        logoBytes:
            j['logo'] == null ? null : base64Decode(j['logo'] as String),
      );
}