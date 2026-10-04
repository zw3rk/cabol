# REVIEW — CU-043-sundaeswap-v3-contracts × karda (W7 round 1)

**VERDICT: REVISE** (one class-1 repairable record gap F-1 + one class-3 precision
correction F-2; all other classes pass; nothing fabricated or dishonest, so not REJECT).
**a6_confirmed = true** — every locked-surface form in the artifact is
fixture-/authority-/accepted-precedent-sanctioned, and the route rejection is reproduced
and logged (below), identical to the locked fixture's own rejection on the same binary.
Accepted-pending-route recording is available to the controller once F-1/F-2 are applied
by a fresh revise lane (L-5); the artifact's code forms themselves need no change.

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  (fourth substitution, CLAUDE.md) after the Kimi allowance was exhausted; review date
  2026-09-30 (ask-pinned); W7 review round 1 (campaign plan T-21).
- Campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Write-set law honored: my only writes are `REVIEW.md` and `SHA256SUMS` inside this
  dossier. No campaign ledger, no `src/`, `test/`, `Makefile`, `examples/` file, no
  migration dossier, no corpus file was written. No `dune build`/`make` run. No corpus
  code executed (corpus files read and hashed only). Git read-only.
- Bias control honored: the translator's self-report was not in the repo and was not
  requested or reconstructed. `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were treated
  as controller-assembled claims; every testable statement was re-verified against the
  artifact, the hash-verified corpus source and the authorities, or marked unverified.
  Sibling reviewers' dossiers were not read. Same-wave sibling *artifacts* (CU-165,
  CU-161, CU-115, CU-046) were read only to test whether conventions the artifact cites
  are prior-wave accepted (they are — see §3); none is credited as proof of legality.

## 0. Verdict in one paragraph

This is an unusually thorough artifact: I read the pinned source `validators/pool.ak` in
full (872 lines, sha-verified) and re-verified essentially every source-line citation in
the header and LIMITATIONS — all accurate, including the subtle ones (the CreatePool
whole-transaction-mint equality at pool.ak:443 vs the scoop arm's own-policy-only check
at :586; the multisig leaf semantics in the aicone snapshot; the `is_entirely_after`
stdlib body in two vendored v2 copies). The one spelled policy leg (the market-open
require) carries the correct strict direction for this helper, and the fail-closed
posture with its net-relation sentence follows KRD-17(b) and the accepted CU-164
posture exactly. The verdict is REVISE on a single record-completeness gap:
**UpdatePoolFees' datum-integrity invariant (pool.ak:833-851 — the output datum may
differ from the input datum only in the two fee fields and `fee_manager`) is the one
policy-bearing branch of the source traceable to no specific record line** — the header
names only `fees_in_legal_range`, the fee-manager multisig and the 864-867 address/value
carry for that endpoint, and the karda LIMITATIONS has no UpdatePoolFees entry covering
it, while WithdrawFees' analogous carry *is* recorded. F-2 (class 3) corrects the
header's "all beyond the sanctioned views" sweep, which groups scalar/equality legs with
genuinely unview-able fetches contrary to the artifact's own relocated-operand device.
Both corrections are one-clause edits plus optionally two record kernels; the artifact's
code forms are final-clean.

## 1. Materials and identity checks (mine, this session)

| Item | Value | Check |
|---|---|---|
| Artifact sha256 | `6d2b15036316624108f5df820e38effaa6a1269a473249cb689904c4d2334ddd` | `shasum -a 256` → matches the ask's pin |
| Corpus source sha256 | `ceaa909e96d85b99084cf123a42a966cc6a9ce38b01f836e51f7ab7088cc8d5a` | `shasum -a 256` on `…/repositories/SundaeSwap-finance/sundae-contracts/be33466b7dbe/validators/pool.ak` → matches the ask's expected pin, header:6, SOURCE.md:10; read in full (872 lines) |
| Locked fixture | `test/family/locked_fc01/family_vesting_claim.karda` sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` | my `shasum -a 256` → equals the pin in `sections/karda.md:5`; read in full (16 lines) |
| Style authority | `sections/karda.md` (KRD-01..KRD-19) | read in full (338 lines) |
| Phase 8 authority | `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | cited ranges read directly (865-905, 930-987, 1233-1290) |
| Rubric | `REVIEW-RUBRIC.md` | read in full |
| Companion files | SOURCE.md / LIMITATIONS.md / VERIFICATION.md | read in full; treated as claims, audited in §5 |
| W7 selection | `waves/W7-makeup-selection.md:14,37` | CC-0043 recorded "empty record — promoted" — matches the license-disclosure story |
| `aiken.toml:3` (pinned tree) | `license = "Apache-2.0"` | read; `.corpus-provenance.json` `license_files: []` — see N-1 |

## 2. Class 6 — Parse evidence (PASS) and A6 determination

- VERIFICATION.md (karda section, lines 35-40) records: command `dune exec karda --
  check <artifact>` via `_build/install/default/bin/karda`, exit 1, mechanical state
  `parse-rejected-route-prelock`, first diagnostic `karda syntax line 1, column 1-line 1,
  column 1: unexpected character`.
- **Reproduced by me**, exact command from the ask, run from the repo root:
  `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.karda`
  → exit 1, stderr `karda syntax line 1, column 1-line 1, column 1: unexpected
  character` — byte-identical to the recorded diagnostic.
- Control: the same binary on the locked fixture
  `test/family/locked_fc01/family_vesting_claim.karda` → exit 1, the identical
  diagnostic — the rejection is the pre-lock route rejecting locked-surface forms
  (leading `/` comments), exactly the A6 evidence pattern, not an artifact defect.
- `check` is the correct karda subcommand (style-guide verification note: `parse` is not
  a karda subcommand). VERIFICATION.md's karda section uses it.
- A6: (a) every locked-surface form in the artifact is sanctioned — see §3; (b) the
  parse failure is reproduced and logged. → **a6_confirmed = true**.

## 3. Class 2 — Surface legality (PASS)

Every form in the artifact, checked against fixture / Phase 8 authority / style guide /
accepted precedent:

| Form (artifact line) | Sanction |
|---|---|
| `/` comments, one per line (1-326) | fixture:1; authority 983-987; KRD-02 |
| 12-key provenance block (1-12) | KRD-02 / A1 — all keys present |
| `imports:`PlutusV3`PoolDatumV1;` (171) | fixture:2; KRD-03(1)/KRD-14; accepted precedent: CU-110 karda (W4 r2 ACCEPT, accepted-pending-route) uses the identical module form `imports:`PlutusV3`PoolDatumV1;` + `PoolDatumV1.PoolDatum` |
| named lambdas `{[a;b;…] … };`, incl. 3- and 6-param (192, 202, 211, 219, 228, 239, 259, 275) | authority 1266-1268 ("lambdas, application"); accepted precedent: CU-088 karda (W4 r2 ACCEPT) carries a 10-param kernel |
| bindings `name:expr;` (193-295) | authority 867 ("q-style bindings") |
| membership `in`, incl. bound to a name (193-194, 203) | fixture:4; KRD-10; binding-of-membership is a sanctioned composition (binding + membership) |
| scalar `&` conjunction (195, 242, 263-264, 278) | accepted precedent: CU-088 karda lines 192/208/225/244 (W4 r2 ACCEPT) |
| `&/` and `+/` reductions (212, 220, 229) | authority 879-881 (LD-K1 fragment `total:+/amounts; allPositive:&/0<amounts;`); KRD-08; accepted precedent CU-162 karda (W5 r1 ACCEPT) `allHolds:&/…` |
| comparisons `>= <= < =` (220-231, 240-242, 260-262, 276-277) | KRD-15 sanctioned list ("comparisons") |
| `require["msg";cond];` (292) | fixture:4-5; authority 938-939; KRD-07 |
| `0b` literal result (298) | fixture/authority 940-941; KRD-17(b) |
| `tx[`validity;`from]` (292) | documented checked view, authority 978-981 |
| `datum`marketOpen` bracketless right of infix (292) | fixture:5 `…>=datum`deadline` — same shape |
| `PlutusV3.spendingValidator[PoolDatumV1.PoolDatum; poolScoopLogic]` (306-309) | fixture:10-13; KRD-03(3) |
| `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (312) | fixture:16; KRD-05 |

