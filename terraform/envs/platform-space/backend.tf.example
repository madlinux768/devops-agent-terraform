terraform {
  backend "s3" {
    bucket         = "devops-agent-terraform-state-<ACCOUNT_ID>"
    key            = "platform-space/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "devops-agent-terraform-locks"
    encrypt        = true
    profile        = "<YOUR_PRIMARY_PROFILE>"
  }
}
