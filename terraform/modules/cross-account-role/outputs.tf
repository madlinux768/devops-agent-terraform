output "role_arn" {
  description = "ARN of the cross-account IAM role"
  value       = aws_iam_role.cross_account.arn
}

output "role_name" {
  description = "Name of the cross-account IAM role"
  value       = aws_iam_role.cross_account.name
}
