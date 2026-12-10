variable "project_id" {
  description = "Project that gets its own state bucket, Workload Identity pool and CI service accounts."
  type        = string
}

variable "state_bucket_name" {
  description = "Globally unique name of this project's Terraform state bucket."
  type        = string
}

variable "state_bucket_location" {
  description = "Location of the state bucket."
  type        = string
}

variable "github_repository_id" {
  description = "Numeric ID of the GitHub repository allowed to authenticate."
  type        = string
}

variable "apply_environment" {
  description = "GitHub Actions environment whose jobs may impersonate the apply service account."
  type        = string
}
