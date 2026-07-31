import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../domain/entities/portfolio_project.dart';
import '../../domain/entities/snapshot.dart';
import '../../domain/repositories/snapshot_repository.dart';

class SnapshotRepositoryImpl implements SnapshotRepository {
  @override
  Future<List<Snapshot>> listSnapshots(PortfolioProject project) async {
    final indexFile = File(p.join(project.snapshotsDirPath, 'index.json'));
    if (!indexFile.existsSync()) return [];

    final raw = jsonDecode(await indexFile.readAsString()) as List<dynamic>;
    final snapshots = raw.map((e) => Snapshot.fromIndexJson(e as Map<String, dynamic>)).toList();
    snapshots.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return snapshots;
  }

  @override
  Future<Snapshot> createSnapshot(PortfolioProject project, {String label = ''}) async {
    final siteConfig = File(project.siteConfigPath);
    if (!siteConfig.existsSync()) {
      throw StateError('site-config.json not found — nothing to snapshot.');
    }

    final now = DateTime.now().toUtc();
    final id = _timestampId(now);
    final snapshotFile = File(p.join(project.snapshotsDirPath, '$id.json'));
    await snapshotFile.parent.create(recursive: true);
    await siteConfig.copy(snapshotFile.path);

    final snapshot = Snapshot(id: id, createdAt: now, label: label);
    final existing = await listSnapshots(project);
    await _writeIndex(project, [snapshot, ...existing]);
    return snapshot;
  }

  @override
  Future<void> restoreSnapshot(PortfolioProject project, Snapshot snapshot) async {
    final snapshotFile = File(p.join(project.snapshotsDirPath, '${snapshot.id}.json'));
    if (!snapshotFile.existsSync()) {
      throw StateError('Snapshot ${snapshot.id} not found on disk.');
    }
    await snapshotFile.copy(project.siteConfigPath);
  }

  @override
  Future<Map<String, dynamic>> readSnapshotContent(PortfolioProject project, Snapshot snapshot) async {
    final snapshotFile = File(p.join(project.snapshotsDirPath, '${snapshot.id}.json'));
    if (!snapshotFile.existsSync()) {
      throw StateError('Snapshot ${snapshot.id} not found on disk.');
    }
    return jsonDecode(await snapshotFile.readAsString()) as Map<String, dynamic>;
  }

  @override
  Future<void> deleteSnapshot(PortfolioProject project, Snapshot snapshot) async {
    final snapshotFile = File(p.join(project.snapshotsDirPath, '${snapshot.id}.json'));
    if (snapshotFile.existsSync()) await snapshotFile.delete();

    final existing = await listSnapshots(project);
    existing.removeWhere((s) => s.id == snapshot.id);
    await _writeIndex(project, existing);
  }

  Future<void> _writeIndex(PortfolioProject project, List<Snapshot> snapshots) async {
    final indexFile = File(p.join(project.snapshotsDirPath, 'index.json'));
    await indexFile.parent.create(recursive: true);
    const encoder = JsonEncoder.withIndent('  ');
    await indexFile.writeAsString(encoder.convert(snapshots.map((s) => s.toIndexJson()).toList()));
  }

  /// e.g. `2026-07-22T14-03-00` — colon-free so it's a valid filename on
  /// Windows, where `:` is reserved.
  String _timestampId(DateTime utc) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${utc.year}-${two(utc.month)}-${two(utc.day)}'
        'T${two(utc.hour)}-${two(utc.minute)}-${two(utc.second)}';
  }
}
