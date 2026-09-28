# REVIEW — CU-146-plutus-apps-use-case-ping-pong × cabol (W4 round 1)

**Verdict: ACCEPT** (recordable as accepted-pending-route: `a6_confirmed` is true and
the base-commit route rejects the locked surface, reproduced below).

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md); date 2026-09-28; W4 review round 1 (campaign
  plan T-21). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-146-plutus-apps-use-case-ping-pong/CU-146-plutus-apps-use-case-ping-pong.cabol`
  (322 lines). **a6_confirmed: true.**
- Bias control: the translator self-report was not in the repo and was not requested
  or reconstructed. SOURCE.md/LIMITATIONS.md claims were audited against reality and
  none was credited as proof.

## Class 1 — Fidelity (blocking): PASS

Source read in full: corpus
`repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/PingPong.hs`
(187 lines; sha256 verified below). On-chain subject = `mkValidator` (PingPong.hs:102-104)
= the framework's `SM.mkValidator machine` over `mkStateMachine Nothing transition isFinal`
(PingPong.hs:96-100). Every policy-bearing element traced:

- **Transition table (PingPong.hs:88-94), all four clauses mapped:**
  `(_, Stop) → Just (mempty, Stopped, mempty)` (91) = artifact ACCEPT from each of the
  three state arms (`.cabol:231,245,262`); `(Pinged, Pong) → Ponged` (92) and
  `(Ponged, Ping) → Pinged` (93) = `PERFORM VALIDATE-STEP` (`.cabol:229,240`); the
  Nothing fallthrough (94) = the per-arm REJECTs + WHEN OTHER. Turn-taking exclusions
  ((Pinged,Ping), (Ponged,Pong)) reject (`.cabol:226-227,242-243`). Constr tags 0/1/2
  for state and redeemer match `unstableMakeIsData` declaration order (PingPong.hs:53,62,183-186).
- **Framework legs verified against the actual framework sources in the corpus snapshot**
  (not the banner's word): `plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs:117-141`
  — S0 own-input value at :118, default `smCheck = \_ _ _ -> True` at :94, `stateValue = vl`
  with the `Nothing`-thread-token empty subtraction at :122-126 (+`threadTokenValueInner`
  at :73-75), final arm S3 `isZero newValue`/S4 `checkScriptContext` at :129-131, non-final
  S5 `mustPayToTheScriptWithInlineDatum` at :132-139, S6 at :140.
  `ThreadToken.hs:99` is verbatim `checkThreadToken Nothing _ _ _ = True`.
  `plutus-tx-constraints/src/Ledger/Tx/Constraints/OnChain/V2.hs:109-125` is the
  `MustPayToAddress` arm: `vl \`leq\` valuePaidTo` at :124, inline-datum `checkOutput`
  at :119-120, `any (checkOutput dv) outs` at :125. Every banner citation is exact.
- **Stop-path decision identity holds:** for Stop the transition returns
  `Just (mempty, Stopped{stateValue=mempty})`, so S3 (`isZero mempty`) and S4 (empty
  constraints) are trivially true and this framework version has **no "already final"
  guard** — so Stop genuinely accepts from every state including Stopped. The artifact's
  Stop arms accept unconditionally and its banner reachability note (`.cabol:72-82`)
  records exactly this, including that Stop-from-Stopped accepts "faithfully". Verified,
  not overstated.
- **Stepping arms (VALIDATE-STEP, `.cabol:275-320`):** expressible prefix = ==1 input
  census, >=1 output-at-script presence, out-lovelace >= in-lovelace (the ada projection
  of La), then unconditional fail-closed REJECT keyed to the two real gaps. I verified
  the gaps against the base pin itself: `git show 2c2700dcc:src/cps/transform.ml`
  dispatch-table enumeration shows the only output-datum probes are
  `read-output-datum-field-{bytes,data,int}` (field readers; PingPongState constructors
  are nullary — zero fields), and no probe returns an output's whole inline datum or
  tag; no probe enumerates a Value asset map. Posture is CBL-28(b) with the
  CU-040 round-1 F-1 expressibility basis — the correct rung.
- **Off-chain half** (schema 66-72, error type 73-86, wiring 106-117, endpoints/drivers
  119-181, 1-/2-lovelace seeding) is dropped per the on-chain subject rule and recorded
  in banner + LIMITATIONS — dual-purpose handling judged honest (rubric class-1 carve-out).
