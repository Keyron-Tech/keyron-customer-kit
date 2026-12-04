output "role_arn" {
  description = "The reader role Keyron assumes. Its account id is what you send back in Keyron."
  value       = aws_iam_role.keyron_reader.arn
}

output "account_id" {
  description = "This account's id, to send back in Keyron with the regions you use."
  value       = data.aws_caller_identity.current.account_id
}

output "events_role_arn" {
  description = "The role the events-region rules use; null without event_bus_arn."
  value       = var.event_bus_arn == null ? null : aws_iam_role.keyron_events[0].arn
}

output "pgaudit_log_groups" {
  description = "The RDS log groups whose pgAudit lines go to Keyron."
  value       = sort(keys(aws_cloudwatch_log_subscription_filter.keyron_pgaudit))
}
