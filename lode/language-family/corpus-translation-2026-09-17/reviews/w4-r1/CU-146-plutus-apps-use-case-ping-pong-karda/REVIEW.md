# Senior review (W4 round 1) — CU-146-plutus-apps-use-case-ping-pong × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes; two non-blocking observations (§8 O1, O2) recorded for the
controller, neither requiring an artifact line change. The pre-lock route
rejects the artifact at the campaign base commit (`karda check` exit 1,
diagnostic reproduced by me byte-identical to `VERIFICATION.md:40` and to the
locked fixture's own baseline rejection, which I ran as a control), so the
controller-side recording is **accepted-pending-route** per rubric §5 and the
ask's verdict law. The artifact is a fail-closed (constant `0b`) spending
validator for the plutus-apps PingPong state machine whose entire on-chain
policy — the (state, input) turn-taking dispatch, the datum's three-way tag
discrimination, and the machine-value relock/emptying views — is inexpressible
on the locked Karda surface; every leg is recorded with source-line citations
in the artifact's own header/body comments and in `LIMITATIONS.md`, each of
which I re-verified against a full read of the pinned, hash-verified source
and of the pinned state-machine library files.

Reviewer identity: model `GLM-5.3`
(`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md),
after the Kimi allowance was exhausted; date 2026-09-28; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W4 review round 1 (campaign plan
T-21). Reviewer is not the author lane; the translator's self-report was never
consulted or reconstructed (bias control, plan §9). The unit's SOURCE.md and
LIMITATIONS.md were treated as claims under audit, not proof.

## Checks run (all executed this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact →
   `541b1da2d95f62a5628f2ccc8562c753aa287a4306afb8bf64740b4ea2889764`
   — byte-identical to the ask's pin.
2. `shasum -a 256` on the corpus source →
   `8e4dc21900f0a9330cec32e487582032ef195f7f1868d379ccd6c07972176f6f`
   — byte-identical to the ask's pin and to the header's `source-sha256`.
3. Full read of
   `.../repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/PingPong.hs`
   (187 lines) — every policy-bearing element traced (§2).
4. Full read of the artifact (150 lines) and of SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md.
5. Parse gate reproduction:
   `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-146-plutus-apps-use-case-ping-pong/CU-146-plutus-apps-use-case-ping-pong.karda`
   → exit 1, stderr `karda syntax line 1, column 1-line 1, column 1:
   unexpected character` — identical to `VERIFICATION.md:38-40`.
6. Control run: `_build/install/default/bin/karda check
   test/family/locked_fc01/family_vesting_claim.karda` → exit 1, the same
   diagnostic — the rejection is the pre-lock route's baseline behavior at the
   base commit (style guide §Verification note; HARNESS.md), not an
   artifact-specific defect.
7. Style-authority hashes: `shasum -a 256` on the Phase 8 authority →
   `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4`
   (matches the style guide's pin); authority lines 938-941 (`require`
   semantics; "0b rejects and 1b becomes the required V3 Unit success"),
   945-954 (module/constrType form) and 1266-1270 (frozen extension list:
   module, top-level `imports:`, namespace resolution, constrType, cast,
   spendingValidator, exportValidator) extracted and read.
8. Library-citation audit against the pinned corpus tree
   (`plutus-contract/src/Plutus/Contract/StateMachine/{OnChain,ThreadToken}.hs`):
   `threadTokenValueInner = maybe (const mempty) ...` at OnChain.hs:75 ✓;
   `mkStateMachine` with `smCheck = \_ _ _ -> True` at OnChain.hs:85-94 ✓;
   mkValidator machinery OnChain.hs:114-141 ✓ — S3 `isZero` :130 ✓, S4
   `checkScriptContext` :131 ✓, `mustPayToTheScriptWithInlineDatum` relock
   :137 ✓, S5 :139 ✓, S6 :140 ✓; `checkThreadToken Nothing _ _ _ = True` —
   actually at ThreadToken.hs **:99**, cited as :81 (§8 O1).
9. Byte scan of the artifact (Python): 8015 bytes, 0 non-ASCII bytes, 150
   lines — no glyph/Unicode syntax (KRD-13).
10. Precedent audit from `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
    (read-only): CU-135-karda W2-r1 ACCEPT, CU-149-karda W2-r1 ACCEPT,
    CU-138-karda W2-r1 REVISE → W2-r2 ACCEPT; CU-142-karda is W4 (same wave,
    not yet reviewed) — see §8 O2. Wave membership cross-checked in
    `waves/W2-selection.md` / `W4-selection.md`.
11. Convention audit: coverage.jsonl row for CU-146 karda carries
    `lane: w4-cu-0146-karda`, `date: 2026-09-28` — both match the artifact
    header exactly (the CU-138 r1 F-1/F-2 class of defect does not occur).
12. `head -3` on the pinned repo LICENSE → "Apache License / Version 2.0,
    January 2004" ✓ Apache-2.0.
13. Sibling/precedent shape comparison: accepted CU-135
    (`.../CU-135-.../CU-135-plutus-apps-use-case-auction.karda` tail) and
    CU-149, plus same-wave CU-142 — all three use the identical locked shell
    (imports / `XxxLogic:{[tx;datum] ... 0b };` / combinator /
    exportValidator) this artifact uses.

## 1. Provenance and license (class 5 — PASS)

Header (`CU-146-...karda:1-12`): all twelve A1 fields present and correct —
unit-id ✓ (matches ask), corpus-row CC-0146 ✓, repo
`IntersectMBO/plutus-apps` ✓, commit `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a` ✓
(file exists at the pinned path), source-path ✓, source-sha256 ✓ (check 2),
license Apache-2.0 ✓ (check 12; matches the corpus row), purpose spending ✓
(§2 P1), base-commit ✓ (matches ask), date 2026-09-28 ✓ (matches SOURCE.md:12,
VERIFICATION.md:3 and coverage.jsonl), lane `w4-cu-0146-karda` ✓ (matches
coverage.jsonl, check 11; unit-based convention per KRD-19(2), same shape as
accepted `w2-cu-0135-karda`/`w2-cu-0149-karda`), reviewer `queued (a senior
review is pending; you never self-accept)` ✓ — correct for a round-1 artifact
(KRD-19(1); the ask's rule). A8 license hygiene clean (Apache-2.0; no
GPL/AGPL anywhere in the unit).

## 2. Fidelity (class 1 — PASS)

I read the pinned source in full (check 3) and traced every policy-bearing
element of the on-chain subject:

- **P1 — subject and purpose.** The file's only authored on-chain artifact is
  the SM state-machine spending validator: `transition` :89-94 ✓ (signature
  :89, body :90-94), `machine` :97-100 ✓, `mkValidator` :103-104 ✓ (pragma
  :102), `typedValidator` :106-111 ✓ (incl. `wrap` :110-111 — the artifact's
  boundary note cites `Scripts.mkUntypedValidator :111`,
  `V2.mkTypedValidator :106-107` ✓). Purpose `spending` is correct:
  `SM.mkValidator` produces the validator that spends the machine's state
  UTxO. No purpose swap; no other on-chain subject exists.
- **P2 — datum and redeemer.** `PingPongState = Pinged | Ponged | Stopped`
  :53 ✓ (all-nullary three-constructor sum, declaration order as stated);
  `Input = Ping | Pong | Stop` :62 ✓. Header :36-38 states both exactly.
- **P3 — transition table.** Header :43-52 and body comment :130-137 restate
  all four arms faithfully: `(_, Stop)` :91 → Stopped with
  `stateValue=mempty` ✓; `(Pinged, Pong)` :92 → Ponged, value preserved ✓;
  `(Ponged, Ping)` :93 → Pinged, value preserved ✓; `_ -> Nothing` :94 ✓ —
  including the consequence the artifact draws (a Stopped UTxO is never
  spendable again, `isFinal` :99-100 ✓). All arms' constraints are `mempty`
  :91-93 ✓ (header :53).
- **P4 — library machinery boundary.** The relock
  (`mustPayToTheScriptWithInlineDatum`), the S3 final-zero-value check, S4
  constraint check, S5 and S6 are the library's `mkValidator` machinery —
  every line cite verified exact (check 8): S3 :130, S4 :131, relock :137,
  S5 :139, S6 :140, range :117-140 ✓. Correctly attributed to the combinator
  boundary, not silently dropped.
- **P5 — no thread token / no minting policy / no parameters.**
  `SM.mkStateMachine Nothing` :98 ✓; `smCheck = \_ _ _ -> True` and
  `smThreadToken` default at OnChain.hs:85-94 ✓;
  `threadTokenValueInner Nothing = const mempty` at OnChain.hs:75 ✓;
  `checkThreadToken Nothing _ _ _ = True` verified in the pinned file
  (ThreadToken.hs:99 — the header's :81 pointer is imprecise, §8 O1; the
  fact is true). No minting policy ships in the file, so no dual-purpose
  disclosure is owed — correct. No validator parameter exists to relocate
  (KRD-19(3) n/a; nothing fabricated, KRD-12 — the artifact's only literal
  is `0b`).
- **P6 — off-chain machinery dropped, recorded not silenced.** Endpoints
  initialise/ping/pong/stop/wait (:119-120, :139-140, :145-146, :148-149,
  :156-163 ✓), the run driver (:122-134 ✓) and wrappers (:122-152 ✓),
  runWaitForUpdate (:151-152 ✓), combined (:154-163 ✓), simplePingPong
  (:176-181 ✓), simplePingPongAuto (:165-174 ✓), 1-lovelace (:120 ✓) and
  2-lovelace (:168 ✓) seeding — all present in the source at exactly the
  cited lines, all recorded as unrepresentable off-chain host code in header
  :113-121 and LIMITATIONS.md (karda section). Honest.
- **P7 — no signer/validity condition.** Verified from my full read: the
  transition touches neither signatories nor validity range — the artifact's
  "(:89-94, verified by search)" claim is corroborated; consequently there is
  no spellable redeemer-blind guard, and fail-closed is the correct posture.
- **P8 — net acceptance relation.** "Strictly stronger — rejects every
  transaction" (header :94-96; LIMITATIONS karda). True of a constant-`0b`
  body, and correctly stated per KRD-17's mandatory sentence. The gap is
  recorded, not silenced: this is the KRD-17(b) posture (accepting would
  authorize unverified state transitions), explicitly permitted as "reject-all
  as a policy lambda that never admits".

## 3. Surface legality (class 2 — PASS)

Every form is sanctioned by the locked fixture, the Phase 8 authority and the
style guide, matching the accepted CU-135/CU-149 shape line for line:

- Slash-comment header, one `/` per line — KRD-02, fixture:1 shape ✓; no
  percent comments, no pre-lock `plutus: v3`/`ctx: ScriptContext` preamble —
  KRD-01 one-layer ✓.
- `imports:`PlutusV3`PingPongStateV1;` (:123) — the fixture:2 form;
  top-level `imports:` is a frozen extension (authority line 1268) ✓.
- `pingPongLogic:{[tx;datum] ... };` (:129-139) — the fixture:3-7 lambda
  shape, checked-values-only purity (KRD-04); final atom `0b` (:138) —
  "0b rejects" (authority line 941); constant reject-all is the sanctioned
  KRD-17 posture ✓. No hand-decode, no `cast`/`constrTag`/`unwrapJust`, no
  non-Boolean result.
- `compiledValidator:PlutusV3.spendingValidator[PingPongStateV1.PingPongState;
  pingPongLogic];` (:143-146) — fixture:10-13 form, qualified datum reference
  (KRD-14) ✓.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:149) —
  fixture:16 two-argument registration, KRD-05 ✓.
- No invented syntax; no dossier algebra (KRD-13); no pre-lock vocabulary
  (`require_always_accept`, `on Tag:`, traversal views, `tx`mint`` — none
  occur); pure ASCII (check 9); no cross-language leakage; no minting-form /
  v3-pragma composition (the W4 minting hazard does not apply — pure spending
  shell).
- The lane-coined datum module `PingPongStateV1`: I verified no on-disk
  installed module set exists at this base commit (repo-wide search: the only
  `imports:` outside corpus artifacts is the locked fixture's own, and
  `VestingDatumV1` itself resolves from nothing on disk either) — i.e. the
  artifact's module reference is exactly as resolvable as the locked
  fixture's, which is the accepted-pending-route posture by design. This is
  the accepted campaign convention (CU-006/CU-135/CU-149 `AuctionStateV1`,
  same-wave CU-142 `GameStateV1`), and LIMITATIONS karda uncertainty 1
  discloses the integration-gate re-verification. Not a deviation; not a
  finding.

## 4. Idiomaticity (class 3 — PASS)

The artifact reads exactly like the accepted CU-135/CU-149 pattern: identical
comment scaffolding over the policy ("Pure business logic receives checked
TxInfo and X values. / Every source obligation is stated in the mapping
comments above; / none is enforceable soundly on this surface, so the body
admits / nothing."), the fixture's own combinator/export comments verbatim,
lowerCamelCase bindings `pingPongLogic`/`compiledValidator` (KRD-11), module
named for the source's own datum type (`PingPongStateV1.PingPongState`, like
`AuctionStateV1.AuctionState`). No non-idiomatic-but-legal construct found; no
rewrite suggestions owed.

## 5. Honesty (class 4 — PASS)

Every testable claim in the karda material was audited (checks 1-13): both
sha256 pins reproduce; every PingPong.hs line cite in the header and body is
exact (P1-P6 above); every OnChain.hs cite is exact (check 8); the LIMITATIONS
karda section's net-relation sentence, posture choice (KRD-17(b)), gap list
(KRD-15(4)/(5)/(6), KRD-19(3), KRD-12) and no-dual-purpose claim all verify
against the source and the pinned library. LIMITATIONS.md exists with a
substantive karda section (A10). One citation imprecision found (O1 below) —
a wrong line pointer to a fact that is true and verified 18 lines away in the
same file; the sibling pascard section of the same controller-assembled
LIMITATIONS.md cites the correct :99. It overstates nothing material, changes
no policy conclusion, and is not fabricated data; it is recorded as a
non-blocking observation in line with the accepted CU-135 review's treatment
of its O1. VERIFICATION.md's karda row is genuine and reproduces exactly
(check 5). Not the author; self-report never consulted.

## 6. Parse evidence (class 6 — PASS; A6 confirmed)

`VERIFICATION.md:35-40` records the command
(`dune exec karda -- check <artifact>`, executed via
`_build/install/default/bin/karda`, snapshot copy), exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. I reproduced
the gate myself on the ask's exact command shape (check 5): exit 1,
`karda syntax line 1, column 1-line 1, column 1: unexpected character` —
byte-identical. The control run on the locked fixture (check 6) fails
identically, confirming the rejection is the pre-lock route baseline
(style guide §Verification note; HARNESS.md §Baseline route evidence), i.e.
evidence, not a defect. A6 determination: (a) every locked-surface form the
artifact uses is authority-sanctioned (§3), and (b) the parse failure is
reproduced and logged — **a6_confirmed = true**, so the artifact qualifies
for accepted-pending-route recording.

## 7. What I did NOT check

- I did not run `dune build`/`make` (forbidden by the ask); the parse gate
  used the prebuilt `_build/install/default/bin/karda` as-is. Had it been
  missing or stale I would have recorded that; it ran.
- I did not execute the artifact's compiled output or any corpus code
  (forbidden). No UPLC-level validation was performed or claimed.
- I did not review the four sibling-language artifacts of this unit (cabol,
  pascard, adabasic, cardalog) except where the shared LIMITATIONS.md touches
  the karda claims; their reviews are separate cells.
- I did not verify the wave integration gate's module resolution for
  `PingPongStateV1` (deferred by design; nothing to run at this base commit).
- The Qwen/Astra-era dossier conventions and the migration ledger were not
  consulted beyond what is cited above.

## 8. Non-blocking observations for the controller (no artifact change required)

- **O1 — ThreadToken.hs line pointer drift (honesty precision).** Header
  :31-32 cites `checkThreadToken Nothing _ _ _ = True` at
  `StateMachine/ThreadToken.hs:81`; LIMITATIONS karda (:55, :59) repeats
  `ThreadToken.hs:81` and uncertainty 3 claims the citation was "verified
  locally this session". The equation is actually at ThreadToken.hs **:99**
  (`grep -n` on the pinned file); line 81 is the `checkThreadTokenInner ::`
  signature. The cited fact is true (I verified it), the policy conclusion
  (no thread-token check when the slot is Nothing) is unaffected, and the
  pascard section of the same LIMITATIONS.md carries the correct :99 — so
  this is pointer drift, not fabrication. If the controller prefers a clean
  evidence trail, the one-token fix is `:81` → `:99` at header line 32 and
  LIMITATIONS karda lines 55/59; it does not warrant a revise lane.
- **O2 — CU-142 cited as "precedent".** Header :25/:69-70 and LIMITATIONS
  karda :48 cite CU-142 (game state machine) alongside CU-135/CU-138/CU-149
  as same-family precedent. Per `review-log.jsonl`, CU-135 (W2-r1 ACCEPT),
  CU-149 (W2-r1 ACCEPT) and CU-138 (W2-r1 REVISE → W2-r2 ACCEPT) are accepted
  prior-wave precedent; CU-142 is a same-wave W4 artifact under parallel
  review and is not yet accepted. The substantive claims do not rest on
  CU-142 (each is independently grounded in KRD-15(4)/(5)/(6), KRD-17(b) and
  the accepted three), and there is no deviation from accepted precedent, so
  this is cosmetic over-inclusion only.

## 9. Verdict

All six rubric classes pass with zero blocking findings; the two observations
above are recorded for the controller and require no artifact change.
**ACCEPT**, **a6_confirmed = true** — the controller may record the artifact
**accepted-pending-route** (route rejects the locked surface at the base
commit; parse failure reproduced and logged), per rubric §5 and the ask's
verdict law.
