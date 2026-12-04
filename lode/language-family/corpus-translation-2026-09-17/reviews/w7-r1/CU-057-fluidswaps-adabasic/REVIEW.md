# REVIEW — CU-057-fluidswaps x adabasic (W7 r1)

- **Verdict: ACCEPT** (zero findings across all six rubric classes; record as accepted-pending-route — a6_confirmed is true and the base-pin parse route rejects the locked surface, which is evidence, not a defect)
- **a6_confirmed: true** (every locked-surface form the artifact uses is authority-sanctioned — verified form-by-form against the locked fixture, the Phase 8 authority LD-A3/LD-A4, and `sections/adabasic.md`; and the parse failure is reproduced and logged below, byte-identical to VERIFICATION.md)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md); date 2026-09-30; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present: `git log --oneline -1 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `2c2700dcc review(stage0): accept finite R4 exit correction`). W7 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.abas` (116 lines; sha256 verified below)
- **Source of record:** FluidTokens/ft-cardano-fluidswaps-sc @ cf50edf86ffce037a2337ea834bc7d11a7079b56, `validators/swap.ak` — read in full this session (131 lines; sha256 verified below). Support files `lib/redeemer.ak` (19 lines) and `lib/constants.ak` (5 lines) also read in full to audit the artifact's citations.

---

## Per-class findings

### 1. Fidelity — PASS (no finding)

Every policy-bearing literal, branch, operator, and state transition of the source is
either traceable in the artifact or recorded in `LIMITATIONS.md` (adabasic section,
lines 43-57). Full trace, each row independently checked against the pinned file:

| Source element | swap.ak | Artifact (.abas) | Record |
|---|---|---|---|
| spend purpose; `else(_) { fail }` | 19-24, 52-54 | `SPENDING CONTEXT Ctx` (:84) | LIMITATIONS :50 |
| Redeemer dispatch `when redeemer is` | 25-49 | `SELECT CASE REDEEMER` `CASE Claim/Cancel` (:87-108) | — |
| Claim: `sha2_256(preimage) == hashed_password` | 29 | `REJECT "claim cannot be verified"` (:99) | LIMITATIONS :47 |
| Claim: BTC signed-message framing (double sha2_256, `#"18"` ++ magic, 1-byte BE length) | 27, 65-81 | fail-closed REJECT (:99) | LIMITATIONS :47; banner :20-22 |
| Claim: ETH framing (keccak_256, `#"19"` ++ magic, decimal-ASCII length) | 28, 83-97 | fail-closed REJECT (:99) | LIMITATIONS :47; banner :22-24 |
| Claim: secp256k1 ECDSA or-verification | 30-41, 99-101 | fail-closed REJECT (:99) | LIMITATIONS :47 |
| Cancel: `Finite(begin) -> begin > deadline`, `_ -> False` | 46, 57-63 | `REQUIRE Ctx.ValidityStart > SwapTerms.Deadline` (:106) | LIMITATIONS :48 (open-bound one-tick divergence, below) |
| Cancel: `list.has(self.extra_signatories, owner_ada_pubkey_hash)` | 47 | `REQUIRE SwapTerms.OwnerAdaPubkeyHash IN Ctx.Signers` (:107) | banner :62-63 (ABA-15 mapping) |
| 4 consumed validator params | 13-17 | datum fields (banner :35-37; :106-107 consume `Deadline`, `OwnerAdaPubkeyHash`) | LIMITATIONS :44 (ABA-24(3) relocation, CU-029/CU-041 pattern) |
| `_owner_external_chain_pubkey` unused 5th param | 15 | not relocated | LIMITATIONS :45 |
| `_datum: Option<Data>` ignored by source | 20 | typed `DIM` requires decode (:85) — fail-closed tightening | LIMITATIONS :46 |
| `_own_ref` unused binding | 22 | not translated | LIMITATIONS :52 |
| off-chain test fixture (consts + `test validation()`) | 103-130 | not translated | LIMITATIONS :51 |

Checks I ran on the disputed edges:

