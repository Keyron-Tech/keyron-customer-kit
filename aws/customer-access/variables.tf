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

variable "event_bus_arn" {
  description = "Optional. Your company's event bus in Keyron, shown under Administration > Connect your cloud. With it, this module also creates the keyron-events role, which the events-region rules use to send write calls of this account to that bus, and nothing else."
  type        = string
  default     = null

  validation {
    condition     = var.event_bus_arn == null || can(regex("^arn:aws:events:sa-east-1:[0-9]{12}:event-bus/keyron-[a-z][a-z0-9]{1,7}-tnt-[a-z][a-z0-9-]{1,24}[a-z0-9]$", var.event_bus_arn))
    error_message = "event_bus_arn must be the Keyron event bus shown in Keyron (in sa-east-1)."
  }
}

variable "pgaudit_destination_arn" {
  description = "Optional. Your company's pgAudit destination in Keyron, shown under Administration > Connect your cloud. With it and pgaudit_log_groups, the AUDIT lines of those RDS logs go to Keyron, which keeps only who, when, the object and the kind of command, never the statement."
  type        = string
  default     = null

  validation {
    condition     = var.pgaudit_destination_arn == null || can(regex("^arn:aws:logs:sa-east-1:[0-9]{12}:destination:keyron-[a-z][a-z0-9]{1,7}-tnt-[a-z][a-z0-9-]{1,24}[a-z0-9]-pgaudit$", var.pgaudit_destination_arn))
    error_message = "pgaudit_destination_arn must be the Keyron pgAudit destination shown in Keyron (in sa-east-1)."
  }
}

variable "pgaudit_log_groups" {
  description = "The postgresql log groups of your RDS instances in sa-east-1 with pgAudit on, e.g. /aws/rds/instance/<instance>/postgresql."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for g in var.pgaudit_log_groups : can(regex("^/aws/rds/(instance|cluster)/[A-Za-z0-9-]{1,63}/postgresql$", g))])
    error_message = "pgaudit_log_groups are RDS postgresql log groups: /aws/rds/instance/<instance>/postgresql."
  }
}