Multi-kernel shape (8 kernels + 1 policy + combinator + export): firmly accepted
precedent — CU-085 karda (W4 r1 ACCEPT, 2 kernels), CU-087 (W4 r2 ACCEPT, 2), CU-088
(W4 r2 ACCEPT, 7), CU-162 (W5 r1 ACCEPT, 3), CU-229 (W5 r1 ACCEPT, 4). No cross-language
leakage: no percent comments, no `plutus: v3` preamble, no `on Tag:` dispatch, no
if/then/else, no dot paths, no artifact-side `cast`/`constrTag` (KRD-04), no invented
syntax (KRD-13). One locked layer throughout (KRD-01). No fabricated imports (A7): the
only import is the datum-module stand-in, the campaign convention accepted since CU-164
(W1 r2: "the artifact itself passes all six classes").

## 4. Class 1 — Fidelity (one repairable finding F-1)

The source's policy-bearing content vs the artifact, walked endpoint by endpoint
(line numbers are pool.ak unless marked):

- **Spend / PoolScoop arm** — market-open fence :261 **rendered** in the policy with the
  correct strict direction (see §7); scooper authorization :243-255 rendered as the
  `scooperSigns` kernel (the index pair is a fast path; the decision content
  "signatory = authorized scooper" is faithfully the conjunction; the `None`-branch
  conditional is recorded, KRD-07 — correct); everything else recorded with accurate
  line cites: settings fetch :89 (settings.ak:88-101 verified — head reference input,
  NFT policy/name/quantity, inline datum, cast), pool-output fetch :98-110/563-573,
  credential checks :117-118/295-303, `count_orders` :132, amortized ceiling division
  :137-140, `pool_input_to_state`/`process_orders` :148-217, count reconciliation :221,
  fee identities :226-231/290-292, circulating-LP carry :288, mint reconciliation
  :236-237/577-599, pool value :269-282/603-681.
