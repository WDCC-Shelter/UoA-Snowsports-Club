terraform {
  backend "gcs" {
    bucket = "uasc-ceebc-tfstate"
    prefix = "envs/staging"
  }
}
