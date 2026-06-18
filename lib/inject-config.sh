#!/usr/bin/env bash
# ============================================================
# Inject .ini values into jitendhull script
# Master Timc: edit /opt/oracle-tools/config/oracle-a1-stack.ini
# then run this script before launching jitendhull.
# ============================================================
set -euo pipefail

ROOT=/opt/oracle-tools
CONFIG="$ROOT/config/oracle-a1-stack.ini"
SCRIPT="$ROOT/scripts/jitendhull-oracle-arm.sh"

if [[ ! -f "$CONFIG" ]]; then
  echo "ERROR: $CONFIG not found"
  exit 1
fi

echo "=== Loading config from $CONFIG ==="

# Parse .ini safely (no bash injection via ini keys)
load_ini_value() {
  # $1 = section, $2 = key
  python3 - "$CONFIG" "$1" "$2" <<'PYEOF'
import sys, configparser
c = configparser.ConfigParser()
c.read(sys.argv[1])
try:
    print(c[sys.argv[2]][sys.argv[3]])
except KeyError:
    print("")
PYEOF
}

STACK_ID_VAL=$(load_ini_value OCI STACK_ID)
TELE_TOKEN_VAL=$(load_ini_value Telegram BOT_TOKEN)
CHAT_ID_VAL=$(load_ini_value Telegram CHAT_ID)
REGION_VAL=$(load_ini_value OCI home_region)

# Validate non-empty + non-placeholder
fail=0
if [[ -z "$STACK_ID_VAL" || "$STACK_ID_VAL" == *REPLACE*  ]]; then
  echo "ERR: STACK_ID not filled in $CONFIG"
  fail=1
fi
if [[ -z "$CHAT_ID_VAL" || "$CHAT_ID_VAL" == "REPLACE_FROM_GETMYID_BOT" ]]; then
  echo "ERR: CHAT_ID not filled in $CONFIG"
  fail=1
fi
if [[ -z "$TELE_TOKEN_VAL" || "$TELE_TOKEN_VAL" == "..." ]]; then
  echo "ERR: BOT_TOKEN not filled in $CONFIG"
  fail=1
fi

if [[ $fail -eq 1 ]]; then
  echo ""
  echo "Fix config first:"
  echo "  nano $CONFIG"
  exit 2
fi

# Backup jitendhull
BKP="${SCRIPT}.bak.$(date +%Y%m%d-%H%M%S)"
cp "$SCRIPT" "$BKP"
echo "backup: $BKP"

# Inject via python (avoid sed bash-escaping)
python3 - "$SCRIPT" "$STACK_ID_VAL" "$TELE_TOKEN_VAL" "$CHAT_ID_VAL" "$REGION_VAL" <<'PYEOF'
import sys, re
script = sys.argv[1]
stack_id, bot_token, chat_id, region = sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]

with open(script, "r") as f:
    src = f.read()

def safe_replace(text, needle, value, label):
    pattern = re.escape(needle)
    new_text, n = re.subn(pattern, value, text, count=1)
    if n == 0:
        print(f"  warn: {label} replace pattern not found ({needle!r})")
    else:
        print(f"  ok:   {label} injected")
    return new_text

src = safe_replace(src, "STACK_ID=\"your-stack-ocid-here\"",
                   f'STACK_ID="{stack_id}"', "STACK_ID")
src = safe_replace(src, "TELEGRAM_BOT_TOKEN=\"your-bot-token-here\"",
                   f'TELEGRAM_BOT_TOKEN="{bot_token}"', "BOT_TOKEN")
src = safe_replace(src, "TELEGRAM_CHAT_ID=\"your-chat-id-here\"",
                   f'TELEGRAM_CHAT_ID="{chat_id}"', "CHAT_ID")

if region:
    src = safe_replace(src, "REGION=\"Your_Region_Name\"",
                       f'REGION="{region}"', "REGION (optional)")

with open(script, "w") as f:
    f.write(src)
print("injection done")
PYEOF

echo ""
echo "=== Verification ==="
grep -E "^(STACK_ID|TELEGRAM_BOT_TOKEN|TELEGRAM_CHAT_ID|REGION)=" "$SCRIPT" | head -4

echo ""
echo "=== Pre-flight ==="
if grep -q "your-stack-ocid-here\|your-bot-token-here\|your-chat-id-here\|Your_Region_Name" "$SCRIPT"; then
  echo "FAIL: placeholders still remain"
  exit 3
fi
echo "OK no placeholders remain"

# Sanity check STACK_ID format
if ! grep -q '^STACK_ID="ocid1\.ormstack\.oc1' "$SCRIPT"; then
  echo "WARN: STACK_ID does not look like a proper OCID (ocid1.ormstack.oc1..xxxx)"
  echo "Verify 'Save as Stack' OCID was copied correctly"
fi

echo ""
echo "ready to run jitendhull script"
echo "  cd $ROOT/scripts"
echo "  screen -S oracle"
echo "  ./jitendhull-oracle-arm.sh"
