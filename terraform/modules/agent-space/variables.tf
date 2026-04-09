variable "name" {
  description = "Name of the Agent Space"
  type        = string

  validation {
    condition     = length(var.name) <= 30
    error_message = "Agent Space name must be 30 characters or fewer to stay within IAM role name limits (64 chars max)."
  }
}

variable "description" {
  description = "Description of the Agent Space"
  type        = string
  default     = ""
}

variable "aws_region" {
  description = "AWS region for the Agent Space (must be a supported region)"
  type        = string

  validation {
    condition     = contains(["us-east-1", "us-west-2", "ap-southeast-2", "ap-northeast-1", "eu-central-1", "eu-west-1"], var.aws_region)
    error_message = "AWS DevOps Agent is only available in: us-east-1, us-west-2, ap-southeast-2, ap-northeast-1, eu-central-1, eu-west-1."
  }
}

variable "monitoring_account_id" {
  description = "AWS account ID of the monitoring (primary) account"
  type        = string
}

variable "kms_key_arn" {
  description = "Optional KMS key ARN for encryption. If not set, AWS managed keys are used."
  type        = string
  default     = null
}

variable "auth_method" {
  description = "Authentication method for the operator app: 'iam' or 'idc'"
  type        = string
  default     = "iam"

  validation {
    condition     = contains(["iam", "idc"], var.auth_method)
    error_message = "auth_method must be 'iam' or 'idc'."
  }
}

variable "idc_instance_arn" {
  description = "IAM Identity Center instance ARN (required when auth_method is 'idc')"
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}

variable "project" {
  description = "Project name used for tagging and naming"
  type        = string
}

variable "environment" {
  description = "Environment name (e.g., dev, staging, prod)"
  type        = string
}
