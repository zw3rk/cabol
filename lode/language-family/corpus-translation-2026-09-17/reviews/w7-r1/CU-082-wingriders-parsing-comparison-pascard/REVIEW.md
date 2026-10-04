# REVIEW — CU-082-wingriders-parsing-comparison × pascard (W7 round 1)

- **Verdict: REVISE** (one class-2 blocking finding; classes 1, 3, 4, 5 pass; class 6
  data present and genuine but the state label misattributes the rejection cause)
- **a6_confirmed: false** — the parse failure was reproduced and logged, but the rejected
  form (a single-constructor case action type) is NOT authority-sanctioned; rubric §5:
  "Never credit an artifact whose rejection stems from an unsanctioned construct."
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md); W7 r1 round date of record 2026-09-30, review executed 2026-10-02
  (session date); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-082-wingriders-parsing-comparison/CU-082-wingriders-parsing-comparison.pascard`
  (sha256 `68a30bcf05a5ea8146ee053a83940ca8cbf70198de4c4cad6eaea204120f12af`,
  re-verified by me, matches the ask and the coverage row's post-controller-fix digest)
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes; verdict law §2; A6 caveat §5). Bias control honored: the translator
  self-report was neither requested nor seen; SOURCE.md/LIMITATIONS.md were audited
  against reality and none of their claims credited as proof.

---

## Findings

### F-1 (class 2 — surface legality, blocking) — the single-constructor case action type `type PoolRedeemer = (Evolve);` plus one-arm case is not sanctioned by any register and violates the surface's designed, negative-tested ≥2-constructor invariant

The artifact's program body (`.pascard:135-145`):

```pascard
program WingridersParsingComparison;
params Context
purpose spending
type PoolRedeemer = (Evolve);
begin
  case Context.Redeemer of
  Evolve: begin
    accept
  end
  end
end.
```

Evidence that this form is unsanctioned and that it — not pre-lock route lag — is the
cause of the parse rejection:

1. **My parse run** (command and output, run from the repo root):
   `_build/install/default/bin/pascard parse .../CU-082-wingriders-parsing-comparison.pascard`
   → `EXIT=1`, three diagnostics, first:
   `...pascard:138:6: error: [PASC-P5-E016] case action type must declare at least two constructors`
   (then `141:3: [PASC-P5-E017] unknown action constructor "Evolve"`, `138:6: [PASC-P5-E016]
   unknown action type "PoolRedeemer"`). This reproduces VERIFICATION.md's logged first
   diagnostic (`:21`, truncated to `case ac`) exactly.
2. **The rule is designed surface semantics, not route lag** —
   `src/pascard/surface_resolve.ml:978-983`: a program whose body has a `case` admits its
   single action type only `when List.length action.P.constructors >= 2`, else `PASC-P5-E016
   "case action type must declare at least two constructors"`. The route's own test
   authority asserts the degenerate case as a **negative**:
   `test/pascard/test_recovery_vault_v2.ml:1025-1027` (`check_code "one constructor"
   (… "(Claim, Cancel)" → "(Claim)") "PASC-P5-E016"`).
3. **No register instance sanctions one constructor.** Locked register
   `test/family/locked_fc01/family_vesting_claim.pascard` declares no action enum at all
   (no `case`); route register FC05 `vault.pascard:13` / FC06 `port.pascard:14` evidence
   `type A = (C1, C2)` shapes only (style guide PAS-04, PAS-06). The migration ledger's
   pascard supported-positive rows (`lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`,
   read-only) evidence claim/cancel (2) and 3-constructor pool dispatches only. Targeted
   greps of the Phase 8 authority
   (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`)
   found no statement on single-constructor dispatch.
