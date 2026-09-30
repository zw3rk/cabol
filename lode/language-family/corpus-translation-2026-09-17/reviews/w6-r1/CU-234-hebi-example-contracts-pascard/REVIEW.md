# REVIEW — CU-234-hebi-example-contracts x pascard

**VERDICT: ACCEPT** (a6_confirmed = true — every form the artifact uses is authority-sanctioned, and there is no parse failure to reproduce: the artifact parses clean on today's route, exit 0, first diagnostic `name: HebiExampleContracts`, reproduced by this review; A3 judged by sanction, not by route acceptance)

- Campaign: corpus-idiomatic-translation-2026-09-17, W6 review round 1 (campaign plan T-21).
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-30. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified present: `git cat-file -t 2c2700dcc…` → `commit`. Repo HEAD at review time: branch `integration/corpus-idiomatic-translation-20260917` (not switched; git read-only).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.pascard` (96 lines, read in full), sha256 `e1dfbf6feda055af3005aeff5b4beb89e84d5ff93b094eb565eec5c4b83d4ec0` — **verified with `shasum -a 256`, matches the ask**.
- Source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/hebi/c598196f2d20/examples/smart_contracts/marketplace.py` (69 lines, read IN FULL), sha256 `ebaae625d64a05462eab193a6cfc6c2dac5156aa6e67779dc6625b4c300b4ebe` — **verified with `shasum -a 256`, matches the ask, the artifact header (:7), and SOURCE.md (:9)**. Corpus never executed (read + hash only); hebi tree grepped read-only for the check_integrity audit.
- Bias control: the translator's self-report is not in the repo and was not requested or reconstructed. SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as controller-assembled claims; every testable pascard-relevant claim was independently audited (below) and none was credited as proof.
- Six classes: fidelity PASS, surface legality PASS, idiomaticity PASS (no findings), honesty PASS, license/provenance PASS, parse evidence PASS. Zero blocking findings. One non-blocking observation (O-1).

---

## 1. Fidelity (blocking) — PASS

Method: element-by-element trace of the hebi `marketplace.py` (read in full, 69 lines) against the artifact, plus `diff` against the opshin sibling at CU-105's pin to isolate what is hebi-specific in this revision. Every source line citation in the artifact header was checked against the source at the cited lines.

| Source element (marketplace.py) | Artifact treatment | Evidence |
|---|---|---|
| `from hebi.prelude import *` :1 | Not translated — library plumbing, recorded in header | header :71-73; citation :1 **verified exact** |
| `Listing` dataclass :4-11 — `price: int` :7, `vendor: Address` :9, `owner: PubKeyHash` :11 | `type Listing record price: Integer; vendor: PaymentKeyHash; owner: PaymentKeyHash; end;` — source field order preserved; vendor Address→PaymentKeyHash narrowing recorded (PAS-15(10), CU-105/CU-094 precedent), owner PubKeyHash→PaymentKeyHash, price kept as lovelace Integer | artifact :79-83; header :22-24, :65-70; LIMITATIONS pascard :24. Cited range :4-11 **verified exact** |
| `Buy` CONSTR_ID=0 (:14-17), `Unlist` CONSTR_ID=1 (:20-23), `ListingAction = Union[Buy, Unlist]` :26 | `type ListingAction = (Buy, Unlist);` — source constructor order kept, wire positions Buy=Constr 0 / Unlist=Constr 1 intact (PAS-18) | artifact :84; header :24-27. Cited range :14-26 **verified exact** (CONSTR_ID literals at :17 and :23) |
| hebi typed entrypoint `def validator(datum: Listing, redeemer: ListingAction, context: ScriptContext)` :55 | Implicit typed `Datum`/`Context.Redeemer` bindings; the artifact correctly states this hebi revision carries **no** `check_integrity` calls (unlike the opshin sibling), so conformance lives in the typed decode | header :29-35. **Verified by grep**: `grep -rn check_integrity …/hebi/c598196f2d20/examples/smart_contracts/` → no matches (exit 1); **verified by diff** vs opshin 8708177 sibling (opshin has `check_integrity` at :2,:59,:62, hebi has none and a typed signature) |
| `check_paid` :29-36 — some output with lovelace bucket `>= price` AND `txo.address == addr` (`txo.value.get(b"").get(b"") >= price` :33); applied on Buy at :63 | `require Context.Tx.ValuePaidToAtLeast(Datum.vendor, Datum.price);` — `AtLeast` keeps the source's `>=` (no exact-equality tightening, PAS-12); per-output lovelace-bucket scan vs the pinned predicate's aggregation is disclosed as the one semantic seam; Address equality → payment-credential narrowing recorded | artifact :88; header :36-43, :65-70; LIMITATIONS pascard :24 + lane uncertainty :29. Cited ranges :29-36, :63 **verified exact** |
| `check_owner_signed` :51-52 — `owner in signatories`; applied on Unlist at :65 | `require Context.Tx.SignedBy(Datum.owner);` — exact signatory-membership mapping | artifact :92; header :43-45. Cited ranges :51-52, :65 **verified exact** |
| `check_single_utxo_spent` :39-48 — `count == 1` of own-address inputs; applied unconditionally at :61 **before** the redeemer dispatch | Dropped on both branches; recorded capability gap (input enumeration/counting + own-input resolution have no form, PAS-15(6)); the pre-dispatch application is stated so both branches are correctly affected | header :47-56; LIMITATIONS pascard :22. Cited ranges :39-48, :61, :48 **verified exact** |
| `resolve_spent_utxo(tx_info.inputs, purpose)` :59 | Not translated; recorded as needed only for the dropped single-UTxO check; grounding `hebi/prelude.py:60-62` **verified by read** — `def resolve_spent_utxo` sits at prelude :60-62 exactly as cited | header :50-53; LIMITATIONS pascard :22, :29 |
| `if isinstance(purpose, Spending):` :58 + `else: assert False, "Wrong script purpose"` :68-69 | `purpose spending` clause — the purpose dispatch's rejection arm becomes the purpose pinning; the header describes the hebi if/else shape accurately (the opshin sibling instead asserts unconditionally — the artifact does not copy CU-105's wording here) | artifact :78; header :20-23. Cited lines :58, :68-69 **verified exact** |
| `else: assert False, "Wrong redeemer"` :66-67 | Exhaustive `case` over the declared two-constructor enum; foreign constructors reject at decoding; no default branch on this surface (PAS-06); header calls the decode "that else" | artifact :86-95; header :34-35. Cited lines :66-67 **verified exact** |
| Assert message strings (:36, :48, :52, :67, :69) | Dropped — no reject-with-message form (PAS-15(4)/PAS-07); a failed `require` aborts | header :63-64; LIMITATIONS pascard :25 |
| No validity-interval or mint constraint anywhere in source | None added | header :70-71; full read confirms none |

