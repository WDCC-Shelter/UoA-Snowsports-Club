# Firebase / GCP resources for one environment.
#
# Deliberately NOT managed here:
#   - Firebase Auth / Identity Platform config. Both projects are on plain
#     Firebase Auth, and the Terraform resource for it upgrades the project
#     to Identity Platform (irreversible, different pricing).
#   - Human users' IAM and Google-managed service agents.
#   - Service account keys (rotated by hand, see SECRETS.md).
#   - Firestore data, Auth users, and App Engine leftovers like the
#     staging.<project>.appspot.com bucket.

resource "google_project_service" "this" {
  for_each = toset(var.apis)

  project = var.project_id
  service = each.value

  # Never switch an API off just because it was removed from the list.
  disable_on_destroy         = false
  disable_dependent_services = false
}

resource "google_firebase_project" "this" {
  provider = google-beta

  project = var.project_id

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_firebase_web_app" "client" {
  provider = google-beta

  project         = var.project_id
  display_name    = var.web_app_display_name
  deletion_policy = "ABANDON"
}

resource "google_firebase_hosting_site" "default" {
  provider = google-beta

  project = var.project_id
  site_id = var.project_id
  app_id  = google_firebase_web_app.client.app_id

  lifecycle {
    prevent_destroy = true
  }
}

# --- Firestore --------------------------------------------------------------

resource "google_firestore_database" "default" {
  project                           = var.project_id
  name                              = "(default)"
  location_id                       = var.region
  type                              = "FIRESTORE_NATIVE"
  concurrency_mode                  = "PESSIMISTIC"
  app_engine_integration_mode       = "DISABLED"
  point_in_time_recovery_enablement = "POINT_IN_TIME_RECOVERY_DISABLED"
  delete_protection_state           = "DELETE_PROTECTION_ENABLED"
  deletion_policy                   = "ABANDON"

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_firebaserules_ruleset" "firestore" {
  project = var.project_id

  source {
    files {
      name    = "firestore.rules"
      content = file(var.firestore_rules_path)
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "google_firebaserules_release" "firestore" {
  project      = var.project_id
  name         = "cloud.firestore"
  ruleset_name = google_firebaserules_ruleset.firestore.name

  depends_on = [google_firestore_database.default]
}

# --- Storage ----------------------------------------------------------------

resource "google_storage_bucket" "default" {
  project       = var.project_id
  name          = var.storage_bucket.name
  location      = upper(var.region)
  storage_class = var.storage_bucket.storage_class

  uniform_bucket_level_access = false
  public_access_prevention    = "inherited"
  force_destroy               = false

  soft_delete_policy {
    retention_duration_seconds = 604800
  }

  dynamic "cors" {
    for_each = var.storage_bucket.cors
    content {
      origin          = cors.value.origins
      method          = cors.value.methods
      max_age_seconds = cors.value.max_age_seconds
      response_header = cors.value.response_headers
    }
  }

  dynamic "lifecycle_rule" {
    for_each = var.storage_bucket.delete_after_days == null ? [] : [var.storage_bucket.delete_after_days]
    content {
      condition {
        age = lifecycle_rule.value
      }
      action {
        type = "Delete"
      }
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_firebase_storage_bucket" "default" {
  provider = google-beta

  project   = var.project_id
  bucket_id = google_storage_bucket.default.name
}

resource "google_firebaserules_ruleset" "storage" {
  project = var.project_id

  source {
    files {
      name    = "storage.rules"
      content = file(var.storage_rules_path)
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "google_firebaserules_release" "storage" {
  project      = var.project_id
  name         = "firebase.storage/${google_storage_bucket.default.name}"
  ruleset_name = google_firebaserules_ruleset.storage.name

  depends_on = [google_firebase_storage_bucket.default]
}

# --- Service accounts ----------------------------------------------------------

locals {
  service_accounts = merge(
    { server = var.server_service_account },
    var.deploy_service_account == null ? {} : { deploy = var.deploy_service_account },
  )

  service_account_roles = merge([
    for key, sa in local.service_accounts : {
      for role in sa.roles : "${key}/${role}" => { key = key, role = role }
    }
  ]...)
}

resource "google_service_account" "this" {
  for_each = local.service_accounts

  project      = var.project_id
  account_id   = each.value.account_id
  display_name = each.value.display_name
  description  = each.value.description

  lifecycle {
    prevent_destroy = true
  }
}

# Non-authoritative: adds these roles without touching anyone else's.
resource "google_project_iam_member" "service_accounts" {
  for_each = local.service_account_roles

  project = var.project_id
  role    = each.value.role
  member  = google_service_account.this[each.value.key].member
}
