variable "event_bus_arn" {
  description = "Your company's event bus in Keyron (the same value as in the main module)."
  type        = string

  validation {
    condition     = can(regex("^arn:aws:events:sa-east-1:[0-9]{12}:event-bus/keyron-[a-z][a-z0-9]{1,7}-tnt-[a-z][a-z0-9-]{1,24}[a-z0-9]$", var.event_bus_arn))
    error_message = "event_bus_arn must be the Keyron event bus shown in Keyron (in sa-east-1)."
  }
}

variable "events_role_arn" {
  description = "The keyron-events role, output events_role_arn of the main module."
  type        = string

  validation {
    condition     = can(regex("^arn:aws:iam::[0-9]{12}:role/keyron-events$", var.events_role_arn))
    error_message = "events_role_arn must be the keyron-events role of the main module."
  }
}

variable "tags" {
  description = "Tags added to the rule."
  type        = map(string)
  default     = {}
}
