# REVIEW (W3 round 1) — CU-013-cardano-foundation-template-decentralize x pascard

**VERDICT: ACCEPT** (coverage: **accepted**; **a6_confirmed: true**) — zero findings in
all six rubric classes. The artifact is a route-register PAS-17 shell-2 translation of
the spend-only source; every dropped source leg is recorded in LIMITATIONS.md with a
style-rule citation and the net acceptance relation (weaker) is disclosed in the header
and LIMITATIONS alike. The mechanical gate reproduces byte-exactly: exit 0, first
diagnostic line `name: CardanoFoundationTemplateDecentralize`. The artifact parses clean
because shell 2 is a route-register shell (no era clause) — A3 sanction was judged by
the evidence registers, not by route acceptance, and every form used is sanctioned.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.pascard`
- Artifact sha256: `406bd7dbb2476d8e947b73c2a222cbfa7966b4a89bbddc3985058df91d9b24c9` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0013 ("Cardano Foundation template — Decentralized identity (Aiken)", category Identity / credential), re-verified this session against `catalogue/tables/contract_catalogue.jsonl` of the corpus checkout (row carries `"Script purpose": "Minting + spending"` — see class-1 note below)
- Corpus source of record: `…/cardano-templates/cbc86fc5d5a2/decentralized-identity/onchain/aiken/validators/identity.ak`, sha256 `8619fa852e75cc0a25ed758154523c7dccbfd3291a53c4516c717307b5ca1b8a` — re-verified this session with `shasum -a 256`, matches the header/SOURCE.md pin; read in full (202 lines)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git log --oneline 2c2700dcc..HEAD -- src/pascard` is empty (ran this session) — the working-tree pascard parser is the baseline parser (the intervening `src/` commits touch `src/uplc` only)

## Reviewer identity

Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (CLAUDE.md); date 2026-09-27;
W3 review round 1 (campaign plan T-21). Reviewer is not the author lane; the translator's
self-report was never seen or requested (bias control, plan §9). SOURCE.md / LIMITATIONS.md
/ VERIFICATION.md claims were audited against reality; none were credited as proof.

## Class 1 — Fidelity (blocking): PASS

Source policy inventory (`identity.ak`, read in full) against the artifact and the
pascard section of LIMITATIONS.md:

| Source element (identity.ak lines) | Disposition | Evidence |
|---|---|---|
| `validator identity { spend(…) }` — spend-only, single handler (:40-112) | purpose `spending` preserved in header (:9) and clause (:74); exhaustive 3-branch `case` preserves the source's exhaustive `when`-dispatch (:72-110) | artifact :72-94; A9 |
| `key_signed(extra_signatories, owner)` owner gate on all three arms (:70, :77, :88, :102) | **expressed** as `require Context.Tx.SignedBy(Datum.owner);` on each arm | artifact :82, :86, :90; PAS-08 route form (FC01-claim:8, read this session) |
| Redeemer ABI: `TransferOwner`/`AddDelegate`/`RemoveDelegate` declaration order (:30-34) | **preserved** — enum `type IdentityAction = (TransferOwner, AddDelegate, RemoveDelegate);` binds Constr 0/1/2 in source order | artifact :78; PAS-18 |
| Datum `owner` field is datum-carried in the source (:26, :55) — no validator parameter | kept datum-carried; no relocation, no placeholder (PAS-21(3) correctly not triggered) | artifact :75-77; header :28-31 |
| `delegates: List<Delegate>` with `{key, expires}` (:20-28) | dropped — no list-of-T / nested-record carrier (PAS-15(9)); datum ABI honestly stated as one field vs the source's two | LIMITATIONS pascard :25; artifact :75-77 |
| exactly-one continuing output at the script address (:57-63) | dropped — no output scan / own-address accessor (PAS-12, PAS-15(6)) | LIMITATIONS pascard :26 |
| continuing-output inline decode into `new_state` (:64-68) | dropped (PAS-15(8)) | LIMITATIONS pascard :27 |
| value conservation `input_value == output_value` on all three arms (:80, :95, :107) | dropped — no value equality (PAS-15(12)) | LIMITATIONS pascard :28 |
| TransferOwner legs `new_state.owner == new_owner`, delegates-unchanged (:78-79) | dropped — no output-datum read, no list equality, no redeemer payload binding (PAS-13) | LIMITATIONS pascard :29 |
| AddDelegate legs owner-unchanged / no-duplicate / present-in-new / length+1 / `delegate != owner` (:89-93) | dropped (PAS-15(6), PAS-15(11), PAS-13) | LIMITATIONS pascard :30 |
| `valid_before(validity_range, expires)` fence (:94) | dropped — no upper-bound (`Ends*`) predicate evidenced anywhere + `expires` is an unbindable redeemer payload (PAS-13) | LIMITATIONS pascard :31; **claim re-verified this session**: `grep -rn "Ends\|valid_before\|EndsBefore\|EndsAt" examples/family/contracts/ test/family/locked_fc01/ --include="*.pascard"` → no matches (exit 1); CU-022 accepted precedent records the identical gap (`CU-022….pascard:23-31`) |
| RemoveDelegate membership / length-1 legs (:104-106) | dropped (same list gaps) | LIMITATIONS pascard :32 |
| `has_delegate` helper (:36-38) | unmapped — no function declarations (PAS-15(7)) | LIMITATIONS pascard :33 |
| `VerificationKeyHash` typing | coarsened to `PaymentKeyHash`, the surface's only key-hash type (PAS-04) | LIMITATIONS pascard :35; CU-029 precedent |
| `expect InlineDatum` (:54) inline-vs-hashed distinction | disclosed as not distinguishable on this surface | LIMITATIONS pascard :36 |
| Aiken test blocks (:116-202) | not translated — no test form on the surface (campaign scope) | LIMITATIONS pascard :34 |
| Net acceptance relation | honestly stated **weaker** (PAS-19 rung (a) expressible-subset), with the exact fail-open consequences enumerated (owner-signed tx may rotate ownership arbitrarily, destroy the cell, move its value) | header :60-69; LIMITATIONS pascard :37 |

