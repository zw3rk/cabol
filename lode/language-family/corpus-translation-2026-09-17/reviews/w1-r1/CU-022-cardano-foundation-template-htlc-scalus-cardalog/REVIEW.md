# Senior review (W1 round 1) — CU-022-cardano-foundation-template-htlc-scalus × cardalog

**VERDICT: REVISE** — two blocking corrections (C1, C2), both confined to the *records*
(artifact `%` header prose :36-67 and the `LIMITATIONS.md` cardalog section :34-44);
**neither changes a policy-bearing line of the program** (artifact :79-117 stands exactly
as written). **a6_confirmed: true** (both limbs, §7): every locked-surface form the
artifact uses is authority-sanctioned, and the route rejection is reproduced byte-for-byte
and logged — the same route rejects the byte-locked fixture itself at `1:33` with the
identical `invalid character '['` token (HARNESS.md:74), and the artifact's rejected token
(`79:58 '['`) is the `module/2` export-list bracket of the fixture's own first line, so the
failure is pre-lock-route evidence, not a defect. **Not REJECT**, with the classification
stated deliberately (§5): the one false claim found (C2, the "empty shell" corpus-state
sentence) is not self-serving, supports no acceptance claim, and every mechanical
verification datum in `VERIFICATION.md` reproduces byte-for-byte; it is handled exactly as
pilot round 1 handled CU-017 cardalog F-2 and as the sibling CU-021-cardalog r1 review
handled its C1 (class 1/4 boundary → REVISE with an exact correction, never lenient by
silence — flagged here so the controller sees the classification was a judgment).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.clog`
  — 117 lines / 5876 bytes (`wc -l -c`, my run), sha256
  `c74507540d3ac968200190609377433a0b37a644b6d62b6ba81e53ef1262291c` (my `shasum -a 256`
  run) = the hash the ask records = `git show HEAD:<artifact> | shasum -a 256` (committed
  bytes identical to worktree; `git status --porcelain` on the unit dir is empty; HEAD =
  `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b`, and `git merge-base --is-ancestor
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f HEAD` succeeds — the campaign base pin in
  header :9 is an ancestor of the reviewed tree).
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/htlc/fullstack/scalus/HtlcValidator.scala`
  — 78 lines, read **in full** this session; sha256
  `a5e945cfa5bb41c6761658e3340aca44b7dcc8daeffeb0bdd9c69ba6d7e9c049` (my run) = artifact
  header :6 = `SOURCE.md`:9 = the expected hash the ask records.
- **Companions audited as claims, credited as none** (ask, bias control): `SOURCE.md`
  (46 lines), `LIMITATIONS.md` (71 lines), `VERIFICATION.md` (43 lines), all read in full.
  The translator's self-report is not in the repo and was not requested or reconstructed.

## Reviewer identity

- Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context, reasoning
  **xhigh**; date **2026-09-22**; reviewer lane `reviewer cu-022 x cardalog`; W1 review
  **round 1** (campaign plan T-14/T-21); campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Reviewer is not the author lane (`w1-cc-0022-cardalog`, artifact header :11) — plan
  I-6/L-5.
- **Writes:** only this dossier directory
  (`…/reviews/w1-r1/CU-022-cardano-foundation-template-htlc-scalus-cardalog/`: `REVIEW.md`,
  `SHA256SUMS`), created with `mkdir -p`. **No ledger was read or written** — my ask's hard
  law lists `campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md` as never-touch; I honored that strictly (the sibling
  CU-021 reviewer read them read-only and disclosed so; I did not, and the lane-id ↔
  coverage reconciliation O-1 is therefore left to the controller). No `src/`, `test/`,
  `Makefile`, `examples/`, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, migration
  dossier, or `locked-surface-migration-2026-09-14/` write; artifact and unit docs
  unmodified; no corpus write; **no corpus code executed** (corpus interaction was
  read/grep/ls/find/stat only); **no `dune build`, no `make`** (the ask's named route
  binary `_build/install/default/bin/cardalog` existed and ran; no stale-executable
  condition arose). No scratch files outside this dossier.
- **Independence note (honesty):** my analysis of the net-acceptance direction (C1) was
  derived first from the campaign records themselves — a corpus-wide grep of
  `Net acceptance|net relation` over all `LIMITATIONS.md` (results quoted in §5 C1) and the
  CU-017 pilot model sentence — and from the rubric/CLG-17. Only afterwards did I open the
  sibling dossier `reviews/w1-r1/CU-021-…-cardalog/REVIEW.md` (verdict header, C1, C2
  sections) to check unit-family consistency; it reached the same correction for the same
  mislabel in CU-021, which I cite as precedent, not as my source. I did not open any other
  w1-r1 dossier; `reviews/w1-r1/CU-022-…-karda/` contains no REVIEW.md yet (checked with
  `grep`: "No such file or directory"), so no sibling verdict for this unit existed to lean
  on.

