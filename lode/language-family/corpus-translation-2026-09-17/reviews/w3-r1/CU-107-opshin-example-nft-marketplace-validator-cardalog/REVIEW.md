# Senior review (W3 round 1) — CU-107-opshin-example-nft-marketplace-validator × cardalog

**VERDICT: ACCEPT** (recorded as **accepted-pending-route** per checklist A6 and rubric §5 —
the pre-lock `cardalog check` route rejects the artifact's locked-surface forms, reproduced
and logged by this review; every rejected form is authority-sanctioned). **a6_confirmed:
true** (both limbs, §6). Zero blocking findings in any of the six rubric classes; three
non-blocking observations (O-1..O-3, §3) — comment-prose/documentation slack of exactly the
kind the accepted W2 siblings CU-094/CU-105/CU-106 cardalog dossiers carry, none touching a
policy-bearing line.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-107-opshin-example-nft-marketplace-validator/CU-107-opshin-example-nft-marketplace-validator.clog`
  — 132 lines, read **in full** this session; sha256 `5a5aa7585317150c26470d3185c5f44a7de565d4af39dc0818bf72c106ada3f5`
  (my `shasum -a 256` run) = the hash the ask records.
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/nft_marketplace_validator.py`
  — 47 lines, read **in full** this session; sha256 `fe7c23baefdea5f90a5f935f8f0c64d47d0ede1591c01f334d353fbab30d31e4`
  (my run) = the ask's expected hash = artifact header `:6` = `SOURCE.md:9`. Read only;
  no corpus code executed; no corpus write.
- **Companions audited as claims, credited as none:** `SOURCE.md` (46 lines),
  `LIMITATIONS.md` (74 lines), `VERIFICATION.md` (43 lines). Bias control (plan §9): the
  translator's self-report is not in the repo and was not requested or reconstructed.
- **Corpus row:** CC-0107, category NFT marketplace, license MIT — matches `SOURCE.md`
  and the artifact header `:2`/`:7`. The SOURCE.md "W2" wave tag plus "Wave W3" note is
  consistent with the recorded row-note-sanctioned slide
  (`waves/W3-selection.md:43`, `:83` — "row note itself allows the W2→W3 slide").

## Reviewer identity

- Model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  **max**; review provider per the user's 2026-09-28 direction after the Kimi allowance was
  exhausted (fourth substitution, CLAUDE.md; packet §2 fallback law); date 2026-09-27 per the
  ask; reviewer lane `reviewer cu-107 x cardalog`; **W3 review round 1** (campaign plan T-21);
  campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (= artifact header `:9` =
  `VERIFICATION.md:4` = the ask; commit verified present via `git log`).
- Reviewer is not the author lane (artifact header `:11` `w3-cu-0107-cardalog`) — plan I-6/L-5.
- **Writes:** only this dossier directory
  (`…/reviews/w3-r1/CU-107-opshin-example-nft-marketplace-validator-cardalog/`:
  `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No campaign ledger touched
  (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md`); no `src/`, `test/`, `Makefile`, `examples/` writes; no
  migration-dossier or `locked-surface-migration-2026-09-14/` touch; artifact and unit docs
  unmodified; no branch switch; **no `dune build`, no `make`** — the installed
  `_build/install/default/bin/cardalog` binary (symlink to
  `default/src/cardalog/cardalog_main.exe`, present) ran as-is.

## 1. Class 1 — Fidelity (blocking): **PASS**

`nft_marketplace_validator.py` is a single-purpose **spending** validator
(`assert isinstance(purpose, Spending)` `:32-35`, else `assert False, "Invalid purpose"`)
with a 3-field `NftMarketplaceDatum = Tuple[Value, Address, PubKeyHash]` (`:11`) and a plain
**integer** redeemer (`:7`: `NftMarketplaceRedeemer = int`; Buy=0 `:8`, Cancel=1 `:9`).
Full traceability — every policy-bearing literal, branch, operator and state transition is in
the artifact or in a recorded limitation; nothing silently dropped, altered or inverted:

