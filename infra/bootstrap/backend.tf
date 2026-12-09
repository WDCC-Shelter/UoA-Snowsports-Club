# Bootstrap creates the state bucket, so the first apply has to use local
# state. After that first apply, uncomment this block and run
#   terraform init -migrate-state
# so the bootstrap state also lives in the bucket and nothing important is
# left on a laptop. See infra/README.md.
#
# terraform {
#   backend "gcs" {
#     bucket = "uasc-prod-tfstate"
#     prefix = "bootstrap"
#   }
# }
