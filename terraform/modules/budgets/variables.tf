variable "name_prefix" {
  description = "Prefix for every budget name. Budget names are unique per account, so use a different prefix if two copies of this module run in one account."
  type        = string
  default     = "cost"

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]{1,40}$", var.name_prefix))
    error_message = "name_prefix must be 1-40 characters of letters, digits, '.', '_' and '-'. Budget names cannot contain ':' or '\\'."
  }
}

variable "monthly_limit_usd" {
  description = "The monthly limit for the whole account, in USD. Run in the management account, this is the whole organization's bill."
  type        = number

  validation {
    condition     = var.monthly_limit_usd > 0
    error_message = "monthly_limit_usd must be greater than zero."
  }
}

variable "thresholds" {
  description = "When to alert, as a percentage of each budget's limit. type is ACTUAL (spend so far this month) or FORECASTED (where AWS predicts the month will end). AWS allows at most five notifications per budget. FORECASTED needs about five weeks of billing history before AWS produces a forecast, so a new account gets only ACTUAL alerts at first."
  type = list(object({
    percent = number
    type    = string
  }))
  default = [
    { percent = 50, type = "ACTUAL" },
    { percent = 80, type = "ACTUAL" },
    { percent = 100, type = "ACTUAL" },
    { percent = 100, type = "FORECASTED" },
  ]

  validation {
    condition     = length(var.thresholds) >= 1 && length(var.thresholds) <= 5
    error_message = "AWS Budgets allows 1 to 5 notifications per budget."
  }

  validation {
    condition     = alltrue([for t in var.thresholds : contains(["ACTUAL", "FORECASTED"], t.type) && t.percent > 0 && t.percent <= 1000])
    error_message = "Each threshold needs type ACTUAL or FORECASTED and a percent between 0 and 1000."
  }

  validation {
    condition     = length(distinct([for t in var.thresholds : "${t.type}/${t.percent}"])) == length(var.thresholds)
    error_message = "Two thresholds have the same type and percent. AWS rejects duplicate notifications."
  }
}

variable "email_addresses" {
  description = "Email addresses AWS Budgets sends alerts to directly (no confirmation step). AWS allows at most 10 per notification. Prefer sns_topic_arn for anything beyond a couple of people."
  type        = list(string)
  default     = []

  validation {
    condition     = length(var.email_addresses) <= 10
    error_message = "AWS Budgets allows at most 10 email subscribers per notification. Use an SNS topic for more."
  }
}

variable "sns_topic_arn" {
  description = "SNS topic to publish alerts to, typically the alerts-topic module's topic_arn. The topic policy must let budgets.amazonaws.com publish, and an encrypted topic's key must let it use the key."
  type        = string
  default     = null
}

variable "exclude_credits" {
  description = "Track spend before AWS credits are applied. Default true: a startup on AWS Activate credits otherwise sees a $0 bill, gets no alert, and finds out what it really spends the month the credits run out. Set false to budget what you are actually invoiced."
  type        = bool
  default     = true
}

variable "exclude_refunds" {
  description = "Leave refunds out of the tracked spend, so a one-off refund does not hide a real increase. Default true."
  type        = bool
  default     = true
}

variable "linked_account_budgets" {
  description = "Extra monthly budgets, one per member account, keyed by a short name used in the budget name. Only works from the management (payer) account; in a member account the LinkedAccount filter has nothing to match."
  type = map(object({
    account_id        = string
    monthly_limit_usd = number
  }))
  default = {}

  validation {
    condition     = alltrue([for k, v in var.linked_account_budgets : can(regex("^[0-9]{12}$", v.account_id)) && v.monthly_limit_usd > 0])
    error_message = "Each linked account budget needs a 12-digit account_id and a monthly_limit_usd above zero."
  }
}

variable "service_budgets" {
  description = "Extra monthly budgets for one service each, keyed by a short name. service is the name exactly as Cost Explorer shows it, e.g. \"Amazon Elastic Compute Cloud - Compute\", \"Amazon Relational Database Service\", \"Amazon Bedrock\". A misspelled name matches nothing and the budget silently stays at $0."
  type = map(object({
    service           = string
    monthly_limit_usd = number
  }))
  default = {}

  validation {
    condition     = alltrue([for k, v in var.service_budgets : length(v.service) > 0 && v.monthly_limit_usd > 0])
    error_message = "Each service budget needs a service name and a monthly_limit_usd above zero."
  }
}

variable "tag_budgets" {
  description = "Extra monthly budgets for one tag value each (one team, one environment), keyed by a short name. The tag key must be an activated cost allocation tag (see the tagging module); until it is, the budget matches nothing and stays at $0."
  type = map(object({
    tag_key           = string
    tag_value         = string
    monthly_limit_usd = number
  }))
  default = {}

  validation {
    condition     = alltrue([for k, v in var.tag_budgets : length(v.tag_key) > 0 && v.monthly_limit_usd > 0])
    error_message = "Each tag budget needs a tag_key and a monthly_limit_usd above zero."
  }
}

variable "tags" {
  description = "Tags applied to every budget."
  type        = map(string)
  default     = {}
}
