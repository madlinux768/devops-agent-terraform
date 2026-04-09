variable "name_prefix" {
  description = "Prefix for naming log delivery resources"
  type        = string
}

variable "resource_arn" {
  description = "ARN of the DevOps Agent resource (agent space ARN or service ARN)"
  type        = string
}

variable "log_group_retention_days" {
  description = "CloudWatch log group retention in days"
  type        = number
  default     = 90
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}
