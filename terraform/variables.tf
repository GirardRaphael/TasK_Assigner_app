variable "aws_region" {
  description = "Region AWS de deploiement."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefixe des ressources."
  type        = string
  default     = "interntask"
}

variable "bedrock_model_id" {
  description = "Modele Bedrock utilise pour generer les taches."
  type        = string
  default     = "anthropic.claude-3-haiku-20240307-v1:0"
}
