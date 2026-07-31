import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;

import '../../core/constants.dart';
import '../../domain/entities/portfolio_project.dart';
import '../../domain/entities/recent_project_entry.dart';
import '../../domain/repositories/project_repository.dart';
import 'recent_projects_store.dart';

class ProjectRepositoryImpl implements ProjectRepository {
  final RecentProjectsStore _recents;

  ProjectRepositoryImpl({RecentProjectsStore? recentProjectsStore})
      : _recents = recentProjectsStore ?? RecentProjectsStore();

  /// The reference site bundled with the app (see pubspec.yaml's `assets:`
  /// section) — the actual `danushvikraman--main` portfolio, used verbatim
  /// as the starting point for every new project, exactly as analyzed in the
  /// architecture doc §2.1. Every path here is relative, matching the
  /// original repo exactly, so nothing needs rewriting once copied.
  static const List<String> _referenceWebsiteFiles = [
    'index.html',
    'site-config.json',
    'css/tokens.css',
    'css/base.css',
    'css/components.css',
    'css/admin.css',
    'js/main.js',
    'js/state.js',
    'js/render.js',
    'js/theme.js',
    'js/atom.js',
    'js/particles.js',
    'js/admin.js',
    'js/github.js',
    'js/resume.js',
    'js/resume-latex.js',
    'resume/resume-template.tex',
  ];

  @override
  Future<bool> looksLikeProjectFolder(String rootPath) async {
    final siteConfig = File(p.join(rootPath, ProjectLayout.websiteDirName, ProjectLayout.siteConfigFileName));
    final indexHtml = File(p.join(rootPath, ProjectLayout.websiteDirName, ProjectLayout.indexHtmlFileName));
    return siteConfig.existsSync() && indexHtml.existsSync();
  }

  @override
  Future<PortfolioProject> loadProject(String rootPath) async {
    final metaFile = File(p.join(rootPath, ProjectLayout.studioMetaDirName, ProjectLayout.metaFileName));
    Map<String, dynamic> meta;

    if (metaFile.existsSync()) {
      meta = jsonDecode(await metaFile.readAsString()) as Map<String, dynamic>;
    } else {
      // A project folder without our metadata yet is most likely a website
      // folder that existed before Portfolio Studio touched it (architecture
      // doc §9, migration step 3) — backfill rather than fail.
      meta = {
        'displayName': p.basename(rootPath),
        'createdAt': DateTime.now().toIso8601String(),
        'lastOpenedAt': DateTime.now().toIso8601String(),
        'activeResumeTemplateId': null,
      };
      await _writeMeta(rootPath, meta);
    }

    return PortfolioProject.fromMetaJson(rootPath, meta);
  }

  @override
  Future<void> touchLastOpened(String rootPath) async {
    final project = await loadProject(rootPath);
    final updated = project.copyWith(lastOpenedAt: DateTime.now());
    await _writeMeta(rootPath, updated.toMetaJson());
    await _recents.recordOpened(rootPath: rootPath, displayName: updated.displayName);
  }

  @override
  Future<PortfolioProject> createProject({
    required String parentDirectory,
    required String displayName,
  }) async {
    final folderName = _slugifyFolderName(displayName);
    final rootPath = p.join(parentDirectory, folderName);

    if (Directory(rootPath).existsSync()) {
      throw StateError('A folder named "$folderName" already exists in $parentDirectory.');
    }

    final websiteDir = Directory(p.join(rootPath, ProjectLayout.websiteDirName));
    await websiteDir.create(recursive: true);
    await Directory(p.join(rootPath, ProjectLayout.studioMetaDirName, ProjectLayout.snapshotsDirName))
        .create(recursive: true);
    await Directory(p.join(rootPath, ProjectLayout.studioMetaDirName, ProjectLayout.resumeTemplatesDirName))
        .create(recursive: true);

    await _copyBundledReferenceWebsite(into: websiteDir);

    final meta = {
      'displayName': displayName,
      'createdAt': DateTime.now().toIso8601String(),
      'lastOpenedAt': DateTime.now().toIso8601String(),
      'activeResumeTemplateId': null,
    };
    await _writeMeta(rootPath, meta);

    return PortfolioProject.fromMetaJson(rootPath, meta);
  }

  @override
  Future<Map<String, dynamic>> readSiteConfig(PortfolioProject project) async {
    final file = File(project.siteConfigPath);
    if (!file.existsSync()) {
      throw StateError('site-config.json not found at ${project.siteConfigPath}');
    }
    return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
  }

  @override
  Future<bool> hasGithubPublishConfigured(PortfolioProject project) async {
    try {
      final config = await readSiteConfig(project);
      final github = ((config['meta'] as Map?)?['github']) as Map?;
      final owner = (github?['owner'] as String?)?.trim() ?? '';
      final repo = (github?['repo'] as String?)?.trim() ?? '';
      return owner.isNotEmpty && repo.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<RecentProjectEntry>> listRecentProjects() => _recents.load();

  @override
  Future<void> removeRecentProject(String rootPath) => _recents.remove(rootPath);

  @override
  Future<String?> readCustomDomain(PortfolioProject project) async {
    final file = File(p.join(project.websitePath, 'CNAME'));
    if (!file.existsSync()) return null;
    final content = (await file.readAsString()).trim();
    return content.isEmpty ? null : content;
  }

  @override
  Future<void> setCustomDomain(PortfolioProject project, String? domain) async {
    final file = File(p.join(project.websitePath, 'CNAME'));
    final trimmed = domain?.trim() ?? '';
    if (trimmed.isEmpty) {
      if (file.existsSync()) await file.delete();
    } else {
      await file.writeAsString('$trimmed\n');
    }
  }

  Future<void> _writeMeta(String rootPath, Map<String, dynamic> meta) async {
    final metaFile = File(p.join(rootPath, ProjectLayout.studioMetaDirName, ProjectLayout.metaFileName));
    await metaFile.parent.create(recursive: true);
    const encoder = JsonEncoder.withIndent('  ');
    await metaFile.writeAsString(encoder.convert(meta));
  }

  Future<void> _copyBundledReferenceWebsite({required Directory into}) async {
    for (final relativePath in _referenceWebsiteFiles) {
      final data = await rootBundle.load('assets/reference_website/$relativePath');
      final segments = relativePath.split('/');
      final outFile = File(p.joinAll([into.path, ...segments]));
      await outFile.parent.create(recursive: true);
      await outFile.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    }
  }

  String _slugifyFolderName(String displayName) {
    final slug = displayName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'portfolio' : slug;
  }
}
