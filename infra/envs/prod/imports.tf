# Adopts the resources that already existed before Terraform. These blocks
# are no-ops once the resources are in state, so they can be deleted after
# the first successful apply (or kept as a record of what was adopted).

import {
  for_each = toset([
    "firebase.googleapis.com",
    "firebasehosting.googleapis.com",
    "firebaserules.googleapis.com",
    "firebasestorage.googleapis.com",
    "firestore.googleapis.com",
    "identitytoolkit.googleapis.com",
    "securetoken.googleapis.com",
    "sheets.googleapis.com",
    "vision.googleapis.com",
  ])
  to = module.firebase.google_project_service.this[each.value]
  id = "uasc-prod/${each.value}"
}

import {
  to = module.firebase.google_firebase_project.this
  id = "projects/uasc-prod"
}

import {
  to = module.firebase.google_firebase_web_app.client
  id = "projects/uasc-prod/webApps/1:612904269960:web:d452206360c549a98e473d"
}

import {
  to = module.firebase.google_firebase_hosting_site.default
  id = "projects/uasc-prod/sites/uasc-prod"
}

import {
  to = module.firebase.google_firestore_database.default
  id = "projects/uasc-prod/databases/(default)"
}

import {
  to = module.firebase.google_firebaserules_release.firestore
  id = "projects/uasc-prod/releases/cloud.firestore"
}

import {
  to = module.firebase.google_storage_bucket.default
  id = "uasc-prod.firebasestorage.app"
}

import {
  to = module.firebase.google_firebase_storage_bucket.default
  id = "projects/uasc-prod/buckets/uasc-prod.firebasestorage.app"
}

import {
  to = module.firebase.google_firebaserules_release.storage
  id = "projects/uasc-prod/releases/firebase.storage/uasc-prod.firebasestorage.app"
}

import {
  to = module.firebase.google_service_account.this["server"]
  id = "projects/uasc-prod/serviceAccounts/firebase-adminsdk-7bnao@uasc-prod.iam.gserviceaccount.com"
}

import {
  to = module.firebase.google_service_account.this["deploy"]
  id = "projects/uasc-prod/serviceAccounts/github-action-uasc-prod@uasc-prod.iam.gserviceaccount.com"
}

import {
  for_each = toset([
    "roles/firebase.sdkAdminServiceAgent",
    "roles/firebaseauth.admin",
    "roles/iam.serviceAccountTokenCreator",
    "roles/storage.admin",
  ])
  to = module.firebase.google_project_iam_member.service_accounts["server/${each.value}"]
  id = "uasc-prod ${each.value} serviceAccount:firebase-adminsdk-7bnao@uasc-prod.iam.gserviceaccount.com"
}

import {
  for_each = toset([
    "roles/firebaseauth.admin",
    "roles/firebasehosting.admin",
    "roles/run.viewer",
    "roles/serviceusage.apiKeysViewer",
  ])
  to = module.firebase.google_project_iam_member.service_accounts["deploy/${each.value}"]
  id = "uasc-prod ${each.value} serviceAccount:github-action-uasc-prod@uasc-prod.iam.gserviceaccount.com"
}
