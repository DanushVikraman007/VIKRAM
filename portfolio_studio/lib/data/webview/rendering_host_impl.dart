import 'package:webview_flutter/webview_flutter.dart';

import '../../domain/repositories/rendering_host.dart';

/// The ONLY file in this codebase that imports a webview package directly
/// (architecture doc §4.4). Written against `webview_flutter`'s official,
/// stable API surface — the same API surface regardless of which platform
/// package supplies the actual engine underneath (`webview_flutter_android`,
/// `webview_flutter_wkwebview` for iOS/macOS, or the `webview_all_windows` /
/// `webview_all_linux` federated packages that add Windows/Linux support).
/// See the project README for the exact `flutter pub add` commands, and
/// architecture doc §14.2 for why the Windows/Linux package choice is a
/// Phase 0 spike item rather than something settled by this file.
class RenderingHostImpl implements RenderingHost {
  late final WebViewController controller;

  RenderingHostImpl() {
    controller = WebViewController()..setJavaScriptMode(JavaScriptMode.unrestricted);
  }

  @override
  Future<void> loadUrl(Uri url) => controller.loadRequest(url);

  @override
  Future<void> reload() => controller.reload();

  @override
  Future<void> evaluateJavascript(String script) => controller.runJavaScript(script);
}
