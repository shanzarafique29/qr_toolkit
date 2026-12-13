import 'scan_type.dart';

class ScanItem {
  const ScanItem({
    required this.id,
    required this.title,
    required this.raw,
    required this.type,
    required this.createdAt,
    this.note = '',
    this.inVault = false,
    this.collectionId,
    this.shield,
  });

  final String id;
  final String title; // short label shown in lists
  final String raw; // full scanned value
  final ScanType type;
  final DateTime createdAt;
  final String note; // user note, edited in the detail screen
  final bool inVault; // hidden from history when true
  final String? collectionId; // folder this scan belongs to, if any
  final int? shield; // Link Shield score (0-100) for links, once checked

  ScanItem copyWith({
    String? title,
    String? note,
    bool? inVault,
    String? collectionId,
    bool clearCollection = false,
    int? shield,
  }) =>
      ScanItem(
        id: id,
        title: title ?? this.title,
        raw: raw,
        type: type,
        createdAt: createdAt,
        note: note ?? this.note,
        inVault: inVault ?? this.inVault,
        collectionId:
            clearCollection ? null : (collectionId ?? this.collectionId),
        shield: shield ?? this.shield,
      );

  /// Human readable time: "8:12 pm", "Yesterday" or "3/10".
  String get time {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(createdAt.year, createdAt.month, createdAt.day);
    final diff = (today.difference(day).inHours / 24).round();
    if (diff == 0) {
      final h = createdAt.hour % 12 == 0 ? 12 : createdAt.hour % 12;
      final m = createdAt.minute.toString().padLeft(2, '0');
      return '$h:$m ${createdAt.hour >= 12 ? 'pm' : 'am'}';
    }
    if (diff == 1) return 'Yesterday';
    return '${createdAt.day}/${createdAt.month}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'raw': raw,
        'type': type.name,
        'createdAt': createdAt.toIso8601String(),
        'note': note,
        'inVault': inVault,
        'collectionId': collectionId,
        'shield': shield,
      };

  factory ScanItem.fromJson(Map<String, dynamic> j) => ScanItem(
        id: j['id'] as String,
        title: j['title'] as String,
        raw: j['raw'] as String,
        type: ScanType.values.firstWhere(
          (t) => t.name == j['type'],
          orElse: () => ScanType.text,
        ),
        createdAt: DateTime.parse(j['createdAt'] as String),
        // Older saved scans do not have these fields yet.
        note: (j['note'] as String?) ?? '',
        inVault: (j['inVault'] as bool?) ?? false,
        collectionId: j['collectionId'] as String?,
        shield: j['shield'] as int?,
      );
}