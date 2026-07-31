import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/filesystem/asset_repository_impl.dart';
import '../data/filesystem/project_repository_impl.dart';
import '../data/filesystem/snapshot_repository_impl.dart';
import '../data/webview/rendering_host_impl.dart';
import '../domain/entities/portfolio_project.dart';
import '../domain/repositories/asset_repository.dart';
import '../domain/repositories/project_repository.dart';
import '../domain/repositories/snapshot_repository.dart';
import '../domain/usecases/create_project.dart';
import '../domain/usecases/list_recent_projects.dart';
import '../domain/usecases/open_project.dart';
import '../domain/usecases/restore_snapshot.dart';
import '../presentation/assets/assets_controller.dart';
import '../presentation/dashboard/dashboard_controller.dart';
import '../presentation/editor/editor_controller.dart';
import '../presentation/history/history_controller.dart';
import '../presentation/settings/settings_controller.dart';

/// The composition root. This is the only place concrete `data/` classes are
/// ever constructed and handed to `domain/` use-cases or `presentation/`
/// controllers as their abstract interface type — every other file in the
/// app depends on the interfaces in `domain/repositories/`, never on these
/// implementations directly.

final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  return ProjectRepositoryImpl();
});

final assetRepositoryProvider = Provider<AssetRepository>((ref) {
  return AssetRepositoryImpl();
});

final snapshotRepositoryProvider = Provider<SnapshotRepository>((ref) {
  return SnapshotRepositoryImpl();
});

final restoreSnapshotProvider = Provider<RestoreSnapshot>((ref) {
  return RestoreSnapshot(ref.watch(snapshotRepositoryProvider));
});

final openProjectProvider = Provider<OpenProject>((ref) {
  return OpenProject(ref.watch(projectRepositoryProvider));
});

final createProjectProvider = Provider<CreateProject>((ref) {
  return CreateProject(ref.watch(projectRepositoryProvider));
});

final listRecentProjectsProvider = Provider<ListRecentProjects>((ref) {
  return ListRecentProjects(ref.watch(projectRepositoryProvider));
});

final dashboardControllerProvider = StateNotifierProvider<DashboardController, DashboardState>((ref) {
  return DashboardController(
    listRecentProjects: ref.watch(listRecentProjectsProvider),
    openProject: ref.watch(openProjectProvider),
    createProject: ref.watch(createProjectProvider),
    projectRepository: ref.watch(projectRepositoryProvider),
  );
});

/// One EditorController (and one local server + one WebView) per opened
/// project, torn down automatically when the Editor screen is popped
/// (`autoDispose`) — `EditorController.dispose()` stops the local server.
final editorControllerProvider = StateNotifierProvider.autoDispose
    .family<EditorController, EditorState, PortfolioProject>((ref, project) {
  final renderingHost = RenderingHostImpl();
  return EditorController(
    project: project,
    renderingHost: renderingHost,
    projectRepository: ref.watch(projectRepositoryProvider),
    snapshotRepository: ref.watch(snapshotRepositoryProvider),
  );
});

final assetsControllerProvider = StateNotifierProvider.autoDispose
    .family<AssetsController, AssetsState, PortfolioProject>((ref, project) {
  return AssetsController(
    project: project,
    repository: ref.watch(assetRepositoryProvider),
  );
});

final historyControllerProvider = StateNotifierProvider.autoDispose
    .family<HistoryController, HistoryState, PortfolioProject>((ref, project) {
  return HistoryController(
    project: project,
    repository: ref.watch(snapshotRepositoryProvider),
    projectRepository: ref.watch(projectRepositoryProvider),
    restoreSnapshotUseCase: ref.watch(restoreSnapshotProvider),
  );
});

final settingsControllerProvider = StateNotifierProvider.autoDispose
    .family<SettingsController, SettingsState, PortfolioProject>((ref, project) {
  return SettingsController(
    project: project,
    repository: ref.watch(projectRepositoryProvider),
  );
});
