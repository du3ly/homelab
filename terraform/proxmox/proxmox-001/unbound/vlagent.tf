locals {
  vlagent_password_b64 = base64encode(var.vlogs_ingest_password)
}

resource "null_resource" "vlagent" {
  depends_on = [null_resource.unbound_config]

  triggers = {
    version              = "v1.57.0"
    service_hash         = filemd5("${path.module}/../vlagent.service")
    upload_config_hash   = filemd5("${path.module}/../journal-upload.conf")
    upload_unit_hash     = filemd5("${path.module}/../systemd-journal-upload.service.d/vlagent.conf")
    ca_hash              = filemd5(var.vlogs_ingest_ca_path)
    credential_hash      = sha256(var.vlogs_ingest_password)
  }

  connection {
    type        = "ssh"
    host        = local.unbound_ip
    user        = "root"
    private_key = file(var.ssh_private_key_path)
  }

  provisioner "remote-exec" {
    inline = [
      "apt-get update",
      "apt-get install -y ca-certificates curl systemd-journal-remote",
      "curl -fsSL --proto '=https' --proto-redir '=https' https://github.com/VictoriaMetrics/VictoriaLogs/releases/download/v1.57.0/vlutils-linux-amd64-v1.57.0.tar.gz -o /tmp/vlutils-linux-amd64-v1.57.0.tar.gz",
      "curl -fsSL --proto '=https' --proto-redir '=https' https://github.com/VictoriaMetrics/VictoriaLogs/releases/download/v1.57.0/vlutils-linux-amd64-v1.57.0_checksums.txt -o /tmp/vlutils_checksums.txt",
      "grep 'vlutils-linux-amd64-v1.57.0.tar.gz$' /tmp/vlutils_checksums.txt > /tmp/vlutils.sha256",
      "test -s /tmp/vlutils.sha256",
      "cd /tmp && sha256sum -c /tmp/vlutils.sha256",
      "tar -xzf /tmp/vlutils-linux-amd64-v1.57.0.tar.gz -C /tmp vlagent-prod",
      "install -m 0755 /tmp/vlagent-prod /usr/local/bin/vlagent-prod",
      "rm -f /tmp/vlutils-linux-amd64-v1.57.0.tar.gz /tmp/vlutils_checksums.txt /tmp/vlutils.sha256 /tmp/vlagent-prod",
      "getent group vlagent >/dev/null || groupadd --system vlagent",
      "getent passwd vlagent >/dev/null || useradd --system --gid vlagent --home-dir /var/lib/vlagent --shell /usr/sbin/nologin vlagent",
      "install -d -o root -g vlagent -m 0750 /etc/vlagent",
      "install -d -o vlagent -g vlagent -m 0750 /var/lib/vlagent",
      "mkdir -p /etc/systemd/journal-upload.conf.d /etc/systemd/system/systemd-journal-upload.service.d",
    ]
  }

  provisioner "file" {
    source      = "${path.module}/../vlagent.service"
    destination = "/etc/systemd/system/vlagent.service"
  }

  provisioner "file" {
    source      = "${path.module}/../journal-upload.conf"
    destination = "/etc/systemd/journal-upload.conf.d/90-vlagent.conf"
  }

  provisioner "file" {
    source      = "${path.module}/../systemd-journal-upload.service.d/vlagent.conf"
    destination = "/etc/systemd/system/systemd-journal-upload.service.d/10-vlagent.conf"
  }

  provisioner "file" {
    source      = var.vlogs_ingest_ca_path
    destination = "/etc/vlagent/vlogs-ingest-ca.pem"
  }

  provisioner "remote-exec" {
    inline = [
      "printf '%s' '${local.vlagent_password_b64}' | base64 -d > /etc/vlagent/remote-password.txt",
      "chown root:vlagent /etc/vlagent/remote-password.txt",
      "chmod 0640 /etc/vlagent/remote-password.txt",
      "chmod 0644 /etc/vlagent/vlogs-ingest-ca.pem /etc/systemd/system/vlagent.service /etc/systemd/journal-upload.conf.d/90-vlagent.conf /etc/systemd/system/systemd-journal-upload.service.d/10-vlagent.conf",
      "vlagent-prod -version",
      "systemd-analyze verify /etc/systemd/system/vlagent.service",
      "systemctl daemon-reload",
      "systemctl enable vlagent.service systemd-journal-upload.service",
      "systemctl restart vlagent.service",
      "systemctl restart systemd-journal-upload.service",
    ]
  }
}
