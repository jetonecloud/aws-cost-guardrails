# Monitor types and specification format:
# https://docs.aws.amazon.com/aws-cost-management/latest/APIReference/API_AnomalyMonitor.html

resource "aws_ce_anomaly_monitor" "services" {
  count = var.create_service_monitor ? 1 : 0

  name              = "${var.name_prefix}-aws-services"
  monitor_type      = "DIMENSIONAL"
  monitor_dimension = "SERVICE"

  tags = var.tags
}

resource "aws_ce_anomaly_monitor" "linked_accounts" {
  for_each = var.linked_account_monitors

  name         = "${var.name_prefix}-accounts-${each.key}"
  monitor_type = "CUSTOM"
  monitor_specification = jsonencode({
    Dimensions = {
      Key          = "LINKED_ACCOUNT"
      Values       = each.value
      MatchOptions = null
    }
    And            = null
    CostCategories = null
    Not            = null
    Or             = null
    Tags           = null
  })

  tags = var.tags
}

resource "aws_ce_anomaly_monitor" "tags" {
  for_each = var.tag_monitors

  name         = "${var.name_prefix}-tag-${each.key}"
  monitor_type = "CUSTOM"
  monitor_specification = jsonencode({
    Tags = {
      Key          = each.value.tag_key
      Values       = each.value.tag_values
      MatchOptions = null
    }
    And            = null
    CostCategories = null
    Dimensions     = null
    Not            = null
    Or             = null
  })

  tags = var.tags
}

locals {
  monitor_arns = concat(
    aws_ce_anomaly_monitor.services[*].arn,
    var.existing_monitor_arns,
    [for m in aws_ce_anomaly_monitor.linked_accounts : m.arn],
    [for m in aws_ce_anomaly_monitor.tags : m.arn],
  )

  # Threshold dimensions; with a percent set, both must hold (AND).
  absolute = {
    key   = "ANOMALY_TOTAL_IMPACT_ABSOLUTE"
    value = tostring(var.impact_threshold_usd)
  }
  thresholds = var.impact_threshold_percent == null ? [local.absolute] : [
    local.absolute,
    {
      key   = "ANOMALY_TOTAL_IMPACT_PERCENTAGE"
      value = tostring(var.impact_threshold_percent)
    },
  ]
  single_threshold = length(local.thresholds) == 1

  subscriptions = merge(
    length(var.sns_topic_arns) == 0 ? {} : {
      immediate = {
        frequency   = "IMMEDIATE"
        subscribers = [for arn in var.sns_topic_arns : { type = "SNS", address = arn }]
      }
    },
    length(var.email_addresses) == 0 ? {} : {
      digest = {
        frequency   = var.email_frequency
        subscribers = [for e in var.email_addresses : { type = "EMAIL", address = e }]
      }
    },
  )
}

resource "aws_ce_anomaly_subscription" "this" {
  for_each = local.subscriptions

  name             = "${var.name_prefix}-${each.key}"
  frequency        = each.value.frequency
  monitor_arn_list = local.monitor_arns

  dynamic "subscriber" {
    for_each = each.value.subscribers
    content {
      type    = subscriber.value.type
      address = subscriber.value.address
    }
  }

  threshold_expression {
    dynamic "dimension" {
      for_each = local.single_threshold ? local.thresholds : []
      content {
        key           = dimension.value.key
        match_options = ["GREATER_THAN_OR_EQUAL"]
        values        = [dimension.value.value]
      }
    }

    dynamic "and" {
      for_each = local.single_threshold ? [] : local.thresholds
      content {
        dimension {
          key           = and.value.key
          match_options = ["GREATER_THAN_OR_EQUAL"]
          values        = [and.value.value]
        }
      }
    }
  }

  tags = var.tags

  lifecycle {
    precondition {
      condition     = length(local.monitor_arns) > 0
      error_message = "No monitor to subscribe to. Keep create_service_monitor = true, or pass existing_monitor_arns, or define linked_account_monitors or tag_monitors."
    }
  }
}

# Without any subscriber, monitors still record anomalies in the console
# but nobody hears about them. Fail the plan instead.
resource "terraform_data" "require_subscriber" {
  input = length(local.subscriptions)

  lifecycle {
    precondition {
      condition     = length(local.subscriptions) > 0
      error_message = "Set sns_topic_arns or email_addresses. An anomaly nobody is told about is not a guardrail."
    }
  }
}
