################################################################################
# Providers
# Update the profile values to match your AWS CLI named profiles.
################################################################################

# Primary provider — account where the Agent Space lives
provider "aws" {
  region  = var.aws_region
  profile = "<YOUR_PRIMARY_PROFILE>"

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
  profile = "<YOUR_PRIMARY_PROFILE>"
}

# Source account: org management
provider "aws" {
  alias   = "management"
  region  = var.aws_region
  profile = "<YOUR_MANAGEMENT_PROFILE>"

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
  profile = "<YOUR_WORKLOADS_PROFILE>"

  default_tags {
    tags = {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "Terraform"
      auto-delete = "no"
    }
  }
}
