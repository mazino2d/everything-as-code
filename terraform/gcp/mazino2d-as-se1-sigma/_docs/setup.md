# mazino2d-as-se1-sigma setup

Narration for [sigma-studio](https://github.com/mazino2d/sigma-studio): its GitHub
Actions call Text-to-Speech here, keylessly, on pull requests (previews) and tags
(final renders). There is one environment. The voice is a Gemini one
(`gemini-2.5-flash-tts`, served through Vertex AI), which has no free tier but costs
about 1–2 US cents per minute of narration. Every take is kept in the
`mazino2d-as-se1-sigma-voice` bucket (`voice.tf`): previews make the missing ones,
releases only read them, so a released video has the take reviewed in its PR. A
budget emails at 50 % and 100 %, and a kill switch unlinks billing once actual cost
reaches it.

Some steps have no Terraform or API support and are done by hand, once.

## 1. Project, Terraform service accounts and state

Follow [terraform/gcp/_docs/setup.md](../../_docs/setup.md) with
`<project-id>` = `mazino2d-as-se1-sigma` and billing account `mazino2d`. The stack
needs no variables.

Before the first plan, also by hand (the stack imports them, `_import.tf`):

- enable `cloudbilling.googleapis.com` and `serviceusage.googleapis.com`;
- create `terraform-plan`, grant it the roles in `terraform_wif.tf`, and bind
  `roles/iam.workloadIdentityUser` on `terraform` (eac's `main`) and `terraform-plan`
  (the eac repository), so CI can sign in before this stack has applied.

Its state and billing roles come from `terraform/gcp/mazino2d-as-se1-eac`
(`tfstate.tf`, `billing_iam.tf`).

## 2. GitHub Actions

The `sigma_studio_ci` output holds the values for sigma-studio's
`google-github-actions/auth` step. The github stack sets them as sigma-studio's
repository variables, so re-run apply on `terraform/github` after the first apply of
this stack.

## 3. Kill switch

The kill switch works as in
[dataplatform-as-se1-prd](../../dataplatform-as-se1-prd/_docs/setup.md). To recover
after it fires, re-run apply on `terraform/gcp/mazino2d-as-se1-sigma`.
