/// Shared literal names for the on-disk project layout defined in the
/// architecture doc (PORTFOLIO_STUDIO_ARCHITECTURE.md, §5.2). Centralized
/// here so `PortfolioProject`, `ProjectRepositoryImpl`, and `LocalSiteServer`
/// can't quietly drift apart on what a folder or file is called.
class ProjectLayout {
  ProjectLayout._();

  /// App-only metadata directory. `website/` never reads anything from here.
  static const String studioMetaDirName = '.portfolio-studio';
  static const String metaFileName = 'project.meta.json';
  static const String snapshotsDirName = 'snapshots';
  static const String resumeTemplatesDirName = 'resume-templates';

  /// The original site, relocated verbatim. Untouched core.
  static const String websiteDirName = 'website';
  static const String siteConfigFileName = 'site-config.json';
  static const String indexHtmlFileName = 'index.html';
}
