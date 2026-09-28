# REVIEW (W3 round 1) — CU-016-cardano-foundation-template-editable-nft x pascard

**VERDICT: ACCEPT** (coverage: **accepted**; **a6_confirmed: true**) — zero findings in
all six rubric classes. The artifact is a route-register PAS-17 shell-1 translation of
the spending half of a dual-purpose Scalus `DataParameterizedValidator`; the minting
policy and every inexpressible spend leg are recorded in LIMITATIONS.md with
source-line citations and style-rule ids, and the net acceptance relation (strictly
weaker — documented fail-open, both branches bare accept) is disclosed in the artifact
header and LIMITATIONS alike, per PAS-19 with the accepted CU-006 (same repo, same
commit, same validator shape) and CU-084 precedents. The mechanical gate reproduces
byte-exactly: exit 0, first diagnostic line `name: CardanoFoundationTemplateEditableNft`.
The artifact parses clean because shell 1 is a route-register shell (no era clause, no
purpose clause) — A3 sanction was judged by the evidence registers, not by route
acceptance, and every form used is sanctioned.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.pascard`
- Artifact sha256: `ad5aa22cb62b868bb1155aae31c9e1adbafa5b1b0b88f4299bfd0a2d2dd59c73` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0016 ("Cardano Foundation template — Editable NFT (Scalus)", category NFT / tokenization, "Script purpose": "Minting + spending") — re-verified this session against `catalogue/tables/contract_catalogue.jsonl` of the corpus checkout
- Corpus source of record: `…/cardano-templates/cbc86fc5d5a2/editable-nft/fullstack/scalus/EditableNftValidator.scala`, sha256 `bb77f80678c69696152647b37d65a4412ee9271687587dc2b8759150346b2e59` — re-verified this session with `shasum -a 256`, matches the header/SOURCE.md pin; read in full (199 lines)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git log --oneline 2c2700dcc..HEAD -- src/pascard` is empty (ran this session) — the working-tree pascard parser is the baseline parser
- License: MIT — verified against `…/cbc86fc5d5a2/LICENSE` ("MIT License", "Copyright (c) 2025 Cardano Foundation")

## Reviewer identity

Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (CLAUDE.md); date 2026-09-27;
W3 review round 1 (campaign plan T-21). Reviewer is not the author lane; the translator's
self-report was never seen or requested (bias control, plan §9). SOURCE.md / LIMITATIONS.md
/ VERIFICATION.md claims were audited against reality; none were credited as proof.

## Class 1 — Fidelity (blocking): PASS

