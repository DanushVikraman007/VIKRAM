import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/di.dart';
import '../../domain/entities/portfolio_project.dart';
import '../../domain/entities/snapshot.dart';
import 'widgets/diff_view.dart';

class HistoryScreen extends ConsumerWidget {
  final PortfolioProject project;
  const HistoryScreen({super.key, required this.project});

  Future<void> _handleRestore(BuildContext context, WidgetRef ref, Snapshot snapshot) async {
    await ref.read(historyControllerProvider(project).notifier).restore(snapshot);
    // The Editor screen (if still on the navigation stack beneath this one)
    // owns the live WebView — tell it to pick up the restored file. Riverpod
    // resolves this to the SAME running EditorController because
    // PortfolioProject's equality is keyed on rootPath (see that class).
    if (context.mounted) {
      await ref.read(editorControllerProvider(project).notifier).reloadPreview();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(historyControllerProvider(project));
    final controller = ref.read(historyControllerProvider(project).notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Version History'),
        actions: [
          IconButton(
            tooltip: 'Create a snapshot now',
            icon: const Icon(Icons.add_a_photo_outlined),
            onPressed: () => controller.createSnapshot(),
          ),
        ],
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 320,
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.snapshots.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'No snapshots yet. One is taken automatically before every publish, '
                          'or make one manually above.',
                        ),
                      )
                    : ListView.builder(
                        itemCount: state.snapshots.length,
                        itemBuilder: (context, index) {
                          final snapshot = state.snapshots[index];
                          final selected = state.selectedSnapshot?.id == snapshot.id;
                          return ListTile(
                            selected: selected,
                            title: Text(snapshot.label.isEmpty ? snapshot.id : snapshot.label),
                            subtitle: Text(snapshot.createdAt.toLocal().toString()),
                            onTap: () => controller.showDiffAgainstCurrent(snapshot),
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'restore') {
                                  _handleRestore(context, ref, snapshot);
                                } else if (value == 'delete') {
                                  controller.delete(snapshot);
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(value: 'restore', child: Text('Restore')),
                                PopupMenuItem(value: 'delete', child: Text('Delete')),
                              ],
                            ),
                          );
                        },
                      ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: state.errorMessage != null
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(state.errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  )
                : state.selectedDiff == null
                    ? const Center(child: Text('Select a snapshot to compare it against the current version.'))
                    : DiffView(entries: state.selectedDiff!),
          ),
        ],
      ),
    );
  }
}
