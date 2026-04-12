################################################################################
# Agent Space IAM Role
# Assumed by the DevOps Agent service to investigate resources
################################################################################

resource "aws_iam_role" "agent_space" {
  name = "DevOpsAgentRole-AgentSpace-${var.name}"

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
            "aws:SourceArn" = "arn:aws:aidevops:${var.aws_region}:${var.monitoring_account_id}:agentspace/*"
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

resource "aws_iam_role_policy_attachment" "agent_space_managed" {
  role       = aws_iam_role.agent_space.name
  policy_arn = "arn:aws:iam::aws:policy/AIDevOpsAgentAccessPolicy"
}

resource "aws_iam_role_policy" "agent_space_slr" {
  name = "AllowCreateServiceLinkedRoles"
  role = aws_iam_role.agent_space.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCreateServiceLinkedRoles"
        Effect = "Allow"
        Action = ["iam:CreateServiceLinkedRole"]
        Resource = [
          "arn:aws:iam::${var.monitoring_account_id}:role/aws-service-role/resource-explorer-2.amazonaws.com/AWSServiceRoleForResourceExplorer"
        ]
      }
    ]
  })
}

################################################################################
# Operator App IAM Role
# Used by the Web App for operator access
################################################################################

resource "aws_iam_role" "operator" {
  name = "DevOpsAgentRole-WebappAdmin-${var.name}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat([
      {
        Effect = "Allow"
        Principal = {
          Service = "aidevops.amazonaws.com"
        }
        Action = ["sts:AssumeRole", "sts:TagSession"]
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = var.monitoring_account_id
          }
          ArnLike = {
            "aws:SourceArn" = "arn:aws:aidevops:${var.aws_region}:${var.monitoring_account_id}:agentspace/*"
          }
        }
      }
      ], var.auth_method == "idc" ? [
      {
        Sid    = "TrustedIdentityPropagation"
        Effect = "Allow"
        Principal = {
          Service = "aidevops.amazonaws.com"
        }
        Action = "sts:SetContext"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = var.monitoring_account_id
          }
          ArnLike = {
            "aws:SourceArn" = "arn:aws:aidevops:${var.aws_region}:${var.monitoring_account_id}:agentspace/*"
          }
          "ForAllValues:ArnEquals" = {
            "sts:RequestContextProviders" = [
              "arn:aws:iam::aws:contextProvider/IdentityCenter"
            ]
          }
          Null = {
            "sts:RequestContextProviders" = "false"
          }
        }
      }
    ] : [])
  })

  tags = merge(var.tags, {
    Environment = var.environment
    Project     = var.project
    ManagedBy   = "Terraform"
  })
}

resource "aws_iam_role_policy_attachment" "operator_managed" {
  role       = aws_iam_role.operator.name
  policy_arn = "arn:aws:iam::aws:policy/AIDevOpsOperatorAppAccessPolicy"
}

################################################################################
# IDC Operator Inline Policy (required for GA IDC auth)
################################################################################

resource "aws_iam_role_policy" "operator_idc" {
  count = var.auth_method == "idc" ? 1 : 0
  name  = "AllowDevOpsAgentIDCAccess"
  role  = aws_iam_role.operator.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowDevOpsAgentSSOAccess"
        Effect = "Allow"
        Action = [
          "sso:ListInstances",
          "sso:DescribeInstance"
        ]
        Resource = "*"
      },
      {
        Sid    = "AllowDevOpsAgentIDCUserAccess"
        Effect = "Allow"
        Action = "identitystore:DescribeUser"
        Resource = [
          "arn:aws:identitystore::${var.monitoring_account_id}:identitystore/*",
          "arn:aws:identitystore:::user/*"
        ]
      }
    ]
  })
}

################################################################################
# Wait for IAM propagation before creating the Agent Space
################################################################################

resource "time_sleep" "iam_propagation" {
  depends_on      = [aws_iam_role_policy_attachment.agent_space_managed, aws_iam_role_policy_attachment.operator_managed]
  create_duration = "30s"
}

################################################################################
# Agent Space
################################################################################

resource "awscc_devopsagent_agent_space" "this" {
  depends_on = [time_sleep.iam_propagation]

  name        = var.name
  description = var.description
  kms_key_arn = var.kms_key_arn

  operator_app = var.auth_method == "iam" ? {
    iam = {
      operator_app_role_arn = aws_iam_role.operator.arn
    }
    } : {
    idc = {
      idc_instance_arn      = var.idc_instance_arn
      operator_app_role_arn = aws_iam_role.operator.arn
    }
  }

  tags = [
    for k, v in merge(var.tags, {
      Environment = var.environment
      Project     = var.project
      ManagedBy   = "Terraform"
    }) : { key = k, value = v }
  ]
}

################################################################################
# Monitor Association (primary account)
################################################################################

resource "awscc_devopsagent_association" "monitor" {
  agent_space_id = awscc_devopsagent_agent_space.this.agent_space_id
  service_id     = "aws"

  configuration = {
    aws = {
      assumable_role_arn = aws_iam_role.agent_space.arn
      account_id         = var.monitoring_account_id
      account_type       = "monitor"
    }
  }
}
