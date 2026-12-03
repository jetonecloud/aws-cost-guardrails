output "budget_names" {
  description = "Budget names, keyed the same way as the inputs: total, account-<key>, service-<key>, tag-<key>."
  value       = { for k, b in aws_budgets_budget.this : k => b.name }
}

output "budget_arns" {
  description = "Budget ARNs, keyed like budget_names."
  value       = { for k, b in aws_budgets_budget.this : k => b.arn }
}

output "monthly_limits_usd" {
  description = "The monthly limit of each budget in USD, keyed like budget_names. The sum is not meaningful: the account and service budgets overlap the total."
  value       = { for k, b in local.budgets : k => b.limit }
}

output "credits_excluded" {
  description = "Whether the budgets track spend before AWS credits. If false and the account runs on credits, the budgets will read close to $0."
  value       = var.exclude_credits
}
