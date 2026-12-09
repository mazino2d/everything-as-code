# Narration takes for sigma-studio, kept once they are made: a PR's preview
# synthesises the scenes missing here and stores them, and the tag build only
# downloads them, so what goes live is the take reviewed in the preview
# (Gemini voices give a different take on every call).
# us-central1 keeps it inside the Cloud Storage free tier (5 GB; an episode's
# takes are a few MB).
resource "google_storage_bucket" "voice" {
  project                     = module.project.project_id
  name                        = "${local.project_id}-voice"
  location                    = "US-CENTRAL1"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
}

# Create and read, but not overwrite or delete: a stored take never changes.
resource "google_storage_bucket_iam_member" "gha_sigma_studio_voice" {
  for_each = toset(["roles/storage.objectCreator", "roles/storage.objectViewer"])
  bucket   = google_storage_bucket.voice.name
  role     = each.value
  member   = "serviceAccount:${google_service_account.gha_sigma_studio.email}"
}
