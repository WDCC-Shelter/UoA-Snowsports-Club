variable "project_id" {
  description = "GCP / Firebase project for this environment."
  type        = string
}

variable "region" {
  description = "Default region. Should match the Firestore database location."
  type        = string
}
