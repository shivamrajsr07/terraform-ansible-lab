output "lab_vm_names" {
  description = "Names of the VMs provisioned by this lab."
  value       = sort([for vm in google_compute_instance.lab_vm : vm.name])
}
