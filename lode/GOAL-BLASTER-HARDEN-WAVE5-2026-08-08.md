# GOAL: Blaster harden wave-5 (A1 productize + hybrid pilot #2 + bank-10 honesty)

**Started:** (when `/goal` is set)  
**Parent:** wave-4 closed 2026-08-07/08 — bank-09 prep science (promote A1); bank-05 residual no-go; bank-10 second-output substrate-impossible; productClosed 24/24  
**Coordinator:** Grok 4.5  
**Implementors:** GLM-5.2 via ZCode (`glm-lane` / `glm-dispatch.sh` yolo)  
**Managers:** 3 middle-manager subagents (one per isolated worktree)  
**Backlog basis:** `lode/BLASTER_NEXT.md` after wave-4; dossier  
`lode/critical-review/bank09-prep-diagnostics-2026-08-07/`

## Objective

Turn wave-4 **science** into **product-side honesty work** — not free-leaf theater,
not Isolation-A.

| Lane | Todos | Offload | Worktree / branch (suggested) |
|------|--------|---------|-------------------------------|
| **a1-product** | A1: productize bank-09 single-prep / `PreparedComposed` lift path | GLM-5.2 | `cabol-blaster-w5-a1` / `blaster/harden-w5-a1-product` |
| **hybrid-pilot2** | C1′: **one** hybrid residual named-bug pilot among **01/04/07/08** (not 05) | GLM-5.2 | `cabol-blaster-w5-hybrid` / `blaster/harden-w5-hybrid-pilot2` |
| **bank10-honest** | R1′: close bank-10 second-output **claim gap** (honesty rename **or** substrate design spike) | GLM-5.2 | `cabol-blaster-w5-b10` / `blaster/harden-w5-bank10-honest` |

**Do not** productize free-leaf Halt / second full `#prep_uplc` at fuel 10000 for
bank-09. Free-leaf stays **hard-deferred** until a residualizer fast path clears
the fuel 600→800 cliff (wave-4 I2).

## Context (do not re-litigate as open)

- Waves 1–4 done: status honesty, hybrid `bugInResidual: partial` labels, UL
  rebuild 6/7, L1 localization map, bank-09 prep hang = super-linear blowup
  (cliff 600→800), **promote A1**, bank-05 input-datum residual CEK no-go
  (Theorems 600s/1200s timeout; baseline Valid), bank-10 true second-output
  residual **substrate-impossible** (first-match-only datum reads), forward
  PinSpec reverse-only-by-proof.
- Logical ceilings remain: ctf-02 START residual, bank-06 exact-mint residual.
- Controller tip at wave-4 close: see `lode/GOAL-BLASTER-HARDEN-WAVE4-2026-08-07.md`
  progress log; registry 24/24.

## Hard rules

- Anti-fake-close: no Isolation-A gutting, empty residual, model-leaf theater
- Prefer measured hang/Falsified/no-go over longer wall-clock theater
- Hard wall-clock on every lake/lean invocation (`timeout`; no unbounded thrash)
- No push without explicit user permission; no Co-authored-by trailers
- One GLM cwd per lane; lanes never mark multi-session goal complete
- After residual/status edits: `make test-blaster-status` (+ integrity/axiom if code)
- **Out of scope this wave:** free-leaf bank-09 Halt product claim; ctf-02 START /
  bank-06 exact-mint residual; L2 multi-script joint theorems; L3 auto-localization;
  re-opening bank-10 forward PinSpec as “open”; bank-05 residual re-attempt
  (already measured no-go)

## Done when

1. **a1-product:** bank-09 deep-pin / product-side composition path uses
   **single-prep A1** (`PreparedComposed` or equivalent) with **no second
   `#prep_uplc`**; documented under `lode/critical-review/` or UL/deep_pin
   README; rebuild under hard wall-clock **green** (or honest fail with log);
   free-leaf remains hard-deferred; prefer **productClosed 24/24**
