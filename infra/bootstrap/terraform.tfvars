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

oci_tenancy_ocid = "ocid1.tenancy.oc1..aaaaaaaa5miimymjujg4xwtcwgtagl4hwyie3ftc7z22kem63xtemhmbxw6a"
oci_region       = "ap-sydney-1"
