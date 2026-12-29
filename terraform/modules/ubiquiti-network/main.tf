resource "unifi_network" "this" {
  name        = var.name
  purpose     = var.purpose
  vlan        = var.vlan
  subnet      = var.subnet
  domain_name = var.domain_name

  dhcp_server = var.dhcp_server == null ? null : {
    enabled   = var.dhcp_server.enabled
    start     = var.dhcp_server.start
    stop      = var.dhcp_server.stop
    leasetime = var.dhcp_server.leasetime
    dns       = var.dhcp_server.dns
  }
}
