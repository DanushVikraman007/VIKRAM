import '../entities/portfolio_project.dart';
import '../repositories/project_repository.dart';

class ProjectFolderInvalid implements Exception {
  final String rootPath;
  ProjectFolderInvalid(this.rootPath);

  @override
  String toString() =>
      'That folder doesn\'t look like a Portfolio Studio project — no '
      'website/index.html and site-config.json found under "$rootPath".';
}

/// Validate → record as opened → load. Kept as its own use-case (rather than
/// inlined in a controller) because "what counts as a valid project" is a
/// business rule, not a UI concern — see architecture doc §9 for the
/// acceptance test this mirrors.
class OpenProject {
  final ProjectRepository repository;
  OpenProject(this.repository);

  Future<PortfolioProject> call(String rootPath) async {
    final valid = await repository.looksLikeProjectFolder(rootPath);
    if (!valid) throw ProjectFolderInvalid(rootPath);
    await repository.touchLastOpened(rootPath);
    return repository.loadProject(rootPath);
  }
}
