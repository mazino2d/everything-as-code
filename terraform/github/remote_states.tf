# ===================================================================
# Remote state of other stacks
# ===================================================================
# Each repo's Actions variables and secrets (actions.tf) are read from here.
# Until a stack has applied, its outputs fall back to the defaults and the
# variables and secrets built from them are left out.

# Keyless BigQuery access for data-platform's workflows (WIF provider and
# service account), and invest's private bucket.
data "terraform_remote_state" "dataplatform" {
  backend = "gcs"

  config = {
    bucket = "mazino2d-as-se1-eac-tfstate"
    prefix = "state/gcp/dataplatform-as-se1-prd"
  }

  defaults = {
    data_platform_ci = null
    invest_ci        = null
  }
}

# The same for the dev warehouse, used by data-platform's dev environment.
data "terraform_remote_state" "dataplatform_dev" {
  backend = "gcs"

  config = {
    bucket = "mazino2d-as-se1-eac-tfstate"
    prefix = "state/gcp/dataplatform-as-se1-dev"
  }

  defaults = {
    data_platform_ci = null
  }
}

# Keyless voice-bucket access for sigma-studio's renders.
data "terraform_remote_state" "sigma" {
  backend = "gcs"

  config = {
    bucket = "mazino2d-as-se1-eac-tfstate"
    prefix = "state/gcp/mazino2d-as-se1-sigma"
  }

  defaults = {
    sigma_studio_ci = null
  }
}

# reCAPTCHA site key for App Check on web, built into sim-split's web release
# (firebase_deploy.yml), and the deploy identity for the prd environment.
data "terraform_remote_state" "simsplit" {
  backend = "gcs"

  config = {
    bucket = "mazino2d-as-se1-eac-tfstate"
    prefix = "state/gcp/simsplit-as-se1-prd"
  }

  defaults = {
    firebase          = null
    firebase_deployer = null
    app_check         = null
    telemetry         = null
  }
}

# sim-split's dev Firebase project: deploy identity, reCAPTCHA site key and
# telemetry endpoint for dev builds and deploys.
data "terraform_remote_state" "simsplit_dev" {
  backend = "gcs"

  config = {
    bucket = "mazino2d-as-se1-eac-tfstate"
    prefix = "state/gcp/simsplit-as-se1-dev"
  }

  defaults = {
    firebase          = null
    firebase_deployer = null
    app_check         = null
    telemetry         = null
  }
}

# Workers deploy token and Realtime SFU app for a3spy, Pages projects and deploy tokens for the
# data-platform and invest dashboards.
data "terraform_remote_state" "cloudflare" {
  backend = "gcs"

  config = {
    bucket = "mazino2d-as-se1-eac-tfstate"
    prefix = "state/cloudflare"
  }

  defaults = {
    account_id              = null
    workers_deployer_tokens = {}
    dashboard               = null
    dashboard_dev           = null
    invest_dashboard        = null
    realtime_apps           = {}
  }
}

