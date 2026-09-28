# REVIEW (W3 round 1) — CU-014-cardano-foundation-template-decentralize x pascard

**VERDICT: ACCEPT** (coverage: **accepted**; **a6_confirmed: true**) — zero findings in
all six rubric classes. The artifact is a route-register PAS-17 shell-1 translation
(clauseless shell with `case` dispatch, the CU-005/CU-006/CU-047 precedent shape) of a
dual-purpose Scalus `DataParameterizedValidator`; it keeps the spending redeemer ABI in
source constructor order and expresses the one expressible leg (current-owner signature
on TransferOwnership), with every other source leg recorded in LIMITATIONS.md with
accurate line citations and the net acceptance relation (strictly weaker on every
branch) disclosed in both the banner and LIMITATIONS. The mechanical gate reproduces
byte-exactly: exit 0, first diagnostic line `name: CardanoFoundationTemplateDecentralize`.
The artifact parses clean because shell 1 is a route-register shell — A3 sanction was
judged by the evidence registers, not by route acceptance, and every form used is
sanctioned.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-014-cardano-foundation-template-decentralize/CU-014-cardano-foundation-template-decentralize.pascard`
- Artifact sha256: `439569c3277e8d1847951d95476509b6f11aee57fb38b2dd7aefe8a4f6084d03` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0014 ("Cardano Foundation template — Decentralized identity (Scalus)", category Identity / credential, `"Script purpose": "Minting + spending"`), re-verified this session against `catalogue/tables/contract_catalogue.jsonl` of the corpus checkout
- Corpus source of record: `…/cardano-templates/cbc86fc5d5a2/decentralized-identity/fullstack/DecentralizedIdentityValidator.scala`, sha256 `8f13588e07f114d82fcf13b90438d33da2510f2e51e988df6dbe550292d36e57` — re-verified this session with `shasum -a 256`, matches the header/SOURCE.md pin; read in full (385 lines)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git log --oneline 2c2700dcc..HEAD -- src/pascard` is empty (ran this session) — the working-tree pascard parser is the baseline parser (the intervening `src/` commits touch `src/uplc` only)

## Reviewer identity

Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (CLAUDE.md); date 2026-09-27;
W3 review round 1 (campaign plan T-21). Reviewer is not the author lane; the translator's
self-report was never seen or requested (bias control, plan §9). SOURCE.md / LIMITATIONS.md
/ VERIFICATION.md claims were audited against reality; none were credited as proof.

## Class 1 — Fidelity (blocking): PASS

Source policy inventory (`DecentralizedIdentityValidator.scala`, read in full) against
the artifact and the pascard section of LIMITATIONS.md:

