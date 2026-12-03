# One region's rule (ADR 0025): the write calls CloudTrail records in this region go to your
# company's bus in Keyron, in São Paulo. Apply it once per region you use and in us-east-1, with a
# provider of that region. It only forwards: nothing is stored in this region.

resource "aws_cloudwatch_event_rule" "keyron" {
  name        = "keyron-cloudtrail-writes"
  description = "Keyron: write calls recorded by CloudTrail (keyron-customer-kit aws/customer-access)."
  event_pattern = jsonencode({
    "detail-type" = ["AWS API Call via CloudTrail"]
    detail        = { readOnly = [false] }
  })
  tags = var.tags
}

resource "aws_cloudwatch_event_target" "keyron" {
  rule      = aws_cloudwatch_event_rule.keyron.name
  target_id = "keyron"
  arn       = var.event_bus_arn
  role_arn  = var.events_role_arn
}
