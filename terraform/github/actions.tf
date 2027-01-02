# ===================================================================
# Actions variables and secrets
# ===================================================================

# -------------------------------------------------------------------
# data-platform
# -------------------------------------------------------------------

# Environments: dev runs CI on every branch and the pipeline on main against
# dataplatform-as-se1-dev; prd runs the pipeline against dataplatform-as-se1-prd
# from release tags, and on its daily schedule (whose ref is main; the workflow
# checks out the latest tag). The tag push is the release gate: no reviewer,
# or the daily run would wait for approval. Each holds the same variable names,
# so workflows read vars.X whichever environment their job targets; every job
# that reads them sets its environment, so there are no repo-level copies.
resource "github_repository_environment" "data_platform" {
  for_each = toset(["dev", "prd"])

  repository        = module.data_platform.name
  environment       = each.key
  can_admins_bypass = true

  dynamic "deployment_branch_policy" {
    for_each = each.key == "prd" ? [1] : []
    content {
      protected_branches     = false
      custom_branch_policies = true
    }
  }
}

resource "github_repository_environment_deployment_policy" "data_platform_prd_main" {
  repository     = module.data_platform.name
  environment    = github_repository_environment.data_platform["prd"].environment
  branch_pattern = "main"
}

resource "github_repository_environment_deployment_policy" "data_platform_prd_tags" {
  repository  = module.data_platform.name
  environment = github_repository_environment.data_platform["prd"].environment
  tag_pattern = "v*"
}

# A v* tag ships to prd with no approval step, so only repo admins (the
# maintainer) may create, move or delete one.
resource "github_repository_ruleset" "sim_split_release_tags" {
  repository  = module.sim_split.name
  name        = "release tags"
  target      = "tag"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["refs/tags/v*"]
      exclude = []
    }
  }

  rules {
    creation         = true
    update           = true
    deletion         = true
    non_fast_forward = true
  }

  bypass_actors {
    actor_id    = 5 # the repository admin role
    actor_type  = "RepositoryRole"
    bypass_mode = "always"
  }
}

# Each variable is left out until the stack it comes from has applied.
resource "github_actions_environment_variable" "data_platform" {
  for_each = {
    for item in flatten([
      for environment, variables in local.data_platform_environment_variables : [
        for name, value in variables : { environment = environment, name = name, value = value }
      ]
    ]) : "${item.environment}/${item.name}" => item if item.value != null
  }

  repository    = module.data_platform.name
  environment   = github_repository_environment.data_platform[each.value.environment].environment
  variable_name = each.value.name
  value         = each.value.value
}

# The Evidence dashboard (sim-split R-4) deploys to Cloudflare Pages with the
# Pages-only token minted by the cloudflare stack; until it has, these are
# left out. Both environments deploy with the same account and token, so they
# stay repo-level; each environment's DASHBOARD_PROJECT names its Pages project.
resource "github_actions_variable" "data_platform_dashboard" {
  for_each = nonsensitive(local.data_platform_dashboard != null) ? {
    CLOUDFLARE_ACCOUNT_ID = local.cloudflare_account_id
  } : {}

  repository    = module.data_platform.name
  variable_name = each.key
  value         = each.value
}

resource "github_actions_secret" "data_platform_cloudflare_api_token" {
  count       = nonsensitive(local.data_platform_dashboard != null) ? 1 : 0
  repository  = module.data_platform.name
  secret_name = "CLOUDFLARE_API_TOKEN"
  value       = local.data_platform_dashboard.token
}

# -------------------------------------------------------------------
# sim-split
# -------------------------------------------------------------------

# Environments: dev deploys from main; prd deploys app releases from v* tags
# and the R-9 notifications service from main (crm_apply.yml, after a repo
# admin comments "crm apply" on a green PR), with no approval step: approving
# in the Actions UI was awkward on a phone. Pushing a v* tag is the release
# go-ahead, so a tag ruleset below lets only admins create, move or delete
# them, and every app deploy workflow checks it runs from its vYYYY.M.D tag.
# store syncs the Play store listing from main (play_metadata.yml, including
# pull_request_target runs, whose ref is main).
# Each holds the same variable names, so workflows read vars.X whichever
# environment their job targets.
resource "github_repository_environment" "sim_split" {
  for_each = toset(["dev", "prd", "store"])

  repository        = module.sim_split.name
  environment       = each.key
  can_admins_bypass = each.key != "prd"

  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }
}

