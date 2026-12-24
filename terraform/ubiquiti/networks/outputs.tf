output "networks" {
  description = "Managed UniFi networks keyed by logical name"
  value = {
    for key, net in module.networks : key => {
      id     = net.id
      name   = net.name
      vlan   = net.vlan
      subnet = net.subnet
    }
  }
}
