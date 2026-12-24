variable "name" {
  type        = string
  description = "Name of the network"
}

variable "purpose" {
  type        = string
  description = "Purpose of the network (corporate, guest, or vlan-only)"
  default     = "corporate"
}

variable "vlan" {
  type        = number
  description = "802.1Q VLAN ID for the network"
  default     = null
}

variable "subnet" {
  type        = string
  description = "Gateway IP with CIDR prefix (e.g., 192.168.20.1/24)"
  default     = null
}

variable "domain_name" {
  type        = string
  description = "Local domain name for the network"
  default     = null
}

variable "dhcp_server" {
  type = object({
    enabled   = optional(bool, true)
    start     = optional(string)
    stop      = optional(string)
    leasetime = optional(string, "24h")
    dns = optional(object({
      enabled = optional(bool, true)
      servers = optional(list(string))
    }))
  })
  description = "DHCP server configuration for the network"
  default     = null
}
