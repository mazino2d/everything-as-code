# Setup

## 1. Accounts

Create accounts if you don't have them already:

- GCP: [console.cloud.google.com](https://console.cloud.google.com)

---

## 2. Create GCP Project + Service Account (one-time, manual)

Create billing account if you don't have one already: [console.cloud.google.com/billing](https://console.cloud.google.com/billing)

```bash
# Create project
gcloud projects create <project-id> --name="<project-name>"
gcloud billing projects link <project-id> --billing-account=<billing-account-id>
gcloud services enable iam.googleapis.com --project=<project-id>
gcloud services enable cloudresourcemanager.googleapis.com --project=<project-id>

# Create Terraform service account in the project
gcloud iam service-accounts create terraform \
  --display-name="Terraform" \
  --project=<project-id>

# Grant owner
gcloud projects add-iam-policy-binding <project-id> \
  --member="serviceAccount:terraform@<project-id>.iam.gserviceaccount.com" \
  --role="roles/owner"
```

No service account key is created: CI signs in as this service account through Workload Identity Federation (section 3).

---

## 3. State bucket access and Workload Identity Federation

State lives in `gs://mazino2d-as-se1-eac-tfstate` under the prefix `state/gcp/<project-id>`, in the project `mazino2d-as-se1-eac` (bucket defined in `terraform/gcp/mazino2d-as-se1-eac/tfstate.tf`). A new project needs four things:

1. Add `<project-id>` to `local.terraform_projects` in `terraform/gcp/mazino2d-as-se1-eac/tfstate.tf`, so `terraform@<project-id>` gets `roles/storage.objectAdmin` on the bucket and `terraform-plan@<project-id>` gets `roles/storage.objectViewer`, and to `local.billing_account_projects` in `billing_iam.tf` for its billing roles.
2. Copy `terraform/gcp/simsplit-as-se1-dev/terraform_wif.tf` to the new stack. It grants `roles/iam.workloadIdentityUser` on the `terraform` service account to the main branch in the `github` pool (provider `everything-as-code`, project `mazino2d-as-se1-eac`, number `725985974531`), and creates the read-only `terraform-plan` service account that pull request plans use.
3. Add `"terraform/gcp/<project-id>": "terraform@<project-id>.iam.gserviceaccount.com"` to `gcp-service-accounts` and the matching `terraform-plan@` entry to `gcp-plan-service-accounts` in `.github/workflows/terraform.yml`, so CI applies and plans the stack as that project's service accounts.
4. Add `terraform/gcp/<project-id>` to the `stack` choices of the manual run (`workflow_dispatch`) in the same file. Plan and apply on push and pull request find stacks on their own (every directory under `terraform/` holding `*.tf`, `_modules` excluded), so only the manual run needs the entry.

### Bootstrap before the first plan

Pull request plans sign in as `terraform-plan@<project-id>` and the first apply as `terraform@<project-id>`, but both the plan identity and the workload identity bindings are created by the stack itself. A new project therefore needs, once and by hand, before its stack's first pull request:

```bash
P=<project-id>
POOL=principalSet://iam.googleapis.com/projects/725985974531/locations/global/workloadIdentityPools/github

# The read-only plan identity, with the roles in terraform_wif.tf
gcloud iam service-accounts create terraform-plan --display-name="Terraform plan (everything-as-code CI)" --project=$P
for r in roles/viewer roles/iam.securityReviewer roles/serviceusage.apiKeysViewer roles/serviceusage.serviceUsageConsumer roles/storage.objectViewer; do
  gcloud projects add-iam-policy-binding $P --member="serviceAccount:terraform-plan@$P.iam.gserviceaccount.com" --role=$r --condition=None -q >/dev/null
done

# main applies as terraform@, any everything-as-code pull request plans as terraform-plan@
gcloud iam service-accounts add-iam-policy-binding terraform@$P.iam.gserviceaccount.com --project=$P \
  --role=roles/iam.workloadIdentityUser --member="$POOL/attribute.ref/refs/heads/main"
gcloud iam service-accounts add-iam-policy-binding terraform-plan@$P.iam.gserviceaccount.com --project=$P \
  --role=roles/iam.workloadIdentityUser --member="$POOL/attribute.repository/mazino2d/everything-as-code"

# An empty state: with none, the first plan must lock and write one, which the
# read-only plan identity cannot. The generation precondition never overwrites.
printf '{"version":4,"terraform_version":"%s","serial":0,"lineage":"%s","outputs":{},"resources":[],"check_results":null}\n' \
  "$(terraform version -json | jq -r .terraform_version)" "$(uuidgen | tr A-Z a-z)" > /tmp/empty.tfstate
gcloud storage cp /tmp/empty.tfstate gs://mazino2d-as-se1-eac-tfstate/state/gcp/$P/default.tfstate --if-generation-match=0
```

Then import what was made by hand in the stack's `_import.tf` (section 4): `google_service_account.terraform_plan`, `google_project_iam_member.terraform_plan[...]` (one per role, an `import` block with `for_each = local.terraform_plan_roles` covers them), `google_service_account_iam_member.terraform_wif` and `terraform_plan_wif`.

### Variables

Secret and input variables are one JSON file in the same bucket, `secrets/gcp/<project-id>.tfvars.json`:

```bash
make secrets-edit STACK=terraform/gcp/<project-id>
```

CI and `make plan/apply` copy it to `terraform/gcp/<project-id>/ci.auto.tfvars.json` (git-ignored). There is no `gcp_credentials` variable. Stack-specific variables (for example `duckdns_token` for `mazino2d-as-se1-dev`) go in the same file.

Locally, run `gcloud auth application-default login` before `make plan STACK=...`.

---

## 4. Adopt the Project into Terraform State

The project was created by hand in step 1, so add an `import` block for it to the stack's `_import.tf`:

```hcl
import {
  to = module.project.google_project.this
  id = local.project_id
}
```

The first CI apply after merging adopts it; APIs and project settings are tracked from then on. Once that apply has run, delete the block (and `_import.tf` if nothing else is in it): an applied import is dead code.
