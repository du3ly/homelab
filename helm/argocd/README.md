# ArgoCD Installation

This directory contains the ArgoCD configurations, AppProjects, applications, and bootstrap manifests for GitOps management.

## Installation (Helm)

To bootstrap ArgoCD so that it cleanly aligns with the self-managed configuration in `applications/argocd-self-manage.yaml`:

```bash
# 1. Add Argo Helm repository
helm repo add argo https://argoproj.github.io/argo-helm
helm repo update

# 2. Create namespace
kubectl create namespace argocd

# 3. Install ArgoCD via Helm
helm install argocd argo/argo-cd -n argocd --version 9.5.17 \
  --set dex.enabled=false \
  --set notifications.enabled=false \
  --set applicationSet.enabled=false \
  --set server.service.type=NodePort \
  --set server.service.nodePortHttps=30443
```

## Bootstrap App-of-Apps

Once the base ArgoCD pods are running, bootstrap the GitOps root application:

```bash
# 1. Apply system AppProject
kubectl apply -f helm/argocd/app-projects/system.yaml

# 2. Apply root application (recursively manages applications/)
kubectl apply -f helm/argocd/bootstrap/root-app.yaml
```

## Post-Installation

### 1. GitHub Actions Runner Secret (Required for ARC)

If using the GitHub Actions Runner Controller (`arc-runner-set`), create the GitHub PAT secret:

```bash
kubectl create namespace arc-runners
kubectl create secret generic pre-defined-secret \
  -n arc-runners \
  --from-literal=github_token=<YOUR_GITHUB_PAT>
```

### 2. Get Initial Admin Password

```bash
argocd admin initial-password -n argocd
```

### 3. Access UI & Login

- **UI (LoadBalancer):** `https://192.168.20.240`
- **UI (NodePort fallback):** `https://<NODE_IP>:30443`
- **Anonymous access:** visitors can view Argo CD resources; changes require
  logging in with the existing admin account.
- **CLI Login:**
  ```bash
  argocd login 192.168.20.240 --username admin
  ```

> [!NOTE]
> ArgoCD is configured as `type: LoadBalancer` in
> `helm/argocd/applications/argocd-self-manage.yaml`.

## Cluster Monitoring

The `victoria-metrics` Argo CD application deploys VictoriaMetrics, vmagent,
node-exporter, kube-state-metrics, and Grafana to the `monitoring` namespace.
Grafana is available at `https://grafana.home.arpa`; its LoadBalancer address
is `192.168.20.241`, and VictoriaMetrics remains internal to the cluster.
The initial VictoriaMetrics data directory and Grafana storage are ephemeral.

Before the root application syncs the new `victoria-metrics` application,
reapply the AppProject with its updated Helm source allow-list and create
Grafana's admin secret. Keep the password file private and use a unique
password:

```bash
kubectl apply -f helm/argocd/app-projects/system.yaml
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
kubectl label namespace monitoring \
  pod-security.kubernetes.io/enforce=privileged \
  pod-security.kubernetes.io/audit=privileged \
  pod-security.kubernetes.io/warn=privileged \
  --overwrite
kubectl create secret generic grafana-admin \
  --namespace monitoring \
  --from-literal=admin-user=admin \
  --from-file=admin-password=/path/to/secure/password-file
```

Apply the existing Caddy and Unbound Terraform configurations after the
monitoring application is synced to publish the `grafana.home.arpa` route.

### VictoriaLogs in Grafana

The `victoria-logs` Argo CD application deploys VictoriaLogs with ephemeral
pod storage and a 7-day retention target. Logs are lost whenever the
VictoriaLogs pod is recreated, including during upgrades or rescheduling; the
retention setting does not make this storage durable.

Grafana installs the VictoriaLogs data source plugin and provisions a
`VictoriaLogs` data source pointing to the in-cluster service. Open
`https://grafana.home.arpa`, then use **Explore** and select **VictoriaLogs**
to search logs. Grafana authentication protects the search UI. VictoriaLogs
itself has no built-in authentication, so its HTTP service stays `ClusterIP`
and is not directly exposed outside Kubernetes.

The built-in VictoriaLogs UI remains available for in-cluster troubleshooting
through a port-forward:

```bash
kubectl -n monitoring port-forward svc/vlogs 9428:9428
```

Then open `http://localhost:9428/select/vmui/`. The separate
`victoria-logs-ingest` gateway below is for writes only; do not expose the
unauthenticated VictoriaLogs query API to the LAN or Internet.

### Proxmox LXC logs

The Caddy and Unbound Terraform stacks install `vlagent` and
`systemd-journal-upload`. The uploader forwards the host's journal to the
loopback `vlagent` listener using VictoriaLogs' Journald ingestion protocol;
`vlagent` buffers up to 500 MB on disk and forwards using the native protocol.
Caddy access logging is enabled for its configured sites. Unbound DNS query
logging remains disabled.

This sends **all host journal entries**, not only Caddy and Unbound. Query by
the `_SYSTEMD_UNIT` stream field to focus on `caddy.service` or
`unbound.service`. VictoriaLogs also stores the journald timestamp and other
structured fields.

The LXC configs require the `victoria-logs-ingest` HTTPS gateway at
`192.168.20.242`. It enforces Basic authentication and forwards only
`/insert/native` to `http://vlogs.monitoring.svc.cluster.local:9428`; all
other paths return 404. The VictoriaLogs service itself remains ClusterIP-only.

Create the two Kubernetes secrets before Argo CD syncs the application. Keep
the password and private key out of the repository:

```bash
openssl rand -hex 32
sudo apt-get install apache2-utils
htpasswd -nm vlogs-lxc > .htpasswd
openssl req -x509 -newkey rsa:3072 -nodes -days 365 \
  -keyout vlogs-ingest.key -out vlogs-ingest.crt \
  -subj "/CN=192.168.20.242" \
  -addext "subjectAltName=IP:192.168.20.242" \
  -addext "basicConstraints=critical,CA:TRUE" \
  -addext "keyUsage=critical,digitalSignature,keyCertSign,keyEncipherment"
kubectl -n monitoring create secret tls vlogs-ingest-tls \
  --cert=vlogs-ingest.crt --key=vlogs-ingest.key \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl -n monitoring create secret generic vlogs-ingest-auth \
  --from-file=.htpasswd=.htpasswd \
  --dry-run=client -o yaml | kubectl apply -f -
```

Use the password printed by `openssl rand -hex 32` when prompted by
`htpasswd`, and pass the same password to Terraform. The certificate is
self-signed and includes the gateway IP in its subject alternative names;
`vlagent` trusts that certificate through `vlogs_ingest_ca_path`.

Once the gateway is configured, apply each Terraform stack with the same
password and local certificate path:

```text
vlogs_ingest_password=<gateway password>
vlogs_ingest_ca_path=<path to the trusted gateway certificate>
```

Supply the password through a protected Terraform variable file or
`TF_VAR_vlogs_ingest_password`; never commit it. The gateway uses the fixed
ingestion URL `https://192.168.20.242/insert/native` and Basic-auth user
`vlogs-lxc`. `vlagent` runs as its own unprivileged service user.
