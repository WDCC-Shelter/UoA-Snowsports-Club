output "state_buckets" {
  value = { for env, ci in module.ci : env => ci.state_bucket }
}

output "github_variables" {
  description = "Set these as repository variables in GitHub (Settings > Secrets and variables > Actions > Variables). None of them are secret. envs/shared uses the PROD ones. The matching OCI private keys are secrets: OCI_PLAN_PRIVATE_KEY (repository) and OCI_APPLY_PRIVATE_KEY (infra-apply environment)."
  value = merge(concat(
    [
      for env, ci in module.ci : {
        "GCP_WIF_PROVIDER_${upper(env)}" = ci.wif_provider
        "GCP_PLAN_SA_${upper(env)}"      = ci.plan_service_account
        "GCP_APPLY_SA_${upper(env)}"     = ci.apply_service_account
      }
    ],
    [{
      OCI_TENANCY_OCID      = var.oci_tenancy_ocid
      OCI_REGION            = var.oci_region
      OCI_PLAN_USER_OCID    = oci_identity_user.ci["plan"].id
      OCI_PLAN_FINGERPRINT  = oci_identity_api_key.ci["plan"].fingerprint
      OCI_APPLY_USER_OCID   = oci_identity_user.ci["apply"].id
      OCI_APPLY_FINGERPRINT = oci_identity_api_key.ci["apply"].fingerprint
    }],
  )...)
}
