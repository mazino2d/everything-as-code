terraform {
  required_version = "~> 1.14"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.19"
    }
    # Zips the billing kill switch function source (kill_switch.tf)
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.7"
    }
  }

  backend "gcs" {
    bucket = "mazino2d-as-se1-eac-tfstate"
    prefix = "state/gcp/mazino2d-as-se1-sigma"
  }
}

locals {
  project_id         = "mazino2d-as-se1-sigma"
  region             = "asia-southeast1"
  billing_account_id = "0138D2-6EFA6E-34332E"
}

# Billing Budgets bill API quota to the caller's project, so every request is
# attributed to this project explicitly.
provider "google" {
  project               = local.project_id
  user_project_override = true
  billing_project       = local.project_id
}
