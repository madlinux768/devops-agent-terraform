# AWS DevOps Agent — Terraform Deployment

Modular Terraform project for deploying AWS DevOps Agent spaces across an AWS Organization.

## Structure

```
terraform/
├── bootstrap/                # One-time: S3 state bucket + DynamoDB lock table
├── modules/
│   ├── agent-space/          # Agent Space + IAM roles + operator app + monitor association
│   ├── cross-account-role/   # IAM role deployed into each secondary account
│   ├── source-association/   # Links a secondary account to an agent space
│   └── vended-logs/          # CloudWatch vended log delivery (not used — see Logging section)
└── envs/
    └── platform-space/       # Example: Platform team agent space
```

## Prerequisites

- Terraform >= 1.0
- AWS CLI v2 configured with named profiles for each account
- S3 bucket + DynamoDB table for remote state (created via `bootstrap/`)

## Supported Regions

us-east-1, us-west-2, ap-southeast-2, ap-northeast-1, eu-central-1, eu-west-1

## Providers

| Provider | Version | Purpose |
|----------|---------|---------|
| hashicorp/aws | >= 5.0 | IAM roles, CloudWatch log groups |
| hashicorp/awscc | >= 1.0 | DevOps Agent resources (agent_space, association) |
| hashicorp/time | >= 0.9 | IAM propagation delay |

## Bootstrap (one-time setup)

Create the S3 state bucket and DynamoDB lock table in your primary account:

```bash
cd terraform/bootstrap
terraform init
terraform apply
```

This uses local state intentionally. Run once, then leave it alone.

## Deploying an Agent Space

### 1. Create the env folder

Copy an existing env folder:

```bash
cp -r envs/platform-space envs/my-new-space
```

### 2. Configure backend.tf

Set a unique state key:

```hcl
terraform {
  backend "s3" {
    bucket         = "devops-agent-terraform-state-<ACCOUNT_ID>"
    key            = "my-new-space/terraform.tfstate"   # unique per space
    region         = "us-west-2"
    dynamodb_table = "devops-agent-terraform-locks"
    encrypt        = true
    profile        = "<YOUR_PRIMARY_PROFILE>"
  }
}
```

### 3. Configure provider.tf

Set up provider aliases for each account the space will monitor:

```hcl
provider "aws" {
  region  = var.aws_region
  profile = "<YOUR_PRIMARY_PROFILE>"     # primary account
}

provider "awscc" {
  region  = var.aws_region
  profile = "<YOUR_PRIMARY_PROFILE>"
}

provider "aws" {
  alias   = "management"
  region  = var.aws_region
  profile = "<YOUR_MANAGEMENT_PROFILE>"  # secondary account
}
```

### 4. Configure terraform.tfvars

```hcl
aws_region            = "us-west-2"
monitoring_account_id = "<PRIMARY_ACCOUNT_ID>"
project               = "devops-agent"
environment           = "prod"

agent_space_name        = "MyTeam"
agent_space_description = "DevOps Agent Space for my team"

# Authentication: "iam" for quick setup, "idc" for production (SSO)
auth_method      = "idc"
idc_instance_arn = "arn:aws:sso:::instance/ssoins-XXXXXXXXXXXXXXXXX"

source_accounts = {
  management = "<MANAGEMENT_ACCOUNT_ID>"
  workloads  = "<WORKLOADS_ACCOUNT_ID>"
}
```

### 5. Configure main.tf

Wire up cross-account roles and source associations for each secondary account.
The role name must include the agent space name to avoid collisions:

```hcl
module "cross_account_role_management" {
  source = "../../modules/cross-account-role"
  providers = { aws = aws.management }

  monitoring_account_id = var.monitoring_account_id
  agent_space_arn       = module.agent_space.agent_space_arn
  role_name             = "DOA-Secondary-${var.agent_space_name}"
  project               = var.project
  environment           = var.environment
}
```

### 6. Deploy

```bash
cd envs/my-new-space
terraform init
terraform plan
terraform apply
```

### 7. Validate source associations (required)

After the first deploy, source account associations will show as `pending-confirmation`.
Run this to validate them:

```bash
aws devops-agent validate-aws-associations \
  --agent-space-id <AGENT_SPACE_ID> \
  --region us-west-2 \
  --profile dev
```

Verify they moved to `valid`:

```bash
aws devops-agent list-associations \
  --agent-space-id <AGENT_SPACE_ID> \
  --region us-west-2 \
  --profile dev \
  --query 'associations[].{account:configuration.aws.accountId||configuration.sourceAws.accountId,status:status}'
```

## Modules

### agent-space

Creates the core agent space infrastructure in the primary account:
- Agent Space IAM role with `AIDevOpsAgentAccessPolicy`
- Operator app IAM role with `AIDevOpsOperatorAppAccessPolicy`
- Agent Space resource with operator app (IAM or IDC auth)
- Monitor association for the primary account
- 30-second IAM propagation delay before agent space creation

The `name` variable is validated to 30 characters max to keep IAM role names under the 64-character limit.

### cross-account-role

Deploys into a secondary account via provider alias:
- IAM role trusted by `aidevops.amazonaws.com`, scoped to a specific agent space ARN
- `AIDevOpsAgentAccessPolicy` managed policy
- Inline policy for Resource Explorer service-linked role creation

The `role_name` variable is validated to 64 characters max (IAM limit).

### source-association

Creates a `source_aws` association linking a secondary account to an agent space.
Runs in the primary account (no provider alias needed).

### vended-logs

CloudWatch vended log delivery pipeline (delivery source → destination → delivery).
**Not currently used** — see Logging section below.

## IAM Role Naming

Each agent space creates uniquely named roles to avoid collisions when multiple spaces monitor the same accounts:

| Role | Account | Naming Pattern |
|------|---------|----------------|
| Agent Space role | Primary | `DevOpsAgentRole-AgentSpace-{SpaceName}` |
| Operator role | Primary | `DevOpsAgentRole-WebappAdmin-{SpaceName}` |
| Cross-account role | Each secondary | `DOA-Secondary-{SpaceName}` |

IAM role names have a 64-character maximum. The agent space name is capped at 30 characters to stay within this limit.

## Multi-Space Isolation

Each agent space env has its own:
- Terraform state file (unique S3 key)
- IAM roles (name-suffixed with space name)
- Agent space resource and associations

Deploying or destroying one space has zero impact on others.

## Logging

Vended log delivery for DevOps Agent requires calling `AllowVendedLogDeliveryForResource`,
which currently only works through the AWS console session context. CLI calls fail with
`AccessDeniedException` even with `AdministratorAccess`.

**Configure logging through the DevOps Agent console:**

1. Open the agent space in the console → Configuration tab → Configure logging
2. For service-level logs: Settings page → Capability Providers → Logs tab
3. Use log groups under `/aws/vendedlogs/` prefix (auto-created by the console)
4. Select JSON output format for structured logs

The `vended-logs` module exists in the codebase for future use if the API becomes CLI-accessible.

## Teardown

```bash
# Destroy the agent space and all associated resources
cd envs/platform-space
terraform destroy

# (Optional) Destroy the bootstrap — only if removing everything
cd bootstrap
terraform destroy
```

Note: Console-configured log deliveries are not managed by Terraform and must be
deleted separately through the console or CloudWatch Logs CLI.
