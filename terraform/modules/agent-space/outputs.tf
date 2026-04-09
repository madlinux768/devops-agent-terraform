output "agent_space_id" {
  description = "The unique identifier of the Agent Space"
  value       = awscc_devopsagent_agent_space.this.agent_space_id
}

output "agent_space_arn" {
  description = "The ARN of the Agent Space"
  value       = awscc_devopsagent_agent_space.this.arn
}

output "agent_space_role_arn" {
  description = "ARN of the IAM role used by the Agent Space"
  value       = aws_iam_role.agent_space.arn
}

output "operator_role_arn" {
  description = "ARN of the operator app IAM role"
  value       = aws_iam_role.operator.arn
}
