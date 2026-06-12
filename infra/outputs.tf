output "edge_api_url" {
  description = "Public base URL for the stack. POST /quote against it."
  value       = trimsuffix(aws_apigatewayv2_stage.default.invoke_url, "/")
}

output "nr_app_names" {
  description = "New Relic appName values to FACET your NRQL by."
  value = {
    edge_api    = "ccedu-${var.suffix}-edge-api"
    pricing_svc = "ccedu-${var.suffix}-pricing-svc"
  }
}

# Whether this stack ships the NR layer. If false, step 02 (diagnose from NR)
# has NO span data to work with — bootstrap's nr_layer_arn is still "none".
output "instrumented" {
  description = "True when the NR Lambda layer is attached and telemetry flows."
  # use_nr derives from an SSM parameter value, which the AWS provider blanket-
  # marks sensitive. A boolean "is telemetry on" is not a secret.
  value = nonsensitive(local.use_nr)
}

# The NR account spans land in (set by the ingest license key; account-id is the
# label). docs/02 + the MCP query this account. Surfaced so deploy can show it.
output "nr_account_id" {
  description = "New Relic account the deployed stack reports to."
  # The account id is a public label (it's in the docs); only the license key —
  # which never leaves SSM — is secret.
  value = nonsensitive(local.use_nr ? data.aws_ssm_parameter.nr_account_id.value : "none")
}
