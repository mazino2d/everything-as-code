# mazino2d-as-se1-sigma setup

Narration for [sigma-studio](https://github.com/mazino2d/sigma-studio): its GitHub
Actions call Text-to-Speech here, keylessly, on pull requests (previews) and tags
(final renders). There is one environment. The target cost is zero (Text-to-Speech's
free tier); a budget emails at 50 % and 100 %, and a kill switch unlinks billing once
actual cost reaches it.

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

## 4. YouTube

Release tags publish episodes to the channel through the YouTube Data API, as
`gha-sigma-studio-publish` (only `refs/tags/*` may impersonate it). The
channel's OAuth credentials are one Secret Manager secret, `youtube-oauth`,
whose value is added by hand so it never enters the Terraform state:

1. In the console of this project, configure the OAuth consent screen:
   External, the channel owner's Google account as a test user, then **Publish
   app** (in Testing mode, refresh tokens expire after 7 days). The app stays
   unverified; Google shows a warning on sign-in, which is fine for one user.
2. Create an OAuth client of type *Desktop app*.
3. Get a refresh token with the `youtube.upload` and `youtube.force-ssl`
   scopes: `npm run youtube:auth` in sigma-studio, signed in as the channel.
4. Store the JSON `{"client_id", "client_secret", "refresh_token"}`:
   `gcloud secrets versions add youtube-oauth --project=mazino2d-as-se1-sigma --data-file=-`

Uploads from an unverified API project are private until the project passes
YouTube's API compliance audit (the *YouTube API Services - Audit and Quota
Extension Form*).
