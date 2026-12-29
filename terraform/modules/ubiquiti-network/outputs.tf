output "id" {
  description = "ID of the network returned by the UniFi controller"
  value       = unifi_network.this.id
}

output "name" {
  description = "Name of the network"
  value       = unifi_network.this.name
}

output "vlan" {
  description = "VLAN ID assigned to the network"
  value       = unifi_network.this.vlan
}

output "subnet" {
  description = "Gateway IP and CIDR prefix of the network"
  value       = unifi_network.this.subnet
}
