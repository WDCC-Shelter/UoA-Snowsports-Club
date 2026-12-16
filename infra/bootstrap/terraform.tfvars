# prod also hosts the state for envs/shared and for bootstrap itself.
projects = {
  prod = {
    project_id        = "uasc-prod"
    state_bucket_name = "uasc-prod-tfstate"
  }
  staging = {
    project_id        = "uasc-ceebc"
    state_bucket_name = "uasc-ceebc-tfstate"
  }
}

state_bucket_location = "AUSTRALIA-SOUTHEAST1"

# WDCC-Shelter/UoA-Snowsports-Club
github_repository_id = "1065266108"
