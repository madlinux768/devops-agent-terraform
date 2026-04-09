################################################################################
# Cross-Account IAM Role
# Deployed into each secondary (source) account to allow the DevOps Agent
# in the monitoring account to investigate resources.
################################################################################

resource "aws_iam_role" "cross_account" {
  name = var.role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "aidevops.amazonaws.com"
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = var.monitoring_account_id
          }
          ArnLike = {
            "aws:SourceArn" = var.agent_space_arn
          }
        }
      }
    ]
  })

  tags = merge(var.tags, {
    Environment = var.environment
    Project     = var.project
    ManagedBy   = "Terraform"
  })
}

resource "aws_iam_role_policy_attachment" "managed_policy" {
  role       = aws_iam_role.cross_account.name
  policy_arn = "arn:aws:iam::aws:policy/AIDevOpsAgentAccessPolicy"
}

resource "aws_iam_role_policy" "slr" {
  name = "AllowCreateServiceLinkedRoles"
  role = aws_iam_role.cross_account.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCreateServiceLinkedRoles"
        Effect = "Allow"
        Action = ["iam:CreateServiceLinkedRole"]
        Resource = [
          "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/resource-explorer-2.amazonaws.com/AWSServiceRoleForResourceExplorer"
        ]
      }
    ]
  })
}

data "aws_caller_identity" "current" {}
