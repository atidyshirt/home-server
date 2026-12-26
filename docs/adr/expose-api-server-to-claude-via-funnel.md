# Expose the API server to Claude cloud sessions via Tailscale Funnel

## Status

Superseded by
[give-claude-cluster-access-over-the-tailnet.md](give-claude-cluster-access-over-the-tailnet.md)

## Context

Claude cloud sessions reach the network only through an HTTPS proxy. The proxy allows port 443
only. It does not support client certificates or protocol upgrades, so a session cannot join the
tailnet. The API server is reachable only on the LAN and the tailnet, with a private CA.

## Decision

- A Tailscale `Ingress` with `tailscale.com/funnel: "true"` publishes the `kubernetes` Service at
  `https://k8s-api.<tailnet>.ts.net`. The certificate is publicly trusted.
- The `claude` ServiceAccount authenticates with a bearer token. The Claude environment stores
  the token, and its proxy adds the token to each request.
- RBAC is read-only: the built-in `view` role, plus a small set of cluster resources. Neither role
  can read Secrets. Changes go through git.
- All resources are in `default`, because an `Ingress` backend must be in the same namespace.
- The `claude-access` toggle removes the exposure and the token.

## Alternatives Considered

- **Join the tailnet from the session**: rejected, the session proxy blocks it.
- **Cloudflare Tunnel**: rejected, it adds a second vendor and needs a public domain.
- **Write access**: rejected, ArgoCD self-heal reverts direct changes.

## Consequences

- The API server is public. The token and RBAC are the only protection for resource access.
- Anonymous clients can read `/version` and the health endpoints.
- The hostname is public in certificate transparency logs.
- The token does not expire. To rotate it, delete the `claude-token` Secret. ArgoCD creates it again.
- `kubectl exec`, `attach`, `cp` and `port-forward` do not work from a session.