| Source (nft_marketplace_validator.py) | Content | Where it lands | Verified |
|---|---|---|---|
| :32-35 | spending purpose assert | `spending_script(_TxOutRef, just(…))` clause heads, artifact `:116`, `:127`; non-Spending = ordinary clause failure, header `:21-23` (CLG-03/LD-D1) | ✓ purpose preserved (A9; header `:8`) |
| :11 | datum tuple price/address/cancel_key | `nft_marketplace_datum(_Price, _Address, _CancelKey)` `:117-118` / `…(CancelKey)` `:128-129` via `:- use_module(nft_marketplace_datum_v1).` `:81`, 3 fields in source order | ✓ module pending-route per CLG-15, recorded header `:51-55` + LIMITATIONS cardalog §8 |
| :37 | `own_datum_unsafe` raises when no datum | `just(…)` head match; Nothing datum = clause failure, header `:23-25` | ✓ behavior verified in snapshot: `opshin/prelude.py:164-166` — "Raises an exception if no datum was attached" (read this session) |
| :7-9 | redeemer int; Buy=0, Cancel=1 | `buy_tag(0).` `:102`, `cancel_tag(1).` `:103` — source-constant order; **int-vs-Constr wire mismatch disclosed** header `:60-64`, LIMITATIONS cardalog §6 + uncertainty 2 (migration note to `tx_redeemer_integer/1`) | ✓ constants exact; deviation disclosed, not silent |
| :33 | `purpose.tx_out_ref` | `_TxOutRef` named ignore, checked completely by the schema (CLG-04/CLG-05), header `:26-29`; its only consumer is the gapped Buy check | ✓ |
| :14-26, :42 | Buy leg: `has_valid_payment` — output to datum address `:20`, whole-Value `equals_data` `:20`, inline `SomeOutputDatum` `:21-22`, datum == own TxOutRef-as-Data `:17,22-24` | **dropped, recorded gap** — all five sub-conditions enumerated as separate CLG-15 entries in LIMITATIONS cardalog §1-5, with the CLG-17 rung-(a) posture and CU-094/CU-105/CU-106 precedent cited (§7 uncertainty 3); header `:31-41` | ✓ inexpressibility confirmed against CLG-11/CLG-15 (no output enumeration, no data-equality, no output-datum relation on the locked surface; `tx_output`-style relations attested only pre-lock, FC05 dispatch.clog:11) |
| :43-45 | Cancel leg: `cancel_key in tx.signatories` | `tx_signer(TxInfo, CancelKey)` `:132` (CLG-06, fixture:18 form); CancelKey ground from the head at call time | ✓ exact |
| :46-47 | `else: assert False, "Invalid redeemer"` | only tag facts 0/1 exist → any other redeemer selects no clause → ordinary clause failure (LD-D1), header `:64-67` | ✓ reject path preserved |
| net | — | **"weaker than the source — Buy strict superset, Cancel equal, non-Spending/missing datum/non-0/1 reject in both"** (CLG-17), header `:69-74`, LIMITATIONS cardalog §9 | ✓ re-derived under the artifact's disclosed tag spelling: source Buy = tag ∧ datum ∧ payment, artifact Buy = tag ∧ datum (⊃); source Cancel = tag ∧ datum ∧ sig, artifact Cancel = tag ∧ datum ∧ sig (=); other/non-Spending/no-datum reject in both. See O-3 for the wire-level conditioning |

Typing judgment (header `:44-50`) verified against the source: `Address` undergoes
**whole-address equality** (`output.address == address`, `:20`) with no payment-key
reduction — typed as an address, unlike the CU-094 `address_pub_key` precedent (cite
verified: CU-094 `.clog:31` reads `address_pub_key(datum.seller)`); `CancelKey`'s only
on-chain use is the signatory comparison (`:44`) — typed as a payment key hash
(CU-112/CU-105 precedent); `Price` is a full multi-asset **Value** in this source, not a
lovelace int (unlike CU-094/CU-105) — header `:49-50` states the contrast accurately.
`SomeOutputDatum` verified in snapshot: `opshin/ledger/api_v3.py:272`. No silent retyping.

