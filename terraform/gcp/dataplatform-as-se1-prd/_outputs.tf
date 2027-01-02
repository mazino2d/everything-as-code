output "data_platform_ci" {
  description = "Values for data-platform's google-github-actions/auth step; the github stack sets them in data-platform's prd environment."
  value = {
    project_id                 = module.project.project_id
    workload_identity_provider = google_iam_workload_identity_pool_provider.data_platform.name
    service_account            = google_service_account.gha_data_platform.email
  }
}

output "invest_ci" {
  description = "Values for invest's daily workflow; the github stack sets them as invest's repository variables."
  value = {
    workload_identity_provider = google_iam_workload_identity_pool_provider.invest.name
    service_account            = google_service_account.gha_invest.email
    bucket                     = google_storage_bucket.invest.name
  }
}