Every header line-reference I spot-checked against the source is accurate: "Value never
moves" (:17), Action constructors (:30-34), `key_signed` (:70), inline unwrap (:54-55),
continuing-output block (:57-68), value legs (:80, :95, :107), TransferOwner legs
(:78-79), AddDelegate legs (:89-94), RemoveDelegate legs (:104-106), helper (:36-38),
tests (:116-202). No silent simplification found; nothing policy-bearing is both missing
from the artifact and absent from LIMITATIONS.

**Catalogue-row purpose note (audited, not a finding):** contract_catalogue.jsonl row
CC-0013 carries `"Script purpose": "Minting + spending"`, but the pinned source of
record is spend-only: `identity.ak` defines exactly one validator with one `spend`
handler (:40-111), and `decentralized-identity/onchain/aiken/validators/` contains no
other `.ak` file (`ls -R` this session: only `identity.ak`). The minting half of the row
annotation has no on-chain Aiken source at the pinned path, so `purpose: spending` is the
complete purpose of the translated source — no dual-purpose gap arises, and nothing
needed recording beyond what is recorded.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned by the route register, cross-checked this
session against the authorities (sha256s in SHA256SUMS):

- File shell is exactly PAS-17 shell 2 (`program` / `params Context` / `purpose spending`
  / type declarations / `begin … end.`, **no era clause** — no hybrid): matches
  PAS-17(2) verbatim and the accepted precedents CU-029 (`.pascard:39-48`),
  CU-022 (`.pascard:61-84`), CU-039 (`.pascard:63-87`), all read this session.
- `type IdentityDatum record owner: PaymentKeyHash; end;` — PAS-04 record form
  (FC01-claim:3-6, read this session); field type `PaymentKeyHash` is one of the two
  evidenced field types (PAS-04, PAS-15(10)).
- `type IdentityAction = (TransferOwner, AddDelegate, RemoveDelegate);` — PAS-04 enum
  form (FC05:13 `type RecoveryAction = (Claim, Cancel);`, read this session).
- `case Context.Redeemer of` with bare labels, `begin … end` per branch, punctuation
  exactly per PAS-06: non-final branches close `end;` (:84, :88), final branch closes
  bare `end` (:92), case closes bare `end` (:93), program closes `end.` (:94) —
  byte-pattern identical to FC05 vault.pascard:15-27 (read this session).
- `require Context.Tx.SignedBy(Datum.owner);` — PAS-08 route form, exact FC01-claim:8
  idiom; `Datum.owner` is the PAS-05 route-register implicit-datum read.
