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
