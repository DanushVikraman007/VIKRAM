/// Abstracts "the thing that shows the live site" so the rest of the app
/// never imports a webview package directly — only
/// `data/webview/rendering_host_impl.dart` does.
///
/// This is the seam described in the architecture doc §4.4: Flutter never
/// renders portfolio pages itself, and this interface is what makes swapping
/// the underlying webview plugin (§14.2 — a genuine open question given how
/// fragmented that ecosystem currently is across desktop platforms) a
/// contained, one-file change instead of a rewrite.
abstract class RenderingHost {
  Future<void> loadUrl(Uri url);

  /// The entire mechanism behind "no rebuilds, no regeneration — the website
  /// simply reloads the modified JSON" (architecture doc §4.2). Call this
  /// after any native write to `site-config.json`.
  Future<void> reload();

  /// Runs arbitrary JS in the loaded page. Used only to click buttons the
  /// site already has (`[data-publish]`, `[data-console]`, …) — never to
  /// inject new behavior into the site. See `SitePublishBridge`.
  Future<void> evaluateJavascript(String script);
}
