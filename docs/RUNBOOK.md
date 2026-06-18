# Oracle Free ARM — Master Timc Provisioning (June 2026)

## Status (audit-trail)
- [x] Tools pre-installed (OCI CLI venv-oci 3.87.0, jq, screen, curl, git, docker 29.5.3)
- [x] SSH ed25519 keypair (oracle-arm-ed25519) pre-generated, isolated at /opt/oracle-tools/keys/
- [x] jitendhull script PRIMARY at /opt/oracle-tools/scripts/jitendhull-oracle-arm.sh
- [x] mosesman Python FALLBACK at /opt/oracle-tools/scripts/mosesman-occ/ (cleaned of .git + __pycache__)
- [x] post-provision hardening script ready
- [x] config template at /opt/oracle-tools/config/oracle-a1-stack.ini
- [x] inject-config wrapper at /opt/oracle-tools/bin/inject-config.sh
- [x] OCI CLI symlinked to /usr/local/bin/oci (system-wide)
- [x] Full runbook below

## File tree
/opt/oracle-tools/
├── README-timc.md                         (this file)
├── bin/
│   └── inject-config.sh                   (sed-injects .ini -> jitendhull)
├── config/
│   └── oracle-a1-stack.ini                (3 fields to fill)
├── keys/
│   ├── oracle-arm-ed25519                 (PRIVATE - 600)
│   └── oracle-arm-ed25519.pub             (PUBLIC - paste to Oracle)
├── logs/
│   └── oracle_automation_v2.log           (jitendhull runtime logs)
├── scripts/
│   ├── jitendhull-oracle-arm.sh           (PRIMARY retry bot)
│   ├── mosesman-occ/                      (Python FALLBACK)
│   │   ├── bot.py
│   │   ├── setup_wizard.py
│   │   ├── docker-compose.yml             (Docker alt available)
│   │   ├── Dockerfile
│   │   └── requirements.txt
│   └── post-provision.sh                  (ssh-pipe harden new VM)
└── venv-oci/                              (OCI CLI Python venv, PEP 668 safe)

## Quick OCI CLI usage
  source /opt/oracle-tools/venv-oci/bin/activate
  oci --version               # 3.87.0
  oci iam region list         # smoke test (needs ~/.oci/config)

## Master Timc manual flow

### Step 1 — Register Oracle
- URL: https://signup.cloud.oracle.com/
- Region home (locked forever): ap-singapore-1 (best ID latency)
- FALLBACK if SG capacity issue: ap-sydney-2
- FALLBACK 2: us-ashburn-1 (most capacity, 150-200ms SEA)
- Real name + matching credit card ($0.93 hold + instant refund)
- Verify email

### Step 2 — Upgrade to Pay as you go (MANDATORY for ARM)
- Top-right user icon -> Upgrade to Pay as you go
- Individual, skip tax details, confirm
- $93 hold + instant refund (jgn panik)
- WAIT email Upgrade Completed - typical 1-3 days, max 7
- > 7 hari -> contact Oracle support
- ARM blocked free-trial as of June 2026 - non-negotiable

### Step 3 — OCI API key (Hetzner)
Pre-conditions added by audit:
  mkdir -p ~/.oci            # ensure dir exists
  oci setup config           # interactive
    User OCID      : (paste OCI Console -> Profile -> User Settings)
    Tenancy OCID   : (paste Profile -> Tenancy)
    Region         : ap-singapore-1   <- MATCH home region
    API key prefix : anything (e.g. timc-oracle)
Script auto-creates ~/.oci/config, ~/.oci/oci_api_key_public.pem.

Then browser:
1. Profile -> User Settings -> API Keys -> Add API Key
2. Choose Paste Public Key
3. cat ~/.oci/oci_api_key_public.pem -> paste contents
4. Click Add

Verify:
  oci iam region list           # JSON list of regions
  oci iam availability-domain list --compartment-id <tenancy OCID>

### Step 4 — Save as Stack GUI trick
- Compute -> Instances -> Create instance
- Name: oracle-arm-1
- Image: Ubuntu 22.04 LTS (ARM) or 24.04 LTS
- Shape: Edit -> Ampere -> VM.Standard.A1.Flex
- OCPUs: 2     <- June 2026 limit
- Memory: 12    <- June 2026 limit
- Boot volume: 50 GB
- Networking: existing VCN, public IP Yes
- SSH keys: paste /opt/oracle-tools/keys/oracle-arm-ed25519.pub

CRITICAL — JANGAN click Create
Click Save as Stack (bottom of page)
Name: oracle-arm-stack-1
Save -> COPY STACK OCID (format: ocid1.ormstack.oc1..xxxxx)

### Step 5 — Telegram bot
- @BotFather -> /newbot -> catat token (format: 123456:ABCDEF...)
- @getmyid_bot -> /start -> catat chat_id (PINTER, jangan ada + / spasi)

Test notif:
  curl -X POST "https://api.telegram.org/bot<TOKEN>/sendMessage" \
    -d chat_id="<ID>" \
    -d text="Oracle prep test"

