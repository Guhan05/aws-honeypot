resource "aws_cloudwatch_log_group" "ssh_logs" {
  name              = "honeypot-ssh-logs"
  retention_in_days = 30
}

resource "aws_cloudwatch_log_metric_filter" "ssh_brute_force" {
  name           = "SSHFailedLogins"
  log_group_name = aws_cloudwatch_log_group.ssh_logs.name
  pattern        = "Failed password"

  metric_transformation {
    name      = "SSHFailedLoginCount"
    namespace = "HoneypotMetrics"
    value     = "1"
  }
}

resource "aws_cloudwatch_log_metric_filter" "invalid_user" {
  name           = "InvalidUserAttempts"
  log_group_name = aws_cloudwatch_log_group.ssh_logs.name
  pattern        = "Invalid user"

  metric_transformation {
    name      = "InvalidUserCount"
    namespace = "HoneypotMetrics"
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "ssh_brute_force_alarm" {
  alarm_name          = "honeypot-ssh-brute-force"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "SSHFailedLoginCount"
  namespace           = "HoneypotMetrics"
  period              = 300
  statistic           = "Sum"
  threshold           = 5
  alarm_description   = "SSH brute force detected"
  alarm_actions       = [aws_sns_topic.honeypot_alerts.arn]
  treat_missing_data  = "notBreaching"
}

resource "aws_cloudwatch_log_subscription_filter" "to_lambda" {
  name            = "honeypot-to-lambda"
  log_group_name  = aws_cloudwatch_log_group.ssh_logs.name
  filter_pattern  = "" # Forward SSH auth logs; the handler selects failed/invalid-user events
  destination_arn = aws_lambda_function.alert_handler.arn
  depends_on      = [aws_lambda_permission.allow_cloudwatch]
}