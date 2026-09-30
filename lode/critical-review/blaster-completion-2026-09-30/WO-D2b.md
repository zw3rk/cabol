# WO-D2b — partial-op model fix (D2 step 3) with controller-widened ACL

Incorporates `WORK-ORDER-COMMON.md`. Continuation of WO-D2: its census and
CEK differentials are integrated (2846e856d); only ctf-08-lending exercises
the defaulting set (`cabolDataConstrTag` ×2 + `cabolDataConstrFieldData` ×2);
every other row exercises none of the audited ops. The controller now bakes
the widened ACL (originally authorized via Wave-D escalation dwfq-4c60222e-2)
into this WO and the dispatch script from the start.

- **Task ID:** D2b. **Worktree / branch:** `blaster/d2b-20260930` @
  `~/Projects/zw3rk/cabol-blaster-d2b-20260930` (base at dispatch).
- **Allowed writes (widened):**
  - `src/blaster_spec_internal.ml`, `src/blaster_operand_internal.ml` (full);
  - `src/blaster_theorem_internal.ml` — ONLY the ctf-08
    validated-precondition hypothesis splice region (~:815-830); do NOT touch
    theorem-name emission sites;
  - `test/test_blaster_theorem.ml` — ONLY updating the defaulting-text pins
    (cabolDataConstrTag/FieldData/FieldInteger/FieldBytes/ListFields/
    ListHead/ListTail/UnIData/UnBData and the `.error _ => 0` wrap pins);
    do NOT touch the DUMP2 site or suite registrations;
  - `test/blaster_theorem_partial.ml` (extend your predecessor's suite),
    `test/dune` (no new stanza needed — the executable exists).
- **Required work (WO-D2 step 3, per the census):**
  1. Unexercised ops (23/24 rows): switch the emitted model text to
     Option-totalling failure (the `cabolDataPathField` pattern — `none`
     makes the guard/hypothesis False; NO silent defaults) for
     cabolDataConstrTag/FieldData/FieldInteger/FieldBytes/ListFields/
     ListHead/ListTail/UnIData/UnBData and remove the divide-family/
     indexByteString `.error _ => 0` wraps in favor of fail-preserved
     forms; re-pin every affected test_blaster_theorem.ml assertion at
     equal-or-higher strength to the new text.
  2. ctf-08 (exercised): add the explicit validated-precondition hypothesis
     (the datum fields it reads via the defaulting ops have the expected
     shapes) so the default is unreachable in that theorem. This is a
     THEOREM-DOMAIN CHANGE: your report must flag the exact hypothesis text,
     why it is needed, and that it awaits supervisor + Muse G3 review.
  3. Extend test/blaster_theorem_partial.ml: the malformed-input red tests
     must now assert the MODEL preserves failure (no default), matching the
     CEK reference; keep the well-formed neighbor positives.
- **Bounded verification (all green, sequential -j 1, no Lake/proof runs):**
  - `nix develop -c dune build -j 1 test/blaster_theorem_partial.exe`
  - `nix develop -c dune exec -j 1 -- test/blaster_theorem_partial.exe`
  - `timeout 1500 nix develop -c dune exec -j 1 -- test/test_blaster_theorem.exe -runner sequential`
  - `timeout 300 nix develop -c dune exec -j 1 -- test/blaster_theorem_occurs.exe`
    (neighbor-lane guard: your spec/operand edits must not disturb D1's pins)
- **Non-goals:** no OCCURS work, no identifiers, no corpus edits, no
  Makefile/CI, no proof runs, no pin-fidelity changes.
