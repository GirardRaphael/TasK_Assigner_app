import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../theme.dart';
import 'task_detail_screen.dart';

class InternDashboard extends StatefulWidget {
  const InternDashboard({super.key, required this.profile, required this.api});

  final UserProfile profile;
  final ApiClient api;

  @override
  State<InternDashboard> createState() => _InternDashboardState();
}

class _InternDashboardState extends State<InternDashboard> {
  late Future<List<InternshipTask>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.tasks();
  }

  @override
  Widget build(BuildContext context) {
    final firstName = widget.profile.fullName.split(' ').first;
    final today = DateFormat('EEEE d MMMM', 'fr').format(DateTime.now());

    return Scaffold(
      body: FutureBuilder<List<InternshipTask>>(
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

          final tasks = snapshot.data ?? [];
          final now = DateTime.now();

          final todo = tasks.where((t) => t.status == 'A faire').length;
          final inProgress = tasks.where((t) => t.status == 'En cours').length;
          final submitted = tasks.where((t) => t.status == 'Soumis').length;
          final validated = tasks.where((t) => t.status == 'Valide').length;
          final corrections = tasks.where((t) => t.status == 'A corriger').length;
          final overdue = tasks
              .where((t) => now.isAfter(t.deadline) && t.status != 'Valide')
              .length;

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
                    icon: const Icon(Icons.refresh_rounded,
                        color: AppTheme.textSecondary),
                    onPressed: () =>
                        setState(() => _future = widget.api.tasks()),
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
                        // Alert banners
                        if (corrections > 0)
                          _AlertBanner(
                            icon: Icons.edit_note_rounded,
                            message:
                                '$corrections tâche${corrections > 1 ? 's' : ''} '
                                'nécessite${corrections > 1 ? 'nt' : ''} des corrections.',
                            color: AppTheme.red,
                            bgColor: AppTheme.redLight,
                          ),
                        if (overdue > 0)
                          _AlertBanner(
                            icon: Icons.schedule_rounded,
                            message:
                                '$overdue tâche${overdue > 1 ? 's' : ''} en retard.',
                            color: AppTheme.orange,
                            bgColor: AppTheme.orangeLight,
                          ),

                        // Stats row
                        GridView.count(
                          crossAxisCount: 4,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 0,
                          childAspectRatio: 0.95,
                          children: [
                            _MiniStatCard(
                                label: 'À faire',
                                value: '$todo',
                                color: AppTheme.slate),
                            _MiniStatCard(
                                label: 'En cours',
                                value: '$inProgress',
                                color: const Color(0xFF3B82F6)),
                            _MiniStatCard(
                                label: 'Soumises',
                                value: '$submitted',
                                color: AppTheme.violet),
                            _MiniStatCard(
                                label: 'Validées',
                                value: '$validated',
                                color: AppTheme.green),
                          ],
                        ),

                        const SizedBox(height: 24),

                        if (tasks.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: EmptyState(
                              icon: Icons.inbox_rounded,
                              title: 'Aucune tâche assignée',
                              subtitle:
                                  'Votre instructeur vous assignera des tâches bientôt.',
                            ),
                          )
                        else ...[
                          SectionHeader('Mes tâches (${tasks.length})'),
                          const SizedBox(height: 12),
                          ...tasks.map((task) {
                            final isOverdue = now.isAfter(task.deadline) &&
                                task.status != 'Valide';
                            final isCorrection = task.status == 'A corriger';
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: AppCard(
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => TaskDetailScreen(
                                        taskId: task.taskId,
                                        profile: widget.profile,
                                        api: widget.api,
                                      ),
                                    ),
                                  );
                                  setState(
                                      () => _future = widget.api.tasks());
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 3,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          color: isCorrection
                                              ? AppTheme.red
                                              : AppTheme.statusColor(
                                                  task.status),
                                          borderRadius:
                                              BorderRadius.circular(2),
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
                                                      style: TextStyle(
                                                          fontSize: 14,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: isCorrection
                                                              ? AppTheme.red
                                                              : AppTheme
                                                                  .textPrimary),
                                                      overflow: TextOverflow
                                                          .ellipsis),
                                                ),
                                                if (task.source ==
                                                    'ai_generated')
                                                  const Padding(
                                                    padding: EdgeInsets.only(
                                                        left: 6),
                                                    child: Icon(
                                                        Icons
                                                            .auto_awesome_rounded,
                                                        size: 13,
                                                        color: AppTheme.violet),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                StatusBadge(task.status,
                                                    small: true),
                                                const SizedBox(width: 6),
                                                PriorityBadge(task.priority),
                                                if (isOverdue) ...[
                                                  const SizedBox(width: 6),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 6,
                                                        vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: AppTheme.redLight,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              20),
                                                    ),
                                                    child: const Text(
                                                        'En retard',
                                                        style: TextStyle(
                                                            color: AppTheme.red,
                                                            fontSize: 10,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w600)),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                Icon(
                                                    Icons
                                                        .calendar_today_rounded,
                                                    size: 11,
                                                    color: isOverdue
                                                        ? AppTheme.red
                                                        : AppTheme
                                                            .textSecondary),
                                                const SizedBox(width: 4),
                                                Text(
                                                  DateFormat('d MMM yyyy', 'fr')
                                                      .format(task.deadline),
                                                  style: TextStyle(
                                                      fontSize: 11,
                                                      color: isOverdue
                                                          ? AppTheme.red
                                                          : AppTheme
                                                              .textSecondary),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right_rounded,
                                          size: 18,
                                          color: AppTheme.textSecondary),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],

                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    required this.icon,
    required this.message,
    required this.color,
    required this.bgColor,
  });

  final IconData icon;
  final String message;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: color,
                  letterSpacing: -0.5)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
