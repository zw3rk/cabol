# Senior review (W2 round 1) — CU-024-cardano-foundation-template-lottery-scal × CardaLog

**VERDICT: REVISE** — one class-3 (idiomaticity, quality) finding: the `module/2` name
de-truncates the unit slug (`…_lottery_scalus` for unit id `…-lottery-scal`), departing
from CLG-02's "name = the unit's lowercase snake identifier" and from the accepted
slug-verbatim convention for this exact truncation (W1-accepted CU-006 `auction_scal`,
CU-042 `vesting_scal`; W2 siblings CU-025 `payment_spli`, CU-037/038 `upgradable_p`;
this unit's own pascard sibling parsed as `CardanoFoundationTemplateLotteryScal`).
Exact correction in §3. No blocking class-1/2/4/5/6 findings.

**a6_confirmed: true** — every locked-surface form the artifact uses is
authority-sanctioned (fixture skeleton + LD-D3 directives + FC05/CU-017/CU-022 tag-fact
idiom + CLG-17 reject-all), and the parse failure is reproduced and logged byte-identical
(§6 check 2). Coverage to record after the revision: **`accepted-pending-route`**
(the route exits 1 on the locked `module/2` export-list bracket; A6 evidence, not a
defect — per the ask's class-2 instruction, sanction is judged by authority, not by
route acceptance).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.clog` — 172 lines, sha256 `ec0da089e648ec009954c6c3de4ef558eed508df4e54989261993af3447377b1` (my `shasum -a 256`, §6 check 1) = **the hash the ask names**. Committed at `908fdbacc`; `git status --short -- <unit dir>` empty — working-tree bytes equal committed bytes.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/lottery/fullstack/scalus/LotteryValidator.scala` — 306 lines, **read in full**, sha256 `11e898905bd2c7233ab4eba78c5475d69934950e0c0edaa575ed8d4201771bd3` (my `shasum -a 256`, §6 check 1) = artifact:6 = SOURCE.md:9 = the expected sha256 the ask names.
- **Companions audited as claims, none credited as proof:** SOURCE.md (sha256 `b3c7cf6699fad9ab7a528c30fab99cedba230074d05a74ec2492142f45ef13a0`), LIMITATIONS.md (sha256 `9220212b1d8c6d21e3a26d664a10f9b6e9815eb4f328e33fa64cb6d7453024dd`; cardalog section is :39-55), VERIFICATION.md (sha256 `f19c40ee6ad0d6bfe1bab55cc724bdf343701e09fb48c4c50ac381b46cfcc887`; cardalog section :23-28). All read in full.
- **Style authorities read this session:** `sections/cardalog.md` (CLG-01…CLG-19, in full), the byte-locked exemplar `test/family/locked_fc01/family_vesting_claim.clog` (20 lines, read in full; manifest.json:21 sha256 `a806be07…` matches the style guide's record), FC05 `dispatch.clog` and FC06 `dispatch.clog` (read in full), the Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (LD-D1/LD-D2/LD-D3/LD-D4 bodies extracted and read; the §coverage quote "No current CardaLog fixture uses the complete locked module and nested-head form" verified in the HTML), `REVIEW-RUBRIC.md` (in full), `HARNESS.md` (baseline section read: 2026-09-22, cardalog `check` exit 1 `CLOG-LC2-E-PARSE … 1:33 invalid character '['` on the locked fixture).

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh context**; review date **2026-09-26** (the ask's recorded review date is 2026-09-22; this review was executed 2026-09-26); review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (named in the ask; artifact header:9 and SOURCE.md:11 agree). **W2 review round 1** (campaign plan T-21) — first review round for this artifact; reviewer is not the author lane.
- Repo HEAD at review time `908fdbacc72c54f25a4438a6d71754546eabaf98`, branch `integration/corpus-idiomatic-translation-20260917` (**not switched**; git used read-only).
- **Bias control:** the translator's self-report is not in the repo and was **not requested or reconstructed**. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as claims against the source file, the authorities, the accepted precedent artifacts, and my own command runs; none was credited as proof.
- **Writes:** only this dossier directory (`…/reviews/w2-r1/CU-024-cardano-foundation-template-lottery-scal-cardalog/`: `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No campaign ledger touched. No `src/`, `test/`, `examples/`, `Makefile`, or migration-dossier file modified. **The artifact and all three companions are unmodified by this review.** Corpus was read and hashed only, **never executed**. **No `dune build`, no `make`** — the parse route was run via the pre-built `_build/install/default/bin/cardalog` (symlink present, dated Sep 13).

---

## 1. Fidelity (blocking) — PASS

Method: every policy-bearing element of `LotteryValidator.scala` was traced to an
artifact form or to a header/LIMITATIONS disclosure. Source citations are
`LotteryValidator.scala` lines in the pinned corpus file (read in full); artifact
citations are `.clog` lines. The artifact takes the CLG-17 **reject-all** posture:
`lottery_spend/1` is exported (:150) and has no clause anywhere in the file (verified by
full read — the only non-directive, non-comment forms are the four tag facts
:169-172), so every spend rejects by no-solution (LD-D1). Judging the recording, not
the gap, per the ask.

| Source element | Trace |
|---|---|
| `State` datum 4 fields (:15-21) | recorded prose mapping to `lottery_datum/4` in source field order via imported `lottery_datum_v1` (header:22-44); no clause patterns it — disclosed as "schema interface pending route" (header:40-41) and "recorded prose mappings" (LIMITATIONS:48). Honest: schema modules are not resolvable products at the base pin (CLG-15 last row) |
| `LotteryState` enum (:23-26), tags 0/1/2 | recorded constructor mapping `lottery_state_empty/0`, `lottery_state_player_one_revealed/2`, `lottery_state_player_two_revealed/2` (header:25-38); declaration-order tags rest on the CU-022 Scalus-derives precedent, **disclosed as unverified** (LIMITATIONS:55) |
| `Action` redeemer (:29-33), tags 0/1/2/3 | four tag facts in declaration order: `reveal_player_one_tag(0).` `reveal_player_two_tag(1).` `lose_tag(2).` `timeout_tag(3).` (:169-172) — match source declaration order :30-33 under the same disclosed precedent |
| `findOwnInputOrFail` + `getLovelace` (:76-77) | recorded gap: no own-input value relation (header:99-103; LIMITATIONS:44). Drives the Timeout/Lose fail-close rationale |
| `redeemer.to[Action]` (:79) | only the constructor TAG is decodable on this surface (`tx_redeemer_constr/1`, pre-lock FC05 dispatch.clog:21); **all four preimage payloads and `winnerOutputIdx` have no binding form** — CLG-15 redeemer-payload gap (header:46-56; LIMITATIONS:42) |
| `datum.getOrFail` (:80) | Nothing/malformed datum rejects in both: source via getOrFail, artifact via no-solution (header:22-24, 125-132). Claim verified against source :80 |
| Empty + RevealPlayerOne/Two (:86-128, :130-172): sha2_256 check, continuation count == 1, inline OutputDatum decode, state transition with `length === preimage.length`, signer from the NEW datum, secrets/deadline preservation | every element recorded inexpressible (header:58-71; LIMITATIONS:43): no output-enumeration/output-datum relation attested (CU-005 record verified, §4); tag-only acceptance would authorize an unverified state transition → CLG-17(b) fail-closed. Line citations spot-verified: :88 sha check ✓, :91-96 continuation ✓, :100-103 inline datum ✓, :106-114 transition ✓, :116-128 preservation ✓ |
| Empty + Lose/Timeout fail "Too early…" (:174-175) | source-side rejection reproduced by the missing clause (header:110-111); verified source :174-175 |
| PlayerOne/TwoRevealed + self re-reveal fail (:188-189, :243-244) | source-side rejection reproduced by ordinary clause failure (header:72-75); verified |
| Winning reveals (:190-201, :245-257): preimage identity, `isEntirelyBefore(revealDeadline)`, `(len1+len2) % 2 == 0` | all three recorded: payload unreachable; **no validity upper-bound relation exists locked or pre-lock** (CU-005 record verified: its header:27-28 "validity upper bound … no attested relations"); no mod arithmetic (header:76-84; LIMITATIONS:45-46). Source lines verified: :196-199 before-fence ✓, :200-201 parity ✓ |
| Lose (:203-219, :259-274): preimage identity, `tx.outputs.at(winnerOutputIdx)`, PubKeyCredential match, `getLovelace >= amount` | recorded (header:85-93; LIMITATIONS:47). Correctly notes **the source requires no signature on this leg** (verified :203-219, :259-274 — no `tx.signatories` read), so `tx_signer/2` was not substituted — no invented policy |
| Timeout (:221-237, :276-293): preimage (public per source comment :231-233, :287-289), `isEntirelyAfter(revealDeadline)`, `paysAtLeast` pin | after-side fence has a pending-route spelling (`tx_validity_strict_after/1`, FC06 dispatch.clog:24) but is correctly recorded **unused** (LIMITATIONS:45); the pot-pin needs own-input lovelace (:77) which has no relation; the header's CU-011 RECLAIM rationale (tag-plus-clock would let any party drain the pot post-deadline for dust) matches CU-011's accepted record (§4). Source comments verified at :231-233, :287-289 |
| `paysAtLeast` helper (:298-305) | recorded with the legs that use it (header:99-101; LIMITATIONS:44) |
| 32-byte preimage recommendation (:62-65) | correctly identified as a documentation `@note`, not an enforced check — nothing rendered (header:120-122; LIMITATIONS:53). Verified: :62-65 is the Scaladoc note |
| Error-string constants (:89, :95, :175, …) | no message channel on this surface; every rejection is ordinary clause failure (header:122-123; LIMITATIONS:51) |
| No deployment parameters (spend signature :70-75) | CLG-19.3 not triggered; no `pkh/1` fabricated (header:117-119; LIMITATIONS:53). Verified: signature carries only datum/redeemer/tx/ownRef |
| Purpose | source is a single-purpose **spending** validator (:70-75) — no purpose swap possible; artifact `purpose: spending` (:8) |
| Net acceptance relation | "STRICTLY STRONGER than the source — a narrowing, never a widening" (header:125-132; LIMITATIONS:41) — correct for reject-all and stated with the CU-022 sentence family, satisfying CLG-17's mandatory net-relation sentence |

No silent simplification found. Every inexpressible element appears in the header and
LIMITATIONS with accurate source line citations (all citations I spot-checked against
the full source read were exact).

**Posture adjudication (CLG-17 rung choice).** The only atom with any surface spelling
is the Timeout after-deadline fence (pending-route). Accepting on fence-plus-tag would
widen: the fence cannot be confined to its revealed datum states (enum constructors are
prose mappings only), cannot check the preimage identity, and — decisively — cannot pin
the payout (`paysAtLeast` needs own-input lovelace, :77, no relation), so it would
authorize exactly the third-party pot drain the source's comments call out (:231-233).
CU-011's accepted RECLAIM leg made the same call for the same reason. The reject-all
rung is the CLG-17-sanctioned, campaign-consistent choice, and the sibling lanes' doubt
is honestly surfaced (LIMITATIONS karda:73; cardalog:55).

## 2. Surface legality (blocking) — PASS

Every non-comment form in the artifact, audited against sanction (not route acceptance,
per the ask):

| Form (`.clog` line) | Sanction |
|---|---|
| `:- module(cu024_…, [lottery_spend/1]).` (:145) | fixture:1 `module/2` — name itself is the class-3 finding (§3), but the FORM is locked |
| `:- use_module(cardano_plutus_v3).` (:146) | fixture:2 |
| `:- use_module(lottery_datum_v1).` (:147) | fixture:3 pattern (per-contract datum module; CLG-02); CU-023 sibling imports the same module name (verified) — collision disclosed (header:41-44; LIMITATIONS:50) |
| `:- plutus(v3).` (:149) | fixture:5 |
| `:- export_validator(lottery_spend/1).` (:150) | fixture:6; LD-D1 entry semantics. Zero-clause entry is the CLG-17 reject-all posture, explicitly permitted ("reject-all as the entry relation with a tag-fact ladder and no satisfying clause"); the future-checker risk is honestly flagged (LIMITATIONS:55) |
| `:- predicate/1`, `:- argument/4`, `:- determinism/2` for the four tag predicates (:156-167) | LD-D3 Prolog-shaped directive forms — authority-sanctioned supplemental (CLG-12), **disclosed as not fixture-attested** (header:137-139). `integer`/`in`/`semidet` vocabulary mirrors FC05's retired Mercury spelling (`claim_tag(integer::in) is semidet.`, dispatch.clog:7) and the accepted CU-017:36-44 / CU-022:96-101 usage |
| Tag facts (:169-172) | FC05 dispatch.clog:17-18 idiom; accepted CU-017:52-54 / CU-022:106-107 |
| Omitted `traversal_bound/2` | justified: no `tx_signer` call exists, and an unused bound is a located error (LD-D2: "Unknown, duplicate, unused, or contradictory bounds are located errors" — verified in the authority body); CU-040 omits it for the same reason (verified, its header:79) |
| Percent comments only | CLG-01. Mechanical scan (§6 check 3): no `/* */`, `#`, `->`, `;`, cut, `once/1`, `findall/3`, `forall/2`, `\+`, `assert`, `retract`, `call/1`, `=..`, `bagof/setof`, closure forms, or Mercury `::`/`is nondet` spellings anywhere in the file |
| No pseudo-imports, no embedded UPLC, no cross-language spelling | verified by full read and the scan; imports are exactly the two CLG-02 modules |

No invented syntax; no cross-language leakage (A7 clean).

## 3. Idiomaticity (quality) — ONE FINDING (REVISE)

**F-1 (class 3; CLG-02, CLG-14) — module name de-truncates the unit slug.**
`.clog:145` declares `:- module(cu024_cardano_foundation_template_lottery_scalus, …)`,
but the unit id is `CU-024-cardano-foundation-template-lottery-scal`, whose lowercase
snake identifier is `cu024_cardano_foundation_template_lottery_scal`. CLG-02: "module/2
first (name = the unit's lowercase snake identifier)". The campaign's accepted
convention keeps the slug **verbatim, truncations included**: W1-accepted
CU-006-cardano-foundation-template-auction-scal declares `cu006_…_auction_scal` and
CU-042-…-vesting-scal declares `cu042_…_vesting_scal` (the identical `-scal`
truncation, **not** expanded to `scalus` — verified by grep, §6 check 4); W2 siblings
CU-025 `…_payment_spli`, CU-037/038 `…_upgradable_p` likewise. Within this very unit the
pascard sibling parsed as `CardanoFoundationTemplateLotteryScal` (VERIFICATION.md:42) —
slug-verbatim. The artifact is the outlier in its unit and in both waves. Module names
are locked evidence (CLG-02's authority quote), so cross-artifact reconciliation keys on
the convention. Legal surface, non-idiomatic naming — class 3.

**Exact correction for the revise lane:** in
`CU-024-cardano-foundation-template-lottery-scal.clog:145` change
`:- module(cu024_cardano_foundation_template_lottery_scalus, [lottery_spend/1]).`
to
`:- module(cu024_cardano_foundation_template_lottery_scal, [lottery_spend/1]).`
(one token; no other line references the module name; the parse-route diagnostic span
:145:61 will shift to :145:59, which the revise lane's VERIFICATION re-run will record).

Otherwise idiomatic: directive order matches the fixture skeleton (CLG-02), tag
predicates are policy-descriptive snake_case with unit-free but source-faithful names
(CLG-14; CU-022's `timeout_tag`/`reveal_tag` family), uppercase-free atoms, percent
comments, one module per file, header provenance block first (CLG-01), and the
reject-all ladder omits `selected_*` clauses for the recorded reason (header:134-136 —
consistent with CLG-17's ladder description and CU-022's kept-but-unselected
`reveal_tag`).

## 4. Honesty (blocking) — PASS

Audited every testable claim in the header, SOURCE.md, and the cardalog LIMITATIONS
section; credited none as proof. Verified against reality:

- **Source line citations** (header:14-143, LIMITATIONS:42-53): all spot-checked against
  the full 306-line source read — spend signature :70-75 ✓, getOrFail :80 ✓, enums
  :23-26/:29-33 ✓, sha checks :88/:132/:192/:206/:224/:247/:262/:279 ✓, continuation
  :91-96/:136-141 ✓, inline datum :100-103/:144-147 ✓, transitions :106-114/:149-158 ✓,
  preservation :116-128/:160-172 ✓, too-early :174-175 ✓, already-revealed
  :188-189/:243-244 ✓, before-fence :196-199/:252-255 ✓, parity :200-201/:256-257 ✓,
  Lose :203-219/:259-274 ✓, Timeout :221-237/:276-293 ✓, paysAtLeast :298-305 ✓,
  32-byte note :62-65 ✓, own-input lovelace :77 ✓. Zero misquotes found.
- **Precedent citations** (each opened and checked): CU-022 cardalog — the
  kept-but-unselected tag discipline and net-relation sentence family confirmed
  (CU-022.clog:50-73, 106-109; the "one step earlier" framing is accurate: CU-022's
  hash differed — sha3_256 vs the pre-lock sha256_eq/2 pair, its header:57-59 — while
  here the hash matches but the input is unreachable). CU-040 cardalog —
  `vault_datum/6`, `status_idle`/`status_pending`, traversal_bound omission rationale
  confirmed (its header:31-38, 79, 93-95). CU-017 cardalog — RecipientDeposit tag kept,
  no clause (its :52-64). CU-023 cardalog — imports `lottery_datum_v1` with
  `lottery_datum/8` (its :31-32, 122): the collision claim is accurate. CU-011 cardalog
  — RECLAIM fail-close rationale with the drain argument (its header:78-102). CU-005
  cardalog — "validity upper bound … no attested relations" (its header:27-28).
  HARNESS.md baseline 2026-09-22 — cardalog `check` exit 1, `1:33 invalid character '['`
  (HARNESS.md:74). Locked-fixture manifest sha256 at manifest.json:21 matches the style
  guide. LD-D2's "unused … bounds are located errors" and LD-D3's directive vocabulary
  verified in the Phase 8 authority body.
- **Overstatement check:** fidelity is nowhere overstated — the artifact claims to
  implement nothing and says so ("STRICTLY STRONGER … accepts nothing"). The
  declaration-order tag assumption is disclosed as unverified (LIMITATIONS:55) rather
  than asserted. The zero-clause-entry risk is disclosed (LIMITATIONS:55). The
  lane's static-grep-only conformance method is disclosed (LIMITATIONS:55).
- **VERIFICATION.md data:** genuine — I reproduced the cardalog gate byte-identical
  (§6 check 2). The pascard sibling's parsed-clean record is consistent with that
  surface speaking old-register forms (per the ask's class-2 instruction, route
  acceptance is not sanction) — not this review's subject, noted for the controller.
- **Missing-limitation check:** I found no inexpressible source element that lacks a
  limitations/header entry (fidelity table §1 is the cross-walk).

No fabricated or dishonest evidence. Nothing rises to REJECT.

## 5. License/provenance (blocking) — PASS

Header (:1-12) carries every A1 field: unit-id ✓, corpus-row CC-0024 ✓ (matches the
ask's corpus row), source-repo cardano-foundation/cardano-templates ✓, source-commit
`cbc86fc5…` ✓, source-path ✓, source-sha256 ✓ (**independently recomputed**, §6 check
1), license MIT ✓ (matches the corpus row; no GPL/AGPL issue, A8), purpose spending ✓,
base-commit `2c2700dc…` ✓ (matches the ask), date 2026-09-24 ✓ (see observation O-1,
§7), lane `w2-cu-0024-cardalog` ✓ (CLG-19.2 unit-based form, consistent with the
W1-accepted `w1-cu-0022-cardalog`), reviewer `queued` ✓ (correct for a first-round
review — this one; CLG-19.1 honored, no self-fill). SOURCE.md repeats the same data
consistently (:1-15, cardalog section :29-33). The header additionally documents the
datum-module collision and controller-reconciliation note (header:41-44) — good
provenance hygiene.

## 6. Parse evidence (blocking) — PASS; a6_confirmed = true

VERIFICATION.md cardalog section (:23-28) records: command `dune exec cardalog --
check <artifact>` (executed via `_build/install/default/bin/cardalog`), exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic
`cardalog check: CLOG-LC2-E-PARSE: …/CU-024-….clog:145:61-145:61: invalid character '['`.

**Checks run this session:**

1. **Hash verification.** `shasum -a 256` on the artifact →
   `ec0da089e648ec009954c6c3de4ef558eed508df4e54989261993af3447377b1` = the ask's hash.
   `shasum -a 256` on the pinned corpus source →
   `11e898905bd2c7233ab4eba78c5475d69934950e0c0edaa575ed8d4201771bd3` = artifact:6 =
   SOURCE.md:9 = the ask's expected hash. (Also hashed all three companions for
   SHA256SUMS.)
2. **A6 reproduction** (the check the ask names, run from
   `/Users/angerman/Projects/zw3rk/cabol`):
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.clog`
   → exit **1**, diagnostic `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.clog:145:61-145:61: invalid character '['`
   — **byte-identical** to VERIFICATION.md:28. The binary is the pre-built install
   symlink (`_build/install/default/bin/cardalog -> ../../../default/src/cardalog/cardalog_main.exe`,
   dated Sep 13); no build was run or needed. Column cross-check: :145 position 61 is
   exactly the `[` of the export list (10 chars `:- module(` + 48-char module atom +
   `, ` = 60) — the pre-lock route chokes on the locked `module/2` export-list bracket,
   the same rejection the HARNESS baseline records for the fixture itself (1:33).
3. **Forbidden-form scan** over the artifact: grep for
   `/\*`, `#`, `->`, `;`, `!`, `once(`, `findall`, `forall`, `\+`, `not(`, `assert`,
   `retract`, `call(`, `=..`, `within `, `closure `, `max_depth`, `bagof`, `setof`,
   `::`, `is nondet`, `is semidet` → **zero matches** (comments included).
4. **Convention census** for F-1: `grep -h ":- module("` over W1-accepted and W2
   `.clog` artifacts — CU-001 `…_anonymous_da`, CU-006 `…_auction_scal`,
   CU-008 `…_bet_scalus`, CU-012 `…_crowdfund_sc`, CU-018 `…_escrow_scalu`,
   CU-022 `…_htlc_scalus`, CU-025 `…_payment_spli`, CU-037/038 `…_upgradable_p`,
   CU-042 `…_vesting_scal`, CU-047 `…_contracts_v3` — all slug-verbatim, truncations
   included; CU-024's `…_lottery_scalus` is the sole de-truncation found.
5. **Working-tree integrity:** `git status --short -- <unit dir>` empty; HEAD
   `908fdbacc72c54f25a4438a6d71754546eabaf98`; artifact's last commit is the W2
   authoring commit.

**A6 determination:** (a) every locked-surface form used is authority-sanctioned
(§2 table); (b) the parse failure is reproduced and logged (this section, check 2).
Both rubric §5 conditions hold → **a6_confirmed = true**; post-revision the artifact
stands as `accepted-pending-route`. No weakening to satisfy the pre-lock route is
demanded (rubric §5).

## 7. What I did NOT check / observations (non-blocking)

- **Not checked:** the other four languages' artifacts in this unit (out of scope — one
  artifact under review). Their companion sections were read only where the cardalog
  lane's claims intersect (sibling naming, shared module collision). The pascard
  sibling's parsed-clean route result is that lane's reviewer's subject.
- **Not checked:** Scalus compiler behavior (forbidden to execute corpus code; no
  Scalus toolchain run). The declaration-order Constr tagging is accepted on the CU-022
  precedent and is disclosed as unverified in LIMITATIONS:55 — an honest recorded
  assumption, credited as such.
- **Not checked:** campaign ledgers (read/write forbidden to this review).
- **O-1 (observation, non-blocking):** header date `2026-09-24` vs SOURCE.md/VERIFICATION.md
  `2026-09-26` and the 2026-09-26 authoring commit. Lane-dated headers are a wave
  pattern (five other W2 cardalog artifacts carry 2026-09-22, one other carries
  2026-09-24 — lanes record their authoring date; the controller-assembled companions
  record the gate date). The A1 field is present and in-range; no correction demanded,
  but the revise lane may align it if the controller prefers one date convention.
- **O-2 (observation, non-blocking):** the datum-module name collision with sibling
  CU-023 (`lottery_datum_v1`: /4 here vs /8 there) is real and already disclosed in the
  artifact (header:41-44) and LIMITATIONS:50 with controller reconciliation deferred to
  schema-product landing — recorded so the controller sees it confirmed, not assumed.

## Dossier files

- `REVIEW.md` — this file.
- `SHA256SUMS` — hashes of the artifact and the three companions as read by this review.
