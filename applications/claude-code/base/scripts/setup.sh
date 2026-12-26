#!/usr/bin/env bash
set -euo pipefail

READY="${HOME}/.remote-control-ready"
PID_FILE="${HOME}/.remote-control.pid"

until command -v claude >/dev/null; do
  echo "Claude Code is not installed yet. Waiting..."
  sleep 5
done

claude auth login

if [[ ! -f "${READY}" ]]; then
  echo
  echo "Answer y to each question. When a claude.ai link appears, press Ctrl+C."
  echo
  cd "${HOME}/work"
  trap : INT
  claude remote-control --name homelab --spawn same-dir --capacity 2 || true
  trap - INT
  read -r -p "Did the claude.ai link appear? [y/N] " answer
  if [[ "${answer}" != [yY]* ]]; then
    echo "Run claude-setup again."
    exit 1
  fi
  touch "${READY}"
elif [[ -f "${PID_FILE}" ]]; then
  kill -INT "$(cat "${PID_FILE}")" 2>/dev/null || true
fi

echo "Done. The session appears at https://claude.ai/code in about 15 seconds."