- **Spend / Manage arm** :305-333 — recorded (redeemers fold, `Withdraw(Script(…))`,
  index equality :317-324).
- **Mint endpoint** :337-556 — subject honestly disclosed, no entry registered
  (KRD-15(2)); decision cores as kernels: `entryMinted` (CreatePool expected mint
  :435-443 with the CIP-68 (100)/(222)/(333) names from shared.ak:217-241 — verified;
  MintLP :533-546 head-output-holds-1/mint-carries-0 — verified; BurnPool :547-554
  single −1 entry — verified), `sqrtInRange` (shared.ak:162-164 `x*x <= self && (x+1)*(x+1)
  > self`, the unmerged stdlib PR #73 form — verified verbatim; operand mapping exact),
  `feesInLegalRange` (shared.ak:309-314 `fees >= 0 && fees <= 10000` — verified). All
  other CreatePool legs recorded with accurate cites (:359-361/684-692 ordering,
  :365-391 pool-id derivation, :406-422 reserves and creation-fee/ada-sans-fees,
  :446-459 pool value, :464-479 metadata output, :489-499 datum record, :503-508
  address/staking). The header's nuance that CreatePool's mint check is a
  whole-transaction value equality (:443) unlike the scoop arm's own-policy check
  (:586) is **correct** and is separately recorded in LIMITATIONS (line 84).
- **`else(_) { fail }`** :558-560 — recorded ("Any other purpose fails").
- **manage validator** :703-871 — no entry (withdrawal purpose, KRD-15(2)); multisig
  leaf kernels (`keySigns`/`allHold`/`anyHold`/`countSatisfies`) verified against the
  aicone snapshot `lib/sundae/multisig.ak`: type at 11-19 (seven leaves), `satisfied` at
  21-63, Signature `list.has` at 28, AllOf 29-33, AnyOf 34-38, AtLeast
  `required <= list.count` at 39-43 (operand order preserved), Before/After/Script
  44-62 — **every cite exact**. WithdrawFees legs enumerated: :741, :744-750, :758-760,
  :766-775, :777-785, :787-812. UpdatePoolFees: :841-842, :854-861, :864-867 — see F-1.
- **Validator parameters** :52-53 — KRD-19(3) handling exact ("where datum relocation
  would change the policy, record the gap"), with a sound rationale (the pool datum is
  minted by the CreatePool arm the same script gates); no fabricated literals (KRD-12).
- **Datum module** — PoolDatumV1 constrType tag 0, eight source fields in order
  (types/pool.ak:6-34 — verified: `pub type PoolDatum` at line 6, `market_open` at line
  26 exactly as cited); fixture-attested-only field types honestly recorded as the
  datum-library implementation contract. Redeemers carry no policy (KRD-15(4)) — correct:
  every redeemer payload feeds unrendered legs only.

**F-1 (blocking, class 1, repairable) — UpdatePoolFees' datum-integrity invariant is
unrecorded.** Source pool.ak:833-851: the endpoint reads the output datum's
`bid_fees_per_10_thousand`, `ask_fees_per_10_thousand` and `fee_manager`, checks both
fees in legal range (:841-842), then requires `pool_output_datum == PoolDatum { ..datum,
bid_fees_per_10_thousand, ask_fees_per_10_thousand, fee_manager }` (:844-851) — i.e.
**nothing but the two fee fields and the fee manager may change** (the source's own
comment at :863: "make sure we don't touch the assets"; this is the endpoint's central
anti-theft invariant). The artifact header (lines 155-158) names for UpdatePoolFees only
"fees_in_legal_range (stated below), the fee-manager multisig (leaf kernels below) and
the same-address and same-value carry (lines 864-867)"; the karda LIMITATIONS section
(lines 63-88) contains no UpdatePoolFees entry covering :844-851 (its UpdatePoolFees
coverage is the blanket line 65 and the multisig-leaf line 77). The asymmetry is
demonstrable inside the same files: WithdrawFees' analogous carry IS recorded — header
lines 154-155 "the fees-only datum and value carry plus the authorized staking keys
(lines 787-812)" and LIMITATIONS line 76. No silent simplification of anything
*rendered*, and the manage validator deploys nothing (LIMITATIONS line 86), but under
the rubric's class-1 bar ("every policy-bearing … branch … traceable in the artifact or
recorded in LIMITATIONS.md") this one branch is traceable to neither. **Correction
(exact):** extend the header's UpdatePoolFees sentence and add one karda LIMITATIONS
bullet, e.g. — "UpdatePoolFees' fees/fee-manager-only datum carry (pool.ak:833-851: the
output datum must equal the input datum with only the two per-10k fee fields and
fee_manager replaced; Some(fee_manager) at :854 gates the multisig) — equality over
relocated operands, kernel-recordable like countSatisfies; recorded, not rendered."
Optionally state it as a record kernel (see F-2).

