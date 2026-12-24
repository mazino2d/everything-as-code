# Artefacts of caketool training runs tracked in Vertex AI Experiments (its
# `vertex` tracker): run configs, feature lists and metric history. Vertex keeps
# only the run metadata (params and summary metrics), never a TensorBoard.
# us-central1 keeps the bucket inside the Cloud Storage free tier; the files are
# a few KB per run. Training runs locally with user credentials for now, so the
# pipeline service account gets no access until a training task runs in CI.
resource "google_storage_bucket" "ml_runs" {
  project                     = module.project.project_id
  name                        = "${local.project_id}-ml-runs"
  location                    = "US-CENTRAL1"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
}
