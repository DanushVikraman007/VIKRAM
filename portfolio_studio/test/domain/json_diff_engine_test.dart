import 'package:flutter_test/flutter_test.dart';
import 'package:portfolio_studio/domain/services/json_diff_engine.dart';

void main() {
  group('JsonDiffEngine', () {
    test('reports no differences for identical trees', () {
      final a = {'title': 'Hi', 'items': [1, 2, 3]};
      final b = {'title': 'Hi', 'items': [1, 2, 3]};

      expect(JsonDiffEngine.diff(a, b), isEmpty);
    });

    test('detects an added map key', () {
      final oldValue = {'title': 'Hi'};
      final newValue = {'title': 'Hi', 'subtitle': 'New'};

      final diff = JsonDiffEngine.diff(oldValue, newValue);

      expect(diff, hasLength(1));
      expect(diff.single.type, JsonDiffType.added);
      expect(diff.single.path, 'subtitle');
      expect(diff.single.newValue, 'New');
    });

    test('detects a removed map key', () {
      final oldValue = {'title': 'Hi', 'subtitle': 'Old'};
      final newValue = {'title': 'Hi'};

      final diff = JsonDiffEngine.diff(oldValue, newValue);

      expect(diff, hasLength(1));
      expect(diff.single.type, JsonDiffType.removed);
      expect(diff.single.path, 'subtitle');
      expect(diff.single.oldValue, 'Old');
    });

    test('detects a changed leaf value at a nested path', () {
      final oldValue = {
        'sections': [
          {'id': 'projects', 'title': 'Old Title'}
        ]
      };
      final newValue = {
        'sections': [
          {'id': 'projects', 'title': 'New Title'}
        ]
      };

      final diff = JsonDiffEngine.diff(oldValue, newValue);

      expect(diff, hasLength(1));
      expect(diff.single.type, JsonDiffType.changed);
      expect(diff.single.path, 'sections[0].title');
      expect(diff.single.oldValue, 'Old Title');
      expect(diff.single.newValue, 'New Title');
    });

    test('detects a list element added at the end', () {
      final oldValue = {
        'tags': ['a', 'b']
      };
      final newValue = {
        'tags': ['a', 'b', 'c']
      };

      final diff = JsonDiffEngine.diff(oldValue, newValue);

      expect(diff, hasLength(1));
      expect(diff.single.type, JsonDiffType.added);
      expect(diff.single.path, 'tags[2]');
      expect(diff.single.newValue, 'c');
    });

    test('reports several independent changes in one pass', () {
      final oldValue = {
        'a': 1,
        'b': 2,
        'c': {'nested': true},
      };
      final newValue = {
        'a': 1,
        'b': 20,
        'd': 4,
      };

      final diff = JsonDiffEngine.diff(oldValue, newValue);
      final paths = diff.map((e) => e.path).toSet();

      expect(paths, {'b', 'c', 'd'});
      expect(diff.firstWhere((e) => e.path == 'b').type, JsonDiffType.changed);
      expect(diff.firstWhere((e) => e.path == 'c').type, JsonDiffType.removed);
      expect(diff.firstWhere((e) => e.path == 'd').type, JsonDiffType.added);
    });
  });
}
