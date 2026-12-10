module "firebase" {
  source = "../../modules/gcp-firebase"

  project_id = var.project_id
  region     = var.region

  # iam, iamcredentials, sts, storage, serviceusage and cloudresourcemanager
  # are enabled by infra/bootstrap in this project, so they are not repeated.
  apis = [
    "firebase.googleapis.com",
    "firebasehosting.googleapis.com",
    "firebaserules.googleapis.com",
    "firebasestorage.googleapis.com",
    "firestore.googleapis.com",
    "identitytoolkit.googleapis.com",
    "securetoken.googleapis.com",
    "sheets.googleapis.com",
    "vision.googleapis.com",
  ]

  web_app_display_name = "UASC-PROD"

  storage_bucket = {
    name          = "uasc-prod.firebasestorage.app"
    storage_class = "REGIONAL"
    cors = [{
      origins         = ["https://uasc.co.nz"]
      methods         = ["GET", "POST"]
      max_age_seconds = 3600
    }]
  }

  firestore_rules_path = "${path.root}/../../../firestore.rules"
  storage_rules_path   = "${path.root}/../../../storage.rules"

  server_service_account = {
    account_id   = "firebase-adminsdk-7bnao"
    display_name = "firebase-adminsdk"
    description  = "Firebase Admin SDK Service Agent"
    roles = [
      "roles/firebase.sdkAdminServiceAgent",
      "roles/firebaseauth.admin",
      "roles/iam.serviceAccountTokenCreator",
      "roles/storage.admin",
    ]
  }

  # Prod client deploys to Cloudflare Pages now; this account looks unused.
  # Kept as-is until confirmed, then it can be deleted.
  deploy_service_account = {
    account_id   = "github-action-uasc-prod"
    display_name = "github-action-uasc-prod"
    description  = "Deploys the client to production for UASC"
    roles = [
      "roles/firebaseauth.admin",
      "roles/firebasehosting.admin",
      "roles/run.viewer",
      "roles/serviceusage.apiKeysViewer",
    ]
  }
}
