# Infrastructure

Terraform for everything the club website runs on. The goal is that after a
long break you (or whoever takes over) can read this folder and know what
exists, where it is and how it's connected.

## Layout

```
infra/
  .terraform-version   Pinned Terraform version (CI reads this; use tfenv or mise locally)
  bootstrap/           State buckets + CI identities (GCP per project, one OCI pair). Applied by hand, rarely.
  modules/             One module per area, used by the roots below
  envs/
    shared/            Not split by environment: Cloudflare, GitHub
    staging/           GCP/Firebase project uasc-ceebc + the staging server VM on Oracle Cloud
    prod/              GCP/Firebase project uasc-prod + the prod server VM on Oracle Cloud
```

Each root has its own state. Workspaces are not used.

| Root | State |
| --- | --- |
| `bootstrap` | `gs://uasc-prod-tfstate/bootstrap` |
| `envs/shared` | `gs://uasc-prod-tfstate/envs/shared` |
| `envs/prod` | `gs://uasc-prod-tfstate/envs/prod` |
| `envs/staging` | `gs://uasc-ceebc-tfstate/envs/staging` |

### Why staging and prod have separate CI identities

`uasc-ceebc` (staging) and `uasc-prod` sit in **different Google Cloud
organizations**. Each organization has a domain-restricted-sharing policy
(`iam.allowedPolicyMemberDomains`) that rejects members from the other, so a
service account in one project can't be granted roles in the other. Each
project therefore has its own Workload Identity pool, its own
`terraform-plan`/`terraform-apply` service accounts and its own state bucket,
all created by `bootstrap/ci-project`. If both projects ever end up in the
same organization this could be collapsed into one, but it doesn't need to
be.

### Stateful resources are protected

Firestore, Storage buckets, the state bucket, the OCI VMs and their VCNs use
`prevent_destroy`. If a plan ever wants to replace one of these, stop and
work out why rather than removing the guard.

## What is managed

### GCP / Firebase (`modules/gcp-firebase`, used by `envs/staging` and `envs/prod`)

| | Staging (`uasc-ceebc`) | Prod (`uasc-prod`) |
| --- | --- | --- |
| Region | `australia-southeast1` | `australia-southeast1` |
| Firestore | `(default)`, native mode, delete protection on | same |
| Storage bucket | `uasc-ceebc.appspot.com` | `uasc-prod.firebasestorage.app` (CORS for `https://uasc.co.nz`) |
| Web app | `react-frontend` | `UASC-PROD` |
| Hosting site | `uasc-ceebc` (staging client) | `uasc-prod` (unused; prod is on Cloudflare Pages) |
| Server service account | `firebase-adminsdk-jmorn` | `firebase-adminsdk-7bnao` |
| Hosting deploy service account | `github-action-613625583` | none (prod deploys to Cloudflare Pages; `github-action-uasc-prod` exists but is left out of Terraform) |

Plus the APIs the app relies on (Vision, Sheets, Firebase, etc.), and the
project roles of the two service accounts.

**Rules are deployed by Terraform.** `firestore.rules` and `storage.rules` at
the repo root are the source of truth (the emulators read the same files).
Don't run `firebase deploy --only firestore:rules` or `storage`. Edit the
file and apply instead, or the next drift check will flag it. Every rules
change shows as a release "must be replaced". That's a provider limitation,
and it leaves a few seconds without a release. Firestore rules deny all
client access anyway, and Storage download URLs with tokens bypass rules, so
in practice nothing notices.

**Not managed** (on purpose):

- **Firebase Auth settings** (sign-in methods, authorized domains, email
  templates). Both projects are on plain Firebase Auth. The Terraform
  resource (`google_identity_platform_config`) would upgrade them to
  Identity Platform, which can't be undone and is priced differently.
  Change these in the Firebase console.
- **Human IAM members and Google-managed service agents.** Roles are
  added with non-authoritative `google_project_iam_member`, so nothing
  else is removed.
- **Service account keys.** The server's `GOOGLE_SERVICE_ACCOUNT_JSON` and
  the hosting deploy key are created and rotated by hand.
- **App Engine leftovers** such as `staging.uasc-ceebc.appspot.com`.

`envs/*/imports.tf` records how the existing resources were adopted. Once
applied the blocks do nothing, and they can be deleted.

### Oracle Cloud server (`modules/oci-server`, used by `envs/staging` and `envs/prod`)

The Express API runs in Docker on one free-tier VM per environment, all in
one Oracle Cloud tenancy (region `ap-sydney-1`, root compartment). Each VM
has its own VCN, created by the console's "create instance" quick action.

| | Staging | Prod |
| --- | --- | --- |
| VM | `UASC Staging` | `UASC Production` |
| Shape | `VM.Standard.E2.1.Micro` (1 OCPU, 1 GB), Ubuntu 24.04 | same |
| Public IP | ephemeral | ephemeral |
| Open TCP ports | 22, 80, 443 | 22, 443 |
| GitHub environment | `server-staging` | `server-production` |

