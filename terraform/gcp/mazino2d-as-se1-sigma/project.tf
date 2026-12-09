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
    # Narration for sigma-studio's episodes: Text-to-Speech serves the Gemini
    # voices (gemini-2.5-*-tts), which run on Vertex AI
    "texttospeech.googleapis.com",
    "aiplatform.googleapis.com",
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
