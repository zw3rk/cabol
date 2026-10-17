# SC-REPORT — Lane S-C (residual fragment additive combinators (substrate))

Gap-closure 2026-10-03, Stage W2. Worktree
`/Users/angerman/Projects/zw3rk/cabol-sc-gap01`, branch `family/sc-gap01`
(branch point: controller HEAD at W2 dispatch = `ac04a625e`, the W1-merged
wave). Work order: `work-orders/WO-S-C.md`; common laws:
`work-orders/COMMON-LAWS.md` (binding).

## 1. Summary

One substrate lane, three exported combinators (plus one private helper) in
`Residual_sc_fragment` — the additive seams the W1 lanes recorded as their
ACL-blocked follow-ups. No frontend wiring (consumers are not this lane); no
existing combinator signature, behavior, or emitted CPS changed.

| New entry point (all `Residual_sc_fragment`) | Unblocks |
|---|---|
| `leaf_term` — the leaf-fragment constructor | V-P mixing wall (VP-REPORT §6.1: "exposing a fragment-from-term seam … would let a later lane wire composition"), V-A mixing wall (VA-REPORT §6.2: "giving the CONTEXT route a lane-V-A leaf fragment constructor in `Residual_sc_fragment`") |
| `bound_int_at_least` — bound-vs-bound `>=` | R-K §6.1 (payload `>=`; the exact primitive R-K named), R-P §5 (`bidAmount > highestBid` two-read comparisons) |
| `bound_int_greater_than` — strict `>` twin | R-K §6.1 (payload `>`) |
| `bounded_authorized_signer_count_at_least_bound` / `..._bound_in_context` — CountUnique threshold from a bound variable | R-P §5 ("a CountUnique `>=` threshold read from the redeemer — the enrolled fragment exposes no threshold-from-bound-variable combinator (`bounded_authorized_signer_count_at_least_bound_in_context` does not exist)") — this exact name now exists |

Files touched (all inside the ACL):

- `src/backend/residual_sc_fragment.ml` + `.mli` — the three combinators
  with full contract docs; private `term_mentions_var` scan (reuses
  `reserve_term_names`); private `threshold_nonnegative_guard` (the
  `paid_nonnegative_guard` idiom applied to the live CountUnique threshold).
- `test/backend/test_sc_gap_combinators.ml` (new, 15 OUnit cases) +
  the stanza for exactly this file appended to `test/backend/dune`
  (no existing stanza or test file modified).
- `lode/language-family/gap-closure-2026-10-03/lanes/SC-REPORT.md` (this file).

Commits on `family/sc-gap01`:

1. `d93814054` — gap-closure(sc): additive substrate combinators for the W1
   follow-ups
2. `e4ca29bdf` — gap-closure(sc): value-level tests for the substrate
   combinators
3. `a7d0fe4b2` — gap-closure(sc): in-context count-bound twin takes a
   trailing unit (the `signer_present_bound_in_context` `unit ->` terminator
   convention, so `?max_signatories` erases; test call sites updated)
4. (this commit) — gap-closure(sc): lane report

## 2. Semantics table

