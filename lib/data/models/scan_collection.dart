import 'package:flutter/material.dart';

/// Colors and icons a collection can use.
class CollectionStyle {
  static const colors = <Color>[
    Color(0xFF5B3DF5),
    Color(0xFF0F9D8A),
    Color(0xFFE8590C),
    Color(0xFF1F4FD8),
    Color(0xFFC2255C),
    Color(0xFF7A5C2E),
  ];

  static const icons = <IconData>[
    Icons.work_rounded,
    Icons.shopping_bag_rounded,
    Icons.wifi_rounded,
    Icons.event_rounded,
    Icons.folder_rounded,
    Icons.star_rounded,
    Icons.home_rounded,
    Icons.school_rounded,
  ];
}

class ScanCollection {
  const ScanCollection({
    required this.id,
    required this.name,
    required this.colorIndex,
    required this.iconIndex,
  });

  final String id;
  final String name;
  final int colorIndex;
  final int iconIndex;

  Color get color =>
      CollectionStyle.colors[colorIndex % CollectionStyle.colors.length];
  IconData get icon =>
      CollectionStyle.icons[iconIndex % CollectionStyle.icons.length];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color': colorIndex,
        'icon': iconIndex,
      };

  factory ScanCollection.fromJson(Map<String, dynamic> j) => ScanCollection(
        id: j['id'] as String,
        name: j['name'] as String,
        colorIndex: (j['color'] as int?) ?? 0,
        iconIndex: (j['icon'] as int?) ?? 4,
      );
}