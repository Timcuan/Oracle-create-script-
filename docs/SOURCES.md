# Sources

This toolkit combines insights from four primary sources. Each cited with
date, trust signal, and what we use from it.

## 1. edunavajas.com — Onboarding blog (Spanish)

| Field | Value |
|-------|-------|
| URL | https://edunavajas.com/en/blog/servidor-gratis-oracle |
| Type | Tutorial blog post |
| Date | 2024-era (out of date on ARM limit) |
| Trust | Medium for onboarding flow, low for current numbers |
| What we use | The 6-step registration flow as user-facing narrative |

Divergences from current state:
- Says ARM = `4 OCPU / 24 GB`. **Wrong** for June 2026.
- Says bandwidth = `10 TB/mo`. Possibly correct but unverified against
  docs.oracle.com. Trust current docs.

## 2. rssnyder/oracle-cloud-free-tier-guide — Community gist

| Field | Value |
|-------|-------|
| URL | https://gist.github.com/rssnyder/51e3cfedd730e7dd5f4a816143b25dbd |
| Type | Markdown gist + comments |
| Date | Active comments through **June 16, 2026** |
| Trust | **High** — author actively maintains + acknowledges June 2026 cut |
| Stars/forks | 257 stars, 33 forks |

What we use:
- Authoritative ARM limit (2 OCPU / 12 GB, cut June 15)
- Region capacity reality (FRA/AMS/MIL/SG-2 dead)
- 50 TB total bandwidth claim (vs edunavajas 10 TB/mo — flag as
  ambiguous; verify docs.oracle.com after signup)
- Docker miner risk verified (hashnoxt 90-day ban)
- PAYG wait can take up to 7 days (WkdPaul)
- IPv6 / no-public-IP edge cases (black1linkin)

## 3. mosesman831/OCI-OcC-Fix — Python retry tool

| Field | Value |
|-------|-------|
| URL | https://github.com/mosesman831/OCI-OcC-Fix |
| Type | Python tool, multi-Availability-Domain rotation |
| License | GNU GPL v3 |
| Date | Actively maintained |
| Trust | Medium — AI-maintenance flagged in own README |
| What we use | Fallback path only, via Docker invocation |

Why Docker: invoking via Docker keeps the GPL-licensed source outside
our repository. Treating it as aggregation (not a derivative work)
preserves MIT licensing on our wrapper code. See
[`LICENSE-GPL-mosesman-ref`](../LICENSE-GPL-mosesman-ref).

## 4. jitendhull/oracle-vps-script — Bash retry tool

| Field | Value |
|-------|-------|
| URL | https://github.com/jitendhull/oracle-vps-script |
| Type | Bash + OCI CLI + Resource Manager (Terraform-backed) |
| License | MIT — vendored into `vendor/jitendhull/` |
| Date | Active |
| Trust | Medium-High |

What we use as PRIMARY:
- The full `oracle_a1_automation-v2.sh` script
- "Save as Stack" GUI trick — Oracle auto-generates Terraform stack
- Adaptive backoff (1s → 600s) with jitter
- Anti-crash retry flow for transient PLAN/APPLY errors
- Graceful Ctrl+C exit without false crash alerts
- 429 protection with base delay 12s, max 180s
- Telegram integration via BotFather tokens

MIT license means we vendor it directly, no Docker dance required.

## Cross-check matrix

| Claim | edunavajas | rssnyder | mosesman | jitendhull | Our position |
|-------|------------|----------|----------|------------|--------------|
| ARM shape | A1.Flex | A1.Flex | A1.Flex | A1.Flex | A1.Flex (alignment) |
| ARM limit | 4/24 GB | **2/12 GB** (Jun cut) | (configurable) | (configurable) | **2/12** |
| PAYG required | Recommended | **Mandatory** | (assumed) | Recommended | **Mandatory** |
| Region choice | EU/US/AS mix | Avoid FRA/AMS/MIL | any | any | SG / Sydney / Ashburn |
| CC fee | $1 + $0.93 hold | $93 hold | n/a | $93 hold | $0.93 + $93, instant refund |
| Docker miner ban | n/a | Confirmed | n/a | n/a | Confirmed warning in runbook |
| Auto-retry | Manual | n/a | Python | Bash + RM | **Both as fallbacks** |
