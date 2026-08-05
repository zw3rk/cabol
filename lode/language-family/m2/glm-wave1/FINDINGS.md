# GLM wave1 integrated findings

**Date:** 2026-08-05  
**Reviews:** types, value, script_context, spending, compile-backend  
**Implement concurrent:** KERN-006 Credential, KERN-007a Schema (`3b93f127`)  
**Tests after wave:** `make test-kernel` → 33 OK

## Verdicts

| Module | Verdict |
|--------|---------|
| Types | **needs-fix (minor)** — sign/non-neg docs vs constructors |
| Value | **Approve with follow-ups** — observation APIs missing; lovelace sign |
| Script_context | wrap OK; C01 still needs real decode (not this wave) |
| Spending | **Ship-ready as stub** — stub Ok vs empty real view ambiguity |
| Backend compile | **Consumable for PasCard vertical** with provisional gaps |

## Priority backlog (orchestrator)

### High (before heavy PasCard CPS)
1. **Backend name-supply isolation** — process-global counters (known M1 debt).
2. **Document / distinguish Spending stub** vs filled view (`of_purpose` returns empty Ok).

### Medium
3. **Types.Lovelace** — clarify signed surface vs non-neg on-chain; optional `of_z_checked`.
4. **Value** — `fold`/`to_list`/`pp` for FE iteration and errors (from VALUE-TEST-MATRIX / R2).
5. **Backend** — purpose typing (string option → kernel purpose), span threading.

### Low / later
6. Full ScriptContext Data decode (KERN-003 deepen).
7. BE-E010 edge cases for deserialized CPS.
8. Class A batch report (queue W1-C10).

## What wave1 proved about GLM usage

- **5 parallel short review jobs** → all five REVIEW-*.md produced (good token burn).
- **Grok subagents** still better for multi-file OCaml (Credential+Schema one commit).
- **Pattern:** freeze PROMPT-*.md → fan-out zcode → Grok integrates FINDINGS.

## Next queue items
See `../GLM-QUEUE.md` W1-T8, W1-D9, W1-C10.
