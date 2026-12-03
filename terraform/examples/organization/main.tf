# Cost guardrails for a whole AWS Organization, run once in the
# management (payer) account:
#
# - one alert topic
# - a budget for the whole bill, plus one per member account
# - anomaly alerts for every service, plus a monitor for the accounts you
#   want judged on their own
# - a tag policy on the root, an opt-in require-tags SCP, and cost
#   allocation tag activation
#
# Requires the TAG_POLICY and SERVICE_CONTROL_POLICY policy types to be
# enabled on the organization root.

provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = var.tags
  }
}

data "aws_organizations_organization" "this" {}

locals {
  root_id = data.aws_organizations_organization.this.roots[0].id
}

module "alerts" {
  source = "../../modules/alerts-topic"

  name            = "${var.name_prefix}-alerts"
  email_addresses = var.alert_emails
}

module "budgets" {
  source = "../../modules/budgets"

  name_prefix            = var.name_prefix
  monthly_limit_usd      = var.organization_monthly_limit_usd
  sns_topic_arn          = module.alerts.topic_arn
  exclude_credits        = var.exclude_credits
  linked_account_budgets = var.account_budgets
}

module "anomalies" {
  source = "../../modules/anomaly-detection"

  name_prefix             = var.name_prefix
  sns_topic_arns          = [module.alerts.topic_arn]
  impact_threshold_usd    = var.anomaly_threshold_usd
  create_service_monitor  = length(var.existing_anomaly_monitor_arns) == 0
  existing_monitor_arns   = var.existing_anomaly_monitor_arns
  linked_account_monitors = var.account_anomaly_monitors
}

module "tagging" {
  source = "../../modules/tagging"

  name_prefix           = var.name_prefix
  required_tags         = var.required_tags
  tag_policy_target_ids = var.attach_tag_policy_to_root ? [local.root_id] : []

  require_tags_on_create             = length(var.require_tags_scp_target_ids) > 0
  scp_target_ids                     = var.require_tags_scp_target_ids
  require_tags_exempt_principal_arns = var.require_tags_exempt_principal_arns

  cost_allocation_tag_keys = var.cost_allocation_tag_keys
}
