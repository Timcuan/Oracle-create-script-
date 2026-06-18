# lib/ — wrapper modules

Each file in `/lib/` is a small, focused, single-purpose script.
None of them ship their own state; they read `install.sh`'s deploy
target via paths or via `config/oracle-a1-stack.ini`.

## Files

| File | Purpose |
|------|---------|
| `inject-config.sh` | Parse Master Timc-edited `.ini`, validate fields non-placeholder, sed-inject into jitendhull's inline vars, verify post-injection. Refuses to run if any of `[OCI].STACK_ID`, `[Telegram].BOT_TOKEN`, or `[Telegram].CHAT_ID` is empty or contains `REPLACE` substring. |
| `post-provision.sh` | Hardening for the new ARM instance. Run via `ssh ubuntu@IP bash < post-provision.sh`. Sets up UFW, fail2ban, SSH key-only auth, swap file, timezone, hostname. |
| `oracle-a1-stack.ini.template` | Single-source-of-truth config that Master Timc edits three fields in. Renamed to `oracle-a1-stack.ini` after first `install.sh` run. |

## Why split into libs?

1. **Testability** — wrappers are independently smoke-tested
2. **Composability** — `install.sh` could deploy patches without
   re-running the whole setup
3. **Reusability** — identical wrappers work for mosesman fallback
   even though `inject-config.sh` only edits `jitendhull` today
4. **Auditability** — small files = small blast radius on changes

## Size discipline

Files in `/lib/` should stay under 200 lines unless absolutely
necessary. If a wrapper exceeds that, split it further — there's no
upper limit on the number of focused small files.
