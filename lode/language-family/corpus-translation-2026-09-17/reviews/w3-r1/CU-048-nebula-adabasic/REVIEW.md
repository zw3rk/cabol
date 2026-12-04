# VERDICT: ACCEPT — CU-048-nebula × adabasic (W3 round 1)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-27 per the dispatch's reviewer-identity block; session executed 2026-09-28 host time
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified to
  exist this session (`git cat-file -e` OK; `git log -1` shows commit date 2026-09-18,
  "review(stage0): accept finite R4 exit correction")
- repo HEAD at review time: `1422ac6e4be74cec0d4a350ad008c66ffe5004ae`, branch
  `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.abas`
  sha256 `d94ae5e85c4f7e59144fd03ffe44f4fc1a2c8aa7769ffb75fd8509b521e96139` — verified by my own
  `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row
  (`artifact_sha256`, sha-pinned to the bytes I reviewed)
- recommended recording: **accepted-pending-route** (a6_confirmed = **true** — every locked-surface
  form the artifact uses is fixture/Phase-8/style-guide sanctioned (§2), and the parse failure is
  reproduced by me and logged in VERIFICATION.md byte-identically (§6))
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w3-r1/CU-048-nebula-adabasic/`, created with `mkdir -p`).
  No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`), `src/`, `test/`, `Makefile`, `examples/`
  file, or locked-surface-migration file was created, modified, or staged; the artifact was not
  modified; no corpus code executed (corpus files read and hashed only); git used read-only
  (`cat-file`, `log`, `rev-parse`); no builds run (the pre-existing
  `_build/install/default/bin/adabasic` binary — symlink to
  `../../../default/src/adabasic/adabasic_main.exe`, dated Sep 28 02:09 — was invoked for the
  prescribed parse gate only). Campaign ledgers (`corpus-idiomatic/cardano-2026-08-29/units.jsonl`,
  `coverage.jsonl`) were **read** only, to audit header↔ledger consistency per ABA-24(2) and the
  W1/W2 precedent.

## 0. Verdict in one paragraph

The artifact is a correct, honest, fully sanctioned locked-surface translation of the Nebula
trade validator's spending policy: the typed datum decode is carried by the fixture-shaped `DIM`
(ABA-07), the three-arm redeemer dispatch with total `CASE ELSE` is the LD-A4 sanctioned
supplemental form, the wholly inexpressible Sell and Buy arms fail closed (ABA-22 rung b) with
every owed source check enumerated in the header banner and again in LIMITATIONS.md with
line-accurate citations I re-verified against `validators/nebula.ak`, `lib/nebula/types.ak`,
`lib/nebula/utils.ak`, `lib/nebula/validation.ak` and `lib/nebula/constants.ak`, and the one
expressible leg — Cancel's owner-signature check (the payment-key arm of `tx_signed_by_address`)
— is translated exactly with the fixture's own `REQUIRE … IN Ctx.Signers` form, matching the
accepted CU-047/CU-105 posture (express the signer-only leg, fail closed the value legs). The net
acceptance relation (Cancel identical for payment-key owners and strictly stronger for
script-credential owners; Sell/Buy strictly stronger; CASE ELSE unreachable in the source) is
stated in the banner and per-arm in LIMITATIONS per ABA-22. Every testable claim in SOURCE.md,
LIMITATIONS.md and VERIFICATION.md re-derived true this session, including the parse diagnostic
(reproduced byte-identically) and both sha256 pins. The rejection is the expected pre-lock-route
rejection of the fixture's own `TARGET PlutusV3` spelling — the route rejects the locked fixture
itself with the same diagnostic class (reproduced, §6) — so A6 holds and the artifact should be
recorded accepted-pending-route.

## 1. Fidelity (blocking) — PASS

Source of record read IN FULL this session:
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/spacebudz/nebula/4226eae252f3/contract/src/nebula/validators/nebula.ak`
(57 lines), sha256 `090b3485706847ffa842e8031dbda413bc6bfba516cbbeb1fd2f79afd20338ae` — matches
the dispatch, the artifact header (`:6`), SOURCE.md (`:9`) and units.jsonl (`source_sha256`).
Policy helpers read in full: `lib/nebula/types.ak` (85 lines), `lib/nebula/utils.ak` (224 lines),
`lib/nebula/validation.ak` (392 lines); `lib/nebula/constants.ak` (head -30, labels and keys).

