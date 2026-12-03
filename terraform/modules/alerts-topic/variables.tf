variable "name" {
  description = "Name of the SNS topic, and the prefix for the KMS key alias. Budgets and Cost Anomaly Detection both publish to it."
  type        = string
  default     = "cost-alerts"

  validation {
    condition     = can(regex("^[A-Za-z0-9_-]{1,200}$", var.name))
    error_message = "name must be 1-200 characters of letters, digits, hyphens and underscores (SNS topic name rules, leaving room for the alias)."
  }
}

variable "create_kms_key" {
  description = "Create a customer managed KMS key for the topic. The AWS managed key (alias/aws/sns) cannot be used: its key policy cannot be edited, so Budgets and Cost Anomaly Detection could not publish. A customer managed key costs about $1 a month. Set to false and leave kms_key_arn null for an unencrypted topic."
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  description = "ARN of an existing customer managed KMS key to encrypt the topic with, instead of creating one. Its key policy must allow budgets.amazonaws.com and costalerts.amazonaws.com to use kms:GenerateDataKey* and kms:Decrypt. Ignored when create_kms_key is true."
  type        = string
  default     = null
}

variable "email_addresses" {
  description = "Email addresses to subscribe to the topic. Each recipient gets a confirmation email from AWS and receives nothing until they click it. Terraform cannot confirm on their behalf."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for e in var.email_addresses : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", e))])
    error_message = "Every entry in email_addresses must look like an email address."
  }
}

variable "https_endpoints" {
  description = "HTTPS endpoints to subscribe (an incident tool's webhook, for example). The endpoint must answer the SNS subscription confirmation request. For Slack or Microsoft Teams, use Amazon Q Developer in chat applications and point it at topic_arn instead."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for u in var.https_endpoints : startswith(u, "https://")])
    error_message = "Every entry in https_endpoints must start with https://."
  }
}

variable "tags" {
  description = "Tags applied to every resource this module creates."
  type        = map(string)
  default     = {}
}
