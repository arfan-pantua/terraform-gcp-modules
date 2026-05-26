variable "project_id" { type = string }
variable "region"     { type = string }
variable "cluster_name" { type = string }
variable "kubernetes_version" { type = string }
variable "network"    { type = string }
variable "subnetwork" { type = string }

variable "ip_range_pods"     { type = string }
variable "ip_range_services" { type = string }

variable "min_size"      { default = 1 }
variable "max_size"      { default = 10 }
variable "desired_size"  { default = 1 }
variable "instance_type" { default = "e2-micro" }

variable "access_entries" {
  description = "Map of IAM members and their GKE roles"
  type = map(object({
    principal = string # The user email or service account
    role      = string # The GCP IAM role (e.g., roles/container.admin)
  }))
  default = {}
}

variable "node_pools" {
  description = "Map of node pool configurations"
  type        = any
  default     = {}
}

variable "additional_labels" {
  type        = map(string)
  description = "A map of labels to apply to all resources"
}