Net acceptance relation (PAS-19): **strictly weaker** — stated in header :58-62 and LIMITATIONS pascard :23 with the fail-open direction of the dropped shared guard. This is the identical disposition accepted for CU-105 (W2 r1, ACCEPT); see O-1 for a domain-scoping nit inherited from that accepted wording.

No purpose swap (spending preserved); no silent simplification found; every inexpressible leg is recorded with its PAS-15 gap number.

## 2. Surface legality (blocking) — PASS

Every construct mapped to a sanctioning authority:

| Artifact form | Sanction |
|---|---|
| `program HebiExampleContracts;` :76 | PAS-01/PAS-14 (PascalCase from unit slug; one program per file) |
| `(** … *)` provenance header :1-74 | PAS-02 (FC06:1-4 form; FC05/FC06 set the campaign header convention) |
| `params Context` then `purpose spending` :77-78 | PAS-17 **shell 2** ("params before purpose, no era clause"; DO exemplars CU-019/CU-029/CU-041/CU-112 — CU-112 `.pascard:44-47` read and confirmed same arrangement; PAS-03 `purpose spending` FC07:3) |
| `type Listing record … end;` :79-83 | PAS-04 (FC01-claim:3-6); field types `Integer`/`PaymentKeyHash` only — the two evidenced types (PAS-04/PAS-15(10)) |
| `type ListingAction = (Buy, Unlist);` :84 | PAS-04 (FC05 vault:13, FC06:14) |
| `case Context.Redeemer of … end` :86-95, non-final branch `end;`, final bare `end`, case bare `end`, program `end.` | PAS-06 exact punctuation law (FC05 vault:15-26 compared line-by-line — identical) |
| `require Context.Tx.ValuePaidToAtLeast(Datum.vendor, Datum.price);` :88 | PAS-12 (FC05 vault:19 verbatim shape) |
| `require Context.Tx.SignedBy(Datum.owner);` :92 | PAS-08 (FC01-claim:8) |
| implicit `Datum.` operand access | PAS-05 route register (FC01-claim:8) |
| bare `accept` per branch, no semicolon :89, :93 | PAS-07 |