## 5. Class 4 — Honesty (PASS) and Class 3 — Idiomaticity (F-2)

Honesty — every testable claim audited, none false:

- Header line cites verified against the full source read: pool 51-561, spend 55-335,
  mint 337-556, manage 703-871, withdraw-zero comment 700-702, else-fail 558-560,
  destructures 66-76/707-716, spent_output 79 (shared.ak:56-62), Script narrowings
  83/118/733/796, expect-casts 61/348-349/570-571/731-732 — **all correct**.
- `is_entirely_after` pin (header lines 80-91): verified in two vendored corpus stdlib
  v2 copies — WingRiders `aiken/build/packages/aiken-lang-stdlib` (CHANGELOG head
  v2.1.0) and HarmonicLabs `aiken-port/…` (v2.2.0), `lib/aiken/interval.ak` sha256
  `d0801ebe…` identical in both; body at the cited lines: inclusive → `point < low`,
  exclusive → `point <= low`, non-finite → False. The sundae `aiken.lock` entry reads
  `aiken-lang/stdlib … version = "v2"` — the "lock pins major v2" claim is accurate, and
  LIMITATIONS honestly notes the pin limitation (corpus-internal vendored copies, not
  the lock's own vendoring).
- `sundae/multisig` provenance (LIMITATIONS line 88): the aicone snapshot
  `repositories/SundaeSwap-finance/aicone/753436d6caea/lib/sundae/multisig.ak` exists;
  module path and `satisfied()` signature match pool.ak's import and call sites; the
  disclosure that its snapshot dir differs from the aiken.lock pin string is accurate.
- Non-finite failure-mode deviation (LIMITATIONS line 82): matches authority 979-981
  (view rejects on access) vs the stdlib's `False` — same transaction verdict, honestly
  recorded as a deviation.
- `allHold`'s empty-vector uncertainty ("the behavior of `&/` on an empty vector is
  unattested on this surface, so the empty case is recorded, not claimed") — honest
  under-disclosure, the safe direction; `anyHold`'s empty-case claim (counts 0, rejects,
  matches `list.any` empty-False) is correct.
