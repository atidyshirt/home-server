# Run a small VictoriaMetrics stack for monitoring

## Status

Accepted

## Context

`kube-prometheus-stack` ran Prometheus, Grafana, Alertmanager and an operator. It requested
592Mi and could use 1.3Gi, which was too much for an 8GB Pi that also runs the control plane.
It was disabled, so the cluster had no metric history.

## Decision

`applications/monitoring/base` runs three pods from plain manifests:

| Pod | Purpose | Request | Limit |
| --- | --- | --- | --- |
| VictoriaMetrics | Scrapes, stores 14 days, shows dashboards | 160Mi | 256Mi |
| kube-state-metrics | Pod restarts, readiness and limits | 32Mi | 96Mi |
| node-exporter | Pi memory, CPU, disk and temperature | 16Mi | 48Mi |

- The scrape interval is 60 seconds.
- Container CPU and memory come from the kubelet `/metrics/resource` endpoint. It is much
  smaller than the cAdvisor endpoint.
- VictoriaMetrics has no login, so it has no `HTTPRoute`. A Tailscale `Ingress` makes the dashboard
  available on the tailnet only. It exposes only the read paths, because other paths can write and
  delete data.
- A `NetworkPolicy` blocks traffic from other namespaces, except the Tailscale proxy.
- No release or deployment can depend on this stack, because it is optional.

The dashboard address is `https://metrics.<tailnet>.ts.net/vmui/#/dashboards`. Each device on the
tailnet can read the metrics without a login. The root address returns a 404 error.

## Alternatives Considered

- **A smaller `kube-prometheus-stack`**: rejected. Grafana alone reached its 256Mi limit, and the
  operator adds CRDs that nothing else needs.
- **Beszel**: rejected. It shows the host and containers, but not Kubernetes restarts or readiness.
- **`metrics-server` only**: rejected. It has no history, so it cannot explain a past restart.

## Consequences

- There are no alerts. They need a destination for the messages, which is a separate decision.
- There are no logs, no per-pod network or disk metrics, and no `ServiceMonitor` support. Add a
  target to `scrape.yaml` to scrape a new service.
- The laptop worker is not scraped.
