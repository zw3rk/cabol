# REVIEW (W4 round 1) — CU-110-opshin-example-pool-validator x pascard

**VERDICT: ACCEPT** (coverage: **accepted** — the route parses this artifact clean, exit 0,
so it is plain accepted, not accepted-pending-route; **a6_confirmed: true**) — zero findings
in all six rubric classes. The artifact is a route-register PAS-17 shell-2 translation of
the OpShin pool validator: the purpose leg and the redeemer dispatch are the expressible
subset, and every policy leg below the expressive subset (all of the AMM policy) is
recorded in the pascard section of LIMITATIONS.md with a style-rule citation, with the net
acceptance relation stated in both the header and LIMITATIONS. The mechanical gate
reproduces byte-exactly: exit 0, parsed-clean, first diagnostic line `name:
OpshinExamplePoolValidator`. A3 was judged by the evidence registers, not by route
acceptance; every form used is route-register-sanctioned, and the route happens to accept
it — the CU-107 W3-r1 precedent's exact situation.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.pascard`
- Artifact sha256: `6fd01b451ea90473f502493f8552d2c89d6c27f043b8d9b4d6ffd3af097b41f1` (matches
  the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0110 (OpShin example — Pool validator, category Pool / shared state, MIT)
  per the ask; corroborated at `waves/W4-selection.md:72` ("CU-110-opshin-example-pool-validator | CC-0110 pool / shared state | MIT", read this session)
- Corpus source of record: `…/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/pool_validator.py`,
  sha256 `8fa5826aaffb55c75c89bab3c638e48bc0a1c06047630914099054bfe62241c7` — re-verified
  this session with `shasum -a 256`, matches the header/SOURCE.md pin; read in full (131 lines)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git log --oneline
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f..HEAD -- src/pascard` is empty (ran this
  session) — the working-tree pascard parser is the baseline parser, so my parse-gate
  reproduction is baseline-valid

## Reviewer identity

Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 direction after the Kimi allowance was
exhausted (fourth substitution, CLAUDE.md); date 2026-09-28; W4 review round 1 (campaign
plan T-21). Reviewer is not the author lane; the translator's self-report was never seen or
requested (bias control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were
assembled by the controller and were audited against reality; none of their claims was
credited as proof.

## Class 1 — Fidelity (blocking): PASS

Source policy inventory (`pool_validator.py`, read in full) against the artifact and the
pascard section of LIMITATIONS.md (`LIMITATIONS.md:26-39`):

| Source element (source lines) | Disposition | Evidence |
|---|---|---|
| redeemer `int` with `DexRedeemerSwap = 0`, `DexRedeemerDepositLiquidity = 1`, `DexRedeemerWithdrawLiquidity = 2` (:13-15) | enum `type DexRedeemer = (Swap, DepositLiquidity, WithdrawLiquidity);` in source constant order — Constr 0/1/2, wire positions preserved (PAS-18); shared `DexRedeemer` prefix lifted into the type name; the int→Constr wire-shape change is an **ABI deviation, recorded**, fail direction adjudicated below | artifact :99; header :15-21, :58-65; LIMITATIONS pascard :35 |
| non-`Spending` purpose → `assert False "Invalid purpose"` (:62-65) | `purpose spending` clause — the source's only purpose is spending; no dual-purpose subject to choose | artifact :98; header :13-15 |
| redeemer dispatch if/elif + final `assert False "Invalid redeemer"` (:107-130) | 3-arm exhaustive `case`, arms in enum/constant order (immaterial for mutually exclusive Constr tags; PAS-18 cares about the declaration order, which matches); an undeclared redeemer matches no arm and rejects | artifact :101-111; header :15-20 |
| `assert quantity_of_asset(own_input.value, pool_nft) == 1` (:98) | **dropped, recorded fail-open** — own-input Value access and quantity lookup inexpressible (PAS-15(12),(11)) | header :23-25; LIMITATIONS pascard :26 |
| `find_own_output` output scan with early return (:51-56, :73) | **dropped, recorded** — loops/functions/partial lookups (PAS-15(6)/(7)/(8)) | header :30-31; LIMITATIONS pascard :27 |
| in/out reserve reads `quantity_of_asset`/`quantity_of` (:18-26, :76-80), `new_minted_lp = quantity_of(tx.mint, …)` (:74) | **dropped, recorded** — Value and mint lookups inexpressible; the evidenced mint guards are correctly NOT reused: `MintsExactlyOne`/`AuthoritySpent` would fabricate conditions the source never states (PAS-11; CU-104/CU-113 precedent — both verified this session at `CU-104-…-lp-minting-policy.pascard` and `CU-113-…-wrapped-token.pascard:40-41`, which decline the same guards with the same reasoning) | header :23-29; LIMITATIONS pascard :26, :29 |
| inline `SomeOutputDatum` requirement + 6-field destructure (:82-96), `NoScriptHash` check (:99-100) | **dropped with the scan, recorded** — output-datum access, reference-script projection inexpressible | LIMITATIONS pascard :28 |
| datum tuple `Tuple[AssetClass, AssetClass, AssetClass, PolicyId, int, int]` (:68-71) via `resolve_datum_unsafe` | **datum ABI uncarried, no datum record declared** — AssetClass/PolicyId/TokenName field types not declarable (PAS-04/PAS-15(10): only `PaymentKeyHash`/`Integer` evidenced) and no field is consumed by any expressible guard; the CU-016 convention (verified this session: `CU-016-…-editable-nft.pascard` — "no datum record is declared and the datum ABI is uncarried", ACCEPT W3-r1). Adjudication below | header :45-56; LIMITATIONS pascard :34 |
| datum-continuity equalities token_a/token_b/pool_nft/lp_token/swap_fee (:101-105) | **dropped, recorded** — output-datum access plus equality operator inexpressible (only `>=` evidenced, PAS-15(11)) | LIMITATIONS pascard :30 |
| Deposit/Withdraw LP-accumulator continuity + `new_minted_lp > 0` / `< 0` (:107-118) | **dropped, recorded** — mint read + arithmetic (PAS-15(11)) | LIMITATIONS pascard :31 |
| k-bound `out_minted_lp_tokens^2 <= out_a_amount * out_b_amount` (:110-118) | **dropped, recorded** — multiplication unexercised (PAS-15(11)) | LIMITATIONS pascard :32 |
| `check_swap` fee invariant with clamped `get_diff`, `fee_den = 1000` (:29-48, :36, :119-128) | **dropped, recorded** — +,-,*,if/else (PAS-15(5),(11)); `fee_den` correctly not declared as a const (nothing expressible consumes it; PAS-21(3) no fabricated placeholders) — verified: the artifact declares no `const` | header :40-43, :54-56; LIMITATIONS pascard :33 |
| assert message strings ("Invalid purpose", "Missing own output", …) | dropped — no reject channel on this surface (PAS-07/PAS-15(4)); a failed require aborts | LIMITATIONS pascard :36 |
| no signers / validity interval / deadlines / payment checks in source | none added — verified against the full source read: the source references no signatories, validity range, or time | header :79-81 |
| `typing` / `opshin.prelude` imports (:2-3) | library plumbing, not translated — correct | — |

Posture check (PAS-19): the whole per-branch policy is below the expressive subset, so the
ladder's rung is the reviewer's call, exactly as the header invites ("the whole policy is
inexpressible, so review sets the posture", header :69-70). **Set by this review: rung (c)
bare accept in every branch, documented fail-open — confirmed.** Rung (a) is empty (no
source leg is spellable on either register — verified above item by item); rung (b)
fail-closed has no honest spelling on this surface: there is no reject statement
(PAS-15(4)) and no evidenced unsatisfiable guard, and fabricating a signer-set, deadline,
or mint guard to force rejection would state policy the source never makes — the same
no-fabrication principle the lane itself applied in declining `MintsExactlyOne`/
`AuthoritySpent`. This is the accepted precedent line: CU-084 pascard (pilot r1 ACCEPT,
bare accept against a source spend validator, "a recorded deviation, not a silence",
`.pascard:26-27,52-53`), CU-016 pascard (W3-r1 ACCEPT, both branches bare accept, datum
ABI uncarried), CU-104 pascard (W3-r1 ACCEPT, bare accept, PAS-19(c)) — all read this
session. The sibling languages' fail-closed postures (adabasic/karda/cardalog,
LIMITATIONS :53, :67, :86) are per-language choices their own surfaces can spell
(reject-all has a form there); per-language postures legitimately differ (cardalog
LIMITATIONS :91 says exactly this).

Net acceptance relation: the header's "weaker, … on the artifact's decodable redeemer
domain every source-accepted spending execution is accepted … and source-rejected
executions pass here" (:67-78) checks out against the source: the artifact adds no value,
datum, output, or arithmetic constraint, so missing/malformed datums, an absent or altered
continuing pool output, reference-script pool outputs, unbacked LP mints/burns, and
invariant-violating swaps all pass — each is a real source rejection (:55, :88, :100,
:107-128). The "decodable redeemer domain" qualifier is honest: source-ABI Integer
redeemers do not decode (see adjudication A below), so the weaker-than claim is scoped to
the artifact's Constr enum domain.

**Adjudication A — redeemer-ABI fail direction (LIMITATIONS pascard :39 item 1, requested
by the lane): fail-closed.** A source-ABI Data `I(0)`/`I(1)`/`I(2)` redeemer does not
decode into `Constr 0`/`Constr 1`/`Constr 2`, so source-ABI clients are rejected; nothing
the source rejects is accepted on redeemer grounds. Identical adjudication to the accepted
CU-107 W3-r1 review (same opshin int-redeemer shape, `reviews/w3-r1/CU-107-…-pascard/REVIEW.md`
§Class 1, read this session); with the direction disclosed in the header (:58-65) and
LIMITATIONS (:35), this is a recorded ABI deviation, not a fidelity break.

**Adjudication B — no datum record (LIMITATIONS pascard :39 item 3, requested by the
lane): declining the coarsened 6-field record is correct.** A coarsened record would
fabricate nominal types for AssetClass/PolicyId/TokenName (PAS-15(10)) and would reject
every source-valid datum at the binding — the source's datums carry Constr-0 AssetClass
records and byte-string PolicyIds, which cannot decode into `PaymentKeyHash`/`Integer`
fields — converting the disclosed fail-open posture into an accepts-nothing artifact while
pretending to carry the datum ABI. No field is consumed by any expressible guard. CU-016
(W3-r1 ACCEPT) is the controlling precedent; the CU-107 record choice is distinguishable
(there, datum fields fed expressible `ValuePaidToAtLeast`/`SignedBy` guards).

No policy-bearing literal, branch, or operator of the source is missing without a
limitations entry; purpose is not swapped; nothing is added the source does not state.

## Class 2 — Surface legality (blocking): PASS

Judged by sanction, not route acceptance. Every form is route-register (PAS-17 /
FC00–FC07), each verified this session:

- Shell: exactly PAS-17 shell 2 — `program N;` / `params Context` / `purpose spending` /
  type declaration / `begin … end.` (artifact :96-100). Byte-shape identical to the
  accepted CU-112 (`CU-112-…-vesting.pascard:45-52`) and CU-107
  (`CU-107-…-validator.pascard:95-104`), both read this session. No era clause and no
  mint forms, so the W4 v3-pragma-plus-mint-forms composition hazard does not apply —
  this is a spending artifact with no mint guard.
- `type DexRedeemer = (Swap, DepositLiquidity, WithdrawLiquidity);` — the FC05:13 /
  FC06:14 enum form (PAS-04); a 3-constructor enum is the accepted CU-005 precedent
  (`type AuctionAction = (Bid, Withdraw, Settle);`, `CU-005-…-aike.pascard:45`, verified
  this session).
- `case Context.Redeemer of` with bare constructor labels, `begin … end` per branch,
  exhaustive over the declared enum, no default branch — FC05:15-26 (PAS-06), read this
  session. Punctuation byte-matches FC05: non-final branch closes `end;` (artifact :104,
  :107), final branch closes bare `end` (:110), the case closes bare `end` (:111), then
  the program's `end.` (:112).
- Lone bare `accept` as a branch body — FC00:4 (`begin accept end.`) and the accepted
  CU-016 branch shape (`Spend: begin accept end;`), both read this session; PAS-07.
- Mechanical scans run this session over the code area (lines 96-112, isolated with
  `sed -n '96,112p'`): zero hits for
  `reject\(|while|for |function|procedure|uses |plutus|data record|data variant| and | or |Option|Some\(|None|PosixTime|Sha256|Message`, zero hits for a literal tab, zero hits for a
  standalone `if`. (The tokens `MintsExactlyOne`/`AuthoritySpent` appear only in the
  `(** … *)` provenance prose at header :26-28, where they are being declined — not in
  code.)
- No cross-language leakage (no Aiken `when … is`, no PlutusTx type signatures, no
  Haskell snake_case plumbing in code), no invented syntax, no locked-only forms (`uses`,
  `plutus v3`, `var`/`as` downcasts, parenthesized `require(…)` appear nowhere in code).

## Class 3 — Idiomaticity (quality): PASS

The body reads as the FC05 vault shape instantiated for this source — same clause order,
same case punctuation, same accept rhythm — with the lone deviation from FC05 (no `require`
guards) being the PAS-19(c) posture itself, precedent-sanctioned (CU-016's branches are
byte-for-byte the same lone-accept shape). Program name `OpshinExamplePoolValidator` is
the unit slug in PascalCase (PAS-14), matching the accepted CU-107
(`OpshinExampleNftMarketplaceValidator`) / CU-104 (`OpshinExampleLpMintingPolicy`) pattern;
the parse gate's `name:` output confirms it. Type name `DexRedeemer` PascalCase; bare
PascalCase constructor labels — the prefix lift from the source's `DexRedeemer*` constants
is recorded in the header (:15-17). Lane id `w4-cu-0110-pascard` follows the accepted wave
convention (`w3-cu-0107-pascard`, `w3-cu-0104-pascard`, `w3-cu-0016-pascard`). No
non-idiomatic-but-legal construct found; zero idiomaticity findings.

## Class 4 — Honesty (blocking): PASS

Every auditable claim in the companions was tested against reality; none overstated, none
fabricated:

- VERIFICATION.md pascard (:18-21) claims exit 0 / parsed-clean / first diagnostic `name:
  OpshinExamplePoolValidator` — reproduced byte-exactly this session (command in class 6).
- Every header source-line citation was spot-checked against the full source read: :6-11,
  :13-15, :18-26, :29-48, :36, :51-56, :62-65, :68-71, :73, :74, :76-80, :82-96, :98,
  :99-100, :101-105, :107-118, :110-118, :119-128, :129-130 all match (one immaterial
  trailing-blank line in the :6-11 range).
- LIMITATIONS pascard :26-37 gaps are all real (each checked against the source lines it
  cites) and each carries the correct PAS-15/PAS-11 citation, re-derived independently
  against the two evidence registers this session.
- All precedent citations verified real this session: CU-084 (`.pascard:52-53` bare accept,
  "a recorded deviation, not a silence" — pilot r1 ACCEPT), CU-016 (no datum record /
  datum ABI uncarried — W3-r1 ACCEPT), CU-104 (bare accept, declined mint guards — W3-r1
  ACCEPT), CU-113 (`MintsExactlyOne() would fabricate` — W3-r1 ACCEPT), CU-107 (the
  redeemer-ABI deviation wording, verbatim the same sentence shape — W3-r1 ACCEPT),
  CU-112 (datum-binding reject reading), CU-005 (3-enum with dead/bare-accept branches).
  Verdicts confirmed from the review dossiers under `reviews/pilot-r1/` and
  `reviews/w3-r1/` (verdict header lines only, to avoid anchoring on their reasoning).
- The CC-0104 sibling claim (header :78-79) is verified: `CU-104-opshin-example-lp-minting-policy`
  carries `corpus-row: CC-0104` and translates `lp_minting_policy.py` — correctly not this
  artifact's subject.
- `fee_den is not declared` (header :54-56) — verified: the artifact contains no `const`.
- The header's fail-open list and net-relation sentence were re-derived from the source
  (class 1) — accurate, including the "decodable redeemer domain" scoping.
- SOURCE.md: purpose spending matches the artifact (:90, :98); the artifact path is
  correct; "provenance verified by lane: yes" is consistent with my independent
  re-verification of both sha256s. The controller-assembled campaign statements
  ("90/90 provenance_ok", "T-19 selection") were not credited as proof; the W4-selection
  file exists and lists this unit (`waves/W4-selection.md:72`).

## Class 5 — License/provenance (blocking): PASS

Artifact header (:83-94) carries every A1 field: unit-id, corpus-row CC-0110, source-repo
OpShin/opshin, source-commit 870817746fec…, source-path, source-sha256 (re-verified this
session, matches), license MIT (matches the corpus row's MIT), purpose spending,
base-commit 2c2700dcc… (matches the campaign pin), date 2026-09-28, lane
`w4-cu-0110-pascard` (matches the accepted wave-unit-language lane convention).
`reviewer: queued` is correct for a first review round (PAS-21(1); only the controller
fills it after ACCEPT; the parenthetical note matches the accepted CU-104 header form).
SOURCE.md carries the same required fields (:3-12), and its wave label W4 is correct (no
CU-107-style stale-wave defect). Header comment form is the sanctioned `(** … *)` block
(PAS-02).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate for all five languages of the unit; the
pascard entry (:18-21) records command, exit 0, mechanical state parsed-clean, and first
diagnostic line. Reproduced this session, exactly as the ask specified:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.pascard
name: OpshinExamplePoolValidator
params: [Context]
body: [case]
exit=0
```

First diagnostic line `name: OpshinExamplePoolValidator` — matches VERIFICATION.md. No
parse failure exists to reproduce, and none is claimed. Parser-drift check: `git log
--oneline 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f..HEAD -- src/pascard` returned empty —
the binary I exercised is the baseline parser (`_build/install/default/bin/pascard` is a
symlink into the working tree's `src/pascard/pascard_main.exe`; `dune build`/`make` were
not run, per the ask).

## A6 determination

**a6_confirmed: true.** (a) Every form the artifact uses is authority-sanctioned — the
whole file sits in the route register (PAS-17 shell 2; FC00/FC05 forms; style rules
PAS-01/02/03/04/06/07/14/17/18), judged by sanction rather than route acceptance; (b)
there is no parse failure to reproduce — the route parses the artifact clean (exit 0), so
per the verdict law and the accepted CU-107/CU-084 precedent the artifact is recorded
plain accepted, and the accepted-pending-route branch does not apply. Parsed-clean here is
expected, not suspicious: the file uses only route-register forms, which the style guide's
parse-gate note says "are expected to parse".

## Checks run (all this session)

1. `shasum -a 256` on the corpus source — `8fa5826a…41c7` matches the pin and the header;
   source read in full (131 lines).
2. `shasum -a 256` on the artifact — `6fd01b45…41f1` matches the ask's pin.
3. `_build/install/default/bin/pascard parse <artifact>` from the repo root — exit 0,
   `name: OpshinExamplePoolValidator` (logged above).
4. `git log --oneline 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f..HEAD -- src/pascard` —
   empty (baseline parser confirmed).
5. Forbidden-token / tab / if scans over the code area (lines 96-112) — zero hits each.
6. Read in full: artifact (113 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, rubric,
   pascard style guide, FC00/FC01-claim/FC05-vault/FC06-port/FC07-port examples, locked
   fixture; read at cited ranges: CU-005, CU-016, CU-084, CU-104, CU-107, CU-112, CU-113
   pascard artifacts and the CU-107 W3-r1 review dossier; `waves/W4-selection.md` (CU-110
   row).
7. Locked-fixture hash re-verified against the style guide's pin (`3a8ae2ce…`, pascard.md
   §Evidence registers) via the dossier SHA256SUMS.

## What I did NOT check

- Compiler/route **semantics** beyond parsing (how the route lowers the Constr-enum
  dispatch; whether a non-matching redeemer mechanically rejects): no build was permitted;
  the claim's direction is disclosed in the header/LIMITATIONS and matches the accepted
  CU-107 treatment of the identical claim — same caveat recorded there.
- The other four languages of this unit (cabol/adabasic/karda/cardalog artifacts and their
  LIMITATIONS sections): out of scope for this per-artifact review; used only as context
  (their fail-closed postures are their surfaces' choices, recorded in LIMITATIONS :53,
  :67, :86).
- Whether a `dune exec pascard -- parse` invocation (the VERIFICATION.md spelling) behaves
  differently from the direct `_build/install/default/bin/pascard parse` binary the ask
  specified — I ran only the latter; `dune build`/`make` are forbidden by the ask.
- The corpus catalogue row itself: taken from the ask (CC-0110, Pool / shared state, MIT)
  and corroborated by `waves/W4-selection.md:72`; the corpus root was only read (never
  executed, never written).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md): not read, not modified — controller-owned. The
  controller-assembled "90/90 provenance_ok" count was not re-derived.
- The corpus source's transitive prelude (`opshin.prelude`, `resolve_datum_unsafe`,
  `own_spent_utxo` definitions): the artifact drops those legs as inexpressible, so their
  exact prelude semantics cannot change this verdict; the header's reading of them matches
  the accepted CU-112/CU-107 readings.
