import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class CreateProjectResult {
  final String parentDirectory;
  final String displayName;
  const CreateProjectResult({required this.parentDirectory, required this.displayName});
}

/// Collects only what's needed to scaffold a new project: a name and a
/// location. Deliberately no email / author-contact field — see architecture
/// doc §6.4: this is a single-user local tool, and any contact details that
/// belong on the portfolio itself are edited later as ordinary Contact-section
/// content, exactly like every other card, once the project is open.
class CreateProjectDialog extends StatefulWidget {
  const CreateProjectDialog({super.key});

  @override
  State<CreateProjectDialog> createState() => _CreateProjectDialogState();
}

class _CreateProjectDialogState extends State<CreateProjectDialog> {
  final _nameController = TextEditingController(text: 'My Portfolio');
  String? _parentDirectory;
  bool _resolvingDefaultLocation = true;

  @override
  void initState() {
    super.initState();
    _resolveDefaultLocation();
  }

  Future<void> _resolveDefaultLocation() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final defaultDir = Directory(p.join(docs.path, 'PortfolioStudio'));
      await defaultDir.create(recursive: true);
      if (!mounted) return;
      setState(() {
        _parentDirectory = defaultDir.path;
        _resolvingDefaultLocation = false;
      });
    } catch (_) {
      if (mounted) setState(() => _resolvingDefaultLocation = false);
    }
  }

  Future<void> _chooseLocation() async {
    final chosen = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Choose where to create the project',
    );
    if (chosen != null && mounted) setState(() => _parentDirectory = chosen);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = !_resolvingDefaultLocation &&
        _parentDirectory != null &&
        _nameController.text.trim().isNotEmpty;

    return AlertDialog(
      title: const Text('Create Project'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Project name'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _resolvingDefaultLocation
                        ? 'Finding a default location…'
                        : (_parentDirectory ?? 'No location chosen'),
                    style: Theme.of(context).textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: _resolvingDefaultLocation ? null : _chooseLocation,
                  child: const Text('Change'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: canSubmit
              ? () => Navigator.of(context).pop(
                    CreateProjectResult(
                      parentDirectory: _parentDirectory!,
                      displayName: _nameController.text.trim(),
                    ),
                  )
              : null,
          child: const Text('Create'),
        ),
      ],
    );
  }
}
