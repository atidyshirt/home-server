#!/usr/bin/env bash
set -euo pipefail

PI_SSH="${PI_SSH:-clusteradmin@home-server.local}"
DURATION="${DURATION:-8h}"
OUT="${OUT:-${HOME}/.kube/claude-homelab.yaml}"
# Without IdentitiesOnly=no, ssh can ignore keys from an agent such as 1Password's.
SSH_PI=(ssh -o IdentitiesOnly=no "${PI_SSH}")

SERVER_IP="$("${SSH_PI[@]}" "tailscale ip -4")"
CA_DATA="$("${SSH_PI[@]}" "sudo k0s kubectl get configmap kube-root-ca.crt -n default -o jsonpath='{.data.ca\.crt}'" | base64 | tr -d '\n')"
TOKEN="$("${SSH_PI[@]}" "sudo k0s kubectl create token claude -n default --duration=${DURATION}")"

if [[ -z "${SERVER_IP}" || -z "${CA_DATA}" || -z "${TOKEN}" ]]; then
  echo "The Pi returned an empty address, CA, or token" >&2
  exit 1
fi

umask 077
mkdir -p "$(dirname "${OUT}")"
TMP="$(mktemp "${OUT}.XXXXXX")"
trap 'rm -f "${TMP}"' EXIT
cat >"${TMP}" <<EOF
apiVersion: v1
kind: Config
current-context: claude-homelab
clusters:
  - name: homelab
    cluster:
      server: https://${SERVER_IP}:6443
      certificate-authority-data: ${CA_DATA}
users:
  - name: claude
    user:
      token: ${TOKEN}
contexts:
  - name: claude-homelab
    context:
      cluster: homelab
      user: claude
EOF
mv "${TMP}" "${OUT}"

echo "Wrote ${OUT}. The token expires after ${DURATION}."
