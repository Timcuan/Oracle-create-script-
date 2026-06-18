# Risk matrix

> Last updated 2026-06-18. Re-validate before each fresh signup.

## Charge-related risks

| Risk | Probability | Mitigation | Worst case |
|------|------------|------------|------------|
| CC charge NOT refunded | Very low | dispute via card issuer within 30 days | ~$94 orphan |
| Boot volume pricing shows cost | Confirmed | craeckor verified `i always see some costs but they never charge me` | $0 confirmed |
| Outbound traffic crosses paid tier | Medium | stay under 10 TB/mo + monitor | ~$0.0085/GB |
| PAYG flag persists after free use | Confirmed | never disable PAYG — leave it on | $0 if within limits |
| Multi-account detection | Low | 1 Oracle account per person | All accts terminated |

## Capacity risks

| Risk | Probability | Mitigation |
|------|------------|------------|
| Home region dead | High in 2026 | Auto-discovery or rotate |
| SG-2 / IAD capacity exhausted | Medium | Switch to ASH or SYD |
| Boot volume 200 GB not enough | Low | Microk8s-style split |
| AD-1 stuck, AD-2 OK | High | Script rotates automatically |
| Egress throttle | Confirmed intermittent | Tailscale routing for heavy traffic |

## Compliance / ToS

| Risk | Probability | Mitigation |
|------|------------|------------|
| Mining detected | Instant ban | No miner Docker images |
| Multi-account abuse | Instant ban | 1 account per person |
| Resource abuse (CPU/network) | Slow ban | Stay within 2 OCPU / 12 GB / 10 TB |
| Public-facing prod use | Allowed | But Oracle uptime flaky — don't rely on it |
| Selling/re-selling the box | Some risk | Read Oracle ToS — "personal use" preferred |

## Edge cases observed (rssnyder comments June 2026)

- `black1linkin` — instance provisioned but no public IPv4 → use IPv6 or Tailscale
- `teddyramu` — speed capped to 50 Mbps after 5 days → upgrade PAYG (already done by us)
- `marcosanson` — Milan home region stuck OOC → can't change home; pick wisely at signup
- `harshjdhv` — Indian card rejected → try them all, some work
- `jabuxas` — every transaction declined → check CC issuer whitelist

## Mitigation summary

For each realistic charge vector this toolkit ships with:

1. **PAYG-$0 default** — no scripts touch outside free limits
2. **Bot stops on success** — no infinite provisioning loops
3. **Tailscale recommended** — minimizes public-IP exposure
4. **Trusted image advice** — post-provision rejection of random Docker pulls
5. **Boot volume `<= 50 GB`** — conservative default
6. **Single-instance default** — never spawn N VMs by accident
