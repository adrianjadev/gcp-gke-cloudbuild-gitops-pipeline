module "apis" {
  source = "./modules/apis"

  project_id = var.project_id
}

module "artifact_registry" {
  source = "./modules/artifact_registry"

  project_id       = var.project_id
  region           = var.region
  repository_id    = var.artifact_registry_repo_id
  image_keep_count = var.image_keep_count
  labels           = var.labels

  depends_on = [module.apis]
}

module "gke_cluster" {
  source = "./modules/gke_cluster"

  project_id          = var.project_id
  region              = var.region
  cluster_name        = var.cluster_name
  node_count_per_zone = var.node_count_per_zone
  node_machine_type   = var.node_machine_type
  node_disk_size_gb   = var.node_disk_size_gb
  release_channel     = var.release_channel
  deletion_protection = var.deletion_protection
  labels              = var.labels

  depends_on = [module.apis]
}

module "iam_secrets" {
  source = "./modules/iam_secrets"

  project_id                 = var.project_id
  region                     = var.region
  app_name                   = var.app_name
  cluster_name               = module.gke_cluster.cluster_name
  artifact_registry_repo_id  = module.artifact_registry.repository_id
  ssh_secret_id              = var.ssh_secret_id
  grant_default_sa_bindings  = var.grant_default_sa_bindings
  enable_cloudbuild_triggers = var.enable_cloudbuild_triggers
  app_repository_resource_id = var.app_repository_resource_id
  env_repository_resource_id = var.env_repository_resource_id
  env_repo_ssh_url           = var.env_repo_ssh_url
  labels                     = var.labels

  depends_on = [module.apis, module.artifact_registry, module.gke_cluster]
}
