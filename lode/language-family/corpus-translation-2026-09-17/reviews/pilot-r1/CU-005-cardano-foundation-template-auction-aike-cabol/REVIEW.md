# REVIEW — CU-005-cardano-foundation-template-auction-aike x cabol

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.cabol`
- Artifact sha256: `1c951fafc6339a0210a6eb24bc09ef2a13328d0b7baf01a8dc4e53cf3628bb94` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0005, category Auction, wave W2, license MIT (units.jsonl row read this session)
- Campaign: corpus-idiomatic pilot review round 1 (T-14), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (exists in repo history: `git cat-file -t` → `commit`, 2026-09-18 "review(stage0): accept finite R4 exit correction")

Zero blocking findings in all six rubric classes. Non-blocking observations O-1..O-5 are listed at the end; none requires an artifact change, and per rubric §2 ACCEPT stands ("the artifact stands as-is").

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date 2026-09-22; reviewer lane `reviewer cu-005 x cabol` (pilot review round 1, campaign plan T-14). Reviewer is not the author lane (`pilot-cc-0005-cabol`, artifact header line 11). The translator's self-report was not in the repo and was not requested or reconstructed; SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims and audited against reality, credited as nothing else (bias control, plan §9).

## Class 1 — Fidelity: PASS (blocking class, no finding)

Source read IN FULL this session: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/auction/onchain/aiken/validators/auction.ak` (407 lines), sha256 `eda26f23657386b94b302972cf9d0fb73dbe7644bfc4d1e59ac6f779e5bdc6da` — matches the corpus record and the artifact header (line 6) via my own `shasum -a 256`.

