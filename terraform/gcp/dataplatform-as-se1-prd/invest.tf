# Private data of mazino2d/invest: market prices, and what its daily run concluded
# from them. The repo is public, so nothing but this bucket may hold the data.
# us-central1 keeps it inside the Cloud Storage free tier (5 GB); all stocks
# together are a few MB.
resource "google_storage_bucket" "invest" {
  project                     = module.project.project_id
  name                        = "${local.project_id}-invest"
  location                    = "US-CENTRAL1"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  # Each run replaces the price files, so a bad run can be undone for 30 days.
  versioning {
    enabled = true
  }

  lifecycle_rule {
    condition {
      days_since_noncurrent_time = 30
    }
    action {
      type = "Delete"
    }
  }
}

# Keyless auth for invest's daily workflow. Only main may sign in: pull requests
# test against made-up data.
resource "google_iam_workload_identity_pool_provider" "invest" {
  project                            = module.project.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "invest"
  display_name                       = "mazino2d/invest"

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.repository" = "assertion.repository"
    "attribute.ref"        = "assertion.ref"
  }
  attribute_condition = "assertion.repository == 'mazino2d/invest' && assertion.ref == 'refs/heads/main'"

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account" "gha_invest" {
  project      = module.project.project_id
  account_id   = "gha-invest"
  display_name = "GitHub Actions invest"
}

resource "google_service_account_iam_member" "gha_invest_wif" {
  service_account_id = google_service_account.gha_invest.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/mazino2d/invest"
}

# Its only access: it can reach neither the warehouse nor any billed API.
resource "google_storage_bucket_iam_member" "gha_invest" {
  for_each = toset(["roles/storage.objectUser", "roles/storage.legacyBucketReader"])

  bucket = google_storage_bucket.invest.name
  role   = each.value
  member = "serviceAccount:${google_service_account.gha_invest.email}"
}
