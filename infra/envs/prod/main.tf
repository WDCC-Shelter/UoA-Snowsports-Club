# Resources for this environment are added in later PRs as they are imported
# (GCP/Firebase, then Stripe and New Relic). For now this only proves CI can
# authenticate and read the project.

data "google_project" "this" {
  project_id = var.project_id
}

output "project_number" {
  value = data.google_project.this.number
}
