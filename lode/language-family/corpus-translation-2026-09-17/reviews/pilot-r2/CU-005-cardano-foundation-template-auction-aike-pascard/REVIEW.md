# RE-REVIEW (round 2, final) — CU-005-cardano-foundation-template-auction-aike × pascard

**VERDICT: ACCEPT** (round 2 of ≤2, campaign plan L-5; all round-1 corrections
applied exactly; all six rubric classes pass)
**a6_confirmed: false** — not applicable: the gate exits clean (0); A6 credits
reproduced rejections of sanctioned locked-surface forms, and there is no
rejection. Coverage is plain **accepted** (verdict law: clean parse ⇒
'accepted', not 'accepted-pending-route').
**parse_clean_confirmed: true** — reproduced: EXIT=0, first diagnostic line
`name: CardanoFoundationTemplateAuction`.

## 0. Reviewer identity (independent — not the author or revise lane)

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning xhigh. Campaign identity date: 2026-09-23. Pilot RE-REVIEW
  round 2 (plan L-5: revise round 1 of ≤2 consumed; this is the final round
  for this artifact).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified
  present (`git log -1 2c2700dcc…` → Fri Sep 18 20:58:26 2026 +0900
  "review(stage0): accept finite R4 exit correction"). Review ran at HEAD
  `1554b0791` (worktree clean apart from a migration-ledger.json edit and
  untracked `.zcode/`, neither touched by this review).
- Parse-gate binary ↔ baseline pin: `git diff 2c2700dcc…HEAD -- src/pascard`
  is **empty**; `src/pascard` last changed in `2a52e488c` (2026-09-13 23:49),
  binary `_build/default/src/pascard/pascard_main.exe` built Sep 14 08:44 —
  the gate binary matches the pinned source (inferred from mtimes + empty
  diff, not a rebuild; `dune build`/`make` forbidden by the ask).
- Bias control honored: translator self-report not in repo, not requested,
  not reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited as
  claims, none credited as proof. Round-1 dossier read in full (required by
  the ask: it carries the corrections under verification). Sibling-language
  reviews not read.
- Artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.pascard`
  sha256 `2a84d258eda3b7a7762a7c981bc6b76fa513b0f5f9a726cdd4818be9f135caa2`
  — **verified** (`shasum -a 256`; matches the ask and LIMITATIONS.md:91).
- Round-1 bytes (for the inter-round diff): extracted
  `git show 50f071f9d:…pascard` → sha256
  `05392df95f0a6235e0dffc5fe5e82214b00d366fddbb376c05dda519854ccd00` —
  matches the round-1 dossier's SHA256SUMS pin exactly, so the diff below is
  the true round1→revised delta.
- Corpus source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/auction/onchain/aiken/validators/auction.ak`
  sha256 `eda26f23657386b94b302972cf9d0fb73dbe7644bfc4d1e59ac6f779e5bdc6da`
  — **verified** (matches artifact header :7, SOURCE.md, units.jsonl
  `source_sha256`). Read in full (406 lines) in this session. Corpus code
  never executed.

## 1. Round-1 blocking findings — correction verification

### F-1 (`End` reserved-word collision) — CORRECTED EXACTLY AS PRESCRIBED

Round-1 §7.1 prescribed: rename the `End` action tag and case label to a
non-reserved PascalCase identifier at constructor position 3 (e.g. `Settle`);
update the header ABI sentence to name the renamed tag with its source
constructor; add the rename + reason to LIMITATIONS.md pascard mirroring the
adabasic entry.

- Enum: artifact :45 `type AuctionAction = (Bid, Withdraw, Settle);`
  (was `(Bid, Withdraw, End);`) — position 3 preserved. ✓
- Case label: artifact :54 `Settle: begin` (was `End: begin`). ✓
- Header ABI sentence: artifact :19 `(Bid, Withdraw, Settle in source
  constructor order BID/WITHDRAW/END)` — the prescribed phrasing verbatim. ✓
- LIMITATIONS.md pascard :82: new entry recording the rename, the reason
  (`end` is a case-insensitive structural keyword; label `End` cannot lex on
  either route), the lexer evidence, and the positionality rationale (enum
  order carries the wire position; Constr 0/1/2 unchanged). Mirrors the
  adabasic entry's phrasing (LIMITATIONS :14) as prescribed. ✓
