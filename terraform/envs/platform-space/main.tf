################################################################################
# Agent Space (deployed in primary/monitoring account)
################################################################################

module "agent_space" {
  source = "../../modules/agent-space"

  name                  = var.agent_space_name
  description           = var.agent_space_description
  aws_region            = var.aws_region
  monitoring_account_id = var.monitoring_account_id
  auth_method           = var.auth_method
  idc_instance_arn      = var.idc_instance_arn
  kms_key_arn           = var.kms_key_arn
  project               = var.project
  environment           = var.environment
}

################################################################################
# Cross-Account Role — management account
################################################################################

module "cross_account_role_management" {
  source = "../../modules/cross-account-role"
  providers = {
    aws = aws.management
  }

  monitoring_account_id = var.monitoring_account_id
  agent_space_arn       = module.agent_space.agent_space_arn
  role_name             = "DOA-Secondary-${var.agent_space_name}"
  project               = var.project
  environment           = var.environment
}

module "source_assoc_management" {
  source = "../../modules/source-association"

  agent_space_id     = module.agent_space.agent_space_id
  source_account_id  = var.source_accounts["management"]
  assumable_role_arn = module.cross_account_role_management.role_arn
}

################################################################################
# Cross-Account Role — workloads account
################################################################################

module "cross_account_role_workloads" {
  source = "../../modules/cross-account-role"
  providers = {
    aws = aws.workloads
  }

  monitoring_account_id = var.monitoring_account_id
  agent_space_arn       = module.agent_space.agent_space_arn
  role_name             = "DOA-Secondary-${var.agent_space_name}"
  project               = var.project
  environment           = var.environment
}

module "source_assoc_workloads" {
  source = "../../modules/source-association"

  agent_space_id     = module.agent_space.agent_space_id
  source_account_id  = var.source_accounts["workloads"]
  assumable_role_arn = module.cross_account_role_workloads.role_arn
}
