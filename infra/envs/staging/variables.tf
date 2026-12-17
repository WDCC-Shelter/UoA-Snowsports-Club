variable "project_id" {
  description = "GCP / Firebase project for this environment."
  type        = string
}

variable "region" {
  description = "Default region. Should match the Firestore database location."
  type        = string
}

variable "oci_tenancy_ocid" {
  description = "Oracle Cloud tenancy. The server's resources live in its root compartment."
  type        = string
}

variable "oci_region" {
  description = "Oracle Cloud region of the server."
  type        = string
}
