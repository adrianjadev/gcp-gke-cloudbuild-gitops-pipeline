variable "project_id" {
  description = "Target Google Cloud project ID."
  type        = string
}

variable "region" {
  description = "GCP region where the Artifact Registry Docker repository is created."
  type        = string
}

variable "repository_id" {
  description = "Artifact Registry repository ID."
  type        = string
}

variable "image_keep_count" {
  description = "Number of most recent container image versions to retain."
  type        = number
  default     = 10
}

variable "labels" {
  description = "Resource labels applied to the repository."
  type        = map(string)
  default     = {}
}
