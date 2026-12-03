# Run with: cd terraform/modules/budgets && terraform test
#
# No AWS credentials needed: the provider is mocked.

mock_provider "aws" {}

variables {
  monthly_limit_usd = 2000
  sns_topic_arn     = "arn:aws:sns:us-east-1:111111111111:cost-alerts"
}

run "default_budget_counts_spend_before_credits" {
  command = plan

  assert {
    condition     = length(aws_budgets_budget.this) == 1 && aws_budgets_budget.this["total"].name == "cost-total-monthly"
    error_message = "The default creates exactly one total budget."
  }

  assert {
    condition     = aws_budgets_budget.this["total"].limit_amount == "2000.00" && aws_budgets_budget.this["total"].time_unit == "MONTHLY"
    error_message = "The total budget is the monthly limit in USD."
  }

  assert {
    condition     = aws_budgets_budget.this["total"].cost_types[0].include_credit == false
    error_message = "Credits must be excluded by default, or a startup on credits never gets an alert."
  }

  assert {
    condition     = aws_budgets_budget.this["total"].cost_types[0].include_refund == false
    error_message = "Refunds must be excluded by default."
  }

  assert {
    condition     = length(aws_budgets_budget.this["total"].cost_filter) == 0
    error_message = "The total budget has no filter."
  }
}

run "default_thresholds_include_a_forecast" {
  command = plan

  assert {
    condition     = length(aws_budgets_budget.this["total"].notification) == 4
    error_message = "The default has four notifications: 50, 80, 100 actual and 100 forecast."
  }

  assert {
    condition = anytrue([
      for n in aws_budgets_budget.this["total"].notification :
      n.notification_type == "FORECASTED" && n.threshold == 100
    ])
    error_message = "A 100% forecast alert must be on by default; it is the early warning."
  }

  assert {
    condition = alltrue([
      for n in aws_budgets_budget.this["total"].notification :
      toset(n.subscriber_sns_topic_arns) == toset(["arn:aws:sns:us-east-1:111111111111:cost-alerts"])
    ])
    error_message = "Every notification must go to the SNS topic."
  }
}

run "credits_can_be_included" {
  command = plan

  variables {
    exclude_credits = false
  }

  assert {
    condition     = aws_budgets_budget.this["total"].cost_types[0].include_credit == true
    error_message = "exclude_credits = false must include credits."
  }
}

run "account_service_and_tag_budgets_get_the_right_filters" {
  command = plan

  variables {
    linked_account_budgets = {
      prod = { account_id = "222222222222", monthly_limit_usd = 1500 }
    }
    service_budgets = {
      ec2 = { service = "Amazon Elastic Compute Cloud - Compute", monthly_limit_usd = 800 }
    }
    tag_budgets = {
      platform = { tag_key = "team", tag_value = "platform", monthly_limit_usd = 300 }
    }
  }

  assert {
    condition     = length(aws_budgets_budget.this) == 4
    error_message = "Expected the total plus one account, one service and one tag budget."
  }

  assert {
    condition = (
      aws_budgets_budget.this["account-prod"].name == "cost-account-prod-monthly"
      && one(aws_budgets_budget.this["account-prod"].cost_filter).name == "LinkedAccount"
      && toset(one(aws_budgets_budget.this["account-prod"].cost_filter).values) == toset(["222222222222"])
    )
    error_message = "The account budget must filter on LinkedAccount."
  }

  assert {
    condition = (
      one(aws_budgets_budget.this["service-ec2"].cost_filter).name == "Service"
      && toset(one(aws_budgets_budget.this["service-ec2"].cost_filter).values) == toset(["Amazon Elastic Compute Cloud - Compute"])
    )
    error_message = "The service budget must filter on Service."
  }

  assert {
    condition = (
      one(aws_budgets_budget.this["tag-platform"].cost_filter).name == "TagKeyValue"
      && toset(one(aws_budgets_budget.this["tag-platform"].cost_filter).values) == toset(["user:team$platform"])
    )
    error_message = "The tag budget must use the user:<key>$<value> format."
  }
}

run "no_subscriber_fails_the_plan" {
  command = plan

  variables {
    sns_topic_arn = null
  }

  expect_failures = [aws_budgets_budget.this]
}

run "more_than_five_thresholds_is_rejected" {
  command = plan

  variables {
    thresholds = [
      { percent = 25, type = "ACTUAL" },
      { percent = 50, type = "ACTUAL" },
      { percent = 75, type = "ACTUAL" },
      { percent = 100, type = "ACTUAL" },
      { percent = 90, type = "FORECASTED" },
      { percent = 100, type = "FORECASTED" },
    ]
  }

  expect_failures = [var.thresholds]
}

run "eleven_emails_is_rejected" {
  command = plan

  variables {
    email_addresses = [
      "person0@example.com",
      "person1@example.com",
      "person2@example.com",
      "person3@example.com",
      "person4@example.com",
      "person5@example.com",
      "person6@example.com",
      "person7@example.com",
      "person8@example.com",
      "person9@example.com",
      "person10@example.com",
    ]
  }

  expect_failures = [var.email_addresses]
}
