class TaskAttachment {
  const TaskAttachment({
    required this.attachmentId,
    required this.taskId,
    required this.fileName,
    required this.s3Key,
    required this.uploadedBy,
    required this.createdAt,
    this.uploadUrl,
  });

  final String attachmentId;
  final String taskId;
  final String fileName;
  final String s3Key;
  final String uploadedBy;
  final DateTime createdAt;
  final String? uploadUrl;

  factory TaskAttachment.fromJson(Map<String, dynamic> json) => TaskAttachment(
        attachmentId: json['attachmentId'] as String,
        taskId: json['taskId'] as String,
        fileName: json['fileName'] as String,
        s3Key: json['s3Key'] as String,
        uploadedBy: json['uploadedBy'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        uploadUrl: json['uploadUrl'] as String?,
      );
}
