# Run with: cd terraform/modules/tagging && terraform test
#
# No AWS credentials needed: the provider is mocked.

mock_provider "aws" {}

run "default_tag_policy_fixes_casing_and_environment_values" {
  command = plan

  assert {
    condition     = length(aws_organizations_policy.tag_policy) == 1 && aws_organizations_policy.tag_policy[0].type == "TAG_POLICY"
    error_message = "The default creates one tag policy."
  }

  assert {
    condition     = toset(keys(jsondecode(output.tag_policy_json).tags)) == toset(["environment", "owner", "cost-center"])
    error_message = "The default tag policy covers environment, owner and cost-center."
  }

  assert {
    condition     = jsondecode(output.tag_policy_json).tags.environment.tag_value["@@assign"] == ["prod", "staging", "dev", "sandbox"]
    error_message = "environment must be limited to the default values."
  }

  assert {
    condition     = !contains(keys(jsondecode(output.tag_policy_json).tags.owner), "tag_value")
    error_message = "A tag with no allowed_values must accept any value."
  }

  assert {
    condition     = !contains(keys(jsondecode(output.tag_policy_json).tags.environment), "enforced_for")
    error_message = "Nothing is enforced unless enforced_for is set."
  }

  assert {
    condition     = length(aws_organizations_policy_attachment.tag_policy) == 0
    error_message = "With no targets, the policy is created but not attached."
  }
}

run "require_tags_scp_is_off_by_default" {
  command = plan

  assert {
    condition     = length(aws_organizations_policy.require_tags) == 0 && output.require_tags_scp_id == null
    error_message = "The require-tags SCP must be opt-in."
  }

  assert {
    condition     = length(jsondecode(output.require_tags_scp_json).Statement) == 9
    error_message = "The rendered SCP has one statement per required tag (3) per resource group (3)."
  }

  assert {
    condition     = length(aws_ce_cost_allocation_tag.this) == 0
    error_message = "No cost allocation tags are activated unless listed."
  }
}

run "casing_comes_from_the_key" {
  command = plan

  variables {
    required_tags = {
      CostCenter = { allowed_values = ["cc-*"], enforced_for = ["ec2:instance"] }
    }
  }

  assert {
    condition     = jsondecode(output.tag_policy_json).tags.costcenter.tag_key["@@assign"] == "CostCenter"
    error_message = "The policy entry is lowercase and tag_key carries the casing."
  }

  assert {
    condition     = jsondecode(output.tag_policy_json).tags.costcenter.enforced_for["@@assign"] == ["ec2:instance"]
    error_message = "enforced_for is passed through."
  }
}

run "require_tags_scp_denies_each_missing_tag_separately" {
  command = plan

  variables {
    require_tags_on_create             = true
    scp_target_ids                     = ["ou-abcd-11111111"]
    require_tags_exempt_principal_arns = ["arn:aws:iam::*:role/break-glass"]
    required_tags = {
      environment = {}
      owner       = {}
      scratch     = { require_on_create = false }
    }
  }

  assert {
    condition     = length(aws_organizations_policy.require_tags) == 1 && aws_organizations_policy.require_tags[0].type == "SERVICE_CONTROL_POLICY"
    error_message = "require_tags_on_create creates an SCP."
  }

  assert {
    condition     = length(aws_organizations_policy_attachment.require_tags) == 1
    error_message = "The SCP is attached to the target."
  }

  assert {
    condition = alltrue([
      for s in jsondecode(output.require_tags_scp_json).Statement :
      s.Effect == "Deny" && length(s.Condition.Null) == 1 && values(s.Condition.Null) == ["true"]
    ])
    error_message = "Every statement must deny on exactly one missing tag; several keys in one Null condition would only deny when all are missing."
  }

  assert {
    condition     = length(jsondecode(output.require_tags_scp_json).Statement) == 6
    error_message = "Two tags required on create, three resource groups: six statements. scratch is not required."
  }

  assert {
    condition = alltrue([
      for s in jsondecode(output.require_tags_scp_json).Statement :
      s.Condition.ArnNotLike["aws:PrincipalArn"] == ["arn:aws:iam::*:role/break-glass"]
    ])
    error_message = "Exempt principals are excluded in every statement."
  }

  assert {
    condition = alltrue([
      for s in jsondecode(output.require_tags_scp_json).Statement : can(regex("^[A-Za-z0-9]+$", s.Sid))
    ])
    error_message = "Statement IDs must be alphanumeric."
  }

  assert {
    condition = anytrue([
      for s in jsondecode(output.require_tags_scp_json).Statement :
      s.Action == ["ec2:RunInstances"] && s.Resource == ["arn:aws:ec2:*:*:instance/*"]
    ])
    error_message = "RunInstances must be scoped to instances only, not the volumes it creates."
  }
}

run "require_tags_with_nothing_to_require_fails" {
  command = plan

  variables {
    require_tags_on_create = true
    required_tags          = { owner = { require_on_create = false } }
  }

  expect_failures = [aws_organizations_policy.require_tags]
}

run "keys_differing_only_by_case_are_rejected" {
  command = plan

  variables {
    required_tags = { Owner = {}, owner = {} }
  }

  expect_failures = [var.required_tags]
}

run "cost_allocation_tags_are_activated" {
  command = plan

  variables {
    cost_allocation_tag_keys = ["environment", "owner"]
  }

  assert {
    condition     = length(aws_ce_cost_allocation_tag.this) == 2 && aws_ce_cost_allocation_tag.this["owner"].status == "Active"
    error_message = "Listed keys are activated."
  }
}
