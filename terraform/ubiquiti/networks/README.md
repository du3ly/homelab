# Ubiquiti UniFi Networks

Manages VLANs / LAN networks on the UniFi Cloud Gateway Ultra (UCG-Ultra) using the [`ubiquiti-network`](../../modules/ubiquiti-network) module and the [`ubiquiti-community/unifi`](https://registry.terraform.io/providers/ubiquiti-community/unifi/latest/docs) provider.

State is stored in the existing Garage S3 backend at `s3://terraform-state/ubiquiti/networks/terraform.tfstate`.

The out-of-the-box **Default** network is intentionally left unmanaged so existing connectivity is unaffected. It can be imported later if desired.

## Setup

1. **Create an API key** on the Cloud Gateway Ultra:
   - Log in locally to the gateway (default: `https://192.168.1.1`).
   - Open **Control Plane → Integrations** (or **Settings → Integrations** depending on firmware version) and create an API key.
   - Avoid using your Ubiquiti SSO cloud account credentials directly.

2. **Export credentials** (or place values in a gitignored `terraform.tfvars`):
   ```bash
   export UNIFI_API_KEY="<your-api-key>"
   # Plus your existing Garage S3 backend credentials (AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY)
   ```

3. **Initialize, plan, and apply**:
   ```bash
   cd terraform/ubiquiti/networks
   terraform init
   terraform plan
   terraform apply
   ```

## Notes

- **Subnet format:** UniFi expects the gateway IP with the CIDR prefix (e.g., `192.168.20.1/24`), not the network address (`192.168.20.0/24`).
- **Port:** UniFi OS consoles like the Cloud Gateway Ultra serve the API over HTTPS on port `443` — do not add `:8443` or `/api` to `unifi_api_url`.
- **Port 3:** The Cloud Gateway Ultra's port 3 is configured as an untagged access port on VLAN 20. Import the existing gateway into state before applying this configuration: `terraform import unifi_device.ucg_ultra 0c:ea:14:87:60:c7`.
- **Adding networks:** Add new entries under `local.networks` in `main.tf`. Optional `dhcp_server.dns` (`{ enabled = true, servers = ["192.168.1.21"] }`) and `domain_name` fields are already wired up if you later want to point VLANs at Unbound or set `home.arpa`.
