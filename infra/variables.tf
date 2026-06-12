variable "suffix" {
  type        = string
  description = "Per-learner stack suffix (e.g. your initials). Names everything ccedu-<suffix>."
}

variable "region" {
  type        = string
  default     = "eu-west-2"
  description = "AWS region. eu-west-2 matches the ATG New Relic EU account."
}

variable "sandbox_account_id" {
  type        = string
  default     = "582962404261"
  description = <<-EOT
    The shared ATG Sandbox account. Used as the provider's allowed_account_ids
    so an apply HARD-FAILS against any other account — even if credentials were
    picked up from AWS_ACCESS_KEY_ID env vars (which outrank AWS_PROFILE) rather
    than the sandbox SSO profile. This is the real blast-radius guard.
  EOT
}

variable "ssm_prefix" {
  type        = string
  default     = "/cc-edu"
  description = "Prefix for the shared NR parameters written by infra/bootstrap."
}
