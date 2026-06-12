output "ssm_params" {
  description = "Shared SSM parameter names the per-learner stacks read."
  value = {
    license_key = aws_ssm_parameter.nr_license.name
    account_id  = aws_ssm_parameter.nr_account_id.name
    layer_arn   = aws_ssm_parameter.nr_layer_arn.name
  }
}
