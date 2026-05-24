import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../theme.dart';
import 'ai_generate_screen.dart';
import 'create_task_screen.dart';
import 'task_detail_screen.dart';

class InstructorDashboard extends StatefulWidget {
  const InstructorDashboard({super.key, required this.profile, required this.api});
  final UserProfile profile;
  final ApiClient api;

  @override
  State<InstructorDashboard> createState() => _InstructorDashboardState();
}

class _InstructorDashboardState extends State<InstructorDashboard> {
  late Future<_Data> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_Data> _load() async {
    final results = await Future.wait([
      widget.api.tasks(),
      widget.api.interns(),
    ]);
    return _Data(
      tasks: results[0] as List<InternshipTask>,
      interns: results[1] as List<UserProfile>,
    );
  }

  void _refresh() => setState(() => _future = _load());

  Future<void> _goCreate() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CreateTaskScreen(api: widget.api)),
    );
    if (ok == true) _refresh();
  }

  Future<void> _goAI() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AiGenerateScreen(api: widget.api)),
    );
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: FutureBuilder<_Data>(
        future: _future,
        builder: (context, snap) {
          final loading = snap.connectionState != ConnectionState.done;
          final data = snap.data;

          return CustomScrollView(
            slivers: [
              // ── Header ────────────────────────────────────────────────────
              SliverAppBar(
                floating: true,
                snap: true,
                backgroundColor: AppTheme.surface,
                surfaceTintColor: Colors.transparent,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bonjour, ${widget.profile.fullName.split(' ').first} 👋',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                    Text(
                      DateFormat('EEEE d MMMM yyyy', 'fr').format(DateTime.now()),
                      style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w400),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded),
                    tooltip: 'Actualiser',
                    onPressed: _refresh,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: UserAvatar(name: widget.profile.fullName, radius: 18),
                  ),
                ],
              ),

              // ── Content ───────────────────────────────────────────────────
              if (loading)
                const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()))
              else if (snap.hasError)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: AppTheme.red),
                        const SizedBox(height: 12),
                        Text(snap.error.toString()),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _refresh,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                _Body(
                  data: data!,
                  profile: widget.profile,
                  api: widget.api,
                  onRefresh: _refresh,
                  onGoCreate: _goCreate,
                  onGoAI: _goAI,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.data,
    required this.profile,
    required this.api,
    required this.onRefresh,
    required this.onGoCreate,
    required this.onGoAI,
  });

  final _Data data;
  final UserProfile profile;
  final ApiClient api;
  final VoidCallback onRefresh;
  final VoidCallback onGoCreate;
  final VoidCallback onGoAI;

  @override
  Widget build(BuildContext context) {
    final tasks = data.tasks;
    final interns = data.interns;
    final pending = tasks.where((t) => t.status == 'Soumis').length;
    final validated = tasks.where((t) => t.status == 'Valide').length;
    final inProgress = tasks.where((t) => t.status == 'En cours').length;

    return SliverList(
      delegate: SliverChildListDelegate([
        // ── Quick actions ──────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: _ActionButton(
                  icon: Icons.add_rounded,
                  label: 'Nouvelle tâche',
                  color: AppTheme.primary,
                  onTap: onGoCreate,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionButton(
                  icon: Icons.auto_awesome_rounded,
                  label: 'Générer avec IA',
                  color: AppTheme.violet,
                  onTap: onGoAI,
                ),
              ),
            ],
          ),
        ),

        // ── Metrics ───────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 2.0,
            children: [
              MetricCard(
                label: 'Tâches totales',
                value: '${tasks.length}',
                icon: Icons.task_alt_rounded,
                color: AppTheme.primary,
              ),
              MetricCard(
                label: 'À valider',
                value: '$pending',
                icon: Icons.pending_actions_rounded,
                color: AppTheme.violet,
                subtitle: pending > 0 ? 'Action requise' : null,
              ),
              MetricCard(
                label: 'En cours',
                value: '$inProgress',
                icon: Icons.trending_up_rounded,
                color: const Color(0xFF3B82F6),
              ),
              MetricCard(
                label: 'Validées',
                value: '$validated',
                icon: Icons.check_circle_rounded,
                color: AppTheme.green,
              ),
            ],
          ),
        ),

        // ── Kanban board ──────────────────────────────────────────────────
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 24, 16, 12),
          child: SectionHeader('Tableau Kanban'),
        ),
        SizedBox(
          height: 420,
          child: _KanbanBoard(
            tasks: tasks,
            interns: interns,
            profile: profile,
            api: api,
            onRefresh: onRefresh,
          ),
        ),

        // ── Interns quick view ─────────────────────────────────────────────
        if (interns.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 24, 16, 12),
            child: SectionHeader('Mes stagiaires'),
          ),
          SizedBox(
            height: 90,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: interns.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final intern = interns[i];
                final count = tasks.where((t) => t.assignedTo == intern.userId).length;
                return AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      UserAvatar(name: intern.fullName, radius: 20),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(intern.fullName.split(' ').first,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13)),
                          Text('$count tâche${count != 1 ? 's' : ''}',
                              style: const TextStyle(
                                  color: AppTheme.textSecondary, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 32),
      ]),
    );
  }
}

// ── Kanban board ──────────────────────────────────────────────────────────────

