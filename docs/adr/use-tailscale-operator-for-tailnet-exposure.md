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
joined to the tailnet - but only for `Ingress`-based exposure, which provisions its own
dedicated proxy/device per resource. The simpler `tailscale.com/expose` Service annotation
(no second device) does raw L4 TCP passthrough to whatever ports the Service defines -
confirmed in `cmd/k8s-operator/svc.go`, it sets `sts.ClusterTargetIP = svc.Spec.ClusterIP` and
forwards ports verbatim, with no TLS termination of its own.

## Decision

Run the Tailscale Kubernetes operator (`applications/tailscale-operator/base`,
`addons/addon-tailscale-operator-appset.yaml`) as an addition to, not a replacement for, the
existing `homelab.arpa`/CoreDNS/self-signed-CA stack. Individual Services opt in to tailnet
exposure via the `tailscale.com/expose: "true"` annotation on their existing Service, keeping
their `homelab.arpa` `HTTPRoute` unchanged - both paths work side by side.

Because `tailscale.com/expose` is raw TCP passthrough, tailnet clients reach each opted-in
service over **plain HTTP** (`http://<hostname>.<tailnet>.ts.net`), not HTTPS - the Service's
backend already speaks HTTP, not TLS, since something in front of it (Traefik, for the LAN
path) was already doing TLS termination, same as `argocd-server`'s `server.insecure: true`.
This isn't a security regression versus HTTPS: Tailscale's WireGuard tunnel already encrypts
and authenticates the whole device-to-device connection, independent of the application-layer
protocol riding on top of it.

`argocd-server` is the exception. It uses a Tailscale `Ingress`
(`bootstrap/argocd/ingress.yaml`, applied by Pulumi) at `https://argocd.<tailnet>.ts.net`:

- ArgoCD marks its SSO cookies `Secure` when its main `url` is HTTPS. Browsers do not store
  `Secure` cookies from an HTTP site, so SSO fails over plain HTTP.
- `additionalUrls` in `argocd-cm` and the `argocd` redirect URIs in Dex must contain the HTTPS
  address.

VictoriaMetrics also uses an `Ingress` (`applications/monitoring/base/ingress.yaml`), because an
`Ingress` can expose only some paths.

Use an `Ingress` for each service that uses SSO. Addon Services under `applications/` that do not
need HTTPS get the `expose` annotation through a kustomize `patches:` block.

OAuth client credentials flow through the 1Password operator
(`applications/tailscale-operator/base/onepassword-items.yaml`), same as every other addon
secret - see [use-1password-operator-for-secrets.md](use-1password-operator-for-secrets.md).

## Alternatives Considered

- **Full migration**: retire `homelab.arpa`/self-signed CA/`coredns-lan`, expose every addon
  only via the Tailscale operator: rejected - any device that can't or won't run the
  Tailscale client (smart TVs, IoT, guests on the home wifi) would lose access entirely.
- **`Ingress` for every service** instead of the `expose` annotation: rejected - the WireGuard
  tunnel already covers transport security, so most services do not need a certificate.

## Consequences

- Two independent exposure paths per opted-in service: `*.homelab.arpa` over HTTPS (LAN,
  self-signed CA) and `*.ts.net` (tailnet-only; plain HTTP with `expose`, HTTPS with
  `Ingress`). No conflict - different listeners, different layers. Users must type `http://` for services that use `expose`.
- Tailnet devices still need to trust the self-signed CA for any service that *hasn't* opted
  in to tailnet exposure - this doesn't remove that step repo-wide, only for services it's
  applied to.
- Requires one-time manual setup in the Tailscale admin console (OAuth client, ACL tag
  ownership, enabling HTTPS Certificates) - documented in `docs/provisioning.md`, same
  category of manual step as the existing Split-DNS/route-approval steps.
- The pod network MTU is 1200, but a Tailscale proxy sends packets of up to 1360 bytes. Each full
  packet splits, and large downloads become very slow. The `low-mtu` `ProxyClass` prevents this. It
  also stops IPv6 to the proxy. Add the `tailscale.com/proxy-class: low-mtu` label to each new
  exposed resource.
- The ArgoCD hostname is public in certificate transparency logs. The service is not.
- ArgoCD SSO still needs `dex.homelab.arpa`, so each tailnet device needs Split DNS and CA trust.
