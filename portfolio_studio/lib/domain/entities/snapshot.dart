/// One point-in-time copy of `site-config.json`, stored at
/// `.portfolio-studio/snapshots/<id>.json` (architecture doc §7.8, Layer 1).
/// [id] doubles as the filename (minus extension) and is colon-free so it's
/// a valid filename on Windows too.
class Snapshot {
  final String id;
  final DateTime createdAt;
  final String label;

  const Snapshot({
    required this.id,
    required this.createdAt,
    this.label = '',
  });

  Map<String, dynamic> toIndexJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'label': label,
      };

  factory Snapshot.fromIndexJson(Map<String, dynamic> json) => Snapshot(
        id: json['id'] as String,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        label: json['label'] as String? ?? '',
      );
}
