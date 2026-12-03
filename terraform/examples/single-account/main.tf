# Cost guardrails for one AWS account: an alert topic, a monthly budget
# counted before credits, and anomaly alerts.
#
# Budgets and Cost Explorer are global services served from us-east-1.
# Keeping the alert topic there too means everything lives in one place.

provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = var.tags
  }
}

module "alerts" {
  source = "../../modules/alerts-topic"

  name            = "${var.name_prefix}-alerts"
  email_addresses = var.alert_emails
}

module "budgets" {
  source = "../../modules/budgets"

  name_prefix       = var.name_prefix
  monthly_limit_usd = var.monthly_limit_usd
  sns_topic_arn     = module.alerts.topic_arn
  exclude_credits   = var.exclude_credits
  service_budgets   = var.service_budgets
}

module "anomalies" {
  source = "../../modules/anomaly-detection"

  name_prefix            = var.name_prefix
  sns_topic_arns         = [module.alerts.topic_arn]
  impact_threshold_usd   = var.anomaly_threshold_usd
  create_service_monitor = length(var.existing_anomaly_monitor_arns) == 0
  existing_monitor_arns  = var.existing_anomaly_monitor_arns
}
