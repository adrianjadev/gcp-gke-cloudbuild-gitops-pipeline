output "ssh_secret_id" {
  description = "Full Secret Manager secret resource ID."
  value       = google_secret_manager_secret.ssh_key.id
}

output "cloudbuild_runner_sa_email" {
  description = "Email address of the dedicated least-privilege Cloud Build runner service account."
  value       = google_service_account.cloudbuild_runner.email
}

output "trigger_ids" {
  description = "Map of created Cloud Build trigger IDs."
  value = var.enable_cloudbuild_triggers ? {
    ci = google_cloudbuild_trigger.ci_pipeline[0].trigger_id
    cd = google_cloudbuild_trigger.cd_pipeline[0].trigger_id
  } : {}
}
