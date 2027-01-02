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

The `victoria-logs` Argo CD application deploys VictoriaLogs with a 7-day
retention target and a 10 GiB persistent volume. The PVC uses the cluster's
default StorageClass; if there is no default provisioner, set
`server.persistentVolume.storageClassName` in the application values before
syncing. Adjust capacity and retention after measuring log ingestion.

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

Then open `http://localhost:9428/select/vmui/`. Log shippers outside the
cluster will need a separate, restricted ingestion endpoint when collection
is configured; do not expose the unauthenticated query API to the LAN or
Internet.