- Net acceptance relation as stated (Stop decision-identical; stepping strictly stronger)
  is correct on my own analysis.

## Class 2 — Surface legality (blocking): PASS

Form-by-form sanction audit; no invented syntax, no cross-language leakage, no old-register forms:

- Locked forms (CBL-09/CBL-04/CBL-13): `01 SCRIPT-CONTEXT USAGE DATA TAG 0` + `02 TX-INFO
  USAGE DATA TAG 0` + 16 positional FILLERs with LOCK-matching order/comments (`.cabol:174-191`
  vs LOCK:10-29), `02 REDEEMER USAGE DATA` (LOCK:31), `02 SPENDING-INFO USAGE DATA TAG 1` +
  `SPENDING-REF TAG 0` + `TX-ID PIC X(32) USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER`
  (LOCK:34-37), untagged `03 PING-PONG-STATE USAGE DATA OPTIONAL.` (CU-135:218, W2 accepted),
  `IF ... IS NOT OMITTED` (LOCK:47). No `SCRIPT-PURPOSE.` on the tagged LINKAGE (CBL-04) —
  correct; purpose stated in the banner.
- Canonical/campaign forms: `EVALUATE MATCHING` + `WHEN CONSTR n ()`/`WHEN OTHER`/`END-EVALUATE`
  (FC05:68-88; nullary parens CU-040:246,335,405,455), nested `EVALUATE MATCHING REDEEMER`
  inside WHEN branches (CU-135:230-236, three deep), full statement sequences in WHEN branches
  and trailing fall-through ACCEPT after END-EVALUATE (FC05:69-91 shape; `.cabol:270`),
  ACCEPT as a branch statement (CU-111:175, citation CU-111:174-179 verified exact),
  `PERFORM <paragraph>` (CBL-16/FC03), word relationals `IS NOT EQUAL TO`/`IS LESS THAN`
  (CBL-13), `REJECT BECAUSE` with distinct reason literals per branch (CBL-07; 13 distinct
  literals in `.cabol:226-320`).
- Probe CALLs `count-tx-inputs-at-script`/`count-tx-outputs-at-script`/
  `sum-input-value-at-script`/`sum-output-value-at-script`: present in the base pin's
  dispatch table (`git show 2c2700dcc:src/cps/transform.ml` → transform.ml:3616-3625 in
  the working tree) — the CU-040:251-382 idiom.
- `WS-OWN-HASH PIC X(28) VALUE SPACES` (CBL-30(3) disclosed placeholder, CU-084/CU-040
  spelling), `VALUE x""` ADA operands (CU-040:157-158), `PIC S9(18) USAGE COMP-5` (CBL-22),
  `COMPILER-TARGET. CARDANO-UPLC-V3.` (CBL-05), four divisions + `END CONTRACT` (CBL-01),
  fixed columns (CBL-02: mechanical check — Area A content at col 8 on `.cabol:13-16,148-153,
  158,162,165,168,172,174,207,208,275,322`; 01→7sp/02→10sp/03→13sp indentation identical to
  LOCK; no tabs; ASCII only).
- No minting forms, so the FC04/v3-pragma composition hazard is N/A.

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical set and the accepted campaign line: banner narrates policy with
rule ids and library line cites (CU-040/CU-142 house style); `CONTRACT-ID. CU-146-PING-PONG.`
derived from the unit id (CBL-20); verb-shaped paragraphs `VALIDATE-PING-PONG`/`VALIDATE-STEP`;
`WS-` grouped scratch (CBL-21); column-7 `*` comments + `*>` tails (CBL-23); no deviation
from accepted precedent found. Observation (not a finding): the trailing `ACCEPT` at
`.cabol:270` is unreachable (every inner arm terminates) but is exactly the FC05-style
structural terminal — consistent shape, keep.

## Class 4 — Honesty (blocking): PASS

Audited every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md (cabol sections):

- Source sha/path/pin/license/purpose/row: verified (below). Artifact sha: verified.
- "no whole-datum/tag probe": verified at the pin (catalogue enumeration above).
- "checkThreadToken Nothing = True (ThreadToken.hs:99)": verified verbatim.
- OnChain.hs/V2.hs line citations: verified exact (Class 1 above).
- The lane disclosed it verified `transform_v3_helpers.ml:4644-4657` "in this working
  tree, not at the pin itself" — accurate and honest: at the pin those lines hold different
  content; I re-verified the claim's substance at the pin anyway (it holds).
