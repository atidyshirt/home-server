# Use the Tailscale Kubernetes operator for tailnet-only service exposure

## Status

Accepted

## Context

`homelab.arpa` (see [use-homelab-arpa-domain.md](use-homelab-arpa-domain.md)) and its
self-signed CA ([use-self-signed-ca-for-internal-tls.md](use-self-signed-ca-for-internal-tls.md))
solve LAN-wide access, including for devices that will never run the Tailscale client (IoT,
guests, smart TVs). The cost is a manual, per-device CA-trust step
(`docs/provisioning.md`) for every client that wants a browser without a certificate
warning - including the user's own tailnet-joined laptops and phones, which already get a
real, routable identity from Tailscale.

Tailscale's own control plane can issue publicly-trusted Let's Encrypt certificates for
`<hostname>.<tailnet>.ts.net` names, with zero per-client trust step, for any node actually
joined to the tailnet.

## Decision

Run the Tailscale Kubernetes operator (`applications/tailscale-operator/base`,
`addons/addon-tailscale-operator-appset.yaml`) as an addition to, not a replacement for, the
existing `homelab.arpa`/CoreDNS/self-signed-CA stack. Individual Services opt in to tailnet
exposure via the `tailscale.com/expose: "true"` annotation on their existing Service, keeping
their `homelab.arpa` `HTTPRoute` unchanged - both paths work side by side.

`argocd-server` is the first service exposed this way - a real pilot (admin-facing, used from
devices away from the LAN), not a throwaway test. Its Service is Pulumi-installed from
upstream's `install.yaml` (`provisioning/pulumi/src/argocd.ts`), not an addon under
`applications/`, so the annotation is applied the same way that file already patches
`argocd-server`'s Deployment for the rollouts extension and Dex trust: a plain
`sudo k0s kubectl patch service ... --type merge` via `runCommand`, not a typed
`k8s.core.v1.ServicePatch` - the typed resource does a live GET during `pulumi preview`
regardless of `dependsOn`, which fails on a from-scratch cluster before `argocd-server`
exists (same reasoning as the existing Deployment patches). Addon Services under
`applications/` instead get the annotation via a kustomize `patches:` block, since those are
plain manifests with no such preview-time ordering problem.

OAuth client credentials flow through the 1Password operator
(`applications/tailscale-operator/base/onepassword-items.yaml`), same as every other addon
secret - see [use-1password-operator-for-secrets.md](use-1password-operator-for-secrets.md).

## Alternatives Considered

- **Full migration**: retire `homelab.arpa`/self-signed CA/`coredns-lan`, expose every addon
  only via the Tailscale operator: rejected - any device that can't or won't run the
  Tailscale client (smart TVs, IoT, guests on the home wifi) would lose access entirely.
- **Ingress-per-service via `ingressClassName: tailscale`** instead of the `expose`
  annotation: viable alternative, not chosen for the pilot since the annotation is a
  single-line change to an existing Service rather than a new resource, for services that
  don't need Tailscale-specific Ingress features (path rules, etc.).

## Consequences

- Two independent exposure paths per opted-in service: `*.homelab.arpa` (LAN, self-signed
  CA) and `*.ts.net` (tailnet-only, trusted cert). No conflict - they're different listeners
  at different layers.
- Tailnet devices still need to trust the self-signed CA for any service that *hasn't* opted
  in to tailnet exposure - this doesn't remove that step repo-wide, only for services it's
  applied to.
- Requires one-time manual setup in the Tailscale admin console (OAuth client, ACL tag
  ownership, enabling HTTPS Certificates) - documented in `docs/provisioning.md`, same
  category of manual step as the existing Split-DNS/route-approval steps.
- Future improvement: expand the `tailscale.com/expose` annotation to more services now that
  the `argocd-server` pilot is verified working end-to-end.
