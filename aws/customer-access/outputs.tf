output "role_arn" {
  description = "The reader role Keyron assumes. Its account id is what you send back in Keyron."
  value       = aws_iam_role.keyron_reader.arn
}

output "account_id" {
  description = "This account's id, to send back in Keyron with the regions you use."
  value       = data.aws_caller_identity.current.account_id
}
