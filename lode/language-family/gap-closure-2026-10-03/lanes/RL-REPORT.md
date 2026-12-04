# R-L LANE REPORT — cardalog redeemer-payload clause schema (`constr_redeemer`)

Lane R-L, gap-closure 2026-10-03. Worktree `cabol-rl-gap01`, branch
`family/rl-gap01`, branch point `15406823b` (base for pre-existing-breakage
evidence: `0de2afb39`, the lane's checkout base; WO-named diff base
`28895d532`). Review: round 1 independent GLM-5.3 fresh-context review
(dossier `lode/critical-review/gap-closure-w1/rl/REVIEW.md`) — **REVISE**;
this revision is the round-2 fix round applying that dossier plus the
controller rulings. Round-2 findings dispositions are recorded in §6a.

## 1. Summary

**What was added.** `constr_redeemer(Tag, Field…)` — a reserved,
schema-checked relation in the `tx_redeemer_constr/1` family that lets a
CardaLog entry clause pattern-match the redeemer's constructor tag AND bind
its payload fields as typed Out variables. The author's own declaration is
the schema (`pred constr_redeemer(integer::in, <field>::out, …) is
semidet.`): argument 0 is the constructor tag as a `integer::in` pattern
position (declared In — the tag is a pattern position; a variable tag
passes the declarative checker and is refused by the route itself with
located CLOG-E2902, per round-1 review F3), arguments 1.. enumerate the
payload fields positionally as
`integer::out` (integer field) or `payment_key_hash::out` (byte field,
usable as a signer key). Tag mismatch is ordinary clause failure: multiple
clauses over one entry predicate lower to one dispatch arm each, and a
context matching no arm rejects. `_`-prefixed fields are the CLG-05 ignored
spellings and are still schema-checked (LD-D1: every enumerated field is
projected and decoded even when ignored).

**Files touched** (all inside the ACL):

- `src/cardalog/constr_redeemer_head.ml` / `.mli` (new) — marker, schema
  check, clause walk, plan, and the fragment lowering; owns diagnostic codes
  CLOG-E2900..E2909.
- `src/cardalog/family_ports.ml` — one hook: `Constr_redeemer_head.try_compile`
  is tried FIRST in `try_compile_checked`'s recognizer list; programs without
  the marker fall through unchanged (additive-only).
- `src/cardalog/cardalog_tooling.ml` — round 2 (review F2): one additive
  match arm admitting the route's CLOG-E29xx range in `is_family_fe`, so the
  route's located refusals surface on the default `cardalog compile` route.
- `src/cardalog/dune` — added `constr_redeemer_head` to the library modules.
- `test/cardalog/test_constr_redeemer_head.ml` (new) + `test/cardalog/dune`
  stanza — 24 value-level tests (round 2 adds the CLI refusal test and the
  diagnostic-location tests).
- `test/cardalog/test_ox_h11_installed_client.ml` — round 2 (review F1): the
  new public module landed in that suite's sanctioned baseline/strip tables
  (its own mechanism), so a forced run against a current `@install` tree
  passes.

**Commits.**

- `69614af7e` gap-closure(rl): constr_redeemer clause schema relation + family-port recognizer
- `8fa7101d6` gap-closure(rl): constr_redeemer value-level tests + route hardening
- (round 1 commit) lane report
- `b62ab28cf` test(cardalog): land constr_redeemer_head in the OX-H11 installed-API pins (review F1)
- `f48b8a786` fix(cardalog): surface located CLOG-E29xx route refusals on the default compile route (review F2)
- `3f9d188` fix(cardalog): located inventory refusals, second-occurrence duplicate tag, corrected projection comment (review F4/F5/F6; F8 probed)
- (this commit) lane report round 2 — honesty corrections + finding dispositions

**Route honesty (stated up front).** `dune exec cardalog -- check` accepts
ONLY the L-C2 bounded-auth shape (`prepare_bounded_auth_structured` →
`Bounded_auth_plan.build_structured`, which requires `tx_signatory` +
allow/deny + exactly one authorization rule; WO-RL constraint 4's
"check-positive via `cardalog check`" is therefore not reachable by ANY
general-surface program — `cardalog check` on the pre-lock exemplar
`FC05-vault-claim-cancel/cardalog/dispatch.clog` exits 1 with
`CLOG-LC2-E-SHAPE`, as it did before this lane). The new form ships on the
general typed route: programs using it check through
`Syntax.parse` → `Checked.check_declarative_program` → the new recognizer
and compile via `dune exec cardalog -- compile` with a sourced residual and
source map. On the default compile route a marked-but-malformed program now
surfaces the route's LOCATED CLOG-E29xx refusal (round-2 review F2 fixed the
bounded-auth fall-through whitelist; before the fix the stale unlocated
bounded-auth envelope replaced it). Every existing program's route outcome is
unchanged: the recognizer returns `None` without the marker (test
`unmarked programs still route as before` exercises the fall-through through
`Family_ports.try_compile`), and the locked fixture's `check` diagnostic is
byte-for-byte the recorded baseline (§4).