**No fidelity finding.** The Buy-leg posture (CLG-17 rung (a) expressible-subset, not rung
(b) fail-closed) deviates from this unit's cabol/adabasic siblings but **not** from the
cardalog line's accepted precedent (CU-094/CU-105/CU-106 all ACCEPT with the same
expressible-subset Buy posture), is justified in LIMITATIONS cardalog uncertainty 3, and
posture reconciliation across the unit's languages is explicitly controller-owned —
recorded, not silent.

## 2. Class 2 — Surface legality (blocking): **PASS**

Every form in the artifact is sanctioned by the locked fixture, the Phase 8 authority, or
the style guide's pre-lock idiom register (pending-route status recorded where applicable):

- **Directive skeleton** (`:79-85`): `:- module(cu107_opshin_example_nft_marketplace_validator, [nft_marketplace/1]).`,
  `use_module(cardano_plutus_v3)`, `use_module(nft_marketplace_datum_v1)`, `plutus(v3)`,
  `export_validator(nft_marketplace/1)`, `traversal_bound(tx_signer/2, signatories_of(1))`
  — the fixture's exact skeleton and order (fixture:1-7, CLG-02); module name = unit
  lowercase snake id; one module per file; no invented directives; the traversal bound is
  used (the Cancel clause calls `tx_signer/2`).
- **LD-D3 supplemental declarations** (`:89-100`): `:- predicate/1`, `:- argument/4`,
  `:- determinism/2` — authority-sanctioned Prolog-shaped directive forms (CLG-12 DO);
  types/modes/determinism within the authority vocabulary; `selected_*` as `out`+`semidet`
  matches the FC05 pre-lock declarations. See O-1 on the LIMITATIONS note.
- **Tag facts and selectors** (`:102-106`): the FC05/FC06 tag-dispatch idiom verbatim
  (FC05 dispatch.clog:17-21, read this session); `tx_redeemer_constr/1` pre-lock attested
  (FC05 dispatch.clog:6,20), pending-route recorded (header `:57-59`, LIMITATIONS cardalog
  §7).
- **Schema-checked nested heads** (`:112-118`, `:123-129`): `script_context/3`,
  `spending_script/2`, `just/1`, `nft_marketplace_datum/3` — fixture:10-17 form
  (CLG-03/CLG-04).
- **Signer relation** (`:132`): `tx_signer(TxInfo, CancelKey)` — fixture:18 form (CLG-06);
  imported, not re-declared (LD-D3).
- **Named ignores** (`_TxInfo`, `_Redeemer`, `_TxOutRef`, `_Price`, `_Address`,
  `_CancelKey`): CLG-05/LD-D1 semantics; no `_Foo` name repeated within one clause
  (checked per clause: all distinct); no policy-bearing datum bound to an underscore in a
  leg that reads it — `_Price`/`_Address`/`_CancelKey` are ignored only because their sole
  consumer is the recorded gap (header `:40-41`).
- **Percent comments only** (CLG-01); no `/* */`, `#`, or foreign comment markers;
  **0 tab characters** (grep run); no line over 80 columns except the sha256 provenance
  line `:6`.
- **Absent** (mechanical grep over the code region `:79-132`, this session): no cut `!`, no
  `->`/`;`, no `once/findall/forall/bagof/setof`, no negation, no `assert/retract/call/=..`,
  no invented accessors (`field/3`, `datum_field/3`, `nth0/3`), no dossier draft forms, no
  cross-language spellings (no PasCard `PaymentKeyHash('…')`, BASIC `DIM`, COBOL `PIC`, q
  `[]` application). The only grep hits for `;` are prose punctuation inside `%` comment
  lines (`:16`-`:109`) — comment content, not surface.
- **No W3 mint-form composition issue:** the artifact is a pure spending validator; no
  FC04 minting-shell forms, no pragma-plus-mint composition.

**No legality finding.** Route behavior was not used as the legality test (rubric §2
caveat): the artifact fails the pre-lock route (§6) — that is A6 evidence, not a defect.

## 3. Class 3 — Idiomaticity (quality): **PASS** — three non-blocking observations

