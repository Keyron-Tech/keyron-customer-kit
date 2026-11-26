# The read-only role Keyron assumes in this account (ADR 0025): only the Keyron identity, only with
# your company's ExternalId, and only the read actions listed in inventory-read.json. No access key
# is created. The name is fixed: Keyron assumes arn:aws:iam::<this-account>:role/keyron-reader.

data "aws_caller_identity" "current" {}

resource "aws_iam_role" "keyron_reader" {
  name                 = "keyron-reader"
  description          = "Keyron: read-only inventory of this account (keyron-customer-kit aws/customer-access)."
  max_session_duration = 3600
  tags                 = var.tags

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "KeyronOnly"
      Effect    = "Allow"
      Principal = { AWS = var.keyron_principal_arn }
      Action    = "sts:AssumeRole"
      Condition = { StringEquals = { "sts:ExternalId" = var.external_id } }
    }]
  })
}

# Generated from the tables Keyron reads; the Keyron repository tests keep the two equal.
resource "aws_iam_role_policy" "inventory_read" {
  name   = "keyron-inventory-read"
  role   = aws_iam_role.keyron_reader.id
  policy = file("${path.module}/inventory-read.json")
}