`terraform output -raw server_public_ip` prints the IP, which must match the
`SERVER_HOST` secret of that GitHub environment (and the API's DNS record).
The IPs are kept out of this public repo because `SERVER_HOST` is a secret;
the output is marked sensitive for the same reason.

**The public IPs are ephemeral, not reserved.** They survive reboots and
stops, but if a VM is ever recreated it gets a new IP, and `SERVER_HOST` and
DNS must be updated. That's also why the VMs have `prevent_destroy`.
Switching to a reserved IP would change the IP once, so it's left as is.

**The VMs are set up by hand / by the `setup-host` workflow, not by
Terraform.** `modules/oci-server/cloud-init.yaml` repeats what `setup-host`
does, but it only runs if a VM is created from scratch. Terraform ignores it
on the existing VMs. Nothing on a VM needs keeping: data is in Firestore,
and `server/.env` is rewritten on every deploy.

`envs/*/ssh_authorized_keys.pub` are the **public** keys installed on each
VM. The private keys are the `SERVER_SSH_KEY` secrets.

## CI

| Workflow | When | What |
| --- | --- | --- |
| `infra-plan.yml` | PRs touching `infra/` | `fmt -check`, then `plan` for every root, shown in the job summary |
| `infra-apply.yml` | Manual (`workflow_dispatch`) | Plans, waits for approval on the `infra-apply` environment, then applies |
| `infra-drift.yml` | Weekly, plus manual | `plan -detailed-exitcode`. Fails on drift or expired credentials |

CI authenticates to GCP with Workload Identity Federation, so there are no
GCP keys in GitHub. Oracle Cloud has no equivalent for GitHub Actions, so
it uses API signing keys for two OCI users, `terraform-plan` (read
everything) and `terraform-apply` (manage everything). Each project's read-only `terraform-plan` service account
is used for plans. Its `terraform-apply` service account (owner on that
project) can only be used by jobs in the `infra-apply` environment.

Repository **variables** (not secrets) used by CI, all from
`terraform output github_variables` in `bootstrap/`. `envs/shared` uses
the `_PROD` set.

- `GCP_WIF_PROVIDER_PROD`, `GCP_PLAN_SA_PROD`, `GCP_APPLY_SA_PROD`
- `GCP_WIF_PROVIDER_STAGING`, `GCP_PLAN_SA_STAGING`, `GCP_APPLY_SA_STAGING`
- `OCI_TENANCY_OCID`, `OCI_REGION`
- `OCI_PLAN_USER_OCID`, `OCI_PLAN_FINGERPRINT`, `OCI_APPLY_USER_OCID`, `OCI_APPLY_FINGERPRINT`

And two **secrets**, the OCI private keys:

- `OCI_PLAN_PRIVATE_KEY`, a repository secret
- `OCI_APPLY_PRIVATE_KEY`, an environment secret on `infra-apply`, so only
  approved apply runs can read it

### Rotating the Oracle CI keys

OCI API keys don't expire, but rotate them if one may have leaked:

```bash
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out /tmp/terraform-plan.pem
openssl pkey -in /tmp/terraform-plan.pem -pubout -out infra/bootstrap/oci-keys/terraform-plan.pub.pem
cd infra/bootstrap && terraform apply   # replaces the API key
gh secret set OCI_PLAN_PRIVATE_KEY < /tmp/terraform-plan.pem
gh variable set OCI_PLAN_FINGERPRINT --body "$(terraform output -json github_variables | jq -r .OCI_PLAN_FINGERPRINT)"
rm /tmp/terraform-plan.pem
```

For `apply`, use `gh secret set OCI_APPLY_PRIVATE_KEY --env infra-apply`.

## First-time bootstrap

Already done (December 2026). Only needed again after losing a project or
its state bucket.

1. Install the pinned Terraform version: `tfenv install` or `mise install`,
   run in `infra/`.
2. `gcloud auth application-default login` with an account that is owner on
   `uasc-prod` and `uasc-ceebc`, and `oci setup bootstrap --region ap-sydney-1`
   with an Oracle Cloud administrator.
   Generate the two OCI CI keys as in "Rotating the Oracle CI keys" (keep
   the private halves for step 5).
   The OCI identity domain needs an email for the CI users; pass one with
   `export TF_VAR_oci_ci_user_email=...` (it's only used when creating them).
3. Apply bootstrap with local state. Comment out the `backend` block in
   `bootstrap/backend.tf` first, because the bucket it points at doesn't
   exist yet:
   ```bash
   cd infra/bootstrap
   terraform init
   terraform apply
   ```
4. Move the bootstrap state into the bucket it just created. Uncomment the
   block again, then:
   ```bash
   terraform init -migrate-state
   rm -f terraform.tfstate terraform.tfstate.backup
   ```
5. Set the repository variables from `terraform output github_variables`,
   and the two `OCI_*_PRIVATE_KEY` secrets.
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