resource "github_repository_environment_deployment_policy" "sim_split_main" {
  for_each = toset(["dev", "store", "prd"])

  repository     = module.sim_split.name
  environment    = github_repository_environment.sim_split[each.key].environment
  branch_pattern = "main"
}

resource "github_repository_environment_deployment_policy" "sim_split_prd_tags" {
  repository  = module.sim_split.name
  environment = github_repository_environment.sim_split["prd"].environment
  tag_pattern = "v*"
}

# Each variable is left out until the stack it comes from has applied.
resource "github_actions_environment_variable" "sim_split" {
  for_each = {
    for item in flatten([
      for environment, variables in local.sim_split_environment_variables : [
        for name, value in variables : { environment = environment, name = name, value = value }
      ]
    ]) : "${item.environment}/${item.name}" => item if item.value != null
  }

  repository    = module.sim_split.name
  environment   = github_repository_environment.sim_split[each.value.environment].environment
  variable_name = each.value.name
  value         = each.value.value
}

# -------------------------------------------------------------------
# a3spy
# -------------------------------------------------------------------

resource "github_actions_variable" "a3spy_cloudflare_account_id" {
  count         = local.cloudflare_account_id != null ? 1 : 0
  repository    = module.a3spy.name
  variable_name = "CLOUDFLARE_ACCOUNT_ID"
  value         = local.cloudflare_account_id
}

resource "github_actions_secret" "a3spy_cloudflare_api_token" {
  count       = nonsensitive(local.a3spy_cloudflare_api_token != null) ? 1 : 0
  repository  = module.a3spy.name
  secret_name = "CLOUDFLARE_API_TOKEN"
  value       = local.a3spy_cloudflare_api_token
}

# Realtime SFU app minted by the cloudflare stack: the CD workflow
# pushes the token to the Worker, which calls the Realtime API for voice.
resource "github_actions_variable" "a3spy_realtime_app_id" {
  count         = nonsensitive(local.a3spy_realtime_app != null) ? 1 : 0
  repository    = module.a3spy.name
  variable_name = "REALTIME_APP_ID"
  value         = nonsensitive(local.a3spy_realtime_app.id)
}

resource "github_actions_secret" "a3spy_realtime_app_token" {
  count       = nonsensitive(local.a3spy_realtime_app != null) ? 1 : 0
  repository  = module.a3spy.name
  secret_name = "REALTIME_APP_TOKEN"
  value       = local.a3spy_realtime_app.token
}

# Bot token comes from @BotFather, so it is set in secrets/github.tfvars.json
# (make secrets-edit STACK=terraform/github); the CD workflow pushes it to the
# Worker.
resource "github_actions_secret" "a3spy_telegram_bot_token" {
  count       = var.a3spy_telegram_bot_token != null ? 1 : 0
  repository  = module.a3spy.name
  secret_name = "TELEGRAM_BOT_TOKEN"
  value       = var.a3spy_telegram_bot_token
}

# Only this Telegram user may send announcements to everyone who used the bot
# (/announce); set in secrets/github.tfvars.json (make secrets-edit
# STACK=terraform/github), pushed to the Worker by CD.
resource "github_actions_secret" "a3spy_owner_telegram_id" {
  count       = var.a3spy_owner_telegram_id != null ? 1 : 0
  repository  = module.a3spy.name
  secret_name = "OWNER_TELEGRAM_ID"
  value       = var.a3spy_owner_telegram_id
}

# Telegram echoes this in X-Telegram-Bot-Api-Secret-Token on every webhook
# call, so the Worker can drop requests that did not come from Telegram.
resource "random_password" "a3spy_telegram_webhook_secret" {
  length  = 48
  special = false
}

resource "github_actions_secret" "a3spy_telegram_webhook_secret" {
  repository  = module.a3spy.name
  secret_name = "TELEGRAM_WEBHOOK_SECRET"
  value       = random_password.a3spy_telegram_webhook_secret.result
}

# -------------------------------------------------------------------
# sigma-studio
# -------------------------------------------------------------------

