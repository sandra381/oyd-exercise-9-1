variable "alb_arn_suffix" {
  description = "ARN suffix of the ALB"
  type        = string
}

variable "notification_email" {
  description = "Email for SNS alerts"
  type        = string
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  default     = 14
}

variable "monthly_budget_usd" {
  description = "Monthly budget limit in USD"
  type        = number
}

variable "estimated_charges_threshold" {
  description = "Threshold for EstimatedCharges alarm in USD"
  type        = number
}

variable "aws_region" {
  description = "AWS region (used if needed)"
  type        = string
}