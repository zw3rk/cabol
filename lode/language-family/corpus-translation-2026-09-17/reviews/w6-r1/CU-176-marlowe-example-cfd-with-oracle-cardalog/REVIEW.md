# REVIEW — CU-176-marlowe-example-cfd-with-oracle x cardalog (W6 round 1)

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true and the route rejects)
- **Reviewer:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution direction
  (CLAUDE.md), after the Kimi allowance was exhausted; date 2026-09-30.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present:
  `git log --oneline -1 2c2700dc…` → "review(stage0): accept finite R4 exit correction").
- **Campaign plan:** T-21 W6 review round 1. Rubric:
  `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (sha256
  `cf881b7ab16eff899fd076fdf27b63237df6f38fbc9badb59a8158daa096cc45`, recomputed this
  session).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.clog`
  — sha256 `1b400ab2a46d09dd39ee7c8d3ba77e41579ce5bfa844ad7a87569942b6eefc6d`,
  recomputed this session (`shasum -a 256`), matches the ask.
- **Corpus source of record:** repo `marlowe-lang/marlowe-cardano`, commit
  `99f432d8ef9dbd1b52b7fa089254de15913b490f`, path
  `marlowe-cli/test/inline/role-based/cli/contract-for-differences-with-oracle.yaml`.
  Read IN FULL this session (345 lines); sha256 recomputed
  `b9d709ddef4d11ed03f0fed5e66951ec918f167cc66d2a321eb7d295776ce956`, matches the ask.
  Environment note: the corpus stores the repo under the 12-char short pin directory
  `99f432d8ef9d`, not the 40-char pin directory of the ask's path — the file at the
  short-pin path is the pinned source and hashes to the expected value.
