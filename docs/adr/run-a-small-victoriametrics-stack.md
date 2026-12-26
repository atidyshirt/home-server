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
- VictoriaMetrics has no login, so it has no `HTTPRoute`. A `NetworkPolicy` blocks traffic from
  other namespaces.
- No release or deployment can depend on this stack, because it is optional.

To open the dashboard, run this command, then go to <http://localhost:8428/vmui/#/dashboards>:

```bash
kubectl -n monitoring port-forward svc/victoria-metrics 8428
```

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
