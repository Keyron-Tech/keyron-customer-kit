variable "project_ids" {
  description = "Customer projects connected to Keyron (ADR 0005: specific projects, not the whole organization)."
  type        = list(string)
}

variable "destination_topic" {
  description = "Tenant topic in the Keyron bridge project, as given by Keyron: projects/<bridge>/topics/tenant-<id>-audit-events."
  type        = string
  validation {
    condition     = can(regex("^projects/[a-z][a-z0-9-]{4,28}[a-z0-9]/topics/tenant-[a-z0-9-]+-audit-events$", var.destination_topic))
    error_message = "destination_topic must be a Keyron tenant topic: projects/<project>/topics/tenant-<id>-audit-events."
  }
}

variable "keyron_service_account" {
  description = "Keyron's read-only service account for this tenant, as given by Keyron (tnt-<id>@<bridge>.iam.gserviceaccount.com)."
  type        = string
  validation {
    condition     = can(regex("^tnt-[a-z0-9-]+@[a-z0-9-]+\\.iam\\.gserviceaccount\\.com$", var.keyron_service_account))
    error_message = "keyron_service_account must be a Keyron tenant service account (tnt-<id>@<project>.iam.gserviceaccount.com)."
  }
}

variable "exclusions" {
  description = <<-EOT
    Optional high-volume entries to leave out, each documented and visible here (ADR 0008),
    e.g. Kubernetes leader-election lease renewals. Never used to hide changes.
  EOT
  type = list(object({
    name        = string
    description = string
    filter      = string
  }))
  default = []
}

variable "cloudsql_audit" {
  description = <<-EOT
    Also send the pgAudit entries of Cloud SQL for PostgreSQL (ADR 0023): DDL of any account and
    the writes of the accounts set to audit them. Off by default. The databases also need the
    cloudsql.enable_pgaudit flag and the pgaudit extension (see the README).
  EOT
  type        = bool
  default     = false
}

variable "manage_cloudsql_audit_config" {
  description = "With cloudsql_audit, also turn on the Data Access audit logs of Cloud SQL in each project. Set to false when the audit configuration is managed elsewhere."
  type        = bool
  default     = true
}

variable "os_inventory" {
  description = <<-EOT
    Turn on OS Config in each project (the API and the enable-osconfig=TRUE project metadata), so
    Keyron reads the packages installed in the VMs through Cloud Asset Inventory (ADR 0023). Off by
    default. Nothing is sent through the sink, and no Keyron agent is installed.
  EOT
  type        = bool
  default     = false
}