Full policy mapping (source line → artifact line or recorded gap; `LIMITATIONS.md` = the unit's `LIMITATIONS.md`, cabol section):

| Source (auction.ak) | Disposition | Evidence |
|---|---|---|
| `AuctionDatum` 6 fields in order (21-30) | Declared positionally, order preserved | artifact 102-109: SELLER, HIGHEST-BIDDER, HIGHEST-BID, EXPIRATION, ASSET-POLICY, ASSET-NAME under `TAG 0 OPTIONAL`; banner 23-31 documents indices 0-5 |
| `Action { BID, WITHDRAW, END }` (32-36) → Constr 0/1/2 | Correct positional tags | artifact banner 33-34; arms `WHEN CONSTR 0/1/2` at 119/129/133 |
| mint = START (43-83): one script output (53-54), inline datum (57), seller signed (74), `highest_bidder == ""` (75), `highest_bid >= 0` (76), `valid_before` (80), asset present (67-71, 81) | Not hostable; every guard enumerated as recorded gap | LIMITATIONS.md cabol entry 1 lists all six guards; header banner 51-56; purpose NOT swapped: header line 8 keeps `minting+spending` |
| spend: `expect Some(datum)` (98) | Expressed | artifact 117 `IF AUCTION-DATUM IS NOT OMITTED` / 148-149 `ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (LOCK:47-55 pattern) |
| spend: `find_input` (94-96) | Judged non-policy: structural totality lookup binding `input_value`/`script_address` used only by gap checks; the spent input's presence is a ScriptContext protocol guarantee. Its dependents are all recorded (below). | artifact declares SPENDING-REF unused (98-100), exactly as LOCK:35-37 |
| BID (114-173): continuing-output count==1 (121), inline datum (126-127), `new_bid > highest_bid` (161), new-bidder signature (162), seller/asset_policy/asset_name/expiration invariance (163-165, 169), asset in input value (131-135), asset in output value (137-141), conditional refund of previous bidder (145-157), lovelace non-decreasing (172) | All recorded as gaps except the expiration fence | LIMITATIONS.md cabol entry 2 enumerates each; banner 57-61 names the output scan and the continuing output's inline datum; in-art comment 120-126 restates them |
| BID: `valid_before(validity_range, expiration)` (160) | **Expressed** | artifact 127-128 `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS BEFORE EXPIRATION OF AUCTION-DATUM`; semantics match: TIME_VALIDATION_GUIDE.md:69-71 documents `IS BEFORE` as RANGE-END < operand ⇔ Aiken `valid_before` ⇔ `upper_bound < point` (source comment ak:77) |
| WITHDRAW: unconditional `fail` (176-179) | Expressed fail-closed | artifact 132 `REJECT BECAUSE "WITHDRAW IS NOT SUPPORTED"` |
| END (184-239): `valid_after` in both sub-branches (210, 231) | **Expressed** (shared fence) | artifact 142-143 `... IS AFTER EXPIRATION OF AUCTION-DATUM`; strict `IS AFTER` (RANGE-START > operand, TIME_VALIDATION_GUIDE.md:67-68) ⇔ Aiken `valid_after` ⇔ `lower_bound > point` (source comment ak:208-209) |
| END unsold branch (203-215): sentinel gate (203), item to seller (204-205), no continuing output (200), asset count 1 (201), seller signed (214) | Recorded gaps; sub-branch collapse documented | LIMITATIONS.md cabol entries 3-4 |
| END sold branch (216-238): item to winner (225-226), seller output exists (217-223), seller paid >= highest_bid (227-228), no continuing (200), asset count 1 (201) | Recorded gaps | LIMITATIONS.md cabol entry 3 ("lot to winner (or seller when unsold), seller payment >= highest_bid …"); entry 3's umbrella sentence "only the shared valid_after fence remains" leaves nothing unrecorded |
| `else(_) { fail }` (243-247) | Mapped to boundary decode | artifact banner 51-56; LIMITATIONS.md cabol entry 1; Phase 8 authority: "the exact-one purpose and entry failure rules" and "TAG 1 on SPENDING-INFO is the one purpose declaration" (extracted from PHASE8-DESIGN-ACTIONS.html this session) |
| Aiken test blocks (250-406) | Not translated — test layer, not on-chain policy | Consistent with campaign scope; sibling lanes record the same |

No silent simplification: every dropped check is traceable to a LIMITATIONS entry. No silent strengthening: notably the lane did **not** add an unconditional seller-signature check to END (which the source requires only when unsold, ak:214) — adding it would violate CBL-26's ban on strengthening signer checks; the omission is recorded instead (entry 3). The `WHEN OTHER` arm (artifact 144-145) is mandated by CBL-14 and matches source wire behavior (a Constr ≥3 redeemer fails Aiken's static `Action` decode ⇒ spend fails), so it is not an added policy.

Purpose handling (A9): dual-purpose source; header line 8 preserves `minting+spending`; the artifact hosts the spending boundary (`SPENDING-INFO USAGE DATA TAG 1`, artifact 97); the mint gap is recorded, and `MINTING-POLICY-OF` is deliberately absent because Phase 8/LD-C3 makes TAG 1 the one purpose declaration (LIMITATIONS.md cabol entry 9 records this reasoning). This is the acceptable dual-purpose pattern per the ask — and the recording is accurate.

Expressibility gaps are genuine under the locked surface: CBL-25 lists no list-length intrinsic, no output/value introspection beyond the shipped catalogue, and "arbitrary Data introspection … treat as a gap"; LD-C3/Phase 8 ban mixing positional and FIELD-INDEX fields, so the FC04-style `FIELD-INDEX OUTPUTS`/`INSPECT TALLYING` scans of the pre-lock register are not available inside the locked tagged LINKAGE. CBL-26's gap law prescribes exactly what the lane did.

## Class 2 — Surface legality: PASS (blocking class, no finding)

Every construct traced to sanction (authorities re-hashed this session: LOCK `e04afa5e…0e379e3c`, PHASE8-DESIGN-ACTIONS.html `454ed2ab…c6e60cc370f9bf4` truncated match `454ed2ab…f9bf4` per style-guide pin):

| Artifact form (line) | Sanction |
|---|---|
| Four divisions in order, `END CONTRACT CU-005-AUCTION.` (13, 68, 72, 111, 151) | CBL-01; LOCK:1-6, 56 |
| Fixed columns: division/paragraph names col 8, sentences col 12+, col-7 `*` comments, no tabs (mechanical awk check, zero violations) | CBL-02; LOCK throughout |
| A1 header banner + `CONTRACT-ID.`/`AUTHOR.`/`DATE-WRITTEN.` (1-16) | CBL-03; banner-before-IDENTIFICATION placement is the campaign header convention — identical layout in CU-041 (accepted through smoke round 2, its header line 12 carries the round-2 reviewer record) and across the pilot batch |
| No `SCRIPT-PURPOSE.` (purpose stated in banner line 8) | CBL-04 + Phase 8 verbatim: "SCRIPT-PURPOSE cannot accompany this linkage description"; "TAG 1 on SPENDING-INFO is the one purpose declaration" |
| `COMPILER-TARGET. CARDANO-UPLC-V3.` (70) | CBL-05; LOCK:5 |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + named verb-noun paragraph `VALIDATE-AUCTION.` (111-112) | CBL-06/CBL-20; LOCK:45-46 |
| Locked tagged LINKAGE skeleton: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`, `02 TX-INFO USAGE DATA TAG 0.`, all sixteen TxInfo positions in order (7 FILLER + TIME-RANGE `USAGE POSIX-TIME-RANGE` + SIGNATORY `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` + 7 FILLER), `02 REDEEMER USAGE DATA.`, `02 SPENDING-INFO USAGE DATA TAG 1.`, `03 SPENDING-REF USAGE DATA TAG 0.` with `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.`, `03 AUCTION-DATUM USAGE DATA TAG 0 OPTIONAL.` (75-109) | CBL-09; byte-for-byte pattern match against LOCK:10-43 (no renumbering, no dropped positions); Phase 8 LD-C3 expanded extract confirms usages BYTE-STRING/INTEGER/PAYMENT-KEY-HASH/POSIX-TIME/POSIX-TIME-RANGE/OCCURS DYNAMIC and "ordinary 02–04 levels" |
| Opaque leaf `04 HIGHEST-BIDDER USAGE DATA.` / `04 ASSET-NAME USAGE DATA.` (104-105, 109) | LOCK:31 named-leaf pattern (`02 REDEEMER USAGE DATA.`) and LOCK's `03 FILLER USAGE DATA.` leaves; Phase 8: unused positions "remain opaque Data, matching CABOL FILLER USAGE DATA". Faithful choice: any fixed-width PIC would reject source-valid datums (the `""` sentinel, ak:75/146/203; token names of arbitrary width ≤32) — flagged honestly in LIMITATIONS entry 5 + uncertainty 4 |
| `USAGE INTEGER` (106) and `USAGE POSIX-TIME` (107) at 04 level | LOCK:37 (`04 TX-INDEX USAGE INTEGER.`), LOCK:43 (`04 DEADLINE USAGE POSIX-TIME.`) — exact level-and-form precedent |
| `IF AUCTION-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE … END-IF.` (117-150) | LOCK:47-55; Phase 8: "IS OMITTED is true only for a valid Nothing"; "Payload fields are available only on paths dominated by IS NOT OMITTED" (satisfied: datum fields are read only inside the dominant branch) |
| `EVALUATE MATCHING REDEEMER / WHEN CONSTR n (…) / WHEN OTHER / END-EVALUATE` (118-146) | CBL-15; FC05:68-88 (binds, WHEN OTHER, END-EVALUATE), FC06:45-61; redeemer-position dispatch + nullary `WHEN CONSTR n ()` attested by shipped repo fixtures: `test/contracts/blaster_redeemer_field_tag_accepts_theorem_test.cabol:29` (`WHEN CONSTR 2 ()`, `EVALUATE MATCHING TAG-REDEEMER`) — I parsed it this session: **exit 0** — and it ships `.uplc`/`.uplc.map` goldens; also `blaster_redeemer_tag_accepts_theorem_test.cabol:24` (`WHEN CONSTR 1 (_)`) and `blaster_current_datum_fields_accepts_theorem_test.cabol:40` (`WHEN CONSTR 2 ()`) |
| `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER/IS BEFORE EXPIRATION OF AUCTION-DATUM` (127-128, 142-143) | Qualified locked shape: LOCK:50-51 (`… IS AT OR AFTER DEADLINE OF VESTING-DATUM`). Relational: GRAMMAR §5 line 150 `VALIDATE TIME-RANGE IS ( AFTER | BEFORE ) <identifier>` (style guide declares GRAMMAR a floor); implemented at `src/parser/parser.mly:1870-1872` (`ValidateTimeAfter`/`ValidateTimeBefore`); `IS AFTER` canonical at FC01:41/FC06:56; bare `IS BEFORE` in shipped contracts `test/contracts/order_listing.cabol:79`, `proposal_validator_weighted.cabol:123`, `blaster_theorem_test.cabol:41`. Combination of the LOCK-attested qualified shape with the grammar-floor relational — sanctioned; the lane flagged it honestly (LIMITATIONS entry 7 + uncertainty 1) |
| `REJECT BECAUSE "<literal>"` with three distinct reasons (132, 145, 149); `ACCEPT` inside the dominant branch (147) | CBL-07; LOCK:52-54; FC04's distinct-literal pattern |
| Single self-contained file; no COPY/import/pseudo-import, no embedded UPLC, no host-language code | CBL-24/A7 — verified by full read |
| No cross-language leakage: all references `OF`-qualified CABOL identifiers; Aiken terms appear only inside col-7 documentation comments (as LOCK:9/33/39 do) | CBL-12 |
| `END-EVALUATE` unperiod'd inside the single IF sentence, period on `END-IF.` (146-150) | LOCK:47-55 sentence style (statements unpunctuated; the closing `END-IF.` carries the period); FC05/FC06 use `END-EVALUATE.` in free-standing sentences — the artifact correctly follows the LOCK style inside the LOCK skeleton |

No invented syntax found. No unsanctioned construct → the route rejection does not stem from any illegality (A6 prerequisite).

## Class 3 — Idiomaticity: PASS (quality class, no finding)

Reads as LOCK extended with an FC05-style dispatch: locked skeleton verbatim, FC05:6-32-style banner documenting datum/redeemer/state machine (artifact 17-66), FC04-style annotated policy steps (114-116, 120-126, 130-131, 134-141), verb-noun paragraph name, distinct rejection literals, contract id derived from unit id per CBL-20 (`CU-005-AUCTION`). No rewrite suggestions; nothing non-idiomatic-but-legal to correct.

## Class 4 — Honesty: PASS (blocking class, no finding — two trivia slips noted as O-2/O-3)

Every testable claim audited against reality, none credited as proof:

- SOURCE.md cabol section: purpose dual minting+spending ✓ (ak:43 mint, ak:85 spend, ak:245 else); "artifact hosts the spending boundary (SPENDING-INFO TAG 1)" ✓ (artifact 97); provenance fields ✓ (all independently verified, see class 5). Row-level claims (category Auction, wave W2, MIT, sidan-lab/vodka "declared dep, not vendored") ✓ against `corpus-idiomatic/cardano-2026-08-29/units.jsonl` CC-0005 row (read this session).
- LIMITATIONS.md cabol entries 1-11: each cross-checked against auction.ak and the authorities above; all accurate, none overstates what was expressed; the "only X remains" formulations match the artifact body exactly. Vodka/mocktail claim ✓: `aiken.toml` declares `sidan-lab/vodka 0.1.23` (and `aiken-lang/stdlib v3.1.0`); `mocktail/*` is imported at ak:11-13 but not declared in the 23-line aiken.toml; `find` over the pinned corpus tree shows neither vendored.
- LIMITATIONS.md cabol final entry ("A5/A6 parse evidence not produced … controller verifies") is consistent with VERIFICATION.md carrying controller-produced evidence — no fake lane-run data.
- VERIFICATION.md cabol block matches my reproduction exactly (see class 6).
- No overstated fidelity claim found anywhere in the unit companions.

## Class 5 — License/provenance: PASS (blocking class, no finding; O-1 recorded for the controller)

A1 header block (artifact lines 1-12) carries every required field, each verified this session:

- unit-id `CU-005-cardano-foundation-template-auction-aike` ✓; corpus-row `CC-0005` ✓ (units.jsonl row)
- source-repo `cardano-foundation/cardano-templates` ✓; source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓ (directory pin in the corpus tree); source-path `auction/onchain/aiken/validators/auction.ak` ✓
- source-sha256 `eda26f23…bdc6da` ✓ — my own `shasum -a 256` of the local corpus file matches
- license `MIT` ✓ — units.jsonl row says MIT and the pinned repo's root LICENSE (read this session) is "MIT License / Copyright (c) 2025 Cardano Foundation". Not GPL/AGPL → A8 satisfied. See O-1 for a corpus-metadata inconsistency.
- base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` ✓ (`git cat-file -t` → commit)
- date `2026-09-22` ✓; lane `pilot-cc-0005-cabol` ✓; reviewer `queued` ✓ — correct for a first-round artifact per the ask (queued-plus-reviewer-id is only for artifacts already through an earlier round; cf. CU-041 header line 12 which carries its round-2 record)

SOURCE.md carries the same fields consistently (row id, repo, pin, path, source sha256, license, base commit, date) plus per-language artifact paths and provenance lines.

## Class 6 — Parse evidence: PASS (blocking class, no finding)

VERIFICATION.md cabol block records: command `dune exec cabol -- parse <artifact>` (executed via `_build/install/default/bin/cabol`), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic `…CU-005-….cabol:75:36: examples/corpus-idiomatic/cardano-2026-08-29/C` (width-truncated rendering, see O-4).

My reproduction this session (the exact command the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`, no build):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.cabol
examples/…/CU-005-cardano-foundation-template-auction-aike.cabol:75:36: examples/…/CU-005-cardano-foundation-template-auction-aike.cabol:75:36: Syntax error

  75 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?