The artifact reads like the canonical locked-surface form: fixture skeleton, fixture head
shape, FC05/FC06 dispatch idiom, snake_case policy-descriptive names
(`buy_tag/1`, `cancel_tag/1`, `selected_buy/1`, `selected_cancel/1`,
`nft_marketplace/1`), uppercase meaningful variables, `name/arity` indicators,
singleton `Action` output unused after selection exactly as FC05 dispatch.clog:22 does.
It matches the accepted W2 cardalog siblings (CU-094/CU-105/CU-106, all ACCEPT
accepted-pending-route with a6_confirmed — verdict lines read this session) convention
for convention: same directive block with near-identimal comment text, same selector
pair, same two-clause layout, same expressible-subset-Buy + `tx_signer`-Cancel posture,
same `<datum>_v1` module naming (`nft_marketplace_datum_v1` beside the verified
`listing_datum_v1` CU-105 and `payment_channel_datum_v1` CU-106:103). No deviation from
accepted precedent without recorded justification.

- **O-1 (documentation completeness, non-blocking):** CLG-12 asks that LD-D3 directive
  declarations be noted in `LIMITATIONS.md` when used ("authority-sanctioned supplemental
  forms, not fixture-attested"). The cardalog section omits that specific note; the
  artifact header `:87-88` does cite LD-D3 inline at the directive block. The accepted
  siblings CU-094 (`.clog:79-95`) and CU-105 (`.clog:82-96`) use the identical directive
  block with the same omission — campaign-level practice, not a per-artifact defect
  (graded identically to CU-105 review O-2).
- **O-2 (comment prose, non-blocking):** header `:16-17` asserts "opshin encodes a Tuple
  as Constr 0 over its fields". Not verifiable from the vendored snapshot: the Tuple
  data-encoding lowers through `plt.FunctionalTupleAccess` machinery defined in the
  external pluthon dependency, which is not vendored — the **same unit's karda LIMITATIONS
  section records exactly this as unverified** ("TupleType lowers via
  plt.FunctionalTupleAccess (opshin/type_impls.py:1042-1094), defined in the external
  pluthon dependency"). I checked `type_impls.py` and `compiler.py` this session and could
  not confirm the tag from the snapshot either. No policy effect: the datum decode is
  owned by the imported (pending-route) datum module, the field order is preserved
  regardless, and no VERIFICATION.md entry claims the tag was mechanically tested. A
  future revise lane could soften the sentence to match the karda disclosure or cite an
  external authority; not required for acceptance.
- **O-3 (net-relation conditioning, non-blocking):** LIMITATIONS cardalog §9 states
  "Cancel is equal (cancel_key must sign)". Accurate under the artifact's disclosed
  Constr-tag spelling of the logical redeemer constants; at the wire level a source-ABI
  integer redeemer meets a constr-tag selector and the fail direction is unpinned — which
  the same section's §6 mismatch bullet and uncertainty 2 concede (and which the pascard
  sibling section flags for senior review rather than asserting). The wire mismatch is
  disclosed prominently; only the summary sentence is unconditioned. Recommend a future
  revise condition it ("equal under the disclosed Constr-tag spelling; wire-level
  direction pending a pinned integer-redeemer relation"); not blocking — no verification
  data is overstated and no gap is concealed.

## 4. Class 4 — Honesty (blocking): **PASS**

Every testable claim in the three companions and the artifact header was audited against
reality; none credited from the self-report:

- **Provenance hashes recomputed this session:** artifact `5a5aa758…` = ask = header `:6`
  chain; source `fe7c23ba…` = ask = `SOURCE.md:9`. `SOURCE.md` "provenance verified by
  lane: yes" — independently confirmed.
- **Every source-line cite in the header checked exact against my own read of the
  source:** `:7`,`:8`,`:9`,`:11`,`:14-26`,`:17`,`:20`,`:22`,`:32-35`,`:33`,`:37`,
  `:41-42`,`:43-45`,`:44`,`:46-47` — all correct (the CU-105-style off-by-one cite slip
  does not occur here).
- **Snapshot claims verified:** `own_datum_unsafe` prelude.py:164-166 docstring;
  `SomeOutputDatum` ledger/api_v3.py:272; CU-094 `address_pub_key` contrast
  (CU-094 `.clog:31`); `listing_datum_v1` (CU-105 artifact) and `payment_channel_datum_v1`
  (CU-106 `.clog:103`) sibling-convention cites.
- **Net acceptance relation** independently re-derived (§1 table) — accurate as stated
  under the disclosed tag spelling; not overstated as fail-closed or exact at the wire
  level (O-3).
- **No fabricated verification data:** VERIFICATION.md's cardalog record (exit 1,
  `parse-rejected-route-prelock`, `CLOG-LC2-E-PARSE … :79:59-79:59: invalid…`) was
  reproduced exactly by my own run (§6). The LIMITATIONS cardalog uncertainty 4 correctly
  reports the *lane* did not run the parser (lane law); the gate record is the
  controller's, and it matches reality.
- The one unverifiable assertion (Tuple→Constr 0, O-2) is comment prose, disclosed nowhere
  as tested, and contradicted-by-caution only by the sibling lane's more conservative
  phrasing in the same LIMITATIONS file.

**No honesty finding.**

## 5. Class 5 — License/provenance (blocking): **PASS**

Header `:1-12` carries the complete A1 block, all fields verified: unit id `:1`, corpus row
CC-0107 `:2`, repo `OpShin/opshin` `:3`, pinned commit `8708177…` `:4` (= corpus source of
record), source path `:5`, source sha256 `:6` (recomputed = expected), license **MIT** `:7`
(= corpus row; MIT is not GPL/AGPL — no A8 user-decision entry needed), purpose
`spending` `:8` (= source's only expressible purpose; `SOURCE.md` agrees), base commit
`2c2700dcc…` `:9` (= ask; present in git), date 2026-09-27 `:10` (= ask), lane
`w3-cu-0107-cardalog` `:11` — matches the campaign's wave-prefixed unit convention
(`w1-cu-XXXX-`/`w2-cu-NNN-cardalog` precedents surveyed), reviewer `queued` `:12` —
**correct**: this is the artifact's first review round, so `queued` (not
queued-plus-reviewer-id) is the right value per the ask's rule. `SOURCE.md` row data
matches the ask and the corpus; its W2 wave tag + W3 note matches the recorded
row-note-sanctioned slide (`waves/W3-selection.md:43`, `:83`).

**No provenance finding.**

## 6. Class 6 — Parse evidence (blocking): **PASS** — A6 confirmed

- **Recorded** (`VERIFICATION.md` cardalog section): command
  `dune exec cardalog -- check <artifact>` (via `_build/install/default/bin/cardalog`,
  snapshot copy), exit `1`, mechanical state `parse-rejected-route-prelock`, diagnostic
  `cardalog check: CLOG-LC2-E-PARSE: examples/…/CU-107-…clog:79:59-79:59: invalid` —
  prefix-identical to the ask's expected first diagnostic line.
- **Reproduced by me** (exact command, from `/Users/angerman/Projects/zw3rk/cabol`):
  `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-107-opshin-example-nft-marketplace-validator/CU-107-opshin-example-nft-marketplace-validator.clog`
  → **exit 1**, full first diagnostic line:
  `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-107-opshin-example-nft-marketplace-validator/CU-107-opshin-example-nft-marketplace-validator.clog:79:59-79:59: invalid character '['`.
  Matches the record. No build was needed or run (binary present as a symlink to
  `default/src/cardalog/cardalog_main.exe`).
- **A6 limb (a) — every locked-surface form authority-sanctioned:** module/2 with export
  list, `use_module/1`, `plutus(v3)`, `export_validator/1`, `traversal_bound/2`
  (fixture:1-7); `predicate/argument/determinism` directives (LD-D3, CLG-12); tag facts +
  `selected_*` selectors over `tx_redeemer_constr` (FC05 dispatch.clog:17-21; pending-route
  recorded); nested schema heads (fixture:10-17); `tx_signer/2` (fixture:18); datum-module
  import (CLG-15 register row → A6 applies, recorded). Percent comments only (CLG-01).
- **A6 limb (b) — failure reproduced and logged, and the rejected form is locked:** the
  failure site `:79:59` is the `[` of the `module/2` export list (column verified:
  `awk` index of `[` on line 79 = 59) — the same fixture line-1 form the locked fixture
  itself is rejected on (style guide HARNESS baseline: fixture rejected `1:33 invalid
  character '['`). The artifact is rejected precisely on locked-surface evidence, not on
  an unsanctioned construct.

**a6_confirmed = true** → with the route rejecting, the artifact records as
**accepted-pending-route** (rubric §5).

## 7. Checks run this session (exact commands)

1. `shasum -a 256 <artifact>` → `5a5aa7585317150c26470d3185c5f44a7de565d4af39dc0818bf72c106ada3f5`;
   `shasum -a 256 <corpus source>` → `fe7c23baefdea5f90a5f935f8f0c64d47d0ede1591c01f334d353fbab30d31e4`
   (both = expected); plus companions/authorities hashed for `SHA256SUMS`.
2. `_build/install/default/bin/cardalog check <artifact>` (from repo root) → exit 1,
   `CLOG-LC2-E-PARSE: …clog:79:59-79:59: invalid character '['` (§6).
3. `git log --oneline -1 2c2700dcc…` → commit present (`review(stage0): accept finite R4
   exit correction`); `git rev-parse HEAD` → `57449e0d3…`; no branch switch, no writes to
   git.
4. Read in full: artifact (132 lines), corpus source (47 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md, locked fixture
   `test/family/locked_fc01/family_vesting_claim.clog` (sha256 recompressed =
   `a806be07…` = the style guide's locked hash), FC05 cardalog dispatch.clog.
5. Precedent reads: CU-105 cardalog artifact + its w2-r1 ACCEPT dossier (findings §1-4);
   CU-094/CU-106 w2-r1 verdict lines (ACCEPT, accepted-pending-route, a6_confirmed);
   CU-094 `.clog:31` (`address_pub_key`); CU-106 `.clog:96,103`
   (`payment_channel_datum_v1`); lane-id convention survey across all corpus `.clog`
   headers (`w1-`/`w2-`/`pilot-` prefixes).
6. Snapshot verification reads (read-only): `opshin/prelude.py:164-166`,
   `opshin/ledger/api_v3.py:262-282`, `opshin/type_impls.py:1042-1094` + Constr/PlutusConstr
   greps, `opshin/compiler.py` tuple sites, `waves/W3-selection.md:43,83,107,109,186`.
7. Artifact hygiene greps: forbidden-token scan over the code region (clean — only `%`
   comment-prose `;` hits), tab scan (0), width scan (only the sha256 line `:6` > 80),
   `awk` column check of the `[` at `:79:59`.

## 8. What I did NOT check

- **Not run:** any `dune build` or `make` (forbidden by the ask; not needed — the installed
  binary sufficed); any route other than `cardalog check` (`parse` is not a cardalog
  subcommand per the style guide's correction record); any semantic execution of the
  artifact or the corpus source (corpus code is never executed; the artifact has no
  runner at this base anyway).
- **Not verified:** the actual on-chain CBOR encoding of opshin's `Tuple` datum (external
  pluthon dependency not vendored — O-2; the artifact makes no policy-bearing use of the
  tag); the future product semantics of `nft_marketplace_datum_v1` and
  `tx_redeemer_constr/1` on integer redeemers (unpinned at this base — O-3; both
  pending-route by design); the sibling-language artifacts of this unit beyond what the
  cardalog comparison required (each has its own reviewer); the campaign ledgers'
  coverage rows (ledger files not present under the corpus-translation tree this session;
  `review-log.jsonl` not found outside locked-surface dirs — nothing was written to any
  ledger either way).
- **Not credited:** any claim originating from the translator's self-report; SOURCE.md /
  LIMITATIONS.md claims were treated as claims and audited (§4) before being believed.

## 9. Disposition

**ACCEPT — accepted-pending-route (a6_confirmed = true).** The artifact may be recorded
accepted in the coverage row per A11/A12; the controller fills the reviewer field. O-1..O-3
are recorded for a future revise lane's optional cleanup and do not gate acceptance; each
matches slack already present in accepted W2 cardalog siblings (CU-105 review O-1/O-2
register).
