import 'dart:io';

import 'package:path/path.dart' as p;

import '../../domain/entities/portfolio_project.dart';
import '../../domain/entities/project_asset.dart';
import '../../domain/repositories/asset_repository.dart';

class AssetRepositoryImpl implements AssetRepository {
  Directory _assetsRoot(PortfolioProject project) => Directory(p.join(project.websitePath, 'assets'));

  @override
  Future<List<ProjectAsset>> listAssets(PortfolioProject project) async {
    final assets = <ProjectAsset>[];
    final root = _assetsRoot(project);
    if (!root.existsSync()) return assets;

    for (final kind in AssetKind.values) {
      final dir = Directory(p.join(root.path, kind.folderName));
      if (!dir.existsSync()) continue;

      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        final stat = await entity.stat();
        assets.add(ProjectAsset(
          relativePath: p.join(kind.folderName, p.basename(entity.path)),
          kind: kind,
          sizeBytes: stat.size,
          modifiedAt: stat.modified,
        ));
      }
    }

    assets.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return assets;
  }

  @override
  Future<ProjectAsset> importAsset(
    PortfolioProject project, {
    required String sourceFilePath,
    required AssetKind kind,
  }) async {
    final sourceFile = File(sourceFilePath);
    if (!sourceFile.existsSync()) {
      throw StateError('Selected file no longer exists: $sourceFilePath');
    }

    final kindDir = Directory(p.join(_assetsRoot(project).path, kind.folderName));
    await kindDir.create(recursive: true);

    final destFile = _dedupedDestination(kindDir, p.basename(sourceFilePath));
    await sourceFile.copy(destFile.path);
    final stat = await destFile.stat();

    return ProjectAsset(
      relativePath: p.join(kind.folderName, p.basename(destFile.path)),
      kind: kind,
      sizeBytes: stat.size,
      modifiedAt: stat.modified,
    );
  }

  @override
  Future<void> deleteAsset(PortfolioProject project, ProjectAsset asset) async {
    final file = File(p.join(_assetsRoot(project).path, asset.relativePath));
    if (file.existsSync()) await file.delete();
  }

  /// `photo.jpg` -> `photo-2.jpg` -> `photo-3.jpg` on collision, mirroring
  /// the collision-suffix style the site's own `slugId()` uses for item
  /// `_id`s (a naming *convention* match, not a claim that this is the same
  /// algorithm — folder-name de-duplication and content-item `_id`
  /// generation are different concerns; see architecture doc §6.3).
  File _dedupedDestination(Directory dir, String fileName) {
    var candidate = File(p.join(dir.path, fileName));
    if (!candidate.existsSync()) return candidate;

    final ext = p.extension(fileName);
    final stem = p.basenameWithoutExtension(fileName);
    var counter = 2;
    while (candidate.existsSync()) {
      candidate = File(p.join(dir.path, '$stem-$counter$ext'));
      counter++;
    }
    return candidate;
  }
}
