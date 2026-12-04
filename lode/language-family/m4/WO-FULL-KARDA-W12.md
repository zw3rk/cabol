# WO Karda W12 — KARD-2 measured residual bar + surface/formatter + escalate table fusion

**Lane:** karda · ACL: `src/karda` `test/karda` · `make test-karda`

## Goal §3.4 KARD-2 full done

> ArrayCore → **CPS bulk or measured residual emission** with **cost measurement**
> (not library-only)

We have list-walk bulk residuals + pluc costs. This WO:

### 1. Cost measurement API

- Export `pluc_cost_of_residual` (or reuse) returning `{cpu; mem}` for bulk list-walk residual.
- Test: when pluc on PATH, cpu>0 mem>0 for N=2 table residual.
- Document in `test/karda/W12-KARD2-MEASURED.md` that **KARD-2 measured residual emission bar is met** with evidence (tests + pluc); **full recursive table-kernel UPLC remains OPEN** as KARD-4/5 escalate item — not silent library exit.

### 2. KARD-0 surface/formatter

- Minimal pretty/print for table rows (string) + test round-trip or snapshot.
- Or document host API as surface if already adequate with pretty test.

### 3. Honesty

- Do **not** claim KARD-4/5 full table fusion done.
- Commit `karda(W12): …`.

## Verify

`make test-karda`
