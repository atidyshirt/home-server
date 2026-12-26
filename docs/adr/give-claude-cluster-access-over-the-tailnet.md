# Give Claude cluster access over the tailnet

## Status

Proposed. Supersedes
[expose-api-server-to-claude-via-funnel.md](expose-api-server-to-claude-via-funnel.md).

## Context

Claude needs to read cluster state. The API server must not be public. Anthropic-hosted cloud
sessions reach the network only through an HTTPS proxy. That proxy does not support protocol
upgrades, raw TCP, or client certificates, so a session cannot join the tailnet.

The API server already listens on the Tailscale address of the Pi, with that address in its
certificate (see [advertise-api-server-via-tailscale.md](advertise-api-server-via-tailscale.md)).

## Decision

- Claude Code runs on a computer that is on the tailnet, through
  [Remote Control](https://code.claude.com/docs/en/remote-control). It opens no inbound ports.
- Claude connects directly to `https://<Pi Tailscale IP>:6443`. The cluster has no `Ingress` or
  Funnel for the API server.
- `scripts/claude-kubeconfig.sh` writes a kubeconfig with a token for the `claude`
  ServiceAccount. The token expires after 8 hours.
- RBAC is read-only: the built-in `view` role, plus a small set of cluster resources. Neither role
  can read Secrets. Changes go through git.

## Alternatives Considered

- **Join the tailnet from a cloud session**: rejected, the session proxy does not support it.
- **Self-hosted environment**: rejected, it needs a Team or Enterprise plan.
- **Funnel**: rejected, it makes the API server public, and only the token protects it.
- **Tailscale API server proxy**: rejected, the tailnet already reaches the API server.

## Consequences

- Anthropic-hosted cloud sessions have no cluster access.
- The computer must be on, and the Claude process must run.
- Run the script again after the token expires.
- To revoke all tokens immediately, delete the `claude` ServiceAccount. ArgoCD creates it again.
- RBAC limits only the token. Claude runs as the local user, so it can also use the SSH keys and
  admin kubeconfig of that user. Use a separate OS user for a hard limit.