- Lexer evidence re-verified independently: `src/pascard/lexer.mll:78`
  `("end", END_KW);` and `:109-112` `ident_or_kw` lowercases before keyword
  lookup — the LIMITATIONS claim is accurate. ✓
- No occurrence of `End` remains as an identifier; the only surviving "End"
  in the file is prose in the header comment (:20, referring to the source's
  END branch, with the Settle↔END mapping established one sentence earlier) —
  comments are stripped by the lexer; no legality or honesty impact. ✓

### F-2 (unsanctioned header assembly) — CORRECTED VIA PRESCRIBED OPTION (a)

Round-1 §7.2 offered two verified shapes and forbade re-mixing. The revise
applied option (a), the FC05/FC06 shape, exactly:

- `plutus v3` and `purpose spending` lines deleted (diff hunk @@ -34,8);
  artifact now reads `program CardanoFoundationTemplateAuction;` (:37) /
  `params Context` (:38) / multi-line record (:39-44) / enum (:45) /
  `begin … end.` (:46-61). ✓
- Purpose remains stated in the provenance header (:9 `purpose: spending`)
  per PAS-02/A9, as option (a) required. ✓
- Shape matches the canonical case-dispatch exemplars read in this session:
  FC05 `vault.pascard` (`program;`/`params Context`/record/enum/`begin case
  … end.`) and FC06 `port.pascard` — clause-for-clause identical skeleton,
  neither of which declares `plutus v3` or `purpose`. No clause re-mixing;
  option (b) elements absent. ✓
