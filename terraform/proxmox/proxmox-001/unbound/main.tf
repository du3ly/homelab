locals {
  unbound_ip = "192.168.20.30"
}

module "instance" {
  source = "../../../modules/proxmox-lxc"

  vm_id    = 301
  hostname = "unbound"

  # Unbound is extremely lean — 1 vCPU and 512 MB is plenty
  cpu_cores = 1
  memory_mb = 512
  disk_size = 4

  ipv4_address   = "${local.unbound_ip}/24"
  network_bridge = "vmbr0"

  template_datastore = "local"
  disk_datastore     = "vmstore"

  ssh_key = [var.ssh_public_key]
}

# Initial host provisioning: install Unbound and enable service
resource "null_resource" "unbound_init" {
  depends_on = [module.instance]

  connection {
    type        = "ssh"
    host        = local.unbound_ip
    user        = "root"
    private_key = file(var.ssh_private_key_path)
  }

  provisioner "remote-exec" {
    inline = [
      "apt-get update",
      "apt-get install -y unbound",
      "systemctl enable unbound",
    ]
  }
}

# Deploy Unbound configuration and reload/restart service when configuration changes
resource "null_resource" "unbound_config" {
  depends_on = [null_resource.unbound_init]

  triggers = {
    unbound_conf_hash = filemd5("${path.module}/unbound.conf")
  }

  connection {
    type        = "ssh"
    host        = local.unbound_ip
    user        = "root"
    private_key = file(var.ssh_private_key_path)
  }

  provisioner "file" {
    source      = "${path.module}/unbound.conf"
    destination = "/etc/unbound/unbound.conf.d/homelab.conf"
  }

  provisioner "remote-exec" {
    inline = [
      "unbound-checkconf",
      "systemctl reload-or-restart unbound",
    ]
  }
}
