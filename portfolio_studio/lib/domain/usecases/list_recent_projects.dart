import '../entities/recent_project_entry.dart';
import '../repositories/project_repository.dart';

class ListRecentProjects {
  final ProjectRepository repository;
  ListRecentProjects(this.repository);

  Future<List<RecentProjectEntry>> call() => repository.listRecentProjects();
}