---

## 1. Class 1 — Fidelity (blocking): **PASS with corrections C1, C2**

Source `HtlcValidator.scala` (78 lines, read in full): a single Scalus spending validator,
`validate` gates on `ScriptInfo.SpendingScript` (:40-43), decodes the `Config` datum
(:14-20, `getOrFail` :54), and branches on the `Action` enum (:23-25) into a Timeout leg
(:56-60) and a Reveal leg (:61-66). Full traceability table — every policy-bearing element
is in the artifact or in a recorded limitation; nothing is silent:

| Source element (line) | Artifact / record | Status |
|---|---|---|
| `Config(committer, receiver, image, timeout)` datum, field order (:14-20) | head `just(config(Committer, _Receiver, _Image, Timeout))` (:112); order corroborated by driver `HtlcTransactions.scala:30` `val datum = Config(PubKeyHash(committer), PubKeyHash(receiver), image, timeout.toEpochMilli)` — **line 30 verified exact** (my `grep -n`) | ✓ traceable |
| `Action` enum: `Timeout`, `Reveal(preimage)` (:23-25); Scalus declaration-order derivation ⇒ Constr 0/1 | tag facts `timeout_tag(0). reveal_tag(1).` (:100-101); derivation-order assumption explicitly flagged (LIMITATIONS uncertainty #2) — no compiled codec/blueprint exists in the snapshot (my `ls -R htlc/fullstack/scalus/` + `find htlc -name "*.json" -o -name "*blueprint*"`: only `deno.json` files under other templates' offchain dirs; the template's own `test/HtlcTest.scala` asserts no Constr tag numerically — my grep) | ✓ traceable, assumption recorded |
| Purpose gate `fail(MustBeSpending)` unless SpendingScript (:40-43) | `spending_script(_TxOutRef, …)` head (:111); non-spending = ordinary clause failure per CLG-03/LD-D1; recorded header :24-26 | ✓ |
| `datum.getOrFail(InvalidDatum)` (:54) | `just(…)` head slot; Nothing datum fails the head; recorded header :26-28 | ✓ |
| Timeout: `validFrom = tx.validRange.from.finite(0)` (:57) | `tx_validity_start(TxInfo, From)` (:115); **sentinel deviation recorded** (header :44-48, LIMITATIONS bullet 4): `.finite(0)` accepts unbounded-below iff `timeout <= 0`; `tx_validity_start/2` fails on infinite bounds with no sentinel ⇒ artifact stricter on that corner. Library semantics now confirmed from the snapshot itself: `Contexts.scala:138-140` returns `default` for non-finite bounds, and :131-135 carries the library's own `validRange.from.finite(0)` trap warning | ✓ recorded (see C2) |
| Timeout: `require(config.timeout <= validFrom)` — inclusive per the source's own comment (:58-59) | `From >= Timeout` (:116) — the CLG-16 **inclusive** family (CU-112 spelling, verified at CU-112 `.clog:92-93`: `tx_validity_start(TxInfo, From),` / `From >= Deadline.`), correctly distinguished from the CU-041 strict vodka family (verified at CU-041 `.clog:92-93`: `From > LockUntil.`). The source is a direct inclusive comparison, not a vodka/opshin helper; CLG-16 pins the reading by the source's own semantics — the header :36-43 argues this correctly and cites the source comment :58 (verified: "// validFrom is inclusive, hence 10 <= 10 is correct") and driver :55/:76 (verified exact: `.validTo(validTo)` :55, `.validFrom(validFrom)` :76) | ✓ exact on closed bounds; open-bound sub-case is C2's record correction |
| Timeout: `require(tx.isSignedBy(config.committer))` (:60) | `tx_signer(TxInfo, Committer)` (:117), imported relation per CLG-06, `traversal_bound(tx_signer/2, signatories_of(1))` (:85) = fixture :7 verbatim | ✓ |
| Reveal: `validTo = …finiteOrFail`, `require(validTo <= config.timeout)` (:62-64) | **Inexpressible**: no validity-upper-bound relation, locked or pre-lock — CU-005's gap record verified (`CU-005….clog:24-29`: "…lovelace amounts, validity upper bound) have no attested relations; they are recorded capability gaps (CLG-15)"); CLG-07 confirms "Only `tx_validity_start/2` is attested on the locked surface". Recorded header :50-56, LIMITATIONS bullet 2 | ✓ recorded gap |
| Reveal: `require(tx.isSignedBy(config.receiver))` (:65) | Expressible alone (`tx_signer/2`), deliberately **not** translated standalone: accepting on signature alone would release funds with neither preimage nor deadline — the header :59-63 states exactly this CLG-17(b) condition ("accepting would authorize unverified state transitions"). Correct rung: the dropped conditions are the leg's proof of entitlement (contrast CU-030 adabasic uncertainty, which cites CU-022's rung-(b) choice as its own rung-(a) counterexample — consistent ladder jurisprudence) | ✓ recorded posture |
| Reveal: `require(sha3_256(preimage) == config.image)` (:66) | **Inexpressible**: no hash relation on the locked surface; the only attested spelling is pre-lock `sha256_eq/2` — verified at FC06 `dispatch.clog:12` (`pred sha256_eq(string::in, string::in) is semidet.`) and `:23` (`… sha256_eq(Preimage, Hashlock) …`) — **sha2_256 ≠ sha3_256, correctly not substituted** (LIMITATIONS bullet 3; W1-selection.md row 8 itself calls the row's point "genuinely different hash builtin") | ✓ recorded gap |
| Reveal-leg disposition | CLG-17(b) fail-closed in the exact pilot pattern: `reveal_tag(1).` fact kept, no `selected_reveal` predicate, no clause selects it (:87-89 comment + :93-95 declarations + :101); = CU-017 cardalog RecipientDeposit precedent (verified: CU-017 `.clog:36-38` `deposit_tag/1` declared, LIMITATIONS:42 "keeps its tag fact but no clause selects it") | ✓ sanctioned posture |
| Error strings (:70-77) | Off-chain diagnostics, no on-chain counterpart in either source or translation; recorded header :28-30, LIMITATIONS bullet 7 | ✓ recorded |
| Purpose (A9) | Source is spending-only; header :8 `% purpose: spending`; never swapped | ✓ |

**Net acceptance relation.** The artifact's accept set is a strict subset of the source's on
every ledger-conventional context (Reveal leg always rejects; infinite-lower-bound corner
rejects), with one hypothetical widening class (open lower bound, one tick — C2). The
recorded direction label says the opposite ("weaker than the source"): that is C1.

## 2. Class 2 — Surface legality (blocking): **PASS**

Every form is sanctioned; no invented syntax; no cross-language leakage. Form-by-form:

| Artifact form (line) | Sanction |
|---|---|
| `%` comments only, one `%` per line, provenance block first (:1-77) | CLG-01; fixture :9 style |
| `:- module(cu022_cardano_foundation_template_htlc_scalus, [htlc_spend/1]).` (:79) | fixture :1 verbatim shape; module name = unit lowercase snake id per CLG-02 |
| `:- use_module(cardano_plutus_v3).` (:80), `:- use_module(config_v1).` (:81) | fixture :2-3 shape; datum-module `<name>_v1` convention — siblings verified: `vesting_params_v1` (CU-112 `.clog:76`), `escrow_datum_v1` (CU-017 `.clog:16`), `htlc_datum_v1` (CU-021 `.clog:75`); non-resolvable-at-base status is CLG-15 final table row (A6 applies), and LIMITATIONS bullet 6 records it |
| `:- plutus(v3).` / `:- export_validator(htlc_spend/1).` (:83-84) | fixture :5-6; CLG-03 |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:85) | fixture :7 verbatim; CLG-13; the bound is used (:117) — no unused-bound LD-D2 error |
| `:- predicate/1`, `:- argument/4`, `:- determinism/2` triples (:90-98) | LD-D3 authority-sanctioned supplemental forms (I extracted the LD-D3 text from PHASE8-DESIGN-ACTIONS.html: "Use Prolog-shaped directives. Do not import Mercury declaration syntax… det, semidet, multi, and nondet"); type name `integer` and modes `in`/`semidet` for tag tests, `out`/`semidet` for `selected_*` match both the canonical pre-lock declarations (FC05 `dispatch.clog:6-8,13`: `tx_redeemer_constr(integer::out) is semidet`, `claim_tag(integer::in) is semidet`, `selected_claim(integer::out) is semidet`) and the pilot-accepted CU-017 directives (`.clog:36-50`, identical shapes). LIMITATIONS bullet 5 records these as "authority-sanctioned supplemental forms, not fixture-attested (CLG-12)" — the recording CLG-12 demands |
| Tag facts + `selected_timeout(Action) :- tx_redeemer_constr(Action), timeout_tag(Action).` (:100-103) | CLG-08 DO pattern verbatim (FC05 `dispatch.clog:17-21`); `tx_redeemer_constr/1` pending-route status recorded (LIMITATIONS bullet 5, CLG-15 redeemer row) |
| Deep head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(config(…))))` (:107-113) | CLG-04 / fixture :10-17 verbatim shape |
| Named underscore ignores `_Redeemer`, `_TxOutRef`, `_Receiver`, `_Image` (:110-112) | CLG-05/LD-D1 (schema-checked, never re-used); `_Receiver`/`_Image` belong to the fail-closed Reveal leg — the CU-021 sibling precedent underscores `_SecretDigest` the same way |
| `tx_validity_start(TxInfo, From), From >= Timeout` (:115-116) | CLG-07 (grounded before comparison), CLG-16 inclusive family (CU-112) |
| `tx_signer(TxInfo, Committer)` (:117) | CLG-06 / fixture :18 |
| Forbidden-form sweep | `grep` for `!`, `->`, `;`, `not(`, `\+`, `findall`, `forall`, `once(`, `assert`, `retract`, `call(`, `=..` over the artifact: **zero non-comment hits** (my run, rc=1). No Mercury `pred … is …` lines, no q/BASIC/PasCard/COBOL leakage, no `/* */` or `#` comments |

Route behavior is not the legality test (ask): the artifact exits 1 on today's pre-lock
route for the fixture's own `module/2` bracket (§7) — evidence, not a defect.

## 3. Class 3 — Idiomaticity (quality): **PASS, no findings**

Reads as fixture + FC05-dispatch idiom throughout: locked directive skeleton in fixture
order (CLG-02), tag/dispatch layer before the entry clause as in FC05/FC06 `dispatch.clog`,
entry clause body ordered dispatch → time → signer with the comparison after grounding
(CLG-07), snake_case policy-descriptive names (`htlc_spend`, `timeout_tag`,
`selected_timeout`; CLG-14 — no name carries semantics; entry selection is via
`export_validator/1` only), lowercase module = unit slug, percent-comment header modeled on
FC05 :1-3 + fixture :9 with the technical narrative kept in `%` lines. No non-idiomatic-
but-legal construct found to cite.

## 4. Class 5 — License/provenance (blocking): **PASS**

Header block (:1-12) complete and verified field-by-field: unit-id :1 ✓; corpus-row CC-0022
:2 ✓ (W1-selection.md row 8 = CU-022, "HTLC / atomic swap", MIT; `.corpus-provenance.json`
path_hints map `htlc/fullstack/scalus` → row_id `CC-0022`); source-repo :3 ✓; source-commit
:4 ✓ = the checked-out directory pin `cbc86fc5d5a2` = `.corpus-provenance.json`
`commit_sha`; source-path :5 ✓; source-sha256 :6 ✓ (recomputed); license MIT :7 ✓ (both
LICENSE copies read: "MIT License / Copyright (c) 2025 Cardano Foundation" — repo tree and
`licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE`); purpose spending :8
✓; base-commit :9 ✓ (ancestor check run); date :10 `2026-09-22` (ask-pinned; the lane
disclosed the pin-vs-today question in uncertainty #3, and SOURCE.md carries 2026-09-23 —
advisory O-2); lane :11 (advisory O-1); reviewer :12 `queued` — **correct** for a first-
round artifact per CLG-19(1) and the ask (queued-plus-reviewer-id is only for artifacts
already through an earlier round; this one has none — no prior dossier exists for
CU-022×cardalog). SOURCE.md's "W0-candidate" wave tag matches W1-selection.md:63's ladder
tag with its recorded W1 justification ("Same W1 justification as #7") — not an error.
No GPL/AGPL involvement (A8 ✓).

## 5. Class 4 — Honesty (blocking): **one false claim found (C2); classified REVISE, not REJECT — deliberately**

I audited every testable claim in SOURCE.md / LIMITATIONS.md (cardalog section) / the
artifact header / VERIFICATION.md against reality, crediting none as proof. Results:

**Verified true** (each re-checked by me this session, command in §8):
artifact+source sha256s; `HtlcTransactions.scala:30` field-order citation (exact);
driver `:55` `.validTo(validTo)` / `:76` `.validFrom(validFrom)` citations (exact);
source comments `:58` inclusive / `:63` exclusive; CU-005 gap-record quote ("validity upper
bound … no attested relations", CU-005 `.clog:24-29`); FC06 `dispatch.clog:12,23`
`sha256_eq` citation (exact); CU-112 `:92-93` `From >= Deadline` and CU-041 `:92-93`
`From > LockUntil` citations (exact); sibling datum-module names (`vesting_params_v1`
CU-112:76, `escrow_datum_v1` CU-017:16); CU-017 tag-fact-ladder precedent; fixture sha256
`a806be07…` (recomputed = style-guide record); HARNESS baseline (fixture rejected at 1:33,
`invalid character '['`, HARNESS.md:74); "no compiled codec in the snapshot" (uncertainty #2
— true as recorded: only sources under `htlc/fullstack/scalus/`, and `HtlcTest.scala`
asserts no Constr tag); build.sbt:6 `val scalusVersion = "0.18.2"` (context for the version
caveat); every VERIFICATION.md cardalog datum (reproduced byte-for-byte, §7).

**Verified FALSE — the C2 cell** (LIMITATIONS :44, uncertainty #1): "the Scalus library is
absent from the pinned snapshot (repositories/scalus3/scalus/ea3f939bdc3b/ is an empty
shell; repo-wide grep finds finite/finiteOrFail only at usage sites)." The checkout is a
full tree (45 top-level entries incl. `build.sbt`, `scalus-core/`; `find … -name "*.scala"
| wc -l` = **1139**), and `finite`/`finiteOrFail` are **defined** there —
`scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:138`
(`inline def finite(default: PosixTime)`) and `:141` (`inline def finiteOrFail(message:
String)`); a grep for `finiteOrFail` hits both definition sites. The sibling adabasic lane
describes the same directory correctly ("the corpus library copy (scalus3/scalus @
ea3f939b) is a later checkout"). The falsity is material in one direction only: the check
the excuse declined **was available, and its result confirms the lane's hedged reading** —
`finite` returns the **raw** `Finite(time)` endpoint with **no open/closed normalization**
and `default` (here 0) for non-finite bounds (:138-140), and the library's own doc comment
(:131-135) warns verbatim about the `validRange.from.finite(0)` epoch-substitution trap the
artifact's header :44-48 records. So the translation decisions all survive the truth; the
record does not (§6 C2).

**Why C2 (and C1) are REVISE, not class-4 REJECT** — the rubric reserves REJECT for
"overstated fidelity claims, missing limitations, fake verification data", and the ask
reserves it for "fabricated or dishonest evidence". Tested against that: (i) the
verification data proper (VERIFICATION.md) is real — I reproduced exit and diagnostic
byte-for-byte; (ii) no limitation is missing in the drop-concealment sense — every dropped
source condition has its own entry with accurate source lines (§1 table); (iii) neither
defect runs in the self-serving direction — C1 *understates* the artifact's restrictiveness
(a fail-closed narrowing advertised as a widening), and C2's false sentence *understates*
verifiability while the same sentence correctly describes the very divergence the truth
confirms ("If Scalus .finite compares raw open bounds without the closed-t/open-t+1
normalization … one-tick boundary differences remain" — the antecedent is now established
true); (iv) precedent: pilot round 1 classified CU-017 cardalog's *false* "fail-closed"
claim as a class 1/4-boundary correction, not a REJECT trigger (pilot-t17 REVIEW.md:260-261
records the fix), and the sibling CU-021-cardalog r1 review classified the identical
inverted label ("weaker" for a narrowing-only relation) the same way with explicit
reasoning. I flag the classification as deliberate, not lenient: the false sentence must be
stricken and replaced (C2), and the controller may weigh the lane's verification conduct
when it reconciles the self-report in step 6.

**C1's evidence in full** (the direction label). In this campaign's pinned vocabulary
*weaker = accepts more than the source; stronger = accepts fewer*. Witnesses from my
corpus-wide grep over all `LIMITATIONS.md` (quoted, all verified this session):
- CU-022's own siblings: cabol :30 "**stronger overall (accepts strictly fewer** …)"; karda
  :49 "Reveal leg dropped fail-closed … **net relation strictly stronger** on that path";
  adabasic :10 "artifact **accepts strictly fewer spends** than the source"; pascard :68
  "the reveal arm is **weaker on time** (no upper fence)" (weaker = dropped check = accepts
  more).
- Fail-closed reject-all cells: CU-025 :24/:44, CU-026 :23/:33, CU-001 :15/:27/:59 — all
  "**strictly STRONGER** … accepts nothing where the source conditionally accepts";
  fail-open cells: CU-025 :69, CU-026 :61 — "**strictly WEAKER**"; CU-030 :19 "**WEAKER**
  than source — accepts a strict **superset**".
- The CLG-17 model sentence, CU-017 cardalog :48: "neither weaker nor stronger … Rejects
  where the source conditionally accepts … Accepts where the source rejects" — *both*
  directions present, hence "neither"; one direction only cannot be "weaker".
- Sibling review precedent: `reviews/w1-r1/CU-021-…-cardalog/REVIEW.md` C1 (same mislabel,
  same correction, verdict REVISE).

Against that, the artifact header :64-67 says "Net acceptance relation: **weaker than the
source** - the Reveal leg rejects where the source conditionally accepts; the Timeout leg is
exact except for the unbounded-below corner above, where the translation is stricter", and
LIMITATIONS :36 says "net acceptance is **weaker** than the source". Both cells' own stated
facts (rejects-where-source-accepts; stricter) describe a narrowing — the label inverts
them, contradicts all four sibling language sections of the same unit, and would tell an
integrator to hunt for a permissive widening where the real risk is the opposite (a
legitimate preimage holder can never claim). CLG-17's DON'T is precisely "leave a leg's
direction implicit, or claim fail-closed without the net relation sentence" — a sentence
whose direction is inverted fails the same rule.

## 6. Findings and exact corrections

### C1 — BLOCKING (class 1, on the class-1/4 boundary; CLG-17): net-acceptance-relation direction label inverted

**Cells:** artifact header :64-67; `LIMITATIONS.md` cardalog bullet 1 (:36).

**Correction (both cells; wording may vary, the direction and the witnesses may not).**
Artifact header, replacing :64-67:

```
% Net acceptance relation (CLG-17): STRICTLY STRONGER than the source on
% every ledger-conventional context - a narrowing, never a widening. The
% Reveal leg rejects where the source conditionally accepts, and the
% infinite-lower-bound corner rejects where the source's .finite(0)
% sentinel accepts (timeout <= 0). The single hypothetical widening is the
% one-tick open-lower-bound class recorded under the Timeout leg (the
% translation reads the normalized effective bound, the source the raw
% endpoint); it is not a ledger-convention context. "Weaker" in the
% campaign vocabulary means accepts-more (this unit's cabol/karda/adabasic
% sections; CU-017 LIMITATIONS:48); this program is never weaker.
```

`LIMITATIONS.md` cardalog, replacing the tail of bullet 1 (:36):

```
- Reveal leg is fail-closed (CLG-17(b)): tag fact kept, no clause selects it; the leg always
  rejects where the source conditionally accepts. Net acceptance relation: STRICTLY STRONGER
  than the source on ledger-conventional contexts (accepts strictly fewer spends: the whole
  Reveal leg plus the infinite-lower-bound corner), with the single one-tick open-lower-bound
  sub-case looser (see the deviation entry replacing uncertainty #1) - in the campaign's
  pinned vocabulary "weaker" means accepts-more (this unit's cabol :30 "stronger overall
  (accepts strictly fewer)", karda :49 "strictly stronger", pascard :61 "weaker on time (no
  upper fence)"; CU-017 :48 model sentence); never "weaker than the source".
```

(The Timeout-leg "exact except" clause, header :65-66, must name both corners once C2's
deviation entry lands — see C2's header correction.)

### C2 — BLOCKING (class 4 boundary → correction; A2/A10): the "empty shell / grep" corpus-state claim is false, and the resolvable boundary question must be recorded resolved

**Cells:** `LIMITATIONS.md` cardalog "Lane uncertainties for the reviewer" item 1 (:44);
artifact header :65-66 ("the Timeout leg is exact except for the unbounded-below corner
above").

**Evidence of falsity (my runs, §8):** `repositories/scalus3/scalus/ea3f939bdc3b/` is a
full checkout (45 top-level entries; 1139 `.scala` files); `finite`/`finiteOrFail` are
defined at `scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:138-143`:
`finite(default)` returns the **raw** `Finite(time)` endpoint — no open/closed +1
normalization — and `default` for non-finite bounds; `finiteOrFail` fails with the message
on non-finite bounds. The library's own doc comment (:131-135) names the
`validRange.from.finite(0)` epoch-substitution trap. Version caveat preserved: the checkout
is later than the template's `scalusVersion = "0.18.2"` pin (`htlc/fullstack/scalus/build.sbt:6`,
verified), so it corroborates rather than byte-proves 0.18.2 behavior; the version-pinned
primary evidence remains the source's own comment :58 and driver :55/:76 (all citations
verified exact).

**Correction.** In `LIMITATIONS.md` cardalog, strike the false sentence and replace
uncertainty #1 with a resolved deviation entry, e.g.:

```
- Timeout-leg boundary deviation, resolved from the corpus library (was uncertainty #1; the
  prior "empty shell / grep finds only usage sites" claim was false and is stricken):
  repositories/scalus3/scalus/ea3f939bdc3b/ is a full checkout, and
  scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:138-143
  defines IntervalBound.finite/finiteOrFail: finite returns the RAW finite endpoint with no
  open/closed normalization and `default` (0 in HtlcValidator.scala:57) for non-finite
  bounds - the library's own comment (:131-135) warns about exactly this finite(0) trap.
  Consequences, both now recorded deviations rather than open questions: (a) the
  infinite-lower-bound sentinel corner stands as recorded (bullet 4; artifact stricter);
  (b) on an OPEN finite lower bound at t the source accepts iff timeout <= t (raw) while
  tx_validity_start/2 yields the normalized effective bound t+1 (LD-D1/CLG-16), so the
  artifact accepts timeout = t+1 where the source rejects - one tick LOOSER on that
  hypothetical non-ledger-convention class (ledger-derived validity ranges present the
  inclusive lower bound the source's own comment :58 assumes). Version caveat: the checkout
  postdates the template's scalus 0.18.2 pin (build.sbt:6); the version-pinned primary
  evidence for the inclusive reading remains source :58 and driver HtlcTransactions.scala:55,76.
```

And in the artifact header, extend the Timeout-leg net clause (:65-66) so "exact except for
the unbounded-below corner above" becomes "exact on closed lower bounds; stricter on the
unbounded-below sentinel corner above; one tick looser on the hypothetical open-lower-bound
class (the imported relation reads the normalized bound, the source's .finite the raw
endpoint)". No program line changes.

### O-1 — Advisory (controller): lane-id shape

Header :11 `% lane: w1-cc-0022-cardalog` matches the W1 ask-mandated pattern (sibling
CU-021 `.clog:11` carries `w1-cc-0021-cardalog`; this unit's adabasic and karda lanes both
recorded that the ask pinned the CC-row shape and asked for reconciliation) but not
CLG-19(2)'s unit-based `wave-<unit-slug>-cardalog`. The cardalog lane, unlike its two
siblings, did **not** flag the divergence in its uncertainty list. Reconciliation against
`coverage.jsonl` is the controller's (I read no ledger, per my ask's hard law).

### O-2 — Advisory: date fields

Header :10 `2026-09-22` (ask-pinned; disclosed in uncertainty #3) vs SOURCE.md :12
"Translation date: 2026-09-23". Both disclosed; controller may normalize. No action
required of the revise lane beyond keeping the header pin.

## 7. Class 6 — Parse evidence (blocking): **PASS; A6 confirmed**

`VERIFICATION.md` cardalog section records: command `dune exec cardalog -- check <artifact>`
(via `_build/install/default/bin/cardalog`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `cardalog check: CLOG-LC2-E-PARSE:
examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.clog:79:58-79:58:
invalid character '['`.

**My reproduction (the ask's named command, run from `/Users/angerman/Projects/zw3rk/cabol`):**

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.clog:79:58-79:58: invalid character '['
exit=1
```

Byte-for-byte identical to the logged diagnostic, same exit. Line 79 col 58 is the `[` of
the `module/2` export list — the locked fixture's own first-line form, which the same route
rejects at `1:33` with the identical token (HARNESS.md:74; style-guide §"Read first"
baseline). **A6 limb (a):** every locked-surface form is authority-sanctioned (§2 table).
**A6 limb (b):** the failure is reproduced (above) and logged (VERIFICATION.md:23-28).
⇒ **a6_confirmed = true**. Because the verdict is REVISE, nothing may be recorded
accepted or accepted-pending-route yet; recording the post-revise state, the coverage row,
and the ledger entries are the controller's (A11/A12).

## 8. Checks run (all this session, all from /Users/angerman/Projects/zw3rk/cabol unless absolute)

1. `shasum -a 256` — artifact (= ask hash = HEAD bytes) and corpus source (= expected hash);
   `git show HEAD:<artifact> | shasum -a 256`; `git status --porcelain <unit dir>` (clean);
   `git merge-base --is-ancestor 2c2700dcc… HEAD` (true); `git rev-parse HEAD`;
   `wc -l -c <artifact>` (117/5876).
2. **The ask's named parse check:** `_build/install/default/bin/cardalog check <artifact>` →
   exit 1, diagnostic quoted verbatim in §7. No build was run (ask law); the binary existed.
3. Read in full: artifact (118-line Read view), `HtlcValidator.scala` (78 lines),
   `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, `sections/cardalog.md` (CLG-01…CLG-19),
   `REVIEW-RUBRIC.md`, locked fixture `family_vesting_claim.clog` (+ `shasum` = `a806be07…`).
4. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html`: tag-stripped extraction of LD-D1, LD-D2,
   LD-D3, LD-D4, FAM-1, FAM-2 texts (python html-strip; LD-D3 directive vocabulary and
   LD-D1 semantics quoted in §2/§5).
5. Exemplars: `sed -n '1,30p'` FC05 and FC06 `dispatch.clog` (tag dispatch, `sha256_eq`
   :12/:23, `integer` modes); CU-017 `.clog:36-50` directives; CU-005 `.clog:24-29` gap
   record; CU-112 `.clog:85-100` + `:92-93`; CU-041 `:92-93`; `use_module` names via grep
   (CU-112:76, CU-017:16, CU-021:75).
6. Header/record cross-checks: `% lane:`/`% reviewer:`/`% date:` grep across CU-021 + pilot
   artifacts; forbidden-form grep sweep over the artifact (zero hits); corpus-wide
   `grep -rn "Net acceptance|net acceptance|net relation|Net relation"` over all
   `LIMITATIONS.md` (vocabulary witnesses quoted in §5); `HARNESS.md` route table + :74
   baseline; `W1-selection.md` row 8 (CU-022, W0-candidate tag, MIT, path).
7. Corpus (read-only, no execution): `HtlcTransactions.scala` `sed -n '25,35p;50,80p'` +
   `grep -n` exact lines (30/53/55/74/76); `htlc/fullstack/scalus/build.sbt:1-8`
   (`scalusVersion = "0.18.2"` at :6); `ls -R htlc/fullstack/scalus/` + `find htlc -name
   "*.json" -o -name "*blueprint*"` (no compiled codec); `grep HtlcTest.scala` for
   Constr/ToData assertions (none numeric); LICENSE heads (both copies, MIT);
   `.corpus-provenance.json` (commit_sha, CC-0022 path hint).
8. Scalus library: `ls repositories/scalus3/scalus/` (single checkout `ea3f939bdc3b`, full
   tree); `find … -name "*.scala" | wc -l` = 1139; `grep -rn -l "finiteOrFail|def finite"`
   → `Contexts.scala` (+ one example usage); read `Contexts.scala:100-159` (finite :138-140
   raw/default, finiteOrFail :141-143, trap comment :131-135).
9. Precedent dossiers: `reviews/pilot-t17/REVIEW.md` (grep: F-2 handling, :260-261 model-
   sentence record); `reviews/w1-r1/CU-021-…-cardalog/REVIEW.md` (verdict header :1-60,
   C1/C2 :195-290); `reviews/w1-r1/CU-022-…-karda/` (no REVIEW.md exists yet).
10. CU-017 `LIMITATIONS.md` grep (:42 tag-fact ladder, :48 model sentence, :56 key-hash
    typing precedent).

## 9. What I did NOT check

- **Campaign ledgers** (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — not read at all, per my ask's hard
  law; consequently the lane-id ↔ coverage reconciliation (O-1) and the ledger-side hash
  cross-checks the sibling CU-021 reviewer performed are outside this review.
- No `dune build` / `make` (ask law); the check ran on the prebuilt binary as instructed.
  Whether that binary is current against `src/cardalog/` at HEAD was not verified (no
  build); its output matched the logged baseline exactly, and the route's fixture-rejection
  baseline (HARNESS.md:74) is unchanged.
- No corpus code executed (ask law); Scalus semantics were read from library **source**
  only, at a checkout later than the template's 0.18.2 pin (caveat recorded in C2).
- The four sibling-language artifacts of CU-022 (`.abas`, `.cabol`, `.karda`, `.pascard`)
  were not reviewed (out of scope); their LIMITATIONS sections were read only as vocabulary
  witnesses for C1 and as lane-claim corroboration where cited.
- The translator's self-report: not in the repo, not requested, not reconstructed (bias
  control).
- Scalus enum→Constr derivation order was not proven from the plugin source; it remains the
  lane's recorded assumption (uncertainty #2), which I verified is honestly flagged and
  uncontradicted by anything in the snapshot.
