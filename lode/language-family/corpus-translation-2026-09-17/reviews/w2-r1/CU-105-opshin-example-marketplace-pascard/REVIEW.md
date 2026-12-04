# REVIEW — CU-105-opshin-example-marketplace x pascard

**VERDICT: ACCEPT** (a6_confirmed = true; artifact parses clean on today's route AND every form it uses is authority-sanctioned — A3 judged by sanction, not by route acceptance)

- Campaign: corpus-idiomatic-translation-2026-09-17, W2 review round 1 (campaign plan T-21).
- Reviewer identity: model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md). The ask carries "date 2026-09-22"; actual review execution date is 2026-09-26 (the 2026-09-22 token is the review-round label carried by the ask; identity recorded here exactly as briefed). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified present: `git cat-file -t 2c2700dcc…` → `commit` (2026-09-18). Repo HEAD at review time: branch `integration/corpus-idiomatic-translation-20260917` (not switched; git read-only).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.pascard` (93 lines, read in full), sha256 `2a0815ceb42a39b5e0b1ace79e2a6f13d2fbbf84ff6caec3308839624fb6fb71` — **verified with `shasum -a 256`, matches the ask**.
- Source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/marketplace.py` (75 lines, read IN FULL), sha256 `3ee2cbec0196bd39d613381d05b49507fcbfb67558a77b1867b7a38d9d197952` — **verified with `shasum -a 256`, matches the ask, the artifact header (:7), and SOURCE.md (:9)**. Corpus never executed (read + hash only).
- Bias control: the translator's self-report is not in the repo and was not requested or reconstructed. SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims; every testable claim was independently audited (below) and none was credited as proof.
- Six classes: fidelity PASS, surface legality PASS, idiomaticity PASS (no findings), honesty PASS, license/provenance PASS, parse evidence PASS (A6 confirmed, parsed clean). Zero blocking findings. Two non-blocking observations recorded (O-1, O-2).

---

## 1. Fidelity (blocking) — PASS

Method: element-by-element trace of `marketplace.py` (read in full, 75 lines) against the artifact and the pascard sections of LIMITATIONS.md and the artifact header. Every source line citation in the unit's records was checked against the source at the cited lines.

