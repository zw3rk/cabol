# Language readiness matrix (living)

> **RESIDUAL-CLOSURE R4 census classes and corpus closure (2026-10-13,
> merged; close pending):** six census-class lanes merged; the 20 register
> entries have final numbers (merge order). Gained per language:
> cabol: CBL-42 `count-mint-assets-under-policy`; CBL-43 keyed datum-map
> probes (`map-value-of-key`, `map-contains-key`, `map-entry-count`,
> `data-as-integer`, `data-as-bytestring`); CBL-44 `count-tx-reference-inputs` and
> `-at-script`; CBL-45 positional-I/O posture (runtime-indexed value reads
> already carried); CBL-46 `count-tx-inputs` and `count-tx-outputs`; CBL-47
> byte FUNCTION catalogue recorded (already carried).
> pascard: PAS-27 `Context.Tx.MintsAssetExactly`; PAS-28 positional posture;
> PAS-29 byte-op class named (amends PAS-15(11)).
> adabasic: ABA-37 `MINTS_ASSET_EXACTLY`; ABA-38 positional posture; ABA-39
> byte-op row (amends ABA-20).
> karda: KRD-30 mint census views `tx[`mint;`count_at(..)]` and
> `tx[`mint;`count]`; KRD-31 `reference_inputs` views and fold; KRD-32
> positional posture; KRD-33 list length `count[...]`; KRD-34 byte views
> `bytes[`len/at/slice/concat/int]`.
> cardalog: CLG-29 `mint_policy_asset_count/2` (counts fixture rows; no
> token-name deduplication); CLG-30 positional posture; CLG-31 byte-op class
> named (amends CLG-15).
> Two Karda compiler defects, found by review through evaluation of compiled
> scripts, are fixed: `+/` and `&/` over an unchecked list (`f633e1d24`) and
> `&/` over a membership vector (`2336d13d6`).
> Stays recorded, not shipped: positional I/O in all five languages; map
> operations in pascard, adabasic, karda and cardalog; reference inputs in
> pascard, adabasic and cardalog; list traversal in pascard, adabasic and
> cardalog; byte operations in pascard, adabasic and cardalog; the callback
> class (CC-0238); cardalog `compile` on locked modules (CLG-25). No coverage
> row changed state in R4 (717 accepted / 53 recorded-gap).
> Corpus closure: N-1 re-baselined 707 of 770 VERIFICATION.md blocks
> (`f3af38a33`); H-3 normalized 210 artifacts in 67 units (`74abda132`);
> header dates are not rewritten; 114 stale ledger digests refreshed. PAS-23
> stays with lane I-P (D-P is PAS-30); CLG-20 stays with lane RL (I-L is
> CLG-32, T-L is CLG-33); five other collisions are recorded, not renumbered.
> CU-128 notes corrected. New unit CU-125 (Hydra `deposit.ak`): cabol,
> cardalog and adabasic accepted; karda and pascard recorded-gap (the catalogue
> row stays deferred-capability-gap-kzg-layer2). Ledger: 775 rows, 720
> accepted, 55 recorded-gap. Final sweep 775 HOLD. Base failure record: 14
> signatures. The two explicit-purpose follow-up batches landed (`13d63031e`):
> a sidecar value that does not fit its parameter is a compile error
> (`BE-PARAM-TYPE`) in AdaBasic, Karda and CardaLog. Gap census at close
> 8,472 bullets (stage 0: 7,882); it rose, against the goal's expectation,
> because it counts the size of the recorded notes. Merge gate: until
> `864d2141c` the test step did not read the full test output (see the close
> report).
> Next: cost research plan `cost-autoresearch-2026-10-13/PLAN.md` (equalize
> strictness first, one fee score, Blaster postponed). Open: the final full
> forced test run and the integration head, both tracked in the close report.


> **RESIDUAL-CLOSURE R4-P3 (2026-10-13, landed):** the CC-0238
> higher-order-callback class closed at terminal RECORDED POSTURE — 69
> bullets / 21 units (round-2-corrected faithful derivation; the
> concentration CU-083..088 = 46 reproduced), per-unit notes citing the
> register laws (CBL-25/PAS-15(7)/ABA-20/KRD-15/CLG-15 + SUB-PARAM-1's
> own 'must not carry functions' clause) with the closest sanctioned
> spelling per language and the future-campaign unblocking condition.
> ZERO surface (the goal's 'do not invent interpreter surfaces' law).
> **The parameterization giant is now CLOSED end-to-end**: design
> review → substrate core (SUB-PARAM-1) → five language spellings →
> re-expression (P2) → posture (P3). Remaining: the six other census
> classes (list traversal, mint-field views, map ops, reference inputs,
> positional I/O, bytestring), RC corpus closure, final gate.


> **RESIDUAL-CLOSURE R4-P0+P1 (2026-10-13, landed):** script
> parameterization shipped end-to-end — the substrate core (compile-time
> sidecar application, hash-after-apply, the shared SUB-PARAM-1 law) plus
> sanctioned spellings in ALL FIVE languages (CBL-41 SCRIPT-PARAMETERS
> section; PAS-26 typed params header; ABA-35 PARAMETER section; KRD-29
> backtick block; CLG-28 param facts + canonical PARAM). The R4-P1 review
> wave caught two real defects in the cabol lane (cross-parse table
> contamination; write-guard holes) — both fixed and round-2-verified.
> Sweep 770/770 HOLD. Remaining: R4-P2 re-expression (148
> direct-beneficiary rows), P3 CC-0238 posture, the other census classes
> (list traversal, mint-field views, map ops, reference inputs,
> positional I/O, bytestring), RC corpus closure, final gate.


> **RESIDUAL-CLOSURE R3 COMPLETE (2026-10-12):** ALL FOUR remaining
> purposes — MINTING, CERTIFYING, VOTING, PROPOSING — are sanctioned +
> implemented in ALL FIVE languages (goal §0.3 closed). Register tails:
> CBL-40, PAS-25, ABA-34, KRD-28 (KRD-15(2) closed — every purpose
> carries a karda locked-surface boundary), CLG-27. The wave caught one
> real semantic defect (adabasic's Conway TxCert table inverted vs the
> authoritative encoding) — fixed against the fetched Plutus source and
> re-verified. Final R3 sweep 770/770 HOLD. Remaining campaign stages:
> R4 census classes (parameterization needs substrate design review
> first), RC corpus closure, final gate (census re-run expected to DROP).


> **RESIDUAL-CLOSURE R3 wave 1 (2026-10-08, MINTING landed):** the
> minting purpose is sanctioned + implemented in ALL FIVE languages
> (goal §0.3 first tranche complete): cabol CBL-39 (boundary verified
> live + the wrong-purpose CURRENT-* spellings now refuse located instead
> of dying as a mislabeled compiler bug), pascard PAS-11 amended (the
> era-clause route's first no-operand dotted require MintsExactlyOne() +
> AuthoritySpent decode, per-form gated), adabasic ABA-31 (MINTING
> CONTEXT sanctioned; three own-policy mint-view legs lowered end-to-end;
> ABA-20 row amended), karda KRD-27 (the goal's two-step order: tx[mint]
> value view then the mintingValidator combinator with datum-declared
> policy id; KRD-15(2) minting half retired), cardalog CLG-26 (reserved
> minting-head relations on the CLG-22 idiom; compile stays
> CLOG-LOCKED-ROUTE per CLG-25). Wave-1 sweep 770/770 HOLD. Reviews:
> 5 ACCEPT after MP's disclosure-only fix round. Remaining in R3: the
> CERTIFYING/VOTING/PROPOSING wave.


> **RESIDUAL-CLOSURE R2 (2026-10-08, stage landed):** all three lowering
> gates at terminal states. CO SHIPPED — cabol `IS [NOT] OMITTED` lowers
> (nested/deeper optionals probe the Maybe Constr tag; SPENDING payload
> root constant NOT-omitted per the S-02A preamble; REDEEMER/TX-INFO
> roots refuse located — the round-1 silently-wrong shapes eliminated,
> reviewer-demonstrated then fixed and re-verified). AD SHIPPED —
> adabasic initialized `DIM` checks and compiles (E2285-E2289/E2218
> located refusals; residual-owned policies compile end-to-end). CL
> RECORDED-WITH-DESIGN — `cardalog compile` on locked modules stays
> CLOG-LOCKED-ROUTE honestly (tags unpinned by check, relation semantics
> in hand ports); the joint L+T+S redesign is recorded (CLG-25) for a
> future stage. Registers: CBL-33 amended, ABA-27 amended + ABA-30,
> CLG-25. Boundary sweep 770/770 HOLD. Open into R3: the four purposes
> (MINTING wave first, karda policy-leg-first); R4 census classes;
> RC corpus closure.


> **RESIDUAL-CLOSURE R1 (2026-10-07, stage landed):** the 102 gap-closure
> route residuals are at terminal states 98/102 (45 rows re-expressed to
> `accepted` with route-verified exits, 53 `recorded-gap` with sharpened
> notes naming the exact blocking form + unblocking stage); the remaining 4
> cardalog aggregate rows ride L2A's fix round. Compiler surface moved
> three times, all reviewed ACCEPT: karda exact-canonical module resolution
> (case-colliding siblings no longer shadow, K3), cardalog bounded
> aggregates `count/2`+`sum/3` on the CHECK route (L2A — compile stays
> CLOG-LOCKED-ROUTE, R2 owns lowering), cabol located integer-literal-range
> refusals (the CU-130 `int_of_string` crash is fixed; ±(2^62−1) with
> bignum composition via COMPUTE). Registers extended at stage exit:
> KRD-24..26, CBL-36..38, CLG-23..24, ABA-29, amendments KRD-14/16,
> CBL-17, ABA-11, PAS-11, CLG-21. Boundary sweep 770/770 HOLD.
> Open into R2: CLOG-LOCKED-ROUTE lowering, cabol IS OMITTED lowering,
> adabasic initialized DIM; R3 purposes (karda minting leg first); R4
> census classes; RC corpus closure (H-3 apply, register-collision
> renumber audit, CC-0125).

> **GAP-CLOSURE 2026-10-03 goal CLOSED (2026-10-05, HEAD dc16389fb):** all
> P0–P3 backlog items shipped or recorded-deferred across 41 lanes
> (W1 9, W2 21, Q-R 5, W3 6); 770/770 boundary HOLD; 516 corpus rows
> route-accepted. Close report:
> [`gap-closure-2026-10-03/CLOSE-REPORT.md`](./gap-closure-2026-10-03/CLOSE-REPORT.md).
> Open at close: 102 route residuals (first-error classes recorded),
> cardalog lowering (CLOG-LOCKED-ROUTE), compile-gated sub-forms, karda
> minting combinator (declined-with-record), H-3 conventions --apply
> (user decision).

> **Surface policy (2026-08-27):** Legacy grammars are **retired by product
> decision**, not maintained as no-flag defaults. See
> [`SURFACE-RETIREMENT-POLICY.md`](./SURFACE-RETIREMENT-POLICY.md) and
> `m9/WO-SURFACE-RETIREMENT-*.md`. Readiness rows below that still describe
> dual legacy/canonical paths are **historical until migration WOs close**.

**2026-09-12 general-lowering campaign (GEN-1…GEN-11) plus leftover compose:**
public `compile FILE` owns lowering of checked IR of Cardano primitives
(signer, paid, validity, Constr dispatch, helpers, mint, sha256,
purpose-gated accept). Flagships are examples, not compile owners. Named
FC05/FC06 matchers remain fallbacks. `--flagship compile` uses the general
path (GEN-8). GEN-8.5 removed merged `cabol-<lane>-gen*` worktrees; local
`family/<lane>-gen*` branches are kept. GEN-9 help/plan/eval do not advertise
catalogs as compile owners. GEN-10 CONTEXT minting and typed purpose atoms.
GEN-11 bounded extra enrolled conjunct after DAG unfold; negation and extra
ghosts fail-close. After GEN-11, `cardalog plan FILE` of a GEN-1 payee/ok
source uses the general compile path (`route=general`) rather than
`CLOG-LC2-E-SHAPE`, and Karda `sha256' +` a literal validity bound lowers
both enrolled legs. Leftover compose: Karda `sha256' +` a datum validity
field and N-of-M + a literal validity bound lower both legs; CardaLog
sha256-like programs compose enrolled paid and/or validity extras after
unfold (mint extras fail-close `CLOG-LC2-E-SHAPE`). Named `try_fc05_*` /
`try_fc06_*` matchers remain fallbacks. Not full SLD. This does not promote
L3/L4 or publication.

