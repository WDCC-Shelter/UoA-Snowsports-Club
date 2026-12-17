# CI identities for Oracle Cloud, where the API servers run. OCI has no
# keyless login for GitHub Actions, so each CI user has an API signing key:
# the public half is committed in oci-keys/, the private half lives only in
# GitHub secrets (see infra/README.md, "Rotating the Oracle CI keys").
#
# Both staging and prod VMs are in one tenancy, so one pair of users covers
# both, mirroring the GCP split: plan can read everything, apply can change
# everything and is only reachable from the protected infra-apply
# environment (its private key is an environment secret there).

# Credentials come from ~/.oci/config (bootstrap is only ever run locally).
provider "oci" {
  region = var.oci_region
}

locals {
  oci_ci_users = {
    plan = {
      description = "Terraform plan from GitHub Actions (read-only)"
      statement   = "read all-resources in tenancy"
    }
    apply = {
      description = "Terraform apply from GitHub Actions (infra-apply environment only)"
      statement   = "manage all-resources in tenancy"
    }
  }
}

resource "oci_identity_group" "ci" {
  for_each = local.oci_ci_users

  compartment_id = var.oci_tenancy_ocid
  name           = "terraform-${each.key}"
  description    = each.value.description
}

resource "oci_identity_user" "ci" {
  for_each = local.oci_ci_users

  compartment_id = var.oci_tenancy_ocid
  name           = "terraform-${each.key}"
  description    = each.value.description
  # The identity domain requires an email on every user. It's only needed
  # when creating the user, so it's kept out of the repo (see the variable).
  email = var.oci_ci_user_email

  lifecycle {
    ignore_changes = [email]
  }
}

resource "oci_identity_user_capabilities_management" "ci" {
  for_each = local.oci_ci_users

  user_id                      = oci_identity_user.ci[each.key].id
  can_use_api_keys             = true
  can_use_auth_tokens          = false
  can_use_console_password     = false
  can_use_customer_secret_keys = false
  can_use_smtp_credentials     = false
}

resource "oci_identity_user_group_membership" "ci" {
  for_each = local.oci_ci_users

  user_id  = oci_identity_user.ci[each.key].id
  group_id = oci_identity_group.ci[each.key].id
}

resource "oci_identity_policy" "ci" {
  for_each = local.oci_ci_users

  compartment_id = var.oci_tenancy_ocid
  name           = "terraform-${each.key}"
  description    = each.value.description
  statements     = ["Allow group terraform-${each.key} to ${each.value.statement}"]
}

resource "oci_identity_api_key" "ci" {
  for_each = local.oci_ci_users

  user_id   = oci_identity_user.ci[each.key].id
  key_value = file("${path.module}/oci-keys/terraform-${each.key}.pub.pem")
}
