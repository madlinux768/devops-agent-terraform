variable "agent_space_id" {
  description = "ID of the Agent Space to associate the source account with"
  type        = string
}

variable "source_account_id" {
  description = "AWS account ID of the source (secondary) account"
  type        = string
}

variable "assumable_role_arn" {
  description = "ARN of the cross-account IAM role in the source account"
  type        = string
}
