module "project" {
  source             = "./_modules/gcp-project"
  project_id         = local.project_id
  billing_account_id = local.billing_account_id
  services = [
    "iam.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "serviceusage.googleapis.com",
    # Workload Identity Federation for sigma-studio's GitHub Actions (github_actions.tf)
    "sts.googleapis.com",
    "iamcredentials.googleapis.com",
    # texttospeech and aiplatform (the Gemini voices) were removed on
    # 2026-12-18: sigma-studio narrates with VieNeu-TTS on its runner. The
    # module never disables a service it stops managing, so both were
    # disabled by hand (_docs/setup.md).
    # sigma-studio's YouTube uploads: its OAuth client lives in this project,
    # so the calls count against this project's YouTube quota
    "youtube.googleapis.com",
    # Budget alerts and the billing kill switch (budget.tf, kill_switch.tf)
    "cloudbilling.googleapis.com",
    "billingbudgets.googleapis.com",
    "pubsub.googleapis.com",
    "cloudfunctions.googleapis.com",
    "run.googleapis.com",
    "cloudbuild.googleapis.com",
    "artifactregistry.googleapis.com",
    "eventarc.googleapis.com",
    "storage.googleapis.com",
    "logging.googleapis.com",
  ]
}
