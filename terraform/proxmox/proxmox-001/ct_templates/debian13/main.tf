resource "proxmox_virtual_environment_download_file" "debian13" {
  content_type = "vztmpl"
  datastore_id = "local"
  node_name    = "proxmox-001"
  url          = "http://download.proxmox.com/images/system/debian-13-standard_13.1-2_amd64.tar.zst"
}
