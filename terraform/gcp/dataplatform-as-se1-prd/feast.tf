# Feast registry (registry.db) for the Hacker News feature store: caketool's
# feast catalog backend and data-platform's `feast apply` rewrite it after each
# verified feature build. Versioning keeps earlier registries for rollback.
# us-central1 keeps the bucket inside the Cloud Storage free tier; the registry
# is a few KB, so distance from the asia-southeast1 warehouse does not matter.
resource "google_storage_bucket" "feast_registry" {
  project                     = module.project.project_id
  name                        = "${local.project_id}-feast-registry"
  location                    = "US-CENTRAL1"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }

  lifecycle_rule {
    condition {
      num_newer_versions = 10
      with_state         = "ARCHIVED"
    }
    action {
      type = "Delete"
    }
  }
}

# The registry is overwritten in place, so the pipeline needs objectAdmin
# (create + delete), not just objectCreator.
resource "google_storage_bucket_iam_member" "gha_data_platform_feast_registry" {
  bucket = google_storage_bucket.feast_registry.name
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.gha_data_platform.email}"
}

# Feast's GCS registry store opens the bucket first (storage.buckets.get),
# which objectAdmin does not grant.
resource "google_storage_bucket_iam_member" "gha_data_platform_feast_registry_bucket" {
  bucket = google_storage_bucket.feast_registry.name
  role   = "roles/storage.legacyBucketReader"
  member = "serviceAccount:${google_service_account.gha_data_platform.email}"
}
