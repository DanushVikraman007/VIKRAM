import '../entities/portfolio_project.dart';
import '../repositories/project_repository.dart';

/// Scaffolds a new project and immediately counts it as "opened" so it shows
/// up in Recent Projects right away.
///
/// [displayName] and [parentDirectory] are the only inputs. There is
/// deliberately no email / author-contact field here — see architecture doc
/// §6.4: this is a single-user local tool with no accounts, and any contact
/// details that belong on the portfolio itself are edited later as ordinary
/// Contact-section content, exactly like every other card, once the project
/// is open.
class CreateProject {
  final ProjectRepository repository;
  CreateProject(this.repository);

  Future<PortfolioProject> call({
    required String parentDirectory,
    required String displayName,
  }) async {
    final project = await repository.createProject(
      parentDirectory: parentDirectory,
      displayName: displayName,
    );
    await repository.touchLastOpened(project.rootPath);
    return project;
  }
}
