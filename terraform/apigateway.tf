# Lambda function to read from DynamoDB and serve to dashboard
data "archive_file" "api_lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/../lambda/api_handler.py"
  output_path = "${path.module}/../lambda/api_handler.zip"
}

resource "aws_lambda_function" "api_handler" {
  filename         = data.archive_file.api_lambda_zip.output_path
  function_name    = "honeypot-api-handler"
  role             = aws_iam_role.lambda_role.arn
  handler          = "api_handler.lambda_handler"
  runtime          = "python3.11"
  source_code_hash = data.archive_file.api_lambda_zip.output_base64sha256

  environment {
    variables = {
      DYNAMODB_TABLE = aws_dynamodb_table.attack_log.name
    }
  }

  timeout = 30
}

# API Gateway REST API
resource "aws_api_gateway_rest_api" "honeypot_api" {
  name        = "honeypot-attack-api"
  description = "API to serve honeypot attack data to dashboard"
}

# /attacks resource
resource "aws_api_gateway_resource" "attacks" {
  rest_api_id = aws_api_gateway_rest_api.honeypot_api.id
  parent_id   = aws_api_gateway_rest_api.honeypot_api.root_resource_id
  path_part   = "attacks"
}

# GET method on /attacks
resource "aws_api_gateway_method" "get_attacks" {
  rest_api_id   = aws_api_gateway_rest_api.honeypot_api.id
  resource_id   = aws_api_gateway_resource.attacks.id
  http_method   = "GET"
  authorization = "NONE"
}

# OPTIONS method for CORS preflight
resource "aws_api_gateway_method" "options_attacks" {
  rest_api_id   = aws_api_gateway_rest_api.honeypot_api.id
  resource_id   = aws_api_gateway_resource.attacks.id
  http_method   = "OPTIONS"
  authorization = "NONE"
}

# Connect GET /attacks to Lambda
resource "aws_api_gateway_integration" "lambda_integration" {
  rest_api_id             = aws_api_gateway_rest_api.honeypot_api.id
  resource_id             = aws_api_gateway_resource.attacks.id
  http_method             = aws_api_gateway_method.get_attacks.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.api_handler.invoke_arn
}

# Connect OPTIONS /attacks to Lambda
resource "aws_api_gateway_integration" "options_integration" {
  rest_api_id             = aws_api_gateway_rest_api.honeypot_api.id
  resource_id             = aws_api_gateway_resource.attacks.id
  http_method             = aws_api_gateway_method.options_attacks.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.api_handler.invoke_arn
}

# Deploy the API
resource "aws_api_gateway_deployment" "honeypot_deployment" {
  rest_api_id = aws_api_gateway_rest_api.honeypot_api.id

  depends_on = [
    aws_api_gateway_integration.lambda_integration,
    aws_api_gateway_integration.options_integration
  ]

  # Force redeploy when integrations change
  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_integration.lambda_integration,
      aws_api_gateway_integration.options_integration
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }
}

# prod stage
resource "aws_api_gateway_stage" "prod" {
  deployment_id = aws_api_gateway_deployment.honeypot_deployment.id
  rest_api_id   = aws_api_gateway_rest_api.honeypot_api.id
  stage_name    = "prod"
}

# Allow API Gateway to invoke Lambda
resource "aws_lambda_permission" "allow_api_gateway" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.api_handler.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.honeypot_api.execution_arn}/*/*"
}