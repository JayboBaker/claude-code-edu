terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.60"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }
}

provider "aws" {
  region = var.region

  # Blast-radius guard: refuse to plan/apply unless the resolved credentials
  # belong to the shared Sandbox account. Catches a misconfigured profile OR
  # stray AWS_ACCESS_KEY_ID env vars pointing somewhere they shouldn't.
  allowed_account_ids = [var.sandbox_account_id]

  # Per-learner stacks are disposable. Nothing here is tagged nuke=keep, so the
  # Friday sandbox-nuke is the teardown. Only the shared SSM license-key param
  # (provisioned out-of-band) carries nuke=keep.
  default_tags {
    tags = {
      Project = "claude-code-edu"
      Stack   = "ccedu-${var.suffix}"
    }
  }
}
