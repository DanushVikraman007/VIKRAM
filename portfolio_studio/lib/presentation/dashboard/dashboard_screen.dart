import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/di.dart';
import '../../domain/entities/portfolio_project.dart';
import '../editor/editor_screen.dart';
import 'dashboard_controller.dart';
import 'widgets/create_project_dialog.dart';
import 'widgets/recent_project_tile.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _handleOpen(BuildContext context, WidgetRef ref) async {
    final chosen = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Open a Portfolio Studio project',
    );
    if (chosen == null) return;
    final project = await ref.read(dashboardControllerProvider.notifier).openProjectAt(chosen);
    if (project != null && context.mounted) _goToEditor(context, project);
  }

  Future<void> _handleCreate(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<CreateProjectResult>(
      context: context,
      builder: (_) => const CreateProjectDialog(),
    );
    if (result == null) return;
    final project = await ref.read(dashboardControllerProvider.notifier).createProjectAt(
          parentDirectory: result.parentDirectory,
          displayName: result.displayName,
        );
    if (project != null && context.mounted) _goToEditor(context, project);
  }

  void _goToEditor(BuildContext context, PortfolioProject project) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => EditorScreen(project: project)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Portfolio Studio')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Your portfolio, edited locally.', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  'The website itself does the editing — this is just the shell around it.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _handleOpen(context, ref),
                        icon: const Icon(Icons.folder_open_outlined),
                        label: const Text('Open Project'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _handleCreate(context, ref),
                        icon: const Icon(Icons.add),
                        label: const Text('Create Project'),
                      ),
                    ),
                  ],
                ),
                if (state.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      state.errorMessage!,
                      style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                Row(
                  children: [
                    Text('Recent Projects', style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    if (state.isLoading)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
                const Divider(),
                if (!state.isLoading && state.recentProjects.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('Nothing yet — open or create a project to get started.'),
                  ),
                ...state.recentProjects.map(
                  (entry) => RecentProjectTile(
                    entry: entry,
                    onOpen: () async {
                      final project =
                          await ref.read(dashboardControllerProvider.notifier).openProjectAt(entry.rootPath);
                      if (project != null && context.mounted) _goToEditor(context, project);
                    },
                    onRemove: () => ref.read(dashboardControllerProvider.notifier).removeRecent(entry.rootPath),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
