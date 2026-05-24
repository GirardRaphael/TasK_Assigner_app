import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../theme.dart';
import 'task_detail_screen.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen(
      {super.key, required this.profile, required this.api, this.title});

  final UserProfile profile;
  final ApiClient api;
  final String? title;

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  late Future<List<InternshipTask>> _future;
  String? _filterStatus;

  @override
  void initState() {
    super.initState();
    _future = widget.api.tasks();
  }

  List<InternshipTask> _filtered(List<InternshipTask> tasks) {
    if (_filterStatus == null) return tasks;
    return tasks.where((t) => t.status == _filterStatus).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // App bar area
          Container(
            color: AppTheme.surface,
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + 12,
              left: 16,
              right: 16,
              bottom: 0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(widget.title ?? 'Tâches',
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded,
                          color: AppTheme.textSecondary, size: 20),
                      onPressed: () =>
                          setState(() => _future = widget.api.tasks()),
                      tooltip: 'Actualiser',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Filter chips
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _Chip(
                        label: 'Toutes',
                        selected: _filterStatus == null,
                        color: AppTheme.primary,
                        onTap: () => setState(() => _filterStatus = null),
                      ),
                      ...InternshipTask.allStatuses.map((s) => _Chip(
                            label: s,
                            selected: _filterStatus == s,
                            color: AppTheme.statusColor(s),
                            onTap: () => setState(() =>
                                _filterStatus = _filterStatus == s ? null : s),
                          )),
                    ],
                  ),
                ),
                const SizedBox(height: 0),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: FutureBuilder<List<InternshipTask>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Erreur',
                    subtitle: snapshot.error.toString(),
                  );
                }
                final all = snapshot.data ?? [];
                final tasks = _filtered(all);
                if (tasks.isEmpty) {
                  return EmptyState(
                    icon: Icons.task_alt_rounded,
                    title: _filterStatus != null
                        ? 'Aucune tâche "$_filterStatus"'
                        : 'Aucune tâche',
                    subtitle: _filterStatus != null
                        ? 'Essayez un autre filtre.'
                        : 'Les tâches assignées apparaîtront ici.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  itemCount: tasks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _TaskTile(
                    task: tasks[i],
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TaskDetailScreen(
                            taskId: tasks[i].taskId,
                            profile: widget.profile,
                            api: widget.api,
                          ),
                        ),
                      );
                      setState(() => _future = widget.api.tasks());
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? color.withOpacity(0.12) : AppTheme.background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: selected ? color : AppTheme.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected ? color : AppTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({required this.task, required this.onTap});
  final InternshipTask task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = AppTheme.statusColor(task.status);
    final isOverdue =
        DateTime.now().isAfter(task.deadline) && task.status != 'Valide';

    return AppCard(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 52,
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(task.title,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary),
                            overflow: TextOverflow.ellipsis),
                      ),
                      if (task.source == 'ai_generated')
                        const Padding(
                          padding: EdgeInsets.only(left: 6),
                          child: Icon(Icons.auto_awesome_rounded,
                              size: 13, color: AppTheme.violet),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      StatusBadge(task.status, small: true),
                      const SizedBox(width: 6),
                      PriorityBadge(task.priority),
                      if (isOverdue) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.redLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text('En retard',
                              style: TextStyle(
                                  color: AppTheme.red,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.calendar_today_rounded,
                          size: 11,
                          color: isOverdue
                              ? AppTheme.red
                              : AppTheme.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        DateFormat('d MMM yyyy', 'fr').format(task.deadline),
                        style: TextStyle(
                            fontSize: 11,
                            color: isOverdue
                                ? AppTheme.red
                                : AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 18, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}
