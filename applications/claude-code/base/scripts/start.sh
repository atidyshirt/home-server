#!/usr/bin/env bash
set -uo pipefail

READY="${HOME}/.remote-control-ready"
API=https://kubernetes.default.svc
SA=/var/run/secrets/kubernetes.io/serviceaccount
WORK="${HOME}/work"
server=""

stop() {
  trap - TERM
  if [[ -n "${server}" ]]; then
    kill -INT "${server}" 2>/dev/null
    wait "${server}"
  fi
  exit 0
}
trap stop TERM

install_kubectl() {
  local version arch dir
  version="$(curl -fsS -m 10 --cacert "${SA}/ca.crt" -H "Authorization: Bearer $(cat "${SA}/token")" "${API}/version" |
    node -p 'JSON.parse(require("fs").readFileSync(0)).gitVersion.split("+")[0]')" || return 1
  arch="$(dpkg --print-architecture)"
  dir="${HOME}/.local/bin"
  if [[ -x "${dir}/kubectl-${version}" ]]; then
    return 0
  fi
  mkdir -p "${dir}"
  curl -fsSL -o "${dir}/kubectl.tmp" "https://dl.k8s.io/release/${version}/bin/linux/${arch}/kubectl" || return 1
  echo "$(curl -fsSL "https://dl.k8s.io/release/${version}/bin/linux/${arch}/kubectl.sha256")  ${dir}/kubectl.tmp" | sha256sum -c - || return 1
  chmod +x "${dir}/kubectl.tmp"
  rm -f "${dir}"/kubectl-v*
  mv "${dir}/kubectl.tmp" "${dir}/kubectl-${version}"
  ln -sf "kubectl-${version}" "${dir}/kubectl"
}

mkdir -p "${WORK}"
until command -v claude >/dev/null || npm install -g @anthropic-ai/claude-code; do
  sleep 10
done
install_kubectl || echo "kubectl install failed" >&2
if [[ ! -d "${WORK}/home-server" ]]; then
  git clone -q https://github.com/atidyshirt/home-server.git "${WORK}/home-server" || echo "clone failed" >&2
fi

cd "${WORK}" || exit 1
while true; do
  if [[ -f "${READY}" ]] && claude auth status >/dev/null 2>&1; then
    # bash gives background jobs an ignored SIGINT and /dev/null as stdin.
    env --default-signal=INT claude remote-control --name homelab --spawn same-dir --capacity 2 </dev/tty &
    server=$!
    echo "${server}" >"${HOME}/.remote-control.pid"
    wait "${server}"
    server=""
    rm -f "${HOME}/.remote-control.pid"
  else
    echo "Waiting for claude-setup"
  fi
  sleep 15 &
  wait $!
done