EXIT=1
```

Exit 1 at 75:36 — the artifact's first locked tagged-LINKAGE line — which is the identical rejection class as the LOCK fixture's own baseline failure (`10:36 Error: Unknown keyword '0'` on the same `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` shape; HARNESS.md "Baseline route evidence", and the style guide's own A6 check). The recorded file:line:col and exit code are exact; the diagnostic text in VERIFICATION.md is a truncation of the real first line, not a fabrication. Lines 1-74 (leading banner, IDENTIFICATION/ENVIRONMENT/DATA headers, comments) were consumed without diagnostic before the locked-form failure.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned (class-2 table: LOCK verbatim skeleton; grammar-floor + parser-implemented + shipped-contract-attested time-range relationals; shipped-fixture-attested nullary `WHEN CONSTR n ()`, mechanically re-verified exit 0 this session); the rejection stems solely from the pre-lock route not yet implementing the locked TAG/OPTIONAL boundary — the same reason LOCK itself is rejected. (b) The parse failure is reproduced (above) and logged in VERIFICATION.md. Per rubric §5 and HARNESS.md, the artifact qualifies for `accepted-pending-route`; it must not be weakened to satisfy the pre-lock route.

## Non-blocking observations (for the controller; no artifact change requested)

- **O-1 (catalogue-level):** the pinned template's `auction/onchain/aiken/aiken.toml` declares `license = "Apache-2.0"` (and a project name "cardano-template-and-ecosystem-monitoring/aiken") while the pinned repo's root `LICENSE` is MIT and units.jsonl/CC-0005 records MIT. The artifact's `license: MIT` matches the row of record and the repo LICENSE; both candidate licenses are permissive (no A8 exposure). The inconsistency lives in the corpus metadata, not the artifact; recommend a catalogue-row note if the corpus is ever redistributed.
- **O-2 (trivia):** LIMITATIONS.md cabol uncertainty 4 cites "LOCK:23 REDEEMER pattern"; the bare `02 REDEEMER USAGE DATA.` line is LOCK:31 (LOCK:23 is the `*> redeemers` FILLER). The pattern claim itself is correct.
- **O-3 (trivia):** LIMITATIONS.md cabol entry 8/uncertainty 2 cite `blaster_redeemer_tag_accepts_theorem_test.cabol:24` alongside the nullary form; that line is `WHEN CONSTR 1 (_)` (wildcard bind). The exact nullary `WHEN CONSTR 2 ()` is at `blaster_redeemer_field_tag_accepts_theorem_test.cabol:29` (also cited, correct) and `blaster_current_datum_fields_accepts_theorem_test.cabol:40`. The claim "sanctioned by repo test fixtures only, not the canonical FC set or LOCK" is accurate.
- **O-4:** VERIFICATION.md diagnostic strings for all five languages appear width-truncated mid-message (cabol's ends "…cardano-2026-08-29/C"). Positions, commands, exits and mechanical states are exact and reproducible; only the message tail is cut. Cosmetic logging note for the gate script.
- **O-5:** the artifact's END branch keeps `IS AFTER` (strict, matching Aiken `valid_after` per ak:208-209) rather than LOCK's `IS AT OR AFTER`; and BID uses strict `IS BEFORE` (matching `valid_before`, ak:77). Both are the semantically faithful relational choices; recorded here so the post-lock route implementation checks the strict spellings exist with the documented bound semantics (TIME_VALIDATION_GUIDE.md:67-71).

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the artifact → `1c951faf…28bb94` = ask pin ✓; on the corpus `auction.ak` → `eda26f23…bdc6da` = corpus record/header ✓.
2. Read IN FULL: artifact (151 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, auction.ak (407 lines), REVIEW-RUBRIC.md, sections/cabol.md, LOCK (56 lines), FC00-FC07 `cabol/ref.cabol` (all eight), HARNESS.md, TIME_VALIDATION_GUIDE.md:55-90, grammar §5:140-160.
3. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git log -1` on it ✓.
4. **Parse gate (the ask's named command):** `_build/install/default/bin/cabol parse examples/corpus-idiomatic/…/CU-005-….cabol` → exit 1, `75:36 … Syntax error`, `Error: Unknown keyword '0'` (full output in class 6). No `dune build`/`make` was run; the installed binary was present and current enough to reproduce the recorded diagnostic.
5. `_build/install/default/bin/cabol parse test/contracts/blaster_redeemer_field_tag_accepts_theorem_test.cabol` → exit 0 (route attestation of `EVALUATE MATCHING <redeemer>` + nullary `WHEN CONSTR 2 ()`); `.uplc`/`.uplc.map` goldens exist for it and for `blaster_redeemer_tag_accepts_theorem_test.cabol` (`ls -la`).
6. Grep/fixture verification: `WHEN CONSTR` forms across `test/contracts/`; `IS BEFORE` usage in shipped contracts; `parser.mly` rules for `VALIDATE TIME-RANGE IS AFTER|BEFORE` (lines 1870-1872); grammar line 150.
7. Phase 8 authority: extracted LD-C3 passages verbatim (TAG 1 one-purpose rule; SCRIPT-PURPOSE ban; OPTIONAL/IS OMITTED semantics; opaque-Data/FILLER equivalence; usage registry; "exact-one purpose and entry failure rules"); file sha `454ed2ab…f9bf4` = style-guide pin ✓; LOCK sha `e04afa5e…e3c` = style-guide pin ✓.
8. Mechanical column/tab audit of the artifact (awk: no tabs; every line's first non-space at col 7, 8, or ≥11) ✓ CBL-02.
9. License/provenance: read pinned-repo root `LICENSE` (MIT, Cardano Foundation 2025), `aiken.toml` (23 lines; Apache-2.0 field; deps stdlib + sidan-lab/vodka), `find` for vodka/mocktail vendored copies (none), units.jsonl CC-0005 row, corpus `repositories.jsonl` GH-0018 row (license_policy only), `LICENSES-AND-REDISTRIBUTION.md:19`.
10. Convention check: CU-041 cabol header (banner-before-IDENTIFICATION layout; reviewer-field convention across rounds).

## What I did NOT check

- No compile/UPLC generation, no `dune build`, no `make`, no tests — forbidden by the ask; the installed `cabol` binary's provenance/freshness was not verified beyond reproducing the recorded diagnostic exactly (a stale binary would have been recorded as a finding; reproduction at the same line:col argues against staleness for this gate).
- The post-lock compiler's actual runtime semantics of `IS BEFORE`/`IS AFTER` on the qualified locked shape (no implementation exists at base — that is the pending-route content); I verified sanction and documented semantics only.
- The four sibling-language artifacts in the unit directory (.abas/.clog/.karda/.pascard) — out of scope for this review; their LIMITATIONS/VERIFICATION sections were read only where they contextualize the cabol claims.
- Upstream GitHub state of cardano-foundation/cardano-templates beyond the pinned corpus copy (no network); license verified against the pinned tree only.
- The controller's ledgers (coverage.jsonl, review-log.jsonl, STATUS.md, campaign.lock.json, catalogue-map.jsonl) — untouched per law; units.jsonl read-only for row audit.
- The translator's self-report — not in the repo, not requested, not reconstructed (bias control).
