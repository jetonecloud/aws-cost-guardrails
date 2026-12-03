variable "name_prefix" {
  description = "Prefix for the tag policy and SCP names."
  type        = string
  default     = "cost"

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]{1,40}$", var.name_prefix))
    error_message = "name_prefix must be 1-40 characters of letters, digits, '.', '_' and '-'."
  }
}

variable "required_tags" {
  description = <<-EOT
    The tags every team should use, keyed by tag key in the exact casing you want (the tag policy enforces that casing).
    allowed_values: values the tag policy accepts; a trailing * is a wildcard. Omit to accept any value.
    enforced_for: resource types where a non-compliant value is refused at tagging time, e.g. ["ec2:instance", "ec2:volume", "rds:db"] or "<service>:ALL_SUPPORTED". Omit to report non-compliance without refusing anything.
    require_on_create: whether the require-tags SCP (if enabled) refuses to create resources without this tag.
  EOT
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

  validation {
    condition     = length(var.required_tags) >= 1
    error_message = "required_tags needs at least one tag key."
  }

  validation {
    condition     = alltrue([for k in keys(var.required_tags) : can(regex("^[A-Za-z0-9 _.:/=+@-]{1,128}$", k)) && !startswith(lower(k), "aws:")])
    error_message = "Tag keys must be 1-128 characters of letters, digits, spaces and _ . : / = + - @, and must not start with aws:."
  }

  validation {
    condition     = length(distinct([for k in keys(var.required_tags) : lower(k)])) == length(var.required_tags)
    error_message = "Two required_tags keys differ only by case. A tag policy has one entry per key regardless of case."
  }
}

variable "create_tag_policy" {
  description = "Create and attach an AWS Organizations tag policy. Management account (or a delegated administrator) only, and the TAG_POLICY policy type must be enabled on the organization root."
  type        = bool
  default     = true
}

variable "tag_policy_target_ids" {
  description = "Organization root, OU or account IDs to attach the tag policy to. Empty creates the policy without attaching it, which is a safe first apply."
  type        = list(string)
  default     = []
}

variable "require_tags_on_create" {
  description = "Create a service control policy that refuses to create the resources in require_tags_resources unless the request carries every required tag with require_on_create = true. Off by default: it breaks any tool, console flow or Terraform module that does not tag at create time. Turn it on for a sandbox OU first."
  type        = bool
  default     = false
}

variable "require_tags_resources" {
  description = "What the require-tags SCP covers: groups of create actions and the resource ARNs they create, keyed by a short name. Only list actions that accept tags in the create request (aws:RequestTag); otherwise the SCP blocks the action outright. Each group becomes one statement per required tag."
  type = map(object({
    actions   = list(string)
    resources = list(string)
  }))
  default = {
    "ec2-instances" = {
      actions   = ["ec2:RunInstances"]
      resources = ["arn:aws:ec2:*:*:instance/*"]
    }
    "ec2-volumes" = {
      actions   = ["ec2:CreateVolume"]
      resources = ["arn:aws:ec2:*:*:volume/*"]
    }
    "rds" = {
      actions   = ["rds:CreateDBInstance", "rds:CreateDBCluster"]
      resources = ["arn:aws:rds:*:*:db:*", "arn:aws:rds:*:*:cluster:*"]
    }
  }
}

variable "require_tags_exempt_principal_arns" {
  description = "IAM principal ARN patterns the require-tags SCP does not apply to, e.g. a break-glass role: [\"arn:aws:iam::*:role/break-glass\"]. Service-linked roles (Auto Scaling launching instances, for one) are never subject to SCPs and need no entry."
  type        = list(string)
  default     = []
}

variable "scp_target_ids" {
  description = "Organization root, OU or account IDs to attach the require-tags SCP to. Ignored unless require_tags_on_create is true. Empty creates the SCP without attaching it."
  type        = list(string)
  default     = []
}

variable "cost_allocation_tag_keys" {
  description = "Tag keys to activate as cost allocation tags, so Budgets, Cost Explorer and Cost Anomaly Detection can filter by them. Management (payer) account only. AWS only knows a key after a resource carrying it has appeared in billing data, which takes up to 24 hours; activating a key it has not seen fails the apply. Leave empty on the first apply, tag something, and add the keys a day later."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags applied to the policies this module creates."
  type        = map(string)
  default     = {}
}