- LIMITATIONS.md :91 honestly records the repair ("Clause order at authoring
  was program/plutus v3/purpose/params/type; review round 1 (F-2) found no
  route accepts that assembly and repaired it to the FC05/FC06 shape"). ✓

### Scope discipline (round-1 §7.3: "No other code change is required")

Full inter-round diff (`/tmp/cu005-r1.pascard` vs revised) contains ONLY:
the header-comment ABI sentence update (with cosmetic rewrap), the two
deleted header-assembly lines, and the two `End`→`Settle` renames. No other
code changed. The revise lane stayed inside its mandate. ✓

### A-1 (advisory, mechanical-state label) — RESOLVED BY THE CONTROLLER

VERIFICATION.md regenerated 2026-09-23: pascard entry now `exit: 0`,
`mechanical state: parsed-clean`, diagnostic `name:
CardanoFoundationTemplateAuction | params: [Context] | body: [case]` —
reproduced byte-for-byte by my own gate run (§3 check 2). The file header
(:5-7) now states the parse-state law correctly (accepted-pending-route only
by senior review; A3 sanction is the reviewer's call for clean parses). The
round-1 over-attributing label `parse-rejected-route-prelock` is gone from
the pascard entry. ✓

## 2. Class scores on the revised artifact (rubric §1)

| Class | Score | Summary |
|---|---|---|
| 1 Fidelity (blocking) | **PASS** | Re-verified against a full independent read of auction.ak; every dropped/altered guard traceable, line-cited, and accurate; purpose not swapped; strictness preserved exactly. |
| 2 Surface legality (blocking) | **PASS** | F-1/F-2 constructs gone; every remaining form is route-register sanctioned (per-form audit §4); A7 clean; A3 confirmed **by sanction**, not by route behavior. |
| 3 Idiomaticity (quality) | **PASS (note)** | Reads as FC05/FC06 clause-for-clause; zero-guard branches remain a recorded, forced register-first (round-1 A-2 stands; now gate-confirmed legal). |
| 4 Honesty (blocking) | **PASS** | Every testable claim re-verified true, including both sha256s recorded at LIMITATIONS :91 and all auction.ak citations; uncertainties honestly flagged; no fabricated data. |
| 5 License/provenance (blocking) | **PASS** | All A1 fields present and correct; MIT verified at the pin and in two ledgers; `reviewer: queued` is controller-set at verdict integration (advisory §5.1). |
| 6 Parse evidence (blocking) | **PASS** | A5 satisfied at the baseline pin; clean reproduction matches the recorded entry exactly; A6 not applicable (no rejection); coverage 'accepted'. |

### Class 1 detail (my own source read; citations verified line-by-line)

- Source structure: mint START (:43-83); spend BID (:114-174), WITHDRAW
  unconditional `fail` (:179), END (:184-239); `else(_) { fail }`
  (:245-247); three tests (:253-406). Action constructors BID/WITHDRAW/END
  in that order (:32-36) — artifact enum `(Bid, Withdraw, Settle)` preserves
  positions 0/1/2. ✓
- Purpose: artifact keeps spending (header :9), records the minting START arm
  as a gap (header :16-18; LIMITATIONS :76 citing :43-83; SOURCE.md pascard
  §:42 "recorded as a capability gap, not swapped silently") — A9 honored. ✓
- BID dropped guards, each recorded (LIMITATIONS :77-80) and each genuinely
  outside the sanctioned surface (PAS-15(5)/(6)/(8)/(10)/(12)): continuing
  output count/datum (:115-129), asset presence in/out (:131-141,166-167),
  conditional refund with ""-sentinel test (:145-157 — exact cite),
  valid_before upper bound (:160; semantic-defining comment :77, mint use
  :80 — LIMITATIONS cites :77,80, the definition site; acceptable),
  new_bid > highest_bid (:161), new-bidder signature (:162), datum
  invariants (:163-165,169), lovelace non-decreasing (:172 — exact cite).
  No silent simplification. ✓
- WITHDRAW: source `fail` (:179) inverted to `accept` — recorded twice
  (header :26-30; LIMITATIONS :81) with the ABI rationale (dropping the
  constructor would shift wire positions and cross-bind Bid to the End
  policy; consistent with Phase 8 "Grammar-defined positional field order
  remains meaningful", verified verbatim at
  PHASE8-DESIGN-ACTIONS.html:74). Fail-open, explicitly flagged as such. ✓
- Settle/END: `StartsAfter(Datum.expiration)` preserves the source's strict
  `valid_after` exactly (comment :208-210 "lower_bound > point"; both arms
  :210, :231; PAS-10 strictness law; FC06:23 idiom). Seller-sign flattening:
  source requires it only on the no-bid arm (:214; absent from the with-bid
  arm :216-238) — artifact requires it always: fail-closed tightening,
  recorded (header :22-26; LIMITATIONS :83, exact cite). Seller-payment
  flattening: source requires `>= highest_bid` only on the with-bid arm
  (:227-228) — artifact requires it always: fail-closed tightening, recorded
  (LIMITATIONS :84, exact cite); `ValuePaidToAtLeast` keeps `>=` semantics,
  not tightened to equality (PAS-12). Traversal checks recorded unexpressible
  (LIMITATIONS :85; cites :200-201 no-continuing/asset-count, :204-205
  item-to-seller, :225-226 item-to-winner — all exact). ✓
- Datum: four expressible fields kept in source order (:22-27); ByteArray
  asset_policy/asset_name (:28-29) and the ""-sentinel convention (:24-25)
  omitted with record (LIMITATIONS :86, PAS-15(10)). ✓
- Tests (:253-406) not carried — recorded (LIMITATIONS :87). Helper imports
  (:9-13 cocktail/vodka, mocktail) — semantics read from the source's own
  comments (:77, :208 — both accurate); recorded (LIMITATIONS :88), matching
  the units.jsonl row note ("Uses sidan-lab/vodka helpers (declared dep, not
  vendored)"). Else-fail implicit — recorded (LIMITATIONS :89, cite
  :245-247 exact). ✓
- Header claims audited against the body and source: "fails closed" refers to
  the sign/payment flattening (true — unconditional requires only narrow
  Settle); the fail-open Bid/Withdraw branches are separately and explicitly
  disclosed ("those two branches currently accept", :29-30); "every source
  condition on them lives in the continuing output's datum, the validity
  upper bound, the transaction values, or an unconditional-failure
  statement" — checked exhaustively against :115-179, true. ✓

### Class 2 detail (A3 by sanction — per-form register audit)

Every construct in the revised artifact, judged against the two registers
(style guide "Evidence registers"), independent of the clean parse:

1. `(** … *)` provenance header — PAS-02; FC05:1-3 / FC06:1-4 witnesses.
2. `program CardanoFoundationTemplateAuction;` — PAS-01/PAS-14 (PascalCase
   from unit slug); FC00:1 / FC05:5 / FC06:6.
3. bare `params Context` — FC00:2 / FC01-claim:2 / FC05:6 / FC06:7.
4. multi-line `type AuctionDatum record … end;`, lowercase fields, only
   `PaymentKeyHash`/`Integer` types — PAS-04/PAS-15(10); FC01-claim:3-6 /
   FC05:7-12 / FC06:8-13.
5. `type AuctionAction = (Bid, Withdraw, Settle);` — PAS-04 enum; FC05:13 /
   FC06:14; all tags non-reserved identifiers (F-1 defect gone).
6. `case Context.Redeemer of` + bare constructor labels + per-branch
   `begin … end` — PAS-06; FC05:15-26 / FC06:15-26.
7. Case punctuation exactly per PAS-06: non-final branches `end;` (:50, :53),
   final branch bare `end` (:59), case bare `end` (:60), program `end.`
   (:61); exhaustive over the declared enum; no default/otherwise branch.
8. `require Context.Validity.StartsAfter(Datum.expiration);` — PAS-10 strict
   form; FC06:23 verbatim shape.
9. `require Context.Tx.SignedBy(Datum.seller);` — PAS-08 route form;
   FC01-claim:8 / FC05:17 / FC06:24.
10. `require Context.Tx.ValuePaidToAtLeast(Datum.seller, Datum.highest_bid);`
    — PAS-12; FC05:19 verbatim shape.
11. implicit `Datum.<field>` reads — PAS-05 route register; FC01-claim:8-9 /
    FC05:17-19.
12. final bare `accept`, no semicolon — PAS-07; FC00:4 / FC05:20 / FC06:25.
13. zero-guard branch bodies `Bid: begin accept end;` (:48-50),
    `Withdraw: begin accept end;` (:51-53) — legal composition of attested
    parts (bare `accept` as whole body: FC00:3-5; branch blocks: FC05/FC06);
    PAS-06 forbids non-exhaustive cases and no reject/fail statement exists
    (PAS-07, PAS-15(4)), so this is the only exhaustive option within the
    surface; recorded at LIMITATIONS :77/:81/:91. Register-first, not
    register-violating (round-1 A-2 reasoning re-adopted after independent
    check; gate now confirms: EXIT=0, `body: [case]`).
14. A7 clean: no foreign forms, no `uses`, no `reject(…)`, no if/then/else,
    no loops, no arithmetic operators, no embedded UPLC, no invented
    helpers — verified over the full 61-line file.
15. Register consistency: route register throughout (unparenthesized
    `require`, implicit datum) — no locked-register mixing (PAS-07 "pick the
    file's register and stay consistent").

No unsanctioned construct remains ⇒ the clean exit 0 is acceptable under the
ask's A3-by-sanction law, and the style guide's parse-gate note ("Route-
register artifacts … are expected to parse") is satisfied.

### Class 3 detail

Clause-for-clause FC05/FC06 idiom (compare §1 F-2 above): one program per
file, lowercase keywords, lowercase record fields, PascalCase types/labels,
one condition per `require` line, final bare `accept`, role-coherent header
prose in the FC06 documentation style (contract → strategy → ABI → gap
disclosure). No class-3 rewrite demands. Note only: zero-guard branches are
unprecedented in the register but forced and recorded (§2 class 2 item 13);
the header comment carries one awkward mid-sentence line break (:23-24 "The
source applies the / signature only") introduced by the rewrap — cosmetic,
comment-only, stripped by the lexer.

### Class 4 detail

Every testable claim re-verified this session: artifact sha256 (`2a84d258…`
matches ask + LIMITATIONS :91), pre-revision sha256 (`05392df9…` matches
LIMITATIONS :91 and the round-1 pin), corpus sha256 (`eda26f23…`), units.jsonl
CC-0005 row (unit_id, license MIT, repo/commit/path, source_sha256,
"on-chain spending+minting", vodka note — all as cited), LIMITATIONS :91
repair narrative (matches the actual diff), lexer claim (matches
`src/pascard/lexer.mll:78,109-112`), Phase 8 citation (verbatim at
PHASE8-DESIGN-ACTIONS.html:74), VERIFICATION.md pascard entry (reproduced
byte-for-byte). Remaining flagged uncertainties at LIMITATIONS :91 are
honest: guard-free bodies "no route-register precedent … legality must be
confirmed at the gate" (true; gate has now confirmed), Constr positionality
"asserted … not verified" (honest flag, kept), header-purpose choice cites
units.jsonl accurately and the catalogue row independently corroborates
"Script purpose: Spending". No overstatement, no fabricated data.

### Class 5 detail

Header (:1-13) carries all A1 fields: unit-id ✓; corpus-row CC-0005 ✓
(units.jsonl); source-repo ✓; source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`
(full 40-hex, matches units.jsonl `source.commit` and SOURCE.md) ✓;
source-path ✓ (matches units.jsonl); source-sha256 ✓ (independently
recomputed); license MIT ✓ (pinned-repo LICENSE: "MIT License / Copyright
(c) 2025 Cardano Foundation"; units.jsonl `license: MIT`; catalogue row);
purpose spending ✓ (catalogue "Script purpose: Spending"; dual-purpose
source honestly described); base-commit `2c2700dcc…` ✓ (verified present);
date 2026-09-22 ✓ (translation date; the 2026-09-23 revision is dated in
VERIFICATION.md :3 and recorded in LIMITATIONS :91); lane
pilot-cc-0005-pascard ✓; reviewer: queued (see advisory §5.1). A8 clean:
MIT, no GPL/AGPL. SOURCE.md mirrors all fields accurately (unchanged since
round 1 — sha `b6af2ace…` matches the round-1 pin; it was already correct).

### Class 6 detail

A5: parse run recorded at the baseline pin (VERIFICATION.md :4 pin; binary
correspondence §0) with command, exit code, state, and diagnostic; my own
reproduction (§3 checks 2-3) matches exactly, including the first diagnostic
line named by the ask. No unlogged failure exists — the gate passes. A6:
not applicable to a clean parse (rubric §5 governs rejections); per the
ask's verdict law, coverage is recorded as plain **accepted**.

## 3. Checks run (all executed in this review session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact + corpus source → `2a84d258…` / `eda26f23…`,
   both match the ask/header/units.jsonl. `shasum -a 256` on SOURCE.md /
   LIMITATIONS.md / VERIFICATION.md / locked fixture → SOURCE.md `b6af2ace…`
   and fixture `3a8ae2ce…` match the round-1 pins; LIMITATIONS `b9ecb551…`,
   VERIFICATION `ba3c066e…` (both legitimately changed by the revise).
2. **Named gate, reproduced:** `_build/install/default/bin/pascard parse
   examples/corpus-idiomatic/…/CU-005-….pascard` → **EXIT=0**, output
   `name: CardanoFoundationTemplateAuction / params: [Context] / body:
   [case]` — matches VERIFICATION.md and the ask's recorded first diagnostic
   line exactly. **parse_clean_confirmed: true.**
3. Gate-discrimination sanity on the same binary: locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard` → EXIT=1 at `2:5
   [PASC-E2001]` (HARNESS baseline reproduced); FC00/FC05/FC06 pascard
   exemplars → EXIT=0 each. The binary discriminates; the artifact's clean
   parse is meaningful, not a vacuous gate.
4. Inter-round diff: `git show 50f071f9d:…pascard` (sha verified
   `05392df9…` = round-1 pin) `diff -u` against the revised file → only the
   prescribed changes (§1); revise-commit footprint `git show --stat
   2a316f449 -- …CU-005…/` → .clog (other lane), .pascard (15 lines),
   LIMITATIONS.md, VERIFICATION.md only; `git log -- …pascard` → last touch
   `2a316f449`, worktree clean for the artifact.
5. Baseline-pin correspondence: `git log -1 2c2700dcc…` (present); `git diff
   --stat 2c2700dcc…HEAD -- src/pascard` → empty; `git log -1 -- src/pascard`
   → `2a52e488c` 2026-09-13 23:49; binary mtime Sep 14 08:44.
6. Full read of auction.ak (406 lines, corpus root, read-only; never
   executed) — every line citation in header/LIMITATIONS re-verified
   (class 1 detail §2).
7. Style-register reads (full): style guide `sections/pascard.md`, rubric,
   locked fixture sha check, FC00/FC01-claim/FC05/FC06 pascard exemplars,
   round-1 dossier, SOURCE.md / LIMITATIONS.md / VERIFICATION.md.
8. Lexer + Phase 8 evidence: `grep -n '"end"' src/pascard/lexer.mll` →
   `:78 ("end", END_KW);`; `ident_or_kw` :109-112 lowercases; `grep -n
   'positional field order' PHASE8-DESIGN-ACTIONS.html` → :74 verbatim.
9. Provenance ledgers: `units.jsonl` CC-0005 row (full JSON read); pinned
   `LICENSE` head ("MIT License / Copyright (c) 2025 Cardano Foundation");
   corpus `catalogue/tables/contract_catalogue.jsonl` CC-0005 row (title,
   Auction, "Script purpose: Spending", Aiken, official template).

## 4. Round-1 disposition carried forward

Round-1 classes 1/3/4/5/6 passed on the as-then bytes; the only blocking
failures were F-1/F-2 (class 2), both now corrected exactly as prescribed
with no collateral change. Round-1 advisories: A-1 resolved (VERIFICATION.md
re-derived); A-2 (zero-guard branches) and A-3 (fail-open Bid/Withdraw,
security-relevant but honestly flagged with the ABI rationale) stand as
recorded, forced consequences of PAS-15 capability gaps — the recording, not
the gap, is what the rubric judges, and the recording is explicit and
accurate.

## 5. Advisory findings (non-blocking)

### 5.1 `reviewer: queued` — controller action at integration

The A1 `reviewer:` slot (artifact :13) still reads `queued`. That was correct
at authoring and through the revise (round-1 §7.3 forbade non-prescribed
changes, so the revise lane properly left it alone; verdict integration is
controller-owned per rubric §2/A12). On recording this ACCEPT the controller
should populate the reviewer id per the A1 convention. Not a class-5 finding
against the artifact.

### 5.2 Cosmetic comment rewrap

The header rewrap left a short line mid-sentence (:23-24 "The source applies
the / signature only to a no-bid settlement…"). Comment-only; stripped by the
lexer; no parse, semantics, or honesty impact.

### 5.3 LIMITATIONS :78 citation locus (carried text, unchanged)

The BID valid_before entry cites `auction.ak:77,80` — the semantic-defining
comment (:77) and the mint-arm use (:80); the BID-arm call itself is at
:160. The claim ("BID validity upper bound … unexpressible") is accurate and
the BID guard inventory at :77 covers the branch; definition-locus citation
is acceptable. Round 1 audited the same text and passed it; noted for
completeness only.

## 6. What I did NOT check

- No `dune build` / `make` (forbidden by the ask). Binary↔pin correspondence
  inferred from the empty `src/pascard` diff + mtimes, not a rebuild.
- No `check`/`compile`/`eval` runs — the campaign mechanical gate is `parse`
  only; lowering/semantic behavior (including the zero-guard branches and
  the Settle guards) is beyond A5 and untested.
- Constr 0/1/2 wire positions of `(Bid, Withdraw, Settle)`: asserted from
  enum positionality + the Phase 8 quote (verified present), not observed in
  compiled output — same honest status as flagged at LIMITATIONS :91.
- Sibling-language artifacts (.abas/.cabol/.clog/.karda) of this unit: out of
  scope for this per-artifact review; the .clog change in `2a316f449`
  belongs to the cardalog lane's own round-2 review.
- Sibling pilot-r2 reviews not read (independence); translator self-report
  absent per bias control.
- Catalogue .xlsx not parsed; the JSONL table row was used.
- Corpus code never executed (law).

## 7. Disposition

- Verdict: **ACCEPT** — all round-1 corrections applied exactly; classes
  1-6 all PASS on the revised bytes; a6_confirmed **false** (clean parse;
  A6 inapplicable); parse_clean_confirmed **true**; coverage: plain
  **accepted** (verdict law for a clean parse).
- This is the final round for this artifact (L-5). Controller to record the
  verdict in `review-log.jsonl` (A12), set the coverage row (A11), and
  populate the A1 reviewer id (§5.1).
