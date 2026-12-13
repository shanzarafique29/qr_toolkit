import 'code_type.dart';
import 'qr_style.dart';

/// A QR code the user created and saved in "Recently created".
class CreatedCode {
  const CreatedCode({
    required this.id,
    required this.typeName,
    required this.title,
    required this.payload,
    required this.style,
    required this.createdAt,
  });

  final String id;
  final String typeName; // CodeType.name
  final String title;
  final String payload; // text inside the QR
  final QrStyle style;
  final DateTime createdAt;

  CodeType get type => CodeType.values.firstWhere(
        (t) => t.name == typeName,
        orElse: () => CodeType.link,
      );

  /// "Today", "Yesterday" or "3 days ago".
  String get ago {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(createdAt.year, createdAt.month, createdAt.day);
    final diff = (today.difference(day).inHours / 24).round();
    if (diff <= 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return '$diff days ago';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': typeName,
        'title': title,
        'payload': payload,
        'style': style.toJson(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory CreatedCode.fromJson(Map<String, dynamic> j) => CreatedCode(
        id: j['id'] as String,
        typeName: j['type'] as String,
        title: j['title'] as String,
        payload: j['payload'] as String,
        style: QrStyle.fromJson(j['style'] as Map<String, dynamic>),
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}