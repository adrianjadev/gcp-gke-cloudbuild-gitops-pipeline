# Minimal standalone example invoking the root GKE Cloud Build GitOps module.
# Replace `project_id` with your own sandbox Google Cloud project ID.

module "gke_gitops_pipeline" {
  source = "../.."

  project_id                = "your-sandbox-gcp-project-id"
  region                    = "us-east1"
  app_name                  = "hello-cloudbuild"
  artifact_registry_repo_id = "my-repository"
  cluster_name              = "hello-cloudbuild"
  node_count_per_zone       = 1
  node_machine_type         = "e2-medium"
  deletion_protection       = false
  ssh_secret_id             = "ssh_key_secret"
  grant_default_sa_bindings = true
}

output "artifact_registry_url" {
  value = module.gke_gitops_pipeline.artifact_registry_url
}

output "gke_get_credentials_command" {
  value = module.gke_gitops_pipeline.gke_get_credentials_command
}

output "cloudbuild_runner_sa_email" {
  value = module.gke_gitops_pipeline.cloudbuild_runner_sa_email
}
