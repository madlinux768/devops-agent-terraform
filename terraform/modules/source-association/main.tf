################################################################################
# Source AWS Association
# Links a secondary account to an Agent Space for cross-account monitoring
################################################################################

resource "awscc_devopsagent_association" "source" {
  agent_space_id = var.agent_space_id
  service_id     = "aws"

  configuration = {
    source_aws = {
      account_id         = var.source_account_id
      account_type       = "source"
      assumable_role_arn = var.assumable_role_arn
    }
  }
}
