output "enabled_services" {
  description = "Set of Google Cloud APIs enabled in the target project."
  value       = sort(keys(google_project_service.enabled))
}
