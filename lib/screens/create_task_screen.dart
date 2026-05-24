import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../theme.dart';

class CreateTaskScreen extends StatefulWidget {
  const CreateTaskScreen({
    super.key,
    required this.api,
    this.prefill,
  });

  final ApiClient api;
  final Map<String, dynamic>? prefill;

  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _AssigneeEntry {
  UserProfile intern;
  String taskRole;
  _AssigneeEntry({required this.intern, required this.taskRole});
}

class _CreateTaskScreenState extends State<CreateTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _titleCtrl =
      TextEditingController(text: widget.prefill?['title'] as String? ?? '');
  late final _descCtrl = TextEditingController(
      text: widget.prefill?['description'] as String? ?? '');
  late final _deliverableCtrl = TextEditingController(
      text: widget.prefill?['deliverable'] as String? ?? '');
  late final _criteriaCtrl = TextEditingController(
      text: (widget.prefill?['validationCriteria'] as List<dynamic>?)
              ?.join('\n') ??
          '');

  String _priority = 'Moyenne';
  String _category = 'Stage';
  DateTime _deadline = DateTime.now().add(const Duration(days: 14));
  final List<_AssigneeEntry> _assignees = [];

  bool _loading = false;
  bool _loadingInterns = true;
  List<UserProfile> _interns = [];

  @override
  void initState() {
    super.initState();
    _loadInterns();
  }

  Future<void> _loadInterns() async {
    try {
      final interns = await widget.api.interns();
      if (mounted) setState(() => _interns = interns);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingInterns = false);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _deliverableCtrl.dispose();
    _criteriaCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _deadline = picked);
  }

  void _showAddInternSheet() {
    final available = _interns
        .where((i) => !_assignees.any((a) => a.intern.userId == i.userId))
        .toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tous les stagiaires sont déjà ajoutés.')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Text('Ajouter un membre',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary)),
          ),
          ...available.map((intern) => ListTile(
                leading: UserAvatar(name: intern.fullName, radius: 18),
                title: Text(intern.fullName,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: Text(intern.email,
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary)),
                onTap: () {
                  setState(() => _assignees.add(
                      _AssigneeEntry(intern: intern, taskRole: 'Assigné')));
                  Navigator.pop(context);
                },
              )),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_assignees.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Ajoutez au moins un membre au projet.')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final criteria = _criteriaCtrl.text
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();

      await widget.api.createTask({
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'assignedTo': _assignees.first.intern.userId,
        'assignees': _assignees
            .map((a) => {
                  'userId': a.intern.userId,
                  'name': a.intern.fullName,
                  'taskRole': a.taskRole,
                })
            .toList(),
        'priority': _priority,
        'category': _category,
        'deadline': _deadline.toIso8601String().split('T').first,
        'deliverable': _deliverableCtrl.text.trim(),
        'validationCriteria': criteria,
        'source': widget.prefill != null ? 'ai_generated' : 'manual',
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAiPrefill = widget.prefill != null;
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(isAiPrefill ? 'Assigner la tâche IA' : 'Créer une tâche'),
        actions: [
          if (isAiPrefill)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.violetLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome_rounded, size: 13, color: AppTheme.violet),
                    SizedBox(width: 4),
                    Text('Généré par IA',
                        style: TextStyle(
                            color: AppTheme.violet,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            // Main info
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Label('Informations générales'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Titre *',
                      prefixIcon: Icon(Icons.title_rounded, size: 18),
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Titre requis' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _descCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Description *',
                      alignLabelWithHint: true,
                      prefixIcon: Icon(Icons.notes_rounded, size: 18),
                    ),
                    maxLines: 4,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Description requise'
                        : null,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Members
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(child: _Label('Membres du projet')),
                      if (_assignees.length > 1)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text('Projet de groupe',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.w600)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_loadingInterns)
                    const Center(child: CircularProgressIndicator())
                  else ...[
                    ..._assignees.asMap().entries.map((e) {
                      final index = e.key;
                      final entry = e.value;
                      return _AssigneeRow(
                        entry: entry,
                        isPrimary: index == 0,
                        onRoleChanged: (role) =>
                            setState(() => entry.taskRole = role),
                        onRemove: () =>
                            setState(() => _assignees.removeAt(index)),
                      );
                    }),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _showAddInternSheet,
                      icon: const Icon(Icons.person_add_rounded, size: 16),
                      label: Text(_assignees.isEmpty
                          ? 'Ajouter un membre *'
                          : 'Ajouter un autre membre'),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Parameters
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Label('Paramètres'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _priority,
                          decoration: const InputDecoration(
                            labelText: 'Priorité',
                            prefixIcon: Icon(Icons.flag_outlined, size: 18),
                          ),
                          items: ['Basse', 'Moyenne', 'Haute']
                              .map((p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(p,
                                      style: TextStyle(
                                          color: AppTheme.priorityColor(p),
                                          fontWeight: FontWeight.w600))))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _priority = v ?? _priority),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _category,
                          decoration: const InputDecoration(
                            labelText: 'Catégorie',
                            prefixIcon:
                                Icon(Icons.category_outlined, size: 18),
                          ),
                          items: [
                            'Stage', 'Cloud', 'Dev', 'Data', 'Design', 'Autre'
                          ]
                              .map((c) => DropdownMenuItem(
                                  value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _category = v ?? _category),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: _pickDeadline,
                    borderRadius: BorderRadius.circular(10),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date limite',
                        prefixIcon:
                            Icon(Icons.calendar_today_rounded, size: 18),
                        suffixIcon: Icon(Icons.arrow_drop_down_rounded),
                      ),
                      child: Text(
                          DateFormat('d MMMM yyyy', 'fr').format(_deadline),
                          style: const TextStyle(
                              fontSize: 14, color: AppTheme.textPrimary)),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Deliverables
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Label('Livrables & Critères'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _deliverableCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Livrable attendu',
                      prefixIcon:
                          Icon(Icons.inventory_2_outlined, size: 18),
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _criteriaCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Critères de validation (un par ligne)',
                      alignLabelWithHint: true,
                      prefixIcon: Icon(Icons.checklist_rounded, size: 18),
                      hintText: 'Livrable déposé\nConsignes respectées',
                    ),
                    maxLines: 4,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: _loading ? null : _submit,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check_rounded, size: 18),
                label: Text(
                    isAiPrefill ? 'Assigner la tâche' : 'Créer la tâche',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssigneeRow extends StatelessWidget {
  const _AssigneeRow({
    required this.entry,
    required this.isPrimary,
    required this.onRoleChanged,
    required this.onRemove,
  });

  final _AssigneeEntry entry;
  final bool isPrimary;
  final ValueChanged<String> onRoleChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          UserAvatar(name: entry.intern.fullName, radius: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(entry.intern.fullName.split(' ').first,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary)),
                    if (isPrimary) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppTheme.greenLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text('Principal',
                            style: TextStyle(
                                color: AppTheme.green,
                                fontSize: 9,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: entry.taskRole,
                    isDense: true,
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w600),
                    items: InternshipTask.taskRoles
                        .map((r) => DropdownMenuItem(
                            value: r,
                            child: Text(r,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textPrimary))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) onRoleChanged(v);
                    },
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded,
                size: 16, color: AppTheme.textSecondary),
            onPressed: onRemove,
            tooltip: 'Retirer',
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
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
