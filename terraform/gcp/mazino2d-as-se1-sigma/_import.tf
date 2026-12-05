# Made by hand before the first apply (terraform/gcp/_docs/setup.md and
# _docs/setup.md); delete these blocks once applied.
import {
  to = module.project.google_project.this
  id = "projects/mazino2d-as-se1-sigma"
}

import {
  to = google_service_account.terraform_plan
  id = "projects/mazino2d-as-se1-sigma/serviceAccounts/terraform-plan@mazino2d-as-se1-sigma.iam.gserviceaccount.com"
}

import {
  for_each = local.terraform_plan_roles
  to       = google_project_iam_member.terraform_plan[each.value]
  id       = "mazino2d-as-se1-sigma ${each.value} serviceAccount:terraform-plan@mazino2d-as-se1-sigma.iam.gserviceaccount.com"
}

import {
  to = google_service_account_iam_member.terraform_wif
  id = "projects/mazino2d-as-se1-sigma/serviceAccounts/terraform@mazino2d-as-se1-sigma.iam.gserviceaccount.com roles/iam.workloadIdentityUser ${local.eac_main}"
}

import {
  to = google_service_account_iam_member.terraform_plan_wif
  id = "projects/mazino2d-as-se1-sigma/serviceAccounts/terraform-plan@mazino2d-as-se1-sigma.iam.gserviceaccount.com roles/iam.workloadIdentityUser ${local.eac_repository}"
}
