# GOAL: Blaster harden wave-6 (substrate CEK fix + bank-09 free-leaf + UL 7/7)

**Started:** (when `/goal` is set)  
**Parent:** wave-5 closed 2026-08-08 — A1 productized + CEK fast path green; bank-04 residual no-go; bank-10 claim honesty; productClosed 24/24  
**Coordinator:** Grok 4.5  
**Implementors:** GLM-5.2 via ZCode (`glm-lane` / `glm-dispatch.sh` yolo)  
**Managers:** 3 middle-manager subagents (one per isolated worktree)  
**Backlog basis:** `lode/BLASTER_NEXT.md` after wave-5; A1 dossier  
`lode/critical-review/bank09-a1-productize-2026-08-08/`

## Objective

Turn the wave-5 **CEK fast-path discovery** into **substrate-default product
hygiene** and a **measured bank-09 free-leaf / UL attempt** — not Isolation-A,
not theater wall-clock.

| Lane | Todos | Offload | Worktree / branch (suggested) |
|------|--------|---------|-------------------------------|
| **cek-substrate** | S1: fix `BLASTER_LAKE_PREP_CEK` vs product-bridges patch conflict | GLM-5.2 | `cabol-blaster-w6-cek` / `blaster/harden-w6-cek-substrate` |
| **bank09-freeleaf** | U3″: free-leaf / `PreparedDeep` Halt attempt **with** CEK path | GLM-5.2 | `cabol-blaster-w6-freeleaf` / `blaster/harden-w6-bank09-freeleaf` |
| **bank09-ul** | U1′: bank-09 UniversalLift clean rebuild → **7/7** residual UL | GLM-5.2 | `cabol-blaster-w6-ul` / `blaster/harden-w6-bank09-ul` |

**Prefer merge order:** cek-substrate first (unblocks A/B paths), then freeleaf
and ul (both may depend on S1). If freeleaf and ul race, sequentialize lake
heavy work; do not thrash shared Lean caches unboundedly.

## Context (do not re-litigate as open)

- Waves 1–5: status honesty, hybrid `partial` labels, UL rebuild **6/7**, L1 map,
  bank-09 prep hang science → **A1 productized**, CEK path makes fuel-10000
  prep **&lt;1s**, free-leaf still deferred as *product claim*, bank-04/05 datum
  residual CEK **no-go**, bank-10 first-match honesty + reverse-only-by-proof,
  logical ceilings ctf-02 START / bank-06 exact-mint.
- Wave-5 substrate bug: `BLASTER_LAKE_PREP_CEK=1` + default
  `patch_blaster_cek_step_lemmas.py` both edit `CekMachine.lean` → syntax
  conflict. Workaround was `BLASTER_LAKE_PRODUCT_BRIDGES=0` (safe for A1 Lean
  bridges only). **S1 must fix this properly.**
- Hybrid residual CEK walks (input- and output-datum) measured no-go for 04/05;
  01/07/08 still partial — **out of scope this wave** unless cheap non-walk
  residual appears (do not re-thrash datum walks).

## Hard rules

- Anti-fake-close: no Isolation-A gutting, empty residual, model-leaf theater
- Prefer measured hang/Falsified/no-go over longer wall-clock theater
- Hard wall-clock on every lake/lean invocation (`timeout`; no unbounded thrash)
- No push without explicit user permission; no Co-authored-by trailers
- One GLM cwd per lane; lanes never mark multi-session goal complete
- After residual/status/script edits: `make test-blaster-status` (+ integrity/axiom
  if FE or residual code)
- **Out of scope this wave:** bank-04/05 residual re-attempt; hybrid 01/07/08
  datum-walk thrash; ctf-02 START / bank-06 exact-mint; L2 multi-script; L3
  auto-localization; re-opening bank-10 forward PinSpec as open; claiming free-leaf
  product success without Valid evidence

## Done when

