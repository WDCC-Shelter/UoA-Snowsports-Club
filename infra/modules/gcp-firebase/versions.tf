terraform {
  required_providers {
    google = {
      source = "hashicorp/google"
    }
    # Firebase project, web app, hosting site and storage bucket link are
    # only available in the beta provider.
    google-beta = {
      source = "hashicorp/google-beta"
    }
  }
}