The source (read in full) is a dual-purpose `DataParameterizedValidator` (Scala :49):
`mint` (:58-112, `MintRedeemer` = Mint(seedIndex, refNftOutIndex) / Burn, :29-32) and
`spend` (:118-173, `SpendRedeemer` = Spend(userNftInputIndex, refNftOutputIndex) /
Burn(userNftInputIndex), :34-37), parameterized by a seed `TxOutRef` (:59). The artifact
translates the spending purpose (header `purpose: spending`, .pascard:9) and records the
minting policy as wholly unmapped (LIMITATIONS.md pascard §, line 23) — the sanctioned
handling of a dual-purpose source per the review task ("judge the recording, not the
gap"). The recording is honest and complete; the catalogue row itself carries
"Minting + spending", so the dropped half is real and is disclosed, not silenced.

Every policy-bearing element of the spending half was traced from source to artifact or
to a LIMITATIONS entry:

| Source element | Source lines | Disposition |
|---|---|---|
| Datum required (`d.getOrFail(DatumRequired)`) | :125 | Recorded: datum record not declared, ABI (Constr 0, 3 fields) uncarried (LIMITATIONS :29) |
| Own-input policy id from script credential | :126-130 | Subsumed: no address/credential inspection form (LIMITATIONS :25-26, header :30-31) |
| Spend leg: user-token presence (qty 1 of `000de140 ++ tokenId` at redeemer-indexed input) | :136-141 | Recorded inexpressible (LIMITATIONS :25; header :22-24) |
| Spend leg: continuation output at redeemer index (same script address, qty 1 of `000643b0 ++ tokenId`) | :143-148 | Recorded inexpressible (LIMITATIONS :26; header :24-26) |
| Spend leg: continuation inline datum | :150-152 | Recorded (no output-datum access, LIMITATIONS :26-27) |
| Seal policy: sealed → whole-datum equality; unsealed → tokenId equality | :154-160 | Recorded (no equality operator, only `>=` evidenced — PAS-15(11); LIMITATIONS :27; header :26-29) |
| Burn leg: mint qty −1 for both token names | :162-170 | Recorded (no mint accessor; PAS-11 forbids inventing one; LIMITATIONS :28; header :28-30) |
| `SpendRedeemer` constructor order Spend=0 / Burn=1 | :34-37 | **Preserved**: `type SpendRedeemer = (Spend, Burn);` (.pascard:49), PAS-18 |
| Redeemer payloads (the index operands) | :35-36 | Recorded dropped — no constructor-payload form, PAS-15(3) (LIMITATIONS :30) |
| `ReferenceNftDatum` fields tokenId/data: ByteString, isSealed: Boolean | :13-18 | Recorded not declarable — evidenced field types PaymentKeyHash/Integer only, PAS-15(10) (LIMITATIONS :29; header :35-38) |
| CIP-67/68 label constants `hex"000643b0"` / `hex"000de140"` | :179-180 | Recorded not carried (LIMITATIONS :31; header names both labels) |
| 15 error-message strings | :183-197 | Recorded not carried (LIMITATIONS :31); counted exactly 15 in source ✓ |
| Minting policy incl. one-shot seed check, paired exact-qty mints, Burn no-positive-mint guard | :58-112 | Recorded wholly unmapped (LIMITATIONS :23; header :38-42) |
| Seed `TxOutRef` parameter | :59, :67 | Recorded unmapped — no validator-parameter form (LIMITATIONS :24; header :41-42) |

No silent simplification found. Nothing was added that the source lacks: the header
(:42-44) states the source proves ownership by user-NFT possession and has no signer
checks, deadlines, or payment amounts — verified against the source (no signatories,
no validity-interval access, no value-paid check anywhere in :118-173). The net
acceptance relation is stated in both places: strictly WEAKER than the source, both
branches bare accept, "a recorded deviation, not a silence" (.pascard:32-34;
LIMITATIONS :32).

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact (.pascard:47-59) is sanctioned:

- `(** … *)` provenance header — PAS-02.
- `program CardanoFoundationTemplateEditableNft;` / `params Context` / `type … = (…);` /
  `begin … end.` with no era clause and no purpose clause — PAS-17 shell 1 (clauseless
  route register), whose pinned DO examples are CU-005 and CU-017; purpose lives in the
  header (PAS-17 shell 1, PAS-03).
- `type SpendRedeemer = (Spend, Burn);` — PAS-04 action-enum form, verbatim the shape of
  `type RecoveryAction = (Claim, Cancel);` (FC05 vault.pascard:13) and
  `type HashlockAction = (Claim, Refund);` (FC06 port.pascard:14).
- `case Context.Redeemer of` with bare constructor labels, `begin … end` per branch —
  PAS-06; punctuation exact: non-final branch `end;` (.pascard:54), final branch `end`
  (:57), case `end` (:58), program `end.` (:59), matching FC05 vault.pascard:15-27.
- Bare `accept` — PAS-07; no `reject` (none exists, PAS-15(4)).

No invented syntax, no locked-register forms (no `uses`/`plutus v3`/typed params/`as`
casts — so the Phase 8 locked-boundary actions do not apply), no cross-language leakage,
no pseudo-imports, no embedded UPLC (A7). The W3-specific minting-shell caveat is not
engaged: the artifact uses no FC04 mint forms and no v3 pragma. A grep of both evidence
registers this session (`quantityOf|QuantityOf|MintsExactly|AuthoritySpent|++|Concat|Outputs[`
over `examples/family/contracts/*/pascard/*.pascard` + the locked fixture) found only
FC04's `AuthoritySpent`/`MintsExactlyOne` (minting-purpose forms) — confirming the
LIMITATIONS claim that value/mint lookups, concatenation, and output indexing have no
sanctioned form this artifact could have used. Sanction judged by authority, not by
route acceptance; the route also happens to parse it clean (class 6).

## Class 3 — Idiomaticity (quality): PASS — no findings

- Naming per PAS-14: PascalCase program name derived from the unit slug
  (`CardanoFoundationTemplateEditableNft`), PascalCase type and constructor names,
  lowercase keywords throughout.
- The redeemer-enum naming mirrors the source type name (`SpendRedeemer`), consistent
  with the campaign convention seen in CU-006 (`AuctionAction`) and CU-017
  (`EscrowAction`).
- Shell choice: PAS-17 shell 1, matching the accepted same-repo dual-purpose precedent
  CU-006 (W2-r1 ACCEPT, `reviews/w2-r1/CU-006-...-pascard/REVIEW.md` — read this
  session) and CU-017 (pilot). The lane's uncertainty note (LIMITATIONS :35) discloses
  that shell 2 would be equally sanctioned — disclosure, not deviation.
- Posture: documented fail-open bare accepts for wholly inexpressible legs follow
  PAS-19 with the exact accepted precedents — CU-006's Start/Bid branches (bare accept
  with recorded deviation, .pascard:48-55 of that artifact) and CU-084 (whole-policy
  fail-open, the PAS-19(c) canonical case). CU-016's source leaves an empty expressible
  subset (no signers, no deadlines, no payment amounts, no declarable datum fields), so
  the all-bare-accept body is the consistent extension of those precedents; PAS-19
  expressly leaves the posture to review "when the whole policy is inexpressible", and
  the LIMITATIONS carries the required net-relation sentence. Confirmed.
