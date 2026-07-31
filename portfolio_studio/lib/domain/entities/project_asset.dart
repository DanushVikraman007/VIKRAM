import 'package:path/path.dart' as p;

/// The five buckets from the original brief's "Assets" feature list. Folder
/// names double as the on-disk subfolder under `website/assets/`.
enum AssetKind { images, videos, pdfs, icons, papers }

extension AssetKindFolder on AssetKind {
  String get folderName => switch (this) {
        AssetKind.images => 'images',
        AssetKind.videos => 'videos',
        AssetKind.pdfs => 'pdfs',
        AssetKind.icons => 'icons',
        AssetKind.papers => 'papers',
      };
}

/// A file already imported into `website/assets/<kind>/…`. This entity is a
/// thin wrapper over a real file — there's no separate manifest/database to
/// keep in sync (architecture doc §7.6, §5.2): the file living inside
/// `website/` *is* the record, because it has to live there anyway for the
/// site to ever reference it once rendering support (§8.1) lands.
class ProjectAsset {
  /// Relative to `website/assets/`, e.g. `"images/hero-photo.jpg"`.
  final String relativePath;
  final AssetKind kind;
  final int sizeBytes;
  final DateTime modifiedAt;

  const ProjectAsset({
    required this.relativePath,
    required this.kind,
    required this.sizeBytes,
    required this.modifiedAt,
  });

  String get fileName => p.basename(relativePath);
}
