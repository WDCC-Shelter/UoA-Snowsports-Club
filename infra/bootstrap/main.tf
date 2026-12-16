# One self-contained CI setup per GCP project. See ci-project/main.tf for why
# they aren't shared.
module "ci" {
  source   = "./ci-project"
  for_each = var.projects

  project_id            = each.value.project_id
  state_bucket_name     = each.value.state_bucket_name
  state_bucket_location = var.state_bucket_location
  github_repository_id  = var.github_repository_id
  apply_environment     = var.apply_environment
}
