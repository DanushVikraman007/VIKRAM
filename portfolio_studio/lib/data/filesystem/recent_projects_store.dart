import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/entities/recent_project_entry.dart';

/// App-level (not per-project) tracking of recently-opened projects, backing
/// the Dashboard's "Recent Projects" list (architecture doc §7.1). Lives in
/// the OS's application-support directory — nothing here is inside any
/// individual project folder, and `website/` never reads it.
class RecentProjectsStore {
  static const _maxEntries = 12;
  static const _fileName = 'recent_projects.json';

  Future<File> _indexFile() async {
    final dir = await getApplicationSupportDirectory();
    final file = File(p.join(dir.path, 'portfolio_studio', _fileName));
    await file.parent.create(recursive: true);
    return file;
  }

  Future<List<RecentProjectEntry>> load() async {
    final file = await _indexFile();
    if (!file.existsSync()) return [];

    final raw = jsonDecode(await file.readAsString()) as List<dynamic>;
    final entries = raw
        .map((e) => RecentProjectEntry.fromJson(e as Map<String, dynamic>))
        // A project folder can be moved or deleted outside the app — drop
        // stale entries quietly rather than showing a broken link.
        .where((e) => Directory(p.join(e.rootPath, 'website')).existsSync())
        .toList();

    entries.sort((a, b) => b.lastOpenedAt.compareTo(a.lastOpenedAt));
    return entries;
  }

  Future<void> recordOpened({required String rootPath, required String displayName}) async {
    final entries = await load();
    entries.removeWhere((e) => e.rootPath == rootPath);
    entries.insert(
      0,
      RecentProjectEntry(rootPath: rootPath, displayName: displayName, lastOpenedAt: DateTime.now()),
    );
    await _write(entries.take(_maxEntries).toList());
  }

  Future<void> remove(String rootPath) async {
    final entries = await load();
    entries.removeWhere((e) => e.rootPath == rootPath);
    await _write(entries);
  }

  Future<void> _write(List<RecentProjectEntry> entries) async {
    final file = await _indexFile();
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(entries.map((e) => e.toJson()).toList()));
  }
}
