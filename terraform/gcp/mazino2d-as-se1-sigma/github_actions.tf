# Keyless auth for mazino2d/sigma-studio's GitHub Actions: preview renders on
# same-repo PRs and final renders on tags both narrate with Text-to-Speech, so
# any ref is allowed. Fork PRs get no OIDC token.
resource "google_iam_workload_identity_pool" "github" {
  project                   = module.project.project_id
  workload_identity_pool_id = "github"
  display_name              = "GitHub Actions"
}

resource "google_iam_workload_identity_pool_provider" "sigma_studio" {
  project                            = module.project.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "sigma-studio"
  display_name                       = "mazino2d/sigma-studio"

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.repository" = "assertion.repository"
    "attribute.ref"        = "assertion.ref"
  }
  attribute_condition = "assertion.repository == 'mazino2d/sigma-studio'"

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account" "gha_sigma_studio" {
  project      = module.project.project_id
  account_id   = "gha-sigma-studio"
  display_name = "GitHub Actions sigma-studio"
}

resource "google_service_account_iam_member" "gha_sigma_studio_wif" {
  service_account_id = google_service_account.gha_sigma_studio.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/mazino2d/sigma-studio"
}

# Text-to-Speech has no IAM role of its own: a caller only needs to bill the
# request to this project.
resource "google_project_iam_member" "gha_sigma_studio" {
  project = module.project.project_id
  role    = "roles/serviceusage.serviceUsageConsumer"
  member  = "serviceAccount:${google_service_account.gha_sigma_studio.email}"
}

# The Gemini voices (gemini-2.5-*-tts) are served by Vertex AI, which does
# check IAM: Vertex AI User lets the release workflow call them.
resource "google_project_iam_member" "gha_sigma_studio_vertex" {
  project = module.project.project_id
  role    = "roles/aiplatform.user"
  member  = "serviceAccount:${google_service_account.gha_sigma_studio.email}"
}
