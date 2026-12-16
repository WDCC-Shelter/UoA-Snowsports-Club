output "state_buckets" {
  value = { for env, ci in module.ci : env => ci.state_bucket }
}

output "github_variables" {
  description = "Set these as repository variables in GitHub (Settings > Secrets and variables > Actions > Variables). None of them are secret. envs/shared uses the PROD ones."
  value = merge([
    for env, ci in module.ci : {
      "GCP_WIF_PROVIDER_${upper(env)}" = ci.wif_provider
      "GCP_PLAN_SA_${upper(env)}"      = ci.plan_service_account
      "GCP_APPLY_SA_${upper(env)}"     = ci.apply_service_account
    }
  ]...)
}