### Step 6 — Fill config (.ini)
  nano /opt/oracle-tools/config/oracle-a1-stack.ini
  Ganti 3 placeholder:
    STACK_ID   = ocid1.ormstack.oc1..<paste>
    BOT_TOKEN=..<paste>    (jangan ada kutip)
    CHAT_ID    = <paste>

Note: REGION auto-detected dari ~/.oci/config (line 231 get_configured_region)
      placeholder di script line 12 hanya FALLBACK kalau /root/.oci/config broken

### Step 7 — Inject config ke script + run
  /opt/oracle-tools/bin/inject-config.sh
  # auto sed-injects config.ini -> jitendhull script
  # verify: grep -E "STACK_ID=" /opt/oracle-tools/scripts/jitendhull-oracle-arm.sh

Run:
  cd /opt/oracle-tools/scripts
  screen -S oracle
  ./jitendhull-oracle-arm.sh

Detach: Ctrl+A, D
Monitor:
  tail -f /opt/oracle-tools/logs/oracle_automation_v2.log
  Telegram ping real-time
  screen -r oracle                    # re-attach

### Step 8 — ARM capacity hit
Telegram ping kasih public IP + job_id.
Verify di Hetzner:
  oci compute instance list --compartment-id <tenancy OCID> \
    --query 'data[?\"shape\"==`VM.Standard.A1.Flex`].{name:\"display-name\",ip:\"public-ip\"}'

SSH:
  ssh -i /opt/oracle-tools/keys/oracle-arm-ed25519 ubuntu@<IP>

Pipe hardening:
  cat /opt/oracle-tools/scripts/post-provision.sh | \
    ssh -i /opt/oracle-tools/keys/oracle-arm-ed25519 ubuntu@<IP> bash

### Step 9 — Tailscale integration
At Oracle ARM:
  curl -fsSL https://tailscale.com/install.sh | sh
  sudo tailscale up --ssh
  sudo tailscale status       # catat 100.x IP

At Hetzner:
  sudo tailscale status       # Oracle ARM muncul
  ssh 100.x.x.x               # direct via tailnet


### Step 8b — Capacity audit (June 2026 cut)
- Always Free quota is **hours-budgeted**:
  - 1,500 OCPU-hours / month  (equivalent to 2 OCPU 24/7 = 1,440 hours ✓)
  - 9,000 GB-hours / month    (equivalent to 12 GB 24/7 = 8,640 hours ✓)
- Monitor monthly: Console → Governance → Limits, Quotas and Usage
- 4 OCPU / 24 GB 24/7 exceeds the envelope → **bill or shutdown**
- Burst alt: spin 4/24 for hours/days, pay hourly, terminate promptly
  See toolkit `docs/FALLBACKS.md` F7 for cost formula + provisioning recipe.

## Fallback chain
If jitendhull got rate-limit hard:
  cd /opt/oracle-tools/scripts/mosesman-occ
  python3 setup_wizard.py          # CLI wizard
  python3 bot.py                   # foreground
  # atau Docker:
  docker compose up -d --build
  docker logs -f oci-occ-fix

If both tools fail:
  Manual rollback via OCI CLI:
    oci compute instance launch \
      --compartment-id <OCID> \
      --availability-domain <AD-1/2/3> \  # rotate
      --shape VM.Standard.A1.Flex \
      --shape-config '{"ocpus":2,"memoryInGBs":12}' \
      --image-id <UBUNTU_ARM_OCID> \
      --subnet-id <SUBNET_OCID> \
      --assign-public-ip true \
      --metadata "{\"ssh_authorized_keys\":\"$(cat /opt/oracle-tools/keys/oracle-arm-ed25519.pub)\"}"
  Repeat per AD until success.

## Risk notes (June 2026)
- PAYG required (free trial ARM = blocked, June 2026 hard rule)
- ARM limit cut: 2 OCPU/12 GB (was 4/24)
- Capacity crunch: FRA / AMS / MIL frequent out of capacity
- 50mbps throttle observed intermittent
- Docker miner risk = permanent ban (verify ALL images)
- 1 account / person strict
- Home region PERMANENT after registration
- 1000 req/hour rate limit on Resource Manager (effectively fine with backoff)
- Boot volume shows price but $0 within free limits (verified craeckor comment)

## Audit trail (June 18, 2026)
1. edunavajas 2024 tutorial stale on ARM limit (says 4/24)
2. rssnyder gist comments June 2026 authoritative (2/12 GB confirm)
3. mosesman tool AI-maintained flagged in own README
4. jitendhull tool MIT license, mature retry algo (BASE_WAIT=50, OCI_BASE_DELAY=12)
5. jina MCP fetched all 4 sources successfully
6. prep complete on Hetzner: 732 MB disk, no production services touched
7. oci config NOT created yet (Master Timc manual step 3)
8. STACK_ID / BOT_TOKEN / CHAT_ID placeholders in 2 places: .ini + jitendhull script
9. inject-config.sh bridges .ini -> script for single-source-of-truth
10. mosesman .git 428 KB + __pycache__ 56 KB cleaned (saves 484 KB)
