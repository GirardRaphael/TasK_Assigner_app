import 'package:flutter/material.dart';

import '../services/api_client.dart';
import 'create_task_screen.dart';

class AiReviewScreen extends StatefulWidget {
  const AiReviewScreen({
    super.key,
    required this.tasks,
    required this.api,
  });

  final List<Map<String, dynamic>> tasks;
  final ApiClient api;

  @override
  State<AiReviewScreen> createState() => _AiReviewScreenState();
}

class _AiReviewScreenState extends State<AiReviewScreen> {
  late final List<Map<String, dynamic>> _tasks =
      widget.tasks.map((t) => Map<String, dynamic>.from(t)).toList();
  int? _expandedIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Réviser les propositions IA'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Chip(
              avatar: const Icon(Icons.auto_awesome, size: 14),
              label: Text('${_tasks.length} tâche${_tasks.length > 1 ? 's' : ''}'),
              backgroundColor: theme.colorScheme.tertiaryContainer,
            ),
          ),
        ],
      ),
      body: _tasks.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('Aucune tâche générée.',
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _tasks.length,
              itemBuilder: (context, i) => _TaskCard(
                task: _tasks[i],
                index: i,
                isExpanded: _expandedIndex == i,
                onToggle: () =>
                    setState(() => _expandedIndex = _expandedIndex == i ? null : i),
                onEdit: (updated) =>
                    setState(() => _tasks[i] = updated),
                onAssign: () async {
                  final assigned = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CreateTaskScreen(
                          api: widget.api, prefill: _tasks[i]),
                    ),
                  );
                  if (assigned == true && context.mounted) {
                    setState(() => _tasks.removeAt(i));
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Tâche assignée.')));
                  }
                },
              ),
            ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.index,
    required this.isExpanded,
    required this.onToggle,
    required this.onEdit,
    required this.onAssign,
  });

  final Map<String, dynamic> task;
  final int index;
  final bool isExpanded;
  final VoidCallback onToggle;
  final void Function(Map<String, dynamic>) onEdit;
  final VoidCallback onAssign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final criteria =
        (task['validationCriteria'] as List<dynamic>?)?.cast<String>() ?? [];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.tertiaryContainer,
              child: Text('${index + 1}',
                  style: TextStyle(
                      color: theme.colorScheme.onTertiaryContainer,
                      fontWeight: FontWeight.bold)),
            ),
            title: Text(task['title'] as String? ?? 'Tâche sans titre',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(
              '${task['difficulty'] ?? ''} · ${task['estimatedDuration'] ?? ''}',
              style: theme.textTheme.labelSmall,
            ),
            trailing: IconButton(
              icon: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
              onPressed: onToggle,
            ),
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Divider(),
                  if ((task['description'] as String?)?.isNotEmpty == true) ...[
                    const Text('Description',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(task['description'] as String),
                    const SizedBox(height: 12),
                  ],
                  if ((task['deliverable'] as String?)?.isNotEmpty == true) ...[
                    const Text('Livrable',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(task['deliverable'] as String),
                    const SizedBox(height: 12),
                  ],
                  if (criteria.isNotEmpty) ...[
                    const Text('Critères de validation',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    ...criteria.map((c) => Row(
                          children: [
                            const Icon(Icons.check_circle_outline,
                                size: 16, color: Colors.green),
                            const SizedBox(width: 6),
                            Expanded(child: Text(c)),
                          ],
                        )),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _showEditDialog(context),
                          icon: const Icon(Icons.edit, size: 18),
                          label: const Text('Modifier'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: onAssign,
                          icon: const Icon(Icons.person_add, size: 18),
                          label: const Text('Assigner'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showEditDialog(BuildContext context) async {
    final titleCtrl =
        TextEditingController(text: task['title'] as String? ?? '');
    final descCtrl =
        TextEditingController(text: task['description'] as String? ?? '');
    final delivCtrl =
        TextEditingController(text: task['deliverable'] as String? ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Modifier la tâche'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                    labelText: 'Titre', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 5,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: delivCtrl,
                decoration: const InputDecoration(
                    labelText: 'Livrable',
                    border: OutlineInputBorder()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Enregistrer')),
        ],
      ),
    );

    if (saved == true) {
      onEdit({
        ...task,
        'title': titleCtrl.text,
        'description': descCtrl.text,
        'deliverable': delivCtrl.text,
      });
    }
    titleCtrl.dispose();
    descCtrl.dispose();
    delivCtrl.dispose();
  }
}
