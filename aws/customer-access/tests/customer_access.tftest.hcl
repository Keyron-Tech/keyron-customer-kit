# Offline checks with a mocked provider: what the customer grants Keyron is exactly what ADR 0025
# says, and nothing else.

mock_provider "aws" {}

variables {
  keyron_principal_arn = "arn:aws:iam::123456789012:role/keyron-test-connector-worker-task"
  external_id          = "keyron-fictitious-external-id-0001"
}

run "only_keyron_with_the_external_id_assumes_the_role" {
  command = plan

  assert {
    condition     = aws_iam_role.keyron_reader.name == "keyron-reader"
    error_message = "the role has the fixed name Keyron assumes"
  }
  assert {
    condition = jsondecode(aws_iam_role.keyron_reader.assume_role_policy).Statement == [{
      Sid       = "KeyronOnly"
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::123456789012:role/keyron-test-connector-worker-task" }
      Action    = "sts:AssumeRole"
      Condition = { StringEquals = { "sts:ExternalId" = "keyron-fictitious-external-id-0001" } }
    }]
    error_message = "only the Keyron role, and only with the company's ExternalId, assumes the reader role"
  }
}

run "the_role_only_reads" {
  command = plan

  assert {
    condition = alltrue([
      for action in jsondecode(aws_iam_role_policy.inventory_read.policy).Statement[0].Action :
      can(regex("^[a-z0-9-]+:(Describe|List|Get)[A-Za-z]*$", action))
    ])
    error_message = "every action of the reader role is a Describe, List or Get"
  }
  assert {
    condition = alltrue([
      for statement in jsondecode(aws_iam_role_policy.inventory_read.policy).Statement :
      statement.Effect == "Allow" && statement.Resource == "*"
    ])
    error_message = "the policy is one read-only allow statement"
  }
  assert {
    condition = length(setintersection(
      toset(jsondecode(aws_iam_role_policy.inventory_read.policy).Statement[0].Action),
      toset(["s3:GetObject", "lambda:GetFunction", "secretsmanager:GetSecretValue", "ssm:GetParameter", "kms:Decrypt"]),
    )) == 0
    error_message = "the reader role never reads data, code or secrets"
  }
}

run "refuses_values_that_are_not_keyrons" {
  command = plan

  variables {
    keyron_principal_arn = "*"
  }

  expect_failures = [var.keyron_principal_arn]
}

run "refuses_an_external_id_that_is_not_keyrons" {
  command = plan

  variables {
    external_id = "short"
  }

  expect_failures = [var.external_id]
}

run "no_events_role_unless_asked" {
  command = plan

  assert {
    condition     = length(aws_iam_role.keyron_events) == 0 && output.events_role_arn == null
    error_message = "without event_bus_arn, nothing but the reader role"
  }
}

run "the_events_role_only_puts_events_on_the_keyron_bus" {
  command = plan

  variables {
    event_bus_arn = "arn:aws:events:sa-east-1:123456789012:event-bus/keyron-dev-tnt-acme"
  }

  assert {
    condition = jsondecode(aws_iam_role_policy.keyron_events[0].policy).Statement == [{
      Sid      = "OnlyTheKeyronBus"
      Effect   = "Allow"
      Action   = "events:PutEvents"
      Resource = "arn:aws:events:sa-east-1:123456789012:event-bus/keyron-dev-tnt-acme"
    }]
    error_message = "the events role only puts events on the company's Keyron bus"
  }
  assert {
    condition     = jsondecode(aws_iam_role.keyron_events[0].assume_role_policy).Statement[0].Principal == { Service = "events.amazonaws.com" }
    error_message = "only EventBridge assumes the events role"
  }
}

run "refuses_a_bus_that_is_not_keyrons" {
  command = plan

  variables {
    event_bus_arn = "arn:aws:events:us-east-1:123456789012:event-bus/default"
  }

  expect_failures = [var.event_bus_arn]
}

run "a_region_forwards_only_write_calls" {
  command = plan

  module {
    source = "./events-region"
  }

  variables {
    event_bus_arn   = "arn:aws:events:sa-east-1:123456789012:event-bus/keyron-dev-tnt-acme"
    events_role_arn = "arn:aws:iam::210987654321:role/keyron-events"
  }

  assert {
    condition     = jsondecode(aws_cloudwatch_event_rule.keyron.event_pattern) == { "detail-type" = ["AWS API Call via CloudTrail"], detail = { readOnly = [false] } }
    error_message = "the rule takes only write calls recorded by CloudTrail"
  }
  assert {
    condition     = aws_cloudwatch_event_target.keyron.arn == "arn:aws:events:sa-east-1:123456789012:event-bus/keyron-dev-tnt-acme"
    error_message = "the rule sends only to the Keyron bus"
  }
}

run "pgaudit_sends_only_audit_lines_to_the_keyron_destination" {
  command = plan

  variables {
    pgaudit_destination_arn = "arn:aws:logs:sa-east-1:123456789012:destination:keyron-dev-tnt-acme-pgaudit"
    pgaudit_log_groups      = ["/aws/rds/instance/pagamentos-db/postgresql"]
  }

  assert {
    condition     = aws_cloudwatch_log_subscription_filter.keyron_pgaudit["/aws/rds/instance/pagamentos-db/postgresql"].filter_pattern == "\"AUDIT:\""
    error_message = "only the pgAudit lines leave the log group"
  }
  assert {
    condition     = aws_cloudwatch_log_subscription_filter.keyron_pgaudit["/aws/rds/instance/pagamentos-db/postgresql"].destination_arn == "arn:aws:logs:sa-east-1:123456789012:destination:keyron-dev-tnt-acme-pgaudit"
    error_message = "the lines go only to the Keyron destination"
  }
}

run "no_pgaudit_unless_asked" {
  command = plan

  variables {
    pgaudit_log_groups = ["/aws/rds/instance/pagamentos-db/postgresql"]
  }

  assert {
    condition     = length(aws_cloudwatch_log_subscription_filter.keyron_pgaudit) == 0
    error_message = "without the destination, no subscription filter"
  }
}

run "refuses_a_log_group_that_is_not_rds" {
  command = plan

  variables {
    pgaudit_log_groups = ["/aws/lambda/x"]
  }

  expect_failures = [var.pgaudit_log_groups]
}
