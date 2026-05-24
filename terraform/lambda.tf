data "archive_file" "api_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda"
  output_path = "${path.module}/build/api.zip"
}

resource "aws_lambda_function" "api" {
  function_name    = "${var.project_name}-api"
  role             = aws_iam_role.lambda_exec.arn
  handler          = "api/index.handler"
  runtime          = "nodejs20.x"
  filename         = data.archive_file.api_zip.output_path
  source_code_hash = data.archive_file.api_zip.output_base64sha256
  timeout          = 30

  environment {
    variables = {
      USERS_TABLE         = aws_dynamodb_table.users.name
      TASKS_TABLE         = aws_dynamodb_table.tasks.name
      COMMENTS_TABLE      = aws_dynamodb_table.comments.name
      ATTACHMENTS_TABLE   = aws_dynamodb_table.attachments.name
      NOTIFICATIONS_TABLE = aws_dynamodb_table.notifications.name
      ATTACHMENTS_BUCKET  = aws_s3_bucket.attachments.bucket
      SNS_TOPIC_ARN       = aws_sns_topic.notifications.arn
      BEDROCK_MODEL_ID    = var.bedrock_model_id
    }
  }

  depends_on = [aws_cloudwatch_log_group.api]
}
