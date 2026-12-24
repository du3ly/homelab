variable "unifi_api_url" {
  type        = string
  description = "Base URL of the UniFi Cloud Gateway Ultra (without /api or port 8443)"
  default     = "https://192.168.1.1"
}

variable "unifi_api_key" {
  type        = string
  description = "API key for the UniFi Network application (can also be supplied via UNIFI_API_KEY)"
  sensitive   = true
  default     = null
}

variable "unifi_allow_insecure" {
  type        = bool
  description = "Skip TLS certificate verification for the gateway's self-signed certificate"
  default     = true
}

variable "unifi_site" {
  type        = string
  description = "UniFi site name to manage"
  default     = "default"
}
