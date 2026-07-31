import 'package:flutter/material.dart';

import '../../../domain/entities/recent_project_entry.dart';

class RecentProjectTile extends StatelessWidget {
  final RecentProjectEntry entry;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  const RecentProjectTile({
    super.key,
    required this.entry,
    required this.onOpen,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.folder_open_outlined),
      title: Text(entry.displayName),
      subtitle: Text(entry.rootPath, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: IconButton(
        tooltip: 'Remove from Recent Projects',
        icon: const Icon(Icons.close, size: 18),
        onPressed: onRemove,
      ),
      onTap: onOpen,
    );
  }
}
