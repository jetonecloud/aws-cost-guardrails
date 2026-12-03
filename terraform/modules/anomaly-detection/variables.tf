variable "name_prefix" {
  description = "Prefix for monitor and subscription names."
  type        = string
  default     = "cost"

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]{1,40}$", var.name_prefix))
    error_message = "name_prefix must be 1-40 characters of letters, digits, '.', '_' and '-'."
  }
}

variable "create_service_monitor" {
  description = "Create an AWS services monitor, which watches every service in the account (or, from the management account, the organization) without any list to keep up to date. AWS allows one per account and has created one automatically for many accounts since 2023; if yours has one, set this to false and pass its ARN in existing_monitor_arns, or the apply fails on the limit."
  type        = bool
  default     = true
}

variable "existing_monitor_arns" {
  description = "ARNs of monitors created outside this module (for example the one AWS created for you) to attach this module's alert subscriptions to."
  type        = list(string)
  default     = []
}

variable "linked_account_monitors" {
  description = "Custom monitors that watch specific member accounts, keyed by a short name. Each list holds up to 10 account IDs. Management account only. Useful to give a noisy sandbox account its own baseline so it does not mask production."
  type        = map(list(string))
  default     = {}

  validation {
    condition = alltrue([
      for k, ids in var.linked_account_monitors :
      length(ids) >= 1 && length(ids) <= 10 && alltrue([for id in ids : can(regex("^[0-9]{12}$", id))])
    ])
    error_message = "Each linked account monitor needs 1-10 twelve-digit account IDs."
  }
}

variable "tag_monitors" {
  description = "Custom monitors that watch the spend carrying one cost allocation tag key, limited to the listed values, keyed by a short name. The key must be an activated cost allocation tag."
  type = map(object({
    tag_key    = string
    tag_values = list(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for k, v in var.tag_monitors : length(v.tag_key) > 0 && length(v.tag_values) >= 1])
    error_message = "Each tag monitor needs a tag_key and at least one tag value."
  }
}

variable "impact_threshold_usd" {
  description = "Alert when an anomaly's total cost impact reaches this many USD. Smaller anomalies are still recorded in the console; they just do not notify anyone. $100 catches a forgotten GPU instance in under a day without paging anyone about a $3 blip."
  type        = number
  default     = 100

  validation {
    condition     = var.impact_threshold_usd > 0
    error_message = "impact_threshold_usd must be greater than zero."
  }
}

variable "impact_threshold_percent" {
  description = "Optional second condition: the anomaly must also be at least this percent above expected spend. Leave null to alert on the dollar threshold alone. AWS's own default subscription uses 40 and $100 together."
  type        = number
  default     = null

  validation {
    condition     = var.impact_threshold_percent == null || try(var.impact_threshold_percent > 0, false)
    error_message = "impact_threshold_percent must be null or greater than zero."
  }
}

variable "sns_topic_arns" {
  description = "SNS topic for immediate alerts, sent as soon as an anomaly is detected, as a list of zero or one ARN. A list rather than a string so the plan works when the topic is created in the same apply: its ARN is unknown until then, but the list's length is not. Cost Anomaly Detection only sends immediate alerts to SNS, never straight to email."
  type        = list(string)
  default     = []

  validation {
    condition     = length(var.sns_topic_arns) <= 1
    error_message = "A Cost Anomaly Detection subscription takes one SNS topic. Fan out from the topic instead."
  }
}

variable "email_addresses" {
  description = "Email addresses for a digest of anomalies (at most 10). Email is only available as a daily or weekly summary; use sns_topic_arns for anything that should wake someone up."
  type        = list(string)
  default     = []

  validation {
    condition     = length(var.email_addresses) <= 10
    error_message = "A Cost Anomaly Detection subscription allows at most 10 email subscribers."
  }
}

variable "email_frequency" {
  description = "How often the email digest goes out: DAILY or WEEKLY."
  type        = string
  default     = "DAILY"

  validation {
    condition     = contains(["DAILY", "WEEKLY"], var.email_frequency)
    error_message = "email_frequency must be DAILY or WEEKLY."
  }
}

variable "tags" {
  description = "Tags applied to every monitor and subscription."
  type        = map(string)
  default     = {}
}
