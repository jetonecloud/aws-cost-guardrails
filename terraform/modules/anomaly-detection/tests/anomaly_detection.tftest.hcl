# Run with: cd terraform/modules/anomaly-detection && terraform test
#
# No AWS credentials needed: the provider is mocked.

mock_provider "aws" {
  mock_resource "aws_ce_anomaly_monitor" {
    defaults = { arn = "arn:aws:ce::111111111111:anomalymonitor/00000000-0000-0000-0000-000000000000" }
  }
}

variables {
  sns_topic_arns = ["arn:aws:sns:us-east-1:111111111111:cost-alerts"]
}

run "default_is_a_services_monitor_with_immediate_sns_alerts" {
  command = apply

  assert {
    condition     = length(aws_ce_anomaly_monitor.services) == 1 && aws_ce_anomaly_monitor.services[0].monitor_dimension == "SERVICE"
    error_message = "The default creates one AWS services monitor."
  }

  assert {
    condition     = keys(aws_ce_anomaly_subscription.this) == ["immediate"]
    error_message = "With only an SNS topic, there is one immediate subscription."
  }

  assert {
    condition = (
      aws_ce_anomaly_subscription.this["immediate"].frequency == "IMMEDIATE"
      && one(aws_ce_anomaly_subscription.this["immediate"].subscriber).type == "SNS"
    )
    error_message = "Immediate alerts go to SNS."
  }

  assert {
    condition = (
      one(aws_ce_anomaly_subscription.this["immediate"].threshold_expression[0].dimension).key == "ANOMALY_TOTAL_IMPACT_ABSOLUTE"
      && toset(one(aws_ce_anomaly_subscription.this["immediate"].threshold_expression[0].dimension).values) == toset(["100"])
      && length(aws_ce_anomaly_subscription.this["immediate"].threshold_expression[0].and) == 0
    )
    error_message = "The default threshold is $100 of impact, alone."
  }

  assert {
    condition     = output.monitor_arns == [aws_ce_anomaly_monitor.services[0].arn]
    error_message = "The subscription covers the services monitor."
  }
}

run "percent_threshold_is_combined_with_and" {
  command = plan

  variables {
    impact_threshold_usd     = 250
    impact_threshold_percent = 40
  }

  assert {
    condition = (
      length(aws_ce_anomaly_subscription.this["immediate"].threshold_expression[0].and) == 2
      && length(aws_ce_anomaly_subscription.this["immediate"].threshold_expression[0].dimension) == 0
    )
    error_message = "With a percent set, both conditions are ANDed."
  }

  assert {
    condition = toset([
      for a in aws_ce_anomaly_subscription.this["immediate"].threshold_expression[0].and : one(a.dimension).key
    ]) == toset(["ANOMALY_TOTAL_IMPACT_ABSOLUTE", "ANOMALY_TOTAL_IMPACT_PERCENTAGE"])
    error_message = "The AND must hold the absolute and the percentage dimension."
  }
}

run "email_only_gets_a_daily_digest" {
  command = plan

  variables {
    sns_topic_arns  = []
    email_addresses = ["founders@example.com"]
  }

  assert {
    condition     = keys(aws_ce_anomaly_subscription.this) == ["digest"]
    error_message = "With only email, there is one digest subscription and no immediate one."
  }

  assert {
    condition = (
      aws_ce_anomaly_subscription.this["digest"].frequency == "DAILY"
      && one(aws_ce_anomaly_subscription.this["digest"].subscriber).type == "EMAIL"
    )
    error_message = "The digest is daily email by default."
  }
}

run "existing_monitor_and_custom_monitors" {
  command = apply

  variables {
    create_service_monitor  = false
    existing_monitor_arns   = ["arn:aws:ce::111111111111:anomalymonitor/existing"]
    linked_account_monitors = { sandbox = ["333333333333"] }
    tag_monitors            = { teams = { tag_key = "team", tag_values = ["platform", "data"] } }
  }

  assert {
    condition     = length(aws_ce_anomaly_monitor.services) == 0
    error_message = "No services monitor when create_service_monitor is false."
  }

  assert {
    condition     = length(output.monitor_arns) == 3 && contains(output.monitor_arns, "arn:aws:ce::111111111111:anomalymonitor/existing")
    error_message = "The subscription covers the existing monitor and both custom monitors."
  }

  assert {
    condition = (
      aws_ce_anomaly_monitor.linked_accounts["sandbox"].monitor_type == "CUSTOM"
      && jsondecode(aws_ce_anomaly_monitor.linked_accounts["sandbox"].monitor_specification).Dimensions.Key == "LINKED_ACCOUNT"
      && jsondecode(aws_ce_anomaly_monitor.linked_accounts["sandbox"].monitor_specification).Dimensions.Values == ["333333333333"]
    )
    error_message = "A linked account monitor is a CUSTOM monitor on the LINKED_ACCOUNT dimension."
  }

  assert {
    condition     = jsondecode(aws_ce_anomaly_monitor.tags["teams"].monitor_specification).Tags.Key == "team"
    error_message = "A tag monitor is a CUSTOM monitor on the tag key."
  }
}

run "no_subscriber_fails_the_plan" {
  command = plan

  variables {
    sns_topic_arns = []
  }

  expect_failures = [terraform_data.require_subscriber]
}

run "no_monitor_fails_the_plan" {
  command = plan

  variables {
    create_service_monitor = false
  }

  expect_failures = [aws_ce_anomaly_subscription.this]
}

run "linked_account_monitor_rejects_more_than_ten_accounts" {
  command = plan

  variables {
    linked_account_monitors = {
      too_many = ["000000000001", "000000000002", "000000000003", "000000000004", "000000000005", "000000000006", "000000000007", "000000000008", "000000000009", "000000000010", "000000000011"]
    }
  }

  expect_failures = [var.linked_account_monitors]
}
