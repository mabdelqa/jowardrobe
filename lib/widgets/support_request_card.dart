import 'package:flutter/material.dart';
import '../core/utils/formatters.dart';

class SupportRequestCard extends StatelessWidget {
  final String title;
  final String status;
  final DateTime date;
  final VoidCallback? onTap;

  const SupportRequestCard({
    super.key,
    required this.title,
    required this.status,
    required this.date,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: const CircleAvatar(
          child: Icon(Icons.support_agent),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(Formatters.date(date)),
        trailing: Chip(
          label: Text(
            status,
            style: const TextStyle(fontSize: 12),
          ),
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
      ),
    );
  }
}
