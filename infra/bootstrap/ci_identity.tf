# Keyless auth from GitHub Actions to GCP via Workload Identity Federation.
#
# Two service accounts:
#   terraform-plan  - read-only. Any workflow in this repo (PR plans and the
#                     weekly drift check) can use it.
#   terraform-apply - owner on managed projects. Only jobs running in the
#                     protected `infra-apply` GitHub environment can use it.

resource "google_iam_workload_identity_pool" "github" {
  project                   = var.state_project_id
  workload_identity_pool_id = "github"
  display_name              = "GitHub Actions"

  depends_on = [google_project_service.bootstrap]
}

resource "google_iam_workload_identity_pool_provider" "github" {
  project                            = var.state_project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github-actions"
  display_name                       = "GitHub Actions OIDC"

  attribute_mapping = {
    "google.subject"          = "assertion.sub"
    "attribute.repository"    = "assertion.repository"
    "attribute.repository_id" = "assertion.repository_id"
    "attribute.environment"   = "assertion.environment"
    "attribute.ref"           = "assertion.ref"
    "attribute.event_name"    = "assertion.event_name"
  }

  # Reject tokens from any other repository before any IAM binding is checked.
  attribute_condition = "assertion.repository_id == \"${var.github_repository_id}\""

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account" "plan" {
  project      = var.state_project_id
  account_id   = "terraform-plan"
  display_name = "Terraform plan (GitHub Actions, read-only)"
}

resource "google_service_account" "apply" {
  project      = var.state_project_id
  account_id   = "terraform-apply"
  display_name = "Terraform apply (GitHub Actions, protected environment)"
}

resource "google_service_account_iam_member" "plan_wif" {
  service_account_id = google_service_account.plan.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository_id/${var.github_repository_id}"
}

resource "google_service_account_iam_member" "apply_wif" {
  service_account_id = google_service_account.apply.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.environment/${var.apply_environment}"
}

# --- Access to managed projects ---------------------------------------------

locals {
  plan_project_roles = [
    "roles/viewer",
    "roles/iam.securityReviewer",
    "roles/firebaserules.viewer",
    "roles/serviceusage.serviceUsageConsumer",
  ]

  plan_bindings = {
    for pair in setproduct(keys(var.managed_project_ids), local.plan_project_roles) :
    "${pair[0]}/${pair[1]}" => { project = var.managed_project_ids[pair[0]], role = pair[1] }
  }
}

resource "google_project_iam_member" "plan" {
  for_each = local.plan_bindings

  project = each.value.project
  role    = each.value.role
  member  = google_service_account.plan.member
}

# Owner is broad, but Terraform needs to manage IAM, APIs and Firebase across
# the project, and the account can only be used behind a reviewer-gated
# GitHub environment.
resource "google_project_iam_member" "apply" {
  for_each = var.managed_project_ids

  project = each.value
  role    = "roles/owner"
  member  = google_service_account.apply.member
}

# --- Access to state -------------------------------------------------------

# Plans run with -lock=false, so read access is enough.
resource "google_storage_bucket_iam_member" "plan_state" {
  bucket = google_storage_bucket.tfstate.name
  role   = "roles/storage.objectViewer"
  member = google_service_account.plan.member
}

resource "google_storage_bucket_iam_member" "apply_state" {
  bucket = google_storage_bucket.tfstate.name
  role   = "roles/storage.objectAdmin"
  member = google_service_account.apply.member
}
