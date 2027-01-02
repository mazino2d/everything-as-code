variable "github_token" {
  type      = string
  sensitive = true
  default   = null
}

variable "github_owner" {
  type    = string
  default = null
}

variable "eac_deployer_app_id" {
  type        = string
  description = "App ID of the eac-deployer GitHub App (created manually, see _docs/setup.md)"
}

variable "eac_deployer_app_private_key" {
  type        = string
  sensitive   = true
  description = "PEM private key of the eac-deployer GitHub App"
}

variable "a3spy_telegram_bot_token" {
  type        = string
  sensitive   = true
  default     = null
  description = "a3spy bot token from @BotFather (set in secrets/github.tfvars.json: make secrets-edit STACK=terraform/github)"
}

variable "sigma_studio_youtube_oauth" {
  type        = string
  sensitive   = true
  default     = null
  description = "sigma-studio's YouTube credentials, the JSON printed by `npm run youtube:auth` in sigma-studio (set in secrets/github.tfvars.json: make secrets-edit STACK=terraform/github)"
}

variable "sigma_studio_facebook" {
  type        = string
  sensitive   = true
  default     = null
  description = "sigma-studio's Facebook Page id and token, the JSON printed by `npm run facebook:auth` in sigma-studio (set in secrets/github.tfvars.json: make secrets-edit STACK=terraform/github)"
}

variable "a3spy_owner_telegram_id" {
  type        = string
  sensitive   = true
  default     = null
  description = "Telegram user id allowed to send a3spy announcements with /announce (set in secrets/github.tfvars.json: make secrets-edit STACK=terraform/github)"
}

variable "sigma_studio_telegram" {
  type        = string
  sensitive   = true
  default     = null
  description = "sigma-studio's preview notifications: JSON {\"token\": bot token from @BotFather, \"chat_id\": the owner's chat} (set in secrets/github.tfvars.json: make secrets-edit STACK=terraform/github)"
}

variable "invest_telegram" {
  type        = string
  sensitive   = true
  default     = null
  description = "invest's bot: JSON {\"token\": bot token from @BotFather, \"chat_id\": the owner's chat} (set in secrets/github.tfvars.json: make secrets-edit STACK=terraform/github)"
}
