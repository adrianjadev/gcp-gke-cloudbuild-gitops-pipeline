variable "project_id" {
  description = "Target Google Cloud project ID."
  type        = string
}

variable "region" {
  description = "Primary GCP region for Cloud Build triggers."
  type        = string
}

variable "app_name" {
  description = "Logical application name used for IAM accounts and trigger naming."
  type        = string
}

variable "cluster_name" {
  description = "Target GKE cluster name for CD deployments."
  type        = string
}

variable "artifact_registry_repo_id" {
  description = "Artifact Registry repository ID for CI container pushes."
  type        = string
}

variable "ssh_secret_id" {
  description = "Secret Manager secret ID storing the Git deploy SSH private key."
  type        = string
}

variable "grant_default_sa_bindings" {
  description = "Grant GSP1077-compatible IAM roles to the default Cloud Build and Compute Engine service accounts."
  type        = bool
  default     = true
}

variable "enable_cloudbuild_triggers" {
  description = "Create declarative 2nd-gen Cloud Build CI/CD triggers."
  type        = bool
  default     = false
}

variable "app_repository_resource_id" {
  description = "2nd-gen Cloud Build repository resource ID for hello-cloudbuild-app."
  type        = string
  default     = ""
}

variable "env_repository_resource_id" {
  description = "2nd-gen Cloud Build repository resource ID for hello-cloudbuild-env."
  type        = string
  default     = ""
}

variable "env_repo_ssh_url" {
  description = "SSH Git URL for the hello-cloudbuild-env repository."
  type        = string
}

variable "labels" {
  description = "Labels applied to Secret Manager secrets."
  type        = map(string)
  default     = {}
}