| Source element (Scala lines) | Disposition | Evidence |
|---|---|---|
| `object DecentralizedIdentityValidator extends DataParameterizedValidator` (:62-63), `mint` (:84-253) + `spend` (:257-346) dual purpose, param read as `TxOutRef` seed (:89) | dual-purpose source rendered to its expressible purpose; `purpose: spending` in header (:9), minting half recorded unmapped with the PAS-20 disclosed alternative ("a reviewer could prefer the minting half") | header :18-20, :37-40; LIMITATIONS pascard :25; catalogue row purpose cross-checked |
| `enum SpendAction` order TransferOwnership / RevokeDelegate / RevokeAttribute (:45-49) | **preserved** — `type SpendAction = (TransferOwnership, RevokeDelegate, RevokeAttribute);` binds Constr 0/1/2 in source order | artifact :57; PAS-18 |
| TransferOwnership owner gate `tx.signatories.exists(_ === datum.ownerPkh)` (:280-283) | **expressed** as `require Context.Tx.SignedBy(Datum.owner);` | artifact :61; PAS-08 route form (FC01-claim:8, read this session) |
| TransferOwnership new-owner countersignature `signatories.exists(_ === newOwnerPkh)` (:285-289) | dropped — no redeemer payload binding (PAS-13) | header :28-29; LIMITATIONS pascard :27 |
| TransferOwnership i-token scan `findTokenWithPrefix(ownInput…, "i")` (:276-277) | dropped — no value/token inspection (PAS-15(12)) or iteration (PAS-15(6)) | header :29-30; LIMITATIONS pascard :28 |
| TransferOwnership return-to-script output at `identityOutIndex` holding the token (:292-301) | dropped — manual output scans forbidden (PAS-12), no address/credential inspection | header :30-32; LIMITATIONS pascard :29 |
| TransferOwnership updated inline datum `newDatum.ownerPkh === newOwnerPkh` (:303-307) | dropped — continuing-output datum inspection unexpressible (PAS-12/PAS-15(8)) | header :32; LIMITATIONS pascard :30 |
| RevokeDelegate legs: `findTokenWithPrefix(…, "d")` (:311), `DelegationDatum` decode (:312), `findIdentityOwner` reference-input owner scan (:315, :370-384), owner-signature (:317-320), burn `=== -1` (:323-326) | dropped — branch is bare `accept`, **documented fail-open** with the exact consequence stated ("a revoke spend need not burn, so the delegation/attribute token survives and the UTXO moves freely") | artifact :64-66; header :32-37; LIMITATIONS pascard :31 |
| RevokeAttribute legs (:328-344, incl. `findIdentityOwner` :333, burn :341-344) | same disposition, same recording | artifact :67-69; header :32-37; LIMITATIONS pascard :31 |
| Mint legs CreateIdentity one-shot (:87-116), AddDelegate (:118-171), PublishAttribute (:173-244), Burn (:246-251) | unmapped with the purpose choice; recorded per-leg in LIMITATIONS with source lines | header :37-40; LIMITATIONS pascard :25 |
| Token-name helpers `"i" ++ uniqueId` (:68-69), `"d" ++ blake2b_224(…)` (:72-76), `"a" ++ blake2b_224(…)` (:79-80) | dropped — only evidenced hash form is the redeemer Sha256 predicate (PAS-13 DON'T names blake2b); no concatenation/prefix scan | header :20-22; LIMITATIONS pascard :26; PAS-13 text re-read this session |
| `IdentityDatum(ownerPkh: PubKeyHash)` (:16) | **typed 1:1** — single field at wire position 0, rename `ownerPkh` → `owner` per PAS-14 lowercase convention, no ABI shift (recorded) | artifact :54-56; header :40-42; LIMITATIONS pascard :33 |
| `DelegationDatum` 5 fields (:19-26), `AttributeDatum` 3 fields (:29-34) — ByteString/PosixTime-dominated | undeclarable — evidenced field types are `PaymentKeyHash`/`Integer` only (PAS-04/PAS-15(10)); recorded as capability gaps, field counts stated accurately | header :42-44; LIMITATIONS pascard :32 |
| Delegation validity window `txStartTime >= validFrom`, finite `txEndTime <= validUntil` (:204-211) | dropped with the mint half; no upper-bound form evidenced (lower-bound `StartsAtOrAfter`/`StartsAfter` only) — claim re-verified this session: `grep -rn "Ends\|EndsBefore\|EndsAt" examples/family/contracts/ test/family/locked_fc01/ --include="*.pascard"` → no matches (exit 1) | LIMITATIONS pascard :34 |
| Non-transferability of d/a tokens (doc :59-60) | not restatable; recorded | header :21-22; LIMITATIONS pascard :35 |
| Off-chain fullstack drivers, Scalus derives/imports (:1-11) | untranslated — no host-language code (A7) | LIMITATIONS pascard :36 |
| `findOwnInputOrFail` / own-address `policyId` derivation (:264-268) | plumbing for the recorded token legs; no address introspection exists on the surface — covered by the recorded address/credential gap; the `:267-268` fail arm is unreachable for a spending script's own address | LIMITATIONS pascard :29 (capability-level recording) |
| Net acceptance relation | honestly stated **strictly weaker on every branch**, with the precise scope "each source-accepted spend of an identity-shaped datum is accepted" and the two additional-acceptance classes enumerated | header :44-49; LIMITATIONS pascard :37 |

Every banner line-reference I checked against the source is accurate: helpers :68-80,
mint :84-253, `findTokenWithPrefix` call :276-277, owner gate :280-283,
countersignature :285-289, return-output block :292-301, inline-datum block :303-307,
revoke legs :309-344 (findIdentityOwner body :370-384, called at :315 and :333). The
SpendAction constructor order (:45-49) matches the artifact enum exactly. No silent
simplification found; nothing policy-bearing is both missing from the artifact and
absent from LIMITATIONS.

**Posture-ladder note (PAS-19, audited, not a finding):** the revoke legs are strongly
gated in the source, so rung (c) ("no-op-ish accept") does not literally apply; rung (b)
(fail-closed on source evidence) is not achievable here — the revoke spend's datum is a
DelegationDatum/AttributeDatum, and any `Datum`-typed guard would bind the wrong shape
(the CU-047 accepted artifact documents exactly this fail-closed-by-misshape effect).
The chosen disposition — bare `accept`, kept in source order, disclosed fail-open with
the net relation — is the accepted campaign precedent for strongly gated legs this
surface cannot guard: CU-005 (Bid/Withdraw, accepted r1) and CU-006 (Start/Bid,
accepted) render real source conditions as bare-accept branches with the same style of
disclosure. The recording is complete and the direction is never misstated, which is
what rubric class 1 blocks on.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned by the route register, cross-checked this
session against the authorities (sha256s in SHA256SUMS):

- File shell is exactly PAS-17 shell 1 (`program N;` / `params Context` / type
  declarations / `begin … end.` — **no era clause, no `purpose` clause**; the purpose
  lives only in the provenance header, `purpose: spending` at header :9): matches
  PAS-17(1) verbatim and the accepted precedents CU-005 (`.pascard:37-46`),
  CU-006 (`.pascard:37-45`), CU-047 (read this session), which the banner cites.
- `type IdentityDatum record owner: PaymentKeyHash; end;` — PAS-04 record form
  (FC01-claim:3-6, read this session); field type `PaymentKeyHash` is one of the two
  evidenced field types (PAS-04, PAS-15(10)).
- `type SpendAction = (TransferOwnership, RevokeDelegate, RevokeAttribute);` — PAS-04
  enum form (FC05-vault:13 `type RecoveryAction = (Claim, Cancel);`, read this
  session); the enum is referenced implicitly by the `case` labels, the FC05/FC06
  pattern.
- `case Context.Redeemer of` with bare labels, `begin … end` per branch, exhaustive
  over the three declared constructors, punctuation exactly per PAS-06: non-final
  branches close `end;` (:63, :66), final branch closes bare `end` (:69), case closes
  bare `end` (:70), program closes `end.` (:71) — byte-pattern identical to FC05
  vault.pascard:15-27.
- `require Context.Tx.SignedBy(Datum.owner);` — PAS-08 route form, exact FC01-claim:8
  idiom; `Datum.owner` is the PAS-05 route-register implicit-datum read.
- Single `require` per line, final bare `accept` with no semicolon per branch — PAS-07.
- No `reject`, no `if/then/else`, no loops, no compound conditions, no invented forms,
  no embedded UPLC, no pseudo-imports, no cross-language leakage (A7 clean by full read
  of the 71-line artifact).
- W3-specific mint-shell caveat not triggered: no `plutus v3` pragma, no minting forms
  (`MintsExactlyOne`/`AuthoritySpent` absent); purpose is spending.
- A6 determination: every form the artifact uses is authority-sanctioned (route
  register, PAS-17 shell 1), and there is no parse failure to log — the artifact parses
  clean (class 6). `a6_confirmed: true` on the sanction leg; the rejection-logging leg
  is vacuous for a parsed-clean artifact.

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical FC05 example: PascalCase program name derived from the unit
slug (`CardanoFoundationTemplateDecentralize`, PAS-14), PascalCase type names
(`IdentityDatum`, `SpendAction`), lowercase record field (`owner`), lowercase keywords,
one require-guard-per-line policy style (PAS-07), FC05-shaped exhaustive dispatch with
bare-accept inexpressible branches in source order (the CU-005/CU-006 idiom). Header
layout (A1 fields first, then the narrative with source-line citations) matches the
W2/W3 wave convention observed in CU-006, CU-047 and sibling CU-013 (all read this
session). `reviewer: queued` per PAS-21(1); lane id `w3-cu-0014-pascard` matches the
unit-based convention (PAS-21(2)) and the W3 siblings.

Observation (not a finding): the derived program name collides with sibling unit
CU-013's (`CardanoFoundationTemplateDecentralize` in both) because the two unit slugs
differ only in the unit number and PAS-14's mechanical slug derivation strips it; the
CU-005/CU-006 pair disambiguated (`…Auction` / `…AuctionScal`) but no PAS rule requires
cross-unit name uniqueness, the files never co-load (one `program` per file, no module
system), and CU-013 carrying the same name was accepted in this same wave without a
finding — flagging it here would be inconsistent.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the companions was audited:

- VERIFICATION.md pascard row (exit 0, `parsed-clean`, first diagnostic
  `name: CardanoFoundationTemplateDecentralize`) — **reproduced byte-exactly** (class 6).
- Every banner/LIMITATIONS source-line citation spot-checked is accurate (class 1
  table); field counts (5 and 3 for DelegationDatum/AttributeDatum) verified against
  source :19-34; the source doc comment's non-transferability statement (:59-60)
  verified.
- LIMITATIONS "no validity upper-bound form is evidenced … (lower-bound
  StartsAtOrAfter/StartsAfter only)" — re-verified by my own grep (class 1).
