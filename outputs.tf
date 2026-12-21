output "enabled_apis" {
  description = "List of Google Cloud APIs enabled by the APIs module."
  value       = module.apis.enabled_services
}

output "artifact_registry_url" {
  description = "Full Docker Artifact Registry base path for pushing versioned images."
  value       = module.artifact_registry.docker_repository_url
}

output "gke_cluster_name" {
  description = "Name of the provisioned regional GKE cluster."
  value       = module.gke_cluster.cluster_name
}

output "gke_cluster_endpoint" {
  description = "Control plane IP endpoint of the GKE cluster."
  value       = module.gke_cluster.cluster_endpoint
  sensitive   = true
}

output "gke_get_credentials_command" {
  description = "Ready-to-run gcloud command to configure local kubectl access."
  value       = "gcloud container clusters get-credentials ${module.gke_cluster.cluster_name} --region ${var.region} --project ${var.project_id}"
}

output "ssh_secret_id" {
  description = "Secret Manager resource ID for the Git deploy SSH private key."
  value       = module.iam_secrets.ssh_secret_id
}

output "cloudbuild_runner_sa_email" {
  description = "Dedicated least-privilege user-managed service account email for Cloud Build executions."
  value       = module.iam_secrets.cloudbuild_runner_sa_email
}

output "cloudbuild_trigger_ids" {
  description = "Map of optional 2nd-gen Cloud Build trigger IDs (populated when enable_cloudbuild_triggers = true)."
  value       = module.iam_secrets.trigger_ids
}
