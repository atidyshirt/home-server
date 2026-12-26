# 1Password

- `op` can read one vault, `homelab`. It cannot change items.
- These secrets can change the cluster and push to GitHub. Use one only when the user asks for a task that needs it.
- Never print a secret. Session output leaves this machine.
- Use `op run` to give a secret to a command: `API_KEY=op://homelab/<item>/<field> op run -- <command>`.
- To find an item, use `op item list --vault homelab`.
- Do not use `op read`, `op item get --reveal`, `op run --no-masking`, or read `/run/secrets/1password`.
- Do not write a secret to a file, a commit, or a command argument.
