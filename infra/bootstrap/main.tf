# Shared New Relic config the per-learner stacks read at deploy time. Bootstrap
# is the single source of NR truth, so `make deploy` needs nothing but a SUFFIX.

# Ingest license key the deployed Lambdas use to SEND telemetry.
#
# Created as an empty placeholder; the REAL value is set out-of-band so the
# secret never lives in Terraform code or state:
#
#   aws ssm put-parameter --name /cc-edu/newrelic/license-key \
#     --type SecureString --value "<NR ingest key>" --overwrite
#
# (This is the INGEST key — distinct from each learner's personal NRAK query
# key for the MCP.)
resource "aws_ssm_parameter" "nr_license" {
  name  = "${var.ssm_prefix}/newrelic/license-key"
  type  = "SecureString"
  value = "PLACEHOLDER-set-via-cli"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "nr_account_id" {
  name  = "${var.ssm_prefix}/newrelic/account-id"
  type  = "String"
  value = var.nr_account_id
}

resource "aws_ssm_parameter" "nr_layer_arn" {
  name  = "${var.ssm_prefix}/newrelic/layer-arn"
  type  = "String"
  value = var.nr_layer_arn
}
