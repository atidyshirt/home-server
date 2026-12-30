#!/usr/bin/env bash
set -euo pipefail

EXPORT_PATH=/srv/nfs/homelab-workspace
EXPORT_OPTIONS="rw,sync,no_subtree_check,no_root_squash"

if ! dpkg-query -W -f='${Status}' nfs-kernel-server 2>/dev/null | grep -q "ok installed"; then
  sudo apt-get update
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y nfs-kernel-server
fi

sudo mkdir -p "${EXPORT_PATH}"

if sudo grep -qE "^${EXPORT_PATH}[[:space:]]" /etc/exports; then
  echo "${EXPORT_PATH} already in /etc/exports, left unchanged"
  exit 0
fi

echo "${EXPORT_PATH} 10.244.0.0/16(${EXPORT_OPTIONS}) ${NODE_LAN_IP}(${EXPORT_OPTIONS})" | sudo tee -a /etc/exports >/dev/null
sudo exportfs -ra
echo "${EXPORT_PATH} exported"
