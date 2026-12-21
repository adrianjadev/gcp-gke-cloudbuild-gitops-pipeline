variable "project_id" {
  description = "Target Google Cloud project ID."
  type        = string
}

variable "services" {
  description = "Google Cloud APIs required for GKE, Cloud Build, Artifact Registry, Secret Manager, and Artifact Analysis."
  type        = set(string)
  default = [
    "artifactregistry.googleapis.com",
    "cloudbuild.googleapis.com",
    "compute.googleapis.com",
    "container.googleapis.com",
    "containeranalysis.googleapis.com",
    "iam.googleapis.com",
    "secretmanager.googleapis.com",
  ]
}
