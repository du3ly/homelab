# Cilium Migration

The single-node Talos cluster uses Cilium for its CNI, kube-proxy replacement,
LoadBalancer IPAM, and Layer 2 announcements. The pool remains
`192.168.20.240-192.168.20.250`; ArgoCD is pinned to `192.168.20.240`.

## Talos control-plane patch

The patch disables Talos's bundled CNI and kube-proxy, so configure Cilium in
ArgoCD before applying it. On this single-node cluster, expect a brief
interruption to pod and LoadBalancer networking. After the node recovers, verify
Cilium is healthy and manually sync the Cilium LoadBalancer configuration
before relying on LoadBalancer services.

Apply the patch with:

```bash
talosctl patch machineconfig --nodes <CONTROL_PLANE_IP> \
  --patch @talos/talos-001/patches/controlplane.yaml
```

For a fresh install, install Cilium from ArgoCD after bootstrap. For an existing
cluster, follow the staged cutover below rather than applying the Talos patch
before the Cilium application is available.

For the existing cluster, merge the PRs in this order. Each PR depends on the
previous stage; do not merge a later stage early.

1. **Install Cilium — `cilium/01-install`.** MetalLB remains configured and
   continues serving LoadBalancer IPs. Merge this PR, manually sync the `cilium`
   application, and confirm Cilium's pods and CRDs are ready.
2. **Switch the Talos CNI — `cilium/02-talos-cni`.** Merge only after Cilium is
   healthy, then apply the Talos patch above. Expect a brief outage on the
   single node; use the NodePort fallback in `helm/argocd/README.md` if the
   LoadBalancer address is temporarily unavailable. Keep MetalLB installed
   until Cilium networking has recovered.
3. **Transfer LoadBalancer ownership — `cilium/03-lb-cutover`.** Before
   merging, add a cascading-deletion finalizer to both live MetalLB
   Applications:
   ```bash
   for app in metallb metallb-config; do
     kubectl patch application "$app" -n argocd --type merge \
       -p '{"metadata":{"finalizers":["resources-finalizer.argocd.argoproj.io"]}}'
   done
   ```
   Merge the PR and allow the root application to prune MetalLB. Then manually
   sync `cilium-config` to enable the IP pool and L2 announcement policy.
   Verify ArgoCD is reachable at `https://192.168.20.240`.

The Cilium chart and IP pool/policy applications do not auto-sync. This keeps
the disruptive CNI cutover and the potential LoadBalancer address overlap
under operator control.

After the cutover, Cilium manages the `192.168.20.240-192.168.20.250` IP pool
and announces LoadBalancer IPs on the local network. ArgoCD's service is pinned
to `192.168.20.240` in `helm/argocd/applications/argocd-self-manage.yaml`.
