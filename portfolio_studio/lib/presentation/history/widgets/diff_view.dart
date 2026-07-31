import 'package:flutter/material.dart';

import '../../../domain/services/json_diff_engine.dart';

class DiffView extends StatelessWidget {
  final List<JsonDiffEntry> entries;
  const DiffView({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('No differences from the current version.'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final (icon, color) = switch (entry.type) {
          JsonDiffType.added => (Icons.add_circle_outline, Colors.green),
          JsonDiffType.removed => (Icons.remove_circle_outline, Colors.red),
          JsonDiffType.changed => (Icons.edit_outlined, Colors.orange),
        };
        return ListTile(
          dense: true,
          leading: Icon(icon, color: color, size: 18),
          title: Text(entry.path, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          subtitle: Text(_describe(entry), style: const TextStyle(fontSize: 11)),
        );
      },
    );
  }

  String _describe(JsonDiffEntry entry) {
    switch (entry.type) {
      case JsonDiffType.added:
        return '+ ${_short(entry.newValue)}';
      case JsonDiffType.removed:
        return '- ${_short(entry.oldValue)}';
      case JsonDiffType.changed:
        return '${_short(entry.oldValue)} → ${_short(entry.newValue)}';
    }
  }

  String _short(Object? value) {
    final text = value?.toString() ?? 'null';
    return text.length > 60 ? '${text.substring(0, 60)}…' : text;
  }
}
