output "sink_writer_identities" {
  description = "Send these to Keyron: each is granted publish rights on the tenant topic only."
  value       = { for project, sink in google_logging_project_sink.keyron : project => sink.writer_identity }
}
