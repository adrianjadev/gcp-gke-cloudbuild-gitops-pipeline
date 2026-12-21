data "google_project" "current" {
  project_id = var.project_id
}

locals {
  project_number        = data.google_project.current.number
  default_compute_sa    = "serviceAccount:${local.project_number}-compute@developer.gserviceaccount.com"
  default_cloudbuild_sa = "serviceAccount:${local.project_number}@cloudbuild.gserviceaccount.com"
}

# Secret Manager shell for the Git deploy SSH private key.
# Security rule: never store private key material in Terraform state.
# Upload the actual secret version out-of-band via `gcloud secrets versions add`.
resource "google_secret_manager_secret" "ssh_key" {
  project   = var.project_id
  secret_id = var.ssh_secret_id
  labels    = var.labels

  replication {
    auto {}
  }
}

# Dedicated least-privilege user-managed Cloud Build runner service account.
resource "google_service_account" "cloudbuild_runner" {
  project      = var.project_id
  account_id   = "cb-gitops-runner"
  display_name = "Cloud Build GitOps CI/CD Runner"
  description  = "Least-privilege service account for ${var.app_name} Cloud Build CI/CD pipelines."
}

resource "google_project_iam_member" "runner_roles" {
  for_each = toset([
    "roles/artifactregistry.writer",
    "roles/container.developer",
    "roles/logging.logWriter",
  ])

  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.cloudbuild_runner.email}"
}

# Resource-scoped Secret Manager IAM binding (strictly narrower than project-level binding).
resource "google_secret_manager_secret_iam_member" "runner_ssh_secret_access" {
  project   = var.project_id
  secret_id = google_secret_manager_secret.ssh_key.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.cloudbuild_runner.email}"
}

# Optional GSP1077 lab parity bindings for manual `gcloud builds submit` runs
# that execute under the default Cloud Build or Compute Engine service accounts.
resource "google_secret_manager_secret_iam_member" "default_compute_ssh_access" {
  count = var.grant_default_sa_bindings ? 1 : 0

  project   = var.project_id
  secret_id = google_secret_manager_secret.ssh_key.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = local.default_compute_sa
}

resource "google_secret_manager_secret_iam_member" "default_cloudbuild_ssh_access" {
  count = var.grant_default_sa_bindings ? 1 : 0

  project   = var.project_id
  secret_id = google_secret_manager_secret.ssh_key.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = local.default_cloudbuild_sa
}

resource "google_project_iam_member" "default_cloudbuild_gke_developer" {
  count = var.grant_default_sa_bindings ? 1 : 0

  project = var.project_id
  role    = "roles/container.developer"
  member  = local.default_cloudbuild_sa
}

resource "google_project_iam_member" "default_compute_gke_developer" {
  count = var.grant_default_sa_bindings ? 1 : 0

  project = var.project_id
  role    = "roles/container.developer"
  member  = local.default_compute_sa
}

# Optional 2nd-gen Cloud Build CI/CD triggers (automated GitOps webhook replacement
# for manual `gcloud builds submit` commands in the Gitea lab environment).
resource "google_cloudbuild_trigger" "ci_pipeline" {
  count = var.enable_cloudbuild_triggers ? 1 : 0

  project         = var.project_id
  location        = var.region
  name            = "${var.app_name}-ci-pipeline"
  description     = "CI pipeline: run unit tests, build/push Docker image, and render candidate manifest."
  filename        = "cloudbuild.yaml"
  service_account = google_service_account.cloudbuild_runner.id

  repository_event_config {
    repository = var.app_repository_resource_id
    push {
      branch = "^main$"
    }
  }

  substitutions = {
    _REGION       = var.region
    _AR_REPO      = var.artifact_registry_repo_id
    _IMAGE_NAME   = var.app_name
    _ENV_REPO_URL = var.env_repo_ssh_url
    _SSH_SECRET   = google_secret_manager_secret.ssh_key.secret_id
  }

  depends_on = [
    google_project_iam_member.runner_roles,
    google_secret_manager_secret_iam_member.runner_ssh_secret_access,
  ]
}

resource "google_cloudbuild_trigger" "cd_pipeline" {
  count = var.enable_cloudbuild_triggers ? 1 : 0

  project         = var.project_id
  location        = var.region
  name            = "${var.app_name}-cd-pipeline"
  description     = "CD pipeline: deploy manifest to GKE, verify rollout health, and promote to production branch."
  filename        = "cloudbuild.yaml"
  service_account = google_service_account.cloudbuild_runner.id

  repository_event_config {
    repository = var.env_repository_resource_id
    push {
      branch = "^candidate$"
    }
  }

  substitutions = {
    _REGION       = var.region
    _CLUSTER_NAME = var.cluster_name
    _ENV_REPO_URL = var.env_repo_ssh_url
    _SSH_SECRET   = google_secret_manager_secret.ssh_key.secret_id
  }

  depends_on = [
    google_project_iam_member.runner_roles,
    google_secret_manager_secret_iam_member.runner_ssh_secret_access,
  ]
}
