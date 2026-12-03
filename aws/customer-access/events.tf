# Optional: the CloudTrail events of this account to Keyron (ADR 0025). Only write calls (readOnly
# false), never reads or data events, sent by EventBridge to your company's bus in Keyron, in São
# Paulo. The rules are in the events-region module, one per region you use plus us-east-1, where
# AWS sends the calls of global services such as IAM. This role only puts events on that one bus.

resource "aws_iam_role" "keyron_events" {
  count       = var.event_bus_arn == null ? 0 : 1
  name        = "keyron-events"
  description = "Keyron: EventBridge sends this account's write calls to Keyron (keyron-customer-kit aws/customer-access)."
  tags        = var.tags

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "EventBridgeOfThisAccount"
      Effect    = "Allow"
      Principal = { Service = "events.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = { StringEquals = { "aws:SourceAccount" = data.aws_caller_identity.current.account_id } }
    }]
  })
}

resource "aws_iam_role_policy" "keyron_events" {
  count = var.event_bus_arn == null ? 0 : 1
  name  = "keyron-put-events"
  role  = aws_iam_role.keyron_events[0].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "OnlyTheKeyronBus"
      Effect   = "Allow"
      Action   = "events:PutEvents"
      Resource = var.event_bus_arn
    }]
  })
}
