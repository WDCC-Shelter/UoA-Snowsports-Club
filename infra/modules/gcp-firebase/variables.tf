variable "project_id" {
  description = "GCP / Firebase project ID."
  type        = string
}

variable "region" {
  description = "Firestore and Storage location."
  type        = string
}

variable "apis" {
  description = "APIs the app and Terraform depend on. APIs not listed here are left alone (not disabled)."
  type        = list(string)
}

variable "web_app_display_name" {
  description = "Display name of the Firebase web app used by the Next.js client."
  type        = string
}

variable "storage_bucket" {
  description = "Default Firebase Storage bucket (map pin photos etc.)."
  type = object({
    name          = string
    storage_class = string
    cors = optional(list(object({
      origins          = list(string)
      methods          = list(string)
      max_age_seconds  = number
      response_headers = optional(list(string), [])
    })), [])
    delete_after_days = optional(number)
  })
}

variable "firestore_rules_path" {
  description = "Path to firestore.rules. The same file is used by the emulators."
  type        = string
}

variable "storage_rules_path" {
  description = "Path to storage.rules. The same file is used by the emulators."
  type        = string
}

variable "server_service_account" {
  description = "Service account the Express server authenticates as (its key is GOOGLE_SERVICE_ACCOUNT_JSON). Created by Firebase; keys are managed by hand, not by Terraform."
  type = object({
    account_id   = string
    display_name = string
    description  = optional(string, "")
    roles        = list(string)
  })
}

variable "deploy_service_account" {
  description = "Service account used by GitHub Actions to deploy Firebase Hosting (created by `firebase init hosting:github`). Null if the environment has none."
  type = object({
    account_id   = string
    display_name = string
    description  = optional(string, "")
    roles        = list(string)
  })
  default = null
}
