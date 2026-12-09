# Infrastructure

Terraform for everything the club website runs on. The goal is that after a
long break you (or whoever takes over) can read this folder and know what
exists, where it is and how it's connected.

## Layout

```
infra/
  .terraform-version   Pinned Terraform version (CI reads this; use tfenv or mise locally)
  bootstrap/           State bucket + keyless CI identities. Applied by hand, rarely.
  modules/             One module per area, used by the roots below
  envs/
    shared/            Not split by environment: OCI server, Cloudflare, GitHub
    staging/           GCP/Firebase project uasc-ceebc
    prod/              GCP/Firebase project uasc-prod
```

Each root under `envs/` has its own state in the GCS bucket
`uasc-prod-tfstate` (prefix `envs/<name>`). Workspaces are not used.

### Stateful resources are protected

Firestore, Storage buckets, the state bucket, the OCI instance and its IP use
`prevent_destroy`. If a plan ever wants to replace one of these, stop and
work out why rather than removing the guard.

## CI

| Workflow | When | What |
| --- | --- | --- |
| `infra-plan.yml` | PRs touching `infra/` | `fmt -check`, then `plan` for every root, shown in the job summary |
| `infra-apply.yml` | Manual (`workflow_dispatch`) | Plans, waits for approval on the `infra-apply` environment, then applies |
| `infra-drift.yml` | Weekly, plus manual | `plan -detailed-exitcode`. Fails on drift or expired credentials |

CI authenticates to GCP with Workload Identity Federation, so there are no
GCP keys in GitHub. The read-only `terraform-plan` service account is used
for plans. The `terraform-apply` service account (owner on both projects)
can only be used by jobs in the `infra-apply` environment.

Repository **variables** (not secrets) used by CI, all from
`terraform output github_variables` in `bootstrap/`:

- `GCP_WIF_PROVIDER`
- `GCP_PLAN_SA`
- `GCP_APPLY_SA`

## First-time bootstrap

Only needed once, or after losing the GCP project.

1. Install the pinned Terraform version: `tfenv install` or `mise install`,
   run in `infra/`.
2. `gcloud auth application-default login` with an account that is owner on
   `uasc-prod` and `uasc-ceebc`.
3. Apply bootstrap with local state:
   ```bash
   cd infra/bootstrap
   terraform init
   terraform apply
   ```
4. Move the bootstrap state into the bucket it just created. Uncomment the
   block in `bootstrap/backend.tf`, then:
   ```bash
   terraform init -migrate-state
   rm -f terraform.tfstate terraform.tfstate.backup
   ```
5. Set the three repository variables from
   `terraform output github_variables`.
6. In GitHub, create the environment `infra-apply` (Settings > Environments)
   with yourself as a required reviewer and deployments limited to `master`.
   A later PR moves this into Terraform.

## Coming back after a long break

1. **Re-enable scheduled workflows.** GitHub disables cron workflows in
   public repos after 60 days with no commits. Check the Actions tab for
   `Infra Drift Check`, plus the client deploy and Cloudflare prune
   workflows.
2. **Run `Infra Drift Check` manually** and read the result.
   - Auth errors mean a credential has expired or been revoked.
   - Drift means someone changed something in a console. Either bring the
     change into code or apply to revert it.
3. **Bump versions**:
   - Update `infra/.terraform-version` to the latest 1.x release.
   - Merge any open Dependabot `chore(infra)` PRs. Provider major versions
     need reading the upgrade guide first.
4. **Plan locally** if you are making changes:
   ```bash
   cd infra/envs/<env>
   terraform init
   terraform plan
   ```

Credential rotation for the non-GCP providers (OCI API key, GitHub App key,
Cloudflare token) is documented here as each provider is added.
