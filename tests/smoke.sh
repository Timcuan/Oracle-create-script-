#!/usr/bin/env bash
# Smoke test: validates toolkit is publishable as-is.
#   - all bash scripts pass syntax check
#   - vendor jitendhull script contains expected placeholder
#   - .ini template is template (NOT secret-bearing)
#   - install.sh is executable
#   - README + docs reflect June 2026 hours-budget model
#   - README has correct limit values
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
pass=0
fail=0

note_pass() { printf "[PASS] %s\\n" "$*"; pass=$((pass+1)); }
note_fail() { printf "[FAIL] %s\\n" "$*"; fail=$((fail+1)); }

echo "--- bash syntax ---"
for f in install.sh lib/inject-config.sh lib/post-provision.sh \
         vendor/jitendhull/oracle_a1_automation-v2.sh tests/smoke.sh; do
  if [[ -f "$REPO_ROOT/$f" ]]; then
    if bash -n "$REPO_ROOT/$f" 2>/dev/null; then
      note_pass "syntax: $f"
    else
      note_fail "syntax: $f"
    fi
  else
    note_fail "missing: $f"
  fi
done

echo "--- jitendhull integration ---"
if grep -q 'STACK_ID="your-stack-ocid-here"' "$REPO_ROOT/vendor/jitendhull/oracle_a1_automation-v2.sh"; then
  note_pass "STACK_ID placeholder present"
else
  note_fail "STACK_ID placeholder MISSING"
fi
if grep -q 'TELEGRAM_CHAT_ID' "$REPO_ROOT/vendor/jitendhull/oracle_a1_automation-v2.sh"; then
  note_pass "TELEGRAM_CHAT_ID configured"
else
  note_fail "TELEGRAM_CHAT_ID missing"
fi

echo "--- .ini template ---"
if grep -q "REPLACE_WITH_SAVE_AS_STACK_OCID" "$REPO_ROOT/lib/oracle-a1-stack.ini.template"; then
  note_pass "template has REPLACE_WITH_SAVE_AS_STACK_OCID"
else
  note_fail "template missing REPLACE placeholder"
fi
# Config defaults match June 2026 limits
if grep -E "^ocpus[[:space:]]+=[[:space:]]*2" "$REPO_ROOT/lib/oracle-a1-stack.ini.template" >/dev/null; then
  note_pass "config ocpus=2 (post-cut)"
else
  note_fail "config ocpus wrong"
fi
if grep -E "^memory[[:space:]]+=[[:space:]]*12" "$REPO_ROOT/lib/oracle-a1-stack.ini.template" >/dev/null; then
  note_pass "config memory=12 (post-cut)"
else
  note_fail "config memory wrong"
fi

echo "--- no leaked credentials ---"
if grep -rE "ocid1\\.(ormstack|instance|tenancy)\\.oc1\\.\\.[a-z0-9]{40,}" \
     "$REPO_ROOT"/{lib,vendor,docs,tests,install.sh,README.md} 2>/dev/null; then
  note_fail "real OCID detected"
else
  note_pass "no real OCIDs leaked"
fi
if grep -rE "[0-9]{8,12}:[A-Za-z0-9_-]{30,}" \
     "$REPO_ROOT"/{lib,vendor,docs,tests,install.sh,README.md} 2>/dev/null; then
  note_fail "real Telegram bot token detected"
else
  note_pass "no real Telegram tokens leaked"
fi

echo "--- README ---"
readme_lines=$(wc -l <"$REPO_ROOT/README.md")
if (( readme_lines >= 100 )); then
  note_pass "README is $readme_lines lines"
else
  note_fail "README only $readme_lines lines (<100)"
fi
# README explicitly references hours-budget model
if grep -q "1,500 OCPU" "$REPO_ROOT/README.md"; then
  note_pass "README mentions hours-budget 1,500 OCPU"
else
  note_fail "README missing hours-budget mention"
fi
# README explicitly addresses 4/24 question
if grep -E -i "(can i|upgrade).{0,80}(4 OCPU|4/24)" "$REPO_ROOT/README.md" >/dev/null; then
  note_pass "README addresses 4/24 upgrade question"
else
  note_fail "README missing 4/24 upgrade discussion"
fi

echo "--- docs coverage ---"
# Each core doc file exists and is non-empty
for f in SOURCES.md RISK.md DECISIONS.md FALLBACKS.md FAQ.md RUNBOOK.md; do
  if [[ -s "$REPO_ROOT/docs/$f" ]]; then
    note_pass "docs/$f present + non-empty"
  else
    note_fail "docs/$f missing or empty"
  fi
done

# RISK.md mentions hours-budget explicitly
if grep -q "1,500 OCPU-hours" "$REPO_ROOT/docs/RISK.md"; then
  note_pass "RISK.md has hours-budget model"
else
  note_fail "RISK.md missing hours-budget model"
fi

# FAQ.md addresses 4/24 question
if grep -q "upgrade my 2/12 instance to 4/24" "$REPO_ROOT/docs/FAQ.md"; then
  note_pass "FAQ.md addresses Q3 (4/24 upgrade)"
else
  note_fail "FAQ.md missing Q3 (4/24 upgrade)"
fi

# FALLBACKS.md has burst pattern recipe
if grep -E -i "(burst|F7)" "$REPO_ROOT/docs/FALLBACKS.md" >/dev/null    && grep -q "\$0.0105" "$REPO_ROOT/docs/FALLBACKS.md"; then
  note_pass "FALLBACKS.md has F7 burst recipe"
else
  note_fail "FALLBACKS.md missing F7 burst recipe"
fi

# SOURCES.md includes Oracle docs primary
if grep -q "docs.oracle.com/iaas" "$REPO_ROOT/docs/SOURCES.md"; then
  note_pass "SOURCES.md cites Oracle docs primary"
else
  note_fail "SOURCES.md missing Oracle docs citation"
fi

echo "--- file perms ---"
if [[ -x "$REPO_ROOT/install.sh" ]]; then
  note_pass "install.sh executable"
else
  note_fail "install.sh NOT executable"
fi

echo "--- license ---"
for L in LICENSE LICENSE-MIT-jitendhull LICENSE-GPL-mosesman-ref; do
  if [[ -s "$REPO_ROOT/$L" ]]; then
    note_pass "$L present"
  else
    note_fail "$L missing or empty"
  fi
done

echo "--- .gitignore ---"
if grep -q "^keys/$" "$REPO_ROOT/.gitignore"; then
  note_pass "keys/ ignored"
else
  note_fail "keys/ NOT in .gitignore"
fi

echo ""
echo "=================="
printf "PASS: %d  FAIL: %d\\n" "$pass" "$fail"
echo "=================="
exit $((fail > 0 ? 1 : 0))
