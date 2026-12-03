variable "project_id" {
  description = "Google Cloud project where the lab VMs will be created."
  type        = string
}

variable "zone" {
  description = "Compute Engine zone for the lab VMs."
  type        = string
  default     = "asia-south1-a"
}