- No-datum-record choice vs CU-006's datum record: justified — zero of three source
  field types are declarable (PAS-15(10)); the lane disclosed and reasoned through the
  placeholder alternative (LIMITATIONS :35). Recorded justification, not silent
  deviation.

## Class 4 — Honesty (blocking): PASS

Audited every testable claim; none credited as proof, all held up:

- VERIFICATION.md pascard section claims exit 0 / parsed-clean / diagnostic
  `name: CardanoFoundationTemplateEditableNft` — reproduced byte-identical this session
  (class 6).
- Every source line citation in the header and LIMITATIONS checked against the Scala
  source: :58-112 (mint), :59/:67 (seed param + one-shot check), :137-141 (user token),
  :143-148 (continuation), :150-152 (inline datum), :154-160 (seal policy), :162-170
  (burn legs), :175-180 (CIP-68 labels), :183-197 (error strings — counted 15, claim
  says 15 ✓), :34-37 (SpendRedeemer order), :13-18 (datum fields). All accurate.
- LIMITATIONS :33 claims the body forms are verbatim copies of accepted route-register
  forms at FC05 vault.pascard:5-27, CU-006 .pascard:37-61, CU-017 .pascard:33-59 —
  verified by line-numbered grep this session: CU-006 `program` at :37, CU-017
  `program` at :33, FC05 vault `program` at :5; each cited range spans exactly the
  shell + enum + case forms. Accurate.
- LIMITATIONS :32's "CU-006 Start/Bid precedent" — verified: CU-006 (accepted W2-r1)
  keeps bare-accept Start and Bid branches with the deviations recorded in its header.
- The header's fail-open disclosure ("it accepts every spending execution, including
  every execution the source rejects", :32-34) is maximal candor — no overstated
  fidelity anywhere; the artifact claims no check it does not perform.
- SOURCE.md's per-language table lists pascard "Purpose (header): spending" ✓ matches
  the artifact header. SOURCE.md's "120/120 provenance_ok" is a controller-assembled
  aggregate I did not recount (see "Not checked"); this unit's own gate record
  (`staging/w3-gate.jsonl`, this unit's row: `provenance_ok: true`, `parse_exit: 0`)
  corroborates it for this cell.
- LIMITATIONS :33's "Parse gate NOT run by this lane (lane law L-4 - controller
  verifies)" is consistent with VERIFICATION.md being controller-stamped; the gate
  record exists and matches.

## Class 5 — License/provenance (blocking): PASS

Artifact header (.pascard:1-13) carries every A1 field: unit-id, corpus-row CC-0016,
source-repo, pinned commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, source-path,
source-sha256 `bb77f806…` (verified), license MIT (verified against the pinned
checkout's LICENSE), purpose spending, base-commit `2c2700dcc…` (verified present in
git), date 2026-09-27, lane `w3-cu-0016-pascard`, reviewer `queued` — correct per
PAS-21(1) (first review round; never self-filled). Lane id is unit-based and matches
the W3 sibling convention (`w3-cu-0013-pascard`, `w3-cu-0014-pascard` — checked this
session) and the controller gate record's `lane` field. SOURCE.md carries the same
provenance block (SOURCE.md:3-12). ✓

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (pascard §) records: command `dune exec pascard -- parse <artifact>`
(executed via `_build/install/default/bin/pascard`), exit 0, mechanical state
parsed-clean, diagnostic `name: CardanoFoundationTemplateEditableNft`.