Policy inventory and its disposition:

| Source element | Where | Disposition in artifact |
|---|---|---|
| `validator spend(protocol_key: Option<PublicKeyHash>, royalty_token: RoyaltyToken)` — spending purpose, two validator parameters | nebula.ak:10-13 | `SPENDING CONTEXT Ctx` (artifact:73) preserves the spending purpose (A9, never swapped); parameters not declared — recorded gap LIMITATIONS:45 (ABA-24(3) default declined because their only consumers, `paid_protocol`/`paid_fee`, sit in fail-closed legs; same declination as accepted CU-094 `.abas:44-49`) |
| `TradeDatum = Listing(ListingDetails) | Bid(BiddingDetails)`; both variants carry `owner: Address`; Listing also `requested_lovelace`, `private_listing`; Bid also `requested_option` | types.ak:16-25, 71-74 | flattened to one record carrying `Owner` once — `DIM TradeDatum AS NebulaTradeDatum = Ctx.Datum` (artifact:79); variant payloads unrepresented — recorded LIMITATIONS:43; banner artifact:55-59 |
| `TradeAction = Sell | Buy | Cancel` | types.ak:76-80 | `SELECT CASE REDEEMER` arms `CASE Sell` / `CASE Buy` / `CASE Cancel` (artifact:82,88,95), source order |
| Sell: `expect Bid(bidding_details) = datum`; `accepted_lovelace = value.lovelace_of(own_input.output.value)` | nebula.ak:21-23 | inexpressible (datum-variant discrimination, own-input value read) — fail closed `REJECT "sell cannot be verified"` (artifact:87); recorded LIMITATIONS:40; banner artifact:22-24 |
| Sell: `expect Some(_) = paid_fee(...)` — reference-input scan for exactly one royalty token, RoyaltyInfo decode, per-recipient `accepted*10/fee` clamped by min/max, paid via outputs carrying the inline `PaymentDatum` | nebula.ak:24-25; validation.ak:76-102 (read, line-exact); checked_fee_recipients validation.ak:18-55; value_paid_to_with_datum utils.ak:91-107 (single-output uniqueness `[output] -> … _ -> error` utils.ak:96-106) | inexpressible — subsumed by the fail-closed arm; recorded LIMITATIONS:40, 46; banner artifact:24-30 |
| Sell: `paid_protocol(tx, protocol_key)` — output scan to the optional protocol key, no-op when `None` | nebula.ak:26; validation.ak:57-74 (read, line-exact; `None -> True` at :72) | inexpressible — recorded LIMITATIONS:40; banner artifact:30-32 |
| Sell: `paid_buyer(...)` — exact `without_lovelace` value equality, or policy-constrained asset with CIP-0067 label ∉ {100 reference, 500 royalty, 600 ip}, plus CIP-0068 type/trait metadata checks | nebula.ak:26-30; validation.ak:168-258 (read, line-exact; label checks :189-194, :252-253; constants.ak label_length/label_100/label_500/label_600/type_key/traits_key verified) | inexpressible — recorded LIMITATIONS:40; banner artifact:32-36 |
| Buy: `expect Listing(listing_details)`; royalties computed on `requested_lovelace`; `expect Some(remaining_lovelace) = paid_fee(...)` | nebula.ak:32-36 | inexpressible — fail closed `REJECT "buy cannot be verified"` (artifact:94); recorded LIMITATIONS:41; banner artifact:37-39 |
| Buy: private listing requires `tx_signed_by_address(tx, owner)`, no-op when `None` | nebula.ak:37-40 | inexpressible (address-credential resolution, Option field) — recorded LIMITATIONS:41; banner artifact:39-40 |
| Buy: `paid_protocol && checked_private_listing && paid_seller(tx, payment_datum, listing_details, remaining_lovelace)` — seller paid ≥ requested minus royalties | nebula.ak:41-46; paid_seller validation.ak:332-341 (read, line-exact) | inexpressible — recorded LIMITATIONS:41; banner artifact:41-42 |
| Cancel: owner from whichever datum variant; `tx_signed_by_address(tx, owner)` — VerificationKeyCredential arm is `list.has(tx.extra_signatories, keyhash)`; ScriptCredential arm is `signed_with_input` (input at same script hash) | nebula.ak:48-54; utils.ak:43-49 (read, line-exact), signed_with_input utils.ak:51-66 | payment-key arm translated: `REQUIRE TradeDatum.Owner IN Ctx.Signers` + `ACCEPT` (artifact:101-102) — the fixture's sanctioned typed membership (fixture:10, ABA-15); script-owner arm dropped — recorded LIMITATIONS:42; banner artifact:53-55 |
| `PaymentDatum { output_reference: own_input.output_reference }` double-satisfaction tagging | nebula.ak:16-18; utils.ak:91-107 | inexpressible — recorded LIMITATIONS:46; banner artifact:29-30 |
| Three-variant `when action is` match is total; no else arm | nebula.ak:20-55 | defensive `CASE ELSE REJECT "unsupported redeemer"` (artifact:103-106) — unreachable in source; recorded LIMITATIONS:47 and banner artifact:64-66 |
| No validity-interval logic anywhere in the policy | nebula.ak (full read); utils.ak/validation.ak use inputs/outputs/reference_inputs/datums/extra_signatories only | `Ctx.ValidityStart` unused — recorded LIMITATIONS:48 ("ABA-21 not triggered") — verified true |

