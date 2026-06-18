# Frequently asked questions

## Q1 — Can I really run this as a zero-cost box?

**A:** Yes, within Always Free tier limits:
- 2 OCPU, 12 GB RAM, 50 GB boot volume (June 2026 limits)
- **Hours-envelope:** 1,500 OCPU-hours + 9,000 GB-hours per month
- 10 TB outbound / month (verify Oracle docs)
- 200 GB total boot-volume storage across all instances (max 4)

You'll be on PAYG tier with payment method on file, but as long as
you stay within those limits, charges are $0.

## Q2 — Hours-based vs total-capacity — which is correct?

**A:** **Hours-based** (Oracle docs authoritative, updated 2026-06-12):

```
Old framing (edunavajas, pre-cut):  "4 OCPU / 24 GB total"
New framing (Oracle docs current):  "1,500 OCPU-hours + 9,000 GB-hours per month,
                                     equivalent to 2 OCPU / 12 GB if run 24/7"
```

Math sanity:
```
2 OCPU × 24 hours × 30 days = 1,440 OCPU-hours (under 1,500 cap ✓)
4 OCPU × 24 hours × 30 days = 2,880 OCPU-hours (over 1,500 cap ✗)
```

The "2 OCPU / 12 GB" is the **maximum continuous** size — you could
also run 1 OCPU / 12 GB for 60 days and not exceed the monthly cap
(because 1 × 24 × 60 = 1,440 hours). The ceiling is the **rate**,
not the singular allocation.

## Q3 — Can I upgrade my 2/12 instance to 4/24?

**A:** **NO.** Post June 15, 2026:
- 4/24 Always Free = nonexistent (was cut by Oracle)
- 2/12 = hard cap per tenancy per region
- Going higher triggers bill on PAYG tier ($10-15+/month)
- Going higher on Free-only = instance shut down by Oracle

What you CAN do:
1. **Stay at 2/12 24/7** = $0/month free (recommended for steady workloads)
2. **Burst pattern** = spin 4/24 (or 12/64) for short time, pay hourly
   See `docs/FALLBACKS.md` F7 for full burst-scaling recipe.
3. **Downscale from 4/24** if pre-cut provisioning left you with old shape
   Console → Instance → Actions → More Actions → Edit → reduce slider
   Save → restart (verified by CuriosGeekMan Reddit comment)

Workaround for >2/12 sustained:
- Use Hetzner CAX31 (16 GB ARM) €17/month — predictable paid cost
- Use Oracle burst hourly for one-shot heavy jobs
- Combine: Hetzner steady + Oracle burst

## Q4 — Will Oracle notify me when they change free tier limits again?

**A:** **Unreliable.** Reddit users reported no advance email notice for
the June 15, 2026 cut. Recommended mitigations:
- Subscribe to r/oraclecloud + r/selfhosted
- Check Oracle docs page quarterly
- Set up budget alerts in OCI Console
- Monitor `/opt/oracle-tools/scripts/jitendhull-oracle-arm.sh`'s output
  (success messages include shape details — drift = red flag)
- Read Oracle's official Cloud Adoption Framework for previews

## Q5 — How long does the bot run before giving up?

**A:** Both `jitendhull` and `mosesman` retry **forever** by design —
they're "until success" tools. You stop them with `Ctrl+C`. If you
want a deadline, wrap them in `timeout 8h bash script.sh`.

## Q6 — What's the actual time-to-success distribution for capacity hit?

Based on rssnyder comments + jitendhull README:

| Window | Probability |
|--------|-------------|
| <1h | ~20% (lucky region + low contention) |
| 1-12h | ~50% (typical capacity hit) |
| 12-48h | ~20% (off-peak / different region) |
| 48h+ | ~10% (rare, retry another region) |

## Q7 — Can I have multiple ARM instances?

**A:** Free Tier rule is **2 OCPU total spread between max 2 ARM
instances**. So:
- Option A: 1 instance × 2 OCPU / 12 GB (toolkit default)
- Option B: 2 instances × 1 OCPU / 6 GB each

Toolkit defaults to Option A but the config makes B trivial to switch to.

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
ip -6 addr show            # find global scope address
ssh username@<ipv6>[<scope-id>]
```

Or terminate Tailscale first and stop using public IPv4 entirely.

## Q10 — Can I use this for production traffic?

**A:** Technically yes, but Oracle's free-tier SLA is not what you'd
want for production. Use it for dev/staging/secondary. Keep
mission-critical on Hetzner (or other paid provider).

## Q11 — Does this conflict with kiro-farm or other projects on Hetzner?

**A:** No. `install.sh` writes only to `/opt/oracle-tools/` and adds
one symlink to `/usr/local/bin/oci`. Your 9router, freebuff2api,
PM2 services, hermes-gateway, and Tailscale are untouched. Oracle ARM
is a separate network endpoint, joined to your tailnet only when
you opt to.

## Q12 — How do I cleanly uninstall?

```bash
sudo mv /opt/oracle-tools /root/.archive/oracle-tools.frozen.$(date +%s)
sudo rm /usr/local/bin/oci
```

Nothing else was modified by `install.sh`.

## Q13 — Outbound 10 TB/mo or 50 TB total — which?

**A:** Oracle docs (authoritative) state 10 TB outbound per month.
`rssnyder/51e3cfedd730e7dd5f4a816143b25dbd` comments mentioned 50 TB
total — likely **total transfer** (in + out), not free outbound alone.

Verify yourself post-signup:
```
oci limits resource-availability get \
  --service compute --limit compute.outbound.transfer.monthly
```

The outbound threshold is verified against the Oracle docs homepage
table — 10 TB/month outbound is correct.

## Q14 — Does the 2/12 limit reset monthly with my billing cycle?

**A:** Yes. Both `1500 OCPU-hours` and `9000 GB-hours` reset on the
**first calendar day of each month** in your OCI account's timezone
(UTC by default for new accounts).

If you hit the hours cap mid-month:
1. Stop non-essential workloads
2. Downsize instance shape (Edit) to lower CPU/RAM
3. Wait for monthly reset
4. Track usage: `oci limits resource-availability get --service compute`