No invented syntax, no dossier-only form (PAS-15 items absent), no cross-language leakage, no `reject`, no default branch, no compound conditions. The artifact parses clean **because it is route-register**, not because old-register forms hide behind the route: each form is individually sanctioned above, and the code body is byte-identical (modulo program name) to accepted CU-105's body — verified by `diff` of the two files' tails (only the preamble lines differ).

## 3. Idiomaticity (quality) — PASS (no findings)

The artifact reads exactly as FC05 `vault.pascard` under the PAS-17 shell-2 preamble (the CU-112 vesting arrangement): same case-dispatch layout, same require-then-bare-accept rhythm, datum operands from the implicit datum. Naming per PAS-14: PascalCase `HebiExampleContracts` (unit slug), `Listing`/`ListingAction` mirror the source's own type names, lowercase fields `price`/`vendor`/`owner` mirror the source's field spellings. No non-idiomatic-but-legal construct found; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Audited claims (all verified unless stated):

- Artifact sha256 `e1dfbf6f…` — reproduced with `shasum -a 256` ✓ (matches ask, artifact is unchanged).
- Source sha256 `ebaae625…b4ebe` — reproduced with `shasum -a 256` ✓.
- "This source version carries no check_integrity calls (unlike the opshin sibling at CU-105's pin)" (header :29-31) — **grep verified** (no matches in the hebi examples tree) and **diff verified** against the opshin sibling at 8708177 (which has them); the header correctly does NOT reuse CU-105's check_integrity framing.
- `resolve_spent_utxo` grounded at `hebi/prelude.py:60-62` (LIMITATIONS :29) — **read and verified** at exactly those lines.
- "The accepted CU-105 opshin-marketplace disposition applies" (header :17-19) — **verified**: `reviews/w2-r1/CU-105-opshin-example-marketplace-pascard/REVIEW.md` records VERDICT ACCEPT, a6_confirmed, and the CU-094 gap records were also read (`CU-094-mesh-marketplace.pascard` header records the same exactly-one-script-input gap).
- Every marketplace.py line citation in the header — checked against the full source read; all exact (table in §1).
- LIMITATIONS pascard entries :22-27 — each independently re-derived from the source: dropped guard ✓, strictly-weaker net relation ✓, vendor narrowing ✓, message strings ✓, no check_integrity ✓, parse-not-run-by-lane ✓ (and my parse run confirms the expected-to-parse prediction).
- Lane uncertainty disclosure (:29) of the ValuePaidToAtLeast per-output-vs-summed seam — an honest flag inherited from accepted CU-105, not an overstatement.
- SOURCE.md pascard section (:23-27): artifact path ✓, purpose spending ✓ (header :9), provenance ✓. Cross-artifact spot-check: the cabol artifact sha256 `f68e46a9…` recorded in SOURCE.md :20 — reproduced ✓ (matches).
- W6 selection reference (SOURCE.md :14) — `waves/W6-selection.md` exists and lists CU-234 / CC-0234 / MIT at :26, :45 ✓.

No overstated fidelity, no missing limitation, no fake verification data found.

## 5. License/provenance (blocking) — PASS

Header :1-13 carries all required A1 fields, each checked: unit-id CU-234-hebi-example-contracts ✓; corpus-row CC-0234 ✓ (W6-selection.md:45); source-repo OpShin/hebi ✓; source-commit c598196f2d20b5a053d1a0dedd7e551d74299cac (full 40-hex) ✓; source-path examples/smart_contracts/marketplace.py ✓; source-sha256 ✓ (verified); license MIT ✓ (corpus row); purpose spending ✓ (source pins spending at :58); base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f ✓ (exists in repo, `git cat-file -t` → commit); date 2026-09-30 ✓; lane w6-cu-234-pascard — follows the accepted wave convention verbatim (CU-105 `w2-cu-105-pascard` accepted; W6 sibling CU-233 `w6-cu-233-pascard` identical form) ✓; `reviewer: queued` ✓ correct for a first review round (no earlier round on this artifact). MIT — no GPL/AGPL hygiene issue (A8).