**2026-09-08 integration update:** reviewed route/source repairs are composed
on `integration/four-language-completion-20260908` through `91688e23a`.
The independently approved D04 live-chain slice now reproduces five exact
contexts with a freshly built official-ledger extractor. After integration,
AdaBasic, Karda, CardaLog, portfolio 31/31, native identity 5/5 and all four
installed compile profiles pass. The exact approved D04 PasCard CMI pins
are now integrated: the independently reviewed lane passed its full suite,
and the controller PC-03 installed test passed 3/3 after integration. Later
UP-01 composition has not yet qualified another CMI boundary. The route
runner previously passed 13/13.
The independently approved shared S8/O8/I64/P64 backend
profile also passes on the composed branch. Frontend adoption of those bounds,
source-location repairs, live artifact composition, and renewed qualification
remain open. The current artifact audit rejects stale evidence; these passing
tests do not promote any cell. See the [live continuation record](../critical-review/four-language-post-l4-audit-2026-08-28/CURRENT-STATE-2026-09-08.md).

**Updated:** 2026-08-30 (four-language support audit integrated; FC05/FC06
combined action semantics independently closed; canonical V3, route truth,
source truth, bounds/purpose, and publication remain open)

**Current qualification boundary:** the generated census records **40 L0
implementations**: 29 have a root mismatch and 11 have no accepted current
source review. Commit `70fb4c89` and the 2026-08-23 ox-alpha L3 result are
historical promotion baselines that the post-L4 audit rejected after source,
artifact, route, and evidence changes. Publication is not the only remaining
gate. The current authority is
[`FAMILY-CONTRACT-COVERAGE.md`](./FAMILY-CONTRACT-COVERAGE.md) plus the
[post-L4 checklist](../critical-review/four-language-post-l4-audit-2026-08-28/CHECKLIST.md).

**Historical residual/full-WP DoD:** see [`FOUR-COMPLETE-STATUS.md`](./FOUR-COMPLETE-STATUS.md).

