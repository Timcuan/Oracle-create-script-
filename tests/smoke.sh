#!/usr/bin/env bash
# Smoke test: validates toolkit is publishable as-is.
#   - all bash scripts pass syntax check
#   - vendor jitendhull script contains expected placeholder
#   - .ini template is template (NOT secret-bearing)
#   - install.sh is executable
#   - README.md is non-empty
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
pass=0
fail=0

note_pass() { printf "[PASS] %s\n" "$*"; pass=$((pass+1)); }
note_fail() { printf "[FAIL] %s\n" "$*"; fail=$((fail+1)); }

# 1. install.sh + all script files pass syntax check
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

# 2. jitendhull placeholder sanity
echo "--- jitendhull integration ---"
if grep -q 'STACK_ID="your-stack-ocid-here"' "$REPO_ROOT/vendor/jitendhull/oracle_a1_automation-v2.sh"; then
  note_pass "STACK_ID placeholder present"
else
  note_fail "STACK_ID placeholder MISSING — upstream changed?"
fi
if grep -q 'TELEGRAM_CHAT_ID' "$REPO_ROOT/vendor/jitendhull/oracle_a1_automation-v2.sh"; then
  note_pass "TELEGRAM_CHAT_ID configured"
else
  note_fail "TELEGRAM_CHAT_ID missing"
fi

# 3. Template placeholder sanity
echo "--- .ini template ---"
if grep -q "REPLACE_WITH_SAVE_AS_STACK_OCID" "$REPO_ROOT/lib/oracle-a1-stack.ini.template"; then
  note_pass "template has REPLACE_WITH_SAVE_AS_STACK_OCID"
else
  note_fail "template missing REPLACE placeholder"
fi
# Ensure no real OCIDs leaked
if grep -rE "ocid1\.(ormstack|instance|tenancy)\.oc1\.\.[a-z0-9]{40,}" "$REPO_ROOT"/{lib,vendor,docs,tests,install.sh,README.md} 2>/dev/null; then
  note_fail "real OCID detected — possible leaked credential"
else
  note_pass "no real OCIDs leaked"
fi
# Telegram token regex (bot-style)
if grep -rE "[0-9]{8,12}:[A-Za-z0-9_-]{30,}" "$REPO_ROOT"/{lib,vendor,docs,tests,install.sh,README.md} 2>/dev/null; then
  note_fail "real Telegram bot token detected"
else
  note_pass "no real Telegram tokens leaked"
fi

# 4. README is non-trivial
echo "--- README ---"
readme_lines=$(wc -l <"$REPO_ROOT/README.md")
if (( readme_lines >= 100 )); then
  note_pass "README is $readme_lines lines"
else
  note_fail "README only $readme_lines lines (<100)"
fi

# 5. install.sh executable
echo "--- file perms ---"
if [[ -x "$REPO_ROOT/install.sh" ]]; then
  note_pass "install.sh executable"
else
  note_fail "install.sh NOT executable"
fi

# 6. LICENSE files present
echo "--- license ---"
for L in LICENSE LICENSE-MIT-jitendhull LICENSE-GPL-mosesman-ref; do
  if [[ -s "$REPO_ROOT/$L" ]]; then
    note_pass "$L present"
  else
    note_fail "$L missing or empty"
  fi
done

# 7. .gitignore catches keys
echo "--- .gitignore ---"
if grep -q "^keys/$" "$REPO_ROOT/.gitignore"; then
  note_pass "keys/ ignored"
else
  note_fail "keys/ NOT in .gitignore"
fi

# Result
echo ""
echo "=================="
printf "PASS: %d  FAIL: %d\n" "$pass" "$fail"
echo "=================="
exit $((fail > 0 ? 1 : 0))
