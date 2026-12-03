locals {
  # Tag policy syntax:
  # https://docs.aws.amazon.com/organizations/latest/userguide/orgs_manage_policies_example-tag-policies.html
  # The object key is the lowercase key; tag_key fixes the casing.
  tag_policy = {
    tags = {
      for key, t in var.required_tags : lower(key) => merge(
        { tag_key = { "@@assign" = key } },
        t.allowed_values == null ? {} : { tag_value = { "@@assign" = t.allowed_values } },
        length(t.enforced_for) == 0 ? {} : { enforced_for = { "@@assign" = t.enforced_for } },
      )
    }
  }

  create_keys = sort([for key, t in var.required_tags : key if t.require_on_create])

  # One statement per (tag, resource group). A single Null condition with
  # several keys would deny only when *all* of them are missing, so each
  # key needs its own statement. Grouping actions with their own resources
  # keeps ec2:RunInstances from also demanding tags on the volumes it
  # creates.
  scp_statements = flatten([
    for key in local.create_keys : [
      for group, g in var.require_tags_resources : {
        Sid      = "Require${replace(title(replace(key, "/[^A-Za-z0-9]+/", " ")), " ", "")}On${replace(title(replace(group, "/[^A-Za-z0-9]+/", " ")), " ", "")}"
        Effect   = "Deny"
        Action   = g.actions
        Resource = g.resources
        Condition = merge(
          { Null = { "aws:RequestTag/${key}" = "true" } },
          length(var.require_tags_exempt_principal_arns) == 0 ? {} : {
            ArnNotLike = { "aws:PrincipalArn" = var.require_tags_exempt_principal_arns }
          },
        )
      }
    ]
  ])

  scp_json = jsonencode({
    Version   = "2012-10-17"
    Statement = local.scp_statements
  })
}

resource "aws_organizations_policy" "tag_policy" {
  count = var.create_tag_policy ? 1 : 0

  name        = "${var.name_prefix}-required-tags"
  description = "Required tag keys and values for cost allocation: ${join(", ", keys(var.required_tags))}."
  type        = "TAG_POLICY"
  content     = jsonencode(local.tag_policy)

  tags = var.tags
}

resource "aws_organizations_policy_attachment" "tag_policy" {
  for_each = var.create_tag_policy ? toset(var.tag_policy_target_ids) : toset([])

  policy_id = aws_organizations_policy.tag_policy[0].id
  target_id = each.value
}

resource "aws_organizations_policy" "require_tags" {
  count = var.require_tags_on_create ? 1 : 0

  name        = "${var.name_prefix}-require-tags-on-create"
  description = "Denies creating the listed resources without the tags: ${join(", ", local.create_keys)}."
  type        = "SERVICE_CONTROL_POLICY"
  content     = local.scp_json

  tags = var.tags

  lifecycle {
    precondition {
      condition     = length(local.scp_statements) > 0
      error_message = "require_tags_on_create is true but no tag has require_on_create = true, or require_tags_resources is empty."
    }

    # https://docs.aws.amazon.com/organizations/latest/userguide/orgs_reference_limits.html
    precondition {
      condition     = length(local.scp_json) <= 5120
      error_message = "The require-tags SCP is over the 5,120-character limit. Require fewer tags on create or fewer resource groups."
    }
  }
}

resource "aws_organizations_policy_attachment" "require_tags" {
  for_each = var.require_tags_on_create ? toset(var.scp_target_ids) : toset([])

  policy_id = aws_organizations_policy.require_tags[0].id
  target_id = each.value
}

resource "aws_ce_cost_allocation_tag" "this" {
  for_each = toset(var.cost_allocation_tag_keys)

  tag_key = each.value
  status  = "Active"
}
