import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/portfolio_project.dart';
import '../../domain/entities/recent_project_entry.dart';
import '../../domain/repositories/project_repository.dart';
import '../../domain/usecases/create_project.dart';
import '../../domain/usecases/list_recent_projects.dart';
import '../../domain/usecases/open_project.dart';

class DashboardState {
  final List<RecentProjectEntry> recentProjects;
  final bool isLoading;
  final String? errorMessage;

  const DashboardState({
    this.recentProjects = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  DashboardState copyWith({
    List<RecentProjectEntry>? recentProjects,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DashboardState(
      recentProjects: recentProjects ?? this.recentProjects,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class DashboardController extends StateNotifier<DashboardState> {
  final ListRecentProjects _listRecentProjects;
  final OpenProject _openProject;
  final CreateProject _createProject;
  final ProjectRepository _projectRepository;

  DashboardController({
    required ListRecentProjects listRecentProjects,
    required OpenProject openProject,
    required CreateProject createProject,
    required ProjectRepository projectRepository,
  })  : _listRecentProjects = listRecentProjects,
        _openProject = openProject,
        _createProject = createProject,
        _projectRepository = projectRepository,
        super(const DashboardState()) {
    refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final recents = await _listRecentProjects();
      state = state.copyWith(recentProjects: recents, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<PortfolioProject?> openProjectAt(String rootPath) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final project = await _openProject(rootPath);
      await refresh();
      return project;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return null;
    }
  }

  Future<PortfolioProject?> createProjectAt({
    required String parentDirectory,
    required String displayName,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final project = await _createProject(parentDirectory: parentDirectory, displayName: displayName);
      await refresh();
      return project;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return null;
    }
  }

  Future<void> removeRecent(String rootPath) async {
    await _projectRepository.removeRecentProject(rootPath);
    await refresh();
  }
}
