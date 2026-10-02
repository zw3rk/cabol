# W7 round-2 FINAL senior re-review — CU-235-imperator-proof-of-concept-contracts × adabasic

**Verdict: ACCEPT** (accepted-pending-route per plan A6 — a6_confirmed and the pre-lock
route rejects; FINAL at this round per L-5)
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md);
W7 r2 per campaign plan T-21/L-5.
**Date:** 2026-09-30 (review session). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
**Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.abas` (sha256 `f0a60d396764d9ea365cf230cd3d98ae4ad9c97aa34aff57bab367a163dce224`, verified this session with `shasum -a 256`; matches the ask's expectation).

## Verdict header line

`CU-235-imperator-proof-of-concept-contracts adabasic r2 GLM-5.3 ACCEPT a6_confirmed`

## Source of record

`…/repositories/OpShin/imperator/d9e7464b39f5/examples/validator/validator.pluto`
(resolved under the corpus root's 12-char pin directory `d9e7464b39f5`; the ask's
40-char directory form does not exist as a path — `find` located the file, and its
sha256 `177b2b48945ea3649f895f96fb1c6e4f3ae7fedb7f9a7d85d2e9715da8787073` matches the
expected value exactly, so the identity is the pinned source). Read in full (one line).
Never executed; decoded textually by hand against the readable twin `validator.imp`
(read in full, sha256 `2725ec92f419db3a790cab21d0e92c47d3eb063287c0d23b3d0798cc44768609`,
same pinned commit) and the pinned siblings `validator.plutus`
(`"type": "PlutusScriptV1"`, cbor embedding the same script bytes, read) and
`validator.addr` (`addr_test1wzk…`, a testnet script address, read).

## Corrections verification (round-1 findings → current bytes)

1. **F-1 (validator name; exact correction offered: rename to `VALIDATOR SigCheck`
   (completing `CONTRACT FamilyImperatorSigCheck`) or `VALIDATOR Spend`) — APPLIED
   EXACTLY** (option 1): `CONTRACT FamilyImperatorSigCheck` (artifact:52) +
   `VALIDATOR SigCheck` (artifact:56). Survey re-run this session over all 154 `.abas`
   files under `examples/corpus-idiomatic/cardano-2026-08-29/`: `^VALIDATOR Main`
   occurs nowhere (grep -l returned no file); `VALIDATOR SigCheck` occurs exactly once
   (this artifact) and is the trailing word of its contract name — the fixture's own
   pattern (`VALIDATOR Claim` / `CONTRACT FamilyVestingClaim`,
   `test/family/locked_fc01/family_vesting_claim.abas:1,5`).
2. **F-2 (net-relation direction; exact correction offered: add to LIMITATIONS §adabasic
   the sentence "On the source's bare key-hash datum encoding the artifact is strictly
   stronger — the spend fails at the DIM decode; on the wrapped BeneficiaryDatum record
   shape the policy relation is identical (same key hash, same signatory list)" and
   align the header sentence) — APPLIED EXACTLY**: LIMITATIONS.md:44 (§adabasic bullet
   10) carries the prescribed sentence verbatim under the label "Net acceptance
   relation direction:"; the artifact header's aligned sentence (artifact:30-34) states
   the same two-leg direction ("on the source's bare key-hash datum encoding the
   artifact is strictly stronger - the spend fails at the DIM decode; on the wrapped
   BeneficiaryDatum record shape the policy relation is identical (same key hash, same
   signatory list), modulo the recorded target-era note below"). The direction is
   grounded in LD-A3's own checked-meaning text ("Nothing, a malformed datum, an
   unresolved type, or an ambiguous type rejects at the DIM statement" — extracted
   this session from `phase8-action-ledger.json`), so the recorded leg-mechanism is
   authority-anchored, not merely asserted. ABA-22's DON'T ("leave a leg's direction
   implicit") is now satisfied.
3. **O-1 (r1 non-blocking observation: §adabasic does not name the compiled at-index
   helpers' "OOB" error arm) — NOT APPLIED, and r1 explicitly did not demand it**
   ("recommended for unit-level symmetry only, not demanded"). Still absent from the
   adabasic bullets; still compiler-generated bounds-checking (present only in the
   generated pluto, not in `validator.imp`), unreachable for well-formed contexts, and
   both sides fail closed on malformed input — not policy-bearing. Carried over as a
   standing non-demanding observation; not a REVISE ground at this or any round.

The revision was comment-only in the banner region plus the one-word validator rename:
`wc -l` reports 66 lines on the current bytes with `TARGET PlutusV3` at line 53, where
the r1 review's own check 3 recorded it at line 52 — a one-line shift produced by the
F-2 header-sentence expansion, i.e. exactly the ask's anticipated comment-only-revision
line-number shift.

## Six scored classes (fresh eyes, current bytes)

### 1. Fidelity (blocking) — no finding

The source policy, decoded from the pluto term and cross-checked line-exact against
`validator.imp:1-18` (both read in full this session): entry `main` (pluto
`0x6d61696e` = "main") is a name-dispatch shell (`==b "main"`; else-arm `!Trace "VNI"
(Error ())`) around a three-argument body whose ABI lambda binds `p0→0x706b68`
("pkh", datum slot), `p1→0x5f` ("_", redeemer, never read), `p2→0x637478` ("ctx").
It reads `tx_info = fields(ctx)[0]` (imp:2), `tx_sigs = fields(tx_info)[7]` (imp:3;
V1 TxInfo signatories), initializes `valid_sigs = 0` (imp:5), folds over
`UnListData(tx_sigs)` incrementing on `sig ==d pkh` (imp:6-12), and errors with trace
"beneficiary sig missing" when `valid_sigs <i 1` (imp:13-16), else returns `()`.
Every hex name and trace string in the artifact's banner checks out against the pluto
bytes (valid_sigs `0x76616c69645f73696773`, sig `0x736967`, pkh `0x706b68`, ctx
`0x637478`, tx_info `0x74785f696e666f`, tx_sigs `0x74785f73696773`; "found sigs",
"checking sig", "sig valid", "beneficiary sig missing", "VNI"; `<i 1`, `+i 1`, `==d`).

Equivalence: `count(=d pkh) ≥ 1 ⟺ pkh occurs in the signatory list` (duplicates
collapse), so `REQUIRE SpendDatum.Beneficiary IN Ctx.Signers` (artifact:62) is the
same acceptance predicate — the exact locked membership form (ABA-15, fixture:10).
Purpose `spending` is corroborated by the pinned siblings (`validator.plutus`
PlutusScriptV1 3-arg lambda chain; `validator.addr` a testnet script address) and
honestly qualified in LIMITATIONS:46 ("imperator documents no explicit validator ABI
at this commit" — the README showcase region, read this session, confirms the compiler
wrapper's shape but fixes no ABI declaration). All deviations are recorded: datum
relocation bare-pkh → BeneficiaryDatum record field (LIMITATIONS:37 + banner:36-39),
counting loop + traces dropped (bullets 1-2, banner:40-43), era V1→V3 (bullet 5,
banner:46-48), entry-dispatch shell not translated (bullet 4, banner:44-46),
redeemer unbound (bullet 9, banner:44), net-relation direction now explicit
everywhere (bullet 10, banner:30-34). Nothing policy-bearing is silently simplified.

### 2. Surface legality (blocking) — no finding

Every form is the locked fixture's own spelling, sanctioned by
`test/family/locked_fc01/family_vesting_claim.abas` (read; sha256 re-verified this
session `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` = the
style guide's pin), LD-A3 (extracted this session from `phase8-action-ledger.json`:
`TARGET PlutusV3` selects the V3 ABI; `USES` one module per line; `VALIDATOR <name>`
with no ABI effect; `SPENDING CONTEXT Ctx`; `DIM … AS … = Ctx.Datum` decode-before-
policy; `Ctx.Signers` typed LIST OF PaymentKeyHash projection; `IN` ordinary typed
membership; apostrophe/REM comments) and style rules ABA-01/03/04/05/07/08/09/15/17/18.
Forms used: `'` comments, `CONTRACT FamilyImperatorSigCheck`, `TARGET PlutusV3`,
`USES BeneficiaryDatumV1`, `VALIDATOR SigCheck` + `SPENDING CONTEXT Ctx`, `DIM
SpendDatum AS BeneficiaryDatum = Ctx.Datum`, one plain `REQUIRE … IN …`, `ACCEPT`,
`END VALIDATOR`, `END CONTRACT` — nothing else. The module/type pattern mirrors the
fixture exactly (`USES VestingDatumV1` + `DIM ClaimDatum AS VestingDatum` → `USES
BeneficiaryDatumV1` + type `BeneficiaryDatum`), with the stand-in module name
disclosed (LIMITATIONS:41) and the direct precedent CU-231 using the identical module
name (verified by grep this session; same-unit prior-wave context). No pre-lock mixing
(no `Cardano.PlutusV3`, no `CONST`, no `TRANSACTION_*`, no `WITH` nesting — ABA-19
clean), no invented syntax, no cross-language leakage, no embedded UPLC or
pseudo-imports (A7). Route behavior judged per the ask's A6 note, not as legality:
the parse rejection is the pre-lock route rejecting the locked `TARGET PlutusV3`
spelling (reproduced by me below, matching the ask's expected first diagnostic line).

### 3. Idiomaticity (quality) — no finding

The F-1 correction resolved the one r1 finding, and the resolution is itself maximally
idiomatic: `SigCheck` is a role/action name (FC canonical pattern — Authorize, Cancel,
Claim, Gift, Htlc, MintOneShot, Refund, Vault, verified by grep over
`examples/family/contracts/*/adabasic/*.abas` this session), it completes
`FamilyImperatorSigCheck` in the fixture's own trailing-word pattern (Claim/
FamilyVestingClaim), and the W7 r1 sibling cohort named by r1 (VerifyAccumulator,
Spend, SignedSpend, Vesting, Marketplace, Cancel) agrees in kind. `SpendDatum` matches
CU-148's accepted spelling (r1 evidence; consistent with fixture `ClaimDatum`);
`Beneficiary` is the fixture's own field name; the single-REQUIRE membership body and
its two-line rationale comment mirror the fixture (`family_vesting_claim.abas:9-10`);
header keys lowercase in the exact campaign order, byte-for-byte the convention of
CU-231 (header read this session — all twelve keys, same order, same spelling). No
non-idiomatic-but-legal construct remains to cite a rule id against.