## 2. Semantics table

| Form | Surface spelling | Argument types | Return / binding | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|---|
| Redeemer payload schema | `pred constr_redeemer(integer::in, integer::out \| payment_key_hash::out, …) is semidet.` | arg 0 = tag (`integer::in`, must be a non-negative literal at the goal); args 1.. = payload fields | binds each field variable (Out) at the goal; `_`-prefixed fields bind but may stay unconsumed | `dispatch_redeemer_constr` with one arm per clause (exact tag `PEq` + exact field-arity list check), then `with_redeemer_field` per enumerated field (`UnIData` for integer, `UnBData` for bytes), then the clause legs | wrong tag/arity on the redeemer = ordinary clause failure (next clause tries; no arm = reject "no constr_redeemer clause matches"); field of the wrong Data shape at its schema type = decode failure = reject (fail-closed) |
| Tag pattern position | `constr_redeemer(1, …)` | integer literal | the clause's dispatch tag | compile-time `constr_tag` on the arm | negative/oversized literal refused CLOG-E2902 at the literal; a non-literal (variable) tag passes the declarative checker and is refused by the ROUTE with located CLOG-E2902 at the tag — the checked In discipline does not fire on the CLI-reachable declarative path (round-1 review F3 corrected this row's mechanism) |
| Integer payload field | `…, integer::out)` used as `tx_validity_lower(L), L >= Field` (or `Field <= L`) | integer | binds the decoded `IData` | `validity_starts_at_or_after_bound ~deadline_var:<field binder>` (literal deadline: `validity_starts_at_or_after`) | unbound deadline variable refused by the route at the operand (CLOG-E2909, CLG-07 grounding); wrong direction (`L <= Field`) refused CLOG-E2909; field decode failure rejects on-chain |
| Byte payload field | `…, payment_key_hash::out)` used as `tx_signatory(Field)` | payment_key_hash (28 bytes) | binds the decoded `BData` | `signer_present_bound ~pkh_var:<field binder>` (complete-list bound walk) | non-signer = reject "required redeemer-field signer did not sign"; non-bytes field decode failure rejects |
| Ignored field | `constr_redeemer(2, Who, _Memo)` | any declared field type | CLG-05 named ignore | still projected and decoded at its declared schema type (ignored ≠ unchecked, LD-D1) | wrong type/arity of an ignored field still rejects |
| Payload schema misuse | declaration/goal mismatches | — | — | — | located: schema term not `integer::out`/`payment_key_hash::out` CLOG-E2900; arity conflict at parse (grammar arity law, clause span); string literal in an integer field CLOG-E2002 at the token; unsupported body goal CLOG-E2904; mixed/plain heads on the entry CLOG-E2906; extra declarations/facts/queries CLOG-E2905 |

**Body language (fail-closed beyond it):** `tx_signatory(Field)` and the
`tx_validity_lower(L)` + comparison pair are the only supported post-pattern
goals; anything else in a marked program is refused with a located route
diagnostic (a recognized program never falls through). The route fixes
purpose = Spending (the clause-head validator idiom of CLG-03/CLG-04).

**Execution-order note (round-1 review F4, documented per the ruling —
semantics unchanged):** the post-pattern legs lower nested last-first, so the
LAST listed leg runs first at runtime; every leg is a conjunctive pure guard
and every payload field is projected and decoded before any leg consumes a
binder, so accept/reject is order-independent — only the reject-message
priority is reversed.

