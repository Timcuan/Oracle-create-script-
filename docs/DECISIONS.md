# Architectural decisions

> Why we made certain choices during the June 2026 audit.

## D1 — Toolkit includes wrapper, NOT vendored mosesman source

**Decision:** `install.sh` clones `mosesman831/OCI-OcC-Fix` via Docker
only when `docker` is available; otherwise relies on the user to clone
the repo themselves.

**Why:** mosesman831 is GPL-3.0. Vendoring its source into a
predominantly-MIT repo would either:
- force our wrapper to be GPL-3.0 (loss of permissive license), or
- require us to keep mosesman in a separate process boundary.

Docker invocation = aggregation, not derivative work. Our toolkit
remains MIT. See [`LICENSE-GPL-mosesman-ref`](../LICENSE-GPL-mosesman-ref).

## D2 — PRIMARY = jitendhull (Bash over Python)

**Decision:** Pick jitendhull as the primary retry path. mosesman
becomes fallback.

**Why:**
- "Save as Stack" GUI trick removes need to write Terraform by hand
- `screen` workflow simpler than `tmux` + `docker compose` for most users
- OCI CLI is the official Oracle SDK = lower chance of API drift
- One script file = easier to read, audit, and modify
- Educational disclaimer + cross-platform support

mosesman strengths still matter:
- Pure Python — easier Python-shop users
- `setup_wizard.py --gui` for less CLI-comfortable users
- Explicit `configuration.ini` instead of inline script vars
- We've wrapped it behind `inject-config.sh` for both tools

## D3 — Single config file design

**Decision:** One `oracle-a1-stack.ini` with `[OCI]` and `[Telegram]`
sections. `bin/inject-config.sh` parses it with `configparser` and
patches `jitendhull`'s inline placeholders.

**Why:** avoid double-editing. Master Timc edits one file, the
wrapper syncs it to whichever bot they choose to run.

configparser + python regex injection = no shell escaping bugs that
`sed` would cause around complex OCID strings.

## D4 — Region default = Singapore

**Decision:** `ap-singapore-1` as the only "happy path" home region.

**Why:** Best latency for Southeast Asia users + reasonable capacity
in rssnyder 2026 reports. Backup regions documented but require
Master Timc to change region value in `~/.oci/config` after signup.

**Why not multi-region from start?** Home region is **permanent** in
Oracle — picking wrong region locks you in. Better policy = pick best
at signup, document fallbacks.

## D5 — edunavajas DISCOUNTED on hard numbers

**Decision:** Follow rssnyder over edunavajas on ARM limit (2/12 vs
4/24) and on the "PAYG mandatory" rule.

**Why:** rssnyder has live June 2026 comments with author
acknowledgement of the cut + Reddit PSA reference. edunavajas is
2024-era. Trust the signal with the fresher timestamps.

We still cite edunavajas for narrative flow because its step-by-step
guide is approachable; we just don't propagate stale numbers from it.

## D6 — Tool runtime = BOTH from a control plane

**Decision:** The control plane (Hetzner in our case) runs the bot,
not the eventual ARM instance.

**Why:**
- Hetzner has existing Tailscale, 9router, and your other tools
- No OCI dependencies to install on the new ARM itself
- Single source of truth for logs at `/opt/oracle-tools/logs/`
- Bot can be re-run across multiple region attempts without
  rebuilding from scratch on each fresh ARM

Tradeoff documented in `docs/FALLBACKS.md` for one-shot Docker-on-ARM
scenarios.

## D7 — Tool install on existing host vs E2 micro bootstrap

**Decision:** Skip the E2 Micro step that some tutorials advocate.

**Why:**
- jitendhull README "uses existing E2 Micro" is a *design preference*
  not a *requirement* — script works anywhere with OCI CLI installed
- Saves 5-15 min + reduces surface area (one fewer VM to forget)
- Hetzner already has Tailscale/Screen/JQ installed
- We only need OAuth-style credentials to OCI API, which the host
  already has after `oci setup config`

**Tradeoff:** if Hetzner somehow disappears during the retry loop,
the bot dies. Low risk on a paid Hetzner CX plan.