### 4. Honesty (blocking) — no finding

Every testable claim in SOURCE.md and the adabasic sections of LIMITATIONS.md was
re-audited on the current bytes and found true: README.md:4 "A proof of concept
imperative language for writing Plutus Smart Contracts" (read; line-exact); all
validator.imp line cites exact (:1,:2,:3,:4,:5,:6-12,:7,:8,:9,:13-16,:17,:18); all
pluto hex names, traces, and operators decode as claimed; `.corpus-provenance.json`
line 9 is exactly `"license_files": []` (read); `validator.plutus` declares
PlutusScriptV1 and embeds the same script bytes (read; `6d61696e` "main" and the
trace strings visible in its cborHex); the README showcase region (read this session)
contains the identical `==b 0x6d61696e` + `!Trace "VNI" (Error ())` wrapper,
grounding banner:44-46's "compiler's entry harness" characterization verbatim; the
lane's hash claim ("shasum -a 256 output matched 177b2b48...87073 exactly") is
reproduced by me (exact match); the lane's "parser route NOT run" claim is consistent
with controller-owned VERIFICATION.md. No overstated fidelity (the F-2 imprecision is
repaired — the net-relation sentence is now direction-explicit and mechanism-anchored
in LD-A3), no missing limitation on any policy-bearing element, no fabricated
verification data. LIMITATIONS.md exists with a substantive adabasic section (A10).

