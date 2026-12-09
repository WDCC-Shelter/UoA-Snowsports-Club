output "state_bucket" {
  value = google_storage_bucket.tfstate.name
}

output "github_variables" {
  description = "Set these as repository variables in GitHub (Settings > Secrets and variables > Actions > Variables). None of them are secret."
  value = {
    GCP_WIF_PROVIDER = google_iam_workload_identity_pool_provider.github.name
    GCP_PLAN_SA      = google_service_account.plan.email
    GCP_APPLY_SA     = google_service_account.apply.email
  }
}
