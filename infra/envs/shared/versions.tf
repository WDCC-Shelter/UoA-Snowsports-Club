terraform {
  required_version = ">= 1.17.3, < 2.0.0"

  # Providers for account-wide resources (OCI, Cloudflare, GitHub) are added
  # in later PRs.
  required_providers {}
}