Reproduced this session with the named binary from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.pascard
name: CardanoFoundationTemplateEditableNft
params: [Context]
body: [case]
EXIT=0
```

Exit 0 and the first diagnostic line match VERIFICATION.md exactly. Route-at-baseline
checked: `git log --oneline 2c2700dcc..HEAD -- src/pascard` is empty (the parser is the
baseline parser); `dune build`/`make` forbidden by the ask and not run; the prebuilt
binary was present and current for the baseline surface.

**A6 determination: a6_confirmed = true.** The artifact uses zero locked-surface forms
(every form is route-register — class 2), so "every locked-surface form is
authority-sanctioned" holds vacuously and, substantively, A3 sanction was confirmed by
the authority registers rather than by route acceptance. No parse failure exists, so
the route-lag caveat is not engaged; the successful gate is reproduced and logged.
Coverage is plain **accepted** (not accepted-pending-route), matching the usage of the
flag in the accepted CU-006 W2-r1 and CU-013 W3-r1 dossiers.

## Checks run (this session)

1. `shasum -a 256` on the artifact → `ad5aa22c…` (matches ask pin and header/SOURCE.md
   is silent on artifact hash; gate record `artifact_sha256` matches).
2. `shasum -a 256` on the corpus source → `bb77f806…` (matches ask pin, header :7,
   SOURCE.md:9).
3. `_build/install/default/bin/pascard parse <artifact>` → exit 0, output above
   (reproduces VERIFICATION.md).
4. `git log --oneline 2c2700dcc..HEAD -- src/pascard` → empty; `git log -1 --format=…
   2c2700dcc…` → commit present (2026-09-18, "review(stage0): accept finite R4 exit
   correction").
5. Read in full: the artifact (59 lines), the Scala source (199 lines), REVIEW-RUBRIC.md,
   sections/pascard.md (PAS-01..PAS-21), the locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`, FC05 vault.pascard, and the
   CU-006 / CU-017 / CU-084 pascard precedents; the CU-006 W2-r1 review dossier
   (verdict ACCEPT) and the CU-013 W3-r1 sibling dossier.
6. Grep over both evidence registers for value/mint/concat/index forms → only FC04's
   minting-only forms matched (class 2 evidence).
7. Corpus catalogue row CC-0016 re-read (`contract_catalogue.jsonl`): name, category,
   "Minting + spending" purpose confirmed.
8. License verified: pinned checkout `LICENSE` = MIT, Cardano Foundation.
9. Controller gate record `corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl`
   row for this unit: `parse_exit: 0`, `parse_diag: name:
   CardanoFoundationTemplateEditableNft`, `provenance_ok: true`, lane/header purpose
   consistent.
10. Line-citation audits (class 4) via line-numbered reads/greps of the source and the
    cited precedent files.
11. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`) consulted for the PasCard locked
    boundary (LD-P2/P3/P4, FC01-pascard LOCKED, boundary row at line ~1212); not
    engaged by this route-register artifact.

## Not checked

- The other four languages' artifacts in this unit directory (out of scope: one
  artifact under review).
- SOURCE.md's aggregate "120/120 provenance_ok" claim — verified only for this unit's
  own gate row, not recounted across the wave.
- `staging/w3-self-reports.jsonl` — deliberately NOT read (bias control, plan §9; the
  translator's self-report must not be seen or reconstructed).
- The full Phase 8 HTML was surveyed for pascard-relevant sections, not read end to end
  (it is a design-actions document; the normative surface for this review is the locked
  fixture + style guide).
- No revise-round history was assumed: this is W3 round 1; `reviewer: queued` in the
  header confirms no prior round filled it.

## Advisory (non-blocking)

- The header/LIMITATIONS cite PAS-15(6),(10)-(12) for byte-string concatenation and
  output indexing; those two capabilities are not literally enumerated in the PAS-15
  list (nearest: (6) loops/collection iteration, (7) functions, (11) infix operators).
  The golden-law substance — no such form exists in either register, verified by grep —
  is correct, so this is a citation-precision note only, not a fidelity or legality
  finding.