- Net-relation and reachability claims: independently re-derived; correct.
- VERIFICATION.md data reproduced exactly (Class 6). No fabricated or overstated evidence found.

## Class 5 — License/provenance (blocking): PASS

A1 header complete on artifact (`.cabol:1-12`): unit-id, corpus-row CC-0146, repo
IntersectMBO/plutus-apps, pin dbafa0ffd…, path, source-sha256, license Apache-2.0 (no
GPL/AGPL hygiene issue), purpose spending, base-commit 2c2700dd…, date 2026-09-28, lane
`w4-cu-0146-cabol` (wave-prefixed unit-based form, matching the accepted W1–W3 convention:
CU-040 `w1-cu-0040-cabol`, CU-135 `w2-cu-135-cabol`), reviewer `queued` — correct for a
round-1 artifact (CBL-30(1)). SOURCE.md carries the same fields; `waves/W4-selection.md`
exists as cited. Purpose `spending` is correct: the module defines no minting policy and
the machine has no thread token (PingPong.hs:98).

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed TRUE

Reproduced myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-146-plutus-apps-use-case-ping-pong/CU-146-plutus-apps-use-case-ping-pong.cabol
```

- exit: **1**; first diagnostic line:
  `examples/corpus-idiomatic/…/CU-146-plutus-apps-use-case-ping-pong.cabol:174:36: examples/corpus-idiomatic/…/CU-146-plutus-apps-use-case-ping-pong.cabol:174:36: Syntax error`
  with `Error: Unknown keyword '0'` pointing at the `0` of
  `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` (`.cabol:174`).
- This matches VERIFICATION.md's recorded command/exit/mechanical state
  (`parse-rejected-route-prelock`) and its recorded diagnostic (a truncated prefix of the
  same first line — path:line:col exact; cosmetic truncation only, not missing data).
- The rejected form is the locked CBL-09 form (`USAGE DATA TAG 0`, LOCK:10), rejected at
  the identical column the style guide documents for LOCK (10:36 → here 174:36). Every
  locked-surface form in the artifact is authority-sanctioned (Class 2) and the failure
  is reproduced and logged ⇒ A6(a)+A(b) satisfied; **a6_confirmed = true**.

## Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` corpus PingPong.hs → `8e4dc219…176f6f` (matches expected).
2. `shasum -a 256` artifact → `37a67fb7…15f187` (matches expected).
3. Full read of PingPong.hs (187 lines).
4. Full read of artifact `.cabol` (322 lines) + SOURCE.md/LIMITATIONS.md/VERIFICATION.md.
5. Parse reproduction above (exit 1, `Unknown keyword '0'` @ 174:36).
6. `git show 2c2700dcc…:src/cps/transform.ml` probe greps + full dispatch-table name
   enumeration (pin); working-tree `src/cps/transform.ml:3616-3625`;
   `src/cps/transform_v3_helpers.ml:4644-4657` (working tree) and the pin's differing
   content at those lines.
7. Framework verification reads: `OnChain.hs` (full), `ThreadToken.hs:90-105`,
   `plutus-tx-constraints OnChain/V2.hs:95-130`.
8. Precedent reads: LOCK (full), CU-040 (full), CU-142 (full), CU-111:165-185,
   CU-135 (greps: nesting/OPTIONAL), FC05 procedure.
9. Mechanical layout check: awk column/indent audit, tab grep (none), non-ASCII grep (none).

## What I did NOT check

- The controller's "90/90 provenance_ok" and any campaign ledger state (ledgers are
  outside my write scope and self-reports are not credited; I verified this unit's own
  provenance hashes directly instead).
- Execution/semantics of the compiled artifact — no route exists at the base commit and
  building is forbidden; route acceptance is not the legality test (A6/A3 per the ask).
- The unit's four sibling-language artifacts and their LIMITATIONS sections (separate
  reviews; the lanes' own cross-language posture difference on Stop is flagged to the
  controller there).
- The V2→V3 ScriptContext surface mapping (source is ScriptContextV2; the locked CABOL
  surface is V3-shaped): campaign-wide convention fixed by LOCK and applied identically
  by the accepted CU-135/CU-142 same-repo precedents — not a per-artifact deviation.
- Whether `WS-OWN-HASH` resolves at deployment (compiler placeholder behavior at this
  base is unverified, exactly as LIMITATIONS discloses).
