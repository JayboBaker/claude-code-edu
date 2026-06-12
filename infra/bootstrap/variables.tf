variable "region" {
  type    = string
  default = "eu-west-2"
}

variable "ssm_prefix" {
  type        = string
  default     = "/cc-edu"
  description = "Prefix for the shared SSM parameters the per-learner stacks read."
}

variable "nr_account_id" {
  type        = string
  default     = "4102417"
  description = "New Relic account id (ATG EU)."
}

variable "nr_layer_arn" {
  type        = string
  default     = "arn:aws:lambda:eu-west-2:451483290750:layer:NewRelicNodeJS20X:125"
  description = <<-EOT
    New Relic Node.js 20 Lambda layer ARN for eu-west-2 (NewRelicNodeJS20X).
    This is a PUBLIC New Relic-published layer (account 451483290750), not a
    secret — committing it keeps stacks instrumented-by-default, which step 02
    (diagnose from NR) depends on. Set "none" only to deliberately deploy
    WITHOUT instrumentation. Bump the version as NR publishes newer layers:
    https://layers.newrelic-external.com/.
  EOT
}
