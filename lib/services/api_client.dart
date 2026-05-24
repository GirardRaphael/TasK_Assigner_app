import 'dart:convert';

import 'package:http/http.dart' as http;

import '../app_config.dart';
import '../models/attachment.dart';
import '../models/comment.dart';
import '../models/notification_item.dart';
import '../models/task.dart';
import '../models/user_profile.dart';
import 'auth_service.dart';

class ApiClient {
  ApiClient(this._auth);

  final AuthService _auth;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_auth.authorizationToken != null)
          'Authorization': 'Bearer ${_auth.authorizationToken}',
      };

  Uri _uri(String path) => Uri.parse('${AppConfig.apiBaseUrl}$path');

  void _throwIfFailed(http.Response response) {
    if (response.statusCode >= 400) {
      String message = response.body;
      try {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        message = decoded['message'] as String? ?? message;
      } catch (_) {}
      throw Exception('${response.statusCode}: $message');
    }
  }

  // ── Profile ─────────────────────────────────────────────────────────────────

  Future<UserProfile> me() async {
    final response = await http.get(_uri('/users/me'), headers: _headers);
    _throwIfFailed(response);
    return UserProfile.fromJson(jsonDecode(response.body));
  }

  Future<UserProfile> upsertProfile(Map<String, dynamic> body) async {
    final response = await http.post(
      _uri('/auth/profile'),
      headers: _headers,
      body: jsonEncode(body),
    );
    _throwIfFailed(response);
    return UserProfile.fromJson(jsonDecode(response.body));
  }

  // ── Users ────────────────────────────────────────────────────────────────────

  Future<List<UserProfile>> interns() async {
    final response = await http.get(_uri('/users/interns'), headers: _headers);
    _throwIfFailed(response);
    final list = jsonDecode(response.body) as List<dynamic>;
    return list.map((e) => UserProfile.fromJson(e)).toList();
  }

  // ── Tasks ────────────────────────────────────────────────────────────────────

  Future<List<InternshipTask>> tasks() async {
    final response = await http.get(_uri('/tasks'), headers: _headers);
    _throwIfFailed(response);
    final list = jsonDecode(response.body) as List<dynamic>;
    return list.map((e) => InternshipTask.fromJson(e)).toList();
  }

  Future<InternshipTask> task(String taskId) async {
    final response =
        await http.get(_uri('/tasks/$taskId'), headers: _headers);
    _throwIfFailed(response);
    return InternshipTask.fromJson(jsonDecode(response.body));
  }

  Future<InternshipTask> createTask(Map<String, dynamic> body) async {
    final response = await http.post(
      _uri('/tasks'),
      headers: _headers,
      body: jsonEncode(body),
    );
    _throwIfFailed(response);
    return InternshipTask.fromJson(jsonDecode(response.body));
  }

  Future<InternshipTask> updateTask(
      String taskId, Map<String, dynamic> body) async {
    final response = await http.put(
      _uri('/tasks/$taskId'),
      headers: _headers,
      body: jsonEncode(body),
    );
    _throwIfFailed(response);
    return InternshipTask.fromJson(jsonDecode(response.body));
  }

  Future<void> updateStatus(String taskId, String status) async {
    final response = await http.put(
      _uri('/tasks/$taskId/status'),
      headers: _headers,
      body: jsonEncode({'status': status}),
    );
    _throwIfFailed(response);
  }

  Future<void> deleteTask(String taskId) async {
    final response =
        await http.delete(_uri('/tasks/$taskId'), headers: _headers);
    _throwIfFailed(response);
  }

  // ── Comments ─────────────────────────────────────────────────────────────────

  Future<List<TaskComment>> comments(String taskId) async {
    final response =
        await http.get(_uri('/tasks/$taskId/comments'), headers: _headers);
    _throwIfFailed(response);
    final list = jsonDecode(response.body) as List<dynamic>;
    return list.map((e) => TaskComment.fromJson(e)).toList();
  }

  Future<TaskComment> addComment(String taskId, String message) async {
    final response = await http.post(
      _uri('/tasks/$taskId/comments'),
      headers: _headers,
      body: jsonEncode({'message': message}),
    );
    _throwIfFailed(response);
    return TaskComment.fromJson(jsonDecode(response.body));
  }

  // ── Attachments ───────────────────────────────────────────────────────────────

  Future<List<TaskAttachment>> attachments(String taskId) async {
    final response =
        await http.get(_uri('/tasks/$taskId/attachments'), headers: _headers);
    _throwIfFailed(response);
    final list = jsonDecode(response.body) as List<dynamic>;
    return list.map((e) => TaskAttachment.fromJson(e)).toList();
  }

  Future<TaskAttachment> createAttachmentUpload(
      String taskId, String fileName, String contentType) async {
    final response = await http.post(
      _uri('/tasks/$taskId/attachments'),
      headers: _headers,
      body: jsonEncode({'fileName': fileName, 'contentType': contentType}),
    );
    _throwIfFailed(response);
    return TaskAttachment.fromJson(jsonDecode(response.body));
  }

  // ── Notifications ─────────────────────────────────────────────────────────────

  Future<List<NotificationItem>> notifications() async {
    final response =
        await http.get(_uri('/notifications'), headers: _headers);
    _throwIfFailed(response);
    final list = jsonDecode(response.body) as List<dynamic>;
    return list.map((e) => NotificationItem.fromJson(e)).toList();
  }

  Future<void> markNotificationRead(String notificationId) async {
    final response = await http.put(
      _uri('/notifications/$notificationId/read'),
      headers: _headers,
      body: jsonEncode({}),
    );
    _throwIfFailed(response);
  }

  Future<void> sendNotification(
      String userId, String? taskId, String title, String message) async {
    final response = await http.post(
      _uri('/notifications/send'),
      headers: _headers,
      body: jsonEncode({
        'userId': userId,
        if (taskId != null) 'taskId': taskId,
        'title': title,
        'message': message,
      }),
    );
    _throwIfFailed(response);
  }

  // ── AI Generation ─────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> generateTasks(
      Map<String, dynamic> body) async {
    final response = await http.post(
      _uri('/ai/generate-tasks'),
      headers: _headers,
      body: jsonEncode(body),
    );
    _throwIfFailed(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return (decoded['tasks'] as List<dynamic>).cast<Map<String, dynamic>>();
  }
}
