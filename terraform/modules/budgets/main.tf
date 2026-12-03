locals {
  # Every budget this module creates, in one map, so they share one
  # resource block and one set of notifications. filters maps a Budgets
  # cost filter name to its values.
  # https://docs.aws.amazon.com/aws-cost-management/latest/APIReference/API_budgets_Budget.html
  budgets = merge(
    {
      "total" = {
        name    = "${var.name_prefix}-total-monthly"
        limit   = var.monthly_limit_usd
        filters = {}
      }
    },
    {
      for k, v in var.linked_account_budgets : "account-${k}" => {
        name    = "${var.name_prefix}-account-${k}-monthly"
        limit   = v.monthly_limit_usd
        filters = { LinkedAccount = [v.account_id] }
      }
    },
    {
      for k, v in var.service_budgets : "service-${k}" => {
        name    = "${var.name_prefix}-service-${k}-monthly"
        limit   = v.monthly_limit_usd
        filters = { Service = [v.service] }
      }
    },
    {
      # Budgets wants user-defined tags as "user:<key>$<value>".
      for k, v in var.tag_budgets : "tag-${k}" => {
        name    = "${var.name_prefix}-tag-${k}-monthly"
        limit   = v.monthly_limit_usd
        filters = { TagKeyValue = [format("user:%s$%s", v.tag_key, v.tag_value)] }
      }
    },
  )

  sns_topic_arns = var.sns_topic_arn == null ? [] : [var.sns_topic_arn]
}

resource "aws_budgets_budget" "this" {
  for_each = local.budgets

  name         = each.value.name
  budget_type  = "COST"
  limit_amount = format("%.2f", each.value.limit)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  dynamic "cost_filter" {
    for_each = each.value.filters
    content {
      name   = cost_filter.key
      values = cost_filter.value
    }
  }

  # Everything else stays at the AWS default (tax, support, upfront and
  # recurring fees included; unblended).
  cost_types {
    include_credit = !var.exclude_credits
    include_refund = !var.exclude_refunds
  }

  dynamic "notification" {
    for_each = { for t in var.thresholds : "${t.type}-${t.percent}" => t }
    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = notification.value.percent
      threshold_type             = "PERCENTAGE"
      notification_type          = notification.value.type
      subscriber_email_addresses = var.email_addresses
      subscriber_sns_topic_arns  = local.sns_topic_arns
    }
  }

  tags = var.tags

  lifecycle {
    precondition {
      condition     = length(var.email_addresses) > 0 || var.sns_topic_arn != null
      error_message = "Set email_addresses or sns_topic_arn. A budget nobody is told about is not a guardrail."
    }

    precondition {
      condition     = length(each.value.name) <= 100
      error_message = "Budget name ${each.value.name} is longer than the 100 characters AWS allows. Use a shorter key or name_prefix."
    }
  }
}
