import '../entities/portfolio_project.dart';
import '../entities/project_asset.dart';

/// Assets live inside `website/assets/<kind>/` — this interface is a
/// browsing/organizing layer over those real files, not a separate library
/// that could drift out of sync with them (architecture doc §7.6, §5.2).
abstract class AssetRepository {
  Future<List<ProjectAsset>> listAssets(PortfolioProject project);

  /// Copies [sourceFilePath] into `website/assets/<kind>/`, de-duplicating
  /// the filename on collision.
  Future<ProjectAsset> importAsset(
    PortfolioProject project, {
    required String sourceFilePath,
    required AssetKind kind,
  });

  Future<void> deleteAsset(PortfolioProject project, ProjectAsset asset);
}
