# Plans the example end to end against a mocked provider. No AWS
# credentials needed.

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
  mock_resource "aws_organizations_policy" {
    defaults = {
      id  = "p-examplepolicy"
      arn = "arn:aws:organizations::111111111111:policy/o-example/tag_policy/p-examplepolicy"
    }
  }
  mock_data "aws_caller_identity" {
    defaults = { account_id = "111111111111" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
  mock_data "aws_organizations_organization" {
    defaults = {
      roots = [{ id = "r-abcd", arn = "arn:aws:organizations::111111111111:root/o-example/r-abcd", name = "Root", policy_types = [] }]
    }
  }
}

variables {
  organization_monthly_limit_usd = 5000
  alert_emails                   = ["founders@example.com"]
  account_budgets = {
    prod    = { account_id = "222222222222", monthly_limit_usd = 3000 }
    sandbox = { account_id = "444444444444", monthly_limit_usd = 300 }
  }
  account_anomaly_monitors = { sandbox = ["444444444444"] }
}

run "plans_for_the_whole_organization" {
  command = plan

  assert {
    condition     = toset(keys(module.budgets.budget_names)) == toset(["total", "account-prod", "account-sandbox"])
    error_message = "Expected the organization budget and one per account."
  }

  assert {
    condition     = module.tagging.require_tags_scp_id == null
    error_message = "The require-tags SCP must stay off unless targets are given."
  }
}

run "require_tags_scp_turns_on_with_a_target" {
  command = plan

  variables {
    require_tags_scp_target_ids = ["ou-abcd-11111111"]
  }

  assert {
    condition     = length(jsondecode(module.tagging.require_tags_scp_json).Statement) == 9
    error_message = "Three required tags across three resource groups: nine statements."
  }
}
