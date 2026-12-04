# Optional: the pgAudit lines of your RDS for PostgreSQL instances (ADR 0025). A subscription
# filter on each postgresql log group sends only the AUDIT lines to your company's destination in
# Keyron, in São Paulo. Keyron removes the statement text and its parameters before storing.
# Your log groups and their retention do not change. The log groups must be in sa-east-1, the
# region of the destination: apply this module with a provider in sa-east-1.

resource "aws_cloudwatch_log_subscription_filter" "keyron_pgaudit" {
  for_each        = var.pgaudit_destination_arn == null ? toset([]) : toset(var.pgaudit_log_groups)
  name            = "keyron-pgaudit"
  log_group_name  = each.key
  filter_pattern  = "\"AUDIT:\""
  destination_arn = var.pgaudit_destination_arn
}
