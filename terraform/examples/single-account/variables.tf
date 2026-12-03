variable "name_prefix" {
  description = "Prefix for every resource name."
  type        = string
  default     = "cost"
}

variable "monthly_limit_usd" {
  description = "What this account should spend in a month, in USD."
  type        = number
}

variable "alert_emails" {
  description = "Who gets alerts. Each address must confirm the SNS subscription email before it receives anything."
  type        = list(string)
}

variable "exclude_credits" {
  description = "Budget spend before AWS credits. Keep true while on credits."
  type        = bool
  default     = true
}

variable "service_budgets" {
  description = "Optional per-service budgets; see the budgets module."
  type = map(object({
    service           = string
    monthly_limit_usd = number
  }))
  default = {}
}

variable "anomaly_threshold_usd" {
  description = "Alert on anomalies with at least this much cost impact, in USD."
  type        = number
  default     = 100
}

variable "existing_anomaly_monitor_arns" {
  description = "If AWS already created an AWS services monitor in this account, its ARN. When set, no new services monitor is created."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Default tags for every resource."
  type        = map(string)
  default = {
    "managed-by" = "terraform"
    "repo"       = "aws-cost-guardrails"
  }
}
