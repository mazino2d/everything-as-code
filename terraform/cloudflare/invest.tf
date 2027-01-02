# ===================================================================
# invest dashboard
# ===================================================================
# invest's daily run writes static pages that hold private market data and
# results, so they are served like the data-platform dashboard: Cloudflare
# Pages behind Cloudflare Access, for the same viewers. The daily run deploys
# with the token below (handed to the repo by terraform/github).

resource "cloudflare_pages_project" "invest" {
  account_id        = var.cloudflare_account_id
  name              = "invest-dashboard"
  production_branch = "main"
}

resource "cloudflare_zero_trust_access_policy" "invest_viewers" {
  account_id = var.cloudflare_account_id
  name       = "invest dashboard viewers"
  decision   = "allow"
  include    = [for email in local.dashboard_viewers : { email = { email = email } }]
}

# Covers the production site and every preview deployment. The session lasts a
# month, the longest Access allows: the pages are read on a phone, and a
# one-time PIN by email every day would get in the way.
resource "cloudflare_zero_trust_access_application" "invest" {
  account_id       = var.cloudflare_account_id
  name             = "invest dashboard"
  type             = "self_hosted"
  session_duration = "730h"

  destinations = [
    { type = "public", uri = cloudflare_pages_project.invest.subdomain },
    { type = "public", uri = "*.${cloudflare_pages_project.invest.subdomain}" },
  ]

  policies = [{
    id         = cloudflare_zero_trust_access_policy.invest_viewers.id
    precedence = 1
  }]
}

# Deploy token for invest. Cloudflare cannot limit it to one Pages project; its
# own token can at least be revoked without touching data-platform's.
resource "cloudflare_account_token" "invest_pages_deployer" {
  account_id = var.cloudflare_account_id
  name       = "invest-pages-deployer"

  policies = [{
    effect            = "allow"
    permission_groups = [{ id = one(data.cloudflare_account_api_token_permission_groups_list.pages_deployer.result).id }]
    resources = jsonencode({
      "com.cloudflare.api.account.${var.cloudflare_account_id}" = "*"
    })
  }]
}
