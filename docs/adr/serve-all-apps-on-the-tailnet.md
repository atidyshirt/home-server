# Serve all apps on the tailnet

## Status

Accepted. Supersedes the "Full migration" rejection in
[use-tailscale-operator-for-tailnet-exposure.md](use-tailscale-operator-for-tailnet-exposure.md).
Will supersede [use-homelab-arpa-domain.md](use-homelab-arpa-domain.md) when stage 2 is complete.

## Context

Each app had two addresses: `*.homelab.arpa` through Traefik, and `*.<tailnet>.ts.net`. The first
address needs a private CA, a LAN DNS server, Split DNS and a gateway. Login on the tailnet also
failed when the gateway failed, because Dex used only `homelab.arpa`.

## Decision

- `homelab:tailnetDomain` in `Pulumi.homelab.yaml` is the only source of the tailnet domain. The
  gitops bridge gives it to the addons as `addons_tailnet_domain`.
- Each app gets a Tailscale `Ingress`. This includes Dex, which is now the issuer for all logins.
- `argocd-server` must reach the Dex issuer from the cluster, but cluster DNS does not resolve
  tailnet names. The Dex proxy accepts cluster traffic, and the `dex-tailnet` Service gives it a
  fixed address for `hostAliases`.
- Stage 1 adds the tailnet addresses. Stage 2 removes Traefik, `coredns-lan`, cert-manager, the CA
  and the `homelab.arpa` routes. Do stage 2 only after login works on the tailnet.

## Consequences

- A device without Tailscale cannot open any app. Blocky still gives DNS to LAN devices.
- Each `Ingress` adds one proxy pod with a 64 MiB memory request.
- The app hostnames are public in certificate transparency logs. The apps are not.
- The iPhone app contains its address at build time, so a tailnet rename needs a new build.
- The Auth0 claim `https://homelab.arpa/roles` stays. It is an identifier, not an address.
