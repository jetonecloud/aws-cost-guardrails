output "alerts_topic_arn" {
  description = "Subscribe Slack or Teams (Amazon Q Developer in chat applications) to this topic."
  value       = module.alerts.topic_arn
}

output "budget_names" {
  description = "The budgets created."
  value       = module.budgets.budget_names
}

output "anomaly_monitor_arns" {
  description = "Anomaly monitors the alerts cover."
  value       = module.anomalies.monitor_arns
}

output "pending_email_confirmations" {
  description = "Addresses that must click the AWS confirmation link."
  value       = module.alerts.pending_email_confirmations
}
