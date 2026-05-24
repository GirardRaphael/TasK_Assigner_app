class NotificationItem {
  const NotificationItem({
    required this.notificationId,
    required this.userId,
    this.taskId,
    required this.title,
    required this.message,
    required this.status,
    required this.createdAt,
  });

  final String notificationId;
  final String userId;
  final String? taskId;
  final String title;
  final String message;
  final String status;
  final DateTime createdAt;

  bool get isUnread => status == 'unread';

  factory NotificationItem.fromJson(Map<String, dynamic> json) =>
      NotificationItem(
        notificationId: json['notificationId'] as String,
        userId: json['userId'] as String,
        taskId: json['taskId'] as String?,
        title: json['title'] as String,
        message: json['message'] as String,
        status: json['status'] as String? ?? 'unread',
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
