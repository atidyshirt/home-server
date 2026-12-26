# Give Claude the homelab 1Password vault

## Status

Accepted. Extends [use-1password-operator-for-secrets.md](use-1password-operator-for-secrets.md).
Changes the access limits in [run-claude-code-on-the-pi.md](run-claude-code-on-the-pi.md).

## Context

Claude on the Pi needs credentials to do work. The `homelab` vault already holds the credentials of
the cluster and its projects.

## Decision

- A service account has `read_items` on the `homelab` vault and no other access. The token expires
  after 90 days.
- The token is the item `claude-1password-token` in the same vault. The operator copies it to the
  `claude-code` namespace.
- The pod mounts the token as a file. A wrapper gives the token to `op` only, so it is not in the
  environment of each command. `op run` does not mask its own token, so the wrapper also removes
  the token from the command that `op run` starts.
- `/etc/claude-code/CLAUDE.md` tells Claude to use `op run` and not to print secrets.

## Alternatives Considered

- **A separate `claude` vault**: rejected, the user wants one vault. It would keep the credentials
  of the cluster away from Claude.
- **`OnePasswordItem` for each secret**: rejected, each new secret needs a commit and a mount.
- **1Password plugin and MCP server for Claude Code**: rejected, they need the 1Password desktop
  app. The Pi and the cloud sessions do not have it.

## Consequences

- The read-only cluster role is no longer a security limit. `arc-github-token` can push to `main`,
  and ArgoCD applies `main` to the cluster.
- Each person who can start a session, and each command in a session, can read the full vault and
  the token. The instructions and the `op run` mask prevent accidents only.
- Each new item in the vault is available to Claude.
- Anthropic receives a secret if Claude prints it.
- The token operates from any network until it expires or is revoked. After a leak, revoke it and
  replace each credential in the vault.
- 1Password cannot change the vaults of a service account. To change the access, create a new
  service account.
