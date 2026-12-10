provider "google" {
  project = var.project_id
  region  = var.region

  # Firebase APIs need a quota project when called with user credentials
  # (local `gcloud auth application-default login`).
  user_project_override = true
  billing_project       = var.project_id
}

provider "google-beta" {
  project = var.project_id
  region  = var.region

  # Firebase APIs need a quota project when called with user credentials
  # (local `gcloud auth application-default login`).
  user_project_override = true
  billing_project       = var.project_id
}
