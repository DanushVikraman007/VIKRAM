/// Pure, recursive structural diff over two decoded JSON trees (the output of
/// `jsonDecode` — nested `Map`/`List`/primitives). No IO, no Flutter — this
/// is exactly the kind of "pure, testable" module the analyzed codebase
/// already favors elsewhere (its own `resume-latex.js` is documented the
/// same way). Backs Version History's Compare/Diff feature (architecture doc
/// §7.8, Layer 1) without needing an external diff package.
library;

enum JsonDiffType { added, removed, changed }

class JsonDiffEntry {
  /// Dot/bracket path to the differing value, e.g.
  /// `sections[2].items[0].title`. Chosen to read like the `data-path`
  /// attributes the site's own `state.js` already uses for inline editing,
  /// so a diff entry is recognizable to anyone who's looked at that code.
  final String path;
  final JsonDiffType type;
  final Object? oldValue;
  final Object? newValue;

  const JsonDiffEntry({
    required this.path,
    required this.type,
    this.oldValue,
    this.newValue,
  });

  @override
  String toString() => switch (type) {
        JsonDiffType.added => '+ $path: $newValue',
        JsonDiffType.removed => '- $path: $oldValue',
        JsonDiffType.changed => '~ $path: $oldValue -> $newValue',
      };
}

class JsonDiffEngine {
  JsonDiffEngine._();

  static List<JsonDiffEntry> diff(Object? oldValue, Object? newValue) {
    final entries = <JsonDiffEntry>[];
    _diffInto(entries, oldValue, newValue, '');
    return entries;
  }

  static void _diffInto(List<JsonDiffEntry> entries, Object? oldValue, Object? newValue, String path) {
    if (_deepEquals(oldValue, newValue)) return;

    if (oldValue is Map && newValue is Map) {
      final keys = <Object?>{...oldValue.keys, ...newValue.keys};
      for (final key in keys) {
        final childPath = path.isEmpty ? '$key' : '$path.$key';
        final hasOld = oldValue.containsKey(key);
        final hasNew = newValue.containsKey(key);
        if (hasOld && !hasNew) {
          entries.add(JsonDiffEntry(path: childPath, type: JsonDiffType.removed, oldValue: oldValue[key]));
        } else if (!hasOld && hasNew) {
          entries.add(JsonDiffEntry(path: childPath, type: JsonDiffType.added, newValue: newValue[key]));
        } else {
          _diffInto(entries, oldValue[key], newValue[key], childPath);
        }
      }
      return;
    }

    if (oldValue is List && newValue is List) {
      final maxLen = oldValue.length > newValue.length ? oldValue.length : newValue.length;
      for (var i = 0; i < maxLen; i++) {
        final childPath = '$path[$i]';
        final hasOld = i < oldValue.length;
        final hasNew = i < newValue.length;
        if (hasOld && !hasNew) {
          entries.add(JsonDiffEntry(path: childPath, type: JsonDiffType.removed, oldValue: oldValue[i]));
        } else if (!hasOld && hasNew) {
          entries.add(JsonDiffEntry(path: childPath, type: JsonDiffType.added, newValue: newValue[i]));
        } else {
          _diffInto(entries, oldValue[i], newValue[i], childPath);
        }
      }
      return;
    }

    // Leaf values (or mismatched types, e.g. a field that changed from a
    // string to a list) differ — report as a single change at this path
    // rather than recursing further.
    entries.add(JsonDiffEntry(
      path: path.isEmpty ? '(root)' : path,
      type: JsonDiffType.changed,
      oldValue: oldValue,
      newValue: newValue,
    ));
  }

  static bool _deepEquals(Object? a, Object? b) {
    if (identical(a, b)) return true;
    if (a is Map && b is Map) {
      if (a.length != b.length) return false;
      for (final key in a.keys) {
        if (!b.containsKey(key) || !_deepEquals(a[key], b[key])) return false;
      }
      return true;
    }
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!_deepEquals(a[i], b[i])) return false;
      }
      return true;
    }
    return a == b;
  }
}
