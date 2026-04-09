output "agent_space_id" {
  description = "The Agent Space ID"
  value       = module.agent_space.agent_space_id
}

output "agent_space_arn" {
  description = "The Agent Space ARN"
  value       = module.agent_space.agent_space_arn
}

output "agent_space_role_arn" {
  description = "The Agent Space IAM role ARN"
  value       = module.agent_space.agent_space_role_arn
}

output "operator_role_arn" {
  description = "The operator app IAM role ARN"
  value       = module.agent_space.operator_role_arn
}
