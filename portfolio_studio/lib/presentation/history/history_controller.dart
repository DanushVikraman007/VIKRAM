import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/portfolio_project.dart';
import '../../domain/entities/snapshot.dart';
import '../../domain/repositories/project_repository.dart';
import '../../domain/repositories/snapshot_repository.dart';
import '../../domain/services/json_diff_engine.dart';
import '../../domain/usecases/restore_snapshot.dart';

class HistoryState {
  final List<Snapshot> snapshots;
  final bool isLoading;
  final String? errorMessage;
  final Snapshot? selectedSnapshot;
  final List<JsonDiffEntry>? selectedDiff;

  const HistoryState({
    this.snapshots = const [],
    this.isLoading = true,
    this.errorMessage,
    this.selectedSnapshot,
    this.selectedDiff,
  });

  HistoryState copyWith({
    List<Snapshot>? snapshots,
    bool? isLoading,
    String? errorMessage,
    Snapshot? selectedSnapshot,
    List<JsonDiffEntry>? selectedDiff,
    bool clearError = false,
    bool clearDiff = false,
  }) {
    return HistoryState(
      snapshots: snapshots ?? this.snapshots,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      selectedSnapshot: clearDiff ? null : (selectedSnapshot ?? this.selectedSnapshot),
      selectedDiff: clearDiff ? null : (selectedDiff ?? this.selectedDiff),
    );
  }
}

class HistoryController extends StateNotifier<HistoryState> {
  final PortfolioProject project;
  final SnapshotRepository repository;
  final ProjectRepository projectRepository;
  final RestoreSnapshot restoreSnapshotUseCase;

  HistoryController({
    required this.project,
    required this.repository,
    required this.projectRepository,
    required this.restoreSnapshotUseCase,
  }) : super(const HistoryState()) {
    refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final snapshots = await repository.listSnapshots(project);
      state = state.copyWith(snapshots: snapshots, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> createSnapshot({String label = 'Manual snapshot'}) async {
    try {
      await repository.createSnapshot(project, label: label);
      await refresh();
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  /// Diffs a past snapshot against the CURRENT on-disk `site-config.json` —
  /// reads through `ProjectRepository.readSiteConfig`, the same accessor
  /// used elsewhere, rather than touching `dart:io` in this controller.
  Future<void> showDiffAgainstCurrent(Snapshot snapshot) async {
    state = state.copyWith(clearError: true);
    try {
      final snapshotContent = await repository.readSnapshotContent(project, snapshot);
      final currentContent = await projectRepository.readSiteConfig(project);
      final diff = JsonDiffEngine.diff(snapshotContent, currentContent);
      state = state.copyWith(selectedSnapshot: snapshot, selectedDiff: diff);
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  Future<void> restore(Snapshot snapshot) async {
    try {
      await restoreSnapshotUseCase(project, snapshot);
      await refresh();
      state = state.copyWith(clearDiff: true);
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  Future<void> delete(Snapshot snapshot) async {
    try {
      await repository.deleteSnapshot(project, snapshot);
      await refresh();
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }
}