- **Style authorities applied:** `sections/cardalog.md` (CLG-01..CLG-19; sha256
  `f1a90c6ba75cfc1082bcd9b159b37f45e9715143d7c4fc3dbb587eb0686719a7`), byte-locked
  fixture `test/family/locked_fc01/family_vesting_claim.clog` (sha256
  `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` — matches the
  style guide's recorded lock), FC05/FC06 canonical dispatch examples, pinned Marlowe
  V1 semantics at the row pin.

Bias control honored: the translator's self-report was not requested or reconstructed;
the controller-assembled SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited
claim-by-claim against reality and credited as proof of nothing — every load-bearing
fact below was re-derived in this session.

---

## Six rubric classes

### 1. Fidelity — PASS (no blocking finding)

The W6 row is a Marlowe contract definition (a marlowe-cli `Initialize` source block
inside a test-driver yaml), so per the ask fidelity is judged against the pinned
Marlowe V1 semantics the artifact cites and the unit's declared subject selection
(CLG-18). Both were independently verified:

- **Subject selection (CLG-18)** — the artifact translates the embedded Marlowe contract
  (source yaml :40-191) as the on-chain policy and records the driver choreography
  (wallets :5-21, mint :25-32, Initialize :36-39, four Prepare/AutoRun applies, Withdraw
  ops :323/:335, CheckBalance narrations) as off-chain with no locked-surface
  counterpart. This matches the W6 model-translation track labelling I verified in
  `corpus-idiomatic/cardano-2026-08-29/units.jsonl` row 176 (reason field ends
  "W6 model-translation track") and in `waves/W6-selection.md:23-25` ("the source is
  the Marlowe contract definition, not raw Plutus"). Same subject as the CU-171
  cardalog sibling header (read this session). Purpose `spending` is correct and not
  swapped: the contract is applied by spending the contract UTxO; the Mint op defines
  no minting policy (test-driver one-time mint), so no minting leg exists — recorded,
  correct.
- **All six timeout constants** are present and correctly mapped. I verified each
  against the yaml and the pinned `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs`
  (grep-verified line numbers): case-applicability fences strict `<` over
  `tx_validity_start/2` — `From < 1929587625000` (artifact :470, stage-1 timeout
  yaml :190), `From < 1961123625000` (:490, yaml :188), `From < 2024195625000`
  (:513, yaml :186), `From < 2087267625000` (:536, yaml :184) — matching the
  semantics rule `if endTime < timeout` (Semantics.hs:623, verified); window-open
  gates inclusive `>=` — `From >= 1645590825000` (:512, yaml :75) and
  `From >= 1645590885000` (:535, yaml :88) — matching the wait-takeover rule
  `if timeout <= startTime` (Semantics.hs:627, verified). The `>=` spelling is
  fixture-attested (`family_vesting_claim.clog:20`). The second-price gate's
  subsumption of the first window is arithmetically sound (1645590825000 <
  1645590885000 and both waits precede the second choice on that path).
- **State model** — the four input-reachable whens map to Constr 0-3 in evaluation
  order (datum atoms `cfd_oracle_state_awaiting_{party_margin,counterparty_margin,
  first_price,second_price}`); the two `when []` waits (:74-75, :87-88) are correctly
  NOT states: an input applied against an empty case list raises ApplyNoMatchError
  (`applyCases _ _ _ [] = ApplyNoMatchError`, Semantics.hs:733; `applyInput` on a
  When dispatches to applyCases, non-when → ApplyNoMatchError, :737-738 — both
  verified). The waits render as the window gates above. No close constructor is
  invented (close ends the contract; the state datum ceases to exist).
- **Deposit legs** — amounts 20000000 (:44-45) and 30000000 (:47-48), own-role
  accounts, role-token parties, and the interpreter's EQUAL match on
  account/party/token/amount (Semantics.hs:684-685, verified) are all narrated with
  exact source lines; the amounts are recorded as unverifiable on this surface (no
  input-value read) and ride the clauseless carriers — recorded gaps, not silent
  simplification.
- **Choice legs** — choice ids "ADA/USD"/"USD/ADA", bounds [0, 100000000000]
  (:80-81, :93-94), oracle role ownership, and the choId/inBounds match
  (Semantics.hs:695-696, verified) are narrated; the chosen number has no redeemer
  payload channel on this surface — recorded (CLG-15), and the driver's scenario
  prices 1200000 (:281) / 700000 (:305) are correctly identified as test inputs, not
  contract constants, and are not instantiated.
- **Settlement** (:100-183) — the full derivation (Value in second window = ADA asset
  × ADA/USD × USD/ADA ÷ 1000000000000), the gt/lt/equal three-way branch, the
  let-bound differences, the min caps at 30000000/20000000, both pay directions
  between role accounts, and the closes are narrated with exact source lines and
  declared unexpressible end to end with reasons (no ground operands without a value
  channel; multiply/divide over choice values unattested, CLG-15; role-account ledger
  moves have no tx-output counterpart; `tx_output/2` is pkh-keyed and roles have no
  pkh — amount-only partial match declined per the CU-123/135/145 precedent). The
  interpreter's partial-pay/non-positive-pay behaviour is cited exactly:
  Pay arm :599, amountToPay :600, guard `amountToPay <= 0` :601,
  ReduceNonPositivePay :603, `min balance amountToPay` :607, ReducePartialPay :612 —
  every one grep-verified at the pinned commit.
- **Scenario arithmetic recomputed by me:** 100000000 × 1200000 × 700000 ÷ 10^12 =
  84000000; 100000000 > 84000000 → decrease branch; decrease 16000000 < 30000000 cap →
  16000000 from counterparty to party; party redeems 20 + 16 = 36 ADA (driver :321,
  :327-331), counterparty 30 − 16 = 14 ADA (:333, :339-343). The header's trace is
  arithmetically correct and is presented as narration, not as a modeled check.
- **Role authorization gap** — recorded honestly; the `tx_signer` relocation is
  declined as a trust-model change (the yaml defines no signer fields; parties are
  role tokens), consistent with the CU-169/170/171 cardalog reasoning.
- **Net acceptance relation** — "stronger than the source": I verified all four entry
  clauses call at least one of the eight declared carriers, and none of the eight
  carriers has a defining clause (grep: zero carrier clause heads) — so no clause can
  succeed and the validator rejects every context, including the four driver-exercised
  applies. Fail-closed is CLG-17(b) and the drain rationale in the header (accepting
  on head+tag+fences alone would let any tx spend the contract UTxO without the
  role-authorized action, custody movement, or relock) is sound.

### 2. Surface legality — PASS (no blocking finding)

- Locked fixture skeleton in exact order: `module/2` (name = unit's lowercase snake
  identifier) → `use_module(cardano_plutus_v3)` → `use_module(cfd_oracle_state_v1)` →
  `plutus(v3)` → `export_validator(cfd_oracle_spend/1)` (artifact :363-368 vs fixture
  :1-6). No invented directives (no `import/include/uses/purpose`). No
  `traversal_bound/2` — justified and correct: no reachable `tx_signer/2` or other
  enumerating goal exists in the artifact (verified by read), and an unused bound is a
  located error (LD-D2).
- LD-D3 Prolog-shaped directives (`:- predicate/1`, `:- argument/4`,
  `:- determinism/2`) — authority-sanctioned supplemental forms (CLG-12), byte-shape
  identical to the accepted W4 precedent CU-145 cardalog (accepted-pending-route,
  a6_confirmed, W4-r1 REVIEW.md read this session), including the tag-test
  `integer, in` + `semidet` and selector `integer, out` + `semidet` modes and the
  carrier `tx_info, in` + `semidet` mode (the type name `tx_info` is the style guide's
  own CLG-12 example).
- Tag facts + `selected_*` selectors over `tx_redeemer_constr/1` — the FC05 dispatch
  idiom (CLG-08/CLG-09; `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`,
  read this session). Clause heads: nested `script_context(TxInfo, _Redeemer,
  spending_script(_TxOutRef, just(<datum>)))` — the CLG-04 fixture form; 0-ary datum
  atom inside `just/1` is the accepted CU-145 precedent shape
  (`just(multisig_state_holding)`, CU-145 .clog:262). Named underscore ignores used
  once per clause (CLG-05; clause-scoped, no cross-clause sharing).
- `tx_validity_start(TxInfo, From)` + one comparison after grounding (CLG-07); only
  `tx_validity_start/2` is used — the single attested validity view.
- Sweeps run this session (all clean): no cut `!`, `->`, `;`, `\+`, `not/1`, `once/1`,
  `findall/3`, `forall/2`, `bagof/3`, `setof/3`, `assert/1`, `retract/1`, `call/1`,
  `=..` in code; no Mercury `pred … is` declarations; no m8-narrowing `datum/2`/
  `script/2`; no `/* */`, `#`, or `--` comments (percent comments only, CLG-01); no
  non-ASCII bytes; file ends with a final period.
- Lane-declared datum module `cfd_oracle_state_v1` — per the CLG-15 table, product
  schema modules are locked-surface imports not yet resolvable products at the base
  commit → A6 accepted-pending-route; the module name is deliberately distinct from
  the siblings' (zcb/escrow/cfd `_state_v1`), which is correct (different source
  datums).
- Route behaviour is not the legality test (per the ask): the artifact is rejected by
  today's pre-lock route exactly at the locked module form (see class 6) — the same
  character class (`[` of the module export list) that rejects the byte-locked
  fixture itself. That is A6 evidence, not a defect.

### 3. Idiomaticity — PASS (quality; one non-blocking observation)

Reads like the canonical FC05 dispatch family composed with the locked fixture head:
directives → tag facts → selectors → one clause per leg, percent-comment legs each
opening with the source span and the fence/gate it spells. Predicates policy-descriptive
snake_case (`party_margin_deposited`, `settlement_paid_and_closed`), variables uppercase
with meaning (`TxInfo`, `From`, `Action`); `Action` bound-once by the selector mirrors
FC05 `dispatch.clog:22`. Conventions are consistent with the accepted CU-145 (W4) and
the same-family CU-171 W6 sibling; no deviation from an accepted precedent without
recorded justification was found.

Non-blocking observation (finding 2 below): the controller-assembled LIMITATIONS.md
cardalog section does not repeat the CLG-12/LD-D3 supplemental-form note that
CU-145's lane-written LIMITATIONS carried; the note IS in the artifact header
(:351-353) and the W6 header-carried convention is itself declared in the assembled
LIMITATIONS ("all disclosures carried in the % header per W6 sibling convention";
CU-171's assembled section has the same shape). No rewrite demanded — the controller
may add one reconciling line.

### 4. Honesty — PASS (no blocking finding)

Every auditable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was checked
against reality; none credited as proof:

- Artifact and source sha256 claims: recomputed, both match (see checks).
- "Four fail-closed legs … route the inexpressible checks through no-clause carriers;
  net acceptance relation stronger than the source" (SOURCE.md cardalog): verified —
  4 entry clauses, 8 clauseless carriers, reject-everything consequence confirmed.
- LIMITATIONS cardalog gaps (no token-custody relation; no redeeder payload channel /
  value-of-choice / arithmetic; no input-value read; no own-output relation; datum
  module lane-declared; no close tag invented): each independently confirmed against
  the artifact and the style guide's CLG-15 surface inventory.
- Every Semantics.hs citation in the header grep-verified exact at the pinned commit
  (:623, :627, :630, :599, :600, :601, :603, :607, :612, :684-685, :695-696, :733,
  :737-738). The header's per-leg source-line citations were spot-checked against the
  yaml line-by-line (token pairs :56-58/:68-70/:141-143/:174-176, margins, timeouts,
  choice spans, Prepare inputs, Withdraw and CheckBalance narrations, the line-34
  "downloaded from Marlowe Playground" comment) — all accurate.
- The registry/plan citations verify: units.jsonl row 176 reason carries
  "W6 model-translation track"; W6-selection.md:23-25 carries the quoted sentence.
- VERIFICATION.md's cardalog diagnostic (`…clog:3`) is a genuine-but-truncated record:
  the recorded line is exactly 200 bytes and is a character-for-character prefix of
  the diagnostic I reproduced (`…clog:363:50-363:50: invalid character '['` — the cut
  lands mid-number). Exit code and error id reproduce exactly. Truncation artifact of
  the controller's gate recording, not fabricated data (finding 1 below).
- The lane-uncertainty note "no CU-176 sibling-language files existed to cross-check"
  was a statement about lane time; the unit now carries all five language files
  (controller assembled after) — not a false current-state claim.

### 5. License / provenance — PASS (no blocking finding)

Artifact header carries the complete A1 block: unit id, corpus row CC-0176, repo
`marlowe-lang/marlowe-cardano`, full 40-char pin, source path, source sha256
(independently recomputed and matching), license Apache-2.0 (permissive — no
GPL/AGPL hygiene issue; registry row records Apache-2.0 with LICENSE+COPYING+NOTICE),
base commit 2c2700dc… (verified present in git), date 2026-09-30, lane
`w6-cu-176-cardalog` (unit-based form per CLG-19.2), purpose `spending`. Reviewer
field reads `queued` — correct for a first-round artifact not previously through
review (CLG-19.1). SOURCE.md mirrors every field.

### 6. Parse evidence — PASS (one non-blocking recording observation)

VERIFICATION.md records the mechanical gate: command
`dune exec cardalog -- check <artifact>` (via `_build/install/default/bin/cardalog`),
exit 1, mechanical state parse-rejected-route-prelock, first diagnostic line
`cardalog check: CLOG-LC2-E-PARSE: <path>:3`. Reproduced by me this session from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-176-marlowe-example-cfd-with-oracle/CU-176-marlowe-example-cfd-with-oracle.clog:363:50-363:50: invalid character '['
exit=1
```

The failure is at artifact line 363 column 50 — the `[` of the module export list
`[cfd_oracle_spend/1]`, i.e. exactly the locked module form, the same rejection
character the byte-locked fixture itself suffers (`:1:33-1:33: invalid character '['`
per the style guide's read-first item 1). The recorded `:3` is the 200-byte
truncation of this very line (byte-measured this session; the cut lands inside
`:363`). Exit, error id, and path reproduce identically → the gate data is genuine,
the failure is logged, and A6(b) is satisfied.

---

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned: the module/use_module/plutus/export_validator skeleton and
nested `script_context` head are the byte-locked fixture's (hash re-verified against
the style guide's recorded lock); LD-D3 directives, tag-fact dispatch, and the
clauseless-carrier posture are authority-sanctioned (CLG-08/09/12/17) and
shape-identical to the accepted CU-145 precedent; `tx_validity_start/2` with the
fixture-attested `>=` (and `<`) comparisons is CLG-07; the lane-declared datum module
is the CLG-15 A6 case. (b) The parse failure is reproduced this session (exit 1,
CLOG-LC2-E-PARSE at the module `[`) and is logged in VERIFICATION.md. Per the verdict
law, the artifact may be recorded **accepted-pending-route**.

## Findings

1. **[non-blocking, controller tooling] VERIFICATION.md cardalog diagnostic is
   truncated at 200 bytes.** The recorded first line ends `…CU-176-marlowe-example-cfd-with-oracle.clog:3`;
   the genuine diagnostic continues `363:50-363:50: invalid character '['`
   (byte-measured: recorded = 200 chars exactly, cut mid-number; my reproduction above).
   Exit, error id, and path are genuine and reproduce. Recommendation: the controller's
   gate should record the full first diagnostic line (or truncate on a character
   boundary after the location) so the location survives. No artifact change needed.
2. **[non-blocking, recording placement] CLG-12 note lives in the artifact header, not
   the assembled LIMITATIONS.md.** CLG-12 asks that the LD-D3 supplemental-form usage
   be noted in LIMITATIONS.md; the artifact header carries it (:351-353, "CLG-12:
   authority-sanctioned supplemental, not fixture-attested") and the W6 convention of
   header-carried disclosures is itself declared in the unit's LIMITATIONS.md
   cardalog section, matching the CU-171 sibling. The controller may add one
   reconciling line when assembling; no artifact change demanded.
3. **[environment note] Corpus source path pin-directory mismatch.** The ask's path
   with the 40-char pin directory does not exist; the corpus stores the repo under
   the short pin `99f432d8ef9d`. The file there hashes to the expected
   `b9d709dd…ce956`. No defect in the artifact or records.

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `1b400ab2a46d09dd39ee7c8d3ba77e41579ce5bfa844ad7a87569942b6eefc6d` (matches ask).
2. `shasum -a 256` corpus source (short-pin path) → `b9d709ddef4d11ed03f0fed5e66951ec918f167cc66d2a321eb7d295776ce956` (matches ask); source read IN FULL (345 lines).
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1, `CLOG-LC2-E-PARSE: <path>:363:50-363:50: invalid character '['` (full reproduction above).
4. Byte-length measurement of the recorded vs reproduced diagnostic (200 chars → truncation identified).
5. `grep -n` over the pinned `Semantics.hs` for every cited span (:599-:612, :623, :627, :630, :684-685, :695-696, :733, :737-738) — all exact.
6. Scenario settlement arithmetic recomputed independently (84000000 / 16000000 / 36 ADA / 14 ADA).
7. Forbidden-construct sweep (`!`, `->`, `;`, `\+`, `not/1`, `once/1`, `findall/3`, `forall/2`, `bagof/3`, `setof/3`, `assert/1`, `retract/1`, `call/1`, `=..`) — none in code.
8. Mercury / old-register / foreign-directive sweep (`pred … is`, `datum/2`, `script/2`, `:- import|include|uses|purpose`) — none.
9. Comment-form sweep (`/*`, `#`, `--` leading) — none; percent-only. Non-ASCII sweep — clean (0 lines).
10. Carrier clause audit — 8 declared carriers, 0 defining clauses; 4 entry clauses for `cfd_oracle_spend/1`; final period present.
11. `units.jsonl` row 176 reason field ("W6 model-translation track") and `waves/W6-selection.md:14-25` quote verified.
12. Rubric / fixture / style-guide hashes recomputed (cf881b7a…, a806be07…, f1a90c6b…); base commit presence verified via `git log`.
13. Precedent cross-checks: CU-171 cardalog header + assembled LIMITATIONS (same W6 conventions), CU-145 cardalog (accepted W4-r1, a6_confirmed) for LD-D3 directives, `just(<0-ary datum atom>)` head shape, and clauseless-carrier framing; FC05 `dispatch.clog` read for the selector idiom.

## What I did NOT check

- No dune/make builds (forbidden by the ask); the prebuilt
  `_build/install/default/bin/cardalog` route binary was used as-is (it existed and
  ran; no stale-executable finding arose).
- The unit's other four language artifacts (.cabol/.pascard/.abas/.karda) — out of
  scope for this cardalog cell.
- The lane's in-session process claims ("read this session") are unverifiable as
  process; only their verifiable outputs (citations, hashes, conventions) were
  audited, and those all check out.
- CU-142/CU-123/CU-135/CU-204/CU-212 precedent contents were confirmed to exist as
  review dossiers (and CU-145's shape read in full) but were not re-litigated
  line-by-line; their acceptance states are taken from the dossier headers read this
  session.
- The Marlowe datum/module resolvability at the base commit (schema products are
  declared non-resolvable by the campaign's own CLG-15 table; taken as the A6
  pending-route basis, not re-derived).