1. **cek-substrate:** `BLASTER_LAKE_PREP_CEK=1` coexists with default product
   bridges (or documented single canonical path) **without** CekMachine syntax
   conflict; smoke rebuild green under hard timeout; note in GAPS/NEXT + critical-review;
   prefer 24/24
2. **bank09-freeleaf:** free-leaf / `PreparedDeep` (or equivalent) **Valid**
   product residual CEK Halt evidence **or** honest no-go with logs + digests;
   free-leaf claim only if actually Valid; A1 composition path remains intact;
   prefer 24/24
3. **bank09-ul:** bank-09 UniversalLift rebuilds E2E under hard wall-clock with
   live olean/receipt **or** honest deferral with evidence that CEK path still
   insufficient for UL package; if green, U1 is **7/7**; prefer 24/24
4. Registry still **honest**; prefer **productClosed 24/24**

## Lane WOs (middle-manager attaches these)

### WO-A — cek-substrate (S1)

- ACL: `scripts/` (prep-CEK / product-bridges / run_blaster_manifest /
  rebuild helpers), related patches under repo scripts; optional
  `lode/critical-review/cek-substrate-YYYY-MM-DD/`; GAPS/NEXT notes;
  Makefile only if a target flag must be documented
- Run: reproduce conflict; implement fix (prefer skip step-lemma injector when
  CEK path on, or make patches composable); smoke bank-09 A1 or minimal
  Prepared rebuild with **both** CEK=1 and product bridges default;
  hard timeout
- Accept: no syntax conflict; documented flags; smoke green or honest residual
  risk note if bridges still incompatible for some packages
- Non-goal: free-leaf product claim; Isolation-A; rewriting residual banks

### WO-B — bank09-freeleaf (U3″)

- ACL: `test/blaster_bank09_deep_pin/` (esp. PreparedDeep / free-leaf paths),
  bank-09 evidence/receipts, UL-adjacent deep_pin only as needed,
  `lode/critical-review/bank09-freeleaf-YYYY-MM-DD/`, GAPS/writeup bank-09,
  status via regenerate
- Prefer: run **after** S1 is available (cherry-pick/merge cek tip into worktree
  if controller lag); use `BLASTER_LAKE_PREP_CEK=1` under hard caps
- Accept: Valid free-leaf Halt **or** measured no-go (timeout digests, process
  sample); no free-leaf **claim** without Valid
- Non-goal: Isolation-A gut of bank-09 residual; multi-hour unbounded lake

### WO-C — bank09-ul (U1′)

- ACL: `scripts/rebuild_blaster_universal_lift.sh`, bank-09 UL/deep_pin/evidence
  receipts, critical-review note, status if digests update
- Prefer: after S1; `make test-blaster-universal-lift-rebuild` or bank-09-only
  rebuild path with CEK=1 + hard timeout
- Accept: bank-09 live rebuild + receipt **or** honest still-deferred with log;
  if green, document 7/7 residual UL
- Non-goal: free-leaf claim without Valid; re-opening reverse-only PinSpec as open

## Coordinator merge order

1. **cek-substrate** (scripts — unblocks others)  
2. **bank09-ul** / **bank09-freeleaf** (sequential if both touch deep_pin/receipts)  
3. `make test-blaster-status` (+ integrity/axiom if code); optional UL rebuild target

## Progress log

- (fill when `/goal` starts and when each MM reports VERDICT)

## Progress log (filled)

- 2026-08-08: worktrees w6-cek/freeleaf/ul; 3 MMs GLM-5.2; Qwen/Luna assist attempted (Qwen flaky; Luna unauthenticated)
- **Lane A PASS** tip 6d28e8c7 → merge 998ca001 — S1 PREP_CEK + default bridges coexist
- **Lane B PASS** tip e9eaa64e → merge da2ba5eb — free-leaf measured no-go (exit 134 / fuel cliff)
- **Lane C PASS** tip 48d19e62 — UL still-deferred 6/7; CEK prep green; UL_REBUILD_PREP_CEK=1 landed
- Controller verification: make test-blaster-status 24/24
