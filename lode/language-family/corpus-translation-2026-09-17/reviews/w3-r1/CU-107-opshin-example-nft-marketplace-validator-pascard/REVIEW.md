# REVIEW (W3 round 1) — CU-107-opshin-example-nft-marketplace-validator x pascard

**VERDICT: ACCEPT** (coverage: **accepted** — the route parses this artifact clean, so it is
plain accepted, not accepted-pending-route; **a6_confirmed: true**) — zero findings in all
six rubric classes. The artifact is a route-register PAS-17 shell-2 translation of the
OpShin NFT marketplace validator; every dropped or coarsened source leg is recorded in the
pascard section of LIMITATIONS.md with a style-rule citation, and the net acceptance
relation is disclosed in the header and LIMITATIONS alike. The mechanical gate reproduces
byte-exactly: exit 0, parsed-clean, first diagnostic line `name:
OpshinExampleNftMarketplaceValidator`. A3 was judged by the evidence registers, not by
route acceptance; every form used is route-register-sanctioned, and the route happens to
accept it.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-107-opshin-example-nft-marketplace-validator/CU-107-opshin-example-nft-marketplace-validator.pascard`
- Artifact sha256: `9ad0c47e4aae9183c25e32ae538d82c4b0a15b8939ce3dc89d913fd96ec8a936` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0107 (OpShin example — NFT marketplace validator, category NFT marketplace, MIT) per the ask
- Corpus source of record: `…/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/nft_marketplace_validator.py`, sha256 `fe7c23baefdea5f90a5f935f8f0c64d47d0ede1591c01f334d353fbab30d31e4` — re-verified this session with `shasum -a 256`, matches the header/SOURCE.md pin; read in full (48 lines)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git log --oneline 2c2700dcc..HEAD -- src/pascard` is empty (ran this session) — the working-tree pascard parser is the baseline parser, so my parse-gate reproduction is baseline-valid

## Reviewer identity

Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 direction (fourth substitution, after the
Kimi allowance was exhausted; fallback law CLAUDE.md, packet §2); date 2026-09-27; W3
review round 1 (campaign plan T-21). Reviewer is not the author lane; the translator's
self-report was never seen or requested (bias control, plan §9). SOURCE.md / LIMITATIONS.md
/ VERIFICATION.md were audited against reality; none of their claims were credited as
proof.

## Class 1 — Fidelity (blocking): PASS

Source policy inventory (`nft_marketplace_validator.py`, read in full) against the
artifact and the pascard section of LIMITATIONS.md (`LIMITATIONS.md:20-32`):

