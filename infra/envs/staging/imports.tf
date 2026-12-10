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
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "identitytoolkit.googleapis.com",
    "securetoken.googleapis.com",
    "sheets.googleapis.com",
    "storage.googleapis.com",
    "vision.googleapis.com",
  ])
  to = module.firebase.google_project_service.this[each.value]
  id = "uasc-ceebc/${each.value}"
}

import {
  to = module.firebase.google_firebase_project.this
  id = "projects/uasc-ceebc"
}

import {
  to = module.firebase.google_firebase_web_app.client
  id = "projects/uasc-ceebc/webApps/1:270675768091:web:ea81f130925433bf5219be"
}

import {
  to = module.firebase.google_firebase_hosting_site.default
  id = "projects/uasc-ceebc/sites/uasc-ceebc"
}

import {
  to = module.firebase.google_firestore_database.default
  id = "projects/uasc-ceebc/databases/(default)"
}

import {
  to = module.firebase.google_firebaserules_release.firestore
  id = "projects/uasc-ceebc/releases/cloud.firestore"
}

import {
  to = module.firebase.google_storage_bucket.default
  id = "uasc-ceebc.appspot.com"
}

import {
  to = module.firebase.google_firebase_storage_bucket.default
  id = "projects/uasc-ceebc/buckets/uasc-ceebc.appspot.com"
}

import {
  to = module.firebase.google_firebaserules_release.storage
  id = "projects/uasc-ceebc/releases/firebase.storage/uasc-ceebc.appspot.com"
}

import {
  to = module.firebase.google_service_account.this["server"]
  id = "projects/uasc-ceebc/serviceAccounts/firebase-adminsdk-jmorn@uasc-ceebc.iam.gserviceaccount.com"
}

import {
  to = module.firebase.google_service_account.this["deploy"]
  id = "projects/uasc-ceebc/serviceAccounts/github-action-613625583@uasc-ceebc.iam.gserviceaccount.com"
}

import {
  for_each = toset([
    "roles/datastore.user",
    "roles/firebase.sdkAdminServiceAgent",
    "roles/firebaseappcheck.admin",
    "roles/firebaseauth.admin",
    "roles/iam.serviceAccountTokenCreator",
    "roles/storage.admin",
  ])
  to = module.firebase.google_project_iam_member.service_accounts["server/${each.value}"]
  id = "uasc-ceebc ${each.value} serviceAccount:firebase-adminsdk-jmorn@uasc-ceebc.iam.gserviceaccount.com"
}

import {
  for_each = toset([
    "roles/firebaseauth.admin",
    "roles/firebasehosting.admin",
    "roles/run.viewer",
    "roles/serviceusage.apiKeysViewer",
  ])
  to = module.firebase.google_project_iam_member.service_accounts["deploy/${each.value}"]
  id = "uasc-ceebc ${each.value} serviceAccount:github-action-613625583@uasc-ceebc.iam.gserviceaccount.com"
}
