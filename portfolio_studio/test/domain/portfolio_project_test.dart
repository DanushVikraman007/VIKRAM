import 'package:flutter_test/flutter_test.dart';
import 'package:portfolio_studio/domain/entities/portfolio_project.dart';

void main() {
  group('PortfolioProject', () {
    test('derives website/site-config.json paths per the architecture doc layout (§5.2)', () {
      final project = PortfolioProject(
        rootPath: '/Users/danush/PortfolioStudio/MyPortfolio',
        displayName: 'My Portfolio',
        createdAt: DateTime.utc(2026, 7, 15, 10, 10),
        lastOpenedAt: DateTime.utc(2026, 7, 22, 9, 12),
      );

      expect(project.websitePath, '/Users/danush/PortfolioStudio/MyPortfolio/website');
      expect(project.siteConfigPath, '/Users/danush/PortfolioStudio/MyPortfolio/website/site-config.json');
      expect(project.indexHtmlPath, '/Users/danush/PortfolioStudio/MyPortfolio/website/index.html');
      expect(project.studioMetaDirPath, '/Users/danush/PortfolioStudio/MyPortfolio/.portfolio-studio');
      expect(project.snapshotsDirPath, '/Users/danush/PortfolioStudio/MyPortfolio/.portfolio-studio/snapshots');
    });

    test('round-trips through project.meta.json without losing fields', () {
      final original = PortfolioProject(
        rootPath: '/tmp/example',
        displayName: 'Example Portfolio',
        createdAt: DateTime.utc(2026, 1, 1),
        lastOpenedAt: DateTime.utc(2026, 7, 1),
        activeResumeTemplateId: 'ieee',
      );

      final rebuilt = PortfolioProject.fromMetaJson(original.rootPath, original.toMetaJson());

      expect(rebuilt.displayName, original.displayName);
      expect(rebuilt.createdAt, original.createdAt);
      expect(rebuilt.lastOpenedAt, original.lastOpenedAt);
      expect(rebuilt.activeResumeTemplateId, original.activeResumeTemplateId);
    });

    test('falls back to the folder name when displayName is missing or blank', () {
      final rebuilt = PortfolioProject.fromMetaJson('/tmp/some-folder', {
        'displayName': '   ',
        'createdAt': '2026-01-01T00:00:00.000Z',
        'lastOpenedAt': '2026-01-01T00:00:00.000Z',
      });

      expect(rebuilt.displayName, 'some-folder');
    });

    test('toMetaJson has no email-shaped field anywhere (architecture doc §6.4)', () {
      final project = PortfolioProject(
        rootPath: '/tmp/example',
        displayName: 'Example Portfolio',
        createdAt: DateTime.utc(2026, 1, 1),
        lastOpenedAt: DateTime.utc(2026, 1, 1),
      );

      final keys = project.toMetaJson().keys.map((k) => k.toLowerCase());
      expect(keys.any((k) => k.contains('email')), isFalse);
    });
  });
}
