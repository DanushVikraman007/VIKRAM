import '../entities/portfolio_project.dart';
import '../entities/recent_project_entry.dart';

/// Everything the app needs to know about projects-as-files, kept behind one
/// interface so use-cases and controllers never touch `dart:io` directly.
/// The concrete implementation lives in `data/filesystem/project_repository_impl.dart`.
abstract class ProjectRepository {
  /// True if `<rootPath>/website/index.html` and `site-config.json` both
  /// exist — the acceptance test from the architecture doc's migration plan
  /// (§9, step 2) applied at runtime, so Open Project fails fast and clearly
  /// on the wrong folder instead of loading a blank preview.
  Future<bool> looksLikeProjectFolder(String rootPath);

  /// Reads `.portfolio-studio/project.meta.json`, backfilling it if a project
  /// predates Portfolio Studio (e.g. a freshly relocated existing site).
  Future<PortfolioProject> loadProject(String rootPath);

  /// Updates `lastOpenedAt` on disk and records the project in the app-level
  /// Recent Projects list — the two are the same real-world event.
  Future<void> touchLastOpened(String rootPath);

  /// Scaffolds a brand-new project at `<parentDirectory>/<slug of displayName>`,
  /// seeding `website/` from the bundled reference site. No email/author-contact
  /// parameter — see architecture doc §6.4.
  Future<PortfolioProject> createProject({
    required String parentDirectory,
    required String displayName,
  });

  /// Raw parsed `site-config.json` — used natively only for read-only checks
  /// (e.g. "is GitHub configured?"). Never used to reconstruct or duplicate
  /// the website's own editing logic — see architecture doc §4.1.
  Future<Map<String, dynamic>> readSiteConfig(PortfolioProject project);

  /// True once `meta.github.owner` and `meta.github.repo` are both non-empty
  /// inside `site-config.json` — i.e. the user has already filled in the
  /// site's own GitHub Settings sheet at least once.
  Future<bool> hasGithubPublishConfigured(PortfolioProject project);

  Future<List<RecentProjectEntry>> listRecentProjects();
  Future<void> removeRecentProject(String rootPath);

  /// Reads `website/CNAME` (GitHub Pages' own custom-domain mechanism —
  /// architecture doc §7.9). Returns null if unset. Nothing inside the
  /// site's HTML/CSS/JS ever reads this file; only GitHub Pages does.
  Future<String?> readCustomDomain(PortfolioProject project);

  /// Writes `website/CNAME`, or deletes it if [domain] is null/blank.
  Future<void> setCustomDomain(PortfolioProject project, String? domain);
}