- Net acceptance relation stated per KRD-17 (header lines 314-326; LIMITATIONS line 66):
  spending entry rejects every spend — strictly stronger than the source's spending
  endpoint; mint/manage deploy nothing. Verified true of the artifact's code.
- Reviewer field `queued (a senior review is pending; you never self-accept)` — correct
  form for a first-round artifact (the ask's rule: queued-plus-reviewer-id only after an
  earlier round).
- VERIFICATION.md data reproduced exactly (§2). The lane's "no route check run" (
  artifact line 324-326, LIMITATIONS line 88) vs VERIFICATION.md's recorded gate is
  resolved by controller ownership of the gate file (its pascard section carries an
  explicit controller re-gate note); since I reproduced the identical exit+diagnostic,
  the recorded data is genuine, not fabricated. No finding.
- The `&`-conjunction, threshold-count and membership idioms match KRD-08/KRD-10 and
  the FC03 canonical `flags / count:+/flags / enough:count>=2` shape; naming is
  lowerCamelCase throughout with short lowercase per-leg bindings (KRD-11); the fixture
  scaffold comments are reused as in accepted CU-164.

**F-2 (class 3, quality — correction listed since the same text region opens anyway):**
the header's sweep "— all beyond the sanctioned views" (line 155) groups scalar and
equality legs (WithdrawFees' `amount <= initial_protocol_fees` :741; the fees-only
datum/value carry :787-812; UpdatePoolFees' same-address/same-value carry :864-867 — and
F-1's datum carry) with legs whose *fetches* are genuinely beyond the sanctioned views.
By the artifact's own device ("every operand arrives in an already-comparable spelling
by parameter", lines 175-179) those comparisons are spellable as record kernels —
exactly as the mint endpoint's `is_sqrt` comparison and legal-fee range were stated
(`sqrtInRange`, `feesInLegalRange`), and as `countSatisfies` spells a scalar `<=`.
**Correction (exact):** either (a) add the corresponding record kernels (e.g.
`withdrawalWithinFees:{[amount;initialProtocolFees] … amount<=initialProtocolFees …}`
for :741 and a `carryUnchanged` equality kernel for :864-867, in the existing kernel
style), or (b) reword the sweep to pin the inexpressibility on the fetches: "their
operand fetches are beyond the sanctioned views; the comparisons themselves are
kernel-recordable but unstated". Either closes the internal inconsistency between the
stated convention ("the decision cores of the three endpoints, rendered as pure Boolean
kernels", lines 173-175) and the manage endpoint's partial kernel coverage.

## 6. Class 5 — License/provenance (PASS)

- Header carries all A1 keys with values I verified: unit-id, corpus-row CC-0043, repo,
  pin `be33466b7dbe0f8e6c0e0f46ff23737897f45835`, path `validators/pool.ak`, source
  sha256 (verified above), base commit, date 2026-09-30, lane `w7-cu-0043-karda`
  (KRD-19(2) unit-based form), reviewer queued, purpose line with the full dual-purpose
  + second-validator disclosure.
- License: row record `unknown`; W7 user-ruling promotion (settled 2026-09-30, outside
  my scope per the ask); header carries `license: unknown` verbatim; SOURCE.md:11
  matches; LIMITATIONS line 88 discloses the empty corpus record and the
  never-invented-or-upgraded stance. `waves/W7-makeup-selection.md:37` confirms "empty
  record — promoted". Disclosure judged adequate.
- Dual/multi-purpose subject selection disclosed per KRD-15(2)/KRD-18: the spend entry
  is the rendered subject; the mint endpoint and the manage validator are recorded gaps
  registering no entry — the purpose is never swapped (the artifact explicitly declines
  to register a spendingValidator for the mint endpoint because that would swap its
  purpose, header lines 36-44 — the correct reasoning under KRD-15(2)/(3)).

**Non-blocking observations for the controller (not per-cell defects):**

- **N-1 (license fact asymmetry):** the pinned tree's `aiken.toml:3` declares
  `license = "Apache-2.0"` while `.corpus-provenance.json` shows `license_files: []` and
  the row record is `unknown`. This in-tree fact is disclosed in the unit's LIMITATIONS
  only by the cardalog section (line 109), not by karda's. Karda's own disclosure
  ("corpus license record is empty … carried verbatim") is accurate as far as it goes
  and the ruled value governs the header; recording this only as a symmetry note for
  the controller-owned registry disclosure.
- **N-2 (unit posture divergence — reconciliation item per the ask):** SOURCE.md shows
  cabol declaring the MINTING boundary as subject (spend/manage dropped, total reject
  at the boundary decode) while pascard/adabasic/karda render the spending entry with
  mint/manage as disclosed gaps. Each cell's individual disclosure is complete; the
  unit tells its purpose story through two different subjects — controller reconciles.
- **N-3 (same-wave citations):** the artifact cites CU-165/CU-161/CU-115 as convention
  records; those are W7 siblings whose reviews are pending (CU-165/CU-161 karda have no
  prior-round dossier). Not misused: the load-bearing citations (CU-164 posture, CU-084
  no-export, CU-104 arithmetic record) are prior-wave, and every convention used is
  independently grounded in accepted W4/W5 artifacts (§3).

## 7. Spot-check of the one live leg (direction audit)

`require["market not open";tx[`validity;`from]>datum`marketOpen];` (artifact line 292)
vs pool.ak:261 `interval.is_entirely_after(validity_range, datum.market_open)`:
`is_entirely_after` inspects only the interval's **lower** bound (verified body) —
inclusive `low`: `point < low`; exclusive `low`: `point <= low`. Over the documented
effective lower bound (closed t → t, open t → t+1 ms; authority 979-981) both arms
reduce to **strict** `F > point` — the artifact's `>` is correct for this helper, and
the derivation is recorded in the header (KRD-16 method: pin by helper; aiken is not
among the pre-pinned vodka/opshin helpers, so the artifact pinned it from the corpus's
own vendored stdlib v2 — the right move, with the pin's limits disclosed). The KRD-16
citation line in the header cites "authority lines 977-981" for the effective-bound
normalization — accurate. `market_open` is the datum's UNIX-millisecond field
(types/pool.ak:26, verified `Int`) mapped to the module's POSIXTime — the campaign
datum-module convention, gap recorded (LIMITATIONS line 80).

## 8. Checks run (all mine, this session)

1. `shasum -a 256` artifact → `6d2b1503…4ddd` = ask pin.
2. `shasum -a 256` corpus `validators/pool.ak` → `ceaa909e…8d5a` = expected pin; read in
   full (872 lines).
3. Read artifact in full (327 lines); SOURCE.md, LIMITATIONS.md, VERIFICATION.md in
   full; rubric, `sections/karda.md`, locked fixture in full; FC00-FC07 example set
   listed.
4. `_build/install/default/bin/karda check <artifact>` from repo root → exit 1,
   `karda syntax line 1, column 1-line 1, column 1: unexpected character` (= recorded).
5. Same binary on the locked fixture → exit 1, identical diagnostic; fixture sha =
   style-guide pin.
6. Verified `lib/sundae/multisig.ak` (aicone snapshot `753436d6caea`): type 11-19,
   `satisfied` 21-63, leaves 28 / 29-33 / 34-38 / 39-43 / 44-62.
7. Verified `is_entirely_after` in two vendored stdlib v2 copies (v2.1.0 WingRiders,
   v2.2.0 HarmonicLabs; interval.ak sha identical `d0801ebe…`) + sundae `aiken.lock`
   `version = "v2"`.
8. Verified `lib/types/pool.ak` (PoolDatum 6-34 with 8 fields in order; `market_open`
   line 26; redeemers 37-96), `lib/types/settings.ak:88-101`, `lib/shared.ak`
   (spent_output ~56-62, is_sqrt 162-164, pool_token_names 217-241,
   fees_in_legal_range ~309-314).
9. Verified `aiken.toml:3` Apache-2.0; `.corpus-provenance.json` `license_files: []`;
   `waves/W7-makeup-selection.md:14,37`.
10. Precedent verification (reads of artifacts + review dossiers): multi-kernel +
    scalar `&` + multi-param lambdas accepted in CU-085 (W4 r1 ACCEPT), CU-087 (W4 r2
    ACCEPT), CU-088 (W4 r2 ACCEPT), CU-162 (W5 r1 ACCEPT), CU-229 (W5 r1 ACCEPT);
    `PoolDatumV1` import form in CU-110 (W4 r2 ACCEPT, accepted-pending-route); CU-164
    (W1 r2: artifact passes all six classes) for the scaffold/posture.
11. Phase 8 authority ranges read: 865-905, 930-987, 1233-1290.

## 9. What I did NOT check

- No `dune build`/`make` (forbidden by the ask); I used only the prebuilt
  `_build/install/default/bin/karda`, as the ask directed. No other compiler route run.
- The four sibling cells of this unit (cabol/pascard/adabasic/cardalog) — out of scope;
  their artifacts were not read beyond the purpose lines quoted in SOURCE.md.
- Whether the corpus's vendored stdlib v2 copies are byte-identical to the exact
  content the sundae `aiken.lock` content-hash pin selects (the lock does not vendor the
  package in the snapshot; the artifact and LIMITATIONS disclose exactly this limit, and
  the two corpus copies agree with each other — the pin is reasonable, not byte-exact).
- `lib/calculation/process.ak` internals beyond the pool.ak call site :148-217 (the row
  pins `validators/pool.ak`; the artifact describes the walk at interface level and
  records the whole leg as a gap — sufficient; the call site's `validity_range`
  strategy-expiry pass-through is inside that recorded gap).
- Whether the aicone snapshot's `multisig.ak` is byte-identical to what sundae's lock
  would vendor (disclosed by the lane; path + signature + leaf semantics verified).
- `contract_catalogue.jsonl` row fields beyond what the ask stated (corpus snapshot
  metadata; the ask's row facts were taken as given and the artifact's header checked
  against them).
- No claim from SOURCE.md/LIMITATIONS.md/VERIFICATION.md was credited as proof; each
  was either re-verified above or is listed here as unverified.

## 10. Corrections for the fresh revise lane (exact; rubric §2)

1. **F-1 (class 1, blocking):** record UpdatePoolFees' datum-integrity invariant — add
   to the header's UpdatePoolFees sentence and as one karda LIMITATIONS bullet:
   "UpdatePoolFees' fees/fee-manager-only datum carry (pool.ak:833-851, with the
   Some(fee_manager) unwrap at :854 gating the multisig): the output datum must equal
   the input datum with only bid/ask fees per-10k and fee_manager replaced — equality
   over relocated operands, kernel-recordable like countSatisfies; recorded, not
   rendered."
2. **F-2 (class 3):** in the same header region, either add the record kernels for the
   spellable manage-endpoint comparisons (:741; :864-867) in the existing kernel style,
   or replace the sweep "— all beyond the sanctioned views" with "— their operand
   fetches are beyond the sanctioned views; the comparisons themselves are
   kernel-recordable but unstated".

No other change. The artifact's locked-surface code forms, the policy, the combinator
and the export are not to be altered (they pass classes 2-6 as they stand).
