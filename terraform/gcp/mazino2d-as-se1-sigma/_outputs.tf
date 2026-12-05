output "sigma_studio_ci" {
  description = "Values for sigma-studio's google-github-actions/auth step; the github stack sets them as sigma-studio's repository variables."
  value = {
    project_id                 = module.project.project_id
    workload_identity_provider = google_iam_workload_identity_pool_provider.sigma_studio.name
    service_account            = google_service_account.gha_sigma_studio.email
    # Release tags only: reads the YouTube credentials (youtube.tf)
    publish_service_account = google_service_account.gha_sigma_studio_publish.email
  }
}
