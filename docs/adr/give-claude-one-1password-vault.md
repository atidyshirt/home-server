# Give Claude one 1Password vault

## Status

Accepted. Extends [run-claude-code-on-the-pi.md](run-claude-code-on-the-pi.md) and
[use-1password-operator-for-secrets.md](use-1password-operator-for-secrets.md).

## Context

Claude needs some credentials to do work. The `homelab` vault holds the credentials of the cluster,
such as the GitHub and Tailscale tokens. With that vault, Claude could change the cluster, so it
would bypass the read-only role.

## Decision

- A new vault, `claude`, holds only the credentials that Claude can use.
- A service account has `read_items` on that vault and no other access. The token expires after
  90 days.
- The token is the item `claude-1password-token` in the `homelab` vault. The operator copies it to
  the `claude-code` namespace.
- The pod mounts the token as a file. A wrapper gives the token to `op` only, so it is not in the
  environment of each command. `op run` does not mask its own token, so the wrapper also removes
  the token from the command that `op run` starts.
- `/etc/claude-code/CLAUDE.md` tells Claude to use `op run` and not to print secrets.

## Alternatives Considered

- **Access to the `homelab` vault**: rejected, it gives Claude the credentials of the cluster.
- **`OnePasswordItem` for each secret**: rejected, each new secret needs a commit and a mount.
- **1Password plugin and MCP server for Claude Code**: rejected, they need the 1Password desktop
  app. The Pi and the cloud sessions do not have it.

## Consequences

- Each person who can start a session, and each command in a session, can read the full `claude`
  vault and its token. The instructions and the `op run` mask prevent accidents only.
- Anthropic receives a secret if Claude prints it.
- The token operates from any network until it expires or is revoked.
- Do not put a credential in the vault if it can read `homelab`, push to `main`, or change the
  cluster.
- 1Password cannot change the vaults of a service account. To change the access, create a new
  service account.
