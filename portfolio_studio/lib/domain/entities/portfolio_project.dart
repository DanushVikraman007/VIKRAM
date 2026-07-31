import 'package:path/path.dart' as p;

import '../../core/constants.dart';

/// One portfolio managed by Portfolio Studio, laid out on disk exactly as
/// specified in the architecture doc, §5.2:
///
/// ```
/// <rootPath>/
///   .portfolio-studio/        app-only metadata; website/ never reads this
///     project.meta.json
///   website/                  VERBATIM the original site — untouched core
///     index.html
///     site-config.json        == "project.json" from the original brief
///     css/  js/  resume/
/// ```
///
/// This entity is pure Dart (no `dart:io`, no Flutter) so it stays cheap to
/// unit-test and safe for any layer — including future plugins — to depend on.
class PortfolioProject {
  final String rootPath;
  final String displayName;
  final DateTime createdAt;
  final DateTime lastOpenedAt;
  final String? activeResumeTemplateId;

  const PortfolioProject({
    required this.rootPath,
    required this.displayName,
    required this.createdAt,
    required this.lastOpenedAt,
    this.activeResumeTemplateId,
  });

  String get websitePath => p.join(rootPath, ProjectLayout.websiteDirName);

  /// This is "project.json" from the original brief — see architecture doc §3.
  String get siteConfigPath => p.join(websitePath, ProjectLayout.siteConfigFileName);

  String get indexHtmlPath => p.join(websitePath, ProjectLayout.indexHtmlFileName);
  String get studioMetaDirPath => p.join(rootPath, ProjectLayout.studioMetaDirName);
  String get snapshotsDirPath => p.join(studioMetaDirPath, ProjectLayout.snapshotsDirName);
  String get resumeTemplatesDirPath => p.join(studioMetaDirPath, ProjectLayout.resumeTemplatesDirName);

  PortfolioProject copyWith({
    String? displayName,
    DateTime? lastOpenedAt,
    String? activeResumeTemplateId,
  }) {
    return PortfolioProject(
      rootPath: rootPath,
      displayName: displayName ?? this.displayName,
      createdAt: createdAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      activeResumeTemplateId: activeResumeTemplateId ?? this.activeResumeTemplateId,
    );
  }

  Map<String, dynamic> toMetaJson() => {
        'displayName': displayName,
        'createdAt': createdAt.toIso8601String(),
        'lastOpenedAt': lastOpenedAt.toIso8601String(),
        'activeResumeTemplateId': activeResumeTemplateId,
      };

  factory PortfolioProject.fromMetaJson(String rootPath, Map<String, dynamic> json) {
    final name = json['displayName'] as String?;
    return PortfolioProject(
      rootPath: rootPath,
      displayName: (name != null && name.trim().isNotEmpty) ? name : p.basename(rootPath),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      lastOpenedAt: DateTime.tryParse(json['lastOpenedAt'] as String? ?? '') ?? DateTime.now(),
      activeResumeTemplateId: json['activeResumeTemplateId'] as String?,
    );
  }

  /// Equality is keyed on [rootPath] alone: two [PortfolioProject] instances
  /// for the same folder are "the same project" for every purpose in this
  /// app, even if one was loaded a moment before the other and their
  /// `lastOpenedAt` differs by a few milliseconds. This matters concretely:
  /// `.family` providers (`editorControllerProvider(project)`,
  /// `assetsControllerProvider(project)`, …) use `==`/`hashCode` to decide
  /// whether two calls refer to the same running instance — without this,
  /// a screen that reloads the project independently would spin up a
  /// second local server and a second WebView for the same folder instead
  /// of reusing the one already running.
  @override
  bool operator ==(Object other) => other is PortfolioProject && other.rootPath == rootPath;

  @override
  int get hashCode => rootPath.hashCode;
}