**Position on "clause head":** the WO's locked-surface spelling puts the
redeemer pattern inside the entry's head
(`claim(script_context(TxInfo, constr_redeemer(1, [Choice]), …))`). That
locked head form is not parseable by today's route at all (the locked
fixture still rejects at `1:33`), and the typed surface's checker law
CLOG-E2007 ("head variable is not bound by a successful positive body goal")
plus its In/Out mode discipline are what made the shipped spelling the
faithful pre-lock equivalent: the schema goal opens the entry clause's body
and binds the payload variables there, exactly as `tx_redeemer_constr/1`
does (CLG-08 exemplar `selected_claim(Action) :- tx_redeemer_constr(A), …`).
The REGISTER PROPOSAL records this as the sanctioned pre-lock spelling;
migrating the pattern into a literal locked-surface head belongs to the
route-landing lane, not this one.

## 3. Test evidence

All builds/tests serialized per the host-load law
(`DUNE_CACHE=enabled direnv exec . … -j 1`).

- **Library + workspace build:** `direnv exec . dune build -j 1` → exit 0.
- **Lane test suite:** `direnv exec . dune test -j 1 test/cardalog/test_constr_redeemer_head`
  (via `dune exec …test_constr_redeemer_head.exe`) tail (round 2, 24 tests):

  ```
  ........................
  Ran: 24 tests in: 0.38 seconds.
  OK
  ```

  Coverage: check-positive head shapes (tag-only; tag+one Int field;
  tag+bytes field; ignore-variable fields), multi-clause tag dispatch, the
  semantic eval matrix on concrete Constr redeemers built over
  `Sc_fixture.to_script_context_data` (bound field reaches a validity
  comparison at/above/below the bound, mirrored `Field <= L` spelling; bytes
  field as signer key; wrong tag rejects; field-count mismatch rejects;
  field-type decode failure rejects; non-Constr redeemer rejects),
  located diagnostics (CLOG-E2900 tag-mode schema refusal at its span;
  CLOG-E2900 unsupported `some_blob` field schema; CLOG-E2902 negative tag
  at its literal (line 3); CLOG-E2904 unsupported body goal; CLOG-E2906
  mixed entry heads; CLOG-E2909 unground comparison operand naming `` `D` ``
  at line 5; CLOG-E2002 string literal in an integer field at 3:32;
  parse-level arity-conflict position at 3:13; the scheduling checker's
  CLOG-E2003 CLG-07 law at 5:64), artifact discipline (source map present,
  names the input file, deterministic re-compile), the unmarked-program
  regression through `Family_ports.try_compile`, and the round-2 additions:
  the CLI-level refusal test (`cardalog compile` on a marked-but-malformed
  program surfaces located CLOG-E2902 at the clause line, not the stale
  bounded-auth envelope — review F2), the inventory refusals located at the
  offending declaration/fact (F5), the duplicate tag located at its SECOND
  occurrence (F6), and the bytes-field-as-deadline checker-first refusal
  CLOG-E2004 at 4:64 (F8 disposition probe).
- **Forced cardalog scope (the F1 check):** `DUNE_CACHE=enabled direnv exec
  . dune test -j 1 --force test/cardalog` against a fully-built
  (`dune build -j 1 @install` current) tree → **exit 0, every cardalog
  suite green**, including `ox-h11-installed-client` with the new public
  module in its pinned tables.
- **Full suite:** `direnv exec . dune test -j 1` → exit 1; the 7 failing
  suites are all OUTSIDE the ACL and are demonstrated pre-existing at the
  base commit `0de2afb39` (fresh worktree, same commands, same failing case
  names). Round-2 rerun at the fixed tree: exit 1 with the SAME 7 failing
  suites — `test/backend` ×2 (`test_constant_provenance`, 2 failures;
  `test_cps_producer_seams`, 6 errors), `test/pascard` ×3
  (`test_threshold_v2`, `test_flagship_envelope`, `test_pc03_installed_api`),
  `test/adabasic` (`test_a4g_fc05_residual`), `test`
  (`blaster_theorem_keywords`) — and **zero failures in `test/cardalog`**,
  this time on a fully-built tree (identified from the run log's dune-file
  refs; log kept at `/tmp/rl_full_test.log` during the round).
  **Honesty correction of this §3 (round-1 review F1):** the
  round-1 report claimed "zero failures in `test/cardalog`" here. That
  claim was FALSE for a fully-built tree: the round-1 author's
  `_build/install` was stale at the moment of the run (the public module
  had been added to the library but `@install` had not been rebuilt), so
  the `ox-h11-installed-client` inventory assertion ran against the OLD
  41-CMI install and passed — the exact partially-built-tree masking mode
  this §3 itself documents for pascard (`pc03-installed-api`) but was not
  re-checked for cardalog. The round-1 reviewer's forced run
  (`dune test -j 1 --force test/cardalog` on a current install) failed
  exactly that suite: 42 installed CMIs vs the suite's pinned
  `baseline_public_cmis` of 41. Round 2 lands the new public interface in
  that suite's own sanctioned baseline/strip tables and the forced run is
  green (bullet above). The 7 failing suites outside the ACL are unchanged:

  | Failing suite (my tree) | Base-commit run |
  |---|---|
  | `test/backend` constant provenance (2) | fails at base (4 errors, same case names, e.g. `constant provenance:6:array equal-value producer/use controls`) |
  | `test/backend` CPS producer seams (6) | fails at base (11 errors, same case names, e.g. `CPS producer seams:13:nested IF preserves child sequence boundaries`) |
  | `test/pascard` threshold-v2 | fails at base (`threshold-v2:18:DEF-H-08 compile --source routes by flag position` — same suite; the failing case index varies with run order) |
  | `test/pascard` flagship-envelope:5 | fails at base, identical case `flagship-envelope:5:native artifact and sizes` |
  | `test/pascard` pc03-installed-api | passes only on a partially-built tree; after `dune build @install` at base it fails exactly as in my tree (1/3) |
  | `test/adabasic` a4g-fc05-residual:12 | fails at base, identical case `a4g-fc05-residual:12:source map references` |
  | `test` blaster_theorem_keywords:2 | fails at base, identical case `test_blaster_theorem_keywords:2:ordinary_names_emit_byte_identically` |

