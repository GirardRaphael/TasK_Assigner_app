output "cognito_user_pool_id" {
  value = aws_cognito_user_pool.main.id
}

output "cognito_user_pool_client_id" {
  value = aws_cognito_user_pool_client.flutter.id
}

output "api_gateway_url" {
  value = aws_api_gateway_stage.prod.invoke_url
}

output "tasks_table_name" {
  value = aws_dynamodb_table.tasks.name
}

output "attachments_bucket_name" {
  value = aws_s3_bucket.attachments.bucket
}

output "sns_topic_arn" {
  value = aws_sns_topic.notifications.arn
}
