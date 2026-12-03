# Run with: cd terraform/modules/alerts-topic && terraform test
#
# No AWS credentials needed: the provider is mocked.

mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "111111111111" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
  mock_resource "aws_kms_key" {
    defaults = {
      arn    = "arn:aws:kms:us-east-1:111111111111:key/00000000-0000-0000-0000-000000000000"
      key_id = "00000000-0000-0000-0000-000000000000"
    }
  }
  mock_resource "aws_sns_topic" {
    defaults = { arn = "arn:aws:sns:us-east-1:111111111111:cost-alerts" }
  }
}

run "default_topic_is_encrypted_with_a_key_the_cost_services_can_use" {
  command = apply

  assert {
    condition     = length(aws_kms_key.this) == 1 && aws_kms_key.this[0].enable_key_rotation
    error_message = "The default must create a customer managed key with rotation on."
  }

  assert {
    condition     = aws_sns_topic.this.kms_master_key_id == aws_kms_key.this[0].arn
    error_message = "The topic must be encrypted with the key this module created, not alias/aws/sns."
  }

  assert {
    condition = anytrue([
      for s in jsondecode(aws_kms_key.this[0].policy).Statement :
      try(
        s.Effect == "Allow"
        && toset(s.Principal.Service) == toset(["budgets.amazonaws.com", "costalerts.amazonaws.com"])
        && s.Condition.StringEquals["aws:SourceAccount"] == "111111111111",
        false
      )
    ])
    error_message = "The key policy must let Budgets and Cost Anomaly Detection use the key, scoped to this account."
  }

  assert {
    condition = anytrue([
      for s in jsondecode(aws_sns_topic_policy.this.policy).Statement :
      try(
        s.Effect == "Allow" && s.Action == "SNS:Publish"
        && toset(s.Principal.Service) == toset(["budgets.amazonaws.com", "costalerts.amazonaws.com"])
        && s.Condition.StringEquals["aws:SourceAccount"] == "111111111111",
        false
      )
    ])
    error_message = "The topic policy must let both cost services publish, scoped to this account."
  }

  assert {
    condition = anytrue([
      for s in jsondecode(aws_sns_topic_policy.this.policy).Statement :
      try(s.Effect == "Deny" && s.Condition.Bool["aws:SecureTransport"] == "false", false)
    ])
    error_message = "The topic policy must deny requests without TLS."
  }

  assert {
    condition     = length(aws_sns_topic_subscription.email) == 0 && length(aws_sns_topic_subscription.https) == 0
    error_message = "No subscriptions unless asked for."
  }
}

run "existing_key_is_used_and_none_created" {
  command = plan

  variables {
    create_kms_key = false
    kms_key_arn    = "arn:aws:kms:us-east-1:111111111111:key/11111111-1111-1111-1111-111111111111"
  }

  assert {
    condition     = length(aws_kms_key.this) == 0 && length(aws_kms_alias.this) == 0
    error_message = "With create_kms_key = false, no key or alias is created."
  }

  assert {
    condition     = aws_sns_topic.this.kms_master_key_id == "arn:aws:kms:us-east-1:111111111111:key/11111111-1111-1111-1111-111111111111"
    error_message = "The topic must use the key passed in."
  }
}

run "subscriptions_are_created_per_address" {
  command = plan

  variables {
    email_addresses = ["a@example.com", "b@example.com"]
    https_endpoints = ["https://hooks.example.com/sns"]
  }

  assert {
    condition     = length(aws_sns_topic_subscription.email) == 2 && length(aws_sns_topic_subscription.https) == 1
    error_message = "One subscription per email address and per HTTPS endpoint."
  }
}

run "plain_http_endpoint_is_rejected" {
  command = plan

  variables {
    https_endpoints = ["http://hooks.example.com/sns"]
  }

  expect_failures = [var.https_endpoints]
}
