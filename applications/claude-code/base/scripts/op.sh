#!/usr/bin/env bash
set -euo pipefail

TOKEN_FILE=/run/secrets/1password/credential

if [[ ! -s "${TOKEN_FILE}" ]]; then
  echo "No 1Password token. See docs/adr/give-claude-one-1password-vault.md." >&2
  exit 1
fi

args=("$@")
if [[ "${1:-}" == run ]]; then
  for i in "${!args[@]}"; do
    if [[ "${args[i]}" == -- ]]; then
      # op run passes its own token to the command and does not mask it.
      args=("${args[@]:0:i+1}" env -u OP_SERVICE_ACCOUNT_TOKEN "${args[@]:i+1}")
      break
    fi
  done
fi

OP_SERVICE_ACCOUNT_TOKEN="$(<"${TOKEN_FILE}")" exec /opt/1password/op "${args[@]}"
