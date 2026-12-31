# Proxmox LXC Container Templates (`proxmox-001`)

This directory manages shared LXC container OS templates (`vztmpl`) on `proxmox-001` in a single Terraform state per template, rather than having each LXC stack download and own the same template file.

Individual LXC stacks using [`modules/proxmox-lxc`](../../../modules/proxmox-lxc) look up the already-downloaded template via a `data "proxmox_virtual_environment_file"` block instead of creating `proxmox_virtual_environment_download_file`.

## Templates

| Directory | OS | File | Datastore |
| :--- | :--- | :--- | :--- |
| `debian13/` | Debian 13 (Trixie) | `debian-13-standard_13.1-2_amd64.tar.zst` | `local` |

## Migrating Existing State (`debian13`)

Because `debian-13-standard_13.1-2_amd64.tar.zst` was originally downloaded by `terraform/proxmox/proxmox-001/caddy`, transfer ownership of the template to `ct_templates/debian13` before applying `caddy` or other LXCs:

1. **Remove the template resource from `caddy`'s state** (so `caddy` does not delete the shared file from Proxmox):
   ```sh
   cd terraform/proxmox/proxmox-001/caddy
   terraform init
   terraform state rm module.instance.proxmox_virtual_environment_download_file.template
   ```

2. **Import the existing template into `ct_templates/debian13`:**
   ```sh
   cd ../ct_templates/debian13
   terraform init
   terraform import proxmox_virtual_environment_download_file.debian13 local:vztmpl/debian-13-standard_13.1-2_amd64.tar.zst
   terraform plan
   ```
