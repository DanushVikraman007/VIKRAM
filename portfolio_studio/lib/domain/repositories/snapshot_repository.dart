import '../entities/portfolio_project.dart';
import '../entities/snapshot.dart';

/// Version History, Layer 1 (architecture doc §7.8) — app-level snapshots of
/// `site-config.json`, working identically on all 5 target platforms with no
/// git dependency. `restoreSnapshot` here is deliberately mechanical (just
/// the file copy); the "snapshot the current state first, so restoring is
/// itself undoable" policy lives one layer up, in the `RestoreSnapshot`
/// use-case — that's a business rule, not a storage detail.
abstract class SnapshotRepository {
  Future<List<Snapshot>> listSnapshots(PortfolioProject project);
  Future<Snapshot> createSnapshot(PortfolioProject project, {String label = ''});
  Future<void> restoreSnapshot(PortfolioProject project, Snapshot snapshot);
  Future<Map<String, dynamic>> readSnapshotContent(PortfolioProject project, Snapshot snapshot);
  Future<void> deleteSnapshot(PortfolioProject project, Snapshot snapshot);
}