# One environment, so plain repository variables; empty until
# terraform/gcp/mazino2d-as-se1-sigma has applied.
resource "github_actions_variable" "sigma_studio" {
  for_each = {
    for name, value in {
      GCP_PROJECT_ID                 = try(data.terraform_remote_state.sigma.outputs.sigma_studio_ci.project_id, null)
      GCP_WORKLOAD_IDENTITY_PROVIDER = try(data.terraform_remote_state.sigma.outputs.sigma_studio_ci.workload_identity_provider, null)
      GCP_SERVICE_ACCOUNT            = try(data.terraform_remote_state.sigma.outputs.sigma_studio_ci.service_account, null)
    } : name => value if value != null
  }

  repository    = module.sigma_studio.name
  variable_name = each.key
  value         = each.value
}

# Release tags (one per episode, e.g. ds-s01e01) upload to the YouTube channel
# from the `youtube` environment, the only place its credentials live: pull
# request runs cannot reach them. Pushing the tag is the go-ahead, so only
# repo admins may create, move or delete one.
resource "github_repository_environment" "sigma_studio_youtube" {
  repository        = module.sigma_studio.name
  environment       = "youtube"
  can_admins_bypass = true

  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }
}

resource "github_repository_environment_deployment_policy" "sigma_studio_youtube_episode_tags" {
  repository  = module.sigma_studio.name
  environment = github_repository_environment.sigma_studio_youtube.environment
  tag_pattern = "*" # every tag is an episode id (admins only, below)
}

# main applies the channel's own settings (description, banner) from
# channels/ in sigma-studio. main only changes through reviewed pull requests.
resource "github_repository_environment_deployment_policy" "sigma_studio_youtube_main" {
  repository     = module.sigma_studio.name
  environment    = github_repository_environment.sigma_studio_youtube.environment
  branch_pattern = "main"
}

# The channel's OAuth client and refresh token, from a one-time browser
# sign-in (npm run youtube:auth in sigma-studio); set in
# secrets/github.tfvars.json (make secrets-edit STACK=terraform/github).
resource "github_actions_environment_secret" "sigma_studio_youtube_oauth" {
  count       = var.sigma_studio_youtube_oauth != null ? 1 : 0
  repository  = module.sigma_studio.name
  environment = github_repository_environment.sigma_studio_youtube.environment
  secret_name = "YOUTUBE_OAUTH"
  value       = var.sigma_studio_youtube_oauth
}

# The same for the Facebook Page: the `facebook` environment holds the Page
# token, from a one-time sign-in (npm run facebook:auth in sigma-studio).
resource "github_repository_environment" "sigma_studio_facebook" {
  repository        = module.sigma_studio.name
  environment       = "facebook"
  can_admins_bypass = true

  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }
}

resource "github_repository_environment_deployment_policy" "sigma_studio_facebook_episode_tags" {
  repository  = module.sigma_studio.name
  environment = github_repository_environment.sigma_studio_facebook.environment
  tag_pattern = "*" # every tag is an episode id (admins only, below)
}

# main applies the Page's own settings (bio, website) from channels/ in
# sigma-studio. main only changes through reviewed pull requests.
resource "github_repository_environment_deployment_policy" "sigma_studio_facebook_main" {
  repository     = module.sigma_studio.name
  environment    = github_repository_environment.sigma_studio_facebook.environment
  branch_pattern = "main"
}

resource "github_actions_environment_secret" "sigma_studio_facebook" {
  count       = var.sigma_studio_facebook != null ? 1 : 0
  repository  = module.sigma_studio.name
  environment = github_repository_environment.sigma_studio_facebook.environment
  secret_name = "FACEBOOK_PAGE"
  value       = var.sigma_studio_facebook
}

resource "github_repository_ruleset" "sigma_studio_episode_tags" {
  repository  = module.sigma_studio.name
  name        = "episode tags"
  target      = "tag"
  enforcement = "active"

  conditions {
    ref_name {
      # Every tag is an episode id (e.g. bayes-fraud-alert) and releases it,
      # so only admins may create, move or delete any tag.
      include = ["~ALL"]
      exclude = []
    }
  }

  rules {
    creation         = true
    update           = true
    deletion         = true
    non_fast_forward = true
  }

  bypass_actors {
    actor_id    = 5 # the repository admin role
    actor_type  = "RepositoryRole"
    bypass_mode = "always"
  }
}

