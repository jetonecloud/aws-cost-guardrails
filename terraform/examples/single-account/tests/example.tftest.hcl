# Plans the example end to end against a mocked provider, so a module
# change that breaks wiring (for example a for_each over a value only
# known after apply) fails here rather than in someone's account.

mock_provider "aws" {
  # Realistic values for computed attributes: OpenTofu's mock provider
  # otherwise generates random strings that fail ARN validation.
  mock_resource "aws_sns_topic" {
    defaults = { arn = "arn:aws:sns:us-east-1:111111111111:cost-alerts" }
  }
  mock_resource "aws_kms_key" {
    defaults = {
      arn    = "arn:aws:kms:us-east-1:111111111111:key/00000000-0000-0000-0000-000000000000"
      key_id = "00000000-0000-0000-0000-000000000000"
    }
  }
  mock_resource "aws_ce_anomaly_monitor" {
    defaults = { arn = "arn:aws:ce::111111111111:anomalymonitor/00000000-0000-0000-0000-000000000000" }
  }
  mock_data "aws_caller_identity" {
    defaults = { account_id = "111111111111" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
}

variables {
  monthly_limit_usd = 1500
  alert_emails      = ["founders@example.com"]
  service_budgets = {
    ec2 = { service = "Amazon Elastic Compute Cloud - Compute", monthly_limit_usd = 600 }
  }
}

run "plans_with_the_topic_created_in_the_same_apply" {
  command = plan

  assert {
    condition     = toset(keys(module.budgets.budget_names)) == toset(["total", "service-ec2"])
    error_message = "Expected the total and the ec2 budget."
  }

  assert {
    condition     = module.budgets.credits_excluded
    error_message = "The example must budget before credits."
  }
}

run "existing_monitor_replaces_the_services_monitor" {
  command = plan

  variables {
    existing_anomaly_monitor_arns = ["arn:aws:ce::111111111111:anomalymonitor/existing"]
  }

  assert {
    condition     = module.anomalies.service_monitor_arn == null
    error_message = "With an existing monitor, no new services monitor is created."
  }
}