- **Goldens (codegen impact; round-1 evidence, not re-run in round 2 —
  the round-2 edits touch only cardalog diagnostics/tests, outside the
  CABOL golden corpus path):** `direnv exec . make test-golden-uplc` →
  exit 2 with exactly ONE failing golden, `always_accept`; the identical
  single-golden failure (same golden, same exit) reproduces at base
  `0de2afb39` — pre-existing, not from this lane. No golden for cardalog's
  new form was added because examples/goldens outside the ACL are
  controller-owned; the lane's determinism/artifact assertions cover the new
  lowering's output discipline inside `test/cardalog`.
- **Examples (round-1 evidence, not re-run in round 2 — same reasoning as
  the goldens bullet):** `direnv exec . make compile-examples` → exit 2,
  161 ✗ in my
  tree and 161 ✗ at base (identical failure mass; the ✗-list cutoff differs
  by one slot between runs — `examples/complex/prediction_market_outcome_mint.cabol`
  vs `examples/family/contracts/FC02-hello-owner/cabol/ref.cabol` — and both
  files compile green standalone with `cabol -- compile` in MY worktree,
  exit 0, so this is reporting cutoff over the pre-existing `.cabol` failure
  mass, not a cardalog effect; the target only iterates `*.cabol` — CABOL,
  not CardaLog — files).

## 4. Fixture pin check

