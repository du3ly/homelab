variable "ssh_public_key" {
  type        = string
  description = "SSH public key for the root account on the container"
  sensitive   = true
}

variable "ssh_private_key_path" {
  type        = string
  description = "Path to the SSH private key used by the remote-exec provisioner"
  default     = "~/.ssh/id_ed25519"
}

variable "vlogs_ingest_password" {
  type        = string
  description = "Password for the VictoriaLogs ingestion endpoint"
  sensitive   = true

  validation {
    condition     = can(regex("^[a-fA-F0-9]{64}$", var.vlogs_ingest_password))
    error_message = "Use a 64-character hexadecimal password generated with openssl rand -hex 32."
  }
}

variable "vlogs_ingest_ca_path" {
  type        = string
  description = "Local path to the trusted TLS certificate for the VictoriaLogs ingestion endpoint"
}