# sigma-studio's pull request previews send the rendered video to the owner on
# Telegram for review; set in secrets/github.tfvars.json (make secrets-edit
# STACK=terraform/github). Fork PRs get no secrets, so they never send.
resource "github_actions_secret" "sigma_studio_telegram" {
  count       = var.sigma_studio_telegram != null ? 1 : 0
  repository  = module.sigma_studio.name
  secret_name = "TELEGRAM"
  value       = var.sigma_studio_telegram
}

# -------------------------------------------------------------------
# invest
# -------------------------------------------------------------------

# The daily run on main is the only job that reaches the private data and the
# Telegram bot; pull request runs cannot use this environment.
resource "github_repository_environment" "invest_prd" {
  repository        = module.invest.name
  environment       = "prd"
  can_admins_bypass = true

  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }
}

resource "github_repository_environment_deployment_policy" "invest_prd_main" {
  repository     = module.invest.name
  environment    = github_repository_environment.invest_prd.environment
  branch_pattern = "main"
}

# Empty until terraform/gcp/dataplatform-as-se1-prd has applied invest.tf.
# DATA_BUCKET is a repository variable because the daily job's `if` reads it
# before the job enters the environment; it stays off until the bucket exists.
# The dashboard's come from terraform/cloudflare.
resource "github_actions_variable" "invest" {
  for_each = {
    for name, value in {
      DATA_BUCKET                    = try(data.terraform_remote_state.dataplatform.outputs.invest_ci.bucket, null)
      GCP_WORKLOAD_IDENTITY_PROVIDER = try(data.terraform_remote_state.dataplatform.outputs.invest_ci.workload_identity_provider, null)
      GCP_SERVICE_ACCOUNT            = try(data.terraform_remote_state.dataplatform.outputs.invest_ci.service_account, null)
      CLOUDFLARE_ACCOUNT_ID          = nonsensitive(local.invest_dashboard != null) ? local.cloudflare_account_id : null
      DASHBOARD_PROJECT              = try(nonsensitive(local.invest_dashboard.project), null)
      DASHBOARD_URL                  = try(nonsensitive(local.invest_dashboard.url), null)
    } : name => value if value != null
  }

  repository    = module.invest.name
  variable_name = each.key
  value         = each.value
}

# Set in secrets/github.tfvars.json (make secrets-edit STACK=terraform/github).
resource "github_actions_environment_secret" "invest_telegram_bot_token" {
  count       = var.invest_telegram != null ? 1 : 0
  repository  = module.invest.name
  environment = github_repository_environment.invest_prd.environment
  secret_name = "TELEGRAM_BOT_TOKEN"
  value       = jsondecode(var.invest_telegram).token
}

resource "github_actions_environment_secret" "invest_telegram_chat_id" {
  count       = var.invest_telegram != null ? 1 : 0
  repository  = module.invest.name
  environment = github_repository_environment.invest_prd.environment
  secret_name = "TELEGRAM_CHAT_ID"
  value       = jsondecode(var.invest_telegram).chat_id
}

resource "github_actions_environment_secret" "invest_cloudflare_api_token" {
  count       = nonsensitive(local.invest_dashboard != null) ? 1 : 0
  repository  = module.invest.name
  environment = github_repository_environment.invest_prd.environment
  secret_name = "CLOUDFLARE_API_TOKEN"
  value       = local.invest_dashboard.token
}

# -------------------------------------------------------------------
# caketool
# -------------------------------------------------------------------

# GitHub creates github-pages when Pages is set to build from Actions, allowing
# only main. docs.yml deploys from stable release tags (vX.Y.Z), so the v2.0.0
# deploy was rejected until v* tags were allowed here.
resource "github_repository_environment" "caketool_pages" {
  repository        = module.caketool.name
  environment       = "github-pages"
  can_admins_bypass = true

  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }
}

resource "github_repository_environment_deployment_policy" "caketool_pages_main" {
  repository     = module.caketool.name
  environment    = github_repository_environment.caketool_pages.environment
  branch_pattern = "main"
}

resource "github_repository_environment_deployment_policy" "caketool_pages_tags" {
  repository  = module.caketool.name
  environment = github_repository_environment.caketool_pages.environment
  tag_pattern = "v*"
}