Digests before and after are byte-identical (re-run at the round-2 tree:
same five digests; all five route exits again exit 1 at exactly the
recorded baseline positions — cabol 10:36, pascard 2:5, adabasic 2:1,
karda 1:1, cardalog 1:33):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog   (matches the CLG register + manifest.json pin)
```

Route exits (before → after, all unchanged):

| Command | Before | After |
|---|---|---|
| `cabol -- parse …cabol` | exit 1, `[CABOL-SYNTAX-ERROR] …cabol:10:36` | exit 1, same |
| `pascard -- parse …pascard` | exit 1, `[PASC-E2001] …pascard:2:5` | exit 1, same |
| `adabasic -- parse …abas` | exit 1, `[ABAS-E2101] …abas:2:1 TARGET requires a dotted target name` | exit 1, same |
| `karda -- check …karda` | exit 1, `karda syntax line 1, column 1: unexpected character` | exit 1, same |
| `cardalog -- check …clog` | exit 1, `CLOG-LC2-E-PARSE: …clog:1:33-1:33: invalid character '['` | exit 1, same (the recorded HARNESS.md baseline) |

## 5. GAP-class retirement claim

- **Census class `redeemer-payload-binding` (cardalog 85 limitation-bullet
  hits, the class named in WO-RL)** — NARROWED, not retired. The form gives
  the locked-surface-in-waiting its typed Constr redeemer field reads:
  tag-pattern dispatch + positional integer/byte payload binding, with the
  bound fields consumed as policy comparisons and signer membership. This
  unblocks the exact LIMITATIONS-bullet shapes the corpus records, e.g.
  "Whole-policy gap: the redeemer payload read (proposal Integer x …) has no
  locked construct — no relation reads an integer redeemer;
  tx_redeemer_constr/1 narrows tags only (CLG-15; CU-110:53-57)" and "Win
  redeemer payload oracleOut … unreachable - tag-only redeemer decode on
  this surface". NOT retired because: list-typed / nested-Constr payload
  fields have no schema term in this lane (only `integer` and
  `payment_key_hash`), and the value-position reads for redeemers under the
  six non-Spending purposes are out of scope (route fixes Spending).
- **CLG-15 register row "redeemer-pattern clause heads (policy-bearing
  redeemer)"** — AMENDED by proposal (§7): the row's "not attested / no
  construct" state is superseded for the typed pre-lock surface by
  `constr_redeemer`, with the tag-fact ladder (CLG-08/CLG-09) staying
  sanctioned as the alternative for tag-only redeemers (per WO design
  constraint 3, superseded ONLY as an option).

## 6. Uncertainties / findings

1. **`cardalog check` does not accept the new form** (see §1 route honesty).
   Making `check` fall through to the general route for these programs was
   rejected because `check`'s fall-through cannot be keyed on the marker
   without either flipping exit codes for pre-existing general-surface
   programs (violating additive-only) or inventing a second manifest schema
   in controller-owned CLI surface. The compile route + evaluation evidence
   is the honest check-positive story for this lane.
2. **Tag binding is pattern-only.** `constr_redeemer(Tag, …)` with a tag
   VARIABLE is refused (CLOG-E2902 documents the In-pattern reading); the
   redeemer tag cannot be bound as a value for later comparison in this
   lane, because the backend fragment set has no "bind the redeemer's tag"
   primitive (only `with_redeemer_value` for bare redeemers and
   `dispatch_redeemer_constr` for tag arms). Adding one is a backend-ACL
   change and is recorded here as the natural follow-up.
3. **Field schema terms are `integer` and `payment_key_hash` only.**
   List-typed, nested-Constr, or `string` fields are refused (CLOG-E2900).
   Corpus bullets needing list-typed redeemer payload (e.g. donation index
   lists) remain gapped.
4. **Body language is deliberately minimal** (signer + validity legs, no
   negation/aggregates/sums/helpers in marked programs — CLOG-E2904/E2905).
   The FC05 datum-product legs (`sum(tx_output…)`) compose at the fragment
   level (`bounded_value_paid_to_at_least_bound`) but are not wired to
   redeemer fields in this lane.
5. **Pre-existing breakage:** the 7 failing suites (§3) and the golden/
   example gate failures all reproduce at base `0de2afb39` outside my ACL;
   none were touched. The suite-level failure counts at base differ
   somewhat from the full-run counts (more cases fail standalone at base,
   e.g. constant provenance 4 vs 2); the failing CASE names at base are a
   superset — consistent with run-order-dependent masking, and in every
   suite the base run demonstrates the failure pre-exists.
6. **Design alternatives rejected:** (a) head-position compounds via
   `redeemer_pattern::in` declarations — blocked by CLOG-E2007/E2009 mode
   law without weakening the shared checker (additive risk); (b) extending
   the L-C2 bounded-auth surface with the form — wrong surface (teaching
   allow/deny shape, fixture redeemer is an integer stand-in, not a Constr);
   (c) a new backend fragment for tag binding — outside the ACL (finding 2).

### 6a. Round-2 review dispositions (dossier `lode/critical-review/gap-closure-w1/rl/REVIEW.md` + controller rulings)

- **F1 (blocking) — FIXED.** `test_ox_h11_installed_client` pins updated
  through the suite's own sanctioned mechanism (baseline_public_cmis +
  baseline_interfaces digest + the CL-H12/WO-K-style strip of the approved
  facade alias, keeping the pre-R-L facade digest); report §3 false
  "zero failures in `test/cardalog`" claim corrected above, with the
  stale-`_build/install` masking recorded. Verified by the forced
  cardalog-scope run against a current install tree (§3, exit 0).
- **F2 (blocking) — FIXED.** `is_family_fe` admits the route's E29xx range
  (one additive match arm — smaller than renumbering, which would churn
  every diagnostic and test); CLI-level test added asserting
  `cardalog compile` on a marked-but-malformed program exits 1 with the
  located CLOG-E2902 at the offending clause line and NOT the stale
  `CLOG-LC2-E-SIGNATORY` envelope.
- **F3 (minor) — FIXED.** §2 tag-pattern row now states the variable-tag
  refusal comes from the route (located CLOG-E2902), not the checked In
  discipline; the declarative checker passes such programs (reviewer's
  probe, confirmed by the route-level CLI test reaching the route).
- **F4 (minor) — FIXED per ruling (document, don't reorder).** The
  backwards projection comment is corrected in code (field 0 wraps
  outermost, last field innermost); the reverse-order leg execution is
  documented once in §2 with the unchanged-semantics reasoning.
- **F5 (minor) — FIXED.** Both inventory refusals locate at the offending
  declaration's / first offending fact-or-query statement's own span
  (cheap: `Checked.statement.span` already existed); pinned by tests at
  lines 1 and 5.
- **F6 (minor) — FIXED (cheap).** Duplicate-tag refusal locates the second
  occurrence; pinned by a test at line 5.
- **F7 (minor) — FIXED.** §7's paste block re-fenced with a 4-backtick
  outer fence so the inner ```prolog block and the DON'T counter-example
  stay inside the verbatim region.
