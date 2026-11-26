variable "keyron_principal_arn" {
  description = "The Keyron identity allowed to assume the reader role, shown in Keyron under Administration > Connect your cloud (arn:aws:iam::<keyron-account>:role/...)."
  type        = string

  validation {
    condition     = can(regex("^arn:aws:iam::[0-9]{12}:role/[A-Za-z0-9+=,.@_/-]+$", var.keyron_principal_arn))
    error_message = "keyron_principal_arn must be the ARN of an IAM role, as shown in Keyron."
  }
}

variable "external_id" {
  description = "Your company's ExternalId, shown in Keyron under Administration > Connect your cloud. Keyron sends it on every AssumeRole; without it the role cannot be assumed."
  type        = string

  validation {
    # The length is checked apart: RE2 refuses repetition counts over 1000.
    condition     = length(var.external_id) >= 16 && length(var.external_id) <= 1224 && can(regex("^[A-Za-z0-9+=,.@:/_-]+$", var.external_id))
    error_message = "external_id must be the value shown in Keyron."
  }
}

variable "tags" {
  description = "Tags added to the role."
  type        = map(string)
  default     = {}
}
