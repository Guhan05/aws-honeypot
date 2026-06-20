output "honeypot_ip" {
  value = aws_instance.honeypot.public_ip
}

output "dynamodb_table" {
  value = aws_dynamodb_table.attack_log.name
}

output "sns_topic_arn" {
  value = aws_sns_topic.honeypot_alerts.arn
}

output "api_gateway_url" {
  value       = "https://${aws_api_gateway_rest_api.honeypot_api.id}.execute-api.${var.aws_region}.amazonaws.com/prod/attacks"
  description = "API Gateway URL for dashboard"
}