variable "aws_region" {
  description = "AWS region for the Agent Space"
  type        = string
}

variable "monitoring_account_id" {
  description = "AWS account ID of the monitoring (primary) account"
  type        = string
}

variable "project" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "agent_space_name" {
  description = "Name for the Agent Space"
  type        = string
}

variable "agent_space_description" {
  description = "Description for the Agent Space"
  type        = string
  default     = ""
}

variable "auth_method" {
  description = "Authentication method: 'iam' or 'idc'"
  type        = string
  default     = "iam"
}

variable "idc_instance_arn" {
  description = "IAM Identity Center instance ARN (required when auth_method is 'idc')"
  type        = string
  default     = null
}

variable "kms_key_arn" {
  description = "Optional KMS key ARN for encryption"
  type        = string
  default     = null
}

variable "source_accounts" {
  description = "Map of source accounts to associate. Key is a friendly name, value is the account ID."
  type        = map(string)
  default     = {}
}

variable "aws_profiles" {
  description = "Map of AWS CLI profile names. Keys: primary, management, workloads."
  type        = map(string)
}
