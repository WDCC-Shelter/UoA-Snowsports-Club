# Bootstrap first ran with a single shared CI identity in uasc-prod. These
# blocks re-home those resources under module.ci["prod"] without recreating
# them. Safe to delete once applied.

moved {
  from = google_project_service.bootstrap
  to   = module.ci["prod"].google_project_service.this
}

moved {
  from = google_storage_bucket.tfstate
  to   = module.ci["prod"].google_storage_bucket.tfstate
}

moved {
  from = google_iam_workload_identity_pool.github
  to   = module.ci["prod"].google_iam_workload_identity_pool.github
}

moved {
  from = google_iam_workload_identity_pool_provider.github
  to   = module.ci["prod"].google_iam_workload_identity_pool_provider.github
}

moved {
  from = google_service_account.plan
  to   = module.ci["prod"].google_service_account.plan
}

moved {
  from = google_service_account.apply
  to   = module.ci["prod"].google_service_account.apply
}

moved {
  from = google_service_account_iam_member.plan_wif
  to   = module.ci["prod"].google_service_account_iam_member.plan_wif
}

moved {
  from = google_service_account_iam_member.apply_wif
  to   = module.ci["prod"].google_service_account_iam_member.apply_wif
}

moved {
  from = google_project_iam_member.apply["prod"]
  to   = module.ci["prod"].google_project_iam_member.apply
}

moved {
  from = google_project_iam_member.plan["prod/roles/viewer"]
  to   = module.ci["prod"].google_project_iam_member.plan["roles/viewer"]
}

moved {
  from = google_project_iam_member.plan["prod/roles/iam.securityReviewer"]
  to   = module.ci["prod"].google_project_iam_member.plan["roles/iam.securityReviewer"]
}

moved {
  from = google_project_iam_member.plan["prod/roles/firebaserules.viewer"]
  to   = module.ci["prod"].google_project_iam_member.plan["roles/firebaserules.viewer"]
}

moved {
  from = google_project_iam_member.plan["prod/roles/serviceusage.serviceUsageConsumer"]
  to   = module.ci["prod"].google_project_iam_member.plan["roles/serviceusage.serviceUsageConsumer"]
}

moved {
  from = google_storage_bucket_iam_member.plan_state
  to   = module.ci["prod"].google_storage_bucket_iam_member.plan_state
}

moved {
  from = google_storage_bucket_iam_member.apply_state
  to   = module.ci["prod"].google_storage_bucket_iam_member.apply_state
}
