output "log_group_name" {
  description = "Name of the CloudWatch log group created for FinAPI"
  value       = module.observability.log_group_name
}

output "sns_topic_arn" {
  description = "ARN of the SNS topic used for alarm notifications"
  value       = module.observability.sns_topic_arn
}

output "http_5xx_alarm_name" {
  description = "Name of the HTTP 5xx error-rate alarm"
  value       = module.observability.http_5xx_alarm_name
}

output "latency_alarm_name" {
  description = "Name of the target response time (latency) alarm"
  value       = module.observability.latency_alarm_name
}

output "estimated_charges_alarm_name" {
  description = "Name of the EstimatedCharges billing alarm (us-east-1)"
  value       = module.observability.estimated_charges_alarm_name
}

output "budget_name" {
  description = "Name of the monthly budget guard"
  value       = module.observability.budget_name
}