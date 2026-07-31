import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_static/shelf_static.dart';

/// Serves one project's `website/` folder on `127.0.0.1` (architecture doc
/// §4.2, §7.2). This — not a build step — is the entire mechanism that lets
/// the site boot at all: its JS is loaded as native ES modules
/// (`<script type="module">`), which browsers/WebViews refuse to run over
/// `file://`. It's the same reason the site's own README tells people to run
/// `python3 -m http.server` locally; this class is that, embedded.
///
/// Binds to loopback only (`127.0.0.1`), on an OS-assigned free port (port
/// `0`), so it never needs configuration and never listens beyond the
/// device it's running on.
class LocalSiteServer {
  HttpServer? _server;

  bool get isRunning => _server != null;
  int? get port => _server?.port;

  Future<Uri> start(Directory websiteRoot) async {
    await stop();

    if (!websiteRoot.existsSync()) {
      throw StateError('Website folder not found at ${websiteRoot.path}');
    }

    final staticHandler = createStaticHandler(
      websiteRoot.path,
      defaultDocument: 'index.html',
      serveFilesOutsidePath: false,
    );

    final pipeline = const Pipeline().addMiddleware(_noStoreHeaders()).addHandler(staticHandler);

    _server = await shelf_io.serve(pipeline, InternetAddress.loopbackIPv4, 0);
    return Uri.parse('http://127.0.0.1:${_server!.port}/index.html');
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  /// Belt-and-suspenders only. `site-config.json` already defeats caching on
  /// its own — `state.js`'s `loadConfig()` fetches it as
  /// `./site-config.json?v=<timestamp>` — so this isn't strictly required
  /// for "native write → reload() → fresh content" to work. It just guards
  /// against any WebView-engine quirks around query-string cache-busting.
  Middleware _noStoreHeaders() {
    return (Handler innerHandler) {
      return (Request request) async {
        final response = await innerHandler(request);
        return response.change(headers: {'cache-control': 'no-store'});
      };
    };
  }
}
