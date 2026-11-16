# Offline checks with a mocked provider: what the customer grants Keyron is exactly what ADR 0005
# and ADR 0008 say, and nothing else.

mock_provider "google" {}

variables {
  project_ids            = ["customer-prod", "customer-staging"]
  destination_topic      = "projects/keyron-bridge-test/topics/tenant-acme-audit-events"
  keyron_service_account = "tnt-acme@keyron-bridge-test.iam.gserviceaccount.com"
}

run "one_admin_activity_sink_per_project" {
  command = plan

  assert {
    condition     = length(google_logging_project_sink.keyron) == 2
    error_message = "one sink per connected project"
  }
  assert {
    condition = alltrue([
      for sink in google_logging_project_sink.keyron :
      sink.filter == "logName:\"cloudaudit.googleapis.com%2Factivity\"" &&
      sink.destination == "pubsub.googleapis.com/projects/keyron-bridge-test/topics/tenant-acme-audit-events" &&
      sink.unique_writer_identity
    ])
    error_message = "sinks send Admin Activity only, to the tenant topic, with their own writer identity"
  }
  assert {
    condition     = length(google_project_iam_audit_config.cloudsql) == 0
    error_message = "without cloudsql_audit, no audit configuration is changed"
  }
  assert {
    condition     = length(google_project_service.osconfig) == 0 && length(google_compute_project_metadata_item.enable_osconfig) == 0
    error_message = "without os_inventory, OS Config is left alone"
  }
}

run "os_inventory_turns_on_os_config_only" {
  command = plan

  variables {
    os_inventory = true
  }

  assert {
    condition = alltrue([
      for item in google_compute_project_metadata_item.enable_osconfig :
      item.key == "enable-osconfig" && item.value == "TRUE"
    ]) && length(google_compute_project_metadata_item.enable_osconfig) == 2
    error_message = "the enable-osconfig project metadata is set in each connected project"
  }
  assert {
    condition = alltrue([
      for api in google_project_service.osconfig : api.service == "osconfig.googleapis.com"
    ]) && length(google_project_service.osconfig) == 2
    error_message = "the OS Config API is enabled in each connected project"
  }
  assert {
    condition = alltrue([
      for sink in google_logging_project_sink.keyron :
      sink.filter == "logName:\"cloudaudit.googleapis.com%2Factivity\""
    ])
    error_message = "the sink filter does not change: the inventory comes through Cloud Asset Inventory"
  }
  assert {
    condition     = toset([for grant in google_project_iam_member.keyron_read_only : grant.role]) == toset(["roles/cloudasset.viewer", "roles/browser"])
    error_message = "no new role for Keyron"
  }
}

run "cloudsql_audit_adds_only_the_pgaudit_entries" {
  command = plan

  variables {
    cloudsql_audit = true
  }

  assert {
    condition = alltrue([
      for sink in google_logging_project_sink.keyron :
      sink.filter == "(logName:\"cloudaudit.googleapis.com%2Factivity\") OR (logName:\"cloudaudit.googleapis.com%2Fdata_access\" AND resource.type=\"cloudsql_database\" AND protoPayload.request.\"@type\"=\"type.googleapis.com/google.cloud.sql.audit.v1.PgAuditEntry\")"
    ])
    error_message = "only the Cloud SQL pgAudit entries join Admin Activity, no other Data Access log"
  }
  assert {
    condition = alltrue([
      for config in google_project_iam_audit_config.cloudsql :
      config.service == "cloudsql.googleapis.com"
    ]) && length(google_project_iam_audit_config.cloudsql) == 2
    error_message = "Data Access is turned on for Cloud SQL only, in each connected project"
  }
}

run "cloudsql_audit_without_touching_the_audit_configuration" {
  command = plan

  variables {
    cloudsql_audit               = true
    manage_cloudsql_audit_config = false
  }

  assert {
    condition     = length(google_project_iam_audit_config.cloudsql) == 0
    error_message = "the audit configuration is left alone when it is managed elsewhere"
  }
}

run "keyron_gets_read_only_roles_only" {
  command = plan

  assert {
    condition     = toset([for grant in google_project_iam_member.keyron_read_only : grant.role]) == toset(["roles/cloudasset.viewer", "roles/browser"])
    error_message = "Keyron's service account gets exactly cloudasset.viewer and browser"
  }
  assert {
    condition     = length(google_project_iam_member.keyron_read_only) == 4
    error_message = "two read-only roles per connected project"
  }
  assert {
    condition = alltrue([
      for grant in google_project_iam_member.keyron_read_only :
      grant.member == "serviceAccount:tnt-acme@keyron-bridge-test.iam.gserviceaccount.com"
    ])
    error_message = "roles go to Keyron's tenant service account only"
  }
}

run "rejects_a_destination_outside_keyron_tenant_topics" {
  command = plan

  variables {
    destination_topic = "projects/attacker-project/topics/anything"
  }

  expect_failures = [var.destination_topic]
}
