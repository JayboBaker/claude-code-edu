# Shared NR config, written once by infra/bootstrap. Reading it here means a
# learner's `make deploy` needs nothing but a SUFFIX.
data "aws_ssm_parameter" "nr_license" {
  name            = "${var.ssm_prefix}/newrelic/license-key"
  with_decryption = true
}

data "aws_ssm_parameter" "nr_account_id" {
  name = "${var.ssm_prefix}/newrelic/account-id"
}

data "aws_ssm_parameter" "nr_layer_arn" {
  name = "${var.ssm_prefix}/newrelic/layer-arn"
}

locals {
  layer_arn = data.aws_ssm_parameter.nr_layer_arn.value
  # When a real NR layer ARN is present it wraps the real handler. The "none"
  # sentinel (or empty) means deploy without NR — SSM String params can't be
  # empty, so bootstrap stores "none" until a real ARN is set.
  use_nr  = !contains(["", "none"], local.layer_arn)
  handler = local.use_nr ? "newrelic-lambda-wrapper.handler" : "handler.handler"
  nr_common_env = local.use_nr ? {
    NEW_RELIC_ACCOUNT_ID                   = data.aws_ssm_parameter.nr_account_id.value
    NEW_RELIC_LICENSE_KEY                  = data.aws_ssm_parameter.nr_license.value
    NEW_RELIC_LAMBDA_HANDLER               = "handler.handler"
    NEW_RELIC_DISTRIBUTED_TRACING_ENABLED  = "true"
    NEW_RELIC_EXTENSION_SEND_FUNCTION_LOGS = "true"
  } : {}
}

# ---- packaging --------------------------------------------------------------

data "archive_file" "edge_api" {
  type        = "zip"
  source_dir  = "${path.module}/../services/edge-api/dist"
  output_path = "${path.module}/.build/edge-api.zip"
}

data "archive_file" "pricing_svc" {
  type        = "zip"
  source_dir  = "${path.module}/../services/pricing-svc/dist"
  output_path = "${path.module}/.build/pricing-svc.zip"
}

# ---- iam --------------------------------------------------------------------

data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda" {
  name               = "ccedu-${var.suffix}-lambda"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
}

resource "aws_iam_role_policy_attachment" "basic" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# ---- pricing-svc (reached by edge-api over its own API Gateway) -------------
# Uses an HTTP API rather than a Lambda function URL: the Sandbox org SCP blocks
# public function URLs (AuthType NONE returns 403 even with a public resource
# policy), whereas API Gateway -> Lambda is allowed. The edge-api -> pricing-svc
# HTTP hop is what the New Relic distributed-trace lesson follows.

resource "aws_lambda_function" "pricing_svc" {
  function_name    = "ccedu-${var.suffix}-pricing-svc"
  role             = aws_iam_role.lambda.arn
  runtime          = "nodejs20.x"
  handler          = local.handler
  filename         = data.archive_file.pricing_svc.output_path
  source_code_hash = data.archive_file.pricing_svc.output_base64sha256
  timeout          = 10
  layers           = local.use_nr ? [local.layer_arn] : []

  environment {
    variables = merge(local.nr_common_env, {
      NEW_RELIC_APP_NAME = "ccedu-${var.suffix}-pricing-svc"
    })
  }
}

resource "aws_apigatewayv2_api" "pricing" {
  name          = "ccedu-${var.suffix}-pricing"
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_integration" "pricing" {
  api_id                 = aws_apigatewayv2_api.pricing.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.pricing_svc.invoke_arn
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "price" {
  api_id    = aws_apigatewayv2_api.pricing.id
  route_key = "POST /price"
  target    = "integrations/${aws_apigatewayv2_integration.pricing.id}"
}

resource "aws_apigatewayv2_stage" "pricing" {
  api_id      = aws_apigatewayv2_api.pricing.id
  name        = "$default"
  auto_deploy = true
}

resource "aws_lambda_permission" "pricing_apigw" {
  statement_id  = "AllowApiGwInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.pricing_svc.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.pricing.execution_arn}/*/*"
}

# ---- edge-api (public) ------------------------------------------------------

resource "aws_lambda_function" "edge_api" {
  function_name    = "ccedu-${var.suffix}-edge-api"
  role             = aws_iam_role.lambda.arn
  runtime          = "nodejs20.x"
  handler          = local.handler
  filename         = data.archive_file.edge_api.output_path
  source_code_hash = data.archive_file.edge_api.output_base64sha256
  timeout          = 10
  layers           = local.use_nr ? [local.layer_arn] : []

  environment {
    variables = merge(local.nr_common_env, {
      NEW_RELIC_APP_NAME = "ccedu-${var.suffix}-edge-api"
      PRICING_SVC_URL    = trimsuffix(aws_apigatewayv2_stage.pricing.invoke_url, "/")
    })
  }
}

resource "aws_apigatewayv2_api" "edge" {
  name          = "ccedu-${var.suffix}-edge"
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_integration" "edge" {
  api_id                 = aws_apigatewayv2_api.edge.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.edge_api.invoke_arn
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "quote" {
  api_id    = aws_apigatewayv2_api.edge.id
  route_key = "POST /quote"
  target    = "integrations/${aws_apigatewayv2_integration.edge.id}"
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.edge.id
  name        = "$default"
  auto_deploy = true
}

resource "aws_lambda_permission" "edge_apigw" {
  statement_id  = "AllowApiGwInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.edge_api.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.edge.execution_arn}/*/*"
}

# NOTE: v1 serves on the raw API Gateway invoke URL — no custom domain, cert, or
# Cloudflare record. New Relic and the traffic generator don't care about the
# hostname, and dropping the domain removes the wildcard-cert + per-suffix-CNAME
# hosting burden. A pretty ccedu-<suffix>.theatgdigital.com is a later add.
