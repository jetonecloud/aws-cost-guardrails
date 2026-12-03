output "monitor_arns" {
  description = "ARNs of every monitor the subscriptions cover: the services monitor (if created), existing monitors passed in, and the custom monitors."
  value       = local.monitor_arns
}

output "service_monitor_arn" {
  description = "ARN of the AWS services monitor this module created, or null if create_service_monitor is false."
  value       = one(aws_ce_anomaly_monitor.services[*].arn)
}

output "subscription_arns" {
  description = "Alert subscription ARNs keyed by kind: immediate (SNS) and digest (email)."
  value       = { for k, s in aws_ce_anomaly_subscription.this : k => s.arn }
}