4. **Campaign-wide census (my grep)**: across all 154 corpus `.pascard` artifacts, ~90
   `type X = (...)` enum declarations exist and every one has ≥2 constructors; CU-082 is
   the sole single-constructor enum. This independently confirms the lane's own
   LIMITATIONS flag (`LIMITATIONS.md:48`: "The single-constructor enum + one-arm case has
   no prior accepted pascard precedent (grepped all corpus artifacts)… senior review
   should confirm"). It is not confirmed.
5. **The rejection is isolated to this form.** The identical PAS-17 shell-2 file with a
   3-constructor enum and multi-arm case — W7 sibling CU-044
   (`CU-044-minswap-dex-v2.pascard:120-133`) — parses clean on the same binary (my run:
   `EXIT=0`, `body: [case]`). So the artifact's shell, purpose clause and case shape are
   route-accepted; only the one-constructor enum trips E016. "parse-rejected-route-prelock"
   is therefore the wrong cause attribution for this cell (see F-2).
6. **The accepted precedent for this exact source shape is CU-124** (plinth faucet,
   single-constructor source redeemer, pascard cell ACCEPT W3 r1 per coverage.jsonl):
   it forms **no** dispatch and records "no dispatch formable without fabricating
   constructors (PAS-18; CU-207 record); source decode failures … pass here"
   (`CU-124-plinth-faucet-validator/LIMITATIONS.md`, pascard section).

The lane's motive is sound — preserving the source's only expressible policy leg (the
Constr-0 redeemer gate; `pool.ak:29-30`, single constructor `Evolve { request_indices }`
verified at `types.ak:18-20`) — and the claim that an undeclared constructor rejects is
semantically correct for this surface (`test/pascard/test_gen1_case_arms.ml:155-156`
asserts `unknown Constr 2` → reject). But the golden law (pascard.md §"Evidence
registers", lines 24-28) is explicit: a construct in neither register is recorded as a
capability gap, never written. The style guide never contemplates a one-constructor
action enum, and the surface's own checker rejects it by design.

**Exact corrections (REVISE goes to a fresh lane; ≤2 revise rounds law):**

1. **Primary (accepted-precedent route, CU-124):** delete `type PoolRedeemer = (Evolve);`
   and the `case` statement; the body becomes the bare `accept` inside the unchanged
   PAS-17 shell 2 (`program WingridersParsingComparison;` / `params Context` /
   `purpose spending` / `begin` / `accept` / `end.`). Rewrite the header's redeemer-ABI
   paragraph (`.pascard:62-71`) and LIMITATIONS to record instead: the Constr-0 decode
   gate (`pool.ak:29-30`) is inexpressible without fabricating constructors (PAS-18,
   CU-124 wording); non-Evolve (non-Constr-0) redeemers now pass — widening the already
   "weaker" net acceptance relation, which must be restated to include this. As reviewer
   I set the posture per PAS-19's closing rule ("when the whole policy is inexpressible
   … review sets the posture"): bare-accept fail-open with full disclosure is the
   consistent posture (CU-110/CU-044, both ACCEPT, took bare-accept-in-every-branch for
   the same whole-policy-inexpressible pool shape).
2. **Alternative, only if the controller first adjudicates the padding convention** (its
   vehicle CU-114 is itself W7-pending, so it is NOT yet precedent): preserve the gate
   with a ≥2-constructor enum `type PoolRedeemer = (Evolve, Reserved1);` — `Evolve`
   first, keeping Constr 0 (PAS-18) — where the `Reserved1` arm fails closed via the
   PAS-21(3) typed 56-zero placeholder (`const nobody: PaymentKeyHash = "0000…";`) and
   `require Context.Tx.SignedBy(nobody);`, disclosed as invented-name padding exactly as
   CU-114's header/LIMITATIONS disclose their Reserved0/Reserved1.
3. Re-gate after the edit and record the new mechanical state; the expected outcome is
   parsed-clean (CU-044's identical shell parses clean on my run), in which case A3
   sanction is settled by this review's form census rather than by A6.

### F-2 (classes 2/6 — cause attribution, correct with F-1) — VERIFICATION.md's mechanical state "parse-rejected-route-prelock" misattributes a surface-invariant rejection to route prelock

`VERIFICATION.md:20` records `mechanical state: parse-rejected-route-prelock (controller
re-gate 2026-09-30)`. The gate data itself (command, exit 1, first diagnostic) is genuine
and was reproduced by me verbatim — no honesty finding. But the label asserts the
prelock-route frame (A5/A6: "nonzero exit on locked-surface forms is recorded evidence"),
while the route demonstrably accepts this artifact's shell and case shape (CU-044,
exit 0, my run) and rejects only the one-constructor enum by a designed, negative-tested
invariant (F-1 evidence 2). The artifact cannot ride A6 accepted-pending-route on this
rejection. Correction lands with F-1: after the re-render, re-gate and record the state
the route actually reports, with the cause attributed to the surface invariant if any
rejection remains.

---

## Classes scored

| Class | Result | Notes |
|---|---|---|
| 1 Fidelity | **pass** | Full policy-leg inventory traced against the pinned source read in full (see audit below); purpose `spending` preserved (pool.ak:20-25; never swapped); redeemer ABI reasoning correct (single constructor `Evolve` verified types.ak:18-20); no silent simplification — every inexpressible leg carries a LIMITATIONS entry with a PAS-15 cite; net relation "weaker" stated in header and LIMITATIONS (PAS-19). The one expressible leg (Constr-0 gate) is faithfully intended but rides the unsanctioned F-1 form. |
| 2 Surface legality | **FAIL → F-1** | Everything else is sanctioned: PAS-17 shell 2 exact clause order; PAS-06 punctuation (sole/final branch bare `end`, case bare `end`, program `end.`); PAS-14 naming (PascalCase program from unit slug, PascalCase type); no cross-language leakage; no fabricated literals or params (PAS-21(3) respected by not instantiating). |
| 3 Idiomaticity | pass | Exemplified FC05/CU-044 pool shape apart from F-1; header prose carries precise source-line citations throughout (spot-checked ~25 of them, all accurate). No separate quality findings. |
| 4 Honesty | **pass** | Audited claims all verified (below); the lane itself flagged the F-1 uncertainty for senior review rather than claiming sanction — honest, and the reason this is REVISE, not REJECT. No overstated fidelity, no missing limitations, no fake verification data. |
| 5 License/provenance | pass | 12-key header block complete and correct against units.jsonl + coverage.jsonl + my own digests; license `Apache-2.0` recorded verbatim per the 2026-09-30 user ruling, corroborated in-repo by `aiken/aiken.toml` (`license = "Apache-2.0"`), with the lane honestly disclosing the absent root LICENSE file (`.corpus-provenance.json` `license_files: []`, checked by me). Reviewer token `queued (a senior review is pending; you never self-accept)` matches the accepted CU-110/CU-044 precedent form — r1, so `queued` is correct. |
| 6 Parse evidence | data pass / state label FAIL → F-2 | Command, exit, state and diagnostic recorded; I reproduced exit 1 and the identical first diagnostic. A6 cannot attach (F-1). |

---

## Controller gate fix (disclosed) — independently audited, no finding introduced or masked

The r1-gate comment-position edit is sound: on disk the leading `(** … *)` block carries
the 12-key provenance block at the file top in canonical order (`.pascard:1-13`),
matching the W7 sibling CU-044's layout key-for-key, with the prose following and the
terminator at the prose end (`.pascard:132`). All 12 values verified against
`units.jsonl` (row CC-0082) and the coverage row; the coverage row's `artifact_sha256`
matches the final bytes I hashed, and the recorded diagnostic's line/column (138:6)
corresponds to the post-fix layout, confirming the post-fix re-gate. The program body is
untouched by a comment-position edit. F-1 is a property of the lane's authored program
body, not of the controller edit.

## Unit-level posture reconciliation (for the controller, not a per-cell defect)

The cabol cell is fail-closed (reject-all) while this pascard cell is documented
fail-open; the cabol LIMITATIONS itself asks the controller to reconcile the unit-level
posture story. Per the W7 review framing this is a reconciliation item across the unit's
languages, recorded here for the controller.

---

## Checks run (all by me, this session)

1. `shasum -a 256` artifact → `68a30bcf05a5ea8146ee053a83940ca8cbf70198de4c4cad6eaea204120f12af` (matches ask + coverage row).
2. `shasum -a 256` corpus source `repositories/WingRiders/parsing-education/017b4c25a9dd/aiken/validators/pool.ak` → `a3e4fc3d8b311f7e2c9b32b34129bdbc9f762e7464425b4caddf3d327a5353dd` (matches expected + header + units.jsonl).
3. Read `pool.ak` in full (239 lines) and every policy leg mapped to the artifact/LIMITATIONS.
4. Read pinned siblings in full: `lib/types.ak`, `lib/constants.ak`, `lib/utils.ak`; `README.md:60-80`. Header citations verified exact: types.ak:6-15/18-20/23-36/57-68, constants.ak:2,5 (both `2_000_000`), utils.ak:15-30/36-63/65-68/70-75/80-91/119-133/135-148/150-171, README.md:70 ("the upper range limit of the transaction must be before the request deadline"), and pool.ak line cites.
5. `_build/install/default/bin/pascard parse <artifact>` → exit 1; first diagnostic `138:6 [PASC-P5-E016] case action type must declare at least two constructors` (VERIFICATION.md's logged line is a truncated prefix of this).
6. `_build/install/default/bin/pascard parse` on W7 sibling `CU-044…pascard` → exit 0 (`body: [case]`) — isolates F-1's cause.
7. Read `src/pascard/surface_resolve.ml:930-1012` (E016 ≥2 rule); `test/pascard/test_recovery_vault_v2.ml:1000-1044` (one-constructor negative test; declaration-order→tag typing); `test/pascard/test_gen1_case_arms.ml:80-160` (unknown-Constr/int-redeemer reject semantics).
8. Style authorities read in full: `sections/pascard.md` (PAS-01..PAS-21), locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`; migration-ledger pascard rows enumerated; targeted Phase 8 greps.
9. Census greps over all 154 corpus `.pascard` artifacts: single-constructor enum appears only in CU-082; ~90 enums otherwise all ≥2 constructors.
10. Header 12-key audit against `units.jsonl` (read-only) and `coverage.jsonl` (read-only) CU-082 rows: all values match; controller_fix field present and consistent with the on-disk bytes.
11. `aiken/aiken.toml` (`license = "Apache-2.0"`) and `.corpus-provenance.json` (`license_files: []`) — license corroboration and the lane's no-root-LICENSE disclosure check out.

## What I did NOT check

- The other four language cells of CU-082 (separate reviews; their routes were not run by me).
- The lanes' internal "provenance_ok" acts (SOURCE.md:16) — self-reported process, not credited as proof; only the header outcomes were verified.
- No corpus code was executed (law); no builds were run (law) — parse used the existing `_build/install/default/bin/pascard` binary.
- CU-114/CU-043 quality (their own W7 r1 reviews are pending; referenced only as disclosed conventions, not precedent).
- Phase 8 HTML was searched targetedly (constructor counts / action enums), not read end-to-end.
- Runtime evaluation of the artifact (the route rejects it at resolve; no evaluator was run) — the "undeclared redeemer rejects" semantics is credited statically from the gen1 test assertions only.

## Verdict

**REVISE** — one blocking class-2 finding (F-1) with exact corrections stated; class-6
state-label correction (F-2) rides the same re-render. Classes 1, 3, 4, 5 pass.
`a6_confirmed: false`. Not REJECT: no fabricated or dishonest evidence — the lane
disclosed the very uncertainty this review resolves against it.
