# Plans the example end to end against a mocked provider, so a module
# change that breaks wiring (for example a for_each over a value only
# known after apply) fails here rather than in someone's account.

mock_provider "aws" {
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
