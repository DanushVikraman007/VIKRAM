/// A lightweight pointer to a project the user has opened before, shown on
/// the Dashboard (architecture doc §7.1). Deliberately separate from
/// [PortfolioProject] itself: this is app-level bookkeeping (which projects
/// exist and when they were last touched), not project content.
class RecentProjectEntry {
  final String rootPath;
  final String displayName;
  final DateTime lastOpenedAt;

  const RecentProjectEntry({
    required this.rootPath,
    required this.displayName,
    required this.lastOpenedAt,
  });

  Map<String, dynamic> toJson() => {
        'rootPath': rootPath,
        'displayName': displayName,
        'lastOpenedAt': lastOpenedAt.toIso8601String(),
      };

  factory RecentProjectEntry.fromJson(Map<String, dynamic> json) {
    return RecentProjectEntry(
      rootPath: json['rootPath'] as String,
      displayName: json['displayName'] as String,
      lastOpenedAt: DateTime.tryParse(json['lastOpenedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
