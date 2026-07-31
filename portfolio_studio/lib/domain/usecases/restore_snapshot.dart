import '../entities/portfolio_project.dart';
import '../entities/snapshot.dart';
import '../repositories/snapshot_repository.dart';

/// Restoring is itself made undoable: the current state is snapshotted
/// first, then the chosen snapshot is copied over `site-config.json`
/// (architecture doc §7.8, Layer 1). This two-step orchestration is a real
/// business rule, which is why it's a use-case rather than being folded into
/// `SnapshotRepositoryImpl.restoreSnapshot`, which stays mechanical.
class RestoreSnapshot {
  final SnapshotRepository repository;
  RestoreSnapshot(this.repository);

  Future<void> call(PortfolioProject project, Snapshot snapshot) async {
    final safetyLabel = 'Before restoring "${snapshot.label.isEmpty ? snapshot.id : snapshot.label}"';
    await repository.createSnapshot(project, label: safetyLabel);
    await repository.restoreSnapshot(project, snapshot);
  }
}
