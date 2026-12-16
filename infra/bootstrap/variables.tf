variable "projects" {
  description = "GCP projects Terraform manages, keyed by environment name. Each gets its own state bucket and CI identities."
  type = map(object({
    project_id        = string
    state_bucket_name = string
  }))
}

variable "state_bucket_location" {
  description = "Location of the state buckets."
  type        = string
}

variable "github_repository_id" {
  description = "Numeric ID of the GitHub repository allowed to authenticate (gh api repos/OWNER/NAME --jq .id). The ID is used rather than the name so a deleted and re-created repo with the same name cannot impersonate CI, and renaming the repo does not break CI."
  type        = string
}

variable "apply_environment" {
  description = "GitHub Actions environment whose jobs may impersonate the apply service accounts. Protect it with required reviewers."
  type        = string
  default     = "infra-apply"
}