Every policy-bearing element of the source is either translated with a sanctioned form or recorded
in LIMITATIONS.md with a correct citation. No silent simplification found. Sell and Buy fail
closed — ABA-22 rung b, the correct posture: an unverified trade could pay no royalties, protocol
fee, seller, or buyer, so accepting would authorize unverified state transitions; the Cancel
posture (express the signer-only leg) is the accepted CU-047 (`WithdrawOrUpdate`) / CU-105
(`Unlist`) precedent the lane cited. Net acceptance relation stated in the banner (artifact:61-66)
and per-arm in LIMITATIONS (:40-42) — the ABA-22-required direction sentences are present
("strictly stronger" on all three arms' relevant domains).

Non-policy source correctly not translated: the `test` blocks in utils.ak (:68-87, :109-151,
:165-223) and validation.ak (:104-166, :260-330, :343-391) are host-language scaffolding with no
on-chain policy; `adjust_lower_bound`/`adjust_upper_bound` (utils.ak:153-187) and `get_data`
(utils.ak:24-33) are subsumed by the recorded paid_fee gaps; `fixture.ak` is test support.
Sibling `oneshot.ak` (minting validator bundled into the CC-0048 row note, W3-selection.md:95) is
outside the pinned source of record for this unit (the ask and units.jsonl pin
`validators/nebula.ak`); the header names its subject precisely ("validators/nebula.ak, validator
spend, spending purpose") and claims no minting coverage — the pascard sibling recorded the same
scope explicitly (LIMITATIONS:33). Observation only; not a gap in the artifact's own records.

## 2. Surface legality (blocking) — PASS

Full form inventory of the artifact (read in full; 109 lines) against sanction:

| Form | Artifact line | Sanction |
|---|---|---|
| `'` apostrophe comments (metadata + prose) | 1-66, 74-78, 83-86, 89-93, 96-100, 104-105 | LD-A3 ("AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is rejected" — PHASE8-DESIGN-ACTIONS.html LD-A3 section, read this session); fixture:9 |
| `CONTRACT FamilyNebulaTrade` … `END CONTRACT` | 68, 109 | fixture:1,15; ABA-01 |
| `TARGET PlutusV3` | 69 | fixture:2; LD-A3 normative spelling |
| `USES NebulaTradeDatumV1` (one module, one line) | 70 | fixture:3; LD-A3 one-module-per-line; schema-stub posture per accepted siblings (below) |
| `VALIDATOR Trade` / `SPENDING CONTEXT Ctx` | 72-73 | fixture:5-6; LD-A3 |
| `DIM TradeDatum AS NebulaTradeDatum = Ctx.Datum` | 79 | fixture:7 (`DIM ClaimDatum AS VestingDatum = Ctx.Datum`); LD-A3; module `NebulaTradeDatumV1` → type `NebulaTradeDatum` follows the fixture's V1-module/plain-type pattern (VestingDatumV1/VestingDatum) and accepted CU-047 (AskDatumV1/AskDatum) |
| `SELECT CASE REDEEMER` / `CASE Sell` / `CASE Buy` / `CASE Cancel` / `CASE ELSE` / `END SELECT` | 81-107 | LD-A4 supplemental example (verbatim shape `CASE Claim … CASE Refund … CASE ELSE … REJECT "unsupported redeemer" END SELECT`, quoted in ABA-12); campaign precedent in accepted CU-017/CU-047/CU-094/CU-105 `.abas` (read this session) |
| `REJECT "sell cannot be verified"`, `REJECT "buy cannot be verified"`, `REJECT "unsupported redeemer"` | 87, 94, 106 | LD-A4 `REJECT "refund is unavailable"`; ABA-06 (message-carrying REJECT) |
| `REQUIRE TradeDatum.Owner IN Ctx.Signers` | 101 | fixture:10 shape; LD-A3 typed `IN` membership; ABA-15 |
| `ACCEPT` | 102 | fixture:13; ABA-05 |

No pre-lock forms anywhere: no `WITH`/`MATCH`/`WHEN`, no `TRANSACTION_*` builtins, no
`FOR EACH`/`SUM`/`WHILE`, no `CONST` identity literals, no `AND`/`OR`, no arithmetic operators,
no in-file `TYPE` declarations, no `*>`/REM/`{…}`/`//`/`%` comments — my foreign-syntax grep
(`\*>|REM |//|\{|%\s|WITH |MATCH |TRANSACTION_|CONST |FOR EACH|FUNCTION|PARAMETER`) over the
artifact returned one hit, the `{` at artifact:16 inside the prose comment
`lib/nebula/{types,utils,validation}.ak` (a brace-glob in English text, not syntax). ABA-19
single-surface discipline holds. No cross-language leakage. The W3-specific minting-form concern
(FC04 `Context.Tx.*` forms under a v3 pragma) does not apply — this is a spending artifact with
no mint forms.

The one form the pre-lock route rejects — `TARGET PlutusV3` (artifact:69) — is the locked
fixture's own normative spelling (fixture:2; LD-A3 "The locked AdaBasic fixture is the normative
spelling"); the route rejects the fixture itself with the same diagnostic class (§6). Per the
ask and rubric §5, A3 is judged by sanction, not by route acceptance.

`USES NebulaTradeDatumV1` stub posture: no schema module resolves at the base commit — grep this
session finds `NebulaTradeDatum` only in the artifact itself, and the fixture's own
`VestingDatumV1` has no resolver product in `src/` either (grep, this session). The stub is the
accepted campaign pattern (`USES AskDatumV1` accepted CU-047 `.abas:49`; `USES MarketplaceDatumV1`
accepted CU-094 `.abas:65`; `USES ListingDatumV1` accepted CU-105 `.abas:60`), and the gap/
stand-in nature is disclosed in the lane uncertainties (LIMITATIONS:51). The artifact imports
nothing fabricated and declares no schema in-file (in-file type declarations are an ABA-20 gap,
correctly not attempted).

## 3. Idiomaticity (quality) — PASS

- ABA-17 naming: `FamilyNebulaTrade` (Family<Unit><Phrase> PascalCase), `VALIDATOR Trade`
  (PascalCase role), `Ctx`, `TradeDatum`, field `Owner` PascalCase, keywords UPPERCASE — fixture
  shapes throughout.
- ABA-18 layout: four-space indent per level (body 4, CASE 8, arm statements 12 — identical to
  accepted CU-047 `.abas:61-78`), one statement per line, apostrophe comments, no tabs (read in
  full).
- ABA-10 rationale comments on every arm, including why Sell/Buy reject (artifact:83-86, 89-93),
  what Cancel owes and which arm is expressed (artifact:96-100), and why CASE ELSE exists
  (artifact:104-105).
- ABA-06 message-carrying `REJECT`s; plain `REQUIRE`.
- ABA-12/LD-A4 explicit totality: `CASE ELSE` kept though unreachable — disclosed
  (LIMITATIONS:47).
- Header layout (12 lowercase metadata keys, blank, prose policy banner, blank, CONTRACT) matches
  the accepted CU-017/CU-047/CU-094/CU-105 `.abas` layout byte-pattern (all read this session);
  the banner's owed-policy enumeration and net-acceptance-relation paragraph follow the accepted
  CU-047 banner structure.
- CASE arms kept in source order (Sell, Buy, Cancel), mirroring the Aiken match (nebula.ak:20-55).
- Posture consistency with accepted precedent: express the signature-only leg + fail closed the
  value legs (CU-047 WithdrawOrUpdate/Buy, CU-105 Unlist/Buy — both accepted); decline ABA-24(3)
  parameter relocation when parameters feed only fail-closed legs (accepted CU-094 `.abas:44-49`).
  No deviation from an accepted precedent without recorded justification.

No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Every claim I could test, tested (the companions are controller-assembled from the lane's
self-report; none is credited as proof — all were audited against reality):

- SOURCE.md row metadata (CC-0048, Nebula, Marketplace/NFT, spacebudz/nebula @
  4226eae252f35288e2f082ebff72e1573f72f7e1, contract/src/nebula/validators/nebula.ak, sha256
  090b3485…, MIT, W3) — matches units.jsonl CU-048 row (read this session) and
  W3-selection.md:95; source sha256 re-derived by me (§7 check 2).
- LIMITATIONS adabasic section — every entry verified against source text this session:
  Sell/Buy fail-closed claims vs artifact:87/94 and the owed checks vs nebula.ak:21-47,
  validation.ak:57-74/76-102/168-258/332-341 (line-exact); Cancel key-arm identity claim vs
  utils.ak:43-49 (`VerificationKeyCredential(keyhash) -> list.has(tx.extra_signatories, keyhash)`
  at :45-46, `ScriptCredential(scripthash) -> signed_with_input(tx, scripthash)` at :47 — the
  LIMITATIONS ":47" citation is exact); datum-union flattening vs types.ak:71-74 and shared
  `owner` field vs types.ak:17,23; Address→payment-key-hash narrowing vs `Ctx.Signers` type
  `LIST OF PaymentKeyHash` (ABA-08); parameter non-relocation rationale vs ABA-24(3) and the
  accepted CU-094 precedent; PaymentDatum machinery vs nebula.ak:17-18 + utils.ak:91-107;
  CASE ELSE unreachability vs the total three-variant match nebula.ak:20-55; "no time legs"
  vs full reads of nebula.ak/utils.ak/validation.ak (no validity-range usage anywhere).
- "The CASE ELSE arm is unreachable in the source, whose three-variant match is total"
  (banner artifact:64-66, LIMITATIONS:47) — verified: `when action is { Sell -> … Buy -> …
  Cancel -> … }` with no fallback (nebula.ak:20-55).
- "purpose: spending" (header:8) — verified: the source is `validator spend(…)` returning
  `fn(datum, action, ctx) -> Bool` (nebula.ak:10-14), a spending-purpose validator; the artifact
  declares `SPENDING CONTEXT` (artifact:73). Purpose preserved, never swapped.
- VERIFICATION.md adabasic entry (exit 1, parse-rejected-route-prelock, diagnostic at 69:1) —
  reproduced byte-identically by me (§6). No fake verification data.
- Lane uncertainty disclosures (LIMITATIONS:51) are honest and accurate: parse route not run by
  the lane (consistent with the controller-run gate recorded in VERIFICATION.md); the
  CU-047-vs-CU-017 posture choice is disclosed with reasons; the schema-registry dependency and
  the `Ctx.Signers` ≈ extra_signatories reading (ABA-15/FAM-2) are disclosed as assumptions, all
  matching the accepted-precedence readings.
- No overstated fidelity: the artifact claims strictly-stronger-than-source on Sell/Buy and
  identical-or-stronger on Cancel — both accurate; nothing is claimed verified that was not.

## 5. License/provenance (blocking) — PASS

Header block (artifact:1-12) carries all checklist-A1 fields: `unit-id: CU-048-nebula`,
`corpus-row: CC-0048`, `source-repo: spacebudz/nebula`,
`source-commit: 4226eae252f35288e2f082ebff72e1573f72f7e1`,
`source-path: contract/src/nebula/validators/nebula.ak`,
`source-sha256: 090b3485…` (verified == actual file bytes), `license: MIT`, `purpose: spending`,
`base-commit: 2c2700dcc…` (verified to exist), `date: 2026-09-27`, `lane: w3-cu-0048-adabasic`,
`reviewer: queued`.

- License hygiene: corpus LICENSE file at
  `repositories/spacebudz/nebula/4226eae252f3/LICENSE` reads "MIT License / Copyright (c) 2026
  Rightstuff Innovations" (head -5, this session); SPDX id matches units.jsonl (`license: MIT`)
  and W3-selection.md:95. No GPL/AGPL issue.
- `reviewer: queued` is correct — this artifact has not been through any earlier review round
  (this is W3 round 1; ABA-24(1): lanes write `queued`, controller fills after ACCEPT).
  coverage.jsonl agrees: `review: "queued (W3 round 1)"`, `reviewer: "queued"`.
- Header↔ledger consistency (read-only audit): coverage.jsonl's CU-048 adabasic row carries the
  identical lane token `w3-cu-0048-adabasic`, identical artifact sha256, identical parse state and
  diagnostic — no padding divergence of the W2 kind (CU-047 header `w2-cu-0047-…` vs ledger
  `w2-cu-047-…`); the W3 ledger adopted the 4-digit form, so the header and ledger agree exactly.

## 6. Parse evidence (blocking) — PASS; a6_confirmed = true

VERIFICATION.md adabasic entry records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`, snapshot copy), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`…/CU-048-nebula.abas:69:1: [ABAS-E2101] TARGET requires a dotted target name`.

Reproduced by me this session, exactly the ask's prescribed command, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-048-nebula/CU-048-nebula.abas:69:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT: 1
```

Byte-identical to VERIFICATION.md (same path, same 69:1 — the artifact's `TARGET PlutusV3` line —
same diagnostic text, same exit 1), and to the coverage.jsonl row's `parse_exit`/`diagnostic`.

Cross-check (same route against the locked fixture itself):

```
$ _build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
FIXTURE-EXIT: 1
```

The route rejects the normative fixture with the identical diagnostic class — confirming the
artifact's rejection stems from the fixture-sanctioned `TARGET PlutusV3` spelling, exactly the
A6/§2.2 situation (style guide §Parse route: "this route rejects the locked fixture").

A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned (§2
inventory: fixture + LD-A3 + LD-A4 + style guide); (b) the parse failure is reproduced and logged.
Note the parser halts at the first diagnostic (line 69), so forms after `TARGET` were not
exercised by the route; their sanction is established by the §2 authority audit, per the ask's
"judge A3 by sanction, not by route acceptance" law. **a6_confirmed = true.**

## 7. Checks run (every command, this session)

1. `shasum -a 256 <artifact>` → `d94ae5e85c4f7e59144fd03ffe44f4fc1a2c8aa7769ffb75fd8509b521e96139`
   — matches dispatch value and coverage.jsonl `artifact_sha256`. PASS.
2. `shasum -a 256 <corpus …/validators/nebula.ak>` →
   `090b3485706847ffa842e8031dbda413bc6bfba516cbbeb1fd2f79afd20338ae` — matches dispatch,
   header:6, SOURCE.md:9, units.jsonl. PASS.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches the style
   guide's pinned fixture sha. PASS.
4. `_build/install/default/bin/adabasic parse <artifact>` (from repo root) → exit 1,
   diagnostic `…:69:1: [ABAS-E2101] TARGET requires a dotted target name` — byte-identical to
   VERIFICATION.md and coverage.jsonl. PASS (the ask's named check, run at the named scale).
5. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit 1, `…:2:1: [ABAS-E2101] TARGET requires a dotted target name` — fixture rejected
   identically. PASS (A6 cross-check).
6. `git cat-file -e 2c2700dcc…` OK; `git log -1` on base (2026-09-18); `git rev-parse HEAD`
   (`1422ac6e4…`). PASS.
7. Foreign-syntax scan: `grep -nE '\*>|REM |//|\{|%\s|WITH |MATCH |TRANSACTION_|CONST |FOR EACH|FUNCTION|PARAMETER'
   <artifact>` → one hit, the `{` in the prose brace-glob at artifact:16 — not syntax. PASS.
8. Read in full: artifact (109 lines); corpus `validators/nebula.ak` (57 lines);
   `lib/nebula/types.ak` (85 lines); `lib/nebula/utils.ak` (224 lines);
   `lib/nebula/validation.ak` (392 lines); `lib/nebula/constants.ak` (head -30 — labels, keys);
   corpus LICENSE (head -5); unit companions SOURCE.md / LIMITATIONS.md / VERIFICATION.md; style
   authority `sections/adabasic.md`; the locked fixture; REVIEW-RUBRIC.md; Phase 8 authority
   LD-A3/LD-A4/FAM-1/FAM-2 entries (html stripped, extracted this session); accepted precedents
   CU-017/CU-047/CU-094/CU-105 `.abas` (read in full); W3-selection.md:95 row; units.jsonl and
   coverage.jsonl CU-048 rows (read-only).
9. `grep -rn NebulaTradeDatum src/ test/ examples/ -l` → only the artifact itself; `grep -rn
   VestingDatumV1 src/` → no resolver — schema-stub posture confirmed for fixture and artifact
   alike. PASS.

## 8. What I did NOT check

- No builds: `dune build`/`make` forbidden by the ask and not run; the parse binary was
  pre-existing (`_build/install/default/bin/adabasic` →
  `../../../default/src/adabasic/adabasic_main.exe`, symlink dated Sep 28 02:09). If that binary
  were stale relative to the base commit, the reproduced diagnostic could in principle differ from
  a fresh base-commit build — I did not test that; the diagnostic matches VERIFICATION.md,
  coverage.jsonl, and the fixture cross-check, and the style guide records the same behavior at
  the base pin.
- Corpus code never executed (read + hashed only), per law.
- The sibling artifacts of this unit (`.cabol`/`.pascard`/`.karda`/`.clog`) were not reviewed —
  one artifact per ask.
- The route's behavior past the first diagnostic is untested (parser halts at line 69); later
  forms stand on the §2 authority audit, not on route acceptance.
- The drift gate `scripts/test/family/check_locked_fc01_sources.py` was not re-run (the style
  guide records its 2026-09-22 pass; I re-verified the fixture sha256 directly instead — check 3).
- `oneshot.ak`, `fixture.ak`, and the Aiken test blocks were not translated and I reviewed them
  only enough to confirm they carry no on-chain policy the pinned source of record owes (test
  scaffolding / sibling mint validator outside the pinned path).
- The controller-owned datum-schema registry (whether `NebulaTradeDatumV1` will keep one flattened
  record or two variants) is unresolved at this base, as the lane disclosed (LIMITATIONS:51); I
  reviewed the artifact against the fixture's `USES`/`DIM` contract and the accepted schema-stub
  precedent, not against any future registry.
- Reviewer-model pinning is asserted by my dispatch identity (moonshot-kimi/k3); I cannot
  independently verify the host's routing from inside the review.

## 9. Findings summary

No blocking findings in any of the six classes. One non-blocking observation (§1): sibling lanes
(pascard LIMITATIONS:33, cardalog LIMITATIONS:86) recorded explicitly that the CC-0048 row note
bundles `oneshot.ak` and the validation lib while the artifact translates only the pinned
`nebula.ak`; the adabasic records state the subject precisely in the banner (artifact:14-16)
without a separate scope sentence. The ask and units.jsonl pin `validators/nebula.ak` as the
source of record, so no limitations entry is owed — noted for uniformity only, no correction
required.

Verdict: **ACCEPT** — record **accepted-pending-route** (a6_confirmed = true).
