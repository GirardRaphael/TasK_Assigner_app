resource "aws_dynamodb_table" "users" {
  name         = "${var.project_name}-users"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "userId"

  attribute {
    name = "userId"
    type = "S"
  }
}

resource "aws_dynamodb_table" "tasks" {
  name         = "${var.project_name}-tasks"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "taskId"

  attribute {
    name = "taskId"
    type = "S"
  }

  attribute {
    name = "assignedTo"
    type = "S"
  }

  attribute {
    name = "createdBy"
    type = "S"
  }

  global_secondary_index {
    name            = "assignedTo-index"
    hash_key        = "assignedTo"
    projection_type = "ALL"
  }

  global_secondary_index {
    name            = "createdBy-index"
    hash_key        = "createdBy"
    projection_type = "ALL"
  }
}

resource "aws_dynamodb_table" "comments" {
  name         = "${var.project_name}-comments"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "commentId"

  attribute {
    name = "commentId"
    type = "S"
  }

  attribute {
    name = "taskId"
    type = "S"
  }

  global_secondary_index {
    name            = "taskId-index"
    hash_key        = "taskId"
    projection_type = "ALL"
  }
}

resource "aws_dynamodb_table" "attachments" {
  name         = "${var.project_name}-attachments"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "attachmentId"

  attribute {
    name = "attachmentId"
    type = "S"
  }

  attribute {
    name = "taskId"
    type = "S"
  }

  global_secondary_index {
    name            = "taskId-index"
    hash_key        = "taskId"
    projection_type = "ALL"
  }
}

resource "aws_dynamodb_table" "notifications" {
  name         = "${var.project_name}-notifications"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "notificationId"

  attribute {
    name = "notificationId"
    type = "S"
  }

  attribute {
    name = "userId"
    type = "S"
  }

  global_secondary_index {
    name            = "userId-index"
    hash_key        = "userId"
    projection_type = "ALL"
  }
}
