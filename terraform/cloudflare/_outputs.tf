output "account_id" {
  value = var.cloudflare_account_id
}

output "workers_deployer_tokens" {
  value       = { for name, token in cloudflare_account_token.workers_deployer : name => token.value }
  sensitive   = true
  description = "Workers deploy token per app repo, keyed by repo name (read by terraform/github)."
}

output "realtime_apps" {
  value = {
    for name, app in cloudflare_calls_sfu_app.app : name => { id = app.uid, token = app.secret }
  }
  sensitive   = true
  description = "Realtime SFU app id and token per app repo, keyed by repo name (read by terraform/github)."
}

output "dashboard" {
  value = {
    project = cloudflare_pages_project.dashboard.name
    url     = "https://${cloudflare_pages_project.dashboard.subdomain}"
    token   = cloudflare_account_token.pages_deployer.value
  }
  sensitive   = true
  description = "data-platform dashboard: Pages project, its URL and the deploy token (read by terraform/github)."
}

output "dashboard_dev" {
  value = {
    project = cloudflare_pages_project.dashboard_dev.name
    url     = "https://${cloudflare_pages_project.dashboard_dev.subdomain}"
  }
  description = "data-platform dev dashboard: Pages project and its URL (read by terraform/github); it deploys with the dashboard token."
}

output "invest_dashboard" {
  value = {
    project = cloudflare_pages_project.invest.name
    url     = "https://${cloudflare_pages_project.invest.subdomain}"
    token   = cloudflare_account_token.invest_pages_deployer.value
  }
  sensitive   = true
  description = "invest dashboard: Pages project, its URL and the deploy token (read by terraform/github)."

  # Once the repo knows the project it deploys private pages: the login must be there first.
  depends_on = [cloudflare_zero_trust_access_application.invest]
}

output "a3spy_pages_url" {
  value       = "https://${cloudflare_pages_project.a3spy.subdomain}"
  description = "a3spy's short link (Pages project proxying to the a3spy Worker)."
}
