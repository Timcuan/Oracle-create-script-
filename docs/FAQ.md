# Frequently asked questions

## Q1 — Can I really run this as a zero-cost box?

**A:** Yes, within Always-Free-tier limits:
- 2 OCPU, 12 GB RAM, 50 GB boot volume (per Oracle June 2026 changes)
- 10 TB outbound / month (verify with current Oracle docs after signup)
- 200 GB total boot-volume storage across all instances (max 4)

You'll be on PAYG tier with payment method on file, but as long as
you stay within those limits, charges are $0.

## Q2 — Why does edunavajas say "free forever" but rssnyder says
"50 TB total" — which is correct?

**A:** Both are likely correct but answer different questions:
- 50 TB = total monthly transfer (combined inbound + outbound)
- 10 TB = outbound only

Verify on https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier.htm
*after* your account is registered. The post-provision runbook will
have you monitor actual usage from inside the ARM.

## Q3 — Why do I need a credit card if it's free?

**A:** Oracle uses the CC for KYC (know your customer) verification.
They charge $0.93 at signup and $93 at PAYG upgrade, both refunded
instantly. This proves you have funds but doesn't actually charge you.

## Q4 — What if I move countries? Can I keep my Oracle account?

**A:** Oracle account is locked to the country you registered with.
You can't migrate it. If your IP geolocates to a different country
frequently, Oracle may flag it. Generally not a problem for ASEAN
travelers.

## Q5 — How long does the bot run before giving up?

**A:** Both `jitendhull` and `mosesman` retry **forever** by design —
they're "until success" tools. You stop them with `Ctrl+C`. If you
want a deadline, wrap them in `timeout 8h` or similar.

## Q6 — What's the actual time-to-success distribution?

Based on rssnyder comments + jitendhull README:

| Window | Probability |
|--------|-------------|
| <1h | ~20% (lucky region + low contention) |
| 1-12h | ~50% (typical capacity hit) |
| 12-48h | ~20% (off-peak / different region) |
| 48h+ | ~10% (rare, retry then bash another region) |

## Q7 — Can I have multiple ARM instances?

**A:** The Free Tier rule is **2 OCPU total** spread between max 2
ARM instances. So:
- Option A: 1 instance × 2 OCPU / 12 GB
- Option B: 2 instances × 1 OCPU / 6 GB each

The toolkit defaults to Option A but the config makes B trivial to
switch to.

## Q8 — What workloads should I run?

**Recommended (safe):**
- Secondary git server (gitea)
- Wireguard VPN
- Backup target (rsync from Hetzner)
- Lightweight bot (Telegram, Discord)
- Dev/staging environment

**Avoid:**
- Mining (instant ban — confirmed)
- High outbound (>50mbps throttle)
- Mission-critical prod (Oracle uptime flaky)
- Random Docker hub images (miner risk)

## Q9 — What if I want IPv6 only?

Some regions hand out IPv4 slowly. Use IPv6 directly:

```bash
# at Oracle ARM
ip -6 addr show
# find global scope address
ssh username@<ipv6>[<scope-id>]
```

Or terminate Tailscale first and stop using public IPv4 entirely.

## Q10 — Can I use this for production traffic?

**A:** Technically yes, but Oracle's free-tier SLA is not what you'd
want for production. Use it for dev/staging/secondary. Keep
mission-critical on Hetzner (or other paid provider).

## Q11 — Does this conflict with kiro-farm or other projects on
Hetzner?

**A:** No. `install.sh` writes only to `/opt/oracle-tools/` and adds
one symlink to `/usr/local/bin/oci`. Your 9router, freebuff2api,
PM2 services, hermes-gateway, and Tailscale are untouched. Orcale
ARM is a separate network endpoint, joined to your tailnet only
when you opt to.

## Q12 — How do I cleanly uninstall?

```bash
sudo mv /opt/oracle-tools /root/.archive/oracle-tools.frozen.$(date +%s)
sudo rm /usr/local/bin/oci
```

Nothing else was modified by `install.sh`.