- **F8 (minor) — NOT fixed; finding's premise unreachable (disclosed, not
  waived silently).** Probe (this round, both spellings `Who` and `_Who`,
  through `cardalog check` AND `cardalog compile`): the checked type law
  refuses the bytes-field-in-deadline-position comparison BEFORE the route
  — `CLOG-E2004 … variable `Who` was previously used as payment_key_hash
  and is used as integer here` at the operand span — and every route
  engagement is gated by that same declarative checker
  (`Family_ports.try_compile` → `check_declarative_program`). The route's
  generic shape message for this shape can therefore never surface to a
  user; changing it would add untestable dead code to verified round-1
  logic. Recorded as a route-code comment plus a checker-first regression
  test (CLOG-E2004 at 4:64) instead.

## 7. REGISTER PROPOSAL

Amendment to `sections/cardalog.md` — CLG-15 row (controller applies;
verbatim ready to paste). Replace the row

> | redeemer-pattern clause heads (policy-bearing redeemer) | locked fixture ignores the redeemer (`_Redeemer`, fixture:13); only tag-dispatch over pre-lock relations is attested (FC05/FC06 dispatch) |

with:

> | redeemer-pattern clause heads (policy-bearing redeemer) | typed pre-lock route: `constr_redeemer(Tag, Field…)` (RL-1 below); locked-surface in-head form still pending route (CLG-04 head spelling) |

and append a new rule after CLG-08 (numbering as CLG-08a until the
controller renumbers; proposed id **CLG-20**). The paste block below is
fenced with four backticks so the inner ```prolog block stays verbatim
(round-1 review F7):

````markdown
### CLG-20 — Redeemer payload binding: `constr_redeemer(Tag, Field…)` (typed route; pending locked-surface route)

**DO** declare the payload schema as the relation's own declaration and open
each entry clause with the schema goal; the tag is a `integer::in` pattern
position (a non-negative literal), the payload fields are positional
`integer::out` / `payment_key_hash::out` variables, and `_`-prefixed fields
are the CLG-05 ignores (still schema-checked, LD-D1):

```prolog
pred constr_redeemer(integer::in, payment_key_hash::out, integer::out) is semidet.
pred claim(payment_key_hash::out) is semidet.

claim(Who) :- constr_redeemer(1, Who, Deadline), tx_signatory(Who),
              tx_validity_lower(L), L >= Deadline.
```

One clause per action (CLG-03); a tag mismatch fails the clause and lets the
next try; a redeemer with the wrong field count or a field that does not
decode at its declared schema type rejects fail-closed. Consume a bound
field only after it binds (CLG-07): the deadline of the validity comparison
and the key of `tx_signatory/1` are the sanctioned consumers.

**DON'T** put a variable in the tag position expecting it to bind (the tag
is a pattern; CLOG-E2902), enumerate a field whose schema term is not
`integer::out` or `payment_key_hash::out` (CLOG-E2900), mix pattern clauses
with plain heads on one entry predicate (CLOG-E2906), or keep the CLG-09
"separate programs for payload-bearing redeemers" rule of thumb as
mandatory — it is superseded AS AN OPTION by this form; the tag-fact ladder
(CLG-08/CLG-09) stays sanctioned for tag-only redeemers. On the locked
surface (module skeleton + `script_context(…)` heads) the in-head spelling
of this pattern is still CLG-15-pending-route; do not hand-write the locked
head form into typed-route artifacts.
````