class _KanbanBoard extends StatelessWidget {
  const _KanbanBoard({
    required this.tasks,
    required this.interns,
    required this.profile,
    required this.api,
    required this.onRefresh,
  });

  final List<InternshipTask> tasks;
  final List<UserProfile> interns;
  final UserProfile profile;
  final ApiClient api;
  final VoidCallback onRefresh;

  static const _cols = [
    ('A faire',    Color(0xFF64748B)),
    ('En cours',   Color(0xFF3B82F6)),
    ('Bloque',     Color(0xFFF97316)),
    ('Soumis',     Color(0xFF8B5CF6)),
    ('A corriger', Color(0xFFEF4444)),
    ('Valide',     Color(0xFF10B981)),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _cols.length,
      separatorBuilder: (_, __) => const SizedBox(width: 10),
      itemBuilder: (_, i) {
        final (status, color) = _cols[i];
        final col = tasks.where((t) => t.status == status).toList();
        return _KanbanColumn(
          status: status,
          color: color,
          tasks: col,
          interns: interns,
          profile: profile,
          api: api,
          onRefresh: onRefresh,
        );
      },
    );
  }
}

class _KanbanColumn extends StatelessWidget {
  const _KanbanColumn({
    required this.status,
    required this.color,
    required this.tasks,
    required this.interns,
    required this.profile,
    required this.api,
    required this.onRefresh,
  });

  final String status;
  final Color color;
  final List<InternshipTask> tasks;
  final List<UserProfile> interns;
  final UserProfile profile;
  final ApiClient api;
  final VoidCallback onRefresh;

  String? _internName(String userId) {
    try {
      return interns.firstWhere((i) => i.userId == userId).fullName;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Column header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
              border: Border(bottom: BorderSide(color: color.withOpacity(0.2))),
            ),
            child: Row(
              children: [
                Container(
                    width: 8, height: 8,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(status,
                      style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                      color: color, borderRadius: BorderRadius.circular(10)),
                  child: Text('${tasks.length}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),

          // Cards
          Expanded(
            child: tasks.isEmpty
                ? Center(
                    child: Text('Aucune tâche',
                        style: TextStyle(
                            color: color.withOpacity(0.5),
                            fontSize: 12)),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(8),
                    itemCount: tasks.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (_, i) => _KanbanCard(
                      task: tasks[i],
                      internName: _internName(tasks[i].assignedTo),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TaskDetailScreen(
                              taskId: tasks[i].taskId,
                              profile: profile,
                              api: api,
                            ),
                          ),
                        );
                        onRefresh();
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _KanbanCard extends StatelessWidget {
  const _KanbanCard({required this.task, this.internName, required this.onTap});
  final InternshipTask task;
  final String? internName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isOverdue = DateTime.now().isAfter(task.deadline) && task.status != 'Valide';
    final pColor = AppTheme.priorityColor(task.priority);
    final assignees = task.assignees;

    // Build display names: use assignees array if available, fall back to internName
    final names = assignees.isNotEmpty
        ? assignees.map((a) => a.name.isNotEmpty ? a.name : a.userId).toList()
        : (internName != null ? [internName!] : <String>[]);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.border),
          boxShadow: const [
            BoxShadow(color: Color(0x08000000), blurRadius: 4, offset: Offset(0, 1)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                    width: 3, height: 3,
                    decoration: BoxDecoration(color: pColor, shape: BoxShape.circle)),
                const SizedBox(width: 5),
                Text(task.priority,
                    style: TextStyle(color: pColor, fontSize: 10, fontWeight: FontWeight.w600)),
                const Spacer(),
                if (task.isGroup)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.group_rounded, size: 9, color: AppTheme.primary),
                        SizedBox(width: 2),
                        Text('Groupe', style: TextStyle(fontSize: 9, color: AppTheme.primary, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                if (task.source == 'ai_generated') ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.auto_awesome_rounded, size: 11, color: AppTheme.violet),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Text(task.title,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Row(
              children: [
                // Stacked avatars for assignees
                if (names.isNotEmpty) ...[
                  SizedBox(
                    width: names.length == 1
                        ? 20
                        : (14.0 * (names.length.clamp(1, 3) - 1) + 20),
                    height: 20,
                    child: Stack(
                      children: names.take(3).toList().asMap().entries.map((e) {
                        return Positioned(
                          left: e.key * 14.0,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppTheme.surface, width: 1.5),
                            ),
                            child: UserAvatar(name: e.value, radius: 9),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      names.length == 1
                          ? names.first.split(' ').first
                          : '${names.length} membres',
                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ] else
                  const Spacer(),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.calendar_today_rounded,
                        size: 10,
                        color: isOverdue ? AppTheme.red : AppTheme.textSecondary),
                    const SizedBox(width: 3),
                    Text(
                      DateFormat('d MMM', 'fr').format(task.deadline),
                      style: TextStyle(
                          fontSize: 10,
                          color: isOverdue ? AppTheme.red : AppTheme.textSecondary,
                          fontWeight: isOverdue ? FontWeight.w700 : FontWeight.w400),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _Data {
  const _Data({required this.tasks, required this.interns});
  final List<InternshipTask> tasks;
  final List<UserProfile> interns;
}
