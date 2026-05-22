# modules/workload-identity/variables.tf
variable "project_id" {
  type = string
}

variable "namespace" {
  type        = string
  description = "Kubernetes namespace for the service account"
}

variable "service_account_name" {
  type        = string
  description = "Name for both the K8s and GCP service accounts"
}

variable "gcp_roles" {
  type        = list(string)
  description = "List of IAM roles to grant to the GCP service account"
  default     = []
}

variable "workload_identity_pool" {
  type        = string
  description = "Workload Identity pool from the GKE cluster"
}

variable "bucket" {
  description = "The name of the GCS bucket. If empty, IAM binding will be skipped."
  type        = string
  default     = "" 
}

variable "secret_name" {
  type        = string
  default     = null
  description = "The name or ID of the specific Google Secret Manager secret to grant access to."
}