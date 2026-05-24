class TaskComment {
  const TaskComment({
    required this.commentId,
    required this.taskId,
    required this.authorId,
    required this.message,
    required this.createdAt,
  });

  final String commentId;
  final String taskId;
  final String authorId;
  final String message;
  final DateTime createdAt;

  factory TaskComment.fromJson(Map<String, dynamic> json) => TaskComment(
        commentId: json['commentId'] as String,
        taskId: json['taskId'] as String,
        authorId: json['authorId'] as String,
        message: json['message'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