- Single `require` per line, final bare `accept` with no semicolon — PAS-07.
- No `reject`, no `if/then/else`, no loops, no compound conditions, no invented forms,
  no embedded UPLC, no pseudo-imports, no cross-language leakage (A7 clean by full read
  of the 94-line artifact).
- W3-specific mint-shell caveat not triggered: no `plutus v3` pragma, no minting forms
  (`MintsExactlyOne`/`AuthoritySpent` absent); purpose is spending.
- A6 determination: every form the artifact uses is authority-sanctioned (route
  register, PAS-17 shell 2), and there is no parse failure to log — the artifact parses
  clean (class 6). `a6_confirmed: true` on the sanction leg; the parsed-clean state
  makes the rejection-logging leg vacuous.

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical examples: PascalCase program name derived from the unit slug
(`CardanoFoundationTemplateDecentralize`, PAS-14; consistent with sibling wave naming,
e.g. CU-016's fields-first header and slug-derived name), PascalCase type names,
lowercase record field (`owner`), lowercase keywords, one require-guard-per-line policy
style (PAS-07), FC05-shaped exhaustive dispatch. Header layout (A1 fields first, then
the narrative) matches the W2/W3 wave convention observed in CU-023 (w2) and CU-014 /
CU-016 (w3, read this session) — the pilot/W1 fields-last layout (CU-029/CU-039) is not
pinned by PAS-02 either way, so no deviation finding. The `IdentityAction` enum declared
but referenced only implicitly by the `case` labels is exactly the FC05/FC06 pattern.
No non-idiomatic-but-legal constructs found.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the companions was audited:

- VERIFICATION.md pascard row (exit 0, `parsed-clean`, first diagnostic
  `name: CardanoFoundationTemplateDecentralize`) — **reproduced byte-exactly** (class 6).
- LIMITATIONS.md "no Ends* predicate … (grep-verified; CU-022 precedent)" — re-verified
  by my own grep (class 1 table) and by reading CU-022:23-31.
- LIMITATIONS.md "VerificationKeyHash coarsened to PaymentKeyHash — … (CU-029/CU-022
  precedent)" — confirmed: CU-029:42-44 datum field `receiver: PaymentKeyHash` for a
  `VerificationKeyHash` parameter; CU-022:64-69 same coarsening for scalus `ByteString`
  hash/address fields.
- Header "route-register shell 2 of PAS-17 (params-before-purpose; CU-029/CU-022 shape;
  CU-039 … sibling treatment)" — confirmed by reading all three precedents; CU-039 is a
  cardano-foundation-template sibling with the same owner-signature expressible-subset
  posture (`.pascard:31-48` net-relation disclosure), supporting the PAS-19(a) rung
  choice here.
- Header "no parameter relocation or placeholder constant is needed (PAS-21.3 not
  triggered)" — true: the source owner is datum-carried (identity.ak:26, :55), not a
  validator parameter (contrast CU-039, where parameters existed and PAS-21(3) was
  invoked).
- The lane-uncertainty note about the lane id (`w3-cu-0013-pascard` vs the PAS-21(2)
  `wave-<unit-slug>-pascard` spelling) is disclosed honestly in LIMITATIONS pascard :39;
  the written id matches the actual W3 wave convention observed in sibling artifacts
  (`w3-cu-0014-pascard`, `w3-cu-0016-pascard`, headers read this session) and the W1
  accepted `w1-cu-0039-pascard` — consistent, recorded, not a finding.
- No overstated fidelity: the artifact claims only the owner-gate subset and states the
  net relation as weaker in two places (header :60-69, LIMITATIONS :37).
- Lane uncertainties for the reviewer (LIMITATIONS pascard :39) are themselves honest:
  the parse gate was indeed not run by the lane (the lane was forbidden); the controller
  assembled VERIFICATION.md, whose pascard row I reproduced independently.

No fabricated or overstated evidence found.

## Class 5 — License/provenance (blocking): PASS

Artifact header (:1-13) and SOURCE.md (:1-12) carry every A1 field, all verified:

- unit-id `CU-013-cardano-foundation-template-decentralize`, corpus-row `CC-0013` —
  matches catalogue row CC-0013 (title/category/license cross-checked).
