output "template_file_id" {
  description = "Proxmox volume ID of the Debian 13 LXC template"
  value       = proxmox_virtual_environment_download_file.debian13.id
}
