data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/../lambda/alert_handler.py"
  output_path = "${path.module}/../lambda/alert_handler.zip"
}

resource "aws_lambda_function" "alert_handler" {
  filename         = data.archive_file.lambda_zip.output_path
  function_name    = "honeypot-alert-handler"
  role             = aws_iam_role.lambda_role.arn
  handler          = "alert_handler.lambda_handler"
  runtime          = "python3.11"
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  environment {
    variables = {
      DYNAMODB_TABLE = aws_dynamodb_table.attack_log.name
    }
  }

  timeout = 30
}

resource "aws_lambda_permission" "allow_cloudwatch" {
  statement_id  = "AllowCloudWatchLogs"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.alert_handler.function_name
  principal     = "logs.amazonaws.com"
  source_arn    = "${aws_cloudwatch_log_group.ssh_logs.arn}:*"
}