- source-repo `cardano-foundation/cardano-templates`, pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`,
  path `decentralized-identity/onchain/aiken/validators/identity.ak` — the corpus
  checkout directory `…/cardano-templates/cbc86fc5d5a2/…` holds exactly this file.
- source-sha256 `8619fa85…1b8a` — re-verified this session (`shasum -a 256`), matches.
- license `MIT` — verified against the corpus checkout's
  `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` ("MIT
  License … Copyright (c) 2025 Cardano Foundation"); no GPL/AGPL issue (A8).
- purpose `spending` (header + clause + SOURCE.md) — matches the spend-only source.
- base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, date `2026-09-27`, lane
  `w3-cu-0013-pascard` — all as the ask pins.
- `reviewer: queued` — correct for an artifact in its first review round (PAS-21(1);
  this is W3 round 1, no earlier review of this artifact exists).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md pascard row records: command `dune exec pascard -- parse <artifact>`
(executed via `_build/install/default/bin/pascard`, snapshot copy), exit 0, mechanical
state `parsed-clean`, diagnostic `name: CardanoFoundationTemplateDecentralize`.

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.pascard
name: CardanoFoundationTemplateDecentralize
params: [Context]
body: [case]
EXIT: 0
```

Exit 0 and first diagnostic line match VERIFICATION.md byte-for-byte. The parsed-clean
result is the expected one for a route-register shell-2 artifact (style-guide parse-gate
note: "Route-register artifacts … are expected to parse"); A3 sanction was judged by the
registers, not by this acceptance (class 2). Per the ask, no build was run or needed —
the installed binary executed and produced the recorded diagnostic.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact>` → `406bd7db…b24c9` (matches ask pin).
2. `shasum -a 256 <corpus identity.ak>` → `8619fa85…1b8a` (matches header/SOURCE.md pin).
3. Full read: artifact (94 lines); `identity.ak` (202 lines); SOURCE.md; LIMITATIONS.md;
   VERIFICATION.md; REVIEW-RUBRIC.md; `sections/pascard.md` (PAS-01..PAS-21);
   `test/family/locked_fc01/family_vesting_claim.pascard`; FC01-claim and FC05-vault
   pascard examples; accepted precedents CU-029 / CU-022 / CU-039 pascard artifacts;
   W3/W2 sibling headers CU-014 / CU-016 / CU-023.
4. `_build/install/default/bin/pascard parse <artifact>` → exit 0, output above.
5. `grep -rn "Ends\|valid_before\|EndsBefore\|EndsAt" examples/family/contracts/ test/family/locked_fc01/ --include="*.pascard"` → no matches (exit 1).
6. `git log --oneline 2c2700dcc..HEAD -- src/pascard` → empty (baseline parser); `-- src` shows uplc-only commits.
7. `ls -R` of `…/decentralized-identity/onchain/aiken/` in the corpus checkout → `validators/` contains only `identity.ak` (spend-only source of record).
8. `grep` of `catalogue/tables/contract_catalogue.jsonl` for CC-0013 → row fields cross-checked (incl. its "Minting + spending" row annotation; class-1 note).
9. `head -5` of the corpus checkout's cardano-templates LICENSE → MIT.
10. `sed -n '302,360p'` of PHASE8-DESIGN-ACTIONS.html → locked FC01 pascard surface read (artifact uses the route register; nothing in Phase 8 forbids route-register forms — PAS-17 pins the four sanctioned shells).

## What I did NOT check

- The other four languages' artifacts/rows in this unit's SOURCE.md / LIMITATIONS.md /
  VERIFICATION.md (cabol/adabasic/karda/cardalog) — those belong to their own review
  cells; I neither reproduced their parse claims nor audited their limitations.
- Compilation of the artifact to UPLC (no compile route was named for this review; parse
  gate only, per the ask and HARNESS law — no builds run).
- The translator's self-report (never seen, never requested — bias control, plan §9).
- `staging/w3-gate.jsonl` / `w3-self-reports.jsonl` (controller-owned staging; out of
  reviewer scope).

## Dossier

`lode/language-family/corpus-translation-2026-09-17/reviews/w3-r1/CU-013-cardano-foundation-template-decentralize-pascard/`
(REVIEW.md, SHA256SUMS — hashes of the artifact, its three companions, the corpus source
and LICENSE, the catalogue, the locked fixture, the Phase 8 authority, the rubric, the
pascard style section, the two canonical examples read, and the three accepted
precedents read).
