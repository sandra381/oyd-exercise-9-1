output "log_group_name" {
  description = "Name of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.app
}

output "sns_topic_arn" {
  description = "ARN of the SNS topic used for alarm notifications"
  value       = aws_sns_topic.alerts.arn
}

output "http_5xx_alarm_name" {
  description = "Name of the HTTP 5xx error-rate alarm"
  value       = aws_cloudwatch_metric_alarm.http_5xx.alarm_name
}

output "latency_alarm_name" {
  description = "Name of the latency (TargetResponseTime) alarm"
  value       = aws_cloudwatch_metric_alarm.latency.alarm_name
}

output "estimated_charges_alarm_name" {
  description = "Name of the EstimatedCharges billing alarm (us-east-1)"
  value       = aws_cloudwatch_metric_alarm.estimated_charges.alarm_name
}

output "budget_name" {
  description = "Name of the monthly budget guard"
  value       = aws_budgets_budget.monthly.name
}
