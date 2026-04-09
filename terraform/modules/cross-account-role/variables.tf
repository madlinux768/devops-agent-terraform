variable "monitoring_account_id" {
  description = "AWS account ID of the monitoring (primary) account"
  type        = string
}

variable "agent_space_arn" {
  description = "ARN of the Agent Space in the monitoring account"
  type        = string
}

variable "role_name" {
  description = "Name for the cross-account IAM role. Must be unique per account when multiple agent spaces monitor the same account."
  type        = string

  validation {
    condition     = length(var.role_name) <= 64
    error_message = "IAM role name must be 64 characters or fewer."
  }
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}

variable "project" {
  description = "Project name used for tagging"
  type        = string
}

variable "environment" {
  description = "Environment name (e.g., dev, staging, prod)"
  type        = string
}