### 5. License/provenance (blocking) — no finding

Header carries all twelve fields, all correct against independently verified reality:
unit-id / corpus-row CC-0235 (catalogue `contract_catalogue.csv` line 236: "Imperator
proof-of-concept contracts", category "Example collection" — read this session) /
source-repo OpShin/imperator / pin d9e7464b… (= provenance json `commit_sha`, exact) /
path examples/validator/validator.pluto / source-sha256 (verified) / license `unknown`
— the verbatim corpus record for this user-ruling W7 promotion row, corroborated by
`license_files: []`; per the ask, the DISCLOSURE is judged and is correct (never
invented or upgraded; LIMITATIONS:46 discloses the ruling situation and rests
provenance on it honestly) / purpose spending (corroborated; inference basis honestly
disclosed) / base-commit 2c2700dc… / date 2026-09-30 (work-order-pinned; consistent
with the r1 dossier's handling of the session-date offset) / lane
`w7-cu-0235-adabasic` (ABA-24(2) shape) / reviewer `queued` — correct at round 2: the
artifact is not yet accepted, and ABA-24(1) fills this key only by the controller
after ACCEPT. SOURCE.md fields agree (row id, repo, pin, path, sha256, license,
base, date, per-language artifact paths and purposes). FAM-2 satisfied: identity
comes from the decoded datum, no literal, no fabricated key hash (LIMITATIONS:40).

### 6. Parse evidence (blocking) — no finding (one non-blocking observation, O-2)

VERIFICATION.md records the mechanical gate for adabasic: command
(`dune exec adabasic -- parse <artifact>`, via the snapshot binary), exit 1, mechanical
state `parse-rejected-route-prelock`, diagnostic line — the state and exit match my
own reproduction exactly. I reproduced it myself from the campaign root:
`_build/install/default/bin/adabasic parse <artifact>` → exit 1, first diagnostic line
`…/CU-235-imperator-proof-of-concept-contracts.abas:53:1: [ABAS-E2101] TARGET requires
a dotted target name` — byte-identical to the ask's expected line, and artifact line
53 is `TARGET PlutusV3`, the locked fixture's own spelling.

**O-2 (non-blocking): the recorded diagnostic is the genuine pre-revision diagnostic,
with a stale line number and a mechanically cut tail.** VERIFICATION.md:32 records
`…abas:52:1: [ABAS-E2101] TARGET` (214 chars, ending at "TARGET"): the line number
:52 is the r1 bytes' TARGET position, superseded by the comment-only revision's shift
to :53 — exactly the ask's anticipated case ("comment-only revisions may shift a
recorded diagnostic's line number; that is expected — record your own diagnostic and
judge the state, not the stale line number"); the missing tail ("requires a dotted
target name") is a fixed-width cut at 214 chars that affects the whole file uniformly
(cabol entry ends mid-extension ".ca" at exactly 214, cardalog ends mid-word "contra"
at exactly 214, both shorter-language lines complete — measured this session), i.e. a
controller-side file-writing artifact, not a lane fabrication; the identifying tuple
(path, position, code ABAS-E2101, offending token TARGET) is intact and the recorded
prefix is faithful to the actual pre-revision output the r1 review itself logged in
full. Campaign convention elsewhere records the full tail (many units at len=215
ending "target name"), so this file's cut is a deviation in recording style only. The
failure is logged and the state matches reality; this does not meet the L-5 bar for a
blocking REVISE (a cosmetic tail truncation of a correctly-logged gate), and my full
reproduction is recorded here as the corrective record.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form used is sanctioned by the locked
fixture / LD-A3 / style guide (class 2 above); the artifact uses no unsanctioned
construct. (b) The parse failure is reproduced by me (exit 1, `[ABAS-E2101] TARGET …`
at the artifact's own TARGET line) and the gate is logged in VERIFICATION.md with the
correct command, exit, and mechanical state. With a6_confirmed and the route
rejecting, the verdict records the artifact accepted-pending-route per plan A6/rubric
§5.

## Checks run (exact commands, this session)

1. `shasum -a 256 <artifact> <…>/repositories/OpShin/imperator/d9e7464b39f5/examples/validator/validator.pluto`
   → `f0a60d39…ce224` / `177b2b48…87073`, both match the ask's expectations exactly
   (the source path resolved via `find` under the corpus root — the ask's 40-char
   directory spelling does not exist; the 12-char pin directory `d9e7464b39f5` holds
   the file whose hash matches, so the identity is the pinned source).
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas`
   → `964b9604…49d9`, matches the style guide's pin.
3. `_build/install/default/bin/adabasic parse <artifact>` (from
   `/Users/angerman/Projects/zw3rk/cabol`) → exit 1,
   `…CU-235-imperator-proof-of-concept-contracts.abas:53:1: [ABAS-E2101] TARGET requires
   a dotted target name` — matches the ask's expected first diagnostic line exactly.
4. Naming/precedent surveys over all 154 `.abas` files under
   `examples/corpus-idiomatic/cardano-2026-08-29/`: `grep -l "^VALIDATOR Main"` → none;
   `grep -h "^VALIDATOR SigCheck"` → exactly this artifact; `grep -l "^USES
   BeneficiaryDatumV1"` → CU-231 + CU-235; FC canonical naming survey (`grep -h
   "^VALIDATOR" examples/family/contracts/*/adabasic/*.abas`) → Authorize/Cancel/
   Claim/Gift/HelloOwner/Htlc/MintOneShot/Port/Refund/Vault (role-action names).
5. VERIFICATION.md recording-forensics: campaign-wide diagnostic-line survey
   (`awk '/ABAS-E2101/ {length, tail}'` over all units' VERIFICATION.md — convention
   records the full tail, many at exactly 215 chars ending "target name"); CU-235's
   own file measured — all four long diagnostic lines are cut at exactly 214 chars
   (cabol → ".ca", adabasic → "TARGET", cardalog → "contra"; karda/pascard lines short
   and complete).
6. `python3` extraction of LD-A3 and FAM-2 from
   `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`
   (read-only) — both entries' checked meanings quoted above in the relevant classes.
7. Full reads: validator.pluto (whole line, decoded by hand), validator.imp, README.md
   (head + showcase region sed:55-85), .corpus-provenance.json, validator.plutus,
   validator.addr, the artifact (all 66 lines), SOURCE.md, LIMITATIONS.md (all five
   language sections + controller note), VERIFICATION.md, sections/adabasic.md, the
   locked fixture, CU-231 sibling .abas (header + body region), the r1 dossier
   REVIEW.md, this rubric.

## What I did NOT check

- No dune/make build was run (forbidden by the ask). The pre-instated
  `_build/install/default/bin/adabasic` binary was used as-is; whether it is
  bit-identical to the base-commit build is not verifiable without building.
- The controller-process claims I cannot observe ("5/5 provenance_ok" in SOURCE.md,
  ledger writes, the r1/r2 review-log entries) were not verified; campaign ledgers
  (units.jsonl, coverage.jsonl, review-log.jsonl, catalogue-map.jsonl,
  campaign.lock.json, STATUS.md) were neither read nor touched. SOURCE.md's license
  pointer "per campaign law (see units.jsonl)" was therefore not followed into the
  ledger; the header's `license: unknown` disclosure was judged instead (correctly,
  per the ask).
- No corpus code was executed (validator.pluto/validator.plutus never run; the pluto
  was decoded textually only).
- The sibling-language artifacts of this unit (.cabol/.pascard/.karda/.clog) were not
  reviewed as cells — separate reviews; their LIMITATIONS sections were read only as
  unit-level context for disclosure consistency (e.g. F-2's cross-section precision
  comparison, and the controller's unit-level .addr note at LIMITATIONS:75).
- Plutus V1 TxInfo field 7 = signatories is accepted from the source's own field
  naming (imp:3 `tx_sigs := fields(tx_info)[7]`) and the twin's naming; no chain-side
  or executor verification was run.
- The translator's self-report was neither requested nor reconstructed (bias control,
  plan §9). The r1 dossier REVIEW.md was read only to verify its corrections' exact
  terms on the current bytes, as the ask directs — not as proof of the artifact's
  quality.
- Whether CU-231's own cell is recorded accepted in a ledger (its header still reads
  `reviewer: queued`) — outside my cell's scope; I used its artifact only as
  prior-wave naming/stand-in precedent, which the ask sanctions.

## Reviewer identity

Model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution after the Kimi
allowance was exhausted (CLAUDE.md); W7 review round 2, final (campaign plan T-21/L-5).
Reviewer is not the author lane (`w7-cu-0235-adabasic`). Dossier writes: REVIEW.md and
SHA256SUMS in this directory only.