2. **hybrid-pilot2:** exactly one of bank-01/04/07/08 either residual-strengthened
   with **Valid** evidence **or** honest Falsified/no-go with SMT/lake logs;
   other hybrids + bank-05 untouched; `make test-blaster-status` PASS
3. **bank10-honest:** either (a) residual/claim honesty update so theorem wording
   matches first-match / first-account-out CEK (no false “second output” residual
   claim) with 24/24, **or** (b) substrate design note + CABOL API sketch for
   script-filtered indexed output-datum read (no theater product-close);
   `pinSpecDirection: reverse-only-by-proof` retained
4. Registry still **honest**; prefer **productClosed 24/24**

## Lane WOs (middle-manager attaches these)

### WO-A — a1-product (A1)

- ACL: `test/blaster_bank09_deep_pin/`, optional `scripts/rebuild_blaster_universal_lift.sh`,
  `lode/critical-review/`, bank-09 evidence/status **only as needed**; scratch under
  worktree `SCRATCH/` only
- Run: wire or prove product path uses `PreparedComposed` (no second prep);
  time rebuild; write short productization note
- Accept: A1 is the documented product-side deep-pin path; free-leaf explicitly
  still deferred; status/UL honesty intact
- Non-goal: free-leaf Halt; brute-force fuel 10000 prep as success; Isolation-A gut

### WO-B — hybrid-pilot2 (C1′)

- ACL: **one** of `bank_01|04|07|08` defect `.cabol` + its evidence + writeup
  section for that bank only
- Prefer: owner (01), forge (04), token (07/08) — **not bank-05**
- Cap Theorems / Prepared lake builds (e.g. 600–1200s hard timeout); if thrash,
  stop and document no-go (wave-4 bank-05 pattern)
- Accept: Valid residual strengthen **or** honest blocked; other hybrids untouched
- Non-goal: all four remaining hybrids; Isolation-A; unbounded lake

### WO-C — bank10-honest (R1′)

- ACL: bank-10 defect/writeup/evidence/status fields; optional `src/` **only if**
  implementing a real substrate primitive with tests (prefer design spike if large)
- Path A (default, honesty): rename/lock claim language so residual does not
  imply true second-output CEK; evidence JSON + writeup + GAPS note; keep Valid
- Path B (optional, substrate): design + minimal CABOL builtin for
  script-filtered nth output datum field; must land with compile tests; residual
  product-close **not** required this wave unless cheap
- Non-goal: re-prove forward PinSpec; fake second-output via pin reorder

## Coordinator merge order

1. **a1-product** (deep_pin / docs — low residual conflict)  
2. **bank10-honest** (docs or substrate)  
3. **hybrid-pilot2** last if residual source changes (status churn)  
4. `make test-blaster-status` (+ integrity/axiom if residuals or FE changed)

## Progress log

- (fill when `/goal` starts and when each MM reports VERDICT)
- **2026-08-08 hybrid-pilot2 (WO-B) VERDICT: no-go (measured).** Chose bank-04
  (forged-account drain). Attempted the **output-side** datum walk
  (`read-output-datum-field-int`) — bank-10's proven primitive — to avoid
  bank-05's failed input-side walk. Two variants (computed-expression + literal-0)
  both timed out at `CabolBlaster.Prepared` 600s with ~100% CPU and zero
  progress past `Built Spec` (never reached Obligations/Theorems). The datum
  walk inflates bank-04's residualization past the lake/SMT budget — same
  super-linear `#prep_uplc` blowup as bank-05. Residual source reverted; product
  `Valid` retained (bank-04 `cabolHash a93b3ea0…` unchanged);
  `bugInResidual` stays `partial` (R4). `make test-blaster-status` PASS 24/24.
  No-go docs in `lode/GAPS.md` + `lode/BLASTER_CORPUS_WRITEUP.md` (bank-04
  section); logs under `SCRATCH/b04-pilot2/`. Both datum-walk primitives
  (input-side bank-05, output-side bank-04) are now measured no-gos for the R4
  hybrid banks; the residual-strengthening ceiling for 01/04/07/08 is the
  redeemer-leaf model they already carry.
