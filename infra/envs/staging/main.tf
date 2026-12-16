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

  web_app_display_name = "react-frontend"

  storage_bucket = {
    name          = "uasc-ceebc.appspot.com"
    storage_class = "STANDARD"
  }

  firestore_rules_path = "${path.root}/../../../firestore.rules"
  storage_rules_path   = "${path.root}/../../../storage.rules"

  server_service_account = {
    account_id   = "firebase-adminsdk-jmorn"
    display_name = "firebase-adminsdk"
    description  = "Firebase Admin SDK Service Agent"
    roles = [
      "roles/datastore.user",
      "roles/firebase.sdkAdminServiceAgent",
      "roles/firebaseappcheck.admin",
      "roles/firebaseauth.admin",
      "roles/iam.serviceAccountTokenCreator",
      "roles/storage.admin",
    ]
  }

  # Used by deploy-client-staging.yml (secret FIREBASE_SERVICE_ACCOUNT_UASC_CEEBC).
  deploy_service_account = {
    account_id   = "github-action-613625583"
    display_name = "GitHub Actions (UoaWDCC/uasc-web)"
    description  = "A service account with permission to deploy to Firebase Hosting for the GitHub repository UoaWDCC/uasc-web"
    roles = [
      "roles/firebaseauth.admin",
      "roles/firebasehosting.admin",
      "roles/run.viewer",
      "roles/serviceusage.apiKeysViewer",
    ]
  }
}
