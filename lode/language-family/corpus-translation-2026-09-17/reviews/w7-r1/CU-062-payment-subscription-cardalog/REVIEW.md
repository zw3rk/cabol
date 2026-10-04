# Senior review (W7 round 1) — CU-062-payment-subscription × cardalog

**VERDICT: REVISE** — **a6_confirmed: true** (route evidence only; confers no acceptance by
itself — per ACCEPT-law the cell is a candidate for `accepted-pending-route` once the two
corrections below land).

Two blocking findings, both **documentation-only** (the `.clog` artifact itself must stay
**byte-identical** through the revise): **F-1** (class 2 — the CLG-12-mandated LIMITATIONS
note for the LD-D3 supplemental directive forms is missing; the identical omission was
CU-061-cardalog round-1's sole blocking finding and CU-017-pilot's F-1 before that) and
**F-2** (class 6 — VERIFICATION.md's recorded first diagnostic is truncated before the
offending token; the campaign's accepted bar is byte-exact diagnostic recording, CU-061 r1
§6 contrasting the pilot's F-9 truncation case). Classes 1 (fidelity), 3 (idiomaticity),
4 (honesty) and 5 (license/provenance) **PASS** on my own re-derivation. No class-4 REJECT
trigger fires: every testable SOURCE.md/LIMITATIONS.md claim I probed verified true against
the pinned source, the ledgers and my own gate run; nothing is overstated and no gate data
is fabricated (F-2 is a truncated transcription, not an invention). Revise round **1 of ≤2**
(rubric §4); the corrections go to a **fresh** lane with plan §9 attached, never back to
`w7-cu-0062-cardalog`.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.clog`
  — 238 lines / 13464 bytes (`wc -l -c`), sha256
  `695b664dc994b68392f9bc04728dfb6da56aa6fb3c05d669712a6bae009e7a48` (my `shasum -a 256`)
  = the hash the ask names = `coverage.jsonl`'s CU-062-cardalog `artifact_sha256`.
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/payment-subscription/b3bbba982d20/validators/payment-multi-validator.ak`
  — 149 lines, read **in full** this session; sha256
  `af07f756dcfe0f4ff3714eb3175421bcc70d40c27af49e71ad42dd031aacdd15` (my run) = the ask's
  expected value = artifact header line 6 = SOURCE.md:10 = `units.jsonl` CC-0062
  `source_sha256`. All five library modules the header declares as part of the policy were
  also read **in full**: `lib/payment-subscription/payment-multi-validator/validation.ak`
  (686 lines), `lib/payment-subscription/payment-multi-validator/utils.ak` (103 lines),
  `lib/payment-subscription/common/types.ak` (124 lines),
  `lib/payment-subscription/common/utils.ak` (18 lines),
  `lib/payment-subscription/common/cip68.ak` (10 lines).
- **Companions audited (none credited as proof):** `SOURCE.md` (47 lines),
  `LIMITATIONS.md` (97 lines), `VERIFICATION.md` (48 lines) — all read in full; every
  testable claim re-derived from the artifact, the pinned source, the style authorities,
  the ledgers (read-only) and my own gate run.
- **Corpus handling:** read and hashed only, **never executed**; nothing written inside the
  corpus root.

## Reviewer identity

- Model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution direction recorded in
  CLAUDE.md (after the Kimi allowance was exhausted); review date 2026-09-30 per the ask.
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (= artifact header line 9
  = `coverage.jsonl`'s CU-062-cardalog `baseline_pin` = every W7 companion's pin). Campaign
  plan T-21, W7 review round 1 (makeup wave, T-28 resolution).
- Reviewer is **not** the author (plan I-6, L-5). The translator's self-report is not in the
  repo and was **not** requested or reconstructed (bias control, plan §9); SOURCE.md and
  LIMITATIONS.md were treated as controller-assembled claims and audited, never credited.
- **Writes:** only this dossier directory (`…/reviews/w7-r1/CU-062-payment-subscription-cardalog/`:
  `REVIEW.md`, `SHA256SUMS`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`,
  `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was created, modified or
  staged — all were read only. No `src/`, `test/`, `Makefile`, `examples/` (other than
  reading), `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, migration dossier or
  `locked-surface-migration-2026-09-14/` file was touched. **No `dune build`, no `make`**;
  the gate used the pre-existing installed binary
  (`_build/install/default/bin/cardalog` → `../../../default/src/cardalog/cardalog_main.exe`,
  symlink dated Sep 29 04:26).

## 1. Authorities used (read this session)

| Authority | Role |
|---|---|
| `test/family/locked_fc01/family_vesting_claim.clog` (LOCK, 20 lines, read in full; sha256 `a806be07…` = style guide's recomputed value) | locked fixture: skeleton (:1-7), `spending_script` head schema (:14-15), body relations (:18-20) |
| `sections/cardalog.md` (CLG-01…CLG-19, read in full) | style rule ids cited below |
| `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (§cardalog LD-D1–LD-D4, §fc01-cardalog, §coverage; text extracted and quoted this session) | LD-D1 "maps a solution to acceptance and no solution to rejection"; LD-D2 "Unknown, duplicate, unused, or contradictory bounds are located errors"; LD-D3 Prolog-shaped `:- predicate/1`, `:- argument/4`, `:- determinism/2`, modes `in`/`out`, determinisms `det`/`semidet`/`multi`/`nondet`; LD-D4 |
| `REVIEW-RUBRIC.md` (read in full) | six classes, verdict rules, §5 surface-baseline caveat |
| `HARNESS.md` (:25 route table, :74 baseline) | `cardalog check` is the route; baseline: fixture exit 1 `CLOG-LC2-E-PARSE … 1:33 invalid character '['` |
| Canonical examples | `FC05-vault-claim-cancel/cardalog/dispatch.clog` read in full (tag facts :17-18, dispatch :20-21); `FC04-nft-mint-one-shot/cardalog/port.clog` :1-15 read (exact-literal fact style) |
| Prior-wave accepted cardalog precedents (read) | CU-061 (`.clog` + `LIMITATIONS.md`; r1 ACCEPT→F-1 revise, r2 FINAL ACCEPT), CU-037 (`.clog` + `LIMITATIONS.md:44`; r1 ACCEPT, r2 FINAL), CU-017 (`LIMITATIONS.md:40`, pilot revise product), CU-019, CU-025 cited claims spot-checked |
| Campaign records (read-only) | `units.jsonl` CC-0062 row, `coverage.jsonl` CU-062-cardalog row, `review-log.jsonl` (zero CU-062 entries → round 1), `waves/W7-makeup-selection.md:44` |
| Product vocabulary (read-only) | `src/cardalog/syntax.mli:23-36`: `type_name = Integer | String | Named`, `mode = In | Out`, `determinism = Det | Semidet | Multi | Nondet` — `integer`, `in`, `semidet` are published vocabulary |

## 2. License / provenance (class 5) — **PASS**

**A1 header block: complete and correctly ordered.** Artifact lines 1-12 carry the twelve
template tokens in the CU-061-accepted order: `unit-id` (1), `corpus-row` (2), `source-repo`
(3), `source-commit` (4), `source-path` (5), `source-sha256` (6), `license` (7), `purpose`
(8), `base-commit` (9), `date` (10), `lane` (11), `reviewer` (12). Comments are `%`-only,
one per line, provenance block first (CLG-01).

| Field | Artifact | Verified against | Result |
|---|---|---|---|
| unit-id | `CU-062-payment-subscription` | ask; directory name; `units.jsonl` row; `coverage.jsonl` | ✓ |
| corpus-row | `CC-0062` | ask; `units.jsonl` `contract_id` / `row_number: 62` | ✓ |
| source-repo/-commit/-path | `Anastasia-Labs/payment-subscription` / `b3bbba98…e47` / `validators/payment-multi-validator.ak` | ask; `units.jsonl` `source{repo,commit,path}`; `.corpus-provenance.json` `commit_sha`; the file exists at that path under the pin | ✓ |
| source-sha256 | `af07f756…dd15` | my `shasum -a 256` run | ✓ |
| license | `Apache-2.0` | ask's corpus row; `units.jsonl` `license`; W7 user-ruling promotion (see below) | ✓ disclosure honest |
| purpose | `minting+spending` | `payment-multi-validator.ak:14-46` mint **and** `:48-144` spend — genuinely dual-purpose; A9 preserved, never swapped; header :72-80 records the dual purpose and the mint-side disposition | ✓ |
| base-commit | `2c2700dcc…c36f` | ask; `coverage.jsonl` `baseline_pin` | ✓ |
| date | `2026-09-30` | ask; SOURCE.md:13; VERIFICATION.md:3 | ✓ |
| lane | `w7-cu-0062-cardalog` | `coverage.jsonl` `lane`; unit-based form consistent with every W7 cardalog sibling (my census: `w7-cu-0133-cardalog` … `w7-cu-0236-cardalog`) | ✓ |
| reviewer | `queued (a senior review is pending; you never self-accept)` | round 1 — `review-log.jsonl` has **zero** CU-062 entries (my grep) → `queued` is the correct value per the ask; no self-acceptance (CLG-19.1) | ✓ |

**W7 license caveat (judged as disclosure, per the ask):** the corpus license record is
empty — I verified `.corpus-provenance.json` has `"license_files": []` and `units.jsonl`'s
reason records "corpus licenses/Anastasia-Labs/payment-subscription/ record empty and pinned
snapshot b3bbba98 has no root LICENSE file … only aiken.toml self-declares Apache-2.0 …
PROMOTED 2026-09-23: explicit user license decision". LIMITATIONS.md:97 discloses exactly
this ("the pinned tree's corpus provenance record is empty (license_files: [] in
.corpus-provenance.json); Apache-2.0 is the controller's W7 user-ruling value recorded
verbatim … a promotion disclosure, not a source-tree fact"). The underlying license question
was settled by the user on 2026-09-30 and is out of scope; the disclosure is accurate and
honest. `aiken.toml:5` `license = "Apache-2.0"` corroborates (I read it). A8 not triggered.

**A7:** pure `.clog`; no host-language code, no embedded UPLC, no pseudo-imports — the two
`use_module/1` names follow LOCK:2-3's pattern (`cardano_plutus_v3` + per-contract
`*_datum_v1`, CLG-15 last row); LIMITATIONS.md:92 and artifact :164-168 disclose the
not-yet-resolvable datum-module status.

**Controller reconciliation advisory (not a per-cell defect, per the ask):** the unit's five
languages tell divergent subject stories (cabol renders the **minting** entry per LD-C3;
pascard the **spend** arm; adabasic spending-only; karda declares both endpoints; cardalog
renders neither leg and exports a clauseless spending entry). CLG-18/PAS-20-style unit-level
consistency is controller-owned; each lane disclosed its own choice. The cardalog choice is
the CU-061-accepted treatment for this exact surface situation.

## 3. Fidelity (class 1) — **PASS**

The artifact is a **whole-policy reject-all** translation (CLG-17(b)): four tag facts, no
selecting clause, clauseless exported entry `payment_spend/1`. Fidelity therefore rests on
(a) the completeness of the header's gap census against the source and (b) the LIMITATIONS
record — both audited in full.

**(a) Line-citation audit.** I checked every source cite in the header against the pinned
tree (all read in full this session); every one is accurate, including:
`payment-multi-validator.ak:13` (parameters), `:14-46` (mint), `:44` (TerminateSubscription),
`:48-144` (spend), `:54` (expect Some), `:146-148` (else fail);
`validation.ak:22` (`pub const payment_tokenname = "subscription"`), `:24-27`/`:29-32`
(Finite-bound helpers), `:50-93` (fee value fold), `:96-211` (init), `:112-118`/`:120-128`
/`:130-139`/`:141-146`/`:148-149` (init lookups and checks), `:167-197` (output-value fold),
`:199-200` (mint), `:214-220` (terminate), `:218` (burn −1), `:223-312` (extend),
`:241-243`/`:259`/`:267`/`:287-292` (extend internals), `:315-480` (merchant withdraw),
`:330-351`/`:337-339`/`:341-342`/`:371-385`/`:387-397`/`:415-423`/`:424-434`/`:435-436`
(merchant internals incl. `expect claimable_at < current_time` at :431), `:451-478`
(Penalty arm, burn at :467-468), `:483-604` (unsubscribe), `:513-525`/`:520-522`/`:541`/
`:551-559`/`:569-590` (unsubscribe internals incl. `original_subscription_end <=
current_time` at :553 and the `|| !is_active` fork at :555), `:607-686` (subscriber
withdraw), `:644-656`/`:651-653`/`:672-673`/`:675-676` (subscriber-withdraw internals);
`utils.ak:4-42` and `:17-35` (initial-payment validation: start ≥ upper bound, end − start
== num_intervals × interval_length, original end == end, backward installment chain landing
on subscription_start), `:44-103`/`:51`/`:64-74`/`:76-77`/`:79-95` (extension datum);
`types.ak:32-35` (Installment), `:37-44` (PaymentDatum), `:46-49` (PenaltyDatum), `:51-54`
(PaymentValidatorDatum), `:56-63`/`:65-90` (redeemer declaration order); `common/utils.ak:4-6`
(ref→user CIP-68 conversion); `cip68.ak:3-9` (prefixes). The init arm's `is_active?`
(`validation.ak:205`) is not restated in the init prose sentence but is recorded in gap
class 4 ("is_active?, the fee/penalty fields … are all unreachable with it") — recorded, not
silent.

**(b) Gap-census completeness.** The header's claim "Those six classes are the whole body of
all six legs" was tested by independently enumerating every guard of all six legs from the
source: subscriber/service-owner/payment token quantities (6 sites), service token checks
(5 sites), value folds (2), mint/burn reads (5), credential equalities (6 sites), positional
`list.at` lookups (7 sites), own-reference identity (4 sites), ServiceDatum reads (5 sites),
`!is_active` (2), the unsubscribe disjunction (1), installment folds (2), take/drop/length
algebra (2), fee-delta arithmetic (2), subscription_end extension (1), time fences (3),
present-datum requirement (validator :54). Every guard falls in gap classes 1–6; none is
renderable on the locked surface per the CLG-15 table (verified against the style guide and
the CU-061/CU-083/CU-084 records the header cites — each spot-checked real: CU-061 header
:62-63 "the unexposed tx mint field"; CU-083 `.clog:58-69` credential-construction ruling;
CU-084 `.clog:40-41` "repo-wide .clog sweep shows only signer/validity/output relations").
Net acceptance relation stated in CLG-17's required form at LIMITATIONS.md:89 ("net
acceptance strictly STRONGER than the source (every source-accepted context rejected,
nothing source-rejected accepted)") — true: a clauseless entry has no solutions and rejects
every context (LD-D1), a strict superset-rejection of the source's accept set, and it accepts
nothing the source rejects.

**Redeemer dispatch fidelity:** tags follow Aiken declaration order — `types.ak:65-90` gives
Extend=0, MerchantWithdraw=1, Unsubscribe=2, SubscriberWithdraw=3, exactly the artifact's
`extend_tag(0). merchant_withdraw_tag(1). unsubscribe_tag(2). subscriber_withdraw_tag(3).`
(:213-216); the mint redeemer tags get no facts, the CU-061-accepted treatment for the
purpose that has no attested constructor. Redeemer payloads feed only gapped lookups → no
head binds them (CU-019/CU-061 precedent, verified in both records).

**No traversal_bound is correct:** no clause calls `tx_signer/2` (the source authorizes by
tokens, not signatories); an unused bound is a located error — LD-D2 authority text verified
verbatim this session.

**Observation O-1 (cosmetic, non-blocking; header prose only).** Header :63-64 words the
unsubscribe fence as "when the original subscription end is past the tx lower bound". The
source is `original_subscription_end <= current_time` (`validation.ak:553`). Under the
artifact's own "past" usage in the MerchantWithdraw sentence ("every withdrawn installment
is past the tx lower-bound time" for `claimable_at < current_time`, :431), "past" reads as
strictly-before, so the prose says end < lower bound where the source says end ≤ lower bound
— a boundary-equality wording slip in a prose census of a **gapped** leg (nothing is
rendered; the fence is recorded with line cites at LIMITATIONS.md:93). Suggested exact fix
in any future touch: "at or before the tx lower bound". Same class as CU-061 r1's F-6
(loose phrasing, substance disclosed via the citation in the same breath); no verdict impact.

## 4. Surface legality (class 2) — forms **PASS**; the CLG-12 documentation condition **FAILS** (F-1)

Complete form inventory (238-line file; 26 non-`%` lines, everything else is `%` comment):

| Form (artifact line) | Sanction |
|---|---|
| `%` comments only; twelve-token provenance block first (:1-12); technical narrative modelled on FC05 `dispatch.clog:1-4` | CLG-01 ✓ |
| `:- module(cu062_payment_subscription, [payment_spend/1]).` (:189) — unit id lowercase-snake, first directive, one module | LOCK:1, CLG-02 ✓; CU-061 naming convention |
| `:- use_module(cardano_plutus_v3).` (:190) then `:- use_module(payment_validator_datum_v1).` (:191) — LOCK's order; per-contract `*_datum_v1` | LOCK:2-3, CLG-02, CLG-15 last row ✓ |
| `:- plutus(v3).` (:193), `:- export_validator(payment_spend/1).` (:194) — export list and export indicator agree | LOCK:5-6, CLG-03 ✓ |
| **No** `:- traversal_bound/2` — justified at :152-155 | LD-D2 (authority text verified), CLG-13 ✓ — declaring one would have been the located error |
| Four LD-D3 triples `:- predicate(X_tag/1). :- argument(X_tag/1, 1, integer, in). :- determinism(X_tag/1, semidet).` (:200-211) | LD-D3/CLG-12 directive forms ✓; `integer`/`in`/`semidet` published vocabulary (`src/cardalog/syntax.mli:23-36`); CU-037 `.clog:104-115` and CU-061 `.clog:108-116` identical spelling, both ACCEPT. **But the CLG-12-mandated LIMITATIONS note is missing → F-1** |
| `extend_tag(0). merchant_withdraw_tag(1). unsubscribe_tag(2). subscriber_withdraw_tag(3).` (:213-216) — unit facts, integer literals, tags = `types.ak:65-90` declaration order | CLG-08 tag-fact idiom (FC05 `dispatch.clog:17-18`), CLG-17 reject-all ladder ("tag fact kept, no clause selects it", CU-017 model — verified: CU-017's accepted LIMITATIONS:40 records this exact ladder) ✓ |
| No clause for `payment_spend/1`; would-be heads only inside `%` comments (:224-237) | CLG-17 sanctioned reject-all; LD-D1 "no solution rejects" ✓ |
| Banned forms absent from code lines (my sweep of the 26 non-comment lines: no `!`, `->`, `;`, `not/`, `\+`, `once`, `findall`, `forall`, `bagof`, `setof`, `assert`, `retract`, `call/`, `=..`, Mercury `pred …::…`, dossier validator headers, foreign spellings) | CLG-08/11/12/15 ✓ |

**Cross-language leakage:** none. **Naming (CLG-14):** lowercase snake_case throughout;
entry atom `payment_spend` describes the policy and carries no semantics.

**F-1 (blocking, class 2; documentation-only — artifact stays byte-identical).** CLG-12's
closing condition — "No canonical `.clog` uses the directive forms yet (repo grep) — they
are authority-sanctioned supplemental forms, not fixture-attested; **note that in
LIMITATIONS.md when used**" — is not met: CU-062's `LIMITATIONS.md` cardalog section
(:85-97) contains no such note (my grep over the file for `LD-D3|directive|supplemental|CLG-12`
returns zero matches) while the artifact uses twelve LD-D3 directive lines (:200-211). This
is a twice-corrected precedent error: CU-061-cardalog r1's sole blocking finding was exactly
this (dossier `reviews/w1-r1/CU-061-…-cardalog/REVIEW.md` F-1), fixed at CU-061
`LIMITATIONS.md:57`; CU-017-pilot's r1 F-1 forced the same class of note (CU-017
`LIMITATIONS.md:40`); CU-037 carries it at `LIMITATIONS.md:44`. A W7 artifact deviating from
an accepted precedent without recorded justification is a finding (ask's precedent law), and
here the style guide's own text independently mandates it.
**Exact correction:** add one bullet to `LIMITATIONS.md`'s cardalog section, mirroring the
accepted CU-061:57 wording, e.g. — "LD-D3 directive declarations (`:- predicate/1`,
`:- argument/4`, `:- determinism/2`, artifact lines 200-211) used for the four tag
relations: authority-sanctioned supplemental forms that no canonical `.clog` uses yet
(CLG-12); the `integer` type atom is taken from the pre-lock FC05 vocabulary
(`dispatch.clog:7`) — pending-route with the whole artifact."

## 5. Idiomaticity (class 3) — **PASS**

Reads like the campaign's accepted reject-all exemplars: FC05-style narrative header
(CLG-01's model), the locked skeleton in LOCK order, the FC05/CU-017 tag-fact ladder, the
CU-037/CU-061 tag-predicate spelling (verified identical in both accepted artifacts), and
the CU-025/CU-061 clauseless-entry structure with the would-be heads documented in a
trailing comment. Naming per CLG-14 (`cu062_payment_subscription`, `payment_spend/1`,
`*_tag/1`). The prose-only recording of the `"subscription"` constant and CIP-68 prefixes is
disclosed and reasoned (:170-179; LIMITATIONS.md:94) — no orphan facts with no consumer.
Byte hygiene: 13464 bytes, 0 non-ASCII, 0 tabs, 0 CR, no trailing whitespace, final newline
present (my python byte audit). No rewrite suggestions.

## 6. Honesty (class 4) — **PASS**; why no REJECT trigger fires

Every testable claim I probed verified true:

| Claim | Test | Result |
|---|---|---|
| Artifact sha256 `695b664d…` (ask; coverage row) | my `shasum -a 256` | ✓ |
| Source sha256 `af07f756…` (header :6, SOURCE.md:10) | my `shasum -a 256` on the pinned file | ✓ |
| "the locked head schema attests only spending_script (fixture family_vesting_claim.clog:14)" (header :75-76) | LOCK:14 is `spending_script(_TxOutRef,` | ✓ |
| "a would-be minting_script/1, unattested in every canonical .clog (CU-005/CU-037/CU-061 precedent)" (header :76-79) | CU-061 :46-49 same claim, accepted r1/r2; no canonical `.clog` declares a minting purpose constructor | ✓ |
| "no self-policy accessor exists (the CU-083 record)" (header :96-97) | CU-083 `.clog:58-69`: credential construction/equality `Script(hash)` recorded unexpressible | ✓ |
| "the mint field is unexposed (the CU-061 record)" / "the corpus sweep attests only signer/validity/output/redeemer-tag relations (the CU-084 record)" (header :90-93) | CU-061 :62-63; CU-084 `.clog:40-41` ("repo-wide .clog sweep shows only signer/validity/output relations in use") | ✓ |
| "no clause calls tx_signer/2 … an unused bound is a located error (LD-D2, CLG-13)" (header :152-155) | my sweep: code lines contain no relation calls at all; LD-D2 authority text | ✓ |
| "the check route was not run by this lane … controller verifies" (LIMITATIONS.md:95/:97) | consistent with VERIFICATION.md being the controller's gate record; my reproduction matches its exit/state/span | ✓ consistent |
| License disclosure (LIMITATIONS.md:97) | `.corpus-provenance.json` `"license_files": []`; `aiken.toml:5` Apache-2.0; `W7-makeup-selection.md:44` promotion row; `units.jsonl` reason records the user decision | ✓ honest |
| Datum-module spelling disclosure (LIMITATIONS.md:92/:97) | `<datum-type>_v1` convention = CU-061's accepted `multisig_datum_v1`; CLG-15 last row verbatim | ✓ |
| Net acceptance relation (LIMITATIONS.md:89) | clauseless entry ⇒ zero solutions ⇒ rejects all (LD-D1); strictly stronger, correctly stated | ✓ |
| VERIFICATION.md cardalog block (exit 1, state, span `189:39-189:39`) | my own run reproduces exit 1 and the identical span | ✓ except the truncated tail → F-2 |

Nothing is overstated: the artifact claims **no** enforcement anywhere; the one rendered
structure (tag facts) selects nothing; every dropped leg has a specific, line-cited entry.
No fabricated verification data (F-2 is an incomplete transcription of a real, reproduced
run — exit, state and span are exact).

## 7. Parse evidence (class 6) — reproduced; recorded diagnostic truncated (**F-2**)

VERIFICATION.md:44-47 records command (`dune exec cardalog -- check <artifact>`, executed
via `_build/install/default/bin/cardalog`, snapshot copy), **exit 1**, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. My own reproduction (this
session, from `/Users/angerman/Projects/zw3rk/cabol`, no build):

```
$ _build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.clog:189:39-189:39: invalid character '['
EXIT=1
```

- **Reproduction: exact** on exit code (1), diagnostic id (`CLOG-LC2-E-PARSE`), path, and
  span (`189:39-189:39` — column 39 of the module directive is the export-list bracket `[`,
  the same LOCK-identical form the fixture itself is rejected on at `1:33` per
  HARNESS.md:74; that is A6 evidence, not a defect).
- **F-2 (blocking, class 6; documentation-only).** VERIFICATION.md:47 ends the recorded
  diagnostic at `…:189:39-189:39: invalid ` (verified bytewise via `cat -A`: the line ends
  `invalid $`) — the tail **`character '['`** is missing. The campaign's accepted bar is a
  byte-exact diagnostic record: CU-061 r1 §6 passed on "the diagnostic string is
  byte-identical (no truncation — unlike the pilot's F-9 case)". The same truncated string
  also propagated into `coverage.jsonl`'s CU-062-cardalog `diagnostic` field
  (controller-owned; noted, not mine to fix).
  **Exact correction:** complete VERIFICATION.md:47's diagnostic to read `…clog:189:39-189:39:
  invalid character '['` (byte-identical to the reproduced output above), and refresh the
  coverage row's diagnostic copy when the controller next writes it.

## 8. A6 determination — **confirmed**

(a) **Every locked-surface form the artifact uses is authority-sanctioned:** module/2,
use_module/1 ×2, plutus/1, export_validator/1 (LOCK:1-6 skeleton, CLG-02/CLG-03); LD-D3
directive triples with published-vocabulary `integer`/`in`/`semidet`
(`src/cardalog/syntax.mli:23-36`; CU-037/CU-061 accepted spelling); unit integer facts
(CLG-08/CLG-17, FC05:17-18, CU-017 model); no traversal_bound (LD-D2). No invented syntax,
no cross-language leakage (my banned-form sweep, §4). (b) **The parse failure is reproduced
(my run, §7) and logged** (VERIFICATION.md:44-47 records exit/state/span; F-2's truncation
does not negate the logging). The rejection is at the LOCK-identical `module/2` bracket —
the documented pre-lock route behavior (style guide read-first item 1; HARNESS.md:74), never
an unsanctioned construct. `a6_confirmed: true`; the artifact is
**accepted-pending-route** material once F-1/F-2 land.

## 9. Checks run (this session)

1. `shasum -a 256` on the artifact and the pinned source (+ all companions, authorities,
   precedents — recorded in `SHA256SUMS`).
2. Full reads: artifact (238 lines), source of record (149 lines), all five cited library
   modules, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, rubric, style guide, locked fixture,
   FC05 dispatch.clog, FC04 port.clog (head), Phase 8 authority (LD-D1..D4 extraction),
   HARNESS.md (cardalog sections), W7-makeup-selection.md (row 44), CU-061/CU-037/CU-017
   precedent files.
3. `_build/install/default/bin/cardalog check <artifact>` from the repo root — exit 1,
   `CLOG-LC2-E-PARSE … 189:39-189:39: invalid character '['` (§7).
4. Line-citation audit of ~45 header cites against the pinned source (§3a).
5. Independent guard enumeration of all six source legs vs the six gap classes (§3b).
6. Tag-order check against `types.ak:56-63/:65-90` (§3).
7. Banned-form sweep over the 26 non-comment lines (§4).
8. Byte hygiene: python byte audit — 13464 bytes, 0 non-ASCII, 0 tabs, 0 CR, 0 trailing
   whitespace, final newline (§5). (An earlier BSD-grep attempt at the non-ASCII/tab check
   was invalid on macOS and was redone in python; the python result is authoritative.)
9. Ledger reads (read-only): `units.jsonl` CC-0062, `coverage.jsonl` CU-062-cardalog row,
   `review-log.jsonl` (zero CU-062 entries), `.corpus-provenance.json`, `aiken.toml`.
10. Lane-id census over all campaign `.clog` headers (W7 form consistent).
11. CLG-12-note census: CU-061 LIMITATIONS:57 ✓, CU-037 LIMITATIONS:44 ✓, CU-017
    LIMITATIONS:40 ✓, CU-062 LIMITATIONS — **absent** (F-1).

## 10. What I did NOT check

- **The other four language artifacts of this unit** (`.cabol`, `.pascard`, `.abas`,
  `.karda`) — out of scope for this cell; their postures enter only as the §2 controller
  reconciliation advisory.
- **Route behavior beyond the single `check` invocation** the ask names (no `plan`/`compile`
  routes, no other CLI) and no rebuild: `_build/install/default/bin/cardalog` was used as
  found (symlink dated Sep 29 04:26); staleness of the binary relative to `src/` was not
  assessed and no build was attempted (ask's law).
- **Whether `payment_validator_datum_v1` resolves** against an installed schema-product
  set — no resolvable product exists at the base commit (CLG-15 last row); the disclosure
  (LIMITATIONS.md:92) is the audited fact, and I could not and did not verify a product.
- **The translator's self-report** — not in the repo, not requested, not reconstructed
  (plan §9). The campaign ledgers and companions were read only, never written.
- **Semantic execution of the artifact or source** — the source is corpus code (never
  executed); the artifact has no clauses to execute and the route is parse-only anyway.
- **`git` state beyond read-only inspection** — no adds, commits, or branch operations.

## 11. Verdict summary

| Class | Result |
|---|---|
| 1 Fidelity | **PASS** (O-1 cosmetic prose note) |
| 2 Surface legality | **FAIL — F-1** (CLG-12 LIMITATIONS note missing; documentation-only) |
| 3 Idiomaticity | **PASS** |
| 4 Honesty | **PASS** |
| 5 License/provenance | **PASS** (+ controller reconciliation advisory) |
| 6 Parse evidence | **FAIL — F-2** (recorded diagnostic truncated; documentation-only) |

**REVISE** — round 1 of ≤2. Corrections (both in the companions; the `.clog` stays
byte-identical): (F-1) add the CLG-12 LD-D3 supplemental-forms note to LIMITATIONS.md's
cardalog section per §4's exact wording; (F-2) complete VERIFICATION.md:47's diagnostic to
`…invalid character '['` per §7. With both applied, this cell is ACCEPT material with
`a6_confirmed: true` → `accepted-pending-route` (the pre-lock route rejects at the
LOCK-identical module bracket; A6 evidence, not a defect).
