variable "aws_region" {
  description = "AWS region for the state backend resources"
  type        = string
  default     = "us-west-2"
}

variable "aws_profile" {
  description = "AWS CLI profile for the primary account"
  type        = string
}

variable "project" {
  description = "Project name used for tagging"
  type        = string
  default     = "devops-agent"
}

variable "environment" {
  description = "Environment name used for tagging"
  type        = string
  default     = "prod"
}
