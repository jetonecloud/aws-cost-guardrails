output "tag_policy_id" {
  description = "ID of the tag policy, or null if create_tag_policy is false."
  value       = one(aws_organizations_policy.tag_policy[*].id)
}

output "tag_policy_json" {
  description = "The tag policy document, for review in the plan."
  value       = jsonencode(local.tag_policy)
}

output "require_tags_scp_id" {
  description = "ID of the require-tags SCP, or null if require_tags_on_create is false."
  value       = one(aws_organizations_policy.require_tags[*].id)
}

output "require_tags_scp_json" {
  description = "The require-tags SCP document, rendered even when the SCP is not created, so you can read it before turning it on."
  value       = local.scp_json
}

output "cost_allocation_tags" {
  description = "Tag keys activated as cost allocation tags by this module."
  value       = sort(keys(aws_ce_cost_allocation_tag.this))
}
