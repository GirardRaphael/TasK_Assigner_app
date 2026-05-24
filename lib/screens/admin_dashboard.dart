import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../theme.dart';
import 'task_detail_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key, required this.profile, required this.api});

  final UserProfile profile;
  final ApiClient api;

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  late Future<_AdminData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_AdminData> _load() async {
    final results = await Future.wait([
      widget.api.tasks(),
      widget.api.interns(),
    ]);
    return _AdminData(
      tasks: results[0] as List<InternshipTask>,
      interns: results[1] as List<UserProfile>,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<_AdminData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Erreur de chargement',
              subtitle: snapshot.error.toString(),
            );
          }
          return _AdminBody(
            data: snapshot.data!,
            profile: widget.profile,
            api: widget.api,
            onRefresh: () => setState(() => _future = _load()),
          );
        },
      ),
    );
  }
}

class _AdminBody extends StatelessWidget {
  const _AdminBody({
    required this.data,
    required this.profile,
    required this.api,
    required this.onRefresh,
  });

  final _AdminData data;
  final UserProfile profile;
  final ApiClient api;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final tasks = data.tasks;
    final interns = data.interns;
    final now = DateTime.now();

    final aiTasks = tasks.where((t) => t.source == 'ai_generated').length;
    final overdue = tasks
        .where((t) => now.isAfter(t.deadline) && t.status != 'Valide')
        .length;
    final byStatus = {
      for (final s in InternshipTask.allStatuses)
        s: tasks.where((t) => t.status == s).length,
    };

    final firstName = profile.fullName.split(' ').first;
    final today = DateFormat('EEEE d MMMM', 'fr').format(now);

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          floating: true,
          snap: true,
          backgroundColor: AppTheme.surface,
          surfaceTintColor: Colors.transparent,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bonjour, $firstName',
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary)),
              Text(today,
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary)),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: AppTheme.textSecondary),
              onPressed: onRefresh,
              tooltip: 'Actualiser',
            ),
          ],
        ),
        SliverList(
          delegate: SliverChildListDelegate([
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Metric cards
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.55,
                    children: [
                      MetricCard(
                        label: 'Tâches totales',
                        value: '${tasks.length}',
                        icon: Icons.task_alt_rounded,
                        color: AppTheme.primary,
                      ),
                      MetricCard(
                        label: 'Stagiaires actifs',
                        value: '${interns.length}',
                        icon: Icons.people_rounded,
                        color: AppTheme.green,
                      ),
                      MetricCard(
                        label: 'Générées par IA',
                        value: '$aiTasks',
                        icon: Icons.auto_awesome_rounded,
                        color: AppTheme.violet,
                      ),
                      MetricCard(
                        label: 'En retard',
                        value: '$overdue',
                        icon: Icons.warning_amber_rounded,
                        color: AppTheme.red,
                        subtitle: overdue > 0 ? 'Attention' : null,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Status breakdown
                  const SectionHeader('Répartition par statut'),
                  const SizedBox(height: 12),
                  AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: InternshipTask.allStatuses.map((s) {
                        final count = byStatus[s] ?? 0;
                        final fraction = tasks.isEmpty ? 0.0 : count / tasks.length;
                        final color = AppTheme.statusColor(s);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 88,
                                child: Text(s,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary)),
                              ),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: fraction,
                                    minHeight: 6,
                                    backgroundColor: AppTheme.border,
                                    valueColor:
                                        AlwaysStoppedAnimation(color),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 24,
                                child: Text('$count',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textPrimary),
                                    textAlign: TextAlign.end),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Interns list
                  SectionHeader(
                    'Stagiaires (${interns.length})',
                  ),
                  const SizedBox(height: 12),
                  if (interns.isEmpty)
                    const EmptyState(
                      icon: Icons.people_outline_rounded,
                      title: 'Aucun stagiaire',
                      subtitle: 'Les stagiaires apparaîtront ici après enregistrement.',
                    )
                  else
                    AppCard(
                      child: Column(
                        children: interns.asMap().entries.map((e) {
                          final i = e.value;
                          final isLast = e.key == interns.length - 1;
                          return Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                child: Row(
                                  children: [
                                    UserAvatar(name: i.fullName, radius: 20),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(i.fullName,
                                              style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppTheme.textPrimary)),
                                          Text(i.email,
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppTheme.textSecondary)),
                                        ],
                                      ),
                                    ),
                                    if (i.department != null &&
                                        i.department!.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryLight,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(i.department!,
                                            style: const TextStyle(
                                                fontSize: 11,
                                                color: AppTheme.primary,
                                                fontWeight: FontWeight.w600)),
                                      ),
                                  ],
                                ),
                              ),
                              if (!isLast)
                                const Divider(height: 1, indent: 56),
                            ],
                          );
                        }).toList(),
                      ),
                    ),

                  const SizedBox(height: 24),

                  // All tasks
                  SectionHeader('Toutes les tâches (${tasks.length})'),
                  const SizedBox(height: 12),
                  if (tasks.isEmpty)
                    const EmptyState(
                      icon: Icons.task_outlined,
                      title: 'Aucune tâche',
                      subtitle: 'Créez des tâches depuis le tableau instructeur.',
                    )
                  else
                    ...tasks.take(50).map((task) {
                      final isOverdue = DateTime.now().isAfter(task.deadline) &&
                          task.status != 'Valide';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: AppCard(
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TaskDetailScreen(
                                  taskId: task.taskId,
                                  profile: profile,
                                  api: api,
                                ),
                              ),
                            );
                            onRefresh();
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 3,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppTheme.statusColor(task.status),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(task.title,
                                                style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color:
                                                        AppTheme.textPrimary),
                                                overflow:
                                                    TextOverflow.ellipsis),
                                          ),
                                          if (task.source == 'ai_generated')
                                            const Padding(
                                              padding:
                                                  EdgeInsets.only(left: 6),
                                              child: Icon(
                                                  Icons.auto_awesome_rounded,
                                                  size: 13,
                                                  color: AppTheme.violet),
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
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppTheme.redLight,
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: const Text('En retard',
                                                  style: TextStyle(
                                                      color: AppTheme.red,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w600)),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  DateFormat('d MMM', 'fr')
                                      .format(task.deadline),
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: isOverdue
                                          ? AppTheme.red
                                          : AppTheme.textSecondary),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.chevron_right_rounded,
                                    size: 18, color: AppTheme.textSecondary),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ]),
        ),
      ],
    );
  }
}

class _AdminData {
  const _AdminData({required this.tasks, required this.interns});
  final List<InternshipTask> tasks;
  final List<UserProfile> interns;
}
