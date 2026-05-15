import 'package:flutter/material.dart';

import '../models/document.dart';

class DocumentCard extends StatelessWidget {
  final Document doc;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const DocumentCard({
    super.key,
    required this.doc,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: _typeIcon(context),
        title: Text(doc.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          _formattedDate(doc.lastOpened),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        trailing: onDelete != null
            ? IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete,
                tooltip: 'Remove from library',
              )
            : null,
        onTap: onTap,
      ),
    );
  }

  Widget _typeIcon(BuildContext context) {
    final icon = switch (doc.type) {
      DocumentType.epub => Icons.menu_book,
      DocumentType.pdf => Icons.picture_as_pdf,
      DocumentType.webpage => Icons.language,
    };
    return CircleAvatar(
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      child: Icon(icon,
          color: Theme.of(context).colorScheme.onPrimaryContainer),
    );
  }

  String _formattedDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) return 'Today';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
