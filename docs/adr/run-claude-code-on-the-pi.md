# Run Claude Code on the Pi

## Status

Accepted. Extends
[give-claude-cluster-access-over-the-tailnet.md](give-claude-cluster-access-over-the-tailnet.md).

## Context

Claude needs cluster access from a machine that is always on. A laptop is not always on. A custom
page that starts sessions was the first idea, but
[Remote Control server mode](https://code.claude.com/docs/en/remote-control) already does this.

## Decision

- One pod runs `claude remote-control`. Sessions start from claude.ai/code or the Claude app. The
  pod opens outbound connections only, so it has no `Service` or `Ingress`.
- The user signs in one time with `claude-setup`. Remote Control does not accept API keys or
  `claude setup-token` tokens, so 1Password cannot supply this credential.
- The home directory is a `hostPath` on the Pi (`/var/lib/claude-code`). It keeps the login, the
  installed tools, and the work files when the pod, the app, or the cluster is replaced.
- The pod uses its ServiceAccount: the `view` role and `claude-cluster-read`. It cannot read
  Secrets or change the cluster. The `homelab` vault can bypass this limit, see
  [give-claude-the-homelab-vault.md](give-claude-the-homelab-vault.md).
- A `NetworkPolicy` permits DNS, the API server, and ports 80 and 443 on public addresses. It
  blocks the LAN, the tailnet, and other pods.
- The memory limit is 1 GiB, and the server accepts two sessions.
- The app uses the `claude-access` toggle, because it needs the `claude-cluster-read` role.

## Alternatives Considered

- **Custom launcher page**: rejected, it duplicates Remote Control and must be secured.
- **Remote Control on a laptop**: rejected as the default, the laptop is not always on.
- **`workspace-nfs` volume**: rejected, Claude Code
  [does not recommend network storage](https://code.claude.com/docs/en/setup#install-on-network-storage)
  for its program file.
- **GitHub credential in the pod**: rejected for now. A push to `main` changes the cluster through
  ArgoCD, so it would bypass the read-only role.

## Consequences

- The Claude account controls access, not the tailnet. Turn on **Require trusted devices**.
- Anthropic receives the data that Claude reads, such as logs and ConfigMaps.
- Each session can read the login file in the home directory.
- Claude Code recommends 4 GB of memory. A large task can reach the limit and restart the pod.
- When the login expires, run `claude-setup` again.
- Claude can edit files in the pod, but it cannot push them.
- To stop all sessions, set `replicas: 0` in git. To remove the login, also delete
  `/var/lib/claude-code` on the Pi.
