terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.60"
    }
  }
}

provider "aws" {
  region = var.region

  # Long-lived shared scaffolding for every per-learner stack. Tagged so it
  # SURVIVES the Friday sandbox-nuke (unlike the disposable per-learner stacks).
  default_tags {
    tags = {
      Project = "claude-code-edu"
      nuke    = "keep"
    }
  }
}