- LIMITATIONS "only evidenced hash form is the redeemer Sha256 predicate (PAS-13 DON'T
  names blake2b)" — PAS-13 text re-read this session; accurate.
- Lane-uncertainty notes (LIMITATIONS pascard :40) are themselves honest: the parse
  gate was indeed not run by the lane (lanes are forbidden); the controller-assembled
  VERIFICATION.md pascard row is the one I reproduced independently; the disclosed
  PAS-20 purpose choice and the sibling-read note match what I see in the unit
  directory (`.abas` sibling also declares spending, per SOURCE.md :31-33 — I did not
  audit the sibling artifact itself, out of scope).
- No overstated fidelity: the artifact claims only the owner-gate subset and states
  the net relation as strictly weaker in two places (header :44-49, LIMITATIONS :37);
  the fail-open consequence of the revoke branches is stated in plain terms.
- No fabricated or overstated evidence found.

## Class 5 — License/provenance (blocking): PASS

Artifact header (:1-13) and SOURCE.md (:1-12) carry every A1 field, all verified:

- unit-id `CU-014-cardano-foundation-template-decentralize`, corpus-row `CC-0014` —
  matches catalogue row CC-0014 (title/category cross-checked this session against
  `catalogue/tables/contract_catalogue.jsonl`).
- source-repo `cardano-foundation/cardano-templates`, pin
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path
  `decentralized-identity/fullstack/DecentralizedIdentityValidator.scala` — the corpus
  checkout directory `…/cardano-templates/cbc86fc5d5a2/…` holds exactly this file.