**Historical residual/full-WP goal (closed):** [`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md)

**Active complete-contract coverage goal:** [`GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal`](./GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal)

**Active source-language support audit (2026-08-29):**
[`FOUR-LANGUAGE-ERGONOMICS-AUDIT.md`](../critical-review/four-language-post-l4-audit-2026-08-28/FOUR-LANGUAGE-ERGONOMICS-AUDIT.md)
finds that none of the four public routes generally lowers its full checked
surface. Route truth, source-sensitive semantics, explicit bounds/purposes,
and a single canonical V3 Spending ABI are current correctness blockers. The
post-L4 checklist tracks these as FL-W-1-12…15. Its Wave 6 separately records
the bounded ancestor-completeness programme; it is not an ISO-language claim
or a substitute for the active FC00–FC07 evidence gate.

**PasCard P0 repair status (2026-08-30):** merge `3659f32e8` makes checked
source purpose authoritative, composes supported teaching legs in source
order, gives invalid/incompatible legs exact final diagnostics, and publishes
UPLC plus its map transactionally. The dispatch-base installed API is
preserved; teaching/datum cores, CLI support, atomic publication, and the
shared purpose-name planner are source-sealed from installed packages.
GPT-5.6-sol xhigh independently approved the lane and controller substrate.
Purpose-leg 27/27, installed boundary 4/4, portfolio 27/27, native identity
4/4, backend residual 70/70, examples, `@install`, and fresh byte/native
findlib clients pass. The only full PasCard failure is the separately tracked,
approval-gated FC05 map-size pin `40357` to `40202`. This closes the PasCard
P0 purpose/repeated-leg slice; it does not make the wider PasCard language or
the family-wide FL-W-1-12…14 rows complete.

**FC05/FC06 combined-action status (2026-08-30):** integration tip
`73148f39a` closes the frozen action-semantic boundary in all four languages.
FC05 executes 13 semantic plus six ABI cases. FC06 executes 17 semantic plus
six ABI cases, including retained unknown-action rejection. Each language's
exact public-route suite passes 9/9. The census enforces one exact enrolled
combined dispatcher per language and rejects relabeled split sources and
duplicate dispatchers. GPT-5.6-sol xhigh independently approved the repaired
range. Controller self-tests pass 37/37; the audit reports 153 sources, 40
implementations, 32 cells, 77 semantic cases, and 54 ABI cases; generated
identity, portfolio 27/27, and native identity 4/4 pass. All 32 cells remain
L0. This closes FL-W-1-09 and FL-W-1-10 only. It does not supply exact D1/D2/D3
publication, fresh source review, canonical V3 conformance, or the wider
source-language completeness work.

**Superseded post-L4 repair note (dated 2026-08-28; not current readiness):**
AdaBasic (`78dd75b36`), CardaLog
(`23202c5b3..47ebf5983`), PasCard (`63446b430..243e179c2`), and Karda
(`674d8246c..a6a62b405`) exact-binding changes were integrated and independently
reviewed on that date. The note below is retained as dated history only; the
**Current qualification boundary** above is authoritative (40 L0
implementations). Do not read the 2026-08-28 repair narrative as live L3/L4
or publication status.

<details><summary>Historical 2026-08-28 post-L4 repair narrative (superseded)</summary>

**Active post-L4 repair note (2026-08-28):** AdaBasic (`78dd75b36`), CardaLog
(`23202c5b3..47ebf5983`), PasCard (`63446b430..243e179c2`), and Karda
(`674d8246c..a6a62b405`) exact-binding changes are integrated and independently
reviewed. FC03 now qualifies in all four public routes: each decodes the frozen
28-byte signer keyhashes, uses unique authorized-axis counting with the
eight-signatory bound, and aligns with all 8 semantic + 6 ABI observations.
All four languages also qualify FC04 with the frozen 32-byte authority TxId
and dynamic current-policy semantics. CardaLog additionally
restricts quoted 56-hex nominal literals to `payment_key_hash`, preserves
atom-only teaching nominals, and returns located diagnostics for malformed
exact-binding hex.
PasCard uses one shared width-gated decoder, returns located errors for
wrong-width and nonhex literals, and proves that FC04 reads its policy from
Minting ScriptInfo by accepting one artifact under two policy IDs. Its focused
tests pass; its broad gate remains red with the same 13 unique error IDs as the
pinned pre-change baseline.
Karda FC03 passes the full Karda gate and focused 9/9 suite. Karda FC04 now
adds general typed mint/ScriptInfo projections, Asset-axis selection and
cardinality, generic checked-program Array-IR lowering, and structural idiom
fusion through shared residual fragments (`349acab49..5dfa9f09b`). It does not
inspect FC04 binding names or file names and does not hardcode a policy digest.
The focused Array-live suite passes 17/17; the full Karda gate and family
portfolio 27/27 pass; all 12 semantic + 6 ABI temporary observations align.
The changed source/artifact roots invalidate the older independent-review
pins for these sources. Do not infer L3/L4 or publication from these repairs.
The current census audit and generated-file check stop at `SOURCE-DIGEST`;
the census self-test stops at `EVIDENCE-STALE` on the PasCard FC03 port. The
older `L0=12,L2=28` implementation distribution is a pre-repair snapshot, not
current-tree evidence. Rebind only through exact public D1/D2/D3 execution and
fresh review; do not write temporary lane evidence into the tracked registry.
The controller behavioral boundary is green after `91d5066a` and
`349acab49..5dfa9f09b`: the family
portfolio uses the exact frozen FC03/FC04 ledger fixtures and passes 27/27;
the native identity harness passes 4/4. This qualifies all four FC03/FC04 FE
routes but does not refresh the stale tracked evidence roots. Combined FC05
and FC06 action semantics are the next FE blocker. The current evidence and
next actions are in
[`four-language-post-l4-audit-2026-08-28/CHECKLIST.md`](../critical-review/four-language-post-l4-audit-2026-08-28/CHECKLIST.md).

</details>

**Goal (MVP, already closed):** [`GOAL-LANGUAGES-AMBITIOUS.md`](./GOAL-LANGUAGES-AMBITIOUS.md)

Legend: `open` | `partial` | `done` | `narrowed` | `blocked`

> **Historical versus active boundaries:** the historical
> `GOAL-FOUR-LANGUAGES-COMPLETE.md` residual/full-WP boundary remains frozen and
> closed on its recorded W6–W16 evidence. The identity and matrix evidence below
> is a historical 2026-08-09 snapshot. It is superseded for the active complete-
> contract coverage goal linked above, and does not establish current FC00–FC07
> coverage. Never read either historical status as the active goal status.

Karda correction evidence: [`karda-array-identity README`](../critical-review/karda-array-identity-2026-08-14/README.md), [`Sol xhigh review`](../critical-review/karda-array-identity-2026-08-14/sol-xhigh-review.md), [`karda no-table clean-room README`](../critical-review/karda-no-table-cleanroom-2026-08-14/README.md), and [`manager decision`](../critical-review/karda-no-table-cleanroom-2026-08-14/MANAGER-DECISION.md).

**Historical ambitious-MVP goal-complete rule (§5):** every §3 MVP row (PASC-0…3, ABAS-0…2,
CLOG-0…2, KARD-0…2, CABOL family C01 + Class A + agreement) must be
`done` or `narrowed` with evidence — no silent open/partial leftovers.

## Source-language identity programme (historical 2026-08-09 snapshot; superseded for active FC00–FC07 coverage)

Baseline review: 2026-08-08. Goal prompt:
[`GOAL-PROMPT-FOUR-LANGUAGE-IDENTITY-2026-08-08.md`](./GOAL-PROMPT-FOUR-LANGUAGE-IDENTITY-2026-08-08.md).

**Karda status (updated 2026-08-22): R5 tabular removal landed — not blocked.**
The 2026-08-14 "blocked" note described the pre-R5 state and is retained below
as history only: commit `d184243a` (R5 tabular-dialect removal, 2026-08-16)
**is an ancestor of controller HEAD** (verified). TABLE/ROW/SCHEMA and the
table THRESHOLD/CONSTRAINT/ASSERT/SUM(column) dialect are retired (reserved
for a possible future CardaSQL), the retirement gate is enforced at every
public route, and `src/karda/table.ml` was deleted outright in the
2026-08-21/22 fix wave (`95215b69`) — it had been dead since R5. Canonical
FC01/FC03/FC05 run located parser → typed Array IR → shared backend. The R5
landing used the recorded user-authorized controller exception (both GLM
offload routes were dead; evidence:
[`karda-no-table-r5-controller-2026-08-16`](../critical-review/karda-no-table-r5-controller-2026-08-16/))
— an exception, not a precedent; the default remains offload-to-worktree.
The 2026-08-21/22 adversarial-review fix wave additionally: removed
comment-substring mode sniffing (explicit `MODE` directive / `--mode` flag),
fixed the reproduced hex-digest and missing-file crashes, derived signatories
from canonical `Plutus_v3.TxInfo` indices, made live FC01/FC05 residuals read
the deadline **from the datum** (CLI-baked values cross-validated with loud
warnings), aligned `narrowing.from_field` with `Ledger_v3` indices, taught the
reference evaluator `&/`, `|/`, `sha256'`, accepted trailing `%`/`//` comments
in vector legs, and documented `karda eval` exit 3 on Unsupported.
Qualification advanced to **L3 on 2026-08-23** after independent `ox-alpha`
source review; no cell may be promoted from TABLE-shaped evidence, and L4
still requires real publication facts. Historical process forensics (R4 GLM
transport failure, rejected R2 source):
`lode/critical-review/karda-no-table-r4-2026-08-14/README.md`.

### Qualification state (2026-08-19; promoted 2026-08-23)

> **Dated history (superseded for current readiness):** the 2026-08-23
> ox-alpha promotion claimed **36×L3** with L4 blocked only by missing
> publication facts. That publication-only remaining-gate claim is **not**
> current-tree truth. Keep the narrative below as the recorded review
> session; live status is the **Current qualification boundary** (40 L0)
> at the top of this file.

Cell levels are now derived from recorded evidence rather than asserted.
`test/family/emit_cell_evidence.ml` compiles all 44 family sources through
their own public entry points, records artifact digests and twelve shared
vector outcomes, and probes whether each route rejects malformed and
semantically invalid input with a location; the census recomputes the source
digests, joins the observations against expectations it owns, and calls
`derive_level`. `make test` refreshes and audits this.

**2026-08-23 — first independent source review performed and recorded**
(`test/family/cell_review.json`, reviewer `ox-alpha`; method and findings:
[`critical-review/ox-alpha-full-codebase-and-family-review-2026-08-23.md`](../critical-review/ox-alpha-full-codebase-and-family-review-2026-08-23.md)).
All 36 declared implementations then derived **L3** under that review:
owned located route, checker probe, artifact digest, adapter pin, full
vector agreement, and an independent PASS sign-off per source stem. At that
moment they were described as capped below L4 by missing publication facts
(`l4_facts` absent). **Superseded:** later source/artifact/route changes and
the post-L4 audit returned the live census to L0; publication is not the
only remaining gate. No cell may advance without fresh exact-route evidence
and cleared review.

The review itself was not a rubber stamp: it found and landed (same day)
a real substrate defect — `with_datum_field` never branched on the Maybe
tag, so a Spending output without an inline datum crashed evaluation
(`headList: empty list`) instead of failing closed; every earlier no-datum
test had rejected in an earlier leg and never reached the walk — plus stale
family-census and sample-parity pins left behind by the R5/S1 waves (details
in `lode/GAPS.md`).

### Adversarial-review fix wave (2026-08-21/22, branch `fix/adv0821`)

Six-agent adversarial review (`../critical-review/adversarial-deep-review-2026-08-21.md`,
baseline `44348396`) findings S1–S8 were fixed on branch `fix/adv0821`.
Current-truth claim boundaries after the wave:

- **S1 — residual walks decode real Plutus V3 shapes.** The residual
  ScriptContext fragment walks (outputs/Address/Credential/Value,
  inputs/TxInInfo/TxOutRef, valid_range with closure booleans) migrated from
  the teaching ABI to **real ledger shapes**; `src/kernel/sc_fixture.ml`
  emits ledger-shaped fixtures built from canonical `Plutus_v3` constructor
  tags; every walk fails closed; signatories are derived via canonical
  `Plutus_v3.TxInfo` indices everywhere (no raw `~n:8/7/2` tails). Remaining
  fence: the walks cover the fields the bounded policies use, not every
  TxInfo field. OX-D04 now pins five official-ledger-derived contexts from two
  Mithril-certified preprod Conway transactions and independently decodes,
  projects, and evaluates every field shape used by these bounded walks.
- **S2/S3 — no silent requirement drops.** The PasCard fixture/residual
  route refuses (located error naming both requirements) instead of silently
  dropping a signer next to `require-mints-one`; the `Invalid_argument`
  crash on always-accept+signer became a located diagnostic. The PasCard
  **general compiler now gets first refusal** (fixture-value dispatch
  deleted, ~270 lines); the vault route runs only after a general refusal.
  Karda live FC01/FC05 residuals read the deadline from the datum; AdaBasic
  FC01 sources may state Beneficiary/Deadline literals, which must agree
  with the CLI (mismatch = located refusal); CardaLog canonical-source
  refusal is located and explanatory, and **`tx_output` multiplicity is
  supported**: Set semantics pinned, the residual dedups byte-identical
  outputs, and the plan JSON reports the limitation as `supported`.
- **S4 — comments are inert everywhere.** All comment-substring mode
  sniffing is removed: Karda `MODE` directive + `--mode` flag, CardaLog
  `MODE HOST-FOLD.` pragma + dispatch by parsed state, AdaBasic/PasCard
  `MODE` directives via the shared `src/backend/residual_line_dsl.ml`.
- **S5 — shared line DSL.** The residual line-DSL core is deduplicated into
  `cabol.backend` (`residual_line_dsl.ml`; the three FE forks are thin
  wrappers); the AdaBasic pluc harness is deduplicated in-FE (765→584
  lines). Deferred with migration sketches in `DEBT.md`: flagship-envelope
  pascard↔karda unification (DEBT-SURF1) and cross-FE pluc harness
  extraction (DEBT-SURF2).
- **S6/S7 — no reproduced crashes; exit codes honest.** All review-reproduced
  crashes fixed (Karda hex/missing-file, PasCard hex/E999, CardaLog
  `Option.get`/int overflow/missing-file, AdaBasic `invalid_arg` routes).
  `cabol batch` exits 1 on any failed file; `karda eval` exits 3 on
  Unsupported; the PasCard 5.0s pluc timeout clamp is retired (20s default
  flows); `CABOL_REQUIRE_PLUC=1` makes pluc skips FAIL on
  pascard+adabasic cost tests (CI-enforceable); residual O3 forcing is
  disclosed (BE-OPT-FORCE + `effective_optimization` stamp).
- **Fence that remains by design:** the fixture-baked flagship routes are
  still fixture-bound recognizers (single-contract surfaces with values
  cross-validated against CLI/datum); the bounded canonical routes remain
  bounded. This is an approval boundary, not a gate gap.

**Signer+mint composition is a per-FE surface policy (intentional, not a
bug; found during wave-2a validation).** PasCard refuses signer+mint mixes
("minting predicates compose with each other only", `lower.ml` / shared
`residual_line_dsl.ml`), while CardaLog legitimately conjoins a signer leg
under the minting purpose (FC03: `bounded_authorized_signer_count_at_least`
residual composed with the mint leg — both legs enforced, nothing dropped;
mint/deadline and mint/paid mixes are still refused in every view and
order). The two FEs draw the composability line differently on purpose.

| Language | Historical snapshot status | Historical bounded evidence (preserved; not current active status) |
|----------|--------|-----------------------------------|
| **PasCard** | **done** (Gate 2 additive v2 route) | Explicit `--language-version 2` canonical FC01/FC03 traverses a located, case-insensitive Pascal-shaped token/parser route, typed PasCore carrying arbitrary-precision `Z.t` values until checked backend conversion, and shared residual/backend fragments. Default and explicit v1 remain byte-identical. FC03 source owns `set of PaymentKeyHash max 3`, `const ... = set(...)`, normalized configured duplicates, and `CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2`; runtime duplicates count once and the ninth signer fails closed. Public/direct artifacts, retained-artifact +/-, exact real map sites, malformed/overflow diagnostics, mixed-case formatter roundtrips, explicit Spending purpose, CLI option-value behavior, and eight-worker public determinism are pinned. FC03 is **51,436** / **35,206** / map **18,956** / flat **561** / double-CBOR **567**, accept CPU **25,702,708**, memory **109,846**; FC01 is **49,469** / **33,949** / map **19,550** / **562** / **568**, accept CPU **16,906,834**, memory **67,755**. Representative rejecting PluC runs are honestly `Uncosted` because exit 1 emits no complete cost line. FC05 remains the established default-v1 located Menhir -> typed PasCore -> RecoveryVault/shared-backend route, with real maps and retained-artifact Claim/Cancel evidence: **73,991** / **53,731** / map **29,138** / **739** / **745**, Claim CPU **17,571,186**, memory **70,521**, Cancel CPU **11,166,251**, memory **44,067**. *(Claim-boundary update 2026-08-21, S1: the residual walks this route lowers through now decode real Plutus V3 ledger shapes — the old "teaching ScriptContext ABI / integer redeemer tags" fence no longer describes the walks; the vault route itself remains fixture-bound by design, with the general compiler tried first.)* **Approval boundary, not a gate gap:** v2 is additive, explicitly selected, and Spending-only (`PASC-P5-E013` otherwise); default-v2 migration requires approval and ISO/general-purpose Pascal completeness is not claimed. |
| **AdaBasic** | **done** (bounded canonical route) | Canonical `compile-contract` FC01/FC03/FC05 traverses located case-insensitive structured BASIC, `Basic_check`, typed BasicCore, and the shared backend. Exact CLI/direct artifacts, retained-artifact +/- evaluation, real located maps, formatter/explain evidence, and eight-worker deterministic parallel compilation for all three flagships are pinned. FC01 is **26,063** / **19,255** / map **11,968** / flat **372** / double-CBOR **378**, CPU **11,591,080**, memory **45,431**; FC03 is **53,186** / **33,366** / map **18,880** / **599** / **605**, CPU **27,172,012**, memory **115,202**. FC05 Claim remains **46,645** / **31,125** / map **18,371** / **578** / **584**, CPU **16,906,910**, memory **67,755**; Cancel remains **21,605** / **16,443** / map **10,306** / **312** / **318**, CPU **9,759,293**, memory **38,435**. FC01/FC03 measurement consumes the exact retained artifact plus supplied Data; the host reference classifies runtime only and does not decide cost. Sound terminal flow is enforced and no audited output-loop body is silently discarded. **Approval boundary, not a gate gap:** ordinary `compile/check/eval/cost` is the canonical `CONTRACT … END CONTRACT` route; the legacy `PROGRAM` surface is retired (2026-08-27) and refused with the `ABAS-CLI-LEGACY-RETIRE` migration diagnostic, and mandatory `END IF` retirement requires explicit approval. |
| **CardaLog** | **done** (Gate 4 finite specialization) | Explicit public `cardalog compile --flagship fc01|fc03|fc05` routes traverse located Horn syntax, `Checked`, finite planning/reference association, native FC plans/CPS, and the shared backend. CLI/direct UPLC+map bytes and retained-artifact +/- evaluation are pinned; one 24-domain public wave proves deterministic UPLC, real map bytes/locations, and residual mode across all three flagships. Exact no-flag diagnostics, including `-o --flagship` as a legacy value, are preserved. FC01 is **38,894** / **28,750** / map **16,473**, CPU **21,088,578**, memory **83,270**; Claim is **54,229** / **39,435** / map **21,969**, CPU **20,787,175**, memory **83,380**; FC05 dispatch is **72,328** / **52,794** / map **28,808** / flat **718** / double-CBOR **724**, Claim CPU **21,451,451**, memory **86,146**, Cancel CPU **11,166,213**, memory **44,067**; FC03 is **54,448** / **34,628** / map **19,409** / **609** / **615**, accept CPU **27,172,012**, memory **115,202**. A fresh skeptic audit reports Gate 4 satisfied for these explicit bounded canonical routes. This is an exact finite specialization with ground, completed-lower-stratum NAF—not a general on-chain stratified Datalog engine, which is a non-goal. No-flag default migration remains approval-gated; actual-input map filenames are a follow-on artifact-policy choice, not a Gate 4 gap. |
| **Karda** | **historical "blocked" superseded — current status above: R5 tabular removal landed (`d184243a` ancestor of HEAD)** (historical Gate 5 exact-specialization snapshot) | **Historical 2026-08-09 evidence only:** Canonical FC01 output projection/mask/reduce, FC03 signer membership/map/reduce, and FC05 action dispatch are rebuilt as typed Array IR and lowered through the shared backend. The public configured API covers all three; CLI preserves legacy/FC01/FC03 behavior and adds strict `--flagship fc05`. Exact option-value compatibility, CLI/direct UPLC bytes, retained-artifact +/- matrices, plans, bounds, and original envelopes are pinned. One 24-domain public wave proves every backend artifact field and decoded named map location deterministic across FC01/FC03/FC05. Opt-in `--map-output FILE` writes exact real map bytes while preserving UPLC bytes; no-map and source/output-alias failures preserve sentinels. FC01 is **35,394** / **25,250** / map **14,969**, CPU **17,421,521**, memory **68,347**; FC03 is **55,279** / **35,459** / map **19,690**, CPU **27,172,012**, memory **115,202**; FC05 is **116,903** / **75,383** / map **38,334**, Claim CPU **25,552,915**, memory **104,907**, Cancel CPU **15,267,525**, memory **62,828**. The historical 2026-08-09 skeptic audit reported Gate 5 satisfied: public `Surface.compile_auto` rebuilds and validates typed Array IR, uses exact FC01/FC03/FC05 specialized shared residual builders without host precomputation, and pins same-artifact +/-, real maps/bounds, measured costs, and 24-domain determinism. A generic K/q/SQL engine is a non-goal. Serializer, truthful live-context CLI eval/cost, compilation-local package naming, package cleanup, and approval-gated legacy-default migration remain follow-ons, not Gate 5 gaps. |

### Historical controller-verified matrix snapshot (2026-08-09; not current completion or programme totals)

| Area | Historical 2026-08-09 snapshot |
|------|------------------------|
| PasCard | **430 tests**, plus examples (one documented SC-fixture skip) |
| AdaBasic | **408 tests**, plus **9 examples** |
| CardaLog | **439 tests**, plus **8 examples** |
| Karda | **403 tests**, plus **10 examples** |
| Backend | **36** shared source-map decoder tests, **46** legacy backend tests, plus **20** residual-SC-fragment tests (**102 total**) |
| Family portfolio | **13 tests** |
| Native family identity | **4 tests** |

These are historical 2026-08-09 snapshot counts only. They are not current
completion counts or active programme totals. Class A **8/8** and C01 agreement `pass=5`
were rerun after this merge wave and remain green; the frozen historical rows
below retain their original W6–W16 meaning.

Shared substrate hardening through `c24bd95b` adds a total, fail-closed Source
Map v3 decoder (stable `SMAP-E001`…`SMAP-E019` errors), bounded
ScriptContext/TxInfo outer tag/shape checks, and explicit teaching-validity-range
constructor-tag validation on every shared path. Fixed-tail guards avoid an
attacker-controlled unbounded length walk. Exact inner validity-range arity is
still open: the straightforward guard raised the compact A4g-S1 artifact from
**49,860** to **51,111**, beyond the unchanged hard **50,000** ceiling, so that
prototype was reverted rather than weakening the gate.
*(Update 2026-08-21, S1: the residual valid_range walk now decodes real
Plutus V3 `Interval`/`Bound` shapes and honors the closure booleans
end-to-end — the "teaching-validity-range" tag above describes the
pre-S1 walk; this historical compact-artifact-size paragraph is retained
for the record only.)*
The opaque owner-scoped decoded-context API shares the raw outer decode without
hoisting typed field decoding across branch boundaries; canonical paid and
count-dispatch fixtures close the fixed compact gates at **30,326 < 40k** and
**53,975 < 80k** while six legacy fixture manifests remain byte-identical.

---

## Substrate

| Bar | Status | Evidence | Residual / narrow |
|-----|--------|----------|-------------------|
| **S-SC** ScriptContext fixture Data → host views | **done** | `Sc_fixture` materializes Spending (+ Minting) host views from fixture Data; **Just VestingDatum** in ScriptInfo; deadline/beneficiary roundtrip ≡ `Host_codec` product Constr 0; FEs use `No_fields` / no TSelect. *(Updated 2026-09-02, OX-D04: five official-ledger-derived V3 contexts from two Mithril-certified preprod transactions independently pin the real signer, finite/negative-infinite interval, nested-Map Value, multi-input/reference-input, and Spending/Minting/Rewarding shapes. Exact residual accept/reject boundaries pass.)* | **Narrow residual (not S-SC bar):** the bounded walks cover their declared fields, not every possible live-chain TxInfo or governance value |
| **S-BE009** residual growth | **done** | Claimed showcases call `Eval_reference.evaluate_validator`: PasCard C01/C06 live SC; **AdaBasic** C01 SC + EVALUATE (`Surface.eval_c01_sc_fixture` / `Basic_ir.evaluate_program`); **CardaLog** recovery-vault accept unit + reject Failure; **Karda** library residual accept/reject; CABOL family C01 via `test/family/test_c01_agreement`. Residuals: PEq/PLt/PLte/PAdd, Force/Delay, ifThenElse | **Narrow residual:** public BE-009 suite completeness / unclaimed IR classes still grow outside this goal |
| **S-036** C01 agreement PasCard↔CABOL | **done** | `test/family/test_c01_agreement.ml` — both sides **Eval_reference** (accept unit + deadline reject Failure); Class A on family fixtures; `m4/scripts/c01-agreement.sh` **pass=5** (executes OUnit, not name-echo); teaching vectors doc | **Narrow residual:** same *binary* ScriptContext Data CEK inputs (NR-SC-DATA-CEK); *(updated 2026-08-21, S1: the shared fixtures are ledger-shaped now — the old "teaching constants" fence no longer describes the fixture shapes; flat inject via `with_sc_fixture` remains the host path)* |
| **S-032** Class A family set | **done** | Dedicated family C00–C06 + `c01_vesting_reject`; Class A harness **8/8** backend≡legacy | Deeper SC-backed policy bodies = future corpus, not Class A identity bar |
| **S-COST** product labeling | **done** | Product-track examples with missing envelopes labeled **uncosted** / not deployment-ready (`c04_*`, threshold host, readiness notes) | Pinned cost envelopes = later M5; not required for MVP “labeled” bar |

## PasCard (product) — dossier PASC-*

| WP | Status | Evidence | Residual / narrow |
|----|--------|----------|-------------------|
| **PASC-0** syntax/grammar | **done** | Menhir primary (`lexer.mll`/`parser.mly`) + RD fallback; units/types/spending; `require` (eq/ne/lt/le/gt/ge/between/and-chain); multi-line `case`/`if`; pretty; parse/error corpus **≥40**; `make test-pascard` **166 OK** | Full ISO Pascal **out of scope**; Constr **field extract in CPS** → §Narrow residuals |
| **PASC-1** types/schemas | **done** | enum/variant/record; schema header + fingerprint lock (KERN-007a); `Host_codec` Constr 0 encode/decode; SC inject `deadline` alias; Constr-style `when Tag` as **tag index** (no TSelect) | Nested Constr **payload field projection in CEK/CPS** → §Narrow residuals; ADR-038 full surface later |
| **PASC-2** PasCore scalar control | **done** | If/Seq/Require/Let; pure+block `function`; Call/Call_stmt; residual Var/Bool 0/1; `Host_eval`; definite-assignment (`assign.ml`) | Nested recursion / multi-path merge edge cases deferred (not MVP blockers) |
| **PASC-3** C01+C06 + SC eval | **done** | **C01** live SC accept+reject (redeemer/deadline/lovelace); **C06** live `c06_live_sc` + surface `c06_mint_sc`: accept unit + **reject Failure** via `c06_mint_reject_redeemer_fixture` / `c06_mint_reject_lovelace_fixture` + `eval_with_sc_fixture`; SC and-chain + deadline alias; **166 OK** | **Narrow residual:** full SC **Data field decode into CPS** (still **flat inject** via `with_sc_fixture`) — honest MVP path per goal §0 item 3 “or equivalent pre-decoded host view” |
| **PASC-4** bounded collections | **done** (MVP) / residual **narrowed** | Host `Bound_coll` + surface `bound`/`require-len`/`list`/`threshold`; injects `present`+`_len`; examples `c04_list_threshold` / threshold host **uncosted** | **Narrowed:** on-chain CPS bounded loops / list fold + cost formula not shipped |
| **PASC-5** purposes/artifacts | **narrowed** | **All six purposes** Menhir parse+compile; redeemer+schema headers | Source maps/blueprint/full CLI dossier/LSP **deferred** (written deferral for this goal) |
| **PASC-6** audit preview | **narrowed** | — | Negative/fuzz corpus + version freeze **deferred** (audit prep; not MVP gate) |

## AdaBasic (prototype) — ABAS-*

| WP | Status | Evidence | Residual / narrow |
|----|--------|----------|-------------------|
| **ABAS-0** surface grammar | **done** | PROGRAM/DIM/REQUIRE/ACCEPT/REJECT; multi-line IF; multi-line **EVALUATE WHEN/OTHER**; TYPE ENUM; pretty+round-trip (emits TYPE ENUM); WHEN OTHER/INT scrutinee; located errors; **29 OK** | Menhir optional (RD surface sufficient for prototype) |
| **ABAS-1** typing/explain | **done** | `Basic_types` enum table + Dim checks; IR `explain` walks Require/IF/EVALUATE to ACCEPT/REJECT lines | Full surface typing of every keyword form **narrow residual** for prototype |
| **ABAS-2** vesting UPLC+eval | **done** | C01 SC fixture + C01 EVALUATE: UPLC artifacts with **`source_map_v3` Some**; **BE-009** `Eval_reference.evaluate_validator` accept unit + reject Failure (`test_c01_sc_fixture_accept_reject`, `test_c01_evaluate_be009_observational`) | Host fold remains teaching aid; observational path is Eval_reference on compiled UPLC |
| **ABAS-3+** | **narrowed** | — | Optional in goal; skipped with explicit narrow |

## CardaLog (prototype) — CLOG-*

| WP | Status | Evidence | Residual / narrow |
|----|--------|----------|-------------------|
| **CLOG-0** finite interpreter | **done** | RelCore + Facts host; `explain_goal` tree | Rich surface syntax deferred (prototype IR path) |
| **CLOG-1** modes/det | **done** | `check_mode` Det/SemiDet + tests | Out-mode completeness deferred |
| **CLOG-2** RelCore CPS MVP | **done** | recovery-vault accept unit + reject Failure via **Eval_reference**; reject UPLC carries error term; **19 OK**; no unbounded Prolog in UPLC | Extensional SC relations deferred |
| **CLOG-3+** | **narrowed** | — | Aggregates/negation preferred but not required; explicit skip |

## Karda (prototype) — KARD-*

| WP | Status | Evidence | Residual / narrow |
|----|--------|----------|-------------------|
| **KARD-0** types/ops host | **done** | table + `array_core` map/filter/reduce/group host | Dedicated surface language/formatter deferred (host package API) |
| **KARD-1** Value/keyed | **done** | Kernel.Value multi-asset keyed lookup path in package | |
| **KARD-2** ArrayCore CPS MVP | **narrowed** | Cost miss → **Karda-as-library**; host bulk → scalar residual UPLC; embedding spike **Eval_reference** accept unit / reject Failure; [`KARD-2-LIBRARY-EXIT.md`](./karda/KARD-2-LIBRARY-EXIT.md); **23 OK** | Costed UPLC bulk kernels not shipped (deliberate library exit) |
| **KARD-3+** / library exit | **narrowed** | Library exit documented (honest cost miss) | Product FE not claimed |

## CABOL family

| Bar | Status | Evidence | Residual / narrow |
|-----|--------|----------|-------------------|
| Dedicated C01–C06 fixtures | **done** | `test/family/cabol/` C00–C06 + **`c01_vesting_reject.cabol`** host IF bodies | Richer SC redeemer shared vectors = future corpus |
| Class A on dedicated set | **done** | Class A **8/8** (incl. C01 reject ~370 B) | |
| C01 vs PasCard agreement | **done** | `test/family/test_c01_agreement.ml` (7 observational cases); script **pass=5**; Class A + executed PasCard/AdaBasic subsets | Same *binary* SC Data CEK inputs → NR-SC-DATA-CEK |

---

## Narrow residuals — frozen historical closure at W16

**Authority for the historical residual/full-WP DoD:**
[`FOUR-COMPLETE-STATUS.md`](./FOUR-COMPLETE-STATUS.md). At final W16 all rows
below were closed under that boundary. The later identity programme applied
stricter normal-parser/typed-IR/live-context requirements; its current
bounded-route status is recorded above. These W16 rows remain frozen.

| ID | Residual | Historical residual/full-WP status (W16) | Close when |
|----|----------|------------------------------|------------|
| **NR-CONSTR-CEK** | Constr payload field projection in CEK | **closed (full goal)** — residual Constr field + W15 surface when-bind residual lower | — |
| **NR-SC-DATA-CEK** | ScriptContext Data CEK field use | **closed (full goal)** — residual multi-axis C01/C06 + family residual suite; product CABOL host-IF is parallel teaching path | — |
| **NR-PASC-ART** | maps/blueprint/CLI/cost | **closed (full goal)** — pluc double-CBOR hex + `pluc-exunits` cost_report | — |
| **NR-BULK-UPLC** | on-chain list fold / ArrayCore bulk | **closed (full goal)** under measured residual emission: list-walk + Constr-row table residual CEK + pluc costs (not unbounded recursive table kernels) | — |

---

## Goal status

### Ambitious MVP (`GOAL-LANGUAGES-AMBITIOUS.md`)

| Check | State |
|-------|-------|
| Smokes / M3 / frontends-alone as “done”? | **Forbidden** — not used |
| PASC-0…3 | **done** MVP (full-goal NR table is separate; see below) |
| PASC-4…5 | **done** MVP / **narrowed** artifacts for MVP only |
| ABAS-0…2 | **done** MVP |
| CLOG-0…2 | **done** MVP |
| KARD-0…2 | **done** MVP / **narrowed** library exit (**not** full-goal KARD-2 alone) |
| CABOL family + Class A + C01 agreement | **done** MVP |
| Ambitious MVP goal complete? | **yes** (2026-08-06) |

### Historical residual/full-WP completion (`GOAL-FOUR-LANGUAGES-COMPLETE.md`)

| Check | State |
|-------|-------|
| Every §3 WP full DoD `done`? | **yes** — see `FOUR-COMPLETE-STATUS.md` (W16 KARD-4/5 worktree close) |
| NR-SC-DATA-CEK / NR-CONSTR-CEK / NR-PASC-ART | **closed** under residual bars |
| NR-BULK-UPLC / KARD-4 real fusion maps | **closed** — `source_map_locs = Some (fusion_source_map_locs …)` on worktree tip `c2091a2e` |
| Anti-early-exit | verification ready |
| Source-language identity complete? | **no at the frozen W16 snapshot**; current bounded-route identity status is recorded above |

Historical evidence snapshot (full-completion W15, retained as historical):
pascard **230** / adabasic **138** / cardalog **106** / karda **125**; Class A
**8/8**; c01 residual suite; **40** lane waves glm-lane W6–W15. The frozen
W16 closure snapshot is pascard **230** / adabasic **138** / cardalog **106** /
karda **128**; Class A **8/8**; C01 agreement **pass=5**; with tip
`c2091a2e`. Neither historical snapshot nor that closure is an
identity-programme completion claim.

## Process law (do not regress)

Controller coordinates only for FE: bounded WORK ORDER → implementation
workhorse in `cabol-{pascard,adabasic,karda,cardalog}` → lane review/tests →
controller cherry-pick. **Never** implement FE packages in controller cwd.
Full text: project `Agents.md` + `GOAL-LANGUAGES-AMBITIOUS.md` §4.
2026-08-06: in-controller PasCard DIY = process failure. The active identity
programme uses user-authorized Copilot Luna after GLM transport repeatedly
returned empty/no-delta; this changes the workhorse, not the isolated-worktree
or senior-review law. GLM dispatch helpers remain available at
`m4/scripts/dispatch-four-glm.sh` and `dispatch-four-glm-short.sh`.

## Session log

- 2026-08-23 (ox-alpha independent review; **dated history**): all 36 declared
  family implementations were then promoted L0→**L3** under signed review
  entries in `test/family/cell_review.json`, with L4 described as blocked only
  on publication facts. That 36-L3 / publication-only remaining-gate claim is
  **superseded** by the live L0 census (see Current qualification boundary).
  Review findings fixed same day: (1) CRITICAL — `with_datum_field` had no
  Maybe-tag branch; a no-inline-datum Spending output crashed evaluation
  instead of failing closed (FC01's old no-datum test rejected in an earlier
  leg, masking it); fixed with a tag branch to the reject continuation,
  regression-pinned by the native-identity harness and Karda FC05 claim
  fixtures. (2) The native-identity harness predated S3 — its FC05 claim
  context now carries the Just teaching datum and asserts no-datum fail
  closed. (3) Family census was red at HEAD: 11 manifest source digests
  stale from R5/example rewrites, five tracked Aiken files missing from the
  reference inventory (comparison fold `443483967`), pinned census constants
  replaced with computed ones, evidence refreshed. (4) Sample-parity record
  refreshed against live behavior (FC03 Karda exact_source sha, CardaLog/
  Karda stderr now including the S7 BE-OPT-FORCE line, Karda artifact
  digest). (5) `test/adabasic/test_a4g_fc05_residual` v3 name pin lacked the
  five S1 tag-check value binders (pre-existing failure at HEAD) —
  regenerated.
- 2026-08-22 (adversarial-review fix wave, branch `fix/adv0821`): S1 residual
  ScriptContext walks migrated to real Plutus V3 ledger shapes with
  ledger-shaped `Sc_fixture` fixtures and canonical TxInfo signatory indices;
  S2/S3 silent requirement drops killed (PasCard signer+mint refused loudly,
  general compiler first, Karda live residuals datum-driven, AdaBasic FC01
  source values must agree with CLI, CardaLog located refusals + tx_output
  Set semantics supported); S4 comment sniffing removed (MODE directives,
  comments inert); S5 line-DSL core deduplicated into `cabol.backend`;
  S6/S7 all reproduced crashes fixed and exit codes made honest
  (`cabol batch` exit 1, `karda eval` exit 3 on Unsupported,
  `CABOL_REQUIRE_PLUC=1`, O3 forcing disclosed). Karda R5 landing status
  corrected in this file (d184243a is an ancestor of HEAD; `table.ml`
  deleted). Signer+mint composition recorded as a per-FE surface policy.
- 2026-08-30 (PasCard scalar identity): the reviewed v2 surface now supports
  quoted, typed `PaymentKeyHash` scalar constants in every active PKH operand,
  including FC03 sets and FC05 Claim/Cancel. Decoded hashes remain opaque
  bytes; exact use spans and aggregate `set(...)` provenance reach the source
  map through additive per-parse metadata without changing the public
  `Set_members of expr list` API. The corrected RED, an external installed
  client, focused suites, `make test-pascard`, portfolio 27/27, native
  identity 4/4, and `dune build @install` all passed. Independent
  focused GPT-5.6-sol xhigh verdict: APPROVE. Integrated through `2c7c50816`.
  **Later full-language audit correction and closure:** the lane changed the
  installed `v2_const_decl.elements` record field to `init`; the focused review
  tested a lane-local constructor instead of the dispatch-base API. Merge `df2ee09a3`
  restores the exact record shape without losing scalar semantics, and merge
  `3659f32e8` subsequently preserves the full dispatch-base `V2_teaching` API
  while fixing source-purpose, repeated-leg, and atomic-artifact truth. Both
  corrective slices received fresh GPT-5.6-sol xhigh approval.
- 2026-08-09 (identity close): four isolated Luna implementation lanes plus fresh skeptic audits closed Gates 1–10 at their explicit bounded canonical routes. Final controller matrix: backend 102; PasCard 430; AdaBasic 408; CardaLog 439; Karda 403; portfolio 13; native identity 4; all four examples targets green. Default migrations remain approval-gated; ISO/general-purpose Pascal completeness, general on-chain Datalog/Prolog, and generic K/q/SQL engines remain explicit non-goals.
- 2026-08-09: Source-identity Waves 0–5 integrated through isolated Luna lanes: all FC01/FC03/FC05 canonical public routes now traverse their normal located parser, language-owned typed IR, and shared backend; public/direct and retained-artifact anti-theater evidence pinned. Controller totals: PasCard 412 / AdaBasic 404 / CardaLog 438 / Karda 402; backend 102; portfolio 13; native identity 4.
- 2026-08-09 (Wave 6): fresh lane skeptics corrected CardaLog/Karda option-value compatibility, moved PasCard envelope measurement onto the public route, added AdaBasic all-flagship parallel determinism, and exposed opt-in Karda map output. Remaining identity gaps are now explicit approval or artifact-policy boundaries in the active table, not completion claims.
- 2026-08-09 (Wave 6 close): isolated Luna lanes added public parallel-compilation proofs for PasCard FC01/FC03 (32 domains), CardaLog FC01/FC03/FC05 (24 domains), and Karda FC01/FC03/FC05 (24 domains). AdaBasic ordinary legacy commands now reject canonical `CONTRACT` with an actionable `compile-contract` diagnostic without changing legacy `PROGRAM` output. The combined backend/frontend/portfolio/identity/example gate passed at PasCard 413 / AdaBasic 406 / CardaLog 439 / Karda 403.
- 2026-08-06: Matrix initialized.
- 2026-08-06: S-SC `Sc_fixture` + PasCard C01 SC eval; dedicated family C00–C06 Class A; AdaBasic `Surface` parser; Karda library-exit narrow doc.
- 2026-08-06 (later): PasCard PASC-0/1/3 slice — schema header, require-le / if-eq-accept, Pretty module, ≥40 error corpus, surface C01+C06 SC eval tests; `make test-pascard` 103 OK (`pascard-mvp.log`).
- 2026-08-06 (later): AdaBasic ABAS-0/2 — IF surface, REQUIRE >=/=, pretty, error corpus, `c01_from_sc_fixture`; `make test-adabasic` 22 OK.
- 2026-08-06 (later): CardaLog CLOG-2 recovery-vault policy fixture + compile/explain; 18 OK. Karda 21 OK (library-exit remains).
- 2026-08-06 (later): PasCard multi-line `case`/`if-eq|lt|le` blocks + located errors; `c01_case_redeemer` SC accept/reject; family C01 real host IF body; test-pascard 108 OK.
- 2026-08-06 (later): PASC-1 type enum + require-schema-lock fingerprint; c03_schema_lock example; test-pascard **113 OK**.
- 2026-08-06 (later): PASC-2 `Host_eval`; PASC-3 live SC fixtures with residual fixture Vars (accept+reject); test-pascard **118 OK**.
- 2026-08-06 (later): PASC-0 Menhir primary path (`lexer.mll`/`parser.mly`) + RD fallback; parity tests; test-pascard **121 OK**.
- 2026-08-06 (later): Family C01 reject fixture + Class A 8/8; `c01-agreement.sh` S-036 accept/reject evidence; pascard-mvp.log 121 OK.
- 2026-08-06 (later): PASC-1 record types (`type Name record …`) + fingerprint API; test-pascard **124 OK**.
- 2026-08-06 (later): PASC-1 variant types (`type Name variant …`) + c01_variant_action SC eval; test-pascard **127 OK**.
- 2026-08-06 (later): PASC-2 pure `function`/`add`/`call` + residual PAdd; c01_function_threshold; test-pascard **130 OK**.
- 2026-08-06 (later): Menhir function headers + let=expr; lexer hex/keyword fix for `add`/`call`; test-pascard **131 OK**.
- 2026-08-06 (later): PASC-2 multi-stmt block functions + statement call; c01_block_function; test-pascard **133 OK**.
- 2026-08-06 (later): Menhir block `function…end-function` (body-stream Fun items; no header S/R); test-pascard **134 OK**.
- 2026-08-06 (later): Nested if/case inside Menhir block functions; leading newline before program; test-pascard **136 OK**.
- 2026-08-06 (later): PASC-2 definite-assignment analysis (`assign.ml`, wired in `Lower.to_cps`); test-pascard **140 OK**.
- 2026-08-06 (later): PASC-1 Constr-style `when Claim` tag-index resolve (host, no TSelect); c01_variant_action; test-pascard **142 OK**.
- 2026-08-06 (later): PASC-1 **`Host_codec`** schema product Data (Constr 0) encode/decode roundtrip, missing/arity errors, inject_lets + host/BE-009; test-pascard **147 OK** (`pascard-mvp.log`).
- 2026-08-06 (later): S-036 shared C01 teaching vectors + `c01_reject_deadline`/`lovelace` fixtures; agreement pass=4; test-pascard **150 OK**.
- 2026-08-06 (later): S-SC embed **Just VestingDatum** in Spending ScriptInfo; decode recovers deadline/beneficiary; Host_codec layout agreement; test-pascard **151 OK**.
- 2026-08-06 (later): PASC-4 **`Bound_coll`** host bounded lists + threshold-treasury residual; Data→c01 eval path; test-pascard **153 OK**; example `c04_threshold_host` labeled uncosted.
- 2026-08-06 (later): PASC-0 Menhir **nested if in case arms** + **variant/enum exhaustiveness**; Menhir-only examples+fixtures corpus; test-pascard **156 OK**.
- 2026-08-06 (later): ABAS-0 multi-line **IF … THEN / ELSE / END IF** surface; test-adabasic **23 OK**.
- 2026-08-06 (later): PASC-0/1/2 **`Ne`/`require-ne`/`if-ne`**, bool operands, **`when Claim(amount)`** payload surface (tag match; bind host-doc); example `c01_payload_when`; test-pascard **159 OK**.
- 2026-08-06 (later): residual **Var/Bool PEq** via 0/1 int encoding; Menhir **six purposes** compile; test-pascard **160 OK**.
- 2026-08-06 (later): PASC-4 surface **`bound`/`require-len`/`threshold … of …`**; RD case exhaustiveness parity; test-pascard **161 OK**.
- 2026-08-06 (later): PASC-4 **`list name v1 v2…`** surface (host fold vs bound; injects `name_len`+`present`); example `c04_list_threshold`; test-pascard **162 OK**.
- 2026-08-06 (later): PASC-0 **`require … and require …`** chains (Menhir+RD); Seq flatten in lower; SC fixture and-chain residual; example `c01_require_and`; test-pascard **163 OK**.
- 2026-08-06 (later): PASC-0 **`require-gt/ge` + `if-gt/ge`** (desugar to flipped Lt/Le); error corpus bound/list/threshold; example `c01_require_gt`; test-pascard **164 OK**.
- 2026-08-06 (later): PASC-0 **`require-between lo x hi`**; SC `deadline` alias (=deadline_ms) for Host_codec field names; parse.mli refreshed; example `c01_require_between`; test-pascard **166 OK**.
- 2026-08-06 (later): **Process fix** — encoded controller≠FE / GLM worktree law in `Agents.md`, GOAL-LANGUAGES-AMBITIOUS §4, GOAL-PROGRAMME-FULL; remaining FE via WORK ORDER to a task-qualified PasCard worktree (no more controller DIY surface).
- 2026-08-06 (later): **Four concurrent GLM lanes** dispatched (ABAS/KARD/CLOG/PASC) via `m4/scripts/dispatch-four-glm.sh`; controller supervises only.
- 2026-08-06 (later): Worktrees merged to controller HEAD; **four GLM lanes re-dispatched** (PASC/ABAS/KARD/CLOG); controller gates refreshed (pascard **166 OK**, Class A **8/8**, protos 23/18/21).
- 2026-08-06 (later): **Harvested multi-lane residuals** — PasCard `c01_deadline_alias` SC residual (**166 OK**); CardaLog vault reject error-term (**19 OK**); Karda library embedding spike (**23 OK**); merged family/*-dev.
- 2026-08-06 (later): **AdaBasic multi-line EVALUATE** merged (**25 OK**); all four FE residual slices harvested (PASC 166 / ABAS 25 / CLOG 19 / KARD 23).
- 2026-08-06 (later): PasCard CLI gate skip for SC-residual examples (`505de5b5` merge); **readiness finalization** — every MVP row `done` or explicit `narrowed`; Constr CEK + full SC Data CEK recorded as **NR-CONSTR-CEK** / **NR-SC-DATA-CEK**.
- 2026-08-06 (later): Harvest AdaBasic `8b53cdba` EVALUATE pretty round-trip + arm tests (**28 OK**); verification re-run: pascard 166 / adabasic 28 / cardalog 19 / karda 23; Class A 8/8; c01-agreement pass=4.
- 2026-08-06 (skeptic fix): **ABAS-2 BE-009** — `evaluate_program` / `eval_c01_sc_fixture` + `source_map_v3`; tests observational accept/reject (**29 OK**). **S-036** — `test/family/test_c01_agreement.ml` Eval_reference both sides; `c01-agreement.sh` executes OUnit (**pass=5**). CardaLog vault + Karda embedding **Eval_reference**. Readiness rows re-evidenced honestly.
- 2026-08-06 (skeptic fix): **PASC-3 C06 reject** — `c06_mint_reject_redeemer_fixture` + `c06_mint_reject_lovelace_fixture`; live `c06_live_sc` + surface `c06_mint_sc` BE-009 Failure; readiness footer **29 / pass=5**.

## FE LSP (DEF-022 / G5) — multi-year deferral

**Status (2026-08-07):** **deferred** — not product residual bar.

| Language | LSP |
|----------|-----|
| CABOL `.cabol` | **shipped** (`cabol-lsp`) |
| PasCard / AdaBasic / Karda / CardaLog | **absent** — no FE language server this year |

Reopen only under a dedicated tooling goal. Do not claim FE IDE parity.

## W5-027 PasCard / FE LSP — explicit multi-year deferral (Wave 5)

**Status (2026-08-07):** **wontfix / deferred** for product residual + spirit wave gating.

| Claim | Reality |
|-------|---------|
| CABOL `.cabol` LSP | **shipped** (`make lsp` / `cabol-lsp`) |
| PasCard LSP beachhead (parse + hover/completion) | **not shipped** this wave |
| AdaBasic / Karda / CardaLog LSP | **absent** |

**Forbidden claims:** FE IDE parity, “PasCard has LSP”, multi-language language servers.

Reopen only under a dedicated tooling goal with W5-027 skeleton scope. Spirit/ergonomics work proceeds via CLI diagnostics + residual honesty labels.

## Gap-closure W1 stage (2026-10-03) — value/multi-asset + redeemer payload binding

All nine P0 lanes merged at the W1 boundary (each review-ACCEPTed by an
independent GLM-5.3 reviewer, merged through the serial gate: build -j 1,
failure-set test gate, five locked-fixture pins, language-scoped sweep
154/154 HOLD each; full-corpus boundary sweep 770/770 HOLD, 0 REGRESS —
`gap-closure-2026-10-03/sweep-w1-boundary.jsonl`):

- cabol: 11 new value/multi-asset CALL probes (per-asset sums, censuses,
  distinct-asset enumeration, positional nth-input/output reads);
  compile-level tests per CALL name in both bounded/unbounded configs.
- pascard: five value/token predicates (OutputPaysAssetAtLeast,
  AssetPaidToAtLeast, OutputPaysLovelaceAtLeast, MintsAssetAtLeast,
  SpendsAssetAtLeast) + Context.Redeemer.Tag/.IntField/.BytesField
  (incl. the with_redeemer_tag substrate combinator, ACL-amended
  dwfq-a796225f-1); value-predicate x redeemer composition refuses
  located (documented, W2 S-C substrate will lift it).
- adabasic: four REQUIRE value predicates (OUTPUTS/INPUTS/MINTS_.._AT_LEAST,
  OUTPUT_PAID_ANY_ASSET) + SELECT CASE REDEEMER payload binds
  (CASE Label (Name AS Type)); no-bind ABA-12 form byte-identical.
- karda: 8 checked tx[...] value views (lovelace/asset sums at party or
  anywhere, minted quantity, party counts; `script` party refuses naming
  the I-* dependency) + sanctioned on-dispatch payload binds (equality).
- cardalog: six value relations (tx_output_value/lovelace, tx_input_value,
  tx_mint, sum_output/input_asset) + constr_redeemer(Tag, Fields)
  clause heads with per-field decode legs.
- Known deferrals (recorded, W2+): own-script identity (I-*), output-datum
  reads (D-*), strict payload compares and predicate/legacy-leg mixing
  (S-C substrate), shells-3/4 spellings (Q-R route landing).

## Gap-closure W2 stage (2026-10-04) — identity, datum reads, fences, arithmetic

All 21 W2 lanes merged at the boundary (17 serial merges by the wave
agent + controller-ruled resolutions at tp/mp/ia/dk/tk/mk; every lane
review-ACCEPTed — 11 round-1, 9 round-2 after revise, M-A round-3 after
its LET-bind fix; full gates per merge; **boundary sweep 770/770 HOLD,
0 REGRESS** — `gap-closure-2026-10-03/sweep-w2-boundary.jsonl`):

- **Identity (I-*)**: own-script credential/hash + bytewise equality in
  all five languages (I-A's round-1 spoofing bug — index-only own-input
  match — caught by review, fixed, regression-proven).
- **Datum (D-*)**: continuation-datum reads in four languages (the
  escrow-ladder pattern end-to-end) + D-S's datum-schema library (135
  mined modules, 122 recorded shapes, cabol resolution hook).
- **Fences (T-*)**: validity upper bounds + strict/non-strict fences +
  infinite-bound fail-closure in all five (T-K's NegInf code/doc
  mismatch fixed in code; T-A/M-A's recognition-overreach additive-only
  breaches caught by review and fixed with byte-identical base
  artifacts restored).
- **Arithmetic (M-*)**: mul/div/mod in all five with check-time
  literal-zero refusals and runtime zero-divisor fail-closed rejects;
  M-K's dropped host-domain guard restored (out-of-domain literals
  refuse located again).
- **S-C**: the four W1-blocked substrate combinators (leaf fragments,
  bound compares, threshold counts).
- **Cross-lane unifications landed at merge** (recorded in merge
  commits): karda's Atom model carries M-K arith trees + M-P cmp +
  T-K fences on one record — arithmetic validity-fence bounds
  (deadline*2 >= tx[validity;to]) now lower, a capability no single
  lane expressed; pascard's routes compose (V-P predicates x R-P
  operands refuse located per documented posture; M-P arith x T-P
  fences per the Option A ruling).
- Registers: five sections amended verbatim (21 proposals); diagnostic
  registers renumbered where same-base lanes raced (adabasic
  E2262-E2278, cardalog E2920-E2960 sequential; PC-03 re-pinned).
- Known deferrals (recorded in lane reports): datum-field arithmetic in
  adabasic CONTEXT bodies (needs one substrate combinator), named
  datum-module access in pascard (D-S landed after D-P), route landing
  (Q-R) for the locked surface itself.

## Gap-closure Q-R stage (2026-10-04) — route landing (the locked surface reaches the shipped routes)

Five lanes land the locked FC01 surface on the base routes,
per-language-additively. The stage's regression gate is the 618-row
accepted-pending-route re-verification (route flips are the deliverable):
**516 rows flipped to `accepted`**, 102 honest residuals recorded with
first-error classes (`sweep-qr-final-reverification.jsonl`, 2dd36f6f8).

- **cabol** — base `parse` accepts the locked surface (CBL-33): tagged
  positional LINKAGE, typed USAGEs, `OCCURS DYNAMIC`, `PROCEDURE DIVISION
  USING SCRIPT-CONTEXT.`, `IS [NOT] OMITTED` (parse-accepted,
  compile-fail-closed until the lowering lane), VALIDATE forms,
  qualified EVALUATE MATCHING. 152 pascard-side rows unchanged.
- **karda** — `check`/`compile`/`plan`/`audit-normalize` accept and lower
  the locked module form (KRD-22): slash comments, `imports:` resolution,
  policy lambdas, validity views, membership `in`, comparisons with the
  integer-width ordering law, `1b`/`0b`, the spending combinator with
  datum tag/arity fixing, export registration. A6
  `accepted-pending-route` retired for these forms.
- **cardalog** — `check` accepts the locked module surface (CLG-21):
  module directives, traversal bounds (CLOG-E3005 class), schema-checked
  heads, imported relation set with mode-flow grounding, strict `From >
  t`; renders `cardalog.locked.manifest.v1`. `compile` still refuses
  locked modules (CLOG-LOCKED-ROUTE) — cardalog artifacts stay
  `accepted-pending-route` for lowering.
- **adabasic** — base `parse` accepts the locked skeleton (ABA-27):
  undotted `TARGET PlutusV3`, `USES` one-per-line, `VALIDATOR` +
  `SPENDING CONTEXT` purpose line, initialized typed `DIM` (compile-gated
  ABAS-E2279 on datum modules).
- **pascard** — the locked binding spellings parse (PAS-05 amended):
  `uses`/`plutus v3` headers, dotted locked `params`, the two `as`
  assignments, parenthesized locked predicates.

## Gap-closure W3 stage (2026-10-05) — rewarding boundary in all five + bitwise word policies

Six lanes land the P3 items. Every lane merged through the serial gate
(build -j 1, failure-set test gate vs the 13-signature base with flake
discrimination, 5/5 fixture pins, 154-row per-language sweep HOLD):
gb-cabol e93c8e8c7, xr-cabol 6ff714e86, xr-pascard 5d2846681,
xr-karda c799e21b9, xr-cardalog 3a2fc2620, xr-adabasic 18f0f2186.

- **Rewarding (X-R, five languages)** — the non-spending-purpose gap
  closes for the REWARDING half in every language, identity-from-context
  only (FAM-2): cabol CBL-35 (SCRIPT-PURPOSE REWARDING + reward-credential
  CALL + withdrawal probes), pascard PAS-24 (purpose rewarding + RewardCred
  family, flat-body only), adabasic ABA-28 (REWARDING CONTEXT purpose
  line + WITH PAYLOAD AS + the four REWARD_* legs; round-1 REJECT fixed —
  shape-walker arms, exact {0,1} tag membership proven load-bearing,
  honest report — focused round-2 review ACCEPT), karda KRD-23
  (rewardingValidator with datum-declared credential), cardalog CLG-22
  (reserved rewarding relation family, checked route, pending-route for
  lowering).
- **Bitwise (G-B, cabol CBL-34)** — the CC-0100 shape: fail-closed
  equal-length BYTESTRING-XOR/AND/OR policy spellings + width-honest
  INTEGER-TO-BYTESTRING/BYTESTRING-TO-INTEGER; legacy zero-extension
  spellings remain theorem-corpus-only.
