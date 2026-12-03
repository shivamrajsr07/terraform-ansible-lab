provider "google" {
  project = var.project_id
  zone    = var.zone
}

locals {
  vm_names = toset([
    "lab-web-01",
    "lab-web-02",
    "lab-tools-01",
  ])
}

resource "google_compute_instance" "lab_vm" {
  for_each     = local.vm_names
  name         = each.key
  machine_type = "e2-micro"

  labels = {
    lab = "terraform-ansible"
  }

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
      size  = 10
      type  = "pd-balanced"
    }
  }

  network_interface {
    subnetwork = "default"
  }
}
