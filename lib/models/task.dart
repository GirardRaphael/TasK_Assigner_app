import 'package:flutter/material.dart';

import '../theme.dart';

class TaskAssignee {
  const TaskAssignee({
    required this.userId,
    required this.name,
    required this.taskRole,
  });

  final String userId;
  final String name;
  final String taskRole;

  factory TaskAssignee.fromJson(Map<String, dynamic> j) => TaskAssignee(
        userId: j['userId'] as String,
        name: j['name'] as String? ?? '',
        taskRole: j['taskRole'] as String? ?? 'Assigné',
      );

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'name': name,
        'taskRole': taskRole,
      };
}

class InternshipTask {
  const InternshipTask({
    required this.taskId,
    required this.title,
    required this.description,
    required this.assignedTo,
    required this.createdBy,
    required this.status,
    required this.priority,
    required this.category,
    required this.deadline,
    required this.source,
    this.assignees = const [],
    this.projectType = 'solo',
    this.deliverable,
    this.validationCriteria = const [],
  });

  final String taskId;
  final String title;
  final String description;
  final String assignedTo;
  final String createdBy;
  final String status;
  final String priority;
  final String category;
  final DateTime deadline;
  final String source;
  final List<TaskAssignee> assignees;
  final String projectType;
  final String? deliverable;
  final List<String> validationCriteria;

  bool get isGroup => projectType == 'group' || assignees.length > 1;

  static const allStatuses = [
    'A faire',
    'En cours',
    'Bloque',
    'Soumis',
    'A corriger',
    'Valide',
    'En retard',
  ];

  static const internStatuses = ['A faire', 'En cours', 'Bloque', 'Soumis'];

  static const priorities = ['Basse', 'Moyenne', 'Haute'];

  static const taskRoles = [
    'Chef de projet',
    'Développeur',
    'Designer',
    'Analyste',
    'Testeur',
    'Documentaliste',
    'Assigné',
  ];

  static Color statusColor(String status) {
    switch (status) {
      case 'A faire':    return AppTheme.slate;
      case 'En cours':   return const Color(0xFF3B82F6);
      case 'Bloque':     return AppTheme.orange;
      case 'Soumis':     return AppTheme.violet;
      case 'A corriger': return AppTheme.red;
      case 'Valide':     return AppTheme.green;
      case 'En retard':  return const Color(0xFFDC2626);
      default:           return AppTheme.slate;
    }
  }

  factory InternshipTask.fromJson(Map<String, dynamic> json) {
    final rawAssignees = json['assignees'] as List<dynamic>? ?? [];
    final assignees = rawAssignees
        .map((e) => TaskAssignee.fromJson(e as Map<String, dynamic>))
        .toList();

    // Backward compat: if no assignees array, build one from assignedTo
    if (assignees.isEmpty && json['assignedTo'] != null) {
      assignees.add(TaskAssignee(
        userId: json['assignedTo'] as String,
        name: '',
        taskRole: 'Assigné',
      ));
    }

    return InternshipTask(
      taskId: json['taskId'] as String,
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      assignedTo: json['assignedTo'] as String,
      createdBy: json['createdBy'] as String,
      status: json['status'] as String,
      priority: json['priority'] as String? ?? 'Moyenne',
      category: json['category'] as String? ?? '',
      deadline: DateTime.parse(json['deadline'] as String),
      source: json['source'] as String? ?? 'manual',
      assignees: assignees,
      projectType: json['projectType'] as String? ?? (assignees.length > 1 ? 'group' : 'solo'),
      deliverable: json['deliverable'] as String?,
      validationCriteria:
          (json['validationCriteria'] as List<dynamic>?)
                  ?.map((e) => e as String)
                  .toList() ??
              [],
    );
  }
}