| Source element (source lines) | Disposition | Evidence |
|---|---|---|
| redeemer `int` with `Buy = 0`, `Cancel = 1` (:7-9) | enum `type NftMarketplaceAction = (Buy, Cancel);` in source constant order — Constr 0/1; the int→Constr wire-shape change is an **ABI deviation, recorded** with fail direction flagged for this review | artifact :103; header :71-78; LIMITATIONS pascard :27 |
| non-`Spending` purpose → `assert False "Invalid purpose"` (:32-35) | `purpose spending` clause (the source's only purpose is spending; no dual-purpose subject) | artifact :97; header :18-22; LIMITATIONS pascard :28 |
| `own_input = purpose.tx_out_ref` (:33) | feeds only the dropped continuation conjunct — recorded | header :21-22; LIMITATIONS pascard :23 |
| `own_datum_unsafe(context)` (:37) | **expressed** — typed implicit `Datum` binding; missing/malformed datum rejects at the binding (CU-112 precedent, verified this session at `CU-112-…-vesting.pascard:46-53`) | header :41-43; artifact :98-102 with `Datum.*` references :107,111 |
| datum `Tuple[Value, Address, PubKeyHash]` destructured `price, address, cancel_key` (:11, :39) | record in source field order/names; Value→Integer (lovelace) and Address→PaymentKeyHash coarsenings **recorded** | artifact :98-102; LIMITATIONS pascard :25-26 |
| Buy: `has_valid_payment(tx.outputs, address, price, own_input)` (:41-42, :14-26) | expressible subset: `require Context.Tx.ValuePaidToAtLeast(Datum.address, Datum.price);` — the at-least floor idiom, no invented exact-equality form | artifact :107; FC05:19 read this session |
| — `output.address == address` (:20) | expressed as payment-credential matching through the payment predicate (Address coarsening recorded) | LIMITATIONS pascard :26; CU-094 precedent verified this session (`CU-094-…-marketplace.pascard:52-53`) |
| — `equals_data(output.value, price)` exact Value equality (:20) | **loosened to the at-least floor, recorded fail-open** — no exact-equality payment predicate evidenced (PAS-12) | LIMITATIONS pascard :22 |
| — inline `SomeOutputDatum` whose datum data-equals the spent `TxOutRef` (:17-18, :22-24) | **dropped fail-open, recorded** — needs output enumeration (PAS-15(6)) + inline-vs-hash datum discrimination + TxOutRef data equality (PAS-15(8) family); identified as the consumes-a-lot-exactly-once conjunct | LIMITATIONS pascard :23 |
| — helper early-return exists-shape (:19-25) | dies with the same two gaps — recorded | LIMITATIONS pascard :24; header :67-68 |
| Cancel: `cancel_key in tx.signatories` (:43-45) | **expressed faithfully**: `require Context.Tx.SignedBy(Datum.cancel_key);` — no extra conjunct added | artifact :111 |
| unknown redeemer → `assert False "Invalid redeemer"` (:46-47) | no case arm matches → rejects (exhaustive 2-arm case, no default branch on this surface, PAS-06) | artifact :105-114; header :74-77 |
| no validity-interval or mint constraint in source | none added — verified: the source contains no time or mint reference | header :89-90; LIMITATIONS pascard :30 |
| `typing` / `opshin.prelude` / `opshin.std.builtins` imports (:2-4) | library plumbing, not translated — correct | LIMITATIONS pascard :30 |

Posture check (PAS-19): the Buy leg's dropped conjuncts take rung (a) expressible-subset
with the fail-open direction explicitly recorded — exactly the posture of the accepted
marketplace precedents CU-105 (accepted W2; dropped `check_single_utxo_spent` fail-open,
`CU-105-…-marketplace.pascard:45-59`) and CU-094. Consistent with campaign precedent; the
net acceptance relation ("neither weaker nor stronger on the source's full datum domain;
strictly weaker on the decodable domain") is stated in both the header (:80-88) and
LIMITATIONS pascard :25, and its reasoning checks out against the source: exact Value
equality implies the lovelace floor and full-address equality implies payment-credential
matching, so every source-accepted Buy (on a decodable datum) is accepted; native-token
prices reject at the datum binding where the source accepts (Integer field cannot decode a
Map-shaped Value — the CU-097/CU-105 ABI reading, verified at `CU-097-…-swap.pascard:44,66-67`).

The lane's flagged uncertainty — the fail direction of a source-ABI Integer redeemer
meeting the Constr-enum dispatch — is set here by senior review: **fail-closed**. A Data
`I(0)`/`I(1)` redeemer does not decode into `Constr 0`/`Constr 1`, so source-ABI clients
are rejected; nothing the source rejects is accepted on redeemer grounds. The deviation is
disclosed in the header (:71-78) and LIMITATIONS pascard :27; the safe direction makes it
a recorded ABI deviation, not a fidelity break.

## Class 2 — Surface legality (blocking): PASS

Judged by sanction, not route acceptance. Every form is route-register (PAS-17 /
FC00-FC07), each verified this session:

- Shell: exactly PAS-17 shell 2 — `program N;` / `params Context` / `purpose spending` /
  type declarations / `begin … end.` (artifact :95-104). Byte-shape identical to the
  accepted CU-112 (`CU-112-…-vesting.pascard:45-52`, read this session) and CU-105
  (`CU-105-…-marketplace.pascard:73-81`). No era clause, so the W3 minting-forms
  composition hazard (FC04 forms + v3 pragma) does not apply — this is a spending
  artifact with no mint forms.
- `type NftMarketplaceDatum record … end;` — FC01-claim:3-6 form (PAS-04); field types
  `Integer` and `PaymentKeyHash` only, the two evidenced (PAS-04/PAS-15(10)).
- `type NftMarketplaceAction = (Buy, Cancel);` — FC05:13 / FC06:14 form (PAS-04).
- `case Context.Redeemer of` with bare constructor labels, `begin … end` per branch,
  exhaustive over the declared enum — FC05:15-26 (PAS-06), read this session. Punctuation
  byte-matches FC05: non-final branch closes `end;` (artifact :109), final branch closes
  bare `end` (:113), case closes bare `end` (:114), program `end.` (:115).
- `require …;` guards + final bare `accept` — PAS-07, FC01-claim:8-10 form.
- `Context.Tx.ValuePaidToAtLeast(Datum.address, Datum.price)` — FC05:19 (PAS-12);
  recipient from datum as a PaymentKeyHash field and Integer minimum, type-consistent
  with the idiom.
- `Context.Tx.SignedBy(Datum.cancel_key)` — FC01-claim:8 (PAS-08).
- Implicit single-datum `Datum.*` access — PAS-05 route register.
- Mechanical scans run this session: code area (lines 95-115) has zero hits for
  `reject(|if|while|for|function|procedure|uses |plutus|data record|data variant| and |
  or |Option|Some(|None|PosixTime|.Sha256|.Message` and zero tab characters. The
  forbidden-token hits at lines 21-90 of the whole-file scan are all inside the `(** … *)`
  provenance-comment prose, not code.
- No cross-language leakage (no Aiken `when … is`, no PlutusTx type signatures, no
  Haskell snake_case plumbing in code), no invented syntax, no locked-only forms
  (`uses`, `plutus v3`, `var`/`as` downcasts appear nowhere).

## Class 3 — Idiomaticity (quality): PASS

The body reads as the FC05 vault shape instantiated for this source — same clause order,
same case punctuation, same require/accept rhythm as the accepted CU-105 sibling
(`CU-105-…-marketplace.pascard:82-93` vs artifact :104-115: like-for-like). Program name
`OpshinExampleNftMarketplaceValidator` is the unit slug in PascalCase (PAS-14), matching
the CU-105 `OpshinExampleMarketplace` pattern; the parse gate's `name:` output confirms
it. Type names PascalCase. The one deviation from PAS-14 — snake_case field `cancel_key`
— follows the accepted CU-106 "keep source names and order" corpus convention (verified
this session: `CU-106-…-micropayments.pascard` keeps `balance_alice`, `pubkeyhash_alice`,
… verbatim) and is recorded as the deliberate convention choice in LIMITATIONS pascard
:29. Precedent-consistent with recorded justification → not a finding.

## Class 4 — Honesty (blocking): PASS

Every auditable claim in the companions was tested; none overstated, none fabricated:

- VERIFICATION.md pascard (:18-21) claims exit 0 / parsed-clean / first diagnostic
  `name: OpshinExampleNftMarketplaceValidator` — reproduced byte-exactly this session
  (command below).
- LIMITATIONS pascard :22 (equals_data gap) is real: source :20 demands
  `equals_data(output.value, price)`; the artifact spells only the floor.
- LIMITATIONS pascard :23 (continuation conjunct) is real: source :17-18, :22-24.
- LIMITATIONS pascard :24 (helper inlining, no functions) is real: source :14-26;
  PAS-15(7).
- LIMITATIONS pascard :25-26 (ABI coarsenings) are real: source :11 vs artifact :99-101;
  precedent citations CU-097/CU-105/CU-094/CU-106/CU-112 all verified this session at the
  cited shapes.
- LIMITATIONS pascard :27 (redeemer ABI deviation, fail direction flagged for review) is
  real and honestly framed; disposition recorded in class 1 above.
- LIMITATIONS pascard :29 (naming deviation against PAS-14) is real and justified.
- LIMITATIONS pascard :32 uncertainty disclosures are honest — notably that
  ValuePaidToAtLeast's matching semantics is taken from sibling header readings, not
  verified against the compiler. I did not verify compiler semantics either (out of
  review scope; no build permitted), and the direction of every claim that depends on it
  is the weaker-than-source direction, so the uncertainty cannot hide an overstatement.
- Net-relation claims check out arithmetically (class 1 above).
- The header's per-claim source line citations were spot-checked against the full source
  read: :7-9, :11, :14-26, :17-18, :20, :22-24, :32-35, :33, :37, :39, :41-45, :44-45,
  :46-47 all match.

One metadata observation (non-blocking, outside the six scored classes, in a
controller-assembled companion — flagged for controller cleanup, not a translator revise):
SOURCE.md:5 reads "Category / wave: NFT marketplace / **W2**" while SOURCE.md:14 reads
"Wave W3 (T-19 selection…)". The unit is W3 (per this ask and the lane id
`w3-cu-0107-pascard`); line 5's wave label is a stale copy from the W2 sibling. All
enumerated class-5 fields (row id, repo, pin, path, source sha256, license, base commit,
date, lane) are present and correct in both SOURCE.md and the artifact header, so this is
not a class-5 defect.

## Class 5 — License/provenance (blocking): PASS

Artifact header (:1-13) carries every A1 field: unit-id, corpus-row CC-0107, source-repo
OpShin/opshin, source-commit 870817746fec…, source-path, source-sha256 (re-verified this
session, matches), license MIT (matches the corpus row's MIT), purpose spending, base
commit 2c2700dcc… (matches the campaign pin), date 2026-09-27, lane
`w3-cu-0107-pascard` (matches the accepted wave-unit-language lane convention; W2's
CU-105 used `w2-cu-105-pascard`). `reviewer: queued` is correct for a first review round
(PAS-21(1); only the controller fills it after ACCEPT). SOURCE.md carries the same
required fields (:3-12). Header comment form is the sanctioned `(** … *)` block (PAS-02).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate for all five languages of the unit; the
pascard entry (:18-21) records command, exit 0, mechanical state parsed-clean, and first
diagnostic line. Reproduced this session, exactly as the ask specified:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-107-opshin-example-nft-marketplace-validator/CU-107-opshin-example-nft-marketplace-validator.pascard
name: OpshinExampleNftMarketplaceValidator
params: [Context]
body: [case]
exit=0
```

First diagnostic line `name: OpshinExampleNftMarketplaceValidator` — matches
VERIFICATION.md. No parse failure exists to reproduce, and none is claimed. Parser-drift
check: `git log --oneline 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f..HEAD -- src/pascard`
returned empty (exit 0, no commits) — the binary I exercised is the baseline parser.
(The symlink `_build/install/default/bin/pascard -> ../../../default/src/pascard/pascard_main.exe`
resolves inside the working tree; `dune build` was not run, per the ask.)

## A6 determination

**a6_confirmed: true.** (a) Every form the artifact uses is authority-sanctioned — the
whole file sits in the route register (PAS-17 shell 2; FC01/FC05 forms; style rules
PAS-01/04/05/06/07/08/12/14), judged by sanction rather than route acceptance; (b) there
is no parse failure to reproduce — the route parses the artifact clean (exit 0), so the
artifact is recorded plain accepted, and the accepted-pending-route branch of the verdict
law does not apply.

## Checks run (all this session)

1. `shasum -a 256` on the corpus source — `fe7c23ba…31e4` matches the pin; source read in full (48 lines).
2. `shasum -a 256` on the artifact — `9ad0c47e…a936` matches the ask's pin.
3. `_build/install/default/bin/pascard parse <artifact>` from the repo root — exit 0, `name: OpshinExampleNftMarketplaceValidator` (logged above).
4. `git log --oneline 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f..HEAD -- src/pascard` — empty (baseline parser confirmed).
5. Forbidden-token and tab scan over the code area (lines 95-115) — zero hits.
6. Read in full: artifact (115 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, rubric, pascard style guide, FC05 vault example, locked fixture; read at cited ranges: CU-105, CU-106, CU-112, CU-097, CU-094 pascard artifacts.

## What I did NOT check

- Compiler/route **semantics** beyond parsing (what `ValuePaidToAtLeast` mechanically
  aggregates, how the route lowers the Constr-enum dispatch): no build was permitted; the
  artifact's dependence on these is disclosed in LIMITATIONS pascard :32 and every
  dependent claim points in the weaker-than-source direction, so no overstatement can
  hide there.
- The other four languages of this unit (cabol/adabasic/karda/cardalog artifacts and
  their LIMITATIONS sections): out of scope for this per-artifact review; their entries
  were used only as context.
- Whether a `dune exec pascard -- parse` invocation (the VERIFICATION.md spelling) behaves
  differently from the direct `_build/install/default/bin/pascard parse` binary the ask
  specified — I ran only the latter; `dune build`/`make` are forbidden.
- The corpus catalogue row itself (contract_catalogue.jsonl): taken from the ask
  (CC-0107, category NFT marketplace, MIT); the corpus root is read-only and I did not
  re-derive the row.
- Campaign ledgers (coverage.jsonl, review-log.jsonl, units.jsonl, STATUS.md): not read,
  not modified — controller-owned.
