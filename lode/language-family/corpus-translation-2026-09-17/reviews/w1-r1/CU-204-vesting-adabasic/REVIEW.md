# VERDICT: ACCEPT — CU-204-vesting × adabasic (W1 round 1, T-14/T-21)

Record as **`accepted-pending-route`** (rubric §5; plan A6; HARNESS "Surface-baseline
caveat"): **a6_confirmed: true**.

Zero blocking findings in all six rubric classes. Six advisory notes (N-1…N-6) are
controller-integration / style-guide-maintenance items, not artifact defects; none
requires a revise round, and none changes a byte of the artifact's policy. The sole
parse rejection is the fixture-sanctioned locked `TARGET PlutusV3` form — the *locked
exemplar itself* draws the identical diagnostic through the same route (§6), reproduced
by me byte-identically to `VERIFICATION.md:14`.

---

## 0. Reviewer identity

- Model: **qwen3.8-max** (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning **xhigh**.
- Date: **2026-09-22** (review session executed 2026-09-23 host-local).
- Campaign base commit (surface-baseline pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Repo HEAD at review time: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b` ("corpus-idiomatic:
  W1 authoring (T-19/T-12) — 120 artifacts across 24 units…"), branch
  `integration/corpus-idiomatic-translation-20260917`.
- Round: **W1 review round 1**. `coverage.jsonl` reads `"review": "queued (W1 round 1)"` for
  this cell; `review-log.jsonl` carries no prior entry for the adabasic artifact. First
  revise-round budget untouched.
- Bias control (plan §9): the translator's self-report was **not** requested, not read, and
  is not in the repo. `SOURCE.md` / `LIMITATIONS.md` were treated as *claims under audit*,
  credited as proof for nothing (§5 records each one and its independent disposition).
- Reviewer ≠ author: I did not author this artifact or any file under
  `examples/corpus-idiomatic/`. My only writes are this `REVIEW.md` and the sibling
  `SHA256SUMS`.
- Artifact bytes are unchanged by me: sha256 `32c703a601ba28081f53a9c13d557c670f301b5784c61415f4846d7812acc355`,
  matching both the ask and `coverage.jsonl`'s `artifact_sha256`.

---

## 1. Class 1 — Fidelity (blocking): **PASS**

Source of record, read in full and hash-verified by me (§6): `vesting.hl`, 35 lines,
sha256 `035686d8…` ✓. Complete source-element census — every element accounted for, none
silently dropped:

| # | Source element | Source ref | Artifact counterpart | Status |
|---|---|---|---|---|
| 1 | `spending vesting` (purpose) | `vesting.hl:1` | `' purpose: spending` (`.abas:8`) + `SPENDING CONTEXT Ctx` (`.abas:62`) | ✓ A9 preserved, not swapped |
| 2 | `struct Datum { creator: PubKeyHash; beneficiary: PubKeyHash; deadline: Time }` | `vesting.hl:3-7` | `DIM VestingState AS VestingDatum = Ctx.Datum` (`.abas:65`); fields `Creator`/`Beneficiary`/`Deadline` (`.abas:71,72,77,78`); shape declared at `.abas:50-55` | ✓ all three fields present |
| 3 | `enum Redeemer { Cancel; Claim }` | `vesting.hl:9-12` | `SELECT CASE REDEEMER` → `CASE Cancel` (`.abas:68`) / `CASE Claim` (`.abas:74`) | ✓ both variants, no third invented |
| 4 | `tx: Tx = context.tx` | `vesting.hl:15` | the bound `Ctx` (`.abas:62`) | ✓ |
| 5 | `now: Time = tx.time_range.start` | `vesting.hl:16` | `Ctx.ValidityStart` (`.abas:71,77`) | ✓ ABA-08/ABA-14 projection, cited at `.abas:23-24` |
| 6 | Cancel leg 1: `(now < datum.deadline).trace("VS1: ")` | `vesting.hl:21` | `REQUIRE Ctx.ValidityStart < VestingState.Deadline` (`.abas:71`) | ✓ operator `<` carried verbatim |
| 7 | Cancel leg 2: `tx.is_signed_by(datum.creator).trace("VS2: ")` | `vesting.hl:24` | `REQUIRE VestingState.Creator IN Ctx.Signers` (`.abas:72`) | ✓ ABA-15 typed membership |
| 8 | Claim leg 1: `(now > datum.deadline).trace("VS3: ")` | `vesting.hl:28` | `REQUIRE Ctx.ValidityStart > VestingState.Deadline` (`.abas:77`) | ✓ operator `>` carried verbatim |
| 9 | Claim leg 2: `tx.is_signed_by(datum.beneficiary).trace("VS4: ")` | `vesting.hl:31` | `REQUIRE VestingState.Beneficiary IN Ctx.Signers` (`.abas:78`) | ✓ |
| 10 | `&&` conjunction within each arm | `vesting.hl:21,24,28,31` | two sequential plain `REQUIRE`s per arm (`.abas:71-72`, `:77-78`) | ✓ conjunction = both-must-hold; ABA-10 one-REQUIRE-per-condition |
| 11 | `reducer.switch` totality (2 variants, no default) | `vesting.hl:18,33` | `CASE ELSE` → `REJECT "unsupported redeemer"` (`.abas:80-83`) | ✓ LD-A4 explicit totality; unreachable, disclosed `.abas:39-41`, `LIMITATIONS.md:14` |
| 12 | `.trace("VS1:"…"VS4:")` ×4 | `vesting.hl:21,24,28,31` | not translated | ✓ **verified non-policy** (§2), disclosed `.abas:37-39`, `LIMITATIONS.md:10` |

**Condition order is the source's own, not the fixture's.** The source puts the time fence
first and the signature second in both arms (`vesting.hl:21`→`24`, `28`→`31`); the artifact
preserves that (`.abas:71-72`, `:77-78`). The locked fixture does the *opposite* (signer at
`family_vesting_claim.abas:10`, deadline at `:11`). The artifact correctly followed ABA-10
("in policy order" = the source's) over the fixture's incidental ordering, and says so at
`.abas:18-20`. No finding.

**Policy-bearing literals:** the source contains none beyond the four `trace` prefix strings
(no key hashes, no addresses, no slot constants, no amounts). ABA-16 satisfied — every
identity is read from the decoded datum (`.abas:72,78`); nothing embedded.

**Boundary operators (the one place a fidelity break would hide).** Source spells strict `<`
(`vesting.hl:21`) and strict `>` (`vesting.hl:28`) *itself* — there is no time-fence helper
in this source to interpret. ABA-21's controlling principle is that the source decides the
reading and that "a fixture's own inclusive deadline (ABA-14's DO example) is not a license
to read every helper inclusively." The artifact carries `<`/`>` as written (`.abas:71,77`)
and explicitly records the deliberate divergence from the fixture's `>=`
(`family_vesting_claim.abas:11`) at `.abas:30-32` and `LIMITATIONS.md:12`. Correct call.
I verified the divergence is *required*, not merely permitted: inverting or widening either
operator would change the acceptance set.

**`Ctx.ValidityStart` vs Helios `time_range.start` — the one-tick question, resolved on the
pinned repo's own vendored compiler** (not assumed; this is the only place the header's
"neither weaker nor stronger" claim could fail):

- `__helios__timerange__start` is a **raw three-level field extraction** with no
  normalization — `vesting/src/helios.js:27327-27330`:
  `` `(self) -> { __helios__common__field_0(__helios__common__field_0(__helios__common__field_0(self))) }` ``.
  It never adds 1 ms to an open bound. LD-A3's `Ctx.ValidityStart` *does* (open finite `t` → `t+1`).
  So a divergence class exists in principle: a **finite OPEN lower bound**.
- That class is **empty for this source's transactions**. The pinned repo's own encoder
  `toValidTimeRangeData` (`vesting/src/helios.js:32715-32726`) writes the lower bound as
  `#firstValidSlot === null ? ConstrData(0,[]) : ConstrData(1,[IntData(slotToTime(...))])`
  paired with **`new ConstrData(1, []) // true`** — the closed flag is *hard-coded true*. No
  finite open bound is ever emitted. For every finite bound, Helios raw `t` and LD-A3 closed
  `t → t` agree **exactly**.
- **NegInf** (`ConstrData(0,[])`, i.e. no validity start): `__helios__common__field_0` is
  `headList(fields(self))` (`vesting/src/helios.js:24717-24720`), so extracting from an empty
  field list **errors** → the source script fails → source **rejects**. LD-A3: "Infinite and
  malformed lower bounds reject when the property is evaluated" → artifact **rejects**
  (`.abas:71`/`:77`). Agreement, not divergence.
- Reachability of NegInf: the pinned drivers set **no** validity range at all — verified,
  `LIMITATIONS.md:18`'s claim is true (§5). So the deployed behaviour is reject-on-both-sides.

Net: over every bound class the pinned repo can present, artifact ≡ source. The header's
"Neither weaker nor stronger" (`.abas:43-48`) **holds**. `LIMITATIONS.md:18`'s conditional
one-tick caveat is *over*-cautious rather than understated — it flags a class I verified
unreachable. That is the safe direction of error and is not a finding.

**No silent simplification; purpose never swapped.** The source is single-purpose `spending`;
no dual-purpose judgement was required, so the rubric's purpose-gap clause is not engaged.

---

## 2. Class 2 — Surface legality (blocking): **PASS**

Per the ask's instruction I judged A3 **by sanction, not by route acceptance**. Every
construct in the artifact, checked against the locked fixture, the Phase 8 authority, and
`sections/adabasic.md`:

| Artifact form | Line(s) | Sanction |
|---|---|---|
| `'` apostrophe comments (only comment form used) | `1-55, 63-64, 69-70, 75-76, 81-82` | ABA-02/ABA-18; LD-A3 ("comments start with apostrophe or REM"); fixture `:9` |
| `CONTRACT FamilyHeliosVesting` … `END CONTRACT` | `57, 86` | ABA-01; fixture `:1,15` |
| `TARGET PlutusV3` | `58` | ABA-03 DO; fixture `:2`. Pre-lock `TARGET Cardano.PlutusV3` is the DON'T |
| `USES VestingDatumV1` (one module, one line, no comma/semicolon) | `59` | ABA-03; fixture `:3`; LD-A3 "one module name per line" |
| `VALIDATOR Vesting` … `END VALIDATOR` | `61, 85` | ABA-04; fixture `:5,14` |
| `    SPENDING CONTEXT Ctx` (purpose-constrained context line, not name-encoded) | `62` | ABA-04; fixture `:6`; LD-A3 |
| `DIM VestingState AS VestingDatum = Ctx.Datum` (single typed decode) | `65` | ABA-07; fixture `:7`; LD-A3 general typed-local form |
| `SELECT CASE REDEEMER` / `CASE x` / `CASE ELSE` / `END SELECT` | `67,68,74,80,84` | ABA-12; **LD-A4 verbatim** — `phase8-action-ledger.json` action 13: "SELECT CASE keeps an explicit CASE ELSE when totality requires it. The compiler never manufactures a branch." |
| `REJECT "unsupported redeemer"` (quoted message) | `83` | ABA-06; **verbatim LD-A4's own message** in action 13's supplemental example |
| `REQUIRE <cond>` plain (no `ELSE`, no numeric code) | `71,72,77,78` | ABA-06/ABA-10; fixture `:10-11` |
| `ACCEPT` on every accepting path | `73, 79` | ABA-05; fixture `:13` |
| `Ctx.ValidityStart`, `Ctx.Signers` (the only two context projections used) | `71,72,77,78` | ABA-08; fixture `:10-11`. No invented field (`Ctx.Tx.*`, `Ctx.TimeRange`, …) |
| `VestingState.Creator/.Beneficiary/.Deadline` (field access via the decoded local) | `71,72,77,78` | ABA-09; fixture `:10-11` |
| `IN` typed membership | `72, 78` | ABA-15; fixture `:10`; LD-A3 |
| `>=`/`>`/`<` relational over PosixTime | `71, 77` | fixture exercises `>=` on this exact operand pair (`:11`); ABA-21 makes direction the source's call. See N-3 |

**No unsanctioned construct found.** I ran an explicit forbidden-form sweep (§6) over the
artifact for `WITH`, `MATCH`/`WHEN`, `IMPORT`, `CONST`, `FOR EACH`/`NEXT`/`WHILE`/`SUM`,
in-file `TYPE`/`ENUM`/`CHOICE`, `GOTO`, `TRANSACTION_*` builtins, `OUTPUT_PAID_TO`,
`VALUE_PAID_TO*`, `SHA2_256*`, `REQUIRE … ELSE`, `REM`, CABOL `*>`, Pascal `{…}`/`(*…*)`,
Prolog `%`: **zero matches** (exit 1). No cross-language leakage, no pseudo-imports, no
embedded UPLC (A7 ✓). ABA-19 ✓ — the artifact opens `TARGET PlutusV3` and uses only
fixture/authority forms throughout; no pre-lock/locked mixing.

Every ABA-20 gap construct is **absent**: no iteration, no in-file type declaration, no
constant or key-hash literal, no value/payment predicate, no crypto predicate, no boolean
`AND`/`OR` threshold logic, no functions/`PARAMETER`/`LET`/`RANGE`, no `_` line
continuation, no full-validity-interval access. This source needs none of them — which is
why `LIMITATIONS.md:9`'s "no capability gap" is accurate as to *policy* (the schema-module
dependency is a separate matter, disclosed and precedent-backed: N-4).

Layout (ABA-18): four-space indent per level — body at 4 (`.abas:62,65,67,84,85`), `CASE` at
8 (`:68,74,80`), arm bodies at 12 (`:71-73, 77-79, 83`). Verified **no tabs, no CR, no
trailing whitespace** (§6). One statement per line. Keywords UPPERCASE (ABA-17). This is
byte-for-byte the sibling convention: CU-005 `:34-54`, CU-017 `:37-66`, CU-021 `:50-74`,
CU-039 `:54-86` all indent `SELECT CASE`/`CASE`/`END SELECT` identically.

---

## 3. Class 3 — Idiomaticity (quality): **PASS**

It reads like the canonical example for the language. Concretely:

- Body is the ABA-10 linear-`REQUIRE` idiom, one condition per line, in policy order, with a
  short rationale comment per arm (`.abas:69-70`, `:75-76`) citing the exact source span and
  the source's own trace labels (`VS1/VS2`, `VS3/VS4`) — the fixture's own comment discipline
  (`family_vesting_claim.abas:9`) extended to a two-arm contract.
- Redeemer dispatch uses LD-A4's sanctioned `SELECT CASE`, with `CASE ELSE` kept explicit and
  justified by a comment (`.abas:81-82`) rather than silently absorbing a missing variant —
  exactly ABA-12's "don't use `CASE ELSE` to paper over a missing typed variant".
- Datum decoded once into a typed local (`.abas:63-65`), with the comment stating the
  fail-closed consequence ("a missing or malformed datum rejects here, before any policy
  statement runs") — LD-A3's "No partly decoded datum reaches the following policy statements"
  made visible in source, as CU-041's accepted bytes also do.
- Naming (ABA-17): `CONTRACT Family<Source><Phrase>` PascalCase (`FamilyHeliosVesting`, cf.
  accepted `FamilyOpshinVesting` at `CU-112-…abas:14`); one role validator name (`Vesting`,
  cf. CU-041's accepted `VALIDATOR Vesting`); short `Ctx`; PascalCase typed local
  (`VestingState`); PascalCase datum fields (`Creator`/`Beneficiary`/`Deadline`) — correctly
  *not* the source's snake_case (`creator`/`beneficiary`/`deadline`), which ABA-17 lists as a
  DON'T.

**No non-idiomatic-but-legal construct to cite.** Two shape choices I examined and cleared:

1. `VestingState` rather than a `…Datum`-suffixed local (`ClaimDatum`). ABA-17 requires a
   "PascalCase typed local", not a specific suffix; the name is disclosed as a no-ABI-effect
   house choice at `LIMITATIONS.md:15` per LD-A3. Not a finding.
2. A 42-line leading prose banner (`.abas:14-55`) between the A1 tokens and `CONTRACT`. I
   checked whether this violates ABA-02's "immediately before `CONTRACT`": it does not, and
   it is the established W1 shape — `reviewer:` at line 12 → `CONTRACT` at line 27 (CU-017),
   42 (CU-021), 44 (CU-039), 65 (CU-211), 23 (CU-154). CU-204's 57 sits inside that range.
   The whole leading block is apostrophe comments, and ABA-21 *requires* the boundary
   grounding to live in the artifact's records. Not a finding.

---

## 4. Class 4 — Honesty (blocking): **PASS**

No overstated fidelity claim, no missing limitation, no fabricated verification data. Every
testable claim in `SOURCE.md` / `LIMITATIONS.md` (adabasic section) and in the artifact
header was independently checked — none credited as proof. Dispositions in §5. Two points
deserve emphasis because they are where dishonesty would normally hide, and both came out
clean:

- **The strong claim survived verification.** `.abas:43-48` asserts an *exact* acceptance
  relation ("Neither weaker nor stronger"). That is the kind of claim that usually fails. I
  tried to break it via the one-tick open-bound class and could not: the pinned repo's own
  `toValidTimeRangeData` hard-codes the closed flag true (`helios.js:32720`) and its
  `field_0` errors on NegInf (`helios.js:24717-24720`), so both divergent classes are
  unreachable (§1). The claim is *earned*, and the LIMITATIONS entry errs conservative.
- **The lane did not launder an inapplicable citation.** ABA-21 instructs grounding boundary
  mappings in "the pinned corpus's own off-chain drivers", citing
  `vesting/offchain/meshjs/vesting.ts:217,219` and `vesting/offchain/pycardano/vesting.py:452,474`.
  **Those paths do not exist in CU-204's pin** — `vesting/offchain/` is absent; they belong to
  `cardano-foundation/cardano-templates` (CU-041/CU-005's repo). Copying them would have been
  the easy, plausible-looking, fabricated citation. The lane instead grounded the choice in
  the source's own literal operators (`.abas:25-28`, `LIMITATIONS.md:13`) and said plainly
  that this repo's builder sets no validity range — which I verified true. That is honest
  work under a mis-scoped authority (N-6).
- **Every source line citation in the artifact resolves.** I checked all of them:
  `vesting.hl:1` (`.abas:15`), `:16` (`:23`), `:21` (`:25`, `:70`), `:28` (`:26`, `:76`),
  `:9-12` (`:40`, `:82`), `:3-7` (`:54`), `:20-24` (`:70`), `:27-31` (`:76`), and
  `family_vesting_claim.abas:11` (`:32`). No mis-citation, no invented span.
- **`reviewer:` is correctly `queued`** (`.abas:12`), unfilled — ABA-24(1): lanes write
  `queued`, only the controller fills it after ACCEPT. This is round 1, so no reviewer id
  belongs there. Not self-accepted; `LIMITATIONS.md:18` states "Reviewer queued; never
  self-accepted", which matches the bytes.

No REJECT trigger. Nothing in the cell misdescribes the artifact.

---

## 5. Claim-by-claim audit of SOURCE.md / LIMITATIONS.md (credited as proof for nothing)

| Claim | Where | My independent check | Disposition |
|---|---|---|---|
| Corpus row CC-0204; title "Vesting"; category "Vesting / timelock"; wave W0-candidate; license MIT | `SOURCE.md:3-5,10` | `catalogue-map.jsonl` / `units.jsonl` row CC-0204: `"category": "Vesting / timelock"`, `"license": "MIT"`, `"title": "Vesting"`, `"unit_id": "CU-204-vesting"`, `"wave": "W0-candidate"` | **TRUE** ✓ |
| Repo `lley154/helios-examples`, commit `186166e1a8dff66b1ddc6a064bc28f322e57150d`, path `vesting/contracts/vesting.hl` | `SOURCE.md:6-8` | local pin dir is `…/lley154/helios-examples/186166e1a8df/` (12-char prefix of the stated 40-char commit); file exists and was read in full | **TRUE** ✓ |
| Source sha256 `035686d8…` | `SOURCE.md:9` | `shasum -a 256` → `035686d82cd54814b8d64a9101b3f4c2847661035d7eccb94a7e9919b54f0992` | **TRUE** ✓ (matches ask and ledger) |
| License MIT | `SOURCE.md:10` | `LICENSE:1-3` → "MIT License / Copyright (c) 2023 Context Solutions Inc." A8 ✓ — not GPL/AGPL, no user decision needed | **TRUE** ✓ |
| Base commit `2c2700dcc…` | `SOURCE.md:11`, `.abas:9` | matches the ask's stated pin and `coverage.jsonl` `baseline_pin` | **TRUE** ✓ |
| Artifact path per language (5 rows) | `SOURCE.md:19,25,31,37,43` | `ls` of the unit dir: all five artifacts present (`.abas`, `.cabol`, `.clog`, `.karda`, `.pascard`) | **TRUE** ✓ |
| "Provenance verified by lane: yes" (adabasic) | `SOURCE.md:21` | the lane's *act* is unverifiable by me; the underlying **fact** is verified (sha/commit/path/license all check out) | fact **TRUE**; act not attestable |
| Purpose (source) = spending | `SOURCE.md:20` | `vesting.hl:1` `spending vesting` | **TRUE** ✓ |
| Wave W1, T-19 selection at `waves/W1-selection.md` | `SOURCE.md:14` | `waves/W1-selection.md:68` row 13 = `CU-204-vesting` … lley154/helios-examples :: vesting/contracts/vesting.hl; `:86` lists CU-204 under "Timelock-bearing" | **TRUE** ✓ |
| No capability gap; both arms fully expressible; nothing dropped or tightened (rung a, ABA-22) | `LIMITATIONS.md:9` | §1 census + §2 gap sweep. Substance = "neither weaker nor stronger", which the header states verbatim at `.abas:47-48`. ABA-22's net-relation sentence is present in the records (see N-5 note on phrasing) | **TRUE** ✓ |
| `.trace("VS1..VS4")` are host-side debug, not on-chain policy; not translated | `LIMITATIONS.md:10` | `vesting/src/helios.js:25143-25155` — `__helios__bool__trace` = `__core__trace(prefix ++ show(self), self)`: **returns `self` unchanged**. Dropping all four cannot alter the acceptance relation | **TRUE** ✓ (verified in the pin's own vendored compiler) |
| `USES VestingDatumV1` is a campaign stand-in carrying a three-field Datum; name collides with the fixture's two-field module; CU-041 precedent | `LIMITATIONS.md:11` | installed shape per `phase8-action-ledger.json:324`: `VestingDatum: constrType[0; `beneficiary`deadline!(PubKeyHash; POSIXTime)]` — **two fields**. Repo-wide grep for `VestingDatumV1` returns only the fixture and the ledger: **no resolvable schema product at base**. CU-041's accepted bytes use the same per-unit three-field stand-in (`Owner`/`Beneficiary`/`LockUntil`, `CU-041-…abas:14,18,36,40-41`), pilot-r1 **ACCEPT** | **TRUE** ✓ → N-4 |
| Strict `<`/`>` per `vesting.hl:21,28`, deliberate divergence from FC01's inclusive `>=`, whose own source was inclusive | `LIMITATIONS.md:12` | source operators confirmed; fixture `>=` confirmed at `family_vesting_claim.abas:11`; ABA-21 confirms the rule and that CU-041's `valid_after` source *was* strict (`>` after the F-2 re-spell) | **TRUE** ✓ |
| "at exactly the deadline neither arm accepts — the source's own boundary, preserved" | `LIMITATIONS.md:12` | true on the closed-finite class (the only finite class emitted, `helios.js:32720`) and on NegInf (both reject). The open-finite class where it would fail is unreachable | **TRUE** ✓ (over-cautious framing at `:18`, not a defect) |
| The pinned repo's off-chain tx builder sets no validity range; on-chain operators are the only boundary ground | `LIMITATIONS.md:13` | grep for `validFrom|validTo|valid_from|validity|TimeRange|time_range|slot|Slot` over `vesting/pages/api/vesting.ts`, `vesting/components/`, `vesting/src/deploy-vesting.js` → **zero matches**; grep for `deadline|Deadline` over the same → **zero matches**. `vesting/offchain/` does not exist | **TRUE** ✓ |
| `LIMITATIONS.md:18` parenthetical: "no time/valid/range/slot/deadline matches in vesting/pages/api/vesting.ts or components" | `LIMITATIONS.md:18` | run myself, as above | **TRUE** ✓ |
| Off-chain code untranslated (A7, one-artifact lane) | `LIMITATIONS.md:13` | artifact contains only the on-chain validator | **TRUE** ✓ |
| `CASE ELSE REJECT` is LD-A4's sanctioned totality spelling, unreachable, no acceptance-set change | `LIMITATIONS.md:14` | LD-A4 text confirmed in `phase8-action-ledger.json` action 13; source enum has exactly 2 variants (`vesting.hl:9-12`), both handled | **TRUE** ✓ |
| Names `FamilyHeliosVesting`/`Vesting`/`VestingState` are house-style, no ABI effect (LD-A3) | `LIMITATIONS.md:15` | LD-A3: "The name has no effect on its purpose or ABI" | **TRUE** ✓ |
| Parse route not run by this lane; artifact stands accepted-pending-route; base-commit route expected to reject locked forms | `LIMITATIONS.md:16` | `VERIFICATION.md:9-14` carries the controller run; I reproduced it (§6). Expectation confirmed — the locked fixture itself is rejected | **TRUE** ✓ |
| `PubKeyHash→PaymentKeyHash`, `Time→PosixTime` assume the stand-in schema's intended types; no schema products resolve at base | `LIMITATIONS.md:18` | grep confirms no resolvable product; LD-A3 types `Ctx.Signers` as `LIST OF PaymentKeyHash` and `Ctx.ValidityStart` as `PosixTime`, so the mapping targets the right locked types | **TRUE** ✓ |
| One-tick open-bound caveat, stated conditionally | `LIMITATIONS.md:18` | I resolved the condition: unreachable (§1) | **TRUE** ✓, conservative |
| "Reviewer queued; never self-accepted" | `LIMITATIONS.md:18` | `.abas:12` = `' reviewer: queued`; ledger `review` = `"queued (W1 round 1)"` | **TRUE** ✓ |
| Translation date 2026-09-23 | `SOURCE.md:12` | W1 authoring commit `6697c680e` is dated 2026-09-23 13:03:14 +0900; artifact mtime Sep 23 11:53 — but `.abas:10` says `' date: 2026-09-22` | **TRUE for SOURCE.md**; header disagrees → N-2 |

**Nothing audited came back false.** No REJECT trigger, no REVISE trigger from this class.

---

## 6. Class 6 — Parse evidence (blocking): **PASS** — reproduced by me

Command run from `/Users/angerman/Projects/zw3rk/cabol`, using the prebuilt route binary
(no build invoked — `_build/install/default/bin/adabasic` is an existing symlink to
`../../../default/src/adabasic/adabasic_main.exe`, dated Sep 13 23:07):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.abas:58:1: [ABAS-E2101] TARGET requires a dotted target name
$ echo $?
1
```

- **exit: 1** — matches `VERIFICATION.md:12`.
- **diagnostic: byte-identical** to `VERIFICATION.md:14` and to `coverage.jsonl`'s
  `diagnostic` field for this cell.
- **mechanical state: `parse-rejected-route-prelock`** — matches `VERIFICATION.md:13` and
  `coverage.jsonl` `"parse_state"`, `"gate_verdict": "OK"`.
- `.abas:58` is exactly `TARGET PlutusV3` (I printed lines 56-60) — the locked,
  ABA-03-sanctioned, fixture-identical spelling. The route wants the *pre-lock* dotted
  `TARGET Cardano.PlutusV3` (`examples/family/contracts/FC00-always-accept/adabasic/port.abas:2`).

**A6(a) — the rejected form is authority-sanctioned.** Confirmed twice over:

```
$ _build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
$ echo $?
1
```
The **locked exemplar draws the identical diagnostic on the identical construct**
(`family_vesting_claim.abas:2`). And the pre-lock canonical parses clean, proving the route
is healthy and that the rejection is surface-vintage, not a broken binary:
```
$ _build/install/default/bin/adabasic parse examples/family/contracts/FC00-always-accept/adabasic/port.abas
contract: FamilyAlwaysAccept
target: Cardano.PlutusV3
validators: 1
validator 1: Port (purpose: SPENDING, body items: 1)
$ echo $?
0
```
This is the same disposition CU-041 × adabasic pilot-r1 reached (**ACCEPT**,
a6_confirmed true): "The sole parse rejection is the fixture-sanctioned locked
`TARGET PlutusV3` form, reproduced by me byte-identically to `VERIFICATION.md`."

`TARGET PlutusV3` is the **first** diagnostic, so the route stops there; it reports nothing
about the `SELECT CASE`/`REQUIRE`/`IN`/`ACCEPT`/`REJECT` body. Those forms are sanctioned by
§2's table on authority, not on route acceptance — which is precisely why the ask directs
that route behaviour is not the legality test.

**A6(b) — the failure is reproduced and logged.** ✓ logged at `VERIFICATION.md:9-14` with
command, exit, mechanical state, and first diagnostic line; ✓ reproduced by me above.

⇒ **a6_confirmed: true.** Coverage to record: **`accepted-pending-route`**.

Also verified: the locked fixture's own hash matches the style guide's claim —
`shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (= `sections/adabasic.md:9`).
Drift gate run: `python3 scripts/test/family/check_locked_fc01_sources.py` →
`locked FC01 sources match the Phase 8 authority`, exit 0.

---

## 7. Class 5 — License/provenance (blocking): **PASS** (two advisory drifts, N-1/N-2)

Header (`.abas:1-12`) carries every field the ask requires, all verified above: row id
`CC-0204` ✓, repo ✓, pin ✓, path ✓, source sha256 ✓ (independently hashed), license `MIT` ✓
(verified against the pin's `LICENSE`), base commit ✓, date ✓ (see N-2), lane ✓ (see N-1),
purpose `spending` ✓, `reviewer: queued` ✓ (correct for round 1 per ABA-24(1) — this artifact
has **not** been through an earlier review round, so no reviewer id belongs there).
`SOURCE.md` carries the same set plus per-language artifact paths ✓. A1 ✓, A8 ✓.

Header key *spelling* is lowercase (`unit-id`, `base-commit`, `date`, `lane`) where ABA-02's
illustration shows Title-Case (`Unit-ID`, `Campaign-Base`, `Translated`, `Author-Lane`). I
did **not** score this against the artifact: all 34 corpus-idiomatic `.abas` artifacts use
the lowercase shape, including the r1-ACCEPTed CU-005, CU-041 and CU-112, and ABA-02 itself
says "The keys are campaign metadata convention … not language syntax". The style guide's
illustration is what is out of date → N-5.

---

## 8. Advisory notes — controller-integration items (no revise round required)

Following the CU-041 pilot-r1 adabasic precedent, which issued **ACCEPT** with "Five advisory
findings (N-1…N-5) are controller integration items, not artifact defects; none requires a
revise round."

**N-1 — lane-id drift: artifact vs `coverage.jsonl`, and ABA-24(2) is self-contradictory.**
`.abas:11` reads `' lane: w1-cc-0204-adabasic` (CC-row-based). `coverage.jsonl` for this cell
records `"lane": "w1-cu-204-adabasic"` (unit-based). ABA-24(2) requires lane ids to be
"unit-based, `wave-<unit-slug>-adabasic`, **matching coverage.jsonl**" and declares the
CC-row-based shape "retired (S-9)" — but the ledger does not use ABA-24(2)'s template shape
either (`w1-cu-204-adabasic` ≠ `wave-cu-204-vesting-adabasic`). **The rule's two clauses
cannot both be satisfied at this base**, so there is no single value the lane could have
written to comply. Census: **24/24** W1 `.abas` headers use `w1-cc-NNNN-adabasic`; **10/10**
pilot headers use `pilot-cc-NNNN-adabasic`; all `coverage.jsonl` W1 rows use `w1-cu-NNN-<lang>`.
Two sibling languages flagged this for reconciliation (`LIMITATIONS.md:39` cardalog, `:52`
karda — the latter says the token was "used verbatim per work order"); the adabasic section
did not. *Why not a REVISE:* wave-uniform across 120 artifacts, assigned by the work order
(`WORK-ORDER-TEMPLATE.md:111` leaves `<LANE-ID>` a controller-filled placeholder), zero
policy/ABI content, and the ledger already holds the correct unit-based value. Reconcile once
at the wave level — either amend ABA-24(2) to bless `w1-cu-NNN-<lang>` or re-token the
headers in a single mechanical pass. Do not spend a scarce revise round (≤2 law) on it here.

**N-2 — `date` header key vs actual authoring date.** `.abas:10` reads `' date: 2026-09-22`;
`SOURCE.md:12` and `VERIFICATION.md:3` read 2026-09-23; the W1 authoring commit `6697c680e`
is dated 2026-09-23 13:03:14 +0900 and the artifact's mtime is Sep 23 11:53. Census: **34/34**
`.abas` artifacts carry `2026-09-22`; 24 `SOURCE.md` files carry `2026-09-23` and 10 carry
`2026-09-22`. So the header `date` is a pinned campaign-date token, not the authoring date.
Not a fabrication (uniform, and the real dates are recorded elsewhere in the same unit), but
the convention should be fixed once for the wave — and the 24-vs-10 split in `SOURCE.md`
should be normalised.

**N-3 — first `<` on `Ctx.ValidityStart` in the campaign.** `.abas:71` is the **only**
`Ctx.ValidityStart <` occurrence across all of `examples/corpus-idiomatic/`; `>` is attested
in CU-005, CU-041, CU-112, CU-117, CU-208, CU-040. I judged it **sanctioned**, not a gap:
the fixture exercises the relational-operator class on this exact operand pair
(`family_vesting_claim.abas:11`, `>=`), ABA-21 makes the *direction* the source's decision,
ABA-14's DON'T list bars only the pre-lock builtin / wall-clock `NOW` / sentinel integers
(none present), and ABA-20's gap table does not list relational operators. The source spells
`<` itself (`vesting.hl:21`), so any other operator would be a fidelity break. Recommend
ABA-21 be amended to pin the lower-bound `<` (valid-before-mirror) spelling explicitly, so
the next lane inherits a citation rather than a reviewer judgement.

**N-4 — three-field per-unit `VestingDatumV1` stand-in.** The artifact reads
`VestingState.Creator` (`.abas:72`), but the installed module exports only
`beneficiary`/`deadline` (`phase8-action-ledger.json:324`) and no resolvable schema product
exists at base (my repo-wide grep found only the fixture and the ledger). `Creator` is
policy-bearing — the Cancel arm's signature leg (`vesting.hl:24`) — so dropping it to fit the
two-field module would have been a fidelity break, and ABA-20 bars an in-file `TYPE`
declaration. The lane took the only faithful route and disclosed it twice (`.abas:50-55`,
`LIMITATIONS.md:11,18`), citing CU-041 — whose accepted bytes do the same with
`Owner`/`LockUntil` and whose t17-r3 review confirmed the grep result and treated the field
typing as "a *recorded convention*". Consistent with accepted precedent; needs a real schema
product (or a sanctioned per-unit datum module mechanism) before any route can check it.

**N-5 — style-guide documentation defects worth fixing (not artifact defects).**
(a) ABA-02's illustrative header keys (§7) are stale against the accepted lowercase
convention. (b) ABA-22 requires each LIMITATIONS language section to state the net acceptance
relation; the adabasic section states it in substance at `:9` ("none dropped or tightened")
while the literal phrase "Neither weaker nor stronger" sits in the artifact header
(`.abas:47-48`). Substance is unambiguous and the phrase is in the records, so I did not
score it — but mirroring the literal phrase into LIMITATIONS would make the ABA-22 check
mechanical.

**N-6 — ABA-21's off-chain driver citations are repo-scoped and must not be inherited.**
ABA-21 directs grounding in `vesting/offchain/meshjs/vesting.ts:217,219` and
`vesting/offchain/pycardano/vesting.py:452,474`. In CU-204's pin (`lley154/helios-examples`)
`vesting/offchain/` **does not exist** — I listed the tree; `vesting/` is a Next.js app
(`pages/`, `components/`, `src/`). Those paths belong to `cardano-foundation/cardano-templates`
(CU-041/CU-005). ABA-21's citations should be marked per-repo/per-helper so a lane on a
different source does not copy an unresolvable citation. This lane correctly did not.

**Cross-language observations outside my cell** (recorded for the controller; I reviewed only
the `.abas` artifact and did not score the siblings): `LIMITATIONS.md:63` (pascard) states
"Helios library internals are not vendored in the pinned repo" — **false**, `vesting/src/helios.js`
is present (sha256 `8661eada…`, in my `SHA256SUMS`); `LIMITATIONS.md:39` (cardalog) gets this
right. `LIMITATIONS.md:52` (karda) reports that KRD-16's driver citations do not exist in this
pin — I confirm that independently. Also of unit-level interest: the pin holds a byte-identical
second copy of the source at `vesting/src/vesting.hl` (same sha256, verified by `diff`), which
`catalogue-map.jsonl` already records as an intra-row dedup group.

---

## 9. Checks run (all executed by me in this session)

1. `mkdir -p …/reviews/w1-r1/CU-204-vesting-adabasic` — dossier created; only writes are
   `REVIEW.md` + `SHA256SUMS`.
2. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.abas`
   → `32c703a601ba28081f53a9c13d557c670f301b5784c61415f4846d7812acc355` = ask ✓ = `coverage.jsonl` ✓.
3. `shasum -a 256 <corpus>/vesting/contracts/vesting.hl` → `035686d82cd54814b8d64a9101b3f4c2847661035d7eccb94a7e9919b54f0992`
   = ask ✓ = `SOURCE.md:9` ✓ = `.abas:6` ✓ = ledger `source_sha256` ✓.
4. Read `vesting.hl` **in full** (35 lines) and the artifact **in full** (87 lines); built the
   §1 element census by hand from those bytes.
5. `_build/install/default/bin/adabasic parse <artifact>` → exit **1**, diagnostic
   `…CU-204-vesting.abas:58:1: [ABAS-E2101] TARGET requires a dotted target name`
   (byte-identical to `VERIFICATION.md:14`).
6. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit **1**, `…family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`
   (A6(a): the locked exemplar draws the same diagnostic).
7. `_build/install/default/bin/adabasic parse examples/family/contracts/FC00-always-accept/adabasic/port.abas`
   → exit **0** (route healthy; pre-lock spelling `Cardano.PlutusV3`).
8. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…` = `sections/adabasic.md:9` ✓.
9. `python3 scripts/test/family/check_locked_fc01_sources.py` → `locked FC01 sources match the Phase 8 authority`, exit **0**.
10. Read `REVIEW-RUBRIC.md` and `sections/adabasic.md` (v1.0 + v1.1 ABA-21…ABA-24) in full;
    read the locked fixture in full; read CU-041's accepted `.abas` in full.
11. Forbidden-form sweep over the artifact (`WITH|MATCH|WHEN|IMPORT|CONST|FOR EACH|NEXT|WHILE|SUM|TYPE|ENUM|CHOICE|GOTO|TRANSACTION_|OUTPUT_PAID_TO|VALUE_PAID_TO|SHA2_256|REQUIRE.*ELSE|REM|^\s*\*>|{…}|%`)
    → **no matches** (exit 1).
12. Whitespace hygiene: `grep -n "$(printf '\t')"` → none (exit 1); `grep -c "$(printf '\r')"`
    → 0; `grep -n " $"` → none (exit 1).
13. Corpus structure: `ls` of the pin root + `find vesting -type f` → `vesting/offchain/`
    **absent**; `find . -name "helios*.js"` → `vesting/src/helios.js` **present**;
    `find . -path "*meshjs*" -o -path "*pycardano*"` → **no matches**.
14. Helios semantics read from the pin's own vendored compiler: `sed -n '27315,27350p'`
    (`__helios__timerange__start`/`__end`), `'25143,25155p'` (`__helios__bool__trace` returns
    `self`), `'24717,24722p'` (`__helios__common__field_0` = `headList(fields(self))`),
    `'32712,32726p'` (`toValidTimeRangeData`, closed flag hard-coded `ConstrData(1,[]) // true`),
    `'27140,27200p'` (`__helios__timerange__new`/`ALWAYS`/`NEVER`), `'27255,27300p'`
    (`timerange__contains`, closed vs open arms), `'26578,26605p'` (`__helios__tx__new`,
    `time_range = field_7`).
15. Off-chain driver grep: `validFrom|validTo|valid_from|validity|TimeRange|time_range|slot|Slot`
    and `deadline|Deadline` over `vesting/pages/api/vesting.ts`, `vesting/components/`,
    `vesting/src/deploy-vesting.js` → **zero matches** for both.
16. `shasum -a 256 vesting/contracts/vesting.hl vesting/src/vesting.hl` + `diff` → identical
    (intra-row dedup copy).
17. `head -5 <pin>/LICENSE` → "MIT License / Copyright (c) 2023 Context Solutions Inc." (A8).
18. Ledger reads (read-only, nothing written): `catalogue-map.jsonl` + `units.jsonl` CC-0204
    row; `coverage.jsonl` all five CU-204 rows; `waves/W1-selection.md:68,86`;
    `review-log.jsonl` (no prior entry for this cell).
19. Convention censuses: header keys/`date`/`lane`/`purpose` across all 34 `.abas` artifacts;
    `SELECT CASE` indentation in CU-005/017/021/039; `reviewer:`-to-`CONTRACT` banner depth in
    8 siblings; `Ctx.ValidityStart <` / `>` attestation across `examples/corpus-idiomatic/`.
20. Precedent reads: `reviews/pilot-r1/CU-041-…-adabasic/REVIEW.md` (ACCEPT, a6_confirmed true)
    and `reviews/t17-r3/CU-041-…-adabasic/REVIEW.md` (honesty standard + `VestingDatumV1`
    resolution finding at `:386-390`).
21. `python3` walk of `phase8-action-ledger.json` for `SELECT CASE` / `unsupported redeemer`
    → LD-A4 supplemental example (action 13) and the ABAS-E2401 lowering rule (action 11).
22. `git log`/`git rev-parse HEAD`/`git status --short` → HEAD `6697c680e…`; no branch switch;
    no `git add`/`commit`; working tree carries only pre-existing modifications plus my new
    dossier directory.

## 10. What I did NOT check (stated, not guessed)

- **No build, no `make`, no `dune`.** Per the ask. I used the existing prebuilt route binary
  `_build/install/default/bin/adabasic`; I did not verify it is current against `src/adabasic/`
  at HEAD, and no parse command reported a missing or stale executable, so no such finding
  arose. If the binary is stale relative to HEAD, my reproduced diagnostic inherits that.
- **No corpus code executed.** `vesting.hl`, `helios.js` and the drivers were read only. The
  Helios semantics in §1 are read off the vendored compiler's emitted UPLC strings, not
  executed or type-checked; in particular I did not run a Helios build to confirm
  `headList([])` aborts at runtime — I inferred it from the emitted `__core__headList` form.
- **The other four languages of this unit** (`.cabol`, `.clog`, `.karda`, `.pascard`) are out
  of scope for this cell; I read their `LIMITATIONS.md` sections only where they made claims
  about shared corpus facts, and report the two contradictions I found as cross-language
  observations in N-6. Their verdicts belong to their own reviewers.
- **Sibling W1 units** were sampled for convention only (header keys, lane/date shape,
  `SELECT CASE` indentation, operator attestation) — not reviewed.
- **The translator's self-report** — absent from the repo by design; not requested, not
  reconstructed. `SOURCE.md`/`LIMITATIONS.md` were audited as claims (§5) and credited as
  proof for nothing.
- **Whether the lane actually ran the provenance verification** it asserts at `SOURCE.md:21`.
  I verified the underlying facts, which is what the claim is worth; the act itself is not
  observable from the repo.
- **No `coverage.jsonl` / `review-log.jsonl` / `units.jsonl` / `catalogue-map.jsonl` /
  `STATUS.md` / `campaign.lock.json` write**, and no edit to `src/`, `test/`, `Makefile`,
  `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, or any locked-surface
  migration dossier. The artifact and every file under `examples/corpus-idiomatic/` are
  unmodified — I reviewed, I did not fix.
- **No A1-token lint was run**: I searched `scripts/` for a corpus/provenance/A1 lint and
  found none, so that mechanical check is reported as **not run** rather than passed. The
  A1 tokens were verified by hand against the ask's field list and the ledger.
- **Schema resolution** for `VestingDatumV1` is unverifiable at this base (no product exists),
  so the `PaymentKeyHash`/`PosixTime` typings in `.abas:52-54` are a recorded convention
  (N-4), not something I could type-check.
- **UPLC output / execution units**: not produced, not measured. No compile route was run.

---

## 11. Verdict

**ACCEPT** → record as **`accepted-pending-route`**, **a6_confirmed: true**.

Six rubric classes: Fidelity **PASS** · Surface legality **PASS** · Idiomaticity **PASS** ·
Honesty **PASS** · License/provenance **PASS** · Parse evidence **PASS**. Zero blocking
findings. N-1…N-6 are controller-integration and style-guide-maintenance items; none requires
a revise round and none warrants weakening the artifact to satisfy the pre-lock route
(rubric §5: "never demand an artifact be weakened to satisfy a pre-lock route").

This is a faithful, complete, idiomatically clean translation of a 35-line source: both
redeemer arms carried with the source's own operators in the source's own order, the only
untranslatable elements (four debug `.trace` wrappers) verified non-policy against the pin's
own vendored compiler, and an exactness claim in the header that survived my attempt to break
it.
