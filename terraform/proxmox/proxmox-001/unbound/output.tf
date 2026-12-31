output "vm_id" {
  description = "VM/CT ID of the Unbound container"
  value       = module.instance.vm_id
}

output "hostname" {
  description = "Container hostname"
  value       = module.instance.hostname
}

output "unbound_conf" {
  description = "Current deployed Unbound configuration"
  value       = file("${path.module}/unbound.conf")
  depends_on  = [null_resource.unbound_config]
}
