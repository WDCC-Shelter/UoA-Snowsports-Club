output "web_app_id" {
  value = google_firebase_web_app.client.app_id
}

output "storage_bucket" {
  value = google_storage_bucket.default.name
}

output "server_service_account_email" {
  value = google_service_account.this["server"].email
}
