################################################################################
# Providers
################################################################################

# Primary provider — account where the Agent Space lives
provider "aws" {
  region  = var.aws_region
  profile = var.aws_profiles["primary"]

  default_tags {
    tags = {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "Terraform"
      auto-delete = "no"
    }
  }
}

provider "awscc" {
  region  = var.aws_region
  profile = var.aws_profiles["primary"]
}

# Source account: org management
provider "aws" {
  alias   = "management"
  region  = var.aws_region
  profile = var.aws_profiles["management"]

  default_tags {
    tags = {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "Terraform"
      auto-delete = "no"
    }
  }
}

# Source account: workloads
provider "aws" {
  alias   = "workloads"
  region  = var.aws_region
  profile = var.aws_profiles["workloads"]

  default_tags {
    tags = {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "Terraform"
      auto-delete = "no"
    }
  }
}
