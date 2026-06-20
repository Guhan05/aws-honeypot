resource "aws_sns_topic" "honeypot_alerts" {
  name = "honeypot-attack-alerts"
}

resource "aws_sns_topic_subscription" "email_alert" {
  topic_arn = aws_sns_topic.honeypot_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}