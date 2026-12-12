# Run Blocky as an optional, opt-in DNS resolver

## Status

Accepted

## Context

The Pi is single-node and has no MetalLB/secondary IP - every `hostNetwork` addon binds
directly to the Pi's one LAN IP. `coredns-lan` already owns port 53 there (see
[run-in-cluster-coredns-for-lan-dns.md](run-in-cluster-coredns-for-lan-dns.md)), serving
`*.homelab.arpa` via the router's existing conditional-forward rule.

Ad-blocking DNS (Blocky) needs to sit in front of general internet DNS queries, not just
`homelab.arpa`, which means it needs the same port-53 position `coredns-lan` currently
holds - the two can't coexist as separate `hostNetwork` listeners on the same IP.

## Decision

Blocky (`applications/blocky/base`, `addons/addon-blocky-appset.yaml`) becomes the
`hostNetwork: true` listener on port 53. `coredns-lan` drops `hostNetwork` in favor of a
`ClusterIP` `Service` (`applications/coredns-lan/base/service.yaml`) - exactly the
"different exposure mechanism" its own ADR's Consequences section anticipated revisiting,
triggered here by Blocky's arrival rather than multi-node growth.

Blocky's `conditional.mapping` forwards `homelab.arpa` to
`coredns-lan.coredns-lan.svc.cluster.local:53` internally, so the router's existing
conditional-forward rule (same Pi IP, port 53) keeps resolving `homelab.arpa` exactly as
before, now via Blocky instead of `coredns-lan` directly - no router/DHCP change.

This is deliberately **not** the network's primary/DHCP-wide DNS server. Ad-blocking is
opt-in per device: pointing a device's own DNS setting at the Pi's existing LAN IP gets
ad-blocking plus `homelab.arpa` resolution plus everything else forwarded upstream (DoH to
Cloudflare/Quad9). Devices that don't opt in are entirely unaffected - their DNS path
(router/ISP) never touches Blocky.

## Alternatives Considered

- **Make Blocky the network's primary DNS via router DHCP**: rejected (for now) - turns the
  single Pi into a hard dependency for every device's internet access, for a benefit
  (ad-blocking) that's acceptable to roll out opt-in first. Revisit once Blocky's been
  running reliably as the opt-in path.
- **Run Blocky on a non-standard port, leave `coredns-lan` on port 53**: rejected - most
  consumer devices' "set a custom DNS server" UI only accepts an IP, always implying port
  53; a non-standard port isn't usable by the audience this is meant to serve.

## Consequences

- `coredns-lan` and Blocky's manifest changes must land together - a window with neither
  bound to port 53 on the Pi is a real (if short) DNS outage for the LAN.
- Devices not manually pointed at the Pi get no ad-blocking and are completely unaffected by
  this change.
- Future improvement: point router DHCP at Blocky network-wide, once it's proven reliable as
  the opt-in path - a deliberate follow-up, not part of this change.
