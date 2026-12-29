terraform {
  required_version = ">= 1.6"

  required_providers {
    unifi = {
      source  = "ubiquiti-community/unifi"
      version = "~> 0.70"
    }
  }
}

provider "unifi" {
  api_url        = var.unifi_api_url
  api_key        = var.unifi_api_key
  allow_insecure = var.unifi_allow_insecure
  site           = var.unifi_site
}
