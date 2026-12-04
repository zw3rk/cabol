# REVIEW — CU-005-cardano-foundation-template-auction-aike × pascard

**VERDICT: REVISE** (round 1 of ≤2; exact corrections in §7)
**a6_confirmed: false** — the parse rejection stems from unsanctioned
constructs (F-1) and an unsanctioned header assembly (F-2), not from
locked-surface route lag; rubric §5 forbids accepted-pending-route credit.

## 0. Reviewer identity (independent — not the author lane)

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning xhigh.
- Campaign identity date: 2026-09-22 (execution completed 2026-09-23 local).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified present: `git log -1 2c2700dcc…` → Fri Sep 18 20:58:26 2026
  +0900 "review(stage0): accept finite R4 exit correction"). Review ran at
  HEAD `be17e1b922700e86446c72d18dab1e38dbaa5990`; `git diff
  2c2700dcc…HEAD -- src/pascard` is empty, so the parse-gate binary
  (built Sep 14 08:44; `src/pascard` last changed Sep 13 23:49 in
  `2a52e488c`) matches the baseline-pin source.
- Bias control honored: translator self-report not in repo, not requested,
  not reconstructed. SOURCE.md / LIMITATIONS.md treated as claims and
  audited, never credited as proof. Sibling-language pilot-r1 reviews not
  read.
- Artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.pascard`
  sha256 `05392df95f0a6235e0dffc5fe5e82214b00d366fddbb376c05dda519854ccd00`
  — **verified** (`shasum -a 256`, matches the ask and the lane note in
  LIMITATIONS.md).
- Corpus source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/auction/onchain/aiken/validators/auction.ak`
  sha256 `eda26f23657386b94b302972cf9d0fb73dbe7644bfc4d1e59ac6f779e5bdc6da`
  — **verified** (matches SOURCE.md, artifact header, units.jsonl row).
  Read in full (407 lines). Corpus code never executed.

## 1. Class scores (rubric §1)

| Class | Score | Summary |
|---|---|---|
| 1 Fidelity (blocking) | **PASS** | Every dropped/altered guard is traceable and line-accurately recorded; purpose not swapped; strictness preserved. |
| 2 Surface legality (blocking) | **FAIL → REVISE** | F-1 `End` reserved-word collision (unparseable on both routes); F-2 header assembly rejected by both routes for structural, non-route-lag reasons. |
| 3 Idiomaticity (quality) | PASS (note) | FC05/FC06 idiom throughout; zero-guard branches unprecedented but a recorded, forced consequence of capability gaps. |
| 4 Honesty (blocking) | **PASS** | All testable claims verified true, incl. every cited auction.ak line; no fabricated data. One advisory on the mechanical-state label (A-1). |
| 5 License/provenance (blocking) | **PASS** | All A1 header fields present and correct; `reviewer: queued` correct for round 1; MIT confirmed at the pin. |
| 6 Parse evidence (blocking) | **PASS as record; A6 = false** | VERIFICATION.md exit-1 + 40:1 diagnostic reproduced exactly; but A6 credit unavailable because the rejection is artifact-caused (rubric §5). |

## 2. Findings — blocking (class 2)

### F-1 — `End` as action-constructor tag and case label collides with the reserved word `end` (BLOCKING)

- Artifact lines 46 and 55:
  `type AuctionAction = (Bid, Withdraw, End);` and branch label `End:`.
- The pascard lexer keyword table maps `("end", END_KW)` and keyword lookup
  is case-insensitive (`ident_or_kw` lowercases: `src/pascard/lexer.mll:98`
  [table entry], `:109-112` [`ident_or_kw`]). `End` therefore never lexes as
  `IDENT` — on **either** route:
  - canonical v2 route: enum tags must be identifiers —
    `v2_take_ident ~what:"an action constructor"`
    (`src/pascard/surface_bridge.ml:317`, in `v2_parse_action` :312-327) →
    `[PASC-P5-E010] expected an action constructor`;
  - Menhir script-argument route: enum production requires
    `separated_nonempty_list(COMMA, IDENT)` (`src/pascard/parser.mly:2105-2109`)
    → END_KW cannot match (grammar-evidenced; not empirically reached — see
    §5 note on variant c dying earlier at 40:1).
- Empirical proof (route-independent defect): with lines 37-38 removed
  (canonical v2 route) and `End` intact, the file fails at the enum tag —
  command `_build/install/default/bin/pascard parse <(sed '37,38d' …pascard)`
  → `…:44:38: error: [PASC-P5-E010] expected an action constructor`, EXIT=1
  (variant line 44 = artifact line 46; col 38 = start of `End`). Renaming
  `End`→`Settle` in the same variant → **EXIT=0**.
- No sanctioned register form uses a reserved word as an identifier: FC05
  `(Claim, Cancel)` (vault.pascard:13), FC06 `(Claim, Refund)`
  (port.pascard:14). The same unit's adabasic lane hit the identical
  collision and renamed END→Settle (LIMITATIONS.md adabasic §, entry 6) —
  the pascard lane kept `End` and did not record the collision anywhere.
- Consequence: this rejection is **not** route-lag; rubric §5 ("never credit
  an artifact whose rejection stems from an unsanctioned construct") bars
  A6/accepted-pending-route even if F-2 were waived.

### F-2 — Header assembly (`plutus v3` + `purpose spending` + bare `params Context` + multi-line record) is accepted by no route and witnessed by no register file (BLOCKING)

- Artifact lines 36-45: `program …;` / `plutus v3` / `purpose spending` /
  `params Context` / multi-line `type AuctionDatum record … end;`.
- Each clause is individually register-attested: `plutus v3` (FC07:2;
  fixture:3 with `;`), `purpose spending` (FC07:3; FC04:3 `purpose minting`),
  bare `params Context` (FC00-FC06), multi-line record (FC01-claim:3-6,
  FC05:7-12, FC06:8-13). But **no register file combines them**, and the
  combination is deterministically rejected:
  - Any `plutus vN` token routes the file to the Menhir script-argument
    parser (`has_plutus`, `src/pascard/product_compile.ml:500-543`,
    `select_current_route` :617-627). There, `schema_fields`
    (`src/pascard/parser.mly:2273-2295`) has **no NEWLINE/SEMI productions**,
    so record fields must sit on the `type <Name> record` line itself (the
    FC07 single-line shape). A newline after `record` reduces to the empty
    production → `fields = []` → the owned diagnostic at
    `parser.mly:2136-2141`: `[PC-PARSE] type expects 'type <Name> record
    field:Type …'` at 40:1 — exactly the gate failure logged.
  - Removing only `plutus v3` (keeping `purpose spending` before `params`)
    routes to canonical v2, which requires `params` immediately after
    `program <Name>;` (`src/pascard/surface_bridge.ml:697-701`) →
    `…:37:1: error: [PASC-P5-E010] expected params`, EXIT=1 (variant i).
- This failure mode differs in kind from the sanctioned A6 scenario: the
  locked fixture fails at `2:5 [PASC-E2001]` on `uses` (reproduced, §4) —
  a locked-surface form the pre-lock route does not yet speak. Here the
  rejection comes from route-register forms assembled into a file shape no
  register exhibits and no shipped parser state accepts.
- The lane's uncertainty note claims "Clause order program/plutus
  v3/purpose/params/type follows the locked fixture and FC05" — inaccurate:
  the fixture is `program; uses; plutus v3; params ctx: …; var; begin`
  (no purpose/type clauses, typed params), FC05 is `program; params; type;
  type; begin` (no plutus/purpose). The lane itself flagged "the parse gate
  must confirm my ordering"; the gate rejects it.

## 3. Findings — advisory (non-blocking)

### A-1 — mechanical-state label over-attributes causation

VERIFICATION.md pascard entry records `mechanical state:
parse-rejected-route-prelock`. The recorded exit code and diagnostic are
verbatim true (reproduced, §4), but the label implies locked-surface/route
lag causation; the actual causes are F-1 (route-independent artifact defect)
and F-2 (unsanctioned assembly). Controller should not confer
accepted-pending-route on this record, and the state label should be
re-derived after the revise round. Not a class-4 violation: the diagnostic
data is genuine, the lane did not run the gate (L-4), and the label is a
batch-wide controller convention (all five languages carry it).

### A-2 — zero-guard branch bodies are a register first (legal, forced)

`Bid: begin accept end;` / `Withdraw: begin accept end;` have no
route-register precedent (every FC branch carries ≥1 require; the lane
flagged this). The composition is legal: bare `accept` is attested as a
whole body (FC00:4), branch blocks are attested (FC05/FC06), PAS-06
prescribes no minimum guard count, and the corrected variant parses
(EXIT=0, `body: [case]`). It is the honest consequence of recorded
capability gaps (LIMITATIONS pascard items 2-6): the surface has no
fail/reject statement (PAS-07, PAS-15(4)), no output scan (PAS-15(6)/(8)),
no upper-bound validity (PAS-10), no value ops (PAS-15(12)), no
if/then/else (PAS-15(5)).

### A-3 — fail-open Bid/Withdraw is security-relevant but honestly flagged

Source WITHDRAW is unconditional `fail` (auction.ak:179); the artifact
accepts it. The inversion is stated in the header (lines 25-29: "…or an
unconditional-failure statement, none of which the locked surface can
express, so those two branches currently accept") and LIMITATIONS item 6,
with the ABI rationale (dropping the constructor would shift Constr
positions and cross-bind Bid to the End policy — consistent with Phase 8
"Grammar-defined positional field order remains meaningful", verified
verbatim in PHASE8-DESIGN-ACTIONS.html). Judging the recording, not the
gap, per the ask: the recording is explicit, correctly reasoned, and the
only exhaustive-case option within the sanctioned surface (PAS-06 forbids
non-exhaustive cases; no always-false predicate exists).

## 4. Checks run (all executed in this review session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on corpus source + artifact → both match expected
   (`eda26f…`, `05392df9…`).
2. **Named gate, reproduced:** `_build/install/default/bin/pascard parse
   examples/corpus-idiomatic/…/CU-005-….pascard` → **EXIT=1**, first
   diagnostic `…pascard:40:1: error: [PC-PARSE] type expects 'type <Name>
   record field:Type …'`. Matches VERIFICATION.md (whose message is
   width-truncated at "type <Name> r", consistent with its other entries).
3. Route baselines on the same binary: locked fixture → EXIT=1 at `2:5
   [PASC-E2001]` (HARNESS.md:54,71 baseline claim reproduced); all 12
   FC00-FC07 pascard examples → EXIT=0 each (binary is a healthy
   route-register gate; artifact failure is artifact-specific).
4. Root-cause by source reading (read-only): `product_compile.ml:500-543`
   (`looks_like_script_argument_surface`: any `plutus vN` → Menhir),
   `:617-627` (route selection, no fallback), `parser.mly:2086-2141`
   (record_type_intro/schema_fields; empty-fields raise at :2140),
   `parser.mly:2273-2295` (schema_fields lacks NEWLINE/SEMI),
   `surface_bridge.ml:681-701` (v2 bridge: PARAMS required right after
   program name), `:312-327` (enum tags must be IDENT),
   `lexer.mll:98,109-112` (case-insensitive `end`→END_KW).
5. Diagnostic variants via process substitution (no files written; repo
   untouched apart from this dossier):
   - drop lines 37-38, keep `End` → EXIT=1 `44:38 [PASC-P5-E010] expected
     an action constructor` (F-1 proof, route-independent);
   - drop 37-38 + `End`→`Settle` → **EXIT=0** `name:
     CardanoFoundationTemplateAuction / params: [Context] / body: [case]`
     (rest of artifact is route-legal; note the sed also rewrote the word
     "End" inside the header comment — comments are stripped by the lexer,
     so this does not affect the parse result);
   - keep 37-38 + `End`→`Settle` → EXIT=1 `40:1 [PC-PARSE]` (F-2
     independent of F-1);
   - drop only `plutus v3` + Settle → EXIT=1 `37:1 expected params`
     (`purpose` cannot precede `params` on the v2 route);
   - FC04 order (`params Context` then `purpose spending`, no `plutus v3`)
     + Settle → **EXIT=0** (second verified correction shape).
6. Provenance cross-checks (read-only): pinned-repo `LICENSE` → "MIT
   License / Copyright (c) 2025 Cardano Foundation"; corpus catalogue row
   (`catalogue/tables/contract_catalogue.jsonl`, ID CC-0005) → title,
   Auction category, "Script purpose: Spending"; campaign ledger
   `corpus-idiomatic/cardano-2026-08-29/units.jsonl` CC-0005 row → unit_id,
   MIT, repo/commit/path, source_sha256, "on-chain spending+minting",
   sidan-lab/vodka note — every lane citation of it accurate.
7. LIMITATIONS.md pascard line citations checked against a full read of
   auction.ak: mint arm :43-83 ✓, valid_before comment/use :77,80 ✓,
   refund :145-157 ✓, WITHDRAW fail :179 ✓, no-continuing/asset-count
   :200-201 ✓, item-to-seller :204-205 ✓, valid_after comment :208-210 ✓,
   seller sign :214 ✓, item-to-winner :225-226 ✓, seller payment :227-228 ✓,
   else-fail :245-247 ✓, tests :253-406 ✓. All accurate.
8. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, text-extracted):
   verified verbatim "Grammar-defined positional field order remains
   meaningful" and "Purpose means the accepted Plutus ScriptInfo case"
   (lane citation accurate); ScriptContext/SpendingScript Constr wire facts
   present. No Phase 8 ruling on reserved-word identifiers or clause order —
   the two registers govern (PAS-15).
9. Locked fixture sha256 `3a8ae2ce6082…` — matches the style guide's
   `3a8ae2ce…` claim.
10. Style-register reads: locked fixture (full), all 12 FC pascard examples
    (full), style guide `sections/pascard.md` (full), rubric (full),
    HARNESS.md (gate spec + baseline), SOURCE.md / LIMITATIONS.md /
    VERIFICATION.md (full).

## 5. Class-by-class evidence detail

**Class 1 Fidelity — PASS.** Source is dual-purpose (mint START :43-83;
spend BID/WITHDRAW/END :85-241; else-fail :245-247). Artifact keeps
`purpose spending` (header line 9; PAS-03/A9 — purpose never swapped) and
records minting as a gap (header :16-19; LIMITATIONS item 1; SOURCE.md
pascard §). Branch-by-branch: BID — all ten source guards need
continuing-output datum access, upper-bound validity, value/lovelace ops,
or if/then/else; none sanctioned (PAS-10, PAS-15(5)/(6)/(8)/(12)); each
recorded with correct line cites (items 2-5). WITHDRAW — source
unconditional fail inverted to accept; recorded twice with ABI rationale
(item 6, A-3 above). END — `StartsAfter(Datum.expiration)` preserves
valid_after strictness exactly (source comment :208-210 "lower_bound >
point"; FC06:23 idiom; PAS-10 "preserve the source's strictness exactly");
seller-sign and seller-payment flattenings are fail-closed tightenings,
explicitly recorded (items 7-8, header :20-25); traversal checks recorded
unexpressible (item 9). Datum: four expressible fields in source order;
ByteArray fields and the ""-sentinel omission recorded (item 10,
PAS-15(10)). Tests (item 11), helper imports (item 12 — semantics read from
the source's own comments :77,:208, accurate), else-fail implicit (item 13).
No silent simplification found.

**Class 2 Surface legality — FAIL (F-1, F-2).** Sanctioned forms verified
in the artifact: `(** … *)` A1 header (PAS-02, FC05/FC06 shape); PascalCase
program name from unit slug (PAS-14); record with PaymentKeyHash/Integer
fields only (PAS-04); enum form (FC05:13); case punctuation exactly per
PAS-06/FC05:15-26 (non-final `end;`, final bare `end`, bare case `end`,
`end.`); `StartsAfter` (FC06:23/PAS-10); `SignedBy(Datum.…)` (FC05:17/
PAS-08); `ValuePaidToAtLeast` (FC05:19/PAS-12); implicit `Datum.<field>`
(PAS-05 route register). A7 clean: no foreign forms, no `uses`, no
reject(), no if/then/else, no loops, no embedded UPLC. Blocking failures:
F-1 (`End` reserved-word tag — unsanctioned identifier, unparseable on
both routes) and F-2 (header assembly — unsanctioned combination,
unparseable on both routes for structural reasons).

**Class 3 Idiomaticity — PASS.** Reads as FC05/FC06 throughout: one
program per file, lowercase keywords, lowercase record fields, PascalCase
types/labels, one condition per require line, final bare `accept` without
semicolon, role-coherent header prose in the FC06 documentation style. No
non-idiomatic-but-legal constructs beyond A-2 (forced, recorded). No
class-3 rewrite demands; the §7 corrections are legality, not style.

**Class 4 Honesty — PASS.** Every testable claim verified: artifact/source
sha256s, all auction.ak line citations (check 7), units.jsonl citations,
Phase 8 citation, FC07-vs-FC05 ordering caveat (flagged by the lane itself
as unverified — honest), Constr-positionality claim (flagged as asserted,
not verified — honest; consistent with FC05/FC06 header idiom "Constr
Claim/Cancel redeemer dispatch"). VERIFICATION.md data is real and
reproduced byte-for-byte at the diagnostic level. Header claims
("fails closed", "currently accept", "recorded capability gaps, not
silences") all check out against the artifact body. No overstatement rises
to fabrication; A-1 is a controller-convention label issue, not lane
dishonesty.

**Class 5 License/provenance — PASS.** Header (artifact :1-13) carries all
A1 fields: unit-id, corpus-row CC-0005, source-repo, source-commit (full
40-hex), source-path, source-sha256 (verified), license MIT (verified at
pin: LICENSE "MIT License … Cardano Foundation"; units.jsonl; catalogue),
purpose spending, base-commit 2c2700dcc…, date 2026-09-22, lane
pilot-cc-0005-pascard, `reviewer: queued` — correct for a round-1 artifact
(no reviewer id until a prior round exists). A8 clean (MIT, no GPL/AGPL).
SOURCE.md mirrors all of it accurately.

**Class 6 Parse evidence — PASS as record; A6 false.** VERIFICATION.md
records command (`dune exec pascard -- parse`, executed via the installed
binary — the ask's `_build/install/default/bin/pascard parse` is the same
route owner), exit 1, state, and first diagnostic 40:1 — reproduced
exactly (check 2). Failure is logged, not hidden. **A6 determination:
false** — rubric §5 requires (a) every rejected form authority-sanctioned
and (b) failure reproduced+logged. (b) holds; (a) fails on F-1 (`End` is
sanctioned by no authority) and F-2 (the assembly is witnessed by no
register file and rejected for structural reasons, unlike the locked
fixture's `uses`-at-2:5 route-lag rejection). accepted-pending-route is
therefore unavailable.

## 6. What I did NOT check

- No `dune build` / `make` run (forbidden by the ask). Gate used the
  prebuilt binary; binary↔pin correspondence inferred from mtimes +
  `git diff 2c2700dcc…HEAD -- src/pascard` = ∅ + clean worktree, not from
  a rebuild.
- Menhir-route rejection of `End` in the enum production is
  grammar-evidenced only (parser.mly:2105-2109) — variant c died earlier at
  40:1, so it was never empirically reached.
- No `check`/`compile`/`eval` runs — the campaign mechanical gate is
  `parse` only (HARNESS.md:22); lowering/semantic behavior of the corrected
  shapes (incl. zero-guard branches) is beyond A5 and untested.
- The catalogue .xlsx was not parsed; the JSONL table row was used.
- Sibling pilot-r1 reviews (adabasic/cabol/cardalog/karda) not read
  (independence); translator self-report absent per bias control.
- Whether a future FC07-style full rewrite (single-line record + typed
  params + case dispatch) parses on the Menhir route — no register witness
  exists; untested.
- Corpus code never executed (law).

## 7. Exact corrections for the revise lane (fresh lane, round 1 of ≤2)

1. **Rename the `End` action tag and case-branch label** (artifact :46,
   :55) to a non-reserved PascalCase identifier occupying constructor
   position 3 — e.g. `Settle` (the same unit's adabasic lane made this
   rename for the same collision; positional Constr encoding is unaffected
   because enum order, not spelling, carries the wire position — Phase 8:
   "Grammar-defined positional field order remains meaningful"). Verified
   legal: corrected variant parses EXIT=0. Update the header ABI sentence
   (:18-19) to name the renamed tag with its source constructor (e.g.
   "(Bid, Withdraw, Settle in source constructor order BID/WITHDRAW/END)")
   and add the rename + reason to LIMITATIONS.md pascard (mirror the
   adabasic entry's phrasing: `end` is a case-insensitive structural
   keyword, so a case label `End` cannot lex).
2. **Repair the header to one route-sanctioned shape.** Two verified
   options (both EXIT=0 in my variants; choose one, do not re-mix):
   - (a) FC05/FC06 shape: delete lines 37-38 (`plutus v3`,
     `purpose spending`); keep `program <Name>;` / `params Context` /
     `type … record` / `type … = (…);` / `begin … end.`. Purpose remains
     stated in the provenance header (:9) per PAS-02/A9; FC05/FC06 — the
     canonical case-dispatch exemplars — declare no plutus/purpose lines.
   - (b) FC04 shape: delete line 37 (`plutus v3`) and move
     `purpose spending` to immediately **after** `params Context`.
   Do **not** keep `plutus v3` with a multi-line record or with
   `purpose`/`params` in the current order (F-2). A full FC07
   script-argument rewrite (single-line record, typed
   `params Context: ScriptContext of AuctionDatum`, `Context.Datum.`
   reads) is theoretically possible but has no case-dispatch witness on
   that route and is **not recommended**.
3. No other code change is required: with corrections 1+2 the file parses
   clean on the shipped canonical route (proven, §4 check 5), all other
   forms are register-sanctioned (§5 class 2), and the fidelity/honesty
   record stands as written. Controller to re-run the mechanical gate and
   re-derive the VERIFICATION.md state after revision (A-1).

## 8. Disposition

- Verdict: **REVISE** — findings F-1, F-2 (class 2, blocking); classes
  1/3/4/5/6 pass as recorded; a6_confirmed **false**.
- Revise-round law: this is round 1; a fresh worker lane takes the §7
  corrections; original lane is never resumed; a second failed round is
  terminal REJECT + user escalation (rubric §4).
