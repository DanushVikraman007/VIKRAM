import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../app/di.dart';
import '../../domain/entities/portfolio_project.dart';
import '../../domain/entities/project_asset.dart';

/// Imported files are organized here immediately, but won't show up on the
/// live site's cards until the site's renderer gains image/video support —
/// architecture doc §8.1, an explicitly opt-in, not-yet-approved change.
/// This screen doesn't pretend that gap doesn't exist.
class AssetsScreen extends ConsumerWidget {
  final PortfolioProject project;
  const AssetsScreen({super.key, required this.project});

  Future<void> _handleImport(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.platform.pickFiles();
    final picked = result?.files.single.path;
    if (picked == null) return;

    if (!context.mounted) return;
    final kind = await showDialog<AssetKind>(
      context: context,
      builder: (_) => _PickKindDialog(initial: _guessKind(picked), fileName: p.basename(picked)),
    );
    if (kind == null) return;

    await ref.read(assetsControllerProvider(project).notifier).import(picked, kind);
  }

  AssetKind _guessKind(String path) {
    final ext = p.extension(path).toLowerCase();
    if (const ['.jpg', '.jpeg', '.png', '.gif', '.webp'].contains(ext)) return AssetKind.images;
    if (const ['.mp4', '.mov', '.webm'].contains(ext)) return AssetKind.videos;
    if (ext == '.pdf') return AssetKind.pdfs;
    if (const ['.ico', '.svg'].contains(ext)) return AssetKind.icons;
    return AssetKind.images;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(assetsControllerProvider(project));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assets'),
        actions: [
          IconButton(
            tooltip: 'Import a file',
            icon: const Icon(Icons.upload_file_outlined),
            onPressed: () => _handleImport(context, ref),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Theme.of(context).colorScheme.secondaryContainer,
            padding: const EdgeInsets.all(12),
            child: Text(
              'Imported files are safely stored inside the project. Showing them on cards '
              'needs one more approved change to the site\'s renderer (architecture doc §8.1) '
              '— not done yet.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          if (state.errorMessage != null)
            Container(
              width: double.infinity,
              color: Theme.of(context).colorScheme.errorContainer,
              padding: const EdgeInsets.all(12),
              child: Text(state.errorMessage!),
            ),
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.assets.isEmpty
                    ? const Center(child: Text('No assets imported yet.'))
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 180,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.85,
                        ),
                        itemCount: state.assets.length,
                        itemBuilder: (context, index) {
                          final asset = state.assets[index];
                          return _AssetTile(
                            asset: asset,
                            onDelete: () => ref.read(assetsControllerProvider(project).notifier).delete(asset),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _AssetTile extends StatelessWidget {
  final ProjectAsset asset;
  final VoidCallback onDelete;
  const _AssetTile({required this.asset, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Icon(_iconFor(asset.kind), size: 40, color: Theme.of(context).colorScheme.primary),
              ),
            ),
            Text(asset.fileName, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
            Text(_formatSize(asset.sizeBytes), style: Theme.of(context).textTheme.labelSmall),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline, size: 18),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(AssetKind kind) => switch (kind) {
        AssetKind.images => Icons.image_outlined,
        AssetKind.videos => Icons.videocam_outlined,
        AssetKind.pdfs => Icons.picture_as_pdf_outlined,
        AssetKind.icons => Icons.emoji_symbols_outlined,
        AssetKind.papers => Icons.article_outlined,
      };

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _PickKindDialog extends StatefulWidget {
  final AssetKind initial;
  final String fileName;
  const _PickKindDialog({required this.initial, required this.fileName});

  @override
  State<_PickKindDialog> createState() => _PickKindDialogState();
}

class _PickKindDialogState extends State<_PickKindDialog> {
  late AssetKind _kind = widget.initial;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Import "${widget.fileName}" as…'),
      content: DropdownButton<AssetKind>(
        value: _kind,
        isExpanded: true,
        items: AssetKind.values.map((k) => DropdownMenuItem(value: k, child: Text(k.folderName))).toList(),
        onChanged: (value) => setState(() => _kind = value ?? _kind),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.of(context).pop(_kind), child: const Text('Import')),
      ],
    );
  }
}
