# Module the customer applies in their own GCP organization (ADR 0005, ADR 0008). It is the whole
# footprint of Keyron in the customer's projects, so it is small on purpose and reviewable:
#
# 1. A log sink per connected project that sends Admin Activity audit logs (configuration
#    writes, including Kubernetes API writes on GKE) to the tenant's topic in Keyron. Data Access
#    logs are not sent, except, when `cloudsql_audit` is on, the pgAudit entries of Cloud SQL
#    (ADR 0023): DDL of any account and the writes of the accounts the customer chose to audit.
#    The customer sees and controls the filter below.
# 2. Read-only roles for Keyron's tenant service account: Cloud Asset Inventory viewer and
#    browser (project metadata). Nothing else, no keys.
# 3. Optional, `os_inventory`: OS Config turned on in the project, so the read-only role also sees
#    the packages installed in the VMs (ADR 0023).
#
# After applying, send Keyron the `sink_writer_identities` output: Keyron grants each identity
# publish rights on the tenant topic only.

locals {
  # Admin Activity audit logs only. Their log name is URL-encoded in the filter.
  admin_activity_filter = "logName:\"cloudaudit.googleapis.com%2Factivity\""

  # Optional (ADR 0023): only the pgAudit entries of Cloud SQL for PostgreSQL, no other Data
  # Access log. Keyron drops the statement text and its parameters before storing anything.
  cloudsql_pgaudit_filter = "logName:\"cloudaudit.googleapis.com%2Fdata_access\" AND resource.type=\"cloudsql_database\" AND protoPayload.request.\"@type\"=\"type.googleapis.com/google.cloud.sql.audit.v1.PgAuditEntry\""

  sink_filter = var.cloudsql_audit ? "(${local.admin_activity_filter}) OR (${local.cloudsql_pgaudit_filter})" : local.admin_activity_filter

  read_only_roles = ["roles/cloudasset.viewer", "roles/browser"]

  project_role_pairs = {
    for pair in setproduct(var.project_ids, local.read_only_roles) :
    "${pair[0]}/${pair[1]}" => { project = pair[0], role = pair[1] }
  }
}

resource "google_logging_project_sink" "keyron" {
  for_each = toset(var.project_ids)

  project                = each.value
  name                   = "keyron-admin-activity"
  description            = var.cloudsql_audit ? "Admin Activity audit logs and Cloud SQL pgAudit entries to Keyron (tenant topic ${var.destination_topic})." : "Admin Activity audit logs to Keyron (tenant topic ${var.destination_topic})."
  destination            = "pubsub.googleapis.com/${var.destination_topic}"
  filter                 = local.sink_filter
  unique_writer_identity = true

  dynamic "exclusions" {
    for_each = var.exclusions
    content {
      name        = exclusions.value.name
      description = exclusions.value.description
      filter      = exclusions.value.filter
    }
  }
}

resource "google_project_iam_member" "keyron_read_only" {
  for_each = local.project_role_pairs

  project = each.value.project
  role    = each.value.role
  member  = "serviceAccount:${var.keyron_service_account}"
}

# The Data Access audit logs of Cloud SQL, needed for the pgAudit entries to be written at all.
# Authoritative for cloudsql.googleapis.com in each project: a customer that already manages the
# audit configuration elsewhere sets manage_cloudsql_audit_config = false.
resource "google_project_iam_audit_config" "cloudsql" {
  for_each = var.cloudsql_audit && var.manage_cloudsql_audit_config ? toset(var.project_ids) : toset([])

  project = each.value
  service = "cloudsql.googleapis.com"

  audit_log_config {
    log_type = "DATA_WRITE"
  }
  audit_log_config {
    log_type = "DATA_READ"
  }
}

# OS Config (VM Manager), for the package inventory of the VMs (ADR 0023, increment 11.5b): the
# API and the project metadata that turns on the agent already in Google's public images. Nothing
# goes through the sink: Keyron reads the inventory through Cloud Asset Inventory, with the same
# read-only role. A VM can still opt out with its own enable-osconfig=FALSE metadata.
resource "google_project_service" "osconfig" {
  for_each = var.os_inventory ? toset(var.project_ids) : toset([])

  project            = each.value
  service            = "osconfig.googleapis.com"
  disable_on_destroy = false
}

resource "google_compute_project_metadata_item" "enable_osconfig" {
  for_each = var.os_inventory ? toset(var.project_ids) : toset([])

  project = each.value
  key     = "enable-osconfig"
  value   = "TRUE"

  depends_on = [google_project_service.osconfig]
}
