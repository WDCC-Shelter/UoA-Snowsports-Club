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

variable "oci_tenancy_ocid" {
  description = "Oracle Cloud tenancy that hosts the API server VMs."
  type        = string
}

variable "oci_region" {
  description = "Oracle Cloud home region (identity resources are managed there)."
  type        = string
}

variable "oci_ci_user_email" {
  description = "Email for the OCI CI users, required by the identity domain when they're created. Only needed then: pass it with TF_VAR_oci_ci_user_email, it isn't committed."
  type        = string
  default     = null
}