| Source element (marketplace.py) | Artifact treatment | Evidence |
|---|---|---|
| Purpose pinned spending twice: shebang `#!/usr/bin/env -S opshin eval spending` :1 and `assert isinstance(purpose, Spending)` :64 | `purpose spending` clause | artifact :75; header :9, :17-20. Cited lines :1 and :64 **verified exact** |
| `@dataclass class Listing(PlutusData)` CONSTR_ID=0, fields `price: int` (:10), `vendor: Address` (:12), `owner: PubKeyHash` (:14) — :6-14 | `type Listing record price: Integer; vendor: PaymentKeyHash; owner: PaymentKeyHash; end;` — source field order preserved; vendor Address→PaymentKeyHash and owner PubKeyHash→PaymentKeyHash recorded narrowings (no Address field type, PAS-15(10)) | artifact :76-80; header :21-24, :62-67; LIMITATIONS pascard :62. Cited range :6-15 **verified exact** (header's :6-15 spans the dataclass decorator through the last field) |
| `Buy` CONSTR_ID=0 (:17-20), `Unlist` CONSTR_ID=1 (:23-26), `ListingAction = Union[Buy, Unlist]` (:29) | `type ListingAction = (Buy, Unlist);` — source constructor order preserved, wire positions Buy=Constr 0 / Unlist=Constr 1 intact (PAS-18) | artifact :81; header :24-26. Cited range :17-29 **verified exact** |
| `check_paid` (:32-38): some output with lovelace bucket `>= price` AND `txo.address == addr`; applied on Buy at :71 | `require Context.Tx.ValuePaidToAtLeast(Datum.vendor, Datum.price);` — `AtLeast` keeps the source's `>=` (no exact-equality tightening, PAS-12); per-output lovelace-bucket scan vs pinned-predicate aggregation is the one semantic seam, flagged | artifact :85; header :34-40; LIMITATIONS pascard :63 + lane uncertainty :67. Cited ranges :32-38 and :70-71 **verified exact** (call site is :71, inside the `if isinstance(redeemer, Buy):` arm at :70) |
| `check_owner_signed` (:50-53): `owner in signatories`; applied on Unlist at :73 | `require Context.Tx.SignedBy(Datum.owner);` — exact signatory-membership mapping | artifact :89; header :41-43. Cited ranges :50-53 and :72-73 **verified exact** (call site :73 inside the `elif isinstance(redeemer, Unlist):` arm at :72) |
| `check_single_utxo_spent` (:41-47): exactly one spent input at the script's own address; applied unconditionally at :68 before dispatch | Dropped on both branches; recorded capability gap (input enumeration/counting + own-address resolution have no form, PAS-15(6)); "identical gap recorded in CU-094" **verified** — CU-094 `.pascard` header :43-44 records the same exactly-one-script-input gap | header :45-53; LIMITATIONS pascard :60. Cited ranges :41-47 and :68 **verified exact** |
| `own_datum_unsafe(context)` :58 + `check_integrity(datum)` :59 | Typed implicit `Datum` binding: missing/malformed datum rejects at the binding; integrity shape-conformance is the record decoding (CU-112 precedent — **verified**: CU-112 `.pascard` header states the identical resolve_datum_unsafe→implicit-datum mapping) | header :27-30; LIMITATIONS pascard :65. Cited lines :58-59 **verified exact** |
| `check_integrity(redeemer)` :61 + `else: assert False, "Wrong redeemer"` :74-75 | Exhaustive `case` over the declared two-constructor enum; foreign constructors reject at decoding; no default branch exists on this surface (PAS-06) | artifact :83-92; header :30-33. Cited lines :60-61, :74-75 **verified exact** |
| `resolve_spent_utxo(tx_info.inputs, purpose)` :65 | Not translated; recorded as needed only for the dropped single-UTxO check | header :48-50. Cited line :65 **verified exact** |
| Assert message strings (:38, :47, :51-53, :64, :75) | Dropped — no reject-with-message form (PAS-15(4)/PAS-07); a failed `require` aborts | header :60-61; LIMITATIONS pascard :64 |
| No validity-interval, mint, or other constraint anywhere in source | None added | header :67-68; full read confirms no time/mint helper appears in marketplace.py |
| `from opshin.prelude import *` :2, `from opshin.std.integrity import check_integrity` :3 | Not translated — library plumbing, not policy | header :69-70 |

- No branch inverted: case labels map Buy→Constr 0 policy, Unlist→Constr 1 policy, matching source CONSTR_ID order; the case is exhaustive over the declared enum (PAS-06).
- Purpose never swapped (A9): catalogue row CC-0105 lists "Script purpose: Spending" only (`catalogue/tables/contract_catalogue.jsonl:105`), and the source pins spending twice; `purpose: spending` (header :9, SOURCE.md :44) is exact. No dual-purpose gap exists to record.
- Net acceptance relation (PAS-19) stated in header :55-59 and LIMITATIONS pascard :61: **strictly weaker** — each kept `require` is a conjunct of the source's own branch condition and the shared single-contract-UTxO guard is dropped on both branches. Independently re-derived and confirmed: any source-accepted Buy has an output paying ≥ price to the vendor's full address, so its payment credential satisfies the predicate under either aggregation reading; any source-accepted Unlist carries the owner signature; the artifact adds no condition the source lacks. See O-1 for a domain-scoping nit on the unscoped sentence — the underlying facts are all recorded.
- No silent simplification found: every dropped/weakened element has a LIMITATIONS entry or header record with a source citation, and all 10 cited ranges/lines checked exact.

## 2. Surface legality (blocking) — PASS

Method: every construct in the artifact was matched against the two sanctioned evidence registers (PAS "Evidence registers": locked fixture + FC00–FC07 route examples) and the PAS-15 never-write list. Parse-clean status was NOT credited as legality evidence; sanction was judged form by form.

| Construct (artifact line) | Sanction |
|---|---|
| `(** … *)` provenance header :1-71 | PAS-02 (FC05/FC06 header-comment form) with all A1 fields |
| `program OpshinExampleMarketplace;` :73 | PAS-01/PAS-14 (PascalCase from unit slug; same convention as accepted CU-112 `OpshinExampleVesting`) |
| `params Context` :74 | FC00:2, FC01-claim:2, FC05-vault:6 |
| `purpose spending` :75 | PAS-03 (FC07:3) |
| `type Listing record … price: Integer; vendor: PaymentKeyHash; owner: PaymentKeyHash; end;` :76-80 | PAS-04 (FC01-claim:3-6; three-field record paralleled by FC05-vault:7-12 four-field record); field types restricted to the evidenced `PaymentKeyHash`/`Integer` pair (PAS-04 DON'T, PAS-15(10)) |
| `type ListingAction = (Buy, Unlist);` :81 | PAS-04 (FC05-vault:13, FC06:14) |
| `case Context.Redeemer of` with bare constructor labels, per-branch `begin … end`, non-final `end;`, final bare `end`, case-closing bare `end`, program `end.` :83-93 | PAS-06 exact — punctuation verified against FC05-vault:15-26 (read this session); exhaustive, no `otherwise` |
| `require Context.Tx.ValuePaidToAtLeast(Datum.vendor, Datum.price);` :85 | PAS-12 — form verified identical to FC05-vault:19 |
| `require Context.Tx.SignedBy(Datum.owner);` :89 | PAS-08 — form verified identical to FC01-claim:8 |
| final bare `accept` with no semicolon :86, :90 | PAS-07 |
| File shell overall: `program` / `params Context` / `purpose spending` / type record + enum / `begin … end.`, no era clause | PAS-17 shell 2 exactly — the CU-012/CU-204 shape the header cites (:17), both verified this session: CU-012 `.pascard:89-97` and CU-204 `.pascard:68-77` carry the identical clause order with case dispatch |

- No PAS-15 gap form is used: census `grep -nE '\b(reject|if|for|while|uses|plutus|function|procedure|otherwise)\b'` over the artifact matched only header-comment prose (:32 "reject at decoding", :49 "no loops", :61 "reject channel") — zero code matches. No `unit`/`interface`, `validator … on`, `data variant`, `reject(…)`, `if/then/else`, loops, functions, `Option`, subranges, `PosixTime`, infix arithmetic, `Value` ops, or non-spending/minting purpose.
- No cross-language leakage: no COBOL/divisions, no karda/cardalog/adabasic forms; comment syntax is the pascard `(** … *)` only.
- The route accepted the file (exit 0) and, independently, every form is register-sanctioned — no old-register or dossier-only form hides behind the clean parse.
- Mechanical hygiene: no tabs, no trailing whitespace, no CR (`grep -n "$(printf '\t')"` → none; `grep -nE ' +$|\r'` → none); `tail -c 12 | xxd` → ends `end.\n`.

## 3. Idiomaticity (quality) — PASS, no findings

The artifact reads as FC05 `vault.pascard` with the PAS-17 shell-2 preamble (`purpose spending` after `params Context`, as in accepted CU-112): same case-dispatch layout, same `require`-then-bare-`accept` rhythm, datum operands from the implicit datum exactly as FC01-claim:8/FC05-vault:17-19. Naming follows PAS-14 (PascalCase program/type names `OpshinExampleMarketplace`/`Listing`/`ListingAction`; lowercase record fields `price`/`vendor`/`owner`; lowercase keywords). The enum name `ListingAction` mirrors the source's own `ListingAction = Union[Buy, Unlist]` (:29) — a nice source-faithful touch. Nothing non-idiomatic-but-legal found; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md, LIMITATIONS.md (pascard section + lane uncertainties), VERIFICATION.md, and the artifact header was audited:

- Source sha256 claim (`3ee2cbec…7952`, SOURCE.md :9, header :7) — **re-verified this session**: `shasum -a 256` on the pinned file returns exactly that digest.
- Header line citations to marketplace.py (:1, :6-15, :17-29, :32-38, :41-47, :50-53, :58-59, :60-61, :64, :65, :68, :70-71, :72-73, :74-75) — all **verified exact** against the source (see §1 table).
- "the identical condition is recorded in CU-094" (header :51) — **verified**: CU-094 `.pascard` header :43-44 records the exactly-one-script-input gap; CU-094's Buy also carries `ValuePaidToAtLeast(Datum.seller, Datum.price)` and the Address→PaymentKeyHash seller spelling, confirming both cited precedents (header :38-39, :63-64; LIMITATIONS pascard :62).
- "CU-112 precedent" for typed implicit-datum decoding (header :29) — **verified**: CU-112 `.pascard` header states the same mapping and CU-112 is an accepted (r1) artifact.
- "CU-012/CU-204 shape" for shell 2 (header :17) — **verified**: both files carry the exact clause order with case dispatch (lines cited in §2).
- "FC05:19" payment-idiom pin (header :39) — **verified**: `vault.pascard:19` is exactly `require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);`.
- Lane uncertainty flags (LIMITATIONS pascard :67): the ValuePaidToAtLeast per-output-vs-summed seam is disclosed up front as the one semantic seam and pinned to the accepted CU-094 mapping — an honest flag, not an overstatement; "Parse gate not run (forbidden here — controller verifies per A5/A6)" is consistent with VERIFICATION.md being controller-owned wave-gate data, and the parse does in fact succeed (§6).
- VERIFICATION.md pascard data (:37-42: exit 0, parsed-clean, diagnostic `name: OpshinExampleMarketplace | params: [Context] | body: [case]`) — **reproduced exactly** by this reviewer (§6); no fake verification data.
- SOURCE.md pascard block (:41-45): artifact path exists, purpose spending accurate, "Provenance verified by lane: yes" independently confirmed.
- No overstated fidelity: the header records the dropped guard (:45-53), the narrowings (:62-67), and the net acceptance relation (:55-59) before any acceptance framing; LIMITATIONS restates all of them.
- No fabricated helpers, no pseudo-imports, no embedded UPLC (A7).

## 5. License/provenance (blocking) — PASS

- Header carries all A1 fields: unit-id (:2), corpus-row CC-0105 (:3), source-repo OpShin/opshin (:4), pinned commit (:5), source path (:6), source sha256 (:7, verified), license MIT (:8), purpose spending (:9), base commit (:10, verified present via `git cat-file -t` → `commit`), date (:11), lane (:12), reviewer (:13).
- License MIT **verified at the pinned snapshot**: `repositories/OpShin/opshin/870817746fec/LICENSE.txt:1-2` is the MIT text ("Copyright (c) 2022 Niels Mündler / Permission is hereby granted, free of charge…"). Corpus row CC-0105 confirmed in `catalogue/tables/contract_catalogue.jsonl:105` ("OpShin example — Marketplace", Script purpose "Spending", Category "Marketplace / NFT") and W2-selection.md:78 (row 13, MIT). No GPL/AGPL issue (A8).
- `reviewer: queued (a senior review is pending; you never self-accept)` (:13) is correct — this artifact has not been through an earlier review round (W2 round 1; PAS-21(1)).
- Lane id `w2-cu-0105-pascard` (:12) is unit-based per PAS-21(2) and matches the wave convention verified on siblings: CU-094 `w2-cu-0094-pascard` (same wave), CU-204 `w1-cu-0204-pascard` (prior wave).
- Date split (header :11 `2026-09-24` vs SOURCE.md :12 / VERIFICATION.md :3 `2026-09-26`): the W2 authoring commit `908fdbacc` is dated 2026-09-26 (`git log` → `2026-09-26 13:48:55 +0900`); the same-wave sibling CU-094 header also carries `2026-09-24`, so the header date is the wave's lane-authoring date and the SOURCE.md/VERIFICATION.md date is the controller gate date. Both dates are thus explained; not a fabrication — see O-2.

## 6. Parse evidence (blocking) — PASS; A6 confirmed

- VERIFICATION.md pascard entry (:37-42) records: command `dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`), exit 0, mechanical state `parsed-clean`, diagnostic `name: OpshinExampleMarketplace | params: [Context] | body: [case]`.
- Reproduced by this reviewer with the ask's named command, run from `/Users/angerman/Projects/zw3rk/cabol`:
  ```
  $ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.pascard
  name: OpshinExampleMarketplace
  params: [Context]
  body: [case]
  EXIT=0
  ```
  Exit and first diagnostic line (`name: OpshinExampleMarketplace`) match VERIFICATION.md and the ask exactly. The executable was present (symlink to `../../../default/src/pascard/pascard_main.exe`) and ran; no missing/stale-executable condition; nothing was built — `dune build`/`make` never run.
- **A6 determination: confirmed true.** Every form the artifact uses is authority-sanctioned (route register + PAS-17 shell 2, §2 table), and there is no parse failure to log — the artifact parses clean. Per the ask, a6_confirmed requires sanction of every form used plus reproduction/logging of any parse failure ("if any"); both conditions are satisfied (sanction verified form-by-form; parse success reproduced and recorded here). Because the artifact parses clean rather than failing on locked-surface forms, the accepted-pending-route caveat does not need to be invoked — the A3 sanction call stands on the register audit alone.

## Non-blocking observations (not findings; no correction demanded)

- **O-1 — net-relation sentence scoping (class 1/4 territory, judged non-blocking).** Header :55-59 states "strictly weaker" over the artifact's expressible frame; over the full source datum domain the `vendor: PaymentKeyHash` typing also fail-closes Buys/Unlists whose datum vendor is a full `Address` carrying a script payment credential or a staking credential (the source's `check_paid`/`check_owner_signed` tolerate any `Address` value at decode time, marketplace.py:12). The underlying narrowing IS recorded in the same unit records (header :62-66 "vendor is the source Address spelled as the surface's PaymentKeyHash"; LIMITATIONS pascard :62), so this is a precision nit on one sentence, not a silence or overstatement — the same adjudication the CU-094 pascard round-1 dossier gave the identical construction (its O-1). A future touch-up could scope the sentence "on expressible datums".
- **O-2 — header/gate date split** (header 2026-09-24 vs SOURCE.md/VERIFICATION.md 2026-09-26). Both dates are explained (wave lane-authoring date, shared with sibling CU-094's header, vs controller gate date matching commit `908fdbacc` 2026-09-26). Recorded for controller awareness; no provenance defect.

## What I did NOT check

- I did not execute the compiled artifact against any datum/redeemer fixture — no such execution check was named in the ask, and building/running test harnesses was forbidden. The header claim "a missing or malformed datum rejects at the binding" (:28-29) is credited from the sanctioned implicit-datum idiom's documented semantics (FC01/FC05, CU-112), not from execution.
- OpShin library internals (`opshin/prelude.py`, `opshin/std/integrity.py`) were not opened; `check_integrity`'s recursive schema nuance beyond tag/arity/field-type decoding was judged at the call-site level only. This does not affect the verdict: the integrity mapping is recorded as an approximation in the unit records (header :27-33; LIMITATIONS pascard :65) and follows the accepted CU-112 precedent.
- Sibling-language artifacts of CU-105 (adabasic/cabol/cardalog/karda) were not reviewed (out of scope: one artifact); cross-language reconciliation is controller-owned.
- The Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`) was confirmed present and hashed, and consulted as the design authority behind the locked surface; no construct in the artifact required a Phase 8 clause-level adjudication beyond the register audit (the artifact is route-register/shell-2 throughout).

## Checks run (this session, in order)

1. `shasum -a 256` artifact + corpus source (one invocation) → `2a0815ce…fb71` ✓ matches ask; `3ee2cbec…7952` ✓ matches ask/header/SOURCE.md.
2. Full read: REVIEW-RUBRIC.md; artifact (93 lines); source `marketplace.py` (75 lines); SOURCE.md; LIMITATIONS.md; VERIFICATION.md; sections/pascard.md (PAS-01..PAS-21); locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`; FC01-claim and FC05-vault pascard examples; sibling dossier `reviews/w2-r1/CU-094-mesh-marketplace-pascard/{REVIEW.md,SHA256SUMS}` (format convention only — verdict formed from the artifact/source/authorities).
3. `_build/install/default/bin/pascard parse <artifact>` from repo root → exit 0, diagnostic `name: OpshinExampleMarketplace / params: [Context] / body: [case]` ✓ reproduces VERIFICATION.md.
4. Precedent verification reads: CU-094 `.pascard` (header + body in full — ValuePaidToAtLeast mapping, Address→PaymentKeyHash spelling, identical single-UTxO gap, W2 lane/date conventions); CU-112 `.pascard` (typed-decode precedent, shell-2 order); CU-012 `.pascard:80-119` and CU-204 `.pascard:60-95` (shell-2 + case-dispatch shapes cited by the header) — all cited precedents real and exact.
5. `grep -rn "CC-0105" …/catalogue/tables/contract_catalogue.jsonl` → row :105 (OpShin example — Marketplace, Spending, Marketplace / NFT) ✓; `grep -n "CU-105\|CC-0105" …/waves/W2-selection.md` → row 13 (:78, MIT) ✓.
6. `head -3 …/repositories/OpShin/opshin/870817746fec/LICENSE.txt` → MIT text ✓.
7. `git log --format='%h %ci %s' -2 -- <unit dir>` → W2 authoring commit `908fdbacc` 2026-09-26; `git show -s --format='%h %ci' 2c2700dcc…` → base commit 2026-09-18; `git cat-file -t 2c2700dcc…` → `commit`.
8. Hygiene: `grep -n "$(printf '\t')"` and `grep -nE ' +$|\r'` on the artifact → no tabs, no trailing whitespace, no CR; `tail -c 12 | xxd` → ends `end.\n`.
9. Forbidden-form census: `grep -nE '\b(reject|if|for|while|uses|plutus|function|procedure|otherwise)\b'` on the artifact → prose-only matches inside the header comment; zero code matches.
10. `shasum -a 256` over all review inputs for SHA256SUMS (artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, source of record, locked fixture, pascard style section, rubric, Phase 8 authority).
