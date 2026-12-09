variable "state_project_id" {
  description = "Project that owns the Terraform state bucket and the Workload Identity pool."
  type        = string
}

variable "managed_project_ids" {
  description = "Projects Terraform manages, keyed by environment name. CI service accounts get roles in each."
  type        = map(string)
}

variable "state_bucket_name" {
  description = "Globally unique name of the GCS bucket holding Terraform state."
  type        = string
}

variable "state_bucket_location" {
  description = "Location of the state bucket."
  type        = string
}

variable "github_repository_id" {
  description = "Numeric ID of the GitHub repository allowed to authenticate (gh api repos/OWNER/NAME --jq .id). The ID is used rather than the name so a deleted and re-created repo with the same name cannot impersonate CI, and renaming the repo does not break CI."
  type        = string
}

variable "apply_environment" {
  description = "GitHub Actions environment whose jobs may impersonate the apply service account. Protect it with required reviewers."
  type        = string
  default     = "infra-apply"
}
