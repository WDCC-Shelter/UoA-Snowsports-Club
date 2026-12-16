# Bootstrap creates the state buckets, so its very first apply has to use
# local state. After that it lives in the prod bucket like everything else.
# To rebuild from nothing (both buckets gone): comment this block out, apply,
# uncomment, then `terraform init -migrate-state`. See infra/README.md.
terraform {
  backend "gcs" {
    bucket = "uasc-prod-tfstate"
    prefix = "bootstrap"
  }
}
