resource "google_container_cluster" "this" {
  name     = var.cluster_name
  location = var.region
  project  = var.project_id
  resource_labels = var.additional_labels
  deletion_protection = false

  # Use a separately managed node pool
  remove_default_node_pool = true
  initial_node_count       = 1

  min_master_version = var.kubernetes_version

  network    = var.network
  subnetwork = var.subnetwork

  # Enable private cluster
  ip_allocation_policy {
    cluster_secondary_range_name  = var.ip_range_pods
    services_secondary_range_name = var.ip_range_services
  }

  private_cluster_config {
    enable_private_nodes    = true
    enable_private_endpoint = false # Set to true for max security
    master_ipv4_cidr_block  = "172.16.0.0/28"
  }

  # Add-ons
  addons_config {
    gce_persistent_disk_csi_driver_config {
      enabled = true
    }

  }

  # Enable Workload Identity at the cluster level
  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  # Logging
  logging_config {
    enable_components = ["SYSTEM_COMPONENTS", "WORKLOADS"]
  }


  # Security configuration
  binary_authorization {
    evaluation_mode = "PROJECT_SINGLETON_POLICY_ENFORCE"
  }


  # Release channel
  release_channel {
    channel = "REGULAR"
  }
}


resource "google_project_iam_member" "gke_node_roles" {
  for_each = toset([
    "roles/logging.logWriter",
    "roles/monitoring.metricWriter",
    "roles/monitoring.viewer",
    "roles/stackdriver.resourceMetadata.writer"
  ])

  project = var.project_id
  role    = each.key
  member  = "serviceAccount:${google_service_account.gke_nodes.email}"
}

resource "google_container_node_pool" "this" {
  for_each   = var.node_pools
  name       = each.key
  cluster    = google_container_cluster.this.id
  project    = var.project_id

  node_count = lookup(each.value, "node_count", 1)

  autoscaling {
    min_node_count = lookup(each.value, "min_node_count", 1)
    max_node_count = lookup(each.value, "max_node_count", 10)
  }

  node_config {
    preemptible  = lookup(each.value, "spot", true)
    machine_type = lookup(each.value, "machine_type", "e2-micro")
    image_type   = "COS_CONTAINERD"
    disk_size_gb   = lookup(each.value, "disk_size_gb", 10)
    disk_type      = lookup(each.value, "disk_type", "pd-standard")

    # Dynamic Labels
    labels = lookup(each.value, "labels", {})

    # Dynamic Taints
    # We use a dynamic block so if 'taints' is empty, no taint is applied
    dynamic "taint" {
      for_each = lookup(each.value, "taints", [])
      content {
        key    = taint.value.key
        value  = taint.value.value
        effect = taint.value.effect
      }
    }

    service_account = google_service_account.gke_nodes.email
    oauth_scopes    = ["https://www.googleapis.com/auth/cloud-platform"]

    # Enable Workload Identity on the node pool
    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    metadata = {
      disable-legacy-endpoints = "true"
    }

  }
}

resource "google_project_iam_member" "gke_access" {
  for_each = var.access_entries

  project = var.project_id
  role    = each.value.role
  member  = each.value.principal

}

# Minimal service account for GKE nodes
resource "google_service_account" "gke_nodes" {
  account_id   = "${var.cluster_name}-nodes"
  display_name = "GKE Node Service Account for ${var.cluster_name}"
  project      = var.project_id
}