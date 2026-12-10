# Everything CI needs to run Terraform against ONE project, self-contained in
# that project. The two club projects live in different Google Cloud
# organizations, and each org's domain-restricted-sharing policy rejects
# service accounts from the other, so identities can't be shared.
#
#   terraform-plan  - read-only. Any workflow in the repo (PR plans, drift).
#   terraform-apply - owner. Only jobs in the protected `infra-apply`
#                     GitHub environment.

locals {
  apis = [
    "cloudresourcemanager.googleapis.com",
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "serviceusage.googleapis.com",
    "storage.googleapis.com",
    "sts.googleapis.com",
  ]

  plan_roles = [
    "roles/viewer",
    "roles/iam.securityReviewer",
    "roles/firebaserules.viewer",
    "roles/serviceusage.serviceUsageConsumer",
  ]
}

resource "google_project_service" "this" {
  for_each = toset(local.apis)

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

# --- State bucket --------------------------------------------------------------

resource "google_storage_bucket" "tfstate" {
  project  = var.project_id
  name     = var.state_bucket_name
  location = var.state_bucket_location

  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }

  # Keep plenty of old state versions so a bad apply can be rolled back,
  # but don't keep them forever.
  lifecycle_rule {
    condition {
      num_newer_versions = 50
      with_state         = "ARCHIVED"
    }
    action {
      type = "Delete"
    }
  }

  lifecycle {
    prevent_destroy = true
  }

  depends_on = [google_project_service.this]
}

# --- Workload Identity Federation ---------------------------------------------

resource "google_iam_workload_identity_pool" "github" {
  project                   = var.project_id
  workload_identity_pool_id = "github"
  display_name              = "GitHub Actions"

  depends_on = [google_project_service.this]
}

resource "google_iam_workload_identity_pool_provider" "github" {
  project                            = var.project_id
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

# --- Service accounts ------------------------------------------------------------

resource "google_service_account" "plan" {
  project      = var.project_id
  account_id   = "terraform-plan"
  display_name = "Terraform plan (GitHub Actions, read-only)"
}

resource "google_service_account" "apply" {
  project      = var.project_id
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

resource "google_project_iam_member" "plan" {
  for_each = toset(local.plan_roles)

  project = var.project_id
  role    = each.value
  member  = google_service_account.plan.member
}

# Owner is broad, but Terraform manages IAM, APIs and Firebase across the
# project, and the account is only usable behind a reviewer-gated
# GitHub environment.
resource "google_project_iam_member" "apply" {
  project = var.project_id
  role    = "roles/owner"
  member  = google_service_account.apply.member
}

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
