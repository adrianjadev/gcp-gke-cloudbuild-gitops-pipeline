variable "project_id" {
  description = "Target Google Cloud project ID where the GKE cluster, Artifact Registry, Secret Manager, and IAM bindings are provisioned."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "project_id must be a valid GCP project ID (6-30 lowercase letters, digits, or hyphens)."
  }
}

variable "region" {
  description = "Primary Google Cloud region for the GKE cluster, Artifact Registry repository, and Cloud Build triggers."
  type        = string
  default     = "us-east1"

  validation {
    condition     = can(regex("^[a-z]+-[a-z]+[0-9]$", var.region))
    error_message = "region must be a valid GCP region identifier (for example: us-east1, us-central1, europe-west1)."
  }
}

variable "app_name" {
  description = "Logical application and workload name used for naming the GKE cluster and container images."
  type        = string
  default     = "hello-cloudbuild"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,38}[a-z0-9]$", var.app_name))
    error_message = "app_name must contain only lowercase alphanumeric characters and hyphens (3-40 characters)."
  }
}

variable "artifact_registry_repo_id" {
  description = "Artifact Registry Docker repository ID (matches 'my-repository' from GSP1077)."
  type        = string
  default     = "my-repository"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,61}[a-z0-9]$", var.artifact_registry_repo_id))
    error_message = "artifact_registry_repo_id must be lowercase alphanumeric with hyphens."
  }
}

variable "image_keep_count" {
  description = "Number of most recent container image versions retained by the Artifact Registry cleanup policy."
  type        = number
  default     = 10

  validation {
    condition     = var.image_keep_count >= 1 && var.image_keep_count <= 100
    error_message = "image_keep_count must be between 1 and 100."
  }
}

variable "cluster_name" {
  description = "Name of the regional GKE cluster (matches 'hello-cloudbuild' from GSP1077)."
  type        = string
  default     = "hello-cloudbuild"
}

variable "node_count_per_zone" {
  description = "Number of GKE worker nodes per zone in the regional managed node pool (1 per zone = 3 nodes across 3 zones)."
  type        = number
  default     = 1

  validation {
    condition     = var.node_count_per_zone >= 1 && var.node_count_per_zone <= 5
    error_message = "node_count_per_zone must be between 1 and 5 to prevent accidental quota exhaustion."
  }
}

variable "node_machine_type" {
  description = "Compute Engine machine type for GKE worker nodes."
  type        = string
  default     = "e2-medium"
}

variable "node_disk_size_gb" {
  description = "Boot disk size in GB for each GKE worker node."
  type        = number
  default     = 50

  validation {
    condition     = var.node_disk_size_gb >= 30 && var.node_disk_size_gb <= 200
    error_message = "node_disk_size_gb must be between 30 and 200 GB."
  }
}

variable "release_channel" {
  description = "GKE release channel for automated control plane and node upgrades (RAPID, REGULAR, STABLE)."
  type        = string
  default     = "REGULAR"

  validation {
    condition     = contains(["RAPID", "REGULAR", "STABLE"], var.release_channel)
    error_message = "release_channel must be one of RAPID, REGULAR, or STABLE."
  }
}

variable "deletion_protection" {
  description = "Whether to protect the GKE cluster from terraform destroy. Set false for ephemeral lab/sandbox environments and true for production."
  type        = bool
  default     = false
}

variable "ssh_secret_id" {
  description = "Secret Manager secret ID storing the Git deploy SSH private key (matches 'ssh_key_secret' from GSP1077)."
  type        = string
  default     = "ssh_key_secret"
}

variable "grant_default_sa_bindings" {
  description = "Also grant least-privilege secretAccessor and container.developer roles to the default Compute/Cloud Build service accounts for full GSP1077 parity."
  type        = bool
  default     = true
}

variable "enable_cloudbuild_triggers" {
  description = "Enable declarative 2nd-gen Cloud Build triggers for the app and env Git repositories. Requires pre-configured Cloud Build repository connections."
  type        = bool
  default     = false
}

variable "app_repository_resource_id" {
  description = "Full Cloud Build 2nd-gen repository resource ID for hello-cloudbuild-app (required only when enable_cloudbuild_triggers = true)."
  type        = string
  default     = ""
}

variable "env_repository_resource_id" {
  description = "Full Cloud Build 2nd-gen repository resource ID for hello-cloudbuild-env (required only when enable_cloudbuild_triggers = true)."
  type        = string
  default     = ""
}

variable "env_repo_ssh_url" {
  description = "SSH Git remote URL for the hello-cloudbuild-env manifest repository (for example: git@github.com:org/hello-cloudbuild-env.git)."
  type        = string
  default     = "git@github.com:your-org/hello-cloudbuild-env.git"
}

variable "labels" {
  description = "Common GCP resource labels applied across provisioned resources."
  type        = map(string)
  default = {
    managed_by = "terraform"
    workload   = "gke-cloudbuild-gitops"
    lab_ref    = "gsp1077"
  }
}
