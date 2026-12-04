# Senior review (W7 round 2 — FINAL) — CU-062-payment-subscription × cardalog

**VERDICT: ACCEPT** — **a6_confirmed: true** → recorded state
**accepted-pending-route** (the pre-lock `check` route rejects the LOCK-identical
module bracket; reproduced below — A6 evidence, not a defect). Round 2 of ≤2 per
L-5; this verdict is FINAL for the campaign.

Both round-1 corrections landed on the companions and the `.clog` artifact stayed
byte-identical as round 1 mandated (sha256 below = r1's recorded value = the ask's
expected value). Scored **afresh** under all six rubric classes with fresh eyes:
classes 1 (fidelity), 2 (surface legality), 3 (idiomaticity), 4 (honesty),
5 (license/provenance), 6 (parse evidence) all **PASS** on my own re-derivation.
No class-4 REJECT trigger: every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md
claim I probed verified true against the pinned source tree, the ledgers, the
authorities and my own gate run; nothing overstated, nothing fabricated. Two
non-blocking advisories are recorded (controller-owned ledger copy; carried prose
wording), neither of which is a defect of this artifact.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.clog`
  — 238 lines / 13464 bytes (my python byte audit), sha256
  `695b664dc994b68392f9bc04728dfb6da56aa6fb3c05d669712a6bae009e7a48` (my
  `shasum -a 256`) = the ask's expected hash = r1's recorded hash = `coverage.jsonl`
  CU-062-cardalog `artifact_sha256` (read-only). Read in full this session.
- **Source of record:** `…/repositories/Anastasia-Labs/payment-subscription/b3bbba982d20/validators/payment-multi-validator.ak`
  — 149 lines, read **in full** this session; sha256
  `af07f756dcfe0f4ff3714eb3175421bcc70d40c27af49e71ad42dd031aacdd15` (my run) =
  the ask's expected value = artifact header :6 = SOURCE.md:10. All five library
  modules the header declares as part of the policy were also read **in full**:
  `lib/payment-subscription/payment-multi-validator/validation.ak` (686 lines),
  `lib/payment-subscription/payment-multi-validator/utils.ak` (103),
  `lib/payment-subscription/common/types.ak` (124),
  `lib/payment-subscription/common/utils.ak` (18),
  `lib/payment-subscription/common/cip68.ak` (10).
- **Companions audited (none credited as proof):** `SOURCE.md` (47 lines),
  `LIMITATIONS.md` (99 lines), `VERIFICATION.md` (48 lines) — all read in full;
  every testable claim re-derived from the artifact, the pinned tree, the style
  authorities, the ledgers (read-only) and my own gate run.
- **Corpus handling:** read and hashed only, **never executed**; nothing written
  inside the corpus root.

## Reviewer identity

- Model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth-substitution
  direction recorded in CLAUDE.md (after the Kimi allowance was exhausted); review
  date 2026-09-30 per the ask. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (= ask = artifact header :9 =
  `coverage.jsonl` `baseline_pin`). Campaign plan T-21/L-5; W7 review round 2
  (makeup wave, T-28 resolution) — **FINAL** round.
- Reviewer is **not** the author (plan I-6, L-5). The translator's self-report is
  not in the repo and was not requested or reconstructed (bias control, plan §9);
  SOURCE.md and LIMITATIONS.md were treated as controller-assembled claims and
  audited, never credited.
- **Writes:** only this dossier directory (`…/reviews/w7-r2/CU-062-payment-subscription-cardalog/`:
  `REVIEW.md`, `SHA256SUMS`). No campaign ledger (`campaign.lock.json`,
  `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`,
  `STATUS.md`) was created, modified or staged — all read only (the ledgers live
  at `corpus-idiomatic/cardano-2026-08-29/`, located this session). No `src/`,
  `test/`, `Makefile`, `examples/` (other than reading), `FAMILY-CONTRACT-COVERAGE.md`,
  `LANGUAGE-READINESS.md`, migration dossier or `locked-surface-migration-2026-09-14/`
  file was touched. **No `dune build`, no `make`**; the gate used the pre-existing
  installed binary `_build/install/default/bin/cardalog` as found.

## 0. Round-1 corrections — verification on current bytes

| r1 finding | Verification | Result |
|---|---|---|
| **F-1** (class 2): CLG-12-mandated LIMITATIONS note for the LD-D3 supplemental directive forms missing; exact correction = one bullet mirroring accepted CU-061:57 | `LIMITATIONS.md:95` now reads, verbatim: "LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact lines 200-211) used for the four tag relations: authority-sanctioned supplemental forms that no canonical `.clog` uses yet (CLG-12); the `integer` type atom is taken from the pre-lock FC05 vocabulary (`dispatch.clog:7`) — pending-route with the whole artifact." — word-for-word the r1 §4 prescribed wording, and it mirrors `CU-061-aiken-upgradable-multisig/LIMITATIONS.md:57` (accepted r1/r2; I diffed the two lines this session: identical modulo "three"→"four" tag relations and "artifact:108-116"→"artifact lines 200-211", both accurate for this artifact — I verified the LD-D3 block spans :200-211 with four relations). The vocabulary citation is real: FC05 `dispatch.clog:7` is `pred claim_tag(integer::in) is semidet.` | **applied-exactly** |
| **F-2** (class 6): VERIFICATION.md:47's recorded first diagnostic truncated before the offending token; exact correction = complete it to `…clog:189:39-189:39: invalid character '['` | `VERIFICATION.md:47` now reads: "diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.clog:189:39-189:39: invalid character '['" — the previously missing tail `character '['` is present; diagnostic id `CLOG-LC2-E-PARSE`, span `189:39-189:39` and offending token now byte-match my own reproduction's corresponding parts (§6 below), with `exit: 1` (:45) and `mechanical state: parse-rejected-route-prelock` (:46) unchanged. Deviation from r1's parenthetical "byte-identical to the reproduced output": the path prefix is the **relative** form (`examples/…`) where my reproduced run (absolute path per the ask) and `coverage.jsonl`'s copy print the absolute form — exactly what the tool prints when invoked from the repo root with a relative argument, so it is a legitimate transcription of the same gate outcome; no gate fact (id/span/token/exit/state) is misstated. Cosmetic; not blocking. | **applied-with-deviation** (tail completed exactly; path prefix relative) |

The `.clog` artifact itself: byte-identical to r1 (hash equality above), as r1
mandated ("documentation-only — the artifact stays byte-identical"). Both r1
corrections were companion-only, as prescribed.

## 1. Authorities used (read this session)

| Authority | Role |
|---|---|
| `test/family/locked_fc01/family_vesting_claim.clog` (LOCK, 20 lines, read in full; sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` = the style guide's recomputed value, my run) | locked fixture: skeleton (:1-7), `spending_script` head schema (:14-15), body relations (:18-20) |
| `sections/cardalog.md` (CLG-01…CLG-19, read in full) | style rule ids cited below |
| `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (§cardalog LD-D1–LD-D4; text extracted and quoted this session) | LD-D1 "maps a solution to acceptance and no solution to rejection"; LD-D2 "Unknown, duplicate, unused, or contradictory bounds are located errors"; LD-D3 "Use Prolog-shaped directives. Do not import Mercury declaration syntax. `in` and `out` describe argument instantiation. `det`, `semidet`, `multi`, and `nondet` describe result count" with the exact `:- predicate/1`/`:- argument/4`/`:- determinism/2` example; "no Mercury declaration grammar remains" |
| `REVIEW-RUBRIC.md` (read in full) | six classes, verdict rules, §5 surface-baseline caveat |
| `HARNESS.md` (:25 route table, :42, :74 baseline) | `dune exec cardalog -- check <file>` is the route; baseline: the locked fixture itself exits 1 `CLOG-LC2-E-PARSE … 1:33 invalid character '['` |
| Canonical example | `FC05-vault-claim-cancel/cardalog/dispatch.clog` read in full (Mercury `pred` declarations :5-15 — the pre-lock spelling the artifact correctly avoids; tag facts :17-18; dispatch :20-23; `integer` type atom :7) |
| Accepted precedents (read) | CU-061 `.clog` :105-120 (identical directive/fact spelling; r1/r2 ACCEPT), CU-061 `LIMITATIONS.md:57` (CLG-12 note), CU-037 `LIMITATIONS.md:44` (CLG-12 note), CU-017 `LIMITATIONS.md:40/:42` (tag-fact ladder / no-clause-selects) |
| Product vocabulary (read-only) | `src/cardalog/syntax.mli:23-36`: `type_name = Integer | String | Named`, `mode = In | Out`, `determinism = Det | Semidet | Multi | Nondet` — `integer`, `in`, `semidet` are published vocabulary |
| Campaign records (read-only) | `corpus-idiomatic/cardano-2026-08-29/`: `units.jsonl` CC-0062 row (row_number 62, Apache-2.0, promotion reason), `coverage.jsonl` CU-062-cardalog row, `review-log.jsonl` :868-872 (r1 verdicts; no r2 CU-062-cardalog entry — hence `reviewer: queued` remains correct this round), `waves/W7-makeup-selection.md:44` (promotion row, via the campaign dir copy) |

## 2. License / provenance (class 5) — **PASS**

**A1 header block: complete and correctly ordered.** Artifact :1-12 carry the
twelve template tokens in the CU-061-accepted order: `unit-id` (1), `corpus-row`
(2), `source-repo` (3), `source-commit` (4), `source-path` (5), `source-sha256`
(6), `license` (7), `purpose` (8), `base-commit` (9), `date` (10), `lane` (11),
`reviewer` (12). Comments are `%`-only, one per line, provenance block first
(CLG-01). Every value verified:

| Field | Artifact | Verified against | Result |
|---|---|---|---|
| unit-id | `CU-062-payment-subscription` | ask; directory name; coverage row `unit_id` | ✓ |
| corpus-row | `CC-0062` | ask; `units.jsonl` row_number 62 | ✓ |
| source-repo/-commit/-path | `Anastasia-Labs/payment-subscription` / `b3bbba98…e47` / `validators/payment-multi-validator.ak` | ask; `.corpus-provenance.json` `commit_sha` (my read); file exists at that path under the pin | ✓ |
| source-sha256 | `af07f756…dd15` | my `shasum -a 256` | ✓ |
| license | `Apache-2.0` | ask's corpus row; `units.jsonl` license; W7 user-ruling promotion (below) | ✓ disclosure honest |
| purpose | `minting+spending` | source `:14-46` mint **and** `:48-144` spend — genuinely dual-purpose; A9 preserved, never swapped; header :72-80 records the dual purpose and the mint-side disposition | ✓ |
| base-commit | `2c2700dcc…c36f` | ask; coverage row `baseline_pin` | ✓ |
| date | `2026-09-30` | ask; SOURCE.md:13; VERIFICATION.md:3 | ✓ |
| lane | `w7-cu-0062-cardalog` | coverage row `lane`; CLG-19.2 unit-based form | ✓ |
| reviewer | `queued (a senior review is pending; you never self-accept)` | `review-log.jsonl` has r1 entries only, no r2 CU-062-cardalog entry (my grep) — `queued`+prose is the correct value for an unaccepted artifact this round per the ask; no self-acceptance (CLG-19.1) | ✓ |

**W7 license caveat (judged as disclosure, per the ask):** the corpus license
record is empty — I verified `.corpus-provenance.json` has `"license_files": []`
and `commit_sha` = the pin (my read); `units.jsonl`'s CC-0062 reason records
"corpus licenses/Anastasia-Labs/payment-subscription/ record empty and pinned
snapshot b3bbba98 has no root LICENSE file … only aiken.toml self-declares
Apache-2.0 … PROMOTED 2026-09-23: explicit user license decision";
`W7-makeup-selection.md:44` carries the promotion row. `LIMITATIONS.md:98`
discloses exactly this ("the pinned tree's corpus provenance record is empty
(license_files: [] in .corpus-provenance.json); Apache-2.0 is the controller's
W7 user-ruling value recorded verbatim … a promotion disclosure, not a
source-tree fact"). `aiken.toml:5` `license = "Apache-2.0"` corroborates (my
read). The underlying license question was settled by the user and is out of
scope; the disclosure is accurate and honest. A8 not triggered.

**A7:** pure `.clog`; no host-language code, no embedded UPLC, no pseudo-imports
— the two `use_module/1` names follow LOCK:2-3's pattern (`cardano_plutus_v3` +
per-contract `*_datum_v1`, CLG-15 last row); LIMITATIONS.md:92 and artifact
:164-168 disclose the not-yet-resolvable datum-module status.

**Controller reconciliation advisory (not a per-cell defect, per the ask):** the
unit's five languages tell divergent subject stories (cabol minting entry per
LD-C3; pascard spend arm; adabasic spending-only; karda declares both endpoints;
cardalog exports a clauseless spending entry with the mint legs recorded as the
no-constructor gap). CLG-18/PAS-20-style unit-level consistency is
controller-owned; each lane disclosed its own choice, and the cardalog choice is
the CU-061-accepted treatment for this exact surface situation.

## 3. Fidelity (class 1) — **PASS**

The artifact is a **whole-policy reject-all** translation (CLG-17(b)): four tag
facts, no selecting clause, clauseless exported entry `payment_spend/1`. Fidelity
therefore rests on (a) the completeness and accuracy of the header's gap census
against the source and (b) the LIMITATIONS record — both audited in full afresh.

**(a) Line-citation audit.** I re-derived every source cite in the header against
the pinned tree (source + all five library modules read in full this session);
every one I checked is accurate, including: `payment-multi-validator.ak:13`
(parameters), `:14-46` (mint), `:44` (TerminateSubscription), `:48-144` (spend),
`:54` (expect Some), `:146-148` (else fail); `validation.ak:22`
(`pub const payment_tokenname = "subscription"`), `:24-27`/`:29-32` (Finite-bound
helpers — `expect Finite(u)` at :25, `expect Finite(l)` at :30), `:50-93` (fee
value fold), `:96-211` (init), `:109-127` (index lookups), `:112-118` (payment
output + Payment decode), `:120-128` (service ref input + ServiceDatum),
`:130-139` (ref→user conversion + quantity 1), `:134-146` (subscriber/service
token checks), `:148-149` (Script(own_policy)), `:150` (upper-bound estimate),
`:167-197` (output-value fold), `:199-200` (mint exactly one), `:205`
(`is_active?`), `:214-220` (terminate; burn −1 at :218), `:223-312` (extend),
`:236-266`/`:241`/`:242-243`/`:259`/`:287-292` (extend internals), `:310`
(Penalty→False), `:315-480` (merchant withdraw), `:330-351`/`:337-339`/
`:341-342`/`:371-385`/`:387-397`/`:396-397`/`:399-411`/`:415-423`/`:424-434`/
`:431` (`expect claimable_at < current_time`) /`:435-436` (merchant internals),
`:451-478` (Penalty arm; burn at :467-468), `:483-604` (unsubscribe),
`:507-541`/`:513-525`/`:520-522`/`:541`/`:543-549`/`:551`/`:553`
(`original_subscription_end <= current_time`)/`:555` (the `||` fork)/`:556-559`
(mint read)/`:569-574`/`:578-579`/`:585-590` (penalty output ≥ penalty_fee),
`:602` (Penalty→False), `:607-686` (subscriber withdraw), `:640-665`/`:644-656`/
`:651-653`/`:672-673` (`!service_datum.is_active`)/`:675-676` (burn);
`utils.ak:4-42` (initial-payment validation: `subscription_start >=
current_time_estimate` at :17, `end - start == num_intervals * interval_length`
at :18-19, `original_end == end` at :20, backward installment chain :21-35 landing
on `subscription_start`), `:44-103` (extension datum: `input_sane` :51,
end extension :64-74, `additional_amount >= additional_intervals * service_fee`
:76-77, appended chain :79-95); `types.ak:32-35` (Installment), `:37-44`
(PaymentDatum fields in the artifact's would-be-head order), `:46-49`
(PenaltyDatum), `:51-54` (PaymentValidatorDatum), `:56-63` (MintPayment;
`InitSubscripton` sic at :57 — header :24 preserves the spelling), `:65-90`
(SpendPayment); `common/utils.ak:4-6` (ref→user over cip68); `cip68.ak:3-9`
(prefixes). The init arm's `is_active?` (:205) is recorded in gap class 4 —
recorded, not silent.

**(b) Gap-census completeness.** The header's claim "Those six classes are the
whole body of all six legs" (:126-127) was tested by independently enumerating
every guard of all six legs from the source: subscriber/service-owner/payment
token quantities (7 sites), service token checks (5), value folds (2), mint/burn
reads (5), credential equalities (6), positional `list.at` lookups (7 sites),
own-reference identity (4), ServiceDatum reads (5), `!is_active` (2), the
unsubscribe disjunction (1), installment folds (2), take/drop/length algebra (2),
fee-delta arithmetic (2), subscription_end extension (1), time fences (3),
present-datum requirement (validator :54). Every guard falls in gap classes 1-6;
none is renderable on the locked surface per the CLG-15 table (quantity/value
relations, credential construction/equality, indexed access, redeemer-payload
heads, datum-carried list enumeration/arithmetic — all unattested or excluded).
The header's precedent citations are real: CU-061 (accepted artifact :105-120 and
LIMITATIONS:57, my reads), CU-037 (`LIMITATIONS.md:44`, my read), CU-017
(`LIMITATIONS.md:40/:42`, my read), CU-083/CU-084 as cited by r1 (not re-opened
this session; the claims they support are independently corroborated by the
CLG-15 table and my canonical-file grep below). Net acceptance relation stated
in CLG-17's required form at LIMITATIONS.md:89 ("net acceptance strictly
STRONGER than the source (every source-accepted context rejected, nothing
source-rejected accepted)") — true: a clauseless entry has zero solutions and
rejects every context (LD-D1 authority text verified this session), a strict
superset-rejection of the source's accept set.

**Redeemer dispatch fidelity:** tags follow Aiken declaration order —
`types.ak:65-90` gives Extend=0, MerchantWithdraw=1, Unsubscribe=2,
SubscriberWithdraw=3, exactly the artifact's `extend_tag(0).
merchant_withdraw_tag(1). unsubscribe_tag(2). subscriber_withdraw_tag(3).`
(:213-216); the mint redeemer tags (InitSubscripton=0, TerminateSubscription=1,
`types.ak:56-63`) get no facts — the CU-061-accepted treatment for the purpose
that has no attested constructor (header :143-149). The header's "no canonical
`.clog` declares a minting purpose constructor" claim (:76-79) verifies by my
grep: zero hits for `minting_script|minting(` across all 15
`examples/family/contracts/*/cardalog/*.clog`.

**No traversal_bound is correct:** no clause calls `tx_signer/2` or any relation
(the source authorizes by tokens, not signatories — validation.ak has no
signatory check anywhere in my full read); an unused bound is a located error —
LD-D2 authority text verified verbatim this session; header :152-155 says exactly
this.

**O-1 (carried from r1, cosmetic, non-blocking; header prose only).** Header
:63-64 words the unsubscribe fence as "when the original subscription end is past
the tx lower bound"; the source is `original_subscription_end <= current_time`
(validation.ak:553). Under the header's own "past" usage for the strictly-<
merchant fence (:58, source :431), the prose says end < lower bound where the
source says end ≤. A boundary-equality wording slip in a prose census of a
**gapped** leg (nothing rendered; the fence is recorded with line cites at
LIMITATIONS.md:93, and the karda sibling section states the operator exactly).
Unchanged because the artifact is byte-identical by design; r1 judged it
non-blocking and prescribed no correction; I concur — no policy is misrendered
because no clause exists.

## 4. Surface legality (class 2) — **PASS** (r1 F-1 now fixed)

Complete form inventory (238-line file; 21 non-comment code lines — my sweep;
213 `%` comment lines; 4 blank):

| Form (artifact line) | Sanction |
|---|---|
| `%` comments only; twelve-token provenance block first (:1-12); narrative modelled on FC05 `dispatch.clog:1-4` | CLG-01 ✓ |
| `:- module(cu062_payment_subscription, [payment_spend/1]).` (:189) — unit snake name, first directive, one module | LOCK:1, CLG-02 ✓ |
| `:- use_module(cardano_plutus_v3).` (:190) then `:- use_module(payment_validator_datum_v1).` (:191) — LOCK's order; per-contract `*_datum_v1` | LOCK:2-3, CLG-02, CLG-15 last row ✓ |
| `:- plutus(v3).` (:193), `:- export_validator(payment_spend/1).` (:194) — export list and export indicator agree | LOCK:5-6, CLG-03 ✓ |
| **No** `:- traversal_bound/2` — justified at :152-155 | LD-D2 (authority text verified this session), CLG-13 ✓ — declaring one would have been the located error |
| Twelve LD-D3 lines `:- predicate(X_tag/1). :- argument(X_tag/1, 1, integer, in). :- determinism(X_tag/1, semidet).` ×4 (:200-211) | LD-D3/CLG-12 directive forms ✓ (authority example matches shape); `integer`/`in`/`semidet` published vocabulary (`src/cardalog/syntax.mli:23-36`, my read); spelling identical to accepted CU-061 `.clog:108-116` (my read) and CU-037; **CLG-12's LIMITATIONS note now present** (LIMITATIONS.md:95 — the F-1 fix) ✓ |
| `extend_tag(0). merchant_withdraw_tag(1). unsubscribe_tag(2). subscriber_withdraw_tag(3).` (:213-216) — unit integer facts | CLG-08 tag-fact idiom (FC05 `dispatch.clog:17-18`), CLG-17 reject-all ladder (CU-017 model, `LIMITATIONS.md:42`) ✓ |
| No clause for `payment_spend/1`; would-be heads only inside `%` comments (:224-237) using the LOCK-attested `spending_script(_TxOutRef, just(...))` shape | CLG-17 sanctioned reject-all; LD-D1 ✓ |

Banned-form sweep (my python run over the 21 code lines): no `!`, `->`, `;`,
`not(`, `\+`, `once`, `findall`, `forall`, `bagof`, `setof`, `assert`,
`retract`, `call(`, `=..`, Mercury `pred `/`::`/` is ` grammar, dossier
validator headers, or foreign spellings — clean (CLG-08/11/12/15; the authority's
"no Mercury declaration grammar remains" invariant). **Cross-language leakage:**
none. **Naming (CLG-14):** lowercase snake_case throughout; entry atom
`payment_spend` describes the policy and carries no semantics.

**W7 wave-relevant disclosures (judged per the ask):** the license-ruling
promotion is disclosed (§2); no library-module or subject-selection ruling
applies to this cell beyond the dual-purpose purpose record, which is disclosed
(header :72-80, SOURCE.md:42-46).

## 5. Idiomaticity (class 3) — **PASS**

Reads like the campaign's accepted reject-all exemplars: FC05-style narrative
header (CLG-01's model), the locked skeleton in LOCK order, the FC05/CU-017
tag-fact ladder, the CU-037/CU-061 tag-predicate spelling (verified identical to
CU-061's accepted artifact this session), and the CU-025/CU-061 clauseless-entry
structure with would-be heads documented in a trailing comment. Naming per CLG-14.
The prose-only recording of the `"subscription"` constant and CIP-68 prefixes is
disclosed and reasoned (:170-179; LIMITATIONS.md:94) — no orphan facts with no
consumer. Byte hygiene (my python audit): 13464 bytes, 0 non-ASCII, 0 tabs, 0 CR,
0 trailing whitespace, final newline present. No rewrite suggestions.

## 6. Honesty (class 4) — **PASS**; no REJECT trigger

Every testable claim I probed verified true:

| Claim | Test | Result |
|---|---|---|
| Artifact sha256 `695b664d…` | my `shasum -a 256` | ✓ |
| Source sha256 `af07f756…` (header :6, SOURCE.md:10) | my `shasum -a 256` on the pinned file | ✓ |
| "the locked head schema attests only spending_script (fixture :14)" (header :75-76) | LOCK:14 is `spending_script(_TxOutRef,` | ✓ |
| "a would-be minting_script/1, unattested in every canonical .clog" (header :76-79) | my grep over all 15 `examples/family/contracts/*/cardalog/*.clog`: zero hits for `minting_script\|minting(` | ✓ |
| Header line-census (~45 cites) | my full reads of the source and all five library modules (§3a) | ✓ |
| Tag order = declaration order (header :143-146) | `types.ak:65-90` (my read) | ✓ |
| "no clause calls tx_signer/2 … an unused bound is a located error (LD-D2, CLG-13)" (header :152-155) | my code-line sweep (no relation calls at all); LD-D2 authority text | ✓ |
| Net acceptance strictly stronger (LIMITATIONS.md:89) | clauseless entry ⇒ zero solutions ⇒ rejects all (LD-D1); accepts nothing the source rejects | ✓ |
| License disclosure (LIMITATIONS.md:98) | `.corpus-provenance.json` `"license_files": []`; `aiken.toml:5`; `units.jsonl` reason; `W7-makeup-selection.md:44` | ✓ honest |
| Datum-module spelling disclosure (LIMITATIONS.md:92/:98) | `<datum-type>_v1` convention = CU-061's accepted `multisig_datum_v1`; CLG-15 last row | ✓ |
| VERIFICATION.md cardalog block (exit 1, state, span `189:39-189:39`) | my own run reproduces all three exactly | ✓ |
| New LIMITATIONS.md:95 note's vocabulary claim | FC05 `dispatch.clog:7` carries `integer` | ✓ |

Nothing is overstated: the artifact claims **no** enforcement anywhere; the one
rendered structure (tag facts) selects nothing; every dropped leg has a specific,
line-cited entry. No fabricated verification data — the F-2 revision's remaining
quirk (relative path prefix in the recorded diagnostic) misstates no gate fact;
id/span/token/exit/state are exact against my own reproduction.

## 7. Parse evidence (class 6) — reproduced; recorded diagnostic now complete (r1 F-2 fixed)

VERIFICATION.md:42-47 records command (`dune exec cardalog -- check <artifact>`,
executed via `_build/install/default/bin/cardalog`, snapshot copy), **exit 1**,
mechanical state `parse-rejected-route-prelock`, and the first diagnostic line —
now complete through the offending token. My own reproduction (this session, from
`/Users/angerman/Projects/zw3rk/cabol`, no build, binary used as found):

```
$ _build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.clog:189:39-189:39: invalid character '['
EXIT=1
```

- **Reproduction: exact** on exit code (1), diagnostic id (`CLOG-LC2-E-PARSE`),
  span (`189:39-189:39`), and offending token (`invalid character '['` — the
  module directive's export-list bracket at column 39, the same LOCK-identical
  form the fixture itself is rejected on at `1:33` per HARNESS.md:74; A6
  evidence, not a defect). The recorded copy differs only in the path prefix
  (relative `examples/…` vs my absolute invocation) — the tool echoes the path as
  given, so both are faithful records of the same gate outcome; noted as the F-2
  deviation in §0, cosmetic, non-blocking.
- **Advisory (controller-owned, non-blocking):** `coverage.jsonl`'s CU-062-cardalog
  `diagnostic` field still carries r1's truncated copy (ends at `invalid `,
  absolute-path form) even though the row has since been rewritten post-r1
  (`review: "REVISE (W7 round 1)"`, `reviewer: glm-5.3/w7-r1/…`). r1's correction
  anticipated this ("refresh the coverage row's diagnostic copy when the
  controller next writes it"); the row's exit/state/span/sha fields are all
  correct, so no gate fact is false — only the tail token text is stale. Ledgers
  are outside my write scope; flagged for the controller.

## 8. A6 determination — **confirmed**

(a) **Every locked-surface form the artifact uses is authority-sanctioned:**
module/2, use_module/1 ×2, plutus/1, export_validator/1 (LOCK:1-6 skeleton,
CLG-02/CLG-03); LD-D3 directive triples with published-vocabulary
`integer`/`in`/`semidet` (Phase 8 authority text + `src/cardalog/syntax.mli:23-36`
+ CU-037/CU-061 accepted spelling — all verified this session); unit integer
facts (CLG-08/CLG-17, FC05:17-18, CU-017 model); no traversal_bound (LD-D2). No
invented syntax, no cross-language leakage (my banned-form sweep, §4). (b) **The
parse failure is reproduced (my run, §7) and logged** (VERIFICATION.md:42-47;
the completed diagnostic is now byte-faithful in all gate facts). The rejection
is at the LOCK-identical `module/2` bracket — the documented pre-lock route
behavior (style guide read-first item 1; HARNESS.md:74), never an unsanctioned
construct. `a6_confirmed: true` → **accepted-pending-route**.

## 9. Checks run (this session)

1. `shasum -a 256` on the artifact and the pinned source (+ all companions,
   authorities, precedents, library modules — recorded in `SHA256SUMS`).
2. Full reads: artifact (238 lines), source of record (149 lines), all five
   cited library modules (686/103/124/18/10 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, rubric, style guide, locked fixture, FC05 dispatch.clog,
   Phase 8 authority (LD-D1..LD-D4 extraction), HARNESS.md (cardalog lines),
   r1 REVIEW.md, CU-061 `.clog` + `LIMITATIONS.md`, CU-037/CU-017
   `LIMITATIONS.md` spot-checks.
3. `_build/install/default/bin/cardalog check <artifact>` from the repo root —
   exit 1, `CLOG-LC2-E-PARSE … :189:39-189:39: invalid character '['` (§7).
4. Round-1 correction verification on current bytes (§0), including a wording
   diff of LIMITATIONS.md:95 against CU-061:57.
5. Line-citation audit of the header's source cites against my full reads (§3a).
6. Independent guard enumeration of all six source legs vs the six gap classes (§3b).
7. Tag-order check against `types.ak:65-90` and `:56-63` (§3).
8. Banned-form sweep over the 21 code lines + byte hygiene (python; §4/§5).
9. Canonical-minting-constructor grep over all 15 `examples/family/contracts/*/cardalog/*.clog` (§3).
10. Ledger reads (read-only; located at `corpus-idiomatic/cardano-2026-08-29/`):
    `units.jsonl` CC-0062, `coverage.jsonl` CU-062-cardalog row, `review-log.jsonl`
    (r1 entries :868-872; no r2 CU-062-cardalog entry), `W7-makeup-selection.md:44`,
    `.corpus-provenance.json`, `aiken.toml`.

## 10. What I did NOT check

- **The other four language artifacts of this unit** (`.cabol`, `.pascard`,
  `.abas`, `.karda`) — out of scope for this cell; their postures enter only as
  the §2 controller reconciliation advisory.
- **Route behavior beyond the single `check` invocation** the ask names (no
  `plan`/`compile` routes, no other CLI) and no rebuild: the installed binary
  was used as found; staleness relative to `src/` was not assessed and no build
  was attempted (ask's law).
- **Whether `payment_validator_datum_v1` resolves** against an installed
  schema-product set — no resolvable product exists at the base commit (CLG-15
  last row); the disclosure (LIMITATIONS.md:92) is the audited fact, and I could
  not and did not verify a product.
- **CU-083/CU-084/CU-025 precedent files** — cited by the header and by r1; not
  re-opened this session. The claims they support are independently corroborated
  (CLG-15 table, my canonical-file grep, CU-061/CU-037/CU-017 reads). Noted as
  not re-verified, not as verified.
- **The translator's self-report** — not in the repo, not requested, not
  reconstructed (plan §9). The campaign ledgers and companions were read only,
  never written.
- **Semantic execution of the artifact or source** — the source is corpus code
  (never executed); the artifact has no clauses to execute and the route is
  parse-only anyway.
- **`git` state beyond read-only inspection** — no adds, commits, or branch
  operations. No `dune build`, no `make`.

## 11. Verdict summary

| Class | Result |
|---|---|
| 1 Fidelity | **PASS** (O-1 carried, cosmetic prose note) |
| 2 Surface legality | **PASS** (r1 F-1 fixed — applied-exactly) |
| 3 Idiomaticity | **PASS** |
| 4 Honesty | **PASS** |
| 5 License/provenance | **PASS** (+ controller reconciliation advisory) |
| 6 Parse evidence | **PASS** (r1 F-2 fixed — applied-with-deviation, cosmetic; + controller-owned coverage-copy advisory) |

**ACCEPT — FINAL (round 2 of ≤2, L-5).** `a6_confirmed: true` → recorded state
**accepted-pending-route**: every locked-surface form is authority-sanctioned and
the pre-lock route's rejection at the LOCK-identical module bracket is reproduced
and logged. The controller records the verdict per A11/A12 (ledger writes are
outside this reviewer's scope).
