variable "name_prefix" {
  description = "Prefix for every resource name."
  type        = string
  default     = "cost"
}

variable "organization_monthly_limit_usd" {
  description = "What the whole organization should spend in a month, in USD."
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

variable "account_budgets" {
  description = "One monthly budget per member account, keyed by a short name."
  type = map(object({
    account_id        = string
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
  description = "If AWS already created an AWS services monitor, its ARN. When set, no new services monitor is created."
  type        = list(string)
  default     = []
}

variable "account_anomaly_monitors" {
  description = "Accounts to give their own anomaly baseline, keyed by a short name, up to 10 account IDs each."
  type        = map(list(string))
  default     = {}
}

variable "required_tags" {
  description = "Required tags for the tag policy; see the tagging module."
  type = map(object({
    allowed_values    = optional(list(string))
    enforced_for      = optional(list(string), [])
    require_on_create = optional(bool, true)
  }))
  default = {
    "environment" = { allowed_values = ["prod", "staging", "dev", "sandbox"] }
    "owner"       = {}
    "cost-center" = {}
  }
}

variable "attach_tag_policy_to_root" {
  description = "Attach the tag policy to the organization root. Without enforced_for it only reports, so attaching it at the root is safe."
  type        = bool
  default     = true
}

variable "require_tags_scp_target_ids" {
  description = "OU or account IDs to attach the require-tags SCP to. Empty (the default) does not create it. Start with a sandbox OU."
  type        = list(string)
  default     = []
}

variable "require_tags_exempt_principal_arns" {
  description = "Principal ARN patterns the require-tags SCP does not apply to."
  type        = list(string)
  default     = []
}

variable "cost_allocation_tag_keys" {
  description = "Tag keys to activate for cost allocation. Leave empty on the first apply; add keys once AWS has seen them in billing data (up to 24 hours after tagging)."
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
