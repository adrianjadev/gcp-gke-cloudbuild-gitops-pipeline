variable "project_id" {
  description = "Target Google Cloud project ID."
  type        = string
}

variable "region" {
  description = "GCP region for the regional GKE cluster."
  type        = string
}

variable "cluster_name" {
  description = "Name of the GKE cluster."
  type        = string
}

variable "node_count_per_zone" {
  description = "Worker node count per zone in the regional managed node pool."
  type        = number
  default     = 1
}

variable "node_machine_type" {
  description = "Machine type for GKE worker nodes."
  type        = string
  default     = "e2-medium"
}

variable "node_disk_size_gb" {
  description = "Boot disk size (GB) per GKE worker node."
  type        = number
  default     = 50
}

variable "release_channel" {
  description = "GKE release channel (RAPID, REGULAR, or STABLE)."
  type        = string
  default     = "REGULAR"
}

variable "deletion_protection" {
  description = "Controls Terraform deletion protection on the GKE cluster."
  type        = bool
  default     = false
}

variable "labels" {
  description = "Labels applied to the cluster and worker nodes."
  type        = map(string)
  default     = {}
}
