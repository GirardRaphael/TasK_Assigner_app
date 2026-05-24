import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../theme.dart';
import 'attachments_screen.dart';
import 'comments_screen.dart';

class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen(
      {super.key,
      required this.taskId,
      required this.profile,
      required this.api});

  final String taskId;
  final UserProfile profile;
  final ApiClient api;

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  late Future<InternshipTask> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.task(widget.taskId);
  }

  Future<void> _setStatus(String status) async {
    try {
      await widget.api.updateStatus(widget.taskId, status);
      setState(() => _future = widget.api.task(widget.taskId));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer la tâche'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style:
                FilledButton.styleFrom(backgroundColor: AppTheme.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.deleteTask(widget.taskId);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _sendReminder(InternshipTask task) async {
    try {
      await widget.api.sendNotification(
        task.assignedTo,
        task.taskId,
        'Rappel : ${task.title}',
        'Votre instructeur vous rappelle de compléter cette tâche.',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Rappel envoyé.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.profile.role;

    return FutureBuilder<InternshipTask>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(snapshot.error.toString())),
          );
        }
        final task = snapshot.data!;
        final statusColor = AppTheme.statusColor(task.status);
        final allowedStatuses = role == 'intern'
            ? InternshipTask.internStatuses
            : InternshipTask.allStatuses;
        final isOverdue =
            DateTime.now().isAfter(task.deadline) && task.status != 'Valide';

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: const Text('Détail de la tâche'),
            actions: [
              if (role != 'intern')
                IconButton(
                  icon: const Icon(Icons.notifications_active_outlined),
                  tooltip: 'Envoyer un rappel',
                  onPressed: () => _sendReminder(task),
                ),
              if (role == 'admin')
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppTheme.red),
                  tooltip: 'Supprimer',
                  onPressed: _delete,
                ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () =>
                    setState(() => _future = widget.api.task(widget.taskId)),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              // Header card
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusBadge(task.status),
                        const SizedBox(width: 8),
                        PriorityBadge(task.priority),
                        if (task.source == 'ai_generated') ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.violetLight,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.auto_awesome_rounded,
                                    size: 12, color: AppTheme.violet),
                                SizedBox(width: 4),
                                Text('IA',
                                    style: TextStyle(
                                        color: AppTheme.violet,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ],
                        if (isOverdue) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.redLight,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text('En retard',
                                style: TextStyle(
                                    color: AppTheme.red,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(task.title,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                            letterSpacing: -0.3)),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.category_rounded,
                              size: 14, color: statusColor),
                        ),
                        const SizedBox(width: 8),
                        Text(task.category,
                            style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary)),
                        const SizedBox(width: 16),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: isOverdue
                                ? AppTheme.redLight
                                : AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.calendar_today_rounded,
                              size: 14,
                              color: isOverdue
                                  ? AppTheme.red
                                  : AppTheme.primary),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          DateFormat('d MMM yyyy', 'fr')
                              .format(task.deadline),
                          style: TextStyle(
                              fontSize: 13,
                              color: isOverdue
                                  ? AppTheme.red
                                  : AppTheme.textSecondary,
                              fontWeight: isOverdue
                                  ? FontWeight.w600
                                  : FontWeight.normal),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Description
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionLabel('Description'),
                    const SizedBox(height: 8),
                    Text(task.description,
                        style: const TextStyle(
                            fontSize: 14,
                            color: AppTheme.textPrimary,
                            height: 1.5)),
                  ],
                ),
              ),

              if (task.deliverable != null &&
                  task.deliverable!.isNotEmpty) ...[
                const SizedBox(height: 12),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionLabel('Livrable attendu'),
                      const SizedBox(height: 8),
                      Text(task.deliverable!,
                          style: const TextStyle(
                              fontSize: 14, color: AppTheme.textPrimary)),
                    ],
                  ),
                ),
              ],

              if (task.validationCriteria.isNotEmpty) ...[
                const SizedBox(height: 12),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionLabel('Critères de validation'),
                      const SizedBox(height: 10),
                      ...task.validationCriteria.map((c) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(top: 2),
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: AppTheme.greenLight,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.check_rounded,
                                      size: 11, color: AppTheme.green),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(c,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          color: AppTheme.textPrimary)),
                                ),
                              ],
                            ),
                          )),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // Assignees
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const _SectionLabel('Membres du projet'),
                        const Spacer(),
                        if (task.isGroup)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryLight,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.group_rounded,
                                    size: 11, color: AppTheme.primary),
                                SizedBox(width: 4),
                                Text('Groupe',
                                    style: TextStyle(
                                        fontSize: 10,
                                        color: AppTheme.primary,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.slateLight,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text('Solo',
                                style: TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.slate,
                                    fontWeight: FontWeight.w600)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...task.assignees.asMap().entries.map((e) {
                      final i = e.key;
                      final a = e.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            UserAvatar(
                                name: a.name.isNotEmpty
                                    ? a.name
                                    : a.userId,
                                radius: 16),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      a.name.isNotEmpty
                                          ? a.name
                                          : a.userId,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textPrimary)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: i == 0
                                    ? AppTheme.primaryLight
                                    : AppTheme.slateLight,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(a.taskRole,
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: i == 0
                                          ? AppTheme.primary
                                          : AppTheme.slate,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Status update
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionLabel('Mettre à jour le statut'),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: allowedStatuses.map((s) {
                        final selected = task.status == s;
                        final color = AppTheme.statusColor(s);
                        return InkWell(
                          onTap: selected ? null : () => _setStatus(s),
                          borderRadius: BorderRadius.circular(20),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: selected
                                  ? color.withOpacity(0.15)
                                  : AppTheme.background,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected ? color : AppTheme.border,
                                width: selected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (selected)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 5),
                                    child: Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: color,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                Text(s,
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: selected
                                            ? color
                                            : AppTheme.textSecondary,
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.w400)),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CommentsScreen(
                            taskId: task.taskId,
                            taskTitle: task.title,
                            api: widget.api,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.chat_bubble_outline_rounded,
                          size: 16),
                      label: const Text('Commentaires'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AttachmentsScreen(
                            taskId: task.taskId,
                            taskTitle: task.title,
                            api: widget.api,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.attach_file_rounded, size: 16),
                      label: const Text('Pièces jointes'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppTheme.textSecondary,
            letterSpacing: 0.5),
      );
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppTheme.textSecondary),
        const SizedBox(width: 8),
        Text('$label : ',
            style: const TextStyle(
                fontSize: 13, color: AppTheme.textSecondary)),
        Expanded(
          child: Text(value,
              style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}