- source-sha256 `8f13588e…6e57` — re-verified this session (`shasum -a 256`), matches.
- license `MIT` — verified against the corpus checkout's
  `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` ("MIT
  License … Copyright (c) 2025 Cardano Foundation", `head -5` this session); no
  GPL/AGPL issue (A8).
- purpose `spending` (header + SOURCE.md :26-27) — the expressible purpose of the
  dual-purpose source; the minting half is recorded as a gap (class 1), the row's
  "Minting + spending" annotation is thereby honored.
- base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified: `git cat-file -t`
  → commit, `git log -1` → 2026-09-18, "review(stage0): accept finite R4 exit
  correction"), date `2026-09-27`, lane `w3-cu-0014-pascard` — all as the ask pins.
- `reviewer: queued` — correct for an artifact in its first review round (PAS-21(1);
  this is W3 round 1, no earlier review of this artifact exists).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md pascard row records: command `dune exec pascard -- parse <artifact>`
(executed via `_build/install/default/bin/pascard`, snapshot copy), exit 0, mechanical
state `parsed-clean`, diagnostic `name: CardanoFoundationTemplateDecentralize`.

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-014-cardano-foundation-template-decentralize/CU-014-cardano-foundation-template-decentralize.pascard
name: CardanoFoundationTemplateDecentralize
params: [Context]
body: [case]
EXIT: 0
```

Exit 0 and first diagnostic line match VERIFICATION.md byte-for-byte. The parsed-clean
result is the expected one for a route-register shell-1 artifact (style-guide
parse-gate note: "Route-register artifacts … are expected to parse"); A3 sanction was
judged by the registers, not by this acceptance (class 2). Per the ask, no build was
run or needed — the installed binary (`_build/install/default/bin/pascard`, symlink to
`src/pascard/pascard_main.exe`) executed and produced the recorded diagnostic; the
parser is the baseline parser (class checks-run item 6).

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact>` → `439569c3…4d03` (matches ask pin).
2. `shasum -a 256 <corpus DecentralizedIdentityValidator.scala>` → `8f13588e…6e57`
   (matches header/SOURCE.md pin).
3. Full read: artifact (71 lines); `DecentralizedIdentityValidator.scala` (385 lines);
   SOURCE.md; LIMITATIONS.md; VERIFICATION.md; REVIEW-RUBRIC.md; `sections/pascard.md`
   (PAS-01..PAS-21); `test/family/locked_fc01/family_vesting_claim.pascard`; FC01-claim
   and FC05-vault pascard examples; accepted precedents CU-005 / CU-006 / CU-047
   pascard artifacts; W3 sibling CU-013 pascard artifact and its accepted w3-r1
   dossier (format convention).
4. `_build/install/default/bin/pascard parse <artifact>` → exit 0, output above.
5. `grep -rn "Ends\|EndsBefore\|EndsAt" examples/family/contracts/ test/family/locked_fc01/ --include="*.pascard"` → no matches (exit 1).
6. `git log --oneline 2c2700dcc..HEAD -- src/pascard` → empty (baseline parser);
   `-- src` shows uplc-only commits; `git cat-file -t 2c2700dcc…` → commit.
7. `grep` of `catalogue/tables/contract_catalogue.jsonl` for CC-0014 → row fields
   cross-checked (title, category Identity / credential, purpose "Minting + spending").
8. `head -5` of the corpus checkout's cardano-templates LICENSE → MIT.
9. `grep -o 'SignedBy\|case Context.Redeemer\|purpose spending'` on
   PHASE8-DESIGN-ACTIONS.html → SignedBy present (2); artifact uses route-register
   forms sanctioned by the FC00–FC07 examples and PAS-17; nothing in the authorities
   forbids them.

## What I did NOT check

- The other four languages' artifacts/rows in this unit's SOURCE.md / LIMITATIONS.md /
  VERIFICATION.md (cabol/adabasic/karda/cardalog) — those belong to their own review
  cells; I neither reproduced their parse claims nor audited their limitations.
- Compilation of the artifact to UPLC (no compile route was named for this review;
  parse gate only, per the ask — no builds run).
- The translator's self-report (never seen, never requested — bias control, plan §9).
- `staging/w3-gate.jsonl` / `w3-self-reports.jsonl` (controller-owned staging; out of
  reviewer scope).

## Dossier

`lode/language-family/corpus-translation-2026-09-17/reviews/w3-r1/CU-014-cardano-foundation-template-decentralize-pascard/`
(REVIEW.md, SHA256SUMS — hashes of the artifact, its three companions, the corpus source
and LICENSE, the catalogue, the locked fixture, the Phase 8 authority, the rubric, the
pascard style section, the two canonical examples read, and the four accepted
precedents/siblings read).
