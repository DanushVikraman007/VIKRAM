import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local_server/local_site_server.dart';
import '../../data/publish_targets/site_publish_bridge.dart';
import '../../data/webview/rendering_host_impl.dart';
import '../../domain/entities/portfolio_project.dart';
import '../../domain/repositories/project_repository.dart';
import '../../domain/repositories/snapshot_repository.dart';

class GithubNotConfigured implements Exception {
  @override
  String toString() =>
      'GitHub publishing isn\'t set up for this project yet. Open the ⌘ '
      'Console inside the editor and fill in your repository details first '
      '— exactly the same one-time step described in the site\'s own README.';
}

class EditorState {
  final bool isServerRunning;
  final Uri? servedUrl;
  final String statusMessage;
  final bool isBusy;
  final String? errorMessage;

  const EditorState({
    this.isServerRunning = false,
    this.servedUrl,
    this.statusMessage = 'Starting local preview server…',
    this.isBusy = true,
    this.errorMessage,
  });

  EditorState copyWith({
    bool? isServerRunning,
    Uri? servedUrl,
    String? statusMessage,
    bool? isBusy,
    String? errorMessage,
    bool clearError = false,
  }) {
    return EditorState(
      isServerRunning: isServerRunning ?? this.isServerRunning,
      servedUrl: servedUrl ?? this.servedUrl,
      statusMessage: statusMessage ?? this.statusMessage,
      isBusy: isBusy ?? this.isBusy,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Owns exactly one project's local server + WebView for the lifetime of the
/// Editor screen. This is the class that implements "no rebuilds, no
/// regeneration — the website simply reloads the modified JSON"
/// (architecture doc §4.2, §7.2): every native write to `site-config.json`
/// anywhere in the app should be followed by a call to [reloadPreview].
class EditorController extends StateNotifier<EditorState> {
  final PortfolioProject project;
  final RenderingHostImpl renderingHost;
  final ProjectRepository projectRepository;
  final SnapshotRepository snapshotRepository;
  final LocalSiteServer _server;
  final SitePublishBridge _bridge;

  EditorController({
    required this.project,
    required this.renderingHost,
    required this.projectRepository,
    required this.snapshotRepository,
    LocalSiteServer? server,
  })  : _server = server ?? LocalSiteServer(),
        _bridge = SitePublishBridge(renderingHost),
        super(const EditorState()) {
    _start();
  }

  Future<void> _start() async {
    try {
      final url = await _server.start(Directory(project.websitePath));
      await renderingHost.loadUrl(url);
      state = state.copyWith(
        isServerRunning: true,
        servedUrl: url,
        statusMessage: 'Serving ${project.displayName} locally',
        isBusy: false,
      );
    } catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: 'Could not start the local preview server: $e');
    }
  }

  Future<void> reloadPreview() async {
    state = state.copyWith(statusMessage: 'Reloading…');
    await renderingHost.reload();
    state = state.copyWith(statusMessage: 'Reloaded');
  }

  /// The business logic here: don't fire a publish attempt that's certain to
  /// fail with a confusing error inside the WebView — check GitHub is
  /// configured first, and fail with a clear native message if not. Also
  /// takes a Version History snapshot immediately before publishing
  /// (architecture doc §7.8) — best-effort, wrapped so a snapshot failure
  /// never blocks the publish itself. The actual publish still runs
  /// entirely through the site's own, already-working flow (§7.7).
  Future<void> publish() async {
    state = state.copyWith(statusMessage: 'Checking GitHub configuration…', clearError: true);
    final configured = await projectRepository.hasGithubPublishConfigured(project);
    if (!configured) {
      state = state.copyWith(errorMessage: GithubNotConfigured().toString());
      return;
    }

    try {
      await snapshotRepository.createSnapshot(project, label: 'Before publish');
    } catch (_) {
      // Best-effort — a snapshotting hiccup shouldn't stop the user from publishing.
    }

    state = state.copyWith(statusMessage: 'Publishing…');
    await _bridge.triggerPublish();
    state = state.copyWith(statusMessage: 'Publish requested — watch the status message inside the editor.');
  }

  Future<void> exportJson() => _bridge.triggerExport();
  Future<void> openConsole() => _bridge.openConsole();
  Future<void> toggleEditMode() => _bridge.toggleEditMode();

  @override
  void dispose() {
    _server.stop();
    super.dispose();
  }
}