locals {
  cloudflare_account_id      = try(data.terraform_remote_state.cloudflare.outputs.account_id, null)
  data_platform_dashboard    = data.terraform_remote_state.cloudflare.outputs.dashboard
  invest_dashboard           = data.terraform_remote_state.cloudflare.outputs.invest_dashboard
  a3spy_cloudflare_api_token = lookup(data.terraform_remote_state.cloudflare.outputs.workers_deployer_tokens, "a3spy", null)
  a3spy_realtime_app         = lookup(data.terraform_remote_state.cloudflare.outputs.realtime_apps, "a3spy", null)
  sim_split_environment_variables = {
    dev = {
      FIREBASE_PROJECT               = try(data.terraform_remote_state.simsplit_dev.outputs.firebase.project_id, null)
      GCP_WORKLOAD_IDENTITY_PROVIDER = try(data.terraform_remote_state.simsplit_dev.outputs.firebase_deployer.workload_identity_provider, null)
      GCP_FIREBASE_DEPLOYER          = try(data.terraform_remote_state.simsplit_dev.outputs.firebase_deployer.service_account, null)
      RECAPTCHA_ENTERPRISE_SITE_KEY  = try(data.terraform_remote_state.simsplit_dev.outputs.app_check.recaptcha_site_key, null)
      TELEMETRY_URL                  = try(data.terraform_remote_state.simsplit_dev.outputs.telemetry.url, null)
      TELEMETRY_IMAGE_REPOSITORY     = try(data.terraform_remote_state.simsplit_dev.outputs.telemetry.image_repository, null)
      GCP_TELEMETRY_DEPLOYER         = try(data.terraform_remote_state.simsplit_dev.outputs.telemetry.deployer_service_account, null)
      CRM_IMAGE_REPOSITORY           = try(data.terraform_remote_state.simsplit_dev.outputs.crm.image_repository, null)
      GCP_CRM_DEPLOYER               = try(data.terraform_remote_state.simsplit_dev.outputs.crm.deployer_service_account, null)
      # Web Push certificate (public key) from Firebase console → Cloud Messaging;
      # there is no API to create it (simsplit-as-se1-dev/_docs/setup.md).
      FCM_VAPID_KEY = "BC-5JIKP68desB8Y397OuQd3RcAgRvFCJXYUpwFia4-NttPNIKn0k2tD-ZxPSerB6iI-B4yJOjOZIaknSbV-WlM"
    }
    prd = {
      FIREBASE_PROJECT               = try(data.terraform_remote_state.simsplit.outputs.firebase.project_id, null)
      GCP_WORKLOAD_IDENTITY_PROVIDER = try(data.terraform_remote_state.simsplit.outputs.firebase_deployer.workload_identity_provider, null)
      GCP_FIREBASE_DEPLOYER          = try(data.terraform_remote_state.simsplit.outputs.firebase_deployer.service_account, null)
      RECAPTCHA_ENTERPRISE_SITE_KEY  = try(data.terraform_remote_state.simsplit.outputs.app_check.recaptcha_site_key, null)
      TELEMETRY_URL                  = try(data.terraform_remote_state.simsplit.outputs.telemetry.url, null)
      TELEMETRY_IMAGE_REPOSITORY     = try(data.terraform_remote_state.simsplit.outputs.telemetry.image_repository, null)
      GCP_TELEMETRY_DEPLOYER         = try(data.terraform_remote_state.simsplit.outputs.telemetry.deployer_service_account, null)
      # R-9 notifications service, deployed by crm_apply.yml from main.
      CRM_IMAGE_REPOSITORY = try(data.terraform_remote_state.simsplit.outputs.crm.image_repository, null)
      GCP_CRM_DEPLOYER     = try(data.terraform_remote_state.simsplit.outputs.crm.deployer_service_account, null)
      # Web Push certificate (public key), created by hand in Firebase console
      # (simsplit-as-se1-prd/_docs/setup.md).
      FCM_VAPID_KEY = "BGdPC84yZQJxPphU_qWTUCJW0gwszynVvUn_aM4iHX5Sy_gpNNZZnD3cz_NbPftyreemLZxL73l9ptFCvH_i5RI"
    }
  }
  data_platform_environment_variables = {
    dev = {
      GCP_PROJECT_ID                 = try(data.terraform_remote_state.dataplatform_dev.outputs.data_platform_ci.project_id, null)
      GCP_WORKLOAD_IDENTITY_PROVIDER = try(data.terraform_remote_state.dataplatform_dev.outputs.data_platform_ci.workload_identity_provider, null)
      GCP_SERVICE_ACCOUNT            = try(data.terraform_remote_state.dataplatform_dev.outputs.data_platform_ci.service_account, null)
      SIMSPLIT_FIREBASE_PROJECT      = try(data.terraform_remote_state.simsplit_dev.outputs.firebase.project_id, null)
      DASHBOARD_PROJECT              = try(data.terraform_remote_state.cloudflare.outputs.dashboard_dev.project, null)
    }
    prd = {
      GCP_PROJECT_ID                 = try(data.terraform_remote_state.dataplatform.outputs.data_platform_ci.project_id, null)
      GCP_WORKLOAD_IDENTITY_PROVIDER = try(data.terraform_remote_state.dataplatform.outputs.data_platform_ci.workload_identity_provider, null)
      GCP_SERVICE_ACCOUNT            = try(data.terraform_remote_state.dataplatform.outputs.data_platform_ci.service_account, null)
      SIMSPLIT_FIREBASE_PROJECT      = try(data.terraform_remote_state.simsplit.outputs.firebase.project_id, null)
      DASHBOARD_PROJECT              = try(nonsensitive(local.data_platform_dashboard.project), null)
    }
  }
}
