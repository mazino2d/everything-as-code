# Publishing sigma-studio's episodes to its YouTube channel. Only release tags
# may publish: pull requests can narrate (gha-sigma-studio) but never reach the
# channel's credentials.

resource "google_service_account" "gha_sigma_studio_publish" {
  project      = module.project.project_id
  account_id   = "gha-sigma-studio-publish"
  display_name = "GitHub Actions sigma-studio publish (tags only)"
}

resource "google_service_account_iam_member" "gha_sigma_studio_publish_wif" {
  service_account_id = google_service_account.gha_sigma_studio_publish.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.ref_type/tag"
}

# OAuth client and refresh token of the channel, as JSON:
# {"client_id": "...", "client_secret": "...", "refresh_token": "..."}.
# The value is added by hand (see _docs/setup.md), never through Terraform,
# so it stays out of the state.
resource "google_secret_manager_secret" "youtube_oauth" {
  project   = module.project.project_id
  secret_id = "youtube-oauth"

  replication {
    auto {}
  }

  depends_on = [module.project]
}

resource "google_secret_manager_secret_iam_member" "youtube_oauth_publish" {
  project   = module.project.project_id
  secret_id = google_secret_manager_secret.youtube_oauth.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.gha_sigma_studio_publish.email}"
}
