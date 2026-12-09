terraform {
  backend "gcs" {
    bucket = "uasc-prod-tfstate"
    prefix = "envs/staging"
  }
}
