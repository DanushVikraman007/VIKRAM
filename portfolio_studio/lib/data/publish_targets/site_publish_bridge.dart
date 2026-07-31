import '../../domain/repositories/rendering_host.dart';

/// Native "Publish / Export / Console / Edit mode" convenience buttons don't
/// reimplement the site's logic — they simulate a click on buttons the site
/// already has and that already work (architecture doc §7.3, §7.7, §14.3).
/// Selectors verified directly against the analyzed repo:
///   - index.html:99  `<button class="btn primary" data-publish>Publish</button>`
///   - index.html:98  `<button class="btn quiet" data-export>Export</button>`
///   - index.html:97  `<button class="btn quiet" data-console>Console</button>`
///   - index.html:42  `<button class="icon-btn" data-edit-toggle>...</button>`
/// and wired in main.js's delegated click handler, so a programmatic
/// `.click()` on any of them fires exactly the same code path a real click
/// would — including `admin.js`'s GitHub Contents API publish flow. This
/// requires zero changes to any file inside `website/`.
class SitePublishBridge {
  final RenderingHost renderingHost;
  SitePublishBridge(this.renderingHost);

  Future<void> triggerPublish() => _click('[data-publish]');
  Future<void> triggerExport() => _click('[data-export]');
  Future<void> openConsole() => _click('[data-console]');
  Future<void> toggleEditMode() => _click('[data-edit-toggle]');

  Future<void> _click(String selector) {
    return renderingHost.evaluateJavascript("document.querySelector('$selector')?.click();");
  }
}
