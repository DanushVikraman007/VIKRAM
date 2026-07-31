import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../app/di.dart';
import '../../domain/entities/portfolio_project.dart';
import '../assets/assets_screen.dart';
import '../history/history_screen.dart';
import '../settings/settings_screen.dart';
import 'editor_controller.dart';

/// Architecture doc §4.1 / §7.3: this screen doesn't have its own section
/// editor, theme picker, or résumé builder — it hosts the actual website,
/// running its actual (already fully-built) edit mode, admin console, theme
/// studio, and résumé mode. The toolbar buttons here are convenience
/// triggers for buttons the site already has, not reimplementations of them.
class EditorScreen extends ConsumerWidget {
  final PortfolioProject project;
  const EditorScreen({super.key, required this.project});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = editorControllerProvider(project);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(project.displayName),
        actions: [
          IconButton(
            tooltip: 'Toggle edit mode (on the site itself)',
            icon: const Icon(Icons.edit_outlined),
            onPressed: state.isServerRunning ? controller.toggleEditMode : null,
          ),
          IconButton(
            tooltip: 'Open admin console (on the site itself)',
            icon: const Icon(Icons.dashboard_customize_outlined),
            onPressed: state.isServerRunning ? controller.openConsole : null,
          ),
          IconButton(
            tooltip: 'Reload preview',
            icon: const Icon(Icons.refresh),
            onPressed: state.isServerRunning ? controller.reloadPreview : null,
          ),
          IconButton(
            tooltip: 'Export site-config.json',
            icon: const Icon(Icons.file_download_outlined),
            onPressed: state.isServerRunning ? controller.exportJson : null,
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (value) {
              switch (value) {
                case 'assets':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => AssetsScreen(project: project)));
                  break;
                case 'history':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => HistoryScreen(project: project)));
                  break;
                case 'settings':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => SettingsScreen(project: project)));
                  break;
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'assets', child: Text('Assets')),
              PopupMenuItem(value: 'history', child: Text('Version History')),
              PopupMenuItem(value: 'settings', child: Text('Settings')),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: FilledButton.icon(
              onPressed: state.isServerRunning ? controller.publish : null,
              icon: const Icon(Icons.cloud_upload_outlined, size: 18),
              label: const Text('Publish'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: state.servedUrl == null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 12),
                        Text(state.statusMessage),
                      ],
                    ),
                  )
                : WebViewWidget(controller: controller.renderingHost.controller),
          ),
          _StatusBar(state: state),
        ],
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  final EditorState state;
  const _StatusBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final hasError = state.errorMessage != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: hasError
          ? Theme.of(context).colorScheme.errorContainer
          : Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          Icon(
            hasError ? Icons.error_outline : Icons.check_circle_outline,
            size: 14,
            color: hasError
                ? Theme.of(context).colorScheme.onErrorContainer
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              hasError ? state.errorMessage! : state.statusMessage,
              style: Theme.of(context).textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (state.servedUrl != null)
            Text(
              state.servedUrl.toString(),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
            ),
        ],
      ),
    );
  }
}
