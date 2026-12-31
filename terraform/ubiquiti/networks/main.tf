locals {
  networks = {
    homelab = {
      name        = "homelab"
      purpose     = "corporate"
      vlan        = 20
      subnet      = "192.168.20.1/24" # UniFi expects gateway IP with CIDR prefix
      domain_name = "home.arpa"
      dhcp_server = {
        enabled   = true
        start     = "192.168.20.100"
        stop      = "192.168.20.200"
        leasetime = "24h"
        dns = {
          enabled = true
          servers = ["192.168.20.31"]
        }
      }
    }
  }
}

module "networks" {
  source   = "../../modules/ubiquiti-network"
  for_each = local.networks

  name        = each.value.name
  purpose     = each.value.purpose
  vlan        = each.value.vlan
  subnet      = each.value.subnet
  domain_name = try(each.value.domain_name, null)
  dhcp_server = try(each.value.dhcp_server, null)
}

resource "unifi_device" "ucg_ultra" {
  mac = "0c:ea:14:87:60:c7"

  # Assign VLAN20 to Port 3
  port_override {
    index                 = 3
    native_networkconf_id = module.networks["homelab"].id
  }
}