## 6. Parse evidence (blocking) — PASS — A6 confirmed

VERIFICATION.md (:16-21) records: command `dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`), exit 0, mechanical state parsed-clean, diagnostic `name: HebiExampleContracts`.

**Reproduced by this review** (exact command from the ask, run from `/Users/angerman/Projects/zw3rk/cabol`):

```
_build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.pascard
→ name: HebiExampleContracts
  params: [Context]
  body: [case]
  exit: 0
```

Exit 0 and first diagnostic `name: HebiExampleContracts` match the recorded gate exactly. The binary is a symlink to `default/src/pascard/pascard_main.exe` (dated 2026-09-29, newer than the artifact) — not stale. A6: a6_confirmed = **true** — every locked-surface form the artifact uses is authority-sanctioned (§2) and there is no parse failure to reproduce; the clean parse is corroborating, not decisive, evidence.

---

## Non-blocking observation

- **O-1 (inherited accepted wording):** the header's net-relation sentence "nothing the source accepts is rejected here" (:59-60) is domain-unscoped: a source-shaped datum carries `vendor` as a full `Address`, which would not decode against the artifact's `PaymentKeyHash` datum field — the comparison holds on datums well-formed for the artifact's declared record type. The identical sentence and disposition were accepted in CU-105 (whose W2 r1 review recorded the same nit as non-blocking O-1), the vendor narrowing itself is recorded in both the header (:65-70) and LIMITATIONS (:24), and the ask's precedent-consistency law makes CU-234's conformity to CU-105 the correct behavior. No change required; noted so the controller's ledger keeps the domain-scoping caveat visible.

## Checks run (this review)

1. `shasum -a 256` artifact → `e1dfbf6f…d4ec0` (matches ask).
2. `shasum -a 256` source → `ebaae625…b4ebe` (matches ask, header :7, SOURCE.md :9).
3. Full read of artifact (96 lines), source (69 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, style guide `sections/pascard.md`, locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`, FC01-claim, FC05-vault canonical examples; CU-112 preamble; CU-233 (W6 sibling) header.
4. `grep -rn check_integrity` over hebi c598196f examples tree → no matches.
5. `diff` opshin-8708177 vs hebi-c598196f `marketplace.py` → isolates the hebi-specific shape (typed entrypoint, no check_integrity, purpose if/else, no shebang).
6. `_build/install/default/bin/pascard parse <artifact>` from repo root → exit 0, `name: HebiExampleContracts` (gate reproduced).
7. `sed -n 55,70p hebi/prelude.py` → `resolve_spent_utxo` at :60-62.
8. `diff` of CU-105 vs CU-234 artifact tails → code bodies identical from `purpose spending` onward.
9. `git cat-file -t 2c2700dcc…` → `commit`.
10. Spot-check: `shasum -a 256` cabol artifact → matches SOURCE.md :20.
11. `grep` W6-selection.md → CU-234/CC-0234/MIT listed.

## What I did NOT check

- The unit's other four language artifacts (cabol/abas/karda/clog) and their VERIFICATION.md gate lines — out of scope (this review is the pascard artifact; only the cabol sha256 claim in SOURCE.md was spot-checked). Their parse exits were not reproduced.
- Any compile/execute route beyond `pascard parse` (no compile gate is in scope; corpus code never executed).
- Campaign ledgers (`review-log.jsonl`, `coverage.jsonl`, `units.jsonl`, `campaign.lock.json`, `catalogue-map.jsonl`, `STATUS.md`) — none exist in the repo yet (`find lode -name …` → no matches); registration is controller-owned, as LIMITATIONS :29 itself states. No ledger was read, written, or relied on.
- The translator's self-report — not in the repo, not requested, not reconstructed.
- The hebi ledger-api V2-vs-V3 boundary question recorded under the cabol section of LIMITATIONS — cabol-lane business, not the pascard artifact.
