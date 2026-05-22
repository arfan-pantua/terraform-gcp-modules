resource "google_service_account" "workload" {
  account_id   = var.service_account_name
  display_name = "Workload Identity SA for ${var.service_account_name}"
  project      = var.project_id
}

# Grant IAM roles to the GCP service account
resource "google_project_iam_member" "workload_roles" {
  for_each = toset(var.gcp_roles)

  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.workload.email}"
}

resource "google_storage_bucket_iam_member" "workload_storage" {
  # If var.bucket is not empty, count is 1. If it's empty, count is 0.
  count = var.bucket != "" && var.bucket != null ? 1 : 0

  bucket = var.bucket
  role   = "roles/storage.objectUser"
  member = "serviceAccount:${google_service_account.workload.email}"
}

resource "google_secret_manager_secret_iam_member" "workload_secret" {
  # If var.secret_name is not empty or null, create 1 resource instance.
  count = var.secret_name != "" && var.secret_name != null ? 1 : 0

  secret_id = var.secret_name
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.workload.email}"
}


# Allow the Kubernetes service account to impersonate the GCP service account
resource "google_service_account_iam_binding" "workload_identity" {
  service_account_id = google_service_account.workload.name
  role               = "roles/iam.workloadIdentityUser"

  members = [
    "serviceAccount:${var.workload_identity_pool}[${var.namespace}/${var.service_account_name}]"
  ]
}
