# 1Password

- `op` can read one vault, `claude`. It cannot change items.
- Never print a secret. Session output leaves this machine.
- Use `op run` to give a secret to a command: `API_KEY=op://claude/<item>/<field> op run -- <command>`.
- To find an item, use `op item list --vault claude`.
- Do not use `op read`, `op item get --reveal`, `op run --no-masking`, or read `/run/secrets/1password`.
- Do not write a secret to a file, a commit, or a command argument.