- **Cancel timing fence.** The source compares the **raw** finite lower bound
  (`swap.ak:59-61`: `Finite(begin) -> begin > deadline`, ignoring the bound's closure
  flag; `_ -> False` at :61-62 for non-finite). The artifact spells strict `>` on the
  effective lower bound `Ctx.ValidityStart` (:106). Per LD-A3
  (`PHASE8-DESIGN-ACTIONS.html`, AdaBasic LD-A3 card: "A finite closed lower bound `t`
  returns `t`; a finite open lower bound returns `t + 1` millisecond. Infinite and
  malformed lower bounds reject when the property is evaluated"):
  closed bound → `t > d` on both sides, **exact**; open bound at `t == d` → source
  rejects, artifact accepts (`t+1 > d`) — **one tick wider**, recorded at LIMITATIONS :48
  and banner :66-69; non-finite → source `_ -> False`, artifact evaluation-reject —
  **match**. This is exactly the disclosure whose absence was the (since-repaired)
  CU-027 W5-r1 F-1 finding; CU-057 carries it in both the header banner and
  LIMITATIONS. The `>` spelling itself is the sanctioned strict form (ABA-21; accepted
  CU-005 `.abas:43`, CU-041 `.abas:41`).
- **Claim leg posture.** Fail-closed `REJECT` per ABA-22 rung (b): every construct the
  leg needs (redeemer payload binding, sha2_256/keccak_256, byte equality, ECDSA
  verification, framing byte algebra, boolean or) is an ABA-20 gap — I verified the
  crypto-predicate row against the style guide's ABA-20 table ("Crypto predicates
  (`SHA2_256_EQ`) — pre-lock only (`FC06 port.abas:17`)") and against
  `examples/family/contracts/FC06-htlc-hashlock/adabasic/port.abas:17`, which is indeed
  `REQUIRE SHA2_256_EQ(preimage, hashlock)` inside pre-lock `MATCH … WHEN AS` syntax.
  The CU-017 one-message-per-leg ladder idiom is followed; the net acceptance relation
  is stated (LIMITATIONS :49: Cancel identical on closed/non-finite; Claim always
  rejects; datum tightening makes the artifact accept strictly fewer spends than the
  source on the closed-bound class) — the ABA-22 mandatory sentence is present and, on
  my independent derivation above, true.
- **Citation audit.** Every swap.ak/redeemer.ak/constants.ak line citation in the
  banner and LIMITATIONS was checked against the pinned files and is accurate:
  swap.ak:15, 20, 26-44, 29, 30-41, 45-48, 47, 52-54, 57-63 (59-61), 65-81, 83-97,
  99-101, 103-130; `lib/redeemer.ak:16-19` (`pub type SwapRedeemer { Claim{…} / Cancel }`
  — Claim at 16-17, Cancel at 18, exactly as cited); `lib/constants.ak:1-2, 4-5`
  (`magic_btc = @"Bitcoin Signed Message:\n"`, `magic_eth = @"Ethereum Signed
  Message:\n"` — the banner's framing descriptions match byte-for-byte).
- **Purpose.** The catalogue row CC-0057 (`catalogue/tables/contract_catalogue.jsonl:57`,
  read-only) labels the repo's script purpose "Spending + minting", but `grep -rn "mint"`
  over the pinned snapshot's `validators/` returns nothing — the pinned source of record
  contains only a `spend` handler plus `else(_) { fail }`. The artifact's
  `purpose: spending` matches the subject exactly; no purpose swap, and no expressible
  second purpose was dropped.

### 2. Surface legality — PASS (no finding)

Form-by-form sanction check of every construct in the artifact body (:79-116):

- `CONTRACT FamilyFluidSwaps` … `END CONTRACT` — ABA-01, fixture :1/:15 shape.
- `TARGET PlutusV3` — fixture :2; the pre-lock dotted spelling is the ABA-03 DON'T.
- `USES FluidSwapDatumV1` — fixture :3 shape (`USES VestingDatumV1`); naming follows the
  accepted CU-017 `EscrowDatumV1` / CU-029 `SimpleTransferDatumV1` / CU-041
  `VestingDatumV1` convention. No schema product provides it (my grep of `src/` for
  `FluidSwapDatum`/`VestingDatumV1` returns nothing) — the locked fixture's own
  `VestingDatumV1` equally has no product, and LIMITATIONS :53 records exactly this
  ("resolves to no product at base — same accepted-pending-route status as the locked
  fixture's own USES VestingDatumV1"). Verified consistent, not fabricated.
- `VALIDATOR Swap` + indented `SPENDING CONTEXT Ctx` — ABA-04, fixture :5-6.
- `DIM SwapTerms AS FluidSwapDatum = Ctx.Datum` — ABA-07, fixture :7 form.
- `SELECT CASE REDEEMER` / `CASE Claim` / `CASE Cancel` / `CASE ELSE` /
  `REJECT "…"` / `END SELECT` — ABA-12; the LD-A4 supplemental example verbatim in
  shape (including `CASE ELSE REJECT "unsupported redeemer"`); CASE ELSE here is
  defensive totality over a total source `when`, explicitly sanctioned by LD-A4
  ("SELECT CASE keeps an explicit CASE ELSE when totality requires it") and disclosed
  (LIMITATIONS :50).
- `REQUIRE Ctx.ValidityStart > …` — ABA-14/ABA-21 (accepted CU-005/CU-041 form).
- `REQUIRE … IN Ctx.Signers` — ABA-15, fixture :10.
- `ACCEPT` — ABA-05, fixture :13.
- Apostrophe comments only; four-space indent per level; uppercase keywords; PascalCase
  names — ABA-02/17/18. No `*>`, no `WITH` nesting, no `MATCH/WHEN`, no `TRANSACTION_*`
  or crypto builtins, no cross-language leakage, no embedded UPLC, no pseudo-imports
  (A7), no invented syntax anywhere in the file (I read all 116 lines).

Route behavior is not the legality test, and the evidence confirms the locked surface:
my parse run (below) fails at `:80:1` on `TARGET PlutusV3` — the same ABAS-E2101 with
which the route rejects the locked fixture itself (`family_vesting_claim.abas:2:1`,
reproduced below). Per A6 and the ask's wave law this is recorded evidence, not a
defect.

Subject selection: the pinned subject `validators/swap.ak` is controller-designated
(`waves/W7-makeup-selection.md:41`, row 57 "empty record — promoted"), and all five
unit artifacts pin the same source-path and purpose (my header grep of
CU-057-fluidswaps.{cabol,pascard,abas,karda,clog}) — no unit-level posture divergence.
ABA-23 is not triggered (the pinned source defines an on-chain validator). See
non-blocking observation N-2 for the sibling validators.

### 3. Idiomaticity — PASS (no finding)

The artifact reads like the canonical FC00-FC07 examples and the accepted corpus
precedents: provenance header then prose banner then linear skeleton (CU-017/029/041
house shape); one `REJECT` message per inexpressible leg with the source policy quoted
in the case comment (CU-017 ladder, ABA-22); linear `REQUIRE`s in policy order with
rationale comments (ABA-10); naming `FamilyFluidSwaps` / `Swap` / `Ctx` / `SwapTerms` /
PascalCase datum fields per ABA-17; layout identical to the accepted precedents
(`SELECT CASE` at 4 spaces, `CASE` at 8, body at 12). No non-idiomatic-but-legal
construct found — no rewrite suggestions needed.

### 4. Honesty — PASS (no finding)

Every testable claim in SOURCE.md and LIMITATIONS.md (adabasic sections) was audited
against reality; none is overstated, none missing, none fabricated:

- Artifact sha256 `77572805…5344d` (SOURCE.md :33) — my own shasum matches.
- Source sha256 `3cb668dd…c6f02` — my own shasum on the pinned file matches.
- All line citations — verified accurate (class-1 table above).
- Open-bound one-tick derivation — re-derived from LD-A3's stated semantics; correct,
  and disclosed in both banner (:66-69) and LIMITATIONS (:48), including the honest
  "paper derivation … not executed" lane-uncertainty note (LIMITATIONS :57).
- Net acceptance relation — present and correct (LIMITATIONS :49).
- `USES FluidSwapDatumV1` no-product status — verified against `src/` grep.
- License `unknown` recorded verbatim; corpus catalogue row 57 has an empty license
  record (verified), `licenses/FluidTokens/ft-cardano-fluidswaps-sc/` empty and
  `.corpus-provenance.json` `license_files: []` at the pin (corroborated by the
  campaign dispositions record, `corpus-idiomatic/cardano-2026-08-29/dispositions.jsonl`
  row CC-0057, read-only); the repo root indeed carries no LICENSE file (my listing of
  the pinned snapshot).
- W7 promotion disclosure — matches `waves/W7-makeup-selection.md` and dispositions
  (user rulings 2026-09-30, empty-record group).
- "Parse route not run by the lane; controller owns the A5/A6 record" (LIMITATIONS :55)
  — consistent with VERIFICATION.md, whose adabasic entry I reproduced exactly.
- Reviewer stays `queued` — correct for round 1 (coverage.jsonl: review "queued (W7 r1)").

### 5. License/provenance — PASS (no finding)

Header (:1-12) carries all twelve A1 fields with correct values: unit-id
CU-057-fluidswaps, corpus-row CC-0057, source-repo, source-commit
cf50edf86ffce037a2337ea834bc7d11a7079b56, source-path validators/swap.ak,
source-sha256 (verified), license unknown (verbatim, correctly disclosed as an
empty-record W7 user promotion — the ask directs judging the disclosure, which is
accurate; the underlying ruling was settled by the user 2026-09-30), purpose spending,
base-commit 2c2700dcc… (verified present via git), date 2026-09-30, lane
w7-cu-0057-adabasic (matches coverage.jsonl), reviewer queued (correct — this is round
1; the parenthetical gloss is precedented, see N-1).

### 6. Parse evidence — PASS (no finding)

VERIFICATION.md (:28-33) records the mechanical gate: command, exit 1, mechanical
state `parse-rejected-route-prelock`, first diagnostic
`…CU-057-fluidswaps.abas:80:1: [ABAS-E2101] TARGET requires a dotted target name`.
I reproduced it myself (exact command and output in "Checks run", C-3/C-4) — exit code
and diagnostic are byte-identical. A6 determination: every locked-surface form used is
authority-sanctioned (class 2 above) AND the parse failure is reproduced and logged →
**a6_confirmed = true**, verdict recorded as accepted-pending-route per the verdict law.

---

## Non-blocking observations (no revise demanded)

- **N-1 — reviewer-field gloss.** Header :12 reads
  `reviewer: queued (a senior review is pending; you never self-accept)`. The value is
  `queued` plus a parenthetical gloss; 125 prior `.abas` artifacts carry the bare form
  and 29 carry the gloss (dates 2026-09-24 through 2026-09-30, i.e. an established
  variant across accepted waves, not a W7 deviation). All required data present and
  correct; no action.
- **N-2 — sibling validators outside the subject (controller reconciliation note).**
  The pinned repo also contains `validators/global.ak` (a second spend validator over
  the `Redeemer` Send/Stake shape), `validators/hashes.ak` and
  `validators/signatures.ak` (helper modules, zero `validator` declarations — grep).
  The cell's subject `validators/swap.ak` is controller-designated
  (`W7-makeup-selection.md:41`; the dispositions note itself names
  "swap/global/signatures/hashes") and applied uniformly across the unit's five
  languages (my header grep). Per the ask's wave law this is a unit-level subject
  reconciliation item for the controller, not a per-cell defect; the adabasic cell
  discloses its subject precisely in the banner (:14-15 "validator swap,
  validators/swap.ak:12-55").

---

## Checks run (exact commands and outputs, this session)

- **C-1** `shasum -a 256 /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.abas /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/FluidTokens/ft-cardano-fluidswaps-sc/cf50edf86ffc/validators/swap.ak`
  → `77572805a0a69f6a3078836dded0e5b9532e1ece3ef773e56df6f65503f5344d  …abas`;
  `3cb668dd57883bc25e18d34813eaf66beb68388b281878b0e359f351dd3c6f02  …swap.ak` —
  both match the ask's expected pins.
- **C-2** `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas`
  → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches the
  style guide's authority pin (evidence tier 1 intact).
- **C-3** `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.abas`
  (cwd `/Users/angerman/Projects/zw3rk/cabol`) → exit **1**; output:
  `/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.abas:80:1: [ABAS-E2101] TARGET requires a dotted target name`
  — byte-identical to VERIFICATION.md :33. No build was run; the pre-existing install
  binary was used as the ask directs.
- **C-4** `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
  → exit **1**; output:
  `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`
  — the route rejects the normative fixture itself at the same locked `TARGET` form,
  confirming the artifact's rejection is the pre-lock-vs-locked surface gap (A6
  evidence, not a defect).
- **C-5** Full reads this session: the artifact (116 lines), `swap.ak` (131 lines),
  `lib/redeemer.ak` (19), `lib/constants.ak` (5), SOURCE.md / LIMITATIONS.md /
  VERIFICATION.md, `REVIEW-RUBRIC.md`, `sections/adabasic.md` (ABA-01..24),
  the locked fixture, the LD-A3/LD-A4 cards of `PHASE8-DESIGN-ACTIONS.html`
  (sed :700-800), `FC06-htlc-hashlock/adabasic/port.abas` (:10-25; crypto predicate at
  :17 confirmed pre-lock), and accepted precedents CU-017 / CU-029 / CU-041 `.abas`.
- **C-6** `grep -rn "mint" <pinned snapshot>/validators/ <pin>/aiken.toml` → no
  matches (no mint policy in the pinned subject set).
- **C-7** Corpus catalogue (read-only): `catalogue/tables/contract_catalogue.jsonl:57`
  → CC-0057 FluidSwaps, category "DeFi / exchange", license field empty.
- **C-8** `waves/W7-makeup-selection.md:41` → row 57 CU-057-fluidswaps,
  validators/swap.ak, "empty record — promoted".
- **C-9** `corpus-idiomatic/cardano-2026-08-29/dispositions.jsonl` row CC-0057
  (read-only) → deferred-unknown-license, user-promoted 2026-09-30 to W7;
  `license_files: []` at the pin; validators "swap/global/signatures/hashes".
- **C-10** `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-057 rows
  (read-only) → adabasic: lane `w7-cu-0057-adabasic`, sha `77572805a0a69f6a…`,
  parse_exit 1, state authored-pending-review, review "queued (W7 r1)".
- **C-11** `git log --oneline -1 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` →
  `2c2700dcc review(stage0): accept finite R4 exit correction` (base pin present; git
  used read-only; no branch switch, no writes).
- **C-12** `grep -h "' reviewer:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas | sort | uniq -c`
  → 125 bare `queued`, 29 parenthetical gloss (N-1 evidence).
- **C-13** `grep -rn "FluidSwapDatum\|VestingDatumV1" --include="*.ml" src/` → no
  matches (no schema product for either the artifact's or the fixture's datum module).
- **C-14** Header grep across the unit's five artifacts
  (CU-057-fluidswaps.{cabol,pascard,abas,karda,clog}) → all pin
  `source-path: validators/swap.ak` and `purpose: spending` (no unit posture
  divergence).

## What I did NOT check

- I did not run `dune build` or `make` (prohibited by the ask). The parse gate used the
  pre-existing `_build/install/default/bin/adabasic`. I cannot attest which tree that
  binary was built from (the working tree carries modifications to `src/cli_args.ml`
  and `src/midnight/backend.ml` per git status — neither is the adabasic frontend);
  my reproduced diagnostic matches the controller's VERIFICATION.md record exactly,
  which is the A5 comparison the rubric asks for.
- The open-bound one-tick divergence is a paper derivation from LD-A3's stated
  `Ctx.ValidityStart` semantics; no semantics runtime was executed to confirm it (none
  is runnable at this pin; the derivation method is the same the campaign's own
  CU-027 W5-r1 review used).
- I did not review the unit's other four language cells (separate reviews per plan);
  unit-level statements rest on SOURCE.md's list plus my C-14 header grep, not on full
  sibling-artifact reads.
- Per bias control (plan §9), no claim in SOURCE.md/LIMITATIONS.md was credited as
  proof: every audited claim was re-derived from the pinned files, the corpus
  catalogue/dispositions, coverage.jsonl, git, or my own command output.
- I did not judge the underlying license-promotion ruling (user-settled 2026-09-30);
  I judged only the disclosure, which is accurate.
- The claim that closed bounds are "the class ledgers emit" rests on campaign
  precedent (CU-005/CU-041/CU-027 analyses), not on independent node-behavior
  verification this session.

## Provenance of this review

Reviewer: GLM-5.3 (fourth review-provider substitution, user direction 2026-09-28;
see CLAUDE.md). Fresh context; reviewer is not the author lane. Hashes of everything
audited are in `SHA256SUMS` beside this file. My only writes are REVIEW.md and
SHA256SUMS inside this dossier directory.