| Combinator | Arguments | Return | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|
| `leaf_term ~scope ~context_var ~site ~term` | a frontend-lowered CPS predicate leg (built with `Cps_builder` in the FE), the program's context variable, a source site | `fragment` (leaf; no `success` — that is what makes it a leaf) | validates the term under the module's total `No_fields` invariant and wraps it verbatim as a fragment body with the site retained as non-use-site source-map evidence; composition is term-level continuation chaining | constructor-time rejects (fail closed, `Error`): `A4G-E-FIELD-SELECT` for a `TSelect` under `No_fields`, `A4G-E-CONTEXT`/`A4G-E-SITE`/`A4G-E-SCOPE` for malformed coordinates; at finalization, a leaf whose term mentions `context_var` finalized without any gating leg raises `A4G-E-UNGATED-CONTEXT` (the S-02 backstop) instead of emitting a purpose-unguarded validator |
| `bound_int_at_least ~left_var ~right:(`Literal n | `Bound var`)` | left: bound decoded integer; right: residual integer literal or second bound variable | `success: fragment` | one `letcont` + `if`: `leInteger right left` (i.e. `left >= right`) continues into `success.body`, else `TError reject` — the primop argument order encodes the comparison flip | value not an integer errors `unIData`-family at run time (fail closed); unbound variable is a caller contract violation (the module reserves/checks names it generates; FE-lowered variables are the FE's binding duty) |
| `bound_int_greater_than` | same | same | `ltInteger right left` (`left > right`); equality rejects | as above |
| `bounded_authorized_signer_count_at_least_bound` | `authorized` (compile-time distinct nonempty keys), `threshold_var` (bound decoded integer), optional `max_signatories`, five sites, two reject messages, `success` | `fragment` | the shared CountUnique walk: compile-time authorized axis as `List Data`, per-key membership over the live signatories, distinct-key count, then `threshold_var <= count` continues into `success` — with a hoisted runtime `0 <= threshold_var` guard before the walk | a **negative live threshold rejects** with the leg's `reject` message (a negative `threshold <= count` would be trivially true — the module's live-bound fail-closed convention, same as `paid_nonnegative_guard`); a live threshold above the authorized cardinality is simply never satisfiable (the count cannot exceed the distinct-key axis); malformed signer elements error the decode builtin (fail closed); `max_signatories` overflow rejects with `overflow_reject` as before |
| `bounded_authorized_signer_count_at_least_bound_in_context` | an owned `decoded_context` (signer list already validated by `with_decoded_context`), rest as above | `fragment` | identical walk over `context.raw_signatories`, no re-decode of the context prefix | as above; plus the owning context's purpose gate applies (the fragment is owned and must close through the context callback) |

`leaf_term` S-02 contract (the one design decision reviewers should
scrutinize): the leaf itself records **no** purpose gate — it is a leg, not a
program. If its term mentions `context_var` (scan via
`reserve_term_names`), the leaf carries the S-02 context obligation, so
`term` raises `A4G-E-UNGATED-CONTEXT` when the leaf is finalized alone. A FE
composes it under any leg that records a gate (`signer_present`, the datum
walk, `with_decoded_context` — outermost explicit guard wins) or under an
explicit `declare_purpose`. A context-free term finalizes bare like
`unit_success`. Shadowing note: a term that let-binds its own variable spelled
like the context variable counts as context-reading (the scan is
conservative in the fail-closed direction).

Internal change (private helper, no exported signature touched):
`bounded_authorized_signer_count_at_least_core` now takes the threshold
operand as a CPS term (`~threshold_term`) instead of an `int`; both existing
wrappers pass `i threshold_sp threshold`, so their emitted CPS is identical —
pinned by the pre-existing suites and the `test_count_int_threshold_sibling_unchanged`
case.

## 3. Test evidence

All commands serialized per the host-load law (`DUNE_CACHE=enabled`, `-j 1`,
`OUNIT_RUNNER=sequential`, `direnv exec .`), run in this worktree during this
lane.

- Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0 (full
  project; includes the `reg_D4` copy-compile of the modified module).
- New lane suite:
  `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec . dune exec --
  test/backend/test_sc_gap_combinators.exe` → **`Ran: 15 tests in: 0.11
  seconds. OK`**. Coverage: leaf-under-legacy-leg mixed program (accept at
  redeemer 7 + `ben` signed; reject on redeemer 8; reject on wrong signer —
  the V-P/V-A mixing wall, concretely), leaf finalized alone raising
  `A4G-E-UNGATED-CONTEXT`, the same leaf under `declare_purpose` accepting at
  7 / rejecting at 8 / rejecting a Minting context, a context-free leaf
  finalizing bare, leaf-under-leaf composition, leaf constructor error codes
  (`A4G-E-FIELD-SELECT`, `A4G-E-CONTEXT`, `A4G-E-SITE`), `>=` semantics
  (7≥5 ✓, 5≥5 ✓ equality, 4≥5 ✗, datum-minimum 9 flips the same artifact to
  ✗ — live on both sides), literal-operand variant, strict `>` (6>5 ✓,
  5>5 ✗ equality rejects, 4>5 ✗), compare constructor error codes, compare
  binder source-mapped at `file:213` (exact line pinned), CountUnique bound
  threshold (2 ✓ / 3 ✗ / duplicates-count-once ✓ / 0 ✓ / live threshold
  flips ✓✗ on one artifact / threshold-compare binder mapped at
  `file:305`), negative live threshold rejects in all three positions
  (including before the walk with a fully-matching list), author
  `max_signatories` overflow still rejects at any threshold, the in-context
  twin through `with_decoded_context` + `with_spending_datum_in_context` +
  `with_datum_field_in_decoded` (threshold from datum field 0; negative
  rejects; Minting context refused by the gate), CountUnique constructor
  error codes (`A4G-E-CONTEXT`, `A4G-E-AUTHORIZED`, `A4G-E-MESSAGE`,
  `A4G-E-MAX-SIGNATORIES`), and the int-threshold sibling pinning unchanged
  behavior on the shared walk.
- Full gate: `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec .
  dune test -j 1` (whole tree) → exit 1 with **183 test runners, 178 OK,
  5 failing suites, and all five are in the W1-recorded pre-existing set**:

  | failing suite (this run) | this run | pre-existing evidence |
  |---|---|---|
  | `test/backend/test_constant_provenance` | FAILED 10 cases / 2 failures (`:7:array producer/continuation controls`, `:6:array equal-value producer/use controls`) | RK-REPORT §6.6: FAILED at base `28895d532` ("FAILED 10 / 4 — identical"); VA-REPORT §3: 4 errors at base `15406823b` |
  | `test/backend/test_cps_producer_seams` | FAILED 18 / 6 (`:13`, `:12`, `:11`, `:10`, `:1`, `:0` cases) | RK-REPORT §6.6: FAILED at base ("FAILED 18 / 11 — identical"); VA-REPORT §3: 11 errors at base |
  | `test/pascard/test_threshold_v2` (`:15:v2 size and cost envelopes`) | FAILED 19 / 1 | VP-REPORT §3 and RK-REPORT §6.6: fails at base |
  | `test/pascard/test_flagship_envelope` (`:5:native artifact and sizes`) | FAILED 16 / 1 | VP-REPORT §3 and RK-REPORT §6.6: fails at base |
  | `test/blaster_theorem_keywords` (`:2:ordinary_names_emit_byte_identically`) | FAILED 7 / 1 | VP-REPORT §3 and RK-REPORT §6.6: fails at base |

  (`test/pascard/test_pc03_installed_api` and
  `test/adabasic/test_a4g_fc05_residual`, red in the W1 rounds, pass on this
  tree — the controller's PC-03 re-pin commit `e09c16cdf` landed between.)
  `test/backend/test_residual_sc_fragment` (the untouched sibling suite),
  `reg_D4_tails_to_guard` (which copy-compiles the modified module), and the
  new `test_sc_gap_combinators` suite are all OK inside the full run.
  Zero failures attributable to this lane. The full run predates commit 3
  (the trailing-`unit` signature amendment); the amendment touches only the
  new in-context entry point and its own test call site, and the final tree
  was re-verified below.
- Final-tree backend re-verification (after commit 3):
  `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec . dune build -j 1
  @test/backend/runtest --force` → 21 runners, 19 OK — including
  `test_sc_gap_combinators` (15/15), `test_residual_sc_fragment` (69/69),
  `reg_D4_tails_to_guard` (4/4), `test_enrolled_route_bounds`,
  `test_located_backend` — and exactly the two pre-existing failures above
  (`constant provenance` 10/2, `CPS producer seams` 18/6).
- Goldens / examples (additive-only evidence; the WO flags no codegen
  impact, these are the belt-and-braces runs):
  - `direnv exec . make test-golden-uplc` → exit 2, exactly ONE golden
    differs: `always_accept` (`test/golden/always_accept.uplc` wants an
    extra `v3_shape_tail_65` nesting level the current compiler does not
    emit; golden file dated 2026-10-03 23:30, pre-dating this lane).
    **Demonstrated pre-existing**: the identical failure (`FAIL
    always_accept - UPLC differs from golden`, same exit) occurs on a clean
    checkout of the branch base `ac04a625e` (detached build, same command).
    The script stops at the first failure, so the remainder of the corpus is
    not exercised on either tree.
  - `direnv exec . make compile-examples` → exit 2, "examples: 92 passed,
    160 failed" — the failures are the read-only
    `examples/corpus-idiomatic/**` units (the campaign corpus, expected to
    reject on the pre-lock route — the fixture-pin law's recorded posture)
    plus historical `examples/midnight/**` relics. **Demonstrated
    pre-existing**: the base `ac04a625e` run reports the identical "92
    passed, 160 failed" and the sorted failure lists are byte-identical
    (`diff` empty) between this branch and the base.

## 4. Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— before (recorded at the branch point, before any edit) and after (re-run
on the final tree, after the last code commit) **identical**:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
```

Route exits — all five recorded **before** any edit and re-run **after**
(identical; the exit-1 diagnostics are the campaign's recorded pre-lock
baseline, unchanged by this lane):

| Route (COMMON-LAWS command; dune 3.18 spelling `dune exec -- <prog> <args>`) | Before | After |
|---|---|---|
| `cabol parse …cabol` | 1 — `Error: Unknown keyword '0'` (`10:36`) | 1 — same |
| `pascard parse …pascard` | 1 — `[PASC-E2001] …:2:5 syntax error …` | 1 — same |
| `adabasic parse …abas` | 1 — `[ABAS-E2101] …:2:1 TARGET requires a dotted target name` | 1 — same |
| `karda check …karda` | 1 — `karda syntax line 1, column 1-line 1, column 1: unexpected character` | 1 — same |
| `cardalog check …clog` | 1 — `CLOG-LC2-E-PARSE …:1:33-1:33: invalid character '['` | 1 — same |

## 5. GAP-class retirement claim

This is a substrate lane: it retires no census class by itself (no
`census-stage0.json` bullet cites `Residual_sc_fragment` internals). What it
does is un-retire the *mechanism* four W1 classes were blocked on, per the
lane reports:

- **`redeemer-payload-binding`** (karda 27 / pascard 88 / TOTAL 318): the
  strict-comparison remainder R-K recorded ("Strict payload comparisons
  (`>=`/`>`) await a backend bound-vs-bound integer primitive",
  RK-REPORT §6.1/§7) is now implementable by the karda lane's own wiring —
  `bound_int_at_least` / `bound_int_greater_than` are exactly the primitive
  R-K named. The LIMITATIONS-bullet shape "payload (indices,
  amounts-as-identity, choices) readable by equality only — amount ≥ datum
  minimum inexpressible" is unblocked.
- **`redeemer-payload-binding`** (R-P remainder, RP-REPORT §5): the CountUnique
  threshold bullet ("a CountUnique `>=` threshold read from the redeemer —
  the enrolled fragment exposes no threshold-from-bound-variable
  combinator … outside this lane's ACL, including the amendment's two
  files") is unblocked by `bounded_authorized_signer_count_at_least_bound{,_in_context}`;
  the two-read comparison bullet ("`bidAmount > highestBid`") is unblocked by
  the two int comparisons.
- **`value-multi-asset`** (pascard 74 / adabasic 85 / TOTAL 364): the mixing
  refusal both value lanes recorded (V-P: "a value predicate cannot compose
  in one program with a legacy fragment leg"; V-A: "New legs do not mix with
  the older CONTEXT legs in one body") is unblocked at the substrate level by
  `leaf_term` — a FE lane can now lower a predicate leg and hand it to the
  legacy legs' `success`/`body`. The per-language wiring (route dispatch,
  placement rules, located refusals becoming accepted compositions) is each
  language lane's work in its own revise round; until those land, the
  per-language refusals stand and no artifact-level surface changed.

Net acceptance relation: unchanged for every existing program (additive-only;
no existing combinator's lowering changed — the shared walk's threshold term
is the same `i threshold_sp threshold` it always was, and the golden corpus +
sibling suites pin that). New surface accepts strictly what the named W1
follow-ups asked to express; every malformed-data path fails closed (§2).

## 6. Uncertainties / findings

1. **`leaf_term`'s S-02 posture is a design decision, not a given.** The
   module's `term` backstop (`A4G-E-UNGATED-CONTEXT`) was written for a
   future entry point that decodes a context and forgets the gate; `leaf_term`
   deliberately routes into it via a conservative variable-reference scan.
   Alternatives rejected: (a) requiring `~purpose` on every leaf — wrong,
   because a leaf is a leg, and a leg composed under a gated parent would
   then be able to *weaken* nothing but would force redundant purpose
   declarations on mixed programs whose gate belongs to the outermost leg;
   (b) recording nothing — fail-open, a context-reading leaf finalized alone
   would emit a purpose-unguarded validator, the exact S-02 defect. The
   conservative scan's one false positive (a term shadowing the context
   variable's name) fails closed and is documented in the mli.
2. **Optional-argument ergonomics followed the module's own precedents.**
   `bounded_authorized_signer_count_at_least_bound` (scope form) has the same
   un-erasable `?max_signatories` shape as the existing int-threshold sibling
   (callers pass `~max_signatories` explicitly, as the existing suites
   already do); the in-context twin ends in `unit ->`, mirroring
   `signer_present_bound_in_context`, so the optional erases. No new
   diagnostic codes were invented; all rejects reuse the module's existing
   `A4G-E-*` codes and the per-leg caller-supplied reject messages.
3. **`test/backend/dune` was appended to** (stanza for the new test file
   only). The WO's ACL reads "`test/backend/` (a NEW test file only)"; the
   stanza registers exactly that new file and modifies no existing stanza,
   matching the W1 lanes' recorded practice (each shipped "test file (new) +
   dune stanza"). Recorded here for the reviewer.
4. **Pre-existing breakage, demonstrated not fixed.** The full `dune test
   -j 1` is red at the branch point: five suites fail (§3 table), every one
   in the W1-recorded pre-existing set, each proven at-base by the W1 lanes
   (RK-REPORT §6.6 base-vs-branch table; VA-REPORT §3 at-base export
   demonstration; VP-REPORT §3 base round-trip). Beyond the suite gate, the
   two optional gates were demonstrated pre-existing on this tree by direct
   at-base runs: `make test-golden-uplc` fails identically (`always_accept`,
   a golden stale from before the W1 merges) and `make compile-examples`
   reports the identical 92/160 with a byte-identical failure list
   (`examples/corpus-idiomatic/**` pre-lock rejects + `examples/midnight/**`
   relics). No test was weakened, skipped, or edited to pass anywhere in
   this lane; the at-base demonstrations used detached checkouts inside this
   worktree (the controller repo was never written), with a full rebuild and
   return to `family/sc-gap01` after each.
5. **Audit completeness.** The WO names "the three W1 lane reports (V-P, V-A,
   R-K)". The mission also names R-P ("CountUnique thresholds, RP-REPORT
   §5"), so all four reports naming `Residual_sc_fragment` were audited
   (grep over every W1 lane report: only RK/RP/VA/VP mention the module;
   VL/VC/VK/RL/RA do not). R-P §5's third bullet (Boolean redeemer fields,
   nested-Constr projection) names no backend combinator — it is a
   typed-accessor gap on the pascard surface, deferred to V-P by R-P's own
   ruling, and nothing in it lives in this module. R-P §5's first bullet
   (two-read comparisons) is the `bound_int_*` pair. Everything the four
   reports name is either implemented above or recorded here with the reason.
6. **Not done (honest scope):** no FE wiring (constraint 3: consumers are not
   this lane); no grammar/surface change of any kind; `leaf_term` does not
   and cannot verify that a supplied FE term is *closed* under the context
   variable (a term with stray free variables is a caller bug that surfaces
   at finalization as an unbound variable, the same exposure every
   builder-callback in this module already has).

## 7. REGISTER PROPOSAL

Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`
(numbering continues CBL-01..CBL-30). The substrate lane adds no
artifact-writable surface; the rule records that fact so reviewers can cite
it when the FE lanes land mixed-leg composition.

---

**CBL-54 — Substrate composition seam is not surface; mixed-leg programs
cite their lanes, not the backend.** The backend fragment module now exposes
a leaf-fragment constructor (`Residual_sc_fragment.leaf_term`), bound-vs-bound
integer comparisons (`bound_int_at_least`, `bound_int_greater_than`), and a
CountUnique threshold-from-bound-variable combinator
(`bounded_authorized_signer_count_at_least_bound{,_in_context}`) — the seams
the V-P/V-A/R-K/R-P lanes recorded as their ACL-blocked follow-ups
(gap-closure W2, S-C lane). These are **implementation-layer names, not CABOL
spellings**: no artifact may reference them, and no new `.cabol` construct
exists (CBL-25 unchanged). A translation whose policy needs a mixed body
(a value predicate leg composed with a legacy fragment leg) keeps the
CBL-26 gap law until the language's own lane wires the composition and its
register row is amended; when that happens, the artifact cites its language's
sanctioned spelling, never the backend combinator names.

DO (unchanged surface; express the policy in the sanctioned predicates and
record any mixing need as a gap):

```cobol
      * Policy: owner signed AND payout carried the asset.
           VALIDATE SIGNATURE OF OWNER.
      * (value leg: per-language sanctioned predicate spelling, when the
      *  language's register amends to allow mixed bodies)
```

DON'T — invent a spelling for "compose with the fragment route"
(`COMPOSE WITH Residual_sc_fragment.leaf_term`, `USE COMBINATOR
bound_int_at_least`), reference backend identifiers in an artifact or its
LIMITATIONS as if they were language features, or claim mixed-leg
composition before the language's own lane lands it.

---
