## 2026-11-29 lane 94 r32 CardaLog review-r31 N1: per-Apply depth metric fix (branch family/cardalog-count-20261114)

- **FIXED (review r31 N1, lane 94 r32):** the r14 spine-collapse
  assumption is refuted at the encode stage — a 1022-wide flat
  application bracket loads and a 1023-wide one fails pluc
  "Term nesting too deep in flat encode", i.e. the encoder counts
  every `Apply` node with no spine collapsing (the printer's
  one-bracket spelling does not survive into the encoded AST).
  `term_nesting_depth` (src/uplc/optimize.ml:5908-5925; docs
  src/uplc/optimize.mli:242-252) now counts 1 per `Apply` node;
  `Case` counts 1 over the max of scrutinee and branches (1022
  nested cases load, 1023 fail); constants keep the full type-tree
  count; var/builtin/error leaves stay transparent; depth 1024
  loads, 1025 refuses. CABOL CU-059 `-O1` improves under the fixed
  metric (the r14 guard under-counted wide spines as 1, so BASE
  emitted a 1055-deep unloadable artifact; per-Apply counts more and
  HEAD rescues it to a loadable artifact).

- CABOL lane status (lane 94 r32): CU-059 `-O1` (BASE 1055-deep
  unloadable, HEAD rescued to depth 607), CU-229 `-O1`, and CU-044
  (default) are still PENDING — HEAD timed out on the loaded host;
  queue/run evidence lives only in review-r31/xlang2/
  (queue.out, run.sh) and review-r31/REVIEW.md rows 71-73, 115.

## 2026-11-26 lane 94 r30 CardaLog review-r28 REVISE width-rule close-out (branch family/cardalog-count-20261114)

- **FIXED (review r28 B1, ADDENDUM 12(1)/12(8), lane 94 r30):** every
  entry-head binder joins the width analysis at its schema field
  type (the analysis no longer skips entry heads). A valid 56-hex
  minting-policy literal decodes to 28 bytes on every route — facts,
  `=`, helpers, aggregates, disjunction, negation — exactly as
  64-hex txids decode to 32; any other known width refuses located
  `CLOG-E3014`. `P = "<56 hex>"` moves from `CLOG-E3010` (BASE) to
  compiling the decoded bytes. Pinned in-tree in
  `test/cardalog/test_locked_width_slots.ml` (entry policy route
  cells with artifact byte-identity plus a minting pluc value
  battery at default and -O1).
- **FIXED (review r28 B2, lane 94 r30):** `datum_hash` is a 32-byte
  field (blake2b-256), classed `W_hash32`: only a 64-hex literal
  compiles (decoded to 32 bytes on every route); a 56-hex value
  refuses located `CLOG-E3014`. Pinned in-tree (declared-helper
  route cells with artifact byte-identity at default and -O1).
- **FIXED (review r28 B3, lane 94 r30):** a currency-symbol field
  takes two widths, 0 (Ada) and 28 (`W_currency`): `""` compiles on
  every route including direct, and the BASE-accepting Ada program
  `c(""). … sum(tx_output_value(_, Cs, _, Q), Q, S)` compiles again
  with a pluc value battery (accepts 10 lovelace, rejects 3).
- **FIXED (review r28 N1, ADDENDUM 12(1), lane 94 r30; keyed per
  attachment review r30 B3, lane 94 r31):** a whole-record or
  always-Constr opaque entry-head binder (the own TxOutRef,
  credentials, voter, proposal, the tx info) joined to a string
  refuses located `CLOG-E3014` — a record compared against a string
  can never match. The verdict is keyed on how the literal reached
  the set: a `=`-bound literal compares the whole value, so it
  refuses when its own variable is directly placed at a classless
  binder node, even when a field-extracting helper puts a width nominal
  in the same set (an extracted field tested through the helper keeps
  compiling); a
  fact/head/call-argument literal keeps the quiet exemption when a
  width nominal accepts it (destructure-then-test through a declared
  helper head keeps decoding). `datum`/redeemer stay bytes-capable
  (G6). Pinned in-tree
  (whole-record refusal cells).

## 2026-11-25 lane 94 r26 CardaLog CLI spelling, governance audit, purpose evidence (branch family/cardalog-count-20261114)

- **FIXED (r26-A, DEBT-L94-R25-O1-SPELL):** attached `-O0`/`-O1`/`-O2`/
  `-O3` restored in shared `extract_optimization_flags`
  (`src/backend/backend_config.ml`, commit `909b6c9aa`; all four
  hand-rolled CLIs accept them byte-identical to the split twins;
  `-o -O1` and `-- -O1` keep old meanings, `-O4` still fails closed).
  CABOL's `cli_args.ml` still rejects bare `-O1` (unchanged from r25;
  CABOL lane's call). Pinned in
  `test/cardalog/test_tooling_cli.ml` (`attached -O spelling`).
- **FIXED (r26-B):** field-index audit of EVERY CardaLog
  purpose/governance read vs Plutus V3 (ScriptInfo all six purposes,
  TxCert/Voter/GovernanceActionId/ProposalProcedure shapes, TxInfo
  withdrawals/certificates/votes/proposals, every library relation).
  No `deposit = ScriptInfo field 0` confusion anywhere (CardaLog
  values ride fixtures + the gate checks shapes; the only runtime
  deposit read is the new `proposal_deposit/2` at Procedure field 0).
  One declaration-only fix: `tx_info` pos1 `reference_inputs` is
  `list(tx_in_info)` (was `list(tx_out_ref)`; no reader consumes pos1,
  gate checks envelope only). Value proof: real proposal index 0 /
  deposit 10^11 accepts, deposit 0 at index 7 rejects
  (`test_purpose_evidence.ml` proposing row, both levels, pluc exit 6
  on the reject).
- **NEW (r26-C, ADDENDUM 12(4)):** per-purpose evidence on authentic
  V3 encodings — 7 locked-library relations
  (`certifying_cert/2`, `certificate_constr_tag/2`, `voting_voter/2`,
  `voter_constr_tag/2`, `proposing_proposal/2`,
  `proposal_field_integer/3`, `proposal_deposit/2`; all positional V3
  indices) and 7 `examples/cardalog/` programs (spending, minting,
  rewarding, certifying, voting, proposing + R1 with `CLOG-W3105`),
  pinned by `test/cardalog/test_purpose_evidence.ml`
  (`make test-cardalog-purpose-evidence`, 14/14: release-CLI compiles
  default/-O1, pinned-pluc accept/reject with exit-6 rejects,
  accept/reject mutants fail every row). README table in
  `examples/cardalog/README.md`.
- Sweep vs r25 HEAD `dbd69877d`: 271 tracked sources at default and
  `-O1` (attached on HEAD) — 542 cells, 0 moves; ledgershape route
  sweep 212 programs / 12256 rows, 0 head-vs-base mismatches, 0
  compile failures. Only additions move (7 new relations, 7 new
  examples, 2 new tests); sibling languages byte-identical old-vs-new
  binaries at default and O1.

## 2026-11-24 lane 94 r25 CardaLog older-route retirement (branch family/cardalog-count-20261114)

Two shipped-user-facing capabilities have no locked-surface equivalent
after the ADDENDUM 12(3)(5)(6)(7) retirement (a third, WO-K:8, was
recorded in error and removed in lane 94 r27 B4: `redeemer_as_bytes/2`
is the locked bare-bytes redeemer spelling). Each retired source refuses
with located `CLOG-SURFACE-RETIRED` and no artifact; the pins live in-tree
at the cited cells.

- **GAP (GEN-9:2):** `cardalog plan` on a policy source has no locked
  entry (locked modules refuse `plan` with `CLOG-LOCKED-ROUTE`;
  non-locked sources refuse with located `CLOG-SURFACE-RETIRED`, no
  artifact). General planning from a `.clog` policy is unavailable until
  a locked plan route lands. Pinned in
  `test/cardalog/test_gen9_cli_honesty.ml` (refusal + no-artifact cell).
- **REMOVED (lane 94 r27 B4):** the WO-K:8 entry (bare-bytes redeemer
  gating has no locked spelling) was recorded in error —
  `redeemer_as_bytes/2` (`src/cardalog/lib/cardano_plutus_v3.clog`)
  is the locked bare-bytes redeemer spelling, documented in
  `examples/cardalog/README.md` and used by the shipped FC02 port.
  Both leg orders verify on the locked port
  (`test_k04_locked_route_accepts_reordered_fc02_legs`).
- **GAP (B05:8 + B05:11):** narrowing-route source-map origin attribution
  has no locked-route twin. The cells pin only the located
  `CLOG-SURFACE-RETIRED` refusal on the public route; mapping behavior
  survives solely through the kept `Surface.compile` test helper
  (ADDENDUM 15), which the CLI must not reach. If a locked validator
  ever needs shared-decode attribution in its `.uplc.map`, re-establish
  these pins against a locked module on `cardalog compile --map`.
  Pinned in `test/cardalog/test_b05_origins.ml:13` and `:140`.

## 2026-11-24 lane 94 r24 CardaLog review-r22 diagnostics + FAM-2 key slots (branch family/cardalog-count-20261114)

- **FIXED (review r22 B1):** the in-callee binder, its owner, and the
  self-alias ride the sensitivity fixpoint through helper chains, so a
  doubled unbound actual through intermediaries names the true cause
  instead of the caller's later goal. `go :- r0(W, W),
  tx_output(W, 5)` over the 10-helper chain refuses
  `` `W` is grouped by `count/2` in `r0/2` here but `r10/2` binds it
  only later by `=/2`; bind `W` before the aggregate in `r10/2` ``;
  `r(W) :- p6(W, W)` with `go :- r(X), tx_output(X, 5)` refuses
  naming `p6/2`'s `=/2`. Stated in USAGE.md; pinned in-tree in
  `test/cardalog/test_locked_range.ml` (2 refusal cells plus 2
  compiles-with-the-advised-fix twins at default and -O1) with
  pluc-evaluated twin verdicts in
  `test/cardalog/test_locked_literal_actual.ml` (fix and old-advice
  follow agree on every context).
- **FIXED (review r22 N1):** the negation both-free test counts goals
  between the negation and the `=`: `not(bad(K)), tx_output(J, _),
  K = J` refuses with the move advice (`` bound only later by `=/2`;
  move the binding goal before the negation ``), since the `=` grounds
  once moved; only a `=` whose other side is still unbound at the `=`
  keeps the binds-nothing text. GAPS wording corrected: a later `=`
  against a variable bound before the negation still grounds. Pinned
  in-tree (refusal cell plus compiles-with-the-move twin).
- **FIXED (review r22 N2):** a late-binding refusal over a
  wildcard-derived actual is reported at the inner call where the
  order must change, naming the callee formal: `r(W) :- p(W),
  tx_output(W, _)` with `go :- r(_)` refuses
  `` `K` is grouped by `count/2` in `p/1` here but bound only later
  by `tx_output/2`; move the binding goal before the call `` at the
  `p(W)` span — never at the outer `r(_)` call and never with an
  internal name. Stated in USAGE.md; pinned in-tree (refusal cell
  plus advised-fix twin). The r22 row below records the previous
  outer-span/`_` spelling.
- **FIXED (review r22 N4, ADDENDUM 12(1), FAM-2):** a
  compile-time-known value joining a payment-key position must be
  exactly `pkh('<56 hex>')` (28 bytes); anything else refuses at
  check time with a located error naming the literal's position, the
  key sink, and the widths. Undeclared heads/facts carrying
  `pkh('<54 hex>')`, `pkh('')`, `"abc"`, `"<56 hex>"`, integers and
  free atoms, call-arg literals at undeclared positions, and
  `=`-joined literals (e.g. `h(K) :- K = "abc"`) joined through
  helpers to `tx_output/2` owner (and the other key positions) move
  from compiling a never-matching check to `CLOG-E3011` (free atoms:
  `CLOG-E3012`). Ledger reads, declared key positions/params, valid
  `pkh('<56 hex>')` heads, and non-key literals (amounts) keep
  compiling with identical values. Pinned in-tree in
  `test/cardalog/test_locked_literal_actual.ml` (11 refusal cells
  with exact spans plus compiling twins at default and -O1). Sweep of
  all 271 tracked CardaLog sources at default and -O1 vs r23 HEAD:
  0 diffs (status, code, artifact bytes, full message) — no tracked
  source relied on a wrong-width key literal, so no tracked source
  moves and no coverage/LIMITATIONS row changes; the refusal class is
  exercised by the in-tree OUnit cells.
- **FIXED (review r25 N1, ADDENDUM 12(8) txid rule + ADDENDUM 12(1)
  fixed widths, lane 94 r28):** every fixed-width ledger position
  (txid 32 bytes, currency-symbol / script-hash / datum-hash 28
  bytes, token names 0-32 bytes) accepts only a valid spelling
  (decoded to the same bytes on every route — facts, heads, joins,
  `=`, library relations, helper chains, aggregates, negation), a
  same-class const/param, or a ledger value; any other
  compile-time-known value (wrong-width quoted literal, integer,
  atom, `pkh/1` of another width) refuses at check time with located
  `CLOG-E3014` naming the literal's position, the sink, and the
  widths. Payment-key slots keep `CLOG-E3011`/`CLOG-E3012`. Pinned
  in-tree in `test/cardalog/test_locked_width_slots.ml` (54 cells:
  per-class route cells with artifact byte-identity plus the pluc
  value battery at default and -O1). Field x width x route matrix
  (324 cells, check/default/-O1): valid spellings decode identically
  everywhere (byte-identical to r27 HEAD on direct routes), invalid
  spellings refuse located with no artifact. Sweep of all 278
  tracked CardaLog sources at default and -O1 vs r27 HEAD: 0 moves;
  14 main-only gate hits are all pre-existing `CLOG-SURFACE-RETIRED`
  old-route fixtures (no width rule involved), so the r28 rule
  catches no tracked source.

## 2026-11-24 lane 94 r22 CardaLog review-r20 diagnostics close-out (branch family/cardalog-count-20261114)

- **FIXED (review r20 B1):** dossier 09 §5.3 now states the shipped
  rule including the never-bound shared-variable exception (each
  aggregate reads it as local to its inner goal, controller ruling
  2026-11-24), consistent with USAGE.md and the r18 GAPS row below.
  Docs-only; no value change.
- **FIXED (review r20 N1):** when the same call binds the variable
  through another argument, the call-site refusal stays (each shape
  breaks a decided rule) but names the true cause, never the
  caller's later goal. An unbound actual into an `In` position
  (reviewer probes V6 `p8(W, W)`, C15 `p2(W, V)` into a repeated
  `p2(K, K)` head) refuses
  `` `W` enters `p8/2` at In position 1 while unbound; an `In`
  argument must be bound before the call (bind `W` with a positive
  goal before the call) ``. A repeated actual into `Out` positions
  whose callee binds the formal only later (V5 `p6(W, W)`, callee
  clause `K` grouped by `count/2`, bound later by `K = M`) refuses
  `` `W` is grouped by `count/2` in `p6/2` here but `p6/2` binds it
  only later by `=/2`; bind `W` before the aggregate in `p6/2` ``
  (the clause-level ADDENDUM 11 rule, with a fix that compiles).
  Stated in USAGE.md; pinned in-tree in
  `test/cardalog/test_locked_range.ml` (3 refusal cells plus 3
  compiles-with-the-advised-fix twins at default and -O1).
- **FIXED (review r20 N3):** no diagnostic prints an internal name.
  `check_call_order` and the `lower_equal` both-free arm print the
  source spelling with its span via the lowering scope's source-name
  table (freshened `_` records `` `_` `` with the call span; inlined
  body locals record the original variable, span unchanged). C13
  `r(W) :- p(W), tx_output(W, _)` with `go :- r(_)` refuses
  `` `_` is grouped by `count/2` in `p/1` here but bound only later
  by `tx_output/2`; move the binding goal before the call `` at the
  outer `r(_)` span; V4 `s(W) :- W = V, p(V)` refuses
  `` cannot lower: `V` is not bound before this goal `` at the `=`
  span. Pinned in-tree (2 refusal cells plus 2 advised-fix twins at
  default and -O1).
- **FIXED (review r20 N4):** the check-time negation message no
  longer suggests moving a both-free `=` (which still refuses).
  `go :- not(bad(K)), K = J, tx_output(J, _)` refuses
  `` `K` is used by negation `not/1` here but the later `=/2` binds
  nothing (both sides are unbound); bind `K` with a positive goal
  before the negation `` (a fix that compiles; the reordered twin is
  pinned). A later `=` against a variable bound before the negation
  still grounds, so the move advice stays there (corrected lane 94
  r24: the test counts goals between the negation and the `=`).
  Pinned in-tree (refusal cell, advised-fix twin, bound-other-side
  twin).
- **RECORDED (review r20 N2, ADDENDUM 13(7)):** since lane 94 r19 a
  freshened `_` actual is a real variable, so at a
  `tx_output(_, A)`-shaped position the callee now decodes and
  width-checks the payment-key field (one extra `unBData`, one
  `lengthOfByteString`, one 28-byte `equalsInteger` per the
  reviewer's builtin census). A ledger-impossible 27-byte key at a
  `_` position therefore rejects where main accepted — covered by
  the decoding-strictness decision and ADDENDUM 13(7) (no runtime
  check for ledger-impossible shapes; disclosed, not a defect).
  Measured fee rise on the idiomatic shape, values identical on all
  13 reviewer contexts (review `logs/fee-echo.log`,
  `logs/valcmp-r16.log`; corroborated on this tree: `q2_forward`
  compiles to 1014 flat bytes at default and 2920 at -O1, exactly
  the review's HEAD sizes): +0.3..0.8% at default, +0.8..2.7% at
  -O1 on `tx_output(_, A)` shapes. Listed in the shared
  `DEBT-FAM1-FINAL-OPTIMISATION-RUN` optimisation track. Scope note:
  the r19 report's "alpha-equivalent" claim holds for the tracked
  corpus (only CU-214 moves, same status, token-alpha-equivalent per
  the reviewer's Q4 evidence; consistent with this round's r21-vs-r22
  sweep: 0 moves on all 542 cells), not for those 16 probe programs
  (64 cells), whose bytes differ by the extra check; no doc copied
  the broader claim, so no doc correction was needed.
- **RECORDED (review r20 N5, pre-existing on both trees):** a valid
  program is refused by the backend "Unused binding" warning
  (`CLOG-E3104`), same on main. Reproducer (reviewer probe
  `X1_srcnames_plain`, confirmed on this tree at default and -O1,
  exit 1, no artifact):
  ```prolog
  :- module(x1, [go/1]).
  :- use_module(cardano_plutus_v3).
  :- plutus(v3).
  :- export_validator(go/1).
  :- predicate(p/1).
  :- argument(p/1, 1, payment_key_hash, out).
  :- determinism(p/1, nondet).
  p(M) :- tx_output(M, 5), tx_output(M, 6).
  go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- tx_output(X1, 7), tx_output(X2, 7), tx_output(X3, 7), p(_).
  ```
  refuses `CLOG-E3104 ... backend: warning: [BE-UPLC-STRUCT-W]
  [pre-opt] Unused binding: clog_psg_152_340198` at `1:1-1:1`
  (freshened suffix varies). Not this lane (backend warning policy).

## 2026-11-23 lane 94 r18 CardaLog aggregate goal order ADDENDUM 11 (branch family/cardalog-count-20261114)

- **DECIDED + IMPLEMENTED (user decision 2026-11-23, review r16 N2):**
  a variable shared between an aggregate (`count/2`, `sum/3`) or
  negation (`not/1`) and the rest of the clause that is bound only by
  a LATER goal is a located `CLOG-E3103` at the variable occurrence in
  the aggregate/negation, naming the variable, the aggregate/negation
  and the later binding goal, with the fix suggestion. Real compiler
  output: `` `K` is grouped by `count/2` here but bound only later by
  `tx_output/2`; move the binding goal before the aggregate `` (span
  `13:17-13:18` on `f_fresh_enum`). The check runs at lowering so it
  is caller-sensitive (review r16 N1): a caller that passes an
  unbound actual for a variable the callee reads at an
  aggregate/negation input while still unbound refuses at the call
  when a later goal in the caller binds it (lane 94 r20 closes the
  intermediate-caller hole: an `In`-declared or undeclared callee
  head variable receiving such an actual refuses, through any number
  of intermediate callers; a bound caller, or a callee that binds
  the variable itself before reading it, compiles with main's
  per-key values, e.g. `h_count_headout_bound`). A variable shared
  with later goals but never bound by any positive goal keeps main's
  behaviour (each aggregate reads it as local to its inner goal, the
  Prolog aggregate_all reading). A `_` actual is a fresh variable
  (ADDENDUM 13(2), lane 94 r19) and obeys the same rule: the
  late-grouped `p(_, N)` refuses while the producer-first twin
  compiles. Variables that occur only inside the aggregate/negation
  are local and unaffected. The reordered twin (binding goal first)
  keeps compiling with the per-key value. Stated in USAGE.md,
  dossier 09 §5.3, and pinned in-tree in
  `test/cardalog/test_locked_range.ml` (7 r18 cells plus the r20
  chain/never-bound/negation cells at default and -O1) plus the r18
  battery against the declarative oracle.
- **CLOSED (review r16 N3, lane 94 r19):** a `_` actual into a declared
  `Out` head variable broke the variable's joins (unsafe Accept on
  main, e.g. `h_join_headout_wild`). Decided by ADDENDUM 13(2): a `_`
  actual is a fresh anonymous variable inside the callee. Main's
  Bool-mode substitution carried the caller's wildcard into the callee
  as literal `_`, and each body occurrence then freshened independently
  downstream, breaking the join; lane 94 had freshened wildcards only
  in fold mode. The fix freshens every `_` actual per call inside
  `inline_prefix` (shared helper in `locked_lower_common.ml`), so Bool,
  fold, and — through the call rename — calls under negation and
  aggregate bodies all join on one real variable. Stated in USAGE.md
  and dossier 09 §5.3; pinned in-tree in
  `test/cardalog/test_locked_count_distinct.ml` (6 wild/fresh twin
  cells at default and -O1). The r19 battery (44 programs x 4 callers x
  levels def/0/1/2, pluc-valued against the source-semantics oracle)
  agrees 176/176 on HEAD with 44/44 `p(_)`/`p(W)` cells equal, while
  main 53da77f9c mismatches exactly the 40 wild cells. Tracked-source
  sweep main-vs-HEAD: only CU-214 moves (fresh-binder renumbering,
  alpha-equivalent, same status); the other four languages are
  byte-identical (1528 rows, 0 diffs); route sweep 775 rows all HOLD.
- **OPEN (review r16 N4, next round):** a `pkh('…')` literal actual
  reaching an `=` in the callee crashes (`locked_lower_common.ml`
  `lower_equal` assert, e.g. `b_in_alias_agg_lit`,
  `c1_count_litcaller`). The r18 battery records the crash shape
  (nonzero exit, no artifact) unchanged vs main. Not this round.

## 2026-11-29 v0.1.0 release audit: final landed revisions (lanes 88/91/94/99) + pending-landing pointer

Audited against HEAD `001b455dc` (verified base `53da77f9c` plus the
Phase-3/Task-1 docs commits). Containment re-verified this revision:
every merge commit below is an ancestor of HEAD; every pending tip
listed is not. Per-lane verified/awaits scope lives in the 2026-11-29
status table in `lode/STATE.md`; the release surface is
`RELEASE-NOTES.md`.

- **LANDED — Lane 88 r19 (merge `ed1d2a807`, controller-verified, in
  HEAD):** route-sweep baseline: the 3 recorded-gap rows that now parse
  and compile (CU-201, CU-012, CU-125 — value-checked with the pinned
  pluc on accept and reject contexts), artifact sha256 re-pinned,
  `lode/CURRENT-LIMITATIONS.md` gap bullets retired; route sweep 775
  HOLD. Together with lane 91 r16 (merge `a7bded156`, in HEAD: 25
  decided CLOG-E3013 unported-check corpus rows recorded in
  `coverage.jsonl` as recorded-gap, 6 artifact sha256 re-pinned) this
  is the interim corpus gate cited as "775 HOLD" in `lode/STATE.md`
  and `RELEASE-NOTES.md`.
- **LANDED — Lane 99 r13–r14 (merges `816caaf0d`, `1d94d526b`, in
  HEAD):** paid-walk D2 residue closed at -O1 through opt-in
  `~d2_checks` (146 fault→named closures, 0 verdict flips, default
  byte-identical); duplicate `range_fields` null proof removed; FC05
  Claim -O1 ceilings re-pinned to measured values; review r13 ACCEPT
  (Claude Fable), r14 ACCEPT (codex gpt-6-astra standing in for Claude
  Fable: D2 named checks are ADDENDUM 5 decided-check allowance; the
  paid -O1 residue 1.75% sits within ADDENDUM 7). The standing
  GAPS/DEBT registration text for that residue rides unmerged lane-99
  r15–r16 (`fd15617e8`, NOT in HEAD).
- **LANDED — Lane 94 r13–r17 + lane 91 G_equal fixpoint (merge
  `53da77f9c`, in HEAD):** count/sum aggregates (sorted-input fast
  path, bottom-up sort; 0 mismatches over ~16k pluc evaluations),
  deduplicated derived counts and per-output sums (the decided classes
  where main's counts/sums are wrong), E3103 range restriction with
  the user-prescribed '=' suggestion; G_equal as a producer grounded
  to a fixpoint over all positive equalities (goal order no longer
  changes range restriction); anonymous '_' never exempts or grounds;
  In-declared head variables ground '='; the both-free '=' alias arm
  and the r15/r16 positional pass removed (F16 unsafe accept, F17
  over-refusal); F17 converts the remaining fwd-refusal cells to
  E3103 with bound-caller matrices. Reviews r1–r10 REVISE, r11 ACCEPT
  (Claude Fable), r12 partial (Fable), r13 REVISE (codex gpt-6-astra),
  r15–r16 REVISE (Claude Opus), r17 reviewer-prescribed fix verified
  by the controller. Where it differs, this supersedes the r12 E3103
  narrative in the section below (fwd-refusal cells are E3103, and the
  r15/r16 positional pass is gone).
- **PENDING (unmerged lane tips; NOT landed, NOT release scope):**
  lane 86 as a whole (CABOL per-purpose evidence, ADDENDUM 12(4); B8
  docs; ADDENDUM 18 integer division); lane 88 r22+ (ADDENDUM 12(5)(6)
  fee-cap ruling, ADDENDUM 12(4) purpose battery, r35 bite evidence);
  lane 90 r22+ (retirement follow-ups; r39–r40 reviewer-probe
  regression suite + STATUS/RELEASE-NOTES regen); lane 99 r15+
  (ADDENDUM 16 ledger disclosures, ADDENDUM 12(1) dead-width gate,
  ADDENDUM 15 doc truth, r33 PARTIAL rewrites per `lode/STATE.md`);
  lane 94 r19+ (ADDENDUM 13(2) freshening, ADDENDUM 13(6) CLOG-W3105,
  ADDENDUM 12(8)/12(1) widths, r25 older-route retirement per
  `lode/STATE.md`, depth-rule rework). Spot-checked tips NOT-ancestor
  of HEAD: `0a792c976f`, `bd9aa099f7`, `e6bcd0a7d9`, `2e4bc7f95`,
  `c834b87561`, `3a05f3cfc`, `ce3ed42fd`, `dc4322269`, `39bd886938`,
  `7ff0b3c9b1`, `3bacd5bc44`, `f0d65a468`. Nothing in this file claims
  them as landed; `lode/STATE.md` carries the per-lane awaits.

## 2026-11-29 docs-prep r5: verified-but-unlanded milestones (NOT landed, NOT release scope until Phase 3/3.5 landing)

Each item below is verified on its lane branch/worktree and recorded in
`RELEASE-NOTES.md` + `lode/STATE.md`; every tally stays
`[PENDING PHASE 3/3.5 LANDING]`. None is an ancestor of the integration
head.

- **VERIFIED UNLANDED — `main-red` 253/253** (branch
  `fix/main-red-cbl38-examples`, HEAD `76eb415ff`): 251 direct
  `cabol compile -O 1` PASS + CU-044/CU-132 recompiles (76 s / 821 s),
  `pluc --parse-only` clean on both; per
  `.controller/muse/main-red-cbl38-examples/examples_253_complete.md`.
- **VERIFIED UNLANDED — xlang `-O1` depth sweep 465/465** (155 corpus
  units × pascard/abas/karda): 373 OK / 92 named refusals / 0 flat FAIL
  / 0 timeouts, 155/155/155 per-language; per
  `.controller/muse/xlang-depth-audit-r2/report.md`.
- **VERIFIED UNLANDED — PasCard lane 88 r36 senior ACCEPT** (HEAD
  `931fb1307`, both r35 blockers closed); non-blocking pre-landing
  items (stale bite-evidence file, 9 ambiguous bare-basename cites, a01
  wrong-reason bite, hard-coded lane base) recorded in
  `.controller/l88-pascard/review-r36/REVIEW.md`.
- **VERIFIED UNLANDED — AdaBasic lane 99 r35 senior ACCEPT** (Claude
  Fable 5.1, HEAD `62b9d43c6`; release gate exit 0,
  `PASS: 155 units, 15 batteries`; 925 non-AdaBasic sections
  byte-identical); 19-line residual-denial sweep follow-up recorded in
  `.controller/l99-adabasic/review-r35/REVIEW.md`.
- **AUDITED, FIX PENDING — Option B 5-compiler Midnight wrapper
  alignment** (flake-release R2: release `65af709de` vs Midnight
  `bccf368fc`): `nix build .#cabol` green with all five binaries
  running, but the Midnight wrapper env lands on `cabol` only; the
  `nix/cabol.nix` wrap-loop restoration (+ `flake.nix` comment
  correction) lands with the release lane, per
  `.controller/muse/flake-release-r2/report.md`.

## 2026-11-29 v0.1.0 release audit: final landed revisions (lanes 88/91/94/99) + pending-landing pointer

Audited against HEAD `001b455dc` (verified base `53da77f9c` plus the
Phase-3/Task-1 docs commits). Containment re-verified this revision:
every merge commit below is an ancestor of HEAD; every pending tip
listed is not. Per-lane verified/awaits scope lives in the 2026-11-29
status table in `lode/STATE.md`; the release surface is
`RELEASE-NOTES.md`.

- **LANDED — Lane 88 r19 (merge `ed1d2a807`, controller-verified, in
  HEAD):** route-sweep baseline: the 3 recorded-gap rows that now parse
  and compile (CU-201, CU-012, CU-125 — value-checked with the pinned
  pluc on accept and reject contexts), artifact sha256 re-pinned,
  `lode/CURRENT-LIMITATIONS.md` gap bullets retired; route sweep 775
  HOLD. Together with lane 91 r16 (merge `a7bded156`, in HEAD: 25
  decided CLOG-E3013 unported-check corpus rows recorded in
  `coverage.jsonl` as recorded-gap, 6 artifact sha256 re-pinned) this
  is the interim corpus gate cited as "775 HOLD" in `lode/STATE.md`
  and `RELEASE-NOTES.md`.
- **LANDED — Lane 99 r13–r14 (merges `816caaf0d`, `1d94d526b`, in
  HEAD):** paid-walk D2 residue closed at -O1 through opt-in
  `~d2_checks` (146 fault→named closures, 0 verdict flips, default
  byte-identical); duplicate `range_fields` null proof removed; FC05
  Claim -O1 ceilings re-pinned to measured values; review r13 ACCEPT
  (Claude Fable), r14 ACCEPT (codex gpt-6-astra standing in for Claude
  Fable: D2 named checks are ADDENDUM 5 decided-check allowance; the
  paid -O1 residue 1.75% sits within ADDENDUM 7). The standing
  GAPS/DEBT registration text for that residue rides unmerged lane-99
  r15–r16 (`fd15617e8`, NOT in HEAD).
- **LANDED — Lane 94 r13–r17 + lane 91 G_equal fixpoint (merge
  `53da77f9c`, in HEAD):** count/sum aggregates (sorted-input fast
  path, bottom-up sort; 0 mismatches over ~16k pluc evaluations),
  deduplicated derived counts and per-output sums (the decided classes
  where main's counts/sums are wrong), E3103 range restriction with
  the user-prescribed '=' suggestion; G_equal as a producer grounded
  to a fixpoint over all positive equalities (goal order no longer
  changes range restriction); anonymous '_' never exempts or grounds;
  In-declared head variables ground '='; the both-free '=' alias arm
  and the r15/r16 positional pass removed (F16 unsafe accept, F17
  over-refusal); F17 converts the remaining fwd-refusal cells to
  E3103 with bound-caller matrices. Reviews r1–r10 REVISE, r11 ACCEPT
  (Claude Fable), r12 partial (Fable), r13 REVISE (codex gpt-6-astra),
  r15–r16 REVISE (Claude Opus), r17 reviewer-prescribed fix verified
  by the controller. Where it differs, this supersedes the r12 E3103
  narrative in the section below (fwd-refusal cells are E3103, and the
  r15/r16 positional pass is gone).
- **PENDING (unmerged lane tips; NOT landed, NOT release scope):**
  lane 86 as a whole (CABOL per-purpose evidence, ADDENDUM 12(4); B8
  docs; ADDENDUM 18 integer division); lane 88 r22+ (ADDENDUM 12(5)(6)
  fee-cap ruling, ADDENDUM 12(4) purpose battery, r35 bite evidence);
  lane 90 r22+ (retirement follow-ups; r39–r40 reviewer-probe
  regression suite + STATUS/RELEASE-NOTES regen); lane 99 r15+
  (ADDENDUM 16 ledger disclosures, ADDENDUM 12(1) dead-width gate,
  ADDENDUM 15 doc truth, r33 PARTIAL rewrites per `lode/STATE.md`);
  lane 94 r19+ (ADDENDUM 13(2) freshening, ADDENDUM 13(6) CLOG-W3105,
  ADDENDUM 12(8)/12(1) widths, r25 older-route retirement per
  `lode/STATE.md`, depth-rule rework). Spot-checked tips NOT-ancestor
  of HEAD: `0a792c976f`, `bd9aa099f7`, `e6bcd0a7d9`, `2e4bc7f95`,
  `c834b87561`, `3a05f3cfc`, `ce3ed42fd`, `dc4322269`, `39bd886938`,
  `7ff0b3c9b1`, `3bacd5bc44`, `f0d65a468`. Nothing in this file claims
  them as landed; `lode/STATE.md` carries the per-lane awaits.

## 2026-11-24 AdaBasic lane 99 r26 — ADDENDUM 12(1) non-txid dead checks (width gate ABAS-E2318)

**CLOSED (lane 99 r26, branch `family/adabasic-residuals-20261116`).**
A comparison or membership between a ledger field of fixed width and
compile-time-known bytes of a different width can never match. Per-field
analysis of the AdaBasic forward surface (probes at default, `-O1` and
`check`, `T/l99-adabasic/r26/matrix/`: 122 cells x 3 levels x BASE/HEAD =
732 rows, 0 failures): the only live class is the `ByteString` policy
(28 bytes) and token-name (at most 32 bytes) operands of the value legs.
`ABAS-E2318` refuses known-wrong widths at check time, located, with no
artifact (wording: "<field> is N bytes / at most N bytes; this
compile-time-known value is M bytes, so the check can never match").
Before the gate these compiled through the check layer and were refused
late at lowering (`ABAS-LOWER`, width-blind); now they are refused early
with the width. Right-width known values, ledger/datum reads,
dispatch-arm binds, loop variables and pass-through helper parameters
are unchanged (still dynamic); quoted literals keep `ABAS-E2255`/`E2256`.
Sweep of all 227 tracked `.abas` at default and `-O1` vs r25 HEAD: 118
identical artifacts, 336 same refusals, 0 moves — nothing that compiles
is newly refused.

- Closed by nominal types / strict literals (probed, no gate needed):
  payment/stake key slots (`ABAS-E2315`/`E2316`), txids (`ABAS-E2317`,
  r18), Credential operands (no literal spelling, `ABAS-E2273`), the
  `SHA2_256_EQ` digest (strict 64-hex literal, `ABAS-E2251`; a digest-slot
  `PARAMETER` takes the exactly-32 gate on its `--params` sidecar value,
  `BE-PARAM-TYPE`, r29 B2), the FC06
  hashlock digest (exactly-32 parameter gate).
- Recorded vacuous: datum hashes, pool ids, script hashes and stake-key
  bytes have no forward-surface byte read (governance identities come
  from the context or as `Credential`-typed datum fields; pool-register
  certificates carry no credential); token names longer than 32 bytes are
  refused, the empty name stays legal. No integer length view exists on
  the forward surface (`LEN(...)` is the located `ABAS-E2226`
  unknown-function refusal), so the integer-view row is vacuous.
- Recorded gap (unchanged, pre-existing): a `DIM` with a non-datum
  initializer is refused (`ABAS-E2101` datum-module gate), so `DIM`
  cannot bind known bytes; `LET` is not a `WITH`-arm item (bind before
  `WITH`). Both are located refusals either way.

## 2026-11-24 AdaBasic lane 99 r20 — r18 REVISE close-out (txid slot contract)

**OPEN (recorded lane 99 r20, branch `family/adabasic-residuals-20261116`).**
Review r18 (Claude Opus) found no wrong compile on the r18 txid rule —
the nominal `TxId` type stops every non-`TxId` operand — but the shipped
contract text advertised origins that do not exist. Controller ruling for
the mechanism question: narrow the docs to what ships (no mechanism
change); `ABA-49`, `examples/adabasic/README.md`, `USAGE.md` and the code
comments now state exactly which routes give `ABAS-E2317`.

- Recorded gap: `PARAMETER AS TxId` reaches no txid slot. `CONTEXT`
  (needed for any `Ctx` read) and `PARAMETER` are mutually exclusive
  (`ABAS-E2101`), so a script parameter is unreachable by construction.
  Real compiler output (exit 1, no artifact; `check`, `compile` and `-O1`
  agree): `p_param_eq.abas:6:1: error: [ABAS-LOWER] [ABAS-CTX-CORE]
  CONTEXT validator body must be WITH … SCRIPT, WITH DATUM, MATCH
  REDEEMER`, `p_param_eq_ws.abas:5:1: error: [ABAS-E2101] CONTEXT and
  PARAMETER are mutually exclusive in a validator`,
  `p_param_auth_mw.abas:5:1: error: [ABAS-E2101] CONTEXT and PARAMETER
  are mutually exclusive in a validator`, `p_param_auth_bare.abas:3:1:
  error: [ABAS-E2402] checked validator purpose has no supported AdaBasic
  lowering`.
- Recorded gap: `SELECT CASE` on a `TxId` scrutinee takes no `CASE`
  label value. A `CASE "<64hex>"` label is the located `ABAS-E2210`
  refusal (`k_select_case_lit.abas:6:1: error: [ABAS-E2210] string
  literals are diagnostic text, not a typed expression`); a `TxId`
  `CONST` is not visible as a `CASE` label either
  (`k_select_case_const.abas:7:6: error: [ABAS-E2204] undefined name
  "T"`). Located refusals, no wrong compile; no mechanism change this
  round.
- Disclosure (ADDENDUM 13(7), ledger-impossible shapes): the shared
  spent-reference check tests kinds only (`TxOutRef` Constr tag 0 and
  two fields) but not the `TxId` value: 31-byte, 33-byte and empty ids,
  and a negative index, all accept on every checked row
  (`DEBT-ABAS-SPENT-REF-SHAPE`, now decided: no runtime check — a
  ledger-issued reference always carries a 32-byte txid and a
  non-negative index, so the shape is ledger-impossible, consistent with
  the decoding-strictness decision).

## 2026-11-23 AdaBasic lane 99 r19 — ADDENDUM 12(5)(6) cost/parity ruling; older routes retired (r25: teaching builders stay, ADDENDUM 15)

**OPEN (recorded lane 99 r19, branch `family/adabasic-residuals-20261116`).**
User decisions ADDENDUM 12(5)(6) (initial release, 2026-11-23): the fee
cap against the older route is NOT a release or retirement gate, and
twin parity is NOT required before retirement — the forward surface
defines the language; older-only capabilities become recorded gaps.
Cost is its own measure-first optimisation track. Consequences:

- The r17 twin residues move to the FAM-1 final optimisation run
  (`lode/DEBT.md`), not deleted: deadline twin -O1 +15.3% over its
  older-route program, redeemer-msg twin +35.9% default / +52.2% -O1
  (r17 report twin table; no decided-check allowance covers them), plus
  the paid -O1 +1.74996% tolerance row below. They are optimisation
  items; verdicts all match.
- The narrowing/record/legs lowering is deleted this round
  (`src/adabasic/residual_sc_narrowing.ml`,
  `src/adabasic/residual_sc_record.ml`,
  `src/adabasic/residual_sc_datum_binds.ml`, and the legs compilers
  (`compile_legs_with`, `compile_redeemer_with`,
  `compile_datum_deadline_with`, `compile_datum_bound_with`,
  `compile_mint_with` and wrappers). Lane l99 r22 removed the
  retired-route compile entries behind the retired `Surface`
  Legacy_program arm: the cardano-policy lowering, the FC03
  `compile_count_with` / `compile_signer_count_ge_with` lowering, and
  the teaching `Basic_ir` compile/eval entries. Lane l99 r25
  (ADDENDUM 15): the release surface is the `adabasic` executable
  only — the library is internal and unsupported — and the teaching
  builders stay as internal test-support. The CLI refuses every older
  route unconditionally, located, with no
  artifact: narrowing/record `ABAS-SURFACE-RETIRED` naming the narrowing
  surface and the forward model
  (`examples/adabasic/identity/vesting_fc01.abas`); legs/bare
  `PROGRAM` `ABAS-CLI-LEGACY-RETIRE` on the CLI
  (`ABAS-SURFACE-RETIRED` through the installed facade, the older
  PROGRAM surface named generically). There is no
  switch: no env var, flag or test hook re-enables an older route
  (ADDENDUM 13(5)).
- Recorded gaps (lane l99 r22, ADDENDUM 12(6)): older-only capabilities
  with no forward twin (the retired compile entries, not the teaching
  builders, are gone). The CLI refuses them
  with located `ABAS-SURFACE-RETIRED` (exit 1, no artifact), not rewrites:
  the MAP host-map values walk and `MAP_LOOKUP` verdicts (W14), the
  `TX_OUTPUTS` stand-in walk (W15), the `REQUIRE SUM` list walk (W7) and
  `FOR RESIDUAL` range walk (W10) with their byte-identical-UPLC sugar
  equivalences (`FOR EACH` aliases, W6-023 `SELECT CASE`, W6-021
  SC.OUTPUTS dual-parse), the SC.OUTPUTS walks over real ScriptContext
  fixtures (A1, DEF-006), the teaching host-fold verdicts
  (`FOR`/`EVALUATE`/`IF`, C01 fixtures), and the C01 observational eval
  and teaching source maps.
- Recorded gap (ADDENDUM 12(6)): narrow REF.ID view. The old narrowing
  route compiled a raw-bytes `REF.ID IN CTX.TX.SIGNATORIES` comparison
  (old accept/reject fees 26931/82599 lovelace, r17 report). The forward
  surface has no TxId membership (`IN` is PaymentKeyHash-only) and
  refuses the twin located (real compiler output, exit 1, no artifact):
  `refid.abas:5:11: error: [ABAS-E2207] IN membership requires
  PaymentKeyHash IN LIST OF PaymentKeyHash` for `REQUIRE
  Ctx.Script.Ref.Id IN Ctx.Signers` on a `SPENDING CONTEXT Ctx` body.

## 2026-11-22 AdaBasic lane 99 r15 — ADDENDUM 7 tolerance registration: paid -O1 (passes only by the tolerance)

**OPEN (recorded lane 99 r15, branch `family/adabasic-residuals-20261116`).**
Review r14 (codex gpt-6-astra standing in for Claude Fable) ruled the
paid-leg D2 named checks a valid ADDENDUM 5 decided-check allowance and
measured the paid -O1 twin passing with a 1.74996% residue (review
`REVIEW.md` N1/Q3; evidence
`T/l99-adabasic/r14/review-20261122-195952/cost/table.json`,
`cost/ablation.json`, `cost/allowance-mutants.json`, `cost/NOTES.md`).
OLD below is the exact BASE ed1d2a807 older-lowering API
(`Residual_sc_surface.parse_legs_lines` -> `compile_legs_with` /
`compile_count_with`, bypassing the pre-existing armed retirement
router; not a current public-CLI compilation). OFF is the forward
public CLI with `--unchecked=ledger-context`. Fee is
`flat_bytes*44 + mem*0.0577 + cpu*0.0000721` on the pinned pluc. Cap per
pair and level: `twin_off_fee <= (old_fee + allowance_fee) * 1.02`.

- **TOLERANCE (passes only by the 2% tolerance; closable by the final
  optimisation run):** AdaBasic paid -O1 (+1.74996%: fee 51713.26 vs
  50823.86 old+allowance, +889.40 lovelace; +7 Flat bytes after the
  207-byte allowance: OLD 769 B -> HEAD 983 B; zero-allowance cap
  40826.81 FAILs vs HEAD 51713.26; allowance-assisted cap 51840.34
  passes by 127.08). Every other FAM-1 twin row passes with ZERO
  allowance (signer default 0.95145, signer -O1 0.95913, count default
  0.54831, count -O1 0.29646, paid default 0.98948, combo/FC05-Claim
  default 0.81483, combo -O1 0.86038; full Q3 table in
  `lode/DEBT.md` lane 99 r14 as corrected r15).
- **Per-check D2 allowance for paid -O1 OFF (207 bytes / 10797.58299
  lovelace total; lines are `src/backend/residual_sc_fragment.ml` at
  HEAD; sequential-removal attribution, total exact; removing all nine
  yields byte-exactly the BASE OFF artifact, Flat 776 B, fee 40915.68,
  SHA-256 `5a79c9e73bdcf411716f82a8ae48143dc524ea3c1d8f7997e4a98eaf1d310cf4`;
  each counterfactual still accepts the valid context, and one
  malformed input per check faults on OLD/BASE and names on HEAD, all
  remaining rejections):** address field list nonempty (:8546, 12 B,
  390482 CPU, 1533 mem, 644.60785); credential is Constr (:8534, 26 B,
  618424, 2833, 1352.05247); credential field list nonempty (:8493, 12
  B, 390482, 1533, 644.60785); payment-key hash is Bytes (:8480, 26 B,
  618424, 2833, 1352.05247); Value is Map (:8438, 27 B, 618424, 2833,
  1396.05247); currency symbol is Bytes (:8384, 26 B, 618424, 2833,
  1352.05247); ADA token collection is Map (:8351, 25 B, 618424, 2833,
  1308.05247); token name is Bytes (:8308, 27 B, 618424, 2833,
  1396.05247); amount is Integer (:8278, 26 B, 618424, 2833,
  1352.05247).

## 2026-11-23 PasCard lane 88 r22 — older-route deletion (DO(2) DONE-state)

Lane 88 r22 deletes the older-route cluster (commit `608edcfb2`:
`canonical_v2.{ml,mli}`, `surface_bridge.{ml,mli}`,
`surface_resolve.{ml,mli}`, `recovery_vault.{ml,mli}`,
`v2_teaching.{ml,mli}` plus the `v2_teaching` example client;
flagship-envelope Fc01/Fc03 canonical measurement now `Error "native
artifact retired"`; dead `residual_route` removed). Only the locked
`ep_*` surface ships — every older source refuses at the product route
with ONE located `[PASC-SURFACE-RETIRED]`, exit 1, no artifact (14-cell
injected-fault matrix `T/l88-pascard/r22/faults.md`: every older fault
(clean + 5 injected) refuses 1:1; locked faults fail located
`PASC-EP-E001`; N1/N2 boundary dispositions recorded; CLI probes in
`probe-dispatch.log` / `probe-cli-paths.log`).

DONE-state (quoted from the lane evidence; no new codes): 430-cell
BASE-vs-HEAD sweep (`matrix-base.tsv` / `matrix-head.tsv`) — 336 locked
artifact cells byte-identical; 92 refuse-to-retired transitions (72
legacy-code cells BASE `[PASC-CLI-LEGACY-RETIRE]` → HEAD
`[PASC-SURFACE-RETIRED]`; 20 precise-code cells → retired: CU-019
PASC-E2330, CU-022/024/141/142 PASC-P5-E022, Wirth PASC-P5-E010/E012 —
plus 2 CU-201 same-code EP-E015 cells, 94 refuse→refuse total). 5
rewritten CU units (019/022/024/141/142) value-proven 47/47 `pluc` cells
(`corpus5-cells.log`). 94/94 OUnit suites green post-deletion
(`suite-postdel-force.log`). Kept: `surface_ast`/`pascore` (locked route reaches them through
`validity_upper`, called from `ep_lower`), product entry points;
`surface_bridge` / `surface_resolve` vendored byte-identical into
`test/pascard/legacy_regression` (sealed FC05 snapshot only). Lane 88
r26 removed the retired host-IR surface from the installed library
itself (Menhir chain, Ast/Lower, Pretty, host eval/codec, Bound_coll,
Assign, Script_record, Datum_bound — the "reachable from locked
`product_compile`" claim was false: only the retired dispatch reached
them); the retired units live on in the test-only
`pascard_legacy_regression` library, which is not installed.

Rulings referenced (not duplicated): the ADDENDUM 12(5)(6)
fee-cap/twin-parity no-longer-gates ruling stands as recorded in the r8
N3 row below and in `lode/DEBT.md` (DEBT-L88-FINAL-OPT); ADDENDUM
12(3)(7) likewise retire the fee cap and twin parity as gates.

41-legacy disposition: the 41 files under `examples/pascard/legacy/`
are non-build and excluded from the sweep per scope; each refuses at the
CLI with the located retirement diagnostic (`probe-cli-paths.log` P3:
`examples/pascard/legacy/always_accept.pascard:1:1: error:
[PASC-SURFACE-RETIRED] ...`, exit 1, no artifact).

Retired-only gaps below: every older spelling refuses with the single
located 1:1 `[PASC-SURFACE-RETIRED]` (exit 1, no artifact) — the only
diagnostics quoted per-row are locked-twin diagnostics actually
observed. No new codes are introduced.

- **ADD 12(6) shape gaps** (`g1`-`g6.pascard`, `probe-gaps.log` /
  `probe-gaps2.log`). G1 constr field: older route accepted a datum
  field literally named `constr`; locked refuses `g1.pascard:8:11:
  error: [PASC-EP-E002] expected a constructor tag after 'constr'`, exit
  1, no artifact. G2 hyphenated identifiers: older route accepted
  `datum-X` / `X-subrange-lower`; locked refuses `g2.pascard:7:8:
  error: [PASC-EP-E002] expected '=' after the type name`, exit 1, no
  artifact. G3 residual site-fidelity maps: older script-record lowering
  emitted lo8/hi8/fld8.* declaration/use sites; locked attaches no
  residual site names — `g3.uplc.map` names are all backend-generated
  (`f_nullList`, `iv_176`, `pv11_pair_a`, ...) with no `lo8`/`hi8`/`fld8`
  sites. G4 reversed bounds: older `type Deadline = 16..1` refused
  PASC-E2501 (4:17-22), now retires 1:1; locked ACCEPTS `Deadline = 16
  .. 1` (`g4.pascard` compiles, exit 0) — no locked twin needed. G5
  forward-ref ordering: older forward-ref spelling admitted; locked
  refuses use-before-bind `g5.pascard:15:5: error: [PASC-EP-E007]
  'SpendScript' is not bound yet; the entry casts run in order`, exit 1,
  no artifact. G6 literal StartsAfter bound: older literal-StartsAfter
  teaching refusal PASC-P5-E022 now retires 1:1; locked ACCEPTS
  `StartsAtOrAfter(ctx.TxInfo.Validity, 1000)` (`g6.pascard` compiles,
  exit 0) — no locked twin needed.
- **Pass-2 group B gaps** (commit `e0eae178e`; xp/xr purpose batteries
  moved to locked, older legs deleted): cross-purpose PASC-P5-E013 class
  (`test_wrong_purpose_compile_refusal`), mixed-family PASC-P5-E025 law,
  located E005/E009/E025 rows, dotted-path malformed-shape parse
  refuses, case-dispatch flat-body law, negative-deposit E009 bound,
  int-slot/digest operand rows, negative-minimum row — no locked
  battery; locked twins cover foreign-purpose rejects (twin13 rows,
  locked PASC-EP-E008) and quoted-key/unknown-tag/datum/arity verdicts
  (locked PASC-P5-E005 / PASC-EP-E008 / PASC-EP-E009). RewardCred-subject
  form (`[Context.RewardCred]` withdraws-from subject): no locked
  spelling — locked `WithdrawsFrom` takes a const key. RewardCred
  literal-key operands (quoted keys): no locked spelling — locked
  refuses quoted keys PASC-P5-E005; the const spells the same bytes.
  PASC-P5-E022 teaching-surface row: retired with the teaching route.
- **Pass-2 group C gaps** (commit `34482aa63`; flagship verdicts moved
  to locked, vault batteries + retired legs deleted): Fc01/Fc03
  `Native_report` canonical measurement — now `Error "native artifact
  retired"`; the canonical FC01 source retires 1:1 at the public route.
  fc03 membership-map aggregate helpers (three-member map V2
  source-map aggregate pins: surface/typed spans, membership-mapping
  provenance) — deleted with the source-map aggregate tests; locked
  const twins exist but carry no membership-mapping provenance.
  Residual-scanner arbitration classes (V1 scanner-earlier-keeps-grammar;
  garbled V2/E010 arbitration pin): the garbled body parses nowhere, so
  both CLI and library report the single located retirement diagnostic;
  the arbitration shape is kept (exactly one owned product error, never
  the residual scanner). Teaching-route a4g site pins and purpose-gate
  site pins (FAM-1): no locked spelling — the locked map uses its own
  sites; the locked twin keeps a validating map with real filename
  provenance.
- **Pass-2 group D gaps** (commit `909ab0bc4`; arithmetic verdicts moved
  to locked call-form): infix `*`/`div`/`mod` syntax over Integer slots
  — no locked spelling; value verdicts moved to call-form
  Mul/Div/Mod. Check-time PASC-P5-E026 (literal zero divisors), computed
  zero-divisor runtime message, legacy PASC-P5-E027 (dynamic arithmetic
  on a legacy predicate leg), static-fold residual pins (literal-only
  trees folded at resolve), parse-positivity and malformed-use shapes
  (STAR parse pins, PASC-P5-E005 resolve pins: arith in a bytes slot,
  dangling `2 * `, unknown integer const leaf, bytes-datum leaf in an
  int tree), additive FC05-vault/plain-operand legs — went with the
  route. Two-negative operands: `Div(-7, -2) = 3` is inexpressible on
  locked (no Integer consts — E005; negated literals elaborate to Calls,
  and calls are not value operands — E008; one datum int only). Nested
  call-form: the older composed two-site probe (`Mul(Div(Dd.x, 2), -2)`)
  needs nesting, inexpressible on locked (E008). E009 stage/code
  difference: the older battery pins check-time E009 (negative dividend
  / negative divisor) where locked refuses dynamic negative bounds at
  run time through the non-negative guard — refusal is the preserved
  verdict, stage and code differ. Reversed-bounds / duplicate-type (retired; was E2502,
  `[PASC-EP-E013]` at 9:3) / singleton /
  ±arbitrary-precision / signed-span nominal Subrange identity pins and
  the fingerprint / Pretty declaration round-trip went with the deleted
  route (group A/C parse-identity coverage: builtin E2202 mismatch pin,
  PC-ID-05 RD/Menhir arbitration, B1 AST-ctor pins, B3 Menhir E1001
  pins, RD type-export pin, hyphenated type/field names, forward
  references, arbitration classes, canonical membership maps); every
  such source retires 1:1.
- **DO(2) retired-API gaps** (product modules deleted; sealed snapshot
  vendored byte-identical into `test/pascard/legacy_regression`):
  PASC-P3-E001..E009 resolve codes with their module — E001 duplicate
  scope, E002 duplicate context, E003, E004, E005, E006, E007, E008
  (scrutinee/arm), E009 — live only in the vendored
  `legacy_regression/surface_resolve.ml`. `V2_teaching.compile_legs`
  two-validity API and the `Recovery_vault` adapter API — deleted with
  their modules (the Menhir `vesting_script_record` and recovery-vault
  adapter shapes retire instead of compiling;
  `probe-dispatch.log` P2). `Canonical_v2.parse` / `compile` API —
  deleted; canonical sources retire 1:1 at the public route.
  `Surface_bridge.of_string` / `parse_fc05_recovery` — public client +
  install test deleted (group A, commit `dc7e9e15c`); negative
  installed-API probes pin the absence
  (`test/pascard/retired_*_probe.ml`). Menhir payload-gate shapes (six
  purposes + payload-gate evaluation) — retire instead of compiling;
  purpose and payload-gate evaluation now lives on the locked route (the
  enrolled locked fixtures keep accept/reject coverage). Fc01/Fc03
  `Native_report` native measurement — `Error "native artifact
  retired"`. The `v2_teaching` example client
  (`examples/pascard/v2_teaching_validity_datum_client.ml`) — deleted.
- **Pass-2 threshold bound-0 vacuity (lane 88 r26, review r23 B3):**
  `CountUniqueAtLeast(…, 0, …)` compiled on the older route is refused
  (E009); on the locked surface it compiles and is vacuously true.
  No tracked source needs a zero bound; the old refusal cell goes with
  the deleted route (no locked twin — a vacuous-true pin would enshrine
  a no-op check). Recorded here as the standing semantic difference.

## 2026-11-21 lane 94 r12 CardaLog locked Count/Sum review-r11 nonblocking notes (branch family/cardalog-count-20261114)

- **FIXED (main value defect, verdict flip in HEAD's favour; review r11
  N-L, pinned lane 94 r12):** the CU-032 corpus multisig validator
  (`signature_threshold(2)` over three `wallet_owner` facts,
  `count(owner_signed(TxInfo, _), Count), Required <= Count`) accepts on
  main with **zero owner signers** — an unauthorized spend authorizes.
  HEAD's distinct-signer Count fold rejects the spend unless **>= 2
  distinct owner signers** sign (a duplicated signature of one owner
  does not count twice). Review r11 measured the full signer matrix
  (none / one / two / three / duplicate / foreign: main accepts the
  no-owner and single-owner rows, HEAD rejects; both accept >= 2
  distinct owners). Pinned in-tree in
  `test/cardalog/test_locked_count_distinct.ml` (`shape-cu032`: 0/1/2/3
  signers plus duplicate-signer rows at default and -O1 with the pinned
  pluc, plus a malformed-signatory twin).
- **RECORDED (review r11 N-K, under the r10 budget criterion):** the
  decided head-tuple dedup on derived Count/Sum raises fees on count
  rows while keeping every row inside budget. 60-row derived growth
  table: HEAD fee 1.3-2.3x BASE fee on the 43 BASE-in-budget count rows
  (sums fall); largest count(outval) 64x4 at 2.34x; the r10 criterion
  holds (54/54 BASE-in-budget rows inside budget on HEAD, one margin
  miss at 60.9%). CU-032: 758 -> 1798 flat bytes at default (+1040
  bytes, about +45,800 lovelace at 44/byte), 1741 -> 3212 at -O1
  (review r11 measured). Cause is a decided correctness rule (distinct
  head tuples, fixing e.g. the CU-032 defect above), not the
  ledger-context class — listed, not blocking; see the shared
  `DEBT-FAM1-FINAL-OPTIMISATION-RUN` row for the final size pass (a
  future pass can reconsider the sort machinery for single-field heads
  such as CU-032's 28-byte key).

## 2026-11-21 CardaLog FAM-1 r14: depth metric recalibrated to flat-bracket counting (lane 91, r14; controller ruling option A)

- **N2 recalibrated (commits 5fefa39ba, ad102a951).** `term_nesting_depth`
  (src/uplc/optimize.ml:5911, spine walk :5917; docs :5855-5873 and
  optimize.mli:235-252) counts a left-nested Apply spine as ONE level:
  the pinned pluc counts each flat `[...]` application bracket once
  however wide, and the printer (`uplc_pp collect_args`) spells a
  spine as one bracket — so the metric measures what pluc parses.
  Var/builtin/error leaves stay 0, constants keep the full type-tree
  count, lam/delay/force/case single-chain boundaries unchanged.
  Calibrated on 127 probes (the review's 36 plus 91 new: an
  ifThenElse-quad ladder, n-ary ladders of widths 2/3/8/16 nested to
  the pluc boundary, one 1022-wide bracket; `r14/calib14.py`, exit 0):
  metric verdict == pluc `--parse-only` verdict on every probe, with
  zero margin (each ladder's 1024-loads/1025-refuses pair agrees, and
  so does each ladder's old-metric flip pair). The old binary folding
  misfires on 21 probes, always by overcount (per-width old program
  depths: quads 2k+3, w2 k+3, w3 k+4, w8 k+9, w16 k+17). Four new
  OUnit cells in `test/cardalog/test_pluc_roundtrip.ml` (spine-one,
  quad boundary k=511, located spine, 400-quad pluc roundtrip).
- **Sweep main 3bab7f68c vs HEAD: 3122 rows, 168 diffs, zero
  depth refusals.** 166 are CardaLog (own language): 80 status rows in
  decided/forward-parity classes (E3102->E3013 x38 called-no-clauses;
  ok->E3013 x8 RULING-2 unported; narrowing/E3102/E2001->ok x10
  forward parity; LC2-E-LEGACY->E3102/E3013 x6; E3102->E3103 x4 range
  restriction; E3103->E3013 x2 (CU-164, both decided refusals);
  ok->E2013 x2 datum strictness; 10 missing-src rows on lane-added
  fixtures) and 86 byte rows (42 same-source
  printer/lowering evolution, 44 lane-added/rewritten sources). The
  2 non-CardaLog rows are both CABOL -O1 guard rescues on same
  sources; pascard/abas/karda zero. Ordered rows: CU-017/059/106 -O1
  (cabol and pascard) and CU-229 default byte-identical to main;
  CU-229 default metric 987 both sides, loads.
- **Rescue list, measured truth (supersedes the r10 table's
  four-rescue premise).** CU-059 (CABOL), CU-017 (PasCard) and CU-106
  (PasCard) no longer fire the guard at -O1: they parse-load, so the
  head artifacts are main-identical. CU-006 -O1 still rescues (main
  metric 1074, pluc parse-refuses -> head metric 588, loads including
  `echo-flat`). CU-229 -O1 now rescues instead of refusing (main
  metric 1042, parse-refuses -> head metric 924, parse-loads; the
  ladder succeeds at parse level, so per Ruling 1's mechanism the
  compile emits rather than refusing BE-UPLC-DEPTH — the order's
  "still refuses" premise assumed the ladder would still fail). For
  every guard-firing row main's artifact is parse-unloadable, as
  Ruling 1 requires. Whole test/cardalog green (91 suites, 1674
  tests, 0 failures), test-golden-uplc green (97 passed, 0 failed, 18
  skipped), test-example-sourcemaps PASS (83 pairs).
- **Finding (forward question, not implemented): parse-loadable is not
  flat-encodable in pluc.** pluc flat-encodes with the OLD binary
  budget (measured on the ladders: old depth 1024 loads, 1025
  refuses, e.g. w2_1021/w2_1022, w8_1015/w8_1016, w16_1007/w16_1008).
  Pre-existing on main, independent of this lane: main's own CU-229
  default (old 1330), pascard CU-017 -O1, cabol CU-059 -O1 and pascard
  CU-106 -O1 artifacts parse but fail `echo-flat`, while cabol
  CU-017/CU-106 -O1 and pascard CU-059 -O1 pass both. (Our
  `Flat_encode` models the codec bit-for-bit but NOT pluc's
  nesting-depth rejection, per the `exact_flat_bytes` comment in
  src/backend/compile.ml; the CLI flat payload comes from pluc.)
  Consequences at HEAD: the CU-229 -O1 rescue (old 1045) and the
  main-identical CU-229 default (old 1330) parse but do not echo-flat.
  If "load" should also cover CLI flat-payload production, the guard
  would need a second (binary) criterion — which would un-ship the
  byte-identical rows the option-A ruling requires. Left for the
  controller; the metric change itself is complete per the ruling.

## 2026-11-22 PasCard lane 88 r18 — merge main 4733b2fe8 (review r16 N1/N3)

Lane 88 merges main 4733b2fe8 (lane 99 r11-r12b AdaBasic D2, lane 91
r16, lane 90 Karda FAM-1) with no history rewrite; the only hand-merge
is `src/backend/residual_sc_fragment.ml` (lane 99 `~d2_checks` threading
kept, lane 88 `?fail_term`/`?ti_fields_var` layered on top), the two
generated manifests re-resolved by procedure. **N1 (ruling-B
boundary):** a fault that swallows the locked header falls to the older
route — an unterminated string/comment before the locked markers leaves
the lenient scan with no markers, so dispatch picks the canonical route
with BASE's diagnostic and no artifact either side. **N3:** the stale
FC03 fee row below is refreshed with the reviewer's measured values
(r16 `q3c_fee*.log`), corroborated on the merged tree (FC03 port flat
1515/1303 B default, 4336/2860 B -O1): the twin's size over the
older-route original is a correctness fix — main's locked compiler
mis-lowers the 2-of-3 or-chain (448 B default, rejects the valid
a2+a3/a1+a3 pairs) while the twin accepts every valid pair at default
and -O1.

## 2026-11-18 PasCard lane 88 r13 — ADDENDUM 8: purpose casts for value legs (D-1), policy-id key slot (D-3)

Lane 88 r13 implements the two 2026-11-18 user decisions. (1) Value
legs (MintsAssetAtLeast, MintsAssetExactly, SpendsAssetAtLeast,
OutputPaysAssetAtLeast, OutputPaysLovelaceAtLeast and every other
OutputPays* leg, AssetPaidToAtLeast, EndsBefore, EndsAtOrBefore) and,
by the r13 audit, SignedBy, StartsAtOrAfter and StartsAfter need a
purpose cast; a program with no cast at all is a located PASC-EP-E008
at the leg naming the Spending cast (the older Spending default).
Correction in-round: the legs need ANY cast, not specifically
Spending — their walks read purpose-free TxInfo fields, so a
Minting/Certifying cast pins the purpose exactly like the older route
(r11 pairs: all seven Minting-cast + SignedBy corpus rewrites
CU-051/052/053/092/095/203/227 verdict-agree, incl. Minting
flat_accept; the first r13 gate over-refused them and was narrowed,
`src/pascard/ep_check.ml` `cast_need`). 6(3) legs keep their specific
purpose. No-cast R2 battery rows become refusal cells (twin4 8:3,
twin11-before 6:3, signedonly 8:3, def + O1); Spending-cast twins stay
the parity twins (verdict sets match r11; sha/twin2 tag/arity rows now
agree by r12 BL-1; twin2b non-Constr TxInfo faults at default per the
sealed envelope). ValuePaidToAtLeast, Sha256, Sha256Of stay
purpose-free (S-02 Spending guard). (2) The policy-id slot is a FAM-2
key slot: validated 56-hex constructor or declared constant; quoted
strings refuse PASC-P5-E005 at the leg (`check_policy_id_operand`;
token slot keeps the asset-bytes rule; no empty-policy spelling on
the locked surface — Ada reads through the lovelace legs; the
PlutusV3.pasunit `PaymentKeyHash` slot spelling is already the
declared-constant form, no change needed). Checks: build green; 102
pairs all agree except the same 34 documented pairs-6 dropped-leg flips as
r12 (CU-170 x10, CU-174 x8, CU-175 x8, CU-205 x4, CU-172 x2, CU-182 x2);
refusals 10/10 REFUSE-OK;
337-source sweep only decided survey-probe flips (locked_posixtime and
locked_3arm refuse E008; vesting_claim DIFF byte-identical to r12);
full test/pascard + test/family green; fee table stands with the r14 NB-1
correction (24/24 fee_src compiler outputs byte-identical true-r12 vs r13 —
no artifact moved; the 12 default OFF rows are reinstalled from the cast
sources in r14, all PASS).

## 2026-11-18 PasCard lane 88 r12 — Fable r11 blockers B1/B2/B3 fixed; fee rows re-measured (all still PASS)

Lane 88 r12 closes the three r11 blockers. B1: the locked TxInfo
envelope stage is now kept for the sha256 legs (`expr_reads_staged_tx`
true arm, `src/pascard/ep_check.ml`): the sha walks never touch TxInfo,
so skipping the stage dropped the default ledger-context envelope check
the older route enforces (older route rejects tag/arity/kind mutants
with a located check; the unstaged twin accepted them). Every other
non-staged leg was audited old-route-vs-twin on tag/arity/kind mutants:
the value/mint/outputs/validity/own/withdrawal/threshold/output-datum
walks reject a mistagged TxInfo exactly like the older route, and the
governance and reward-credential legs never touch TxInfo on either route
— only the sha legs needed the stage. B2: the eight purpose-free value
twins (4-8, 11-before/at-or-before, 12, 15b-flat) now carry the
`Spending` cast the older flat value route defaults to, reaching parity
on wrong-purpose (tags 0-5) and malformed-ScriptInfo (arity +-1,
non-Constr) rows at default and -O1; the no-cast R2 twins (sha,
StartsAtOrAfter tag, SignedBy rekey, mint tag-legs) keep documentary
rows pinning the any-purpose acceptance pending D-1. No compiler change
for B2. Every twin battery now carries TxInfo tag/arity/non-Constr rows
at default and -O1 (TxInfo stage or own-walk checks agree with the older
route; ledger-off agrees except where the degraded unwrap faults a
non-Constr shape). Fee re-measure (ADDENDUM 7 driver over rebuilt
off-artifacts): the 12 affected -O1 off cells move up (cast + stage bytes)
and all stay PASS; the 12 default off cells were scored on stale pre-r12
artifacts in r12 (the install wrote the new default compiles to unread
`.off.def.uplc` names) and were reinstalled from the cast sources in r14
(+8..10 B, all PASS); `fee_r11.tsv`/`fee_r12.tsv` corrected in place; STOP
table byte-identical. The 12 -O1 CROSS-CHECK MISMATCH lines in fee_r12.log
flag the genuine cast/stage program change versus the r11 driver FEEPROBE
baseline, not a scoring error — the -O1 rows score the new artifacts
correctly; 'cross-checked to the digit' holds only for the un-re-spelled
rows.
102-pair battery: pairs-3/4/5/7 ALL-AGREE, pairs-6 the same 34 documented
dropped-leg flips as r11, refusals 10/10. 286-source sweep: zero unexpected
DIFFs (locked-syntax lane evolution only). B3 + NB-3/NB-4/NB-6 docs done.

## 2026-11-18 PasCard lane 88 r11 — ADDENDUM 7 fee classification: 6 tolerance + 8 fail pairs at -O1 (open, FAM-1 final optimisation run)

**OPEN (recorded lane 88 r11, branch `family/pascard-fam1-20261113`).**
The per-twin ADDENDUM 7 fee probe (temporary in-process driver reusing the
twin batteries' exact compile calls, sources, contexts, and check policies;
every (cpu,mem) reproduces the suites' prints to the digit; fees scored with
`scripts/cost` on pluc-evaluated accept contexts) classifies every forward
twin at default and -O1 against `twin_off_fee <= (old_fee + allowance) * 1.02`
(old = lane-built older-route artifact, byte-identical to main's per the r10
session-8 sweep and the r11 twin13-cert/voter/proposal -O1 exact matches).
All verdict batteries agree old/twin-off/twin-on at both levels (malformed
contexts included); all in-suite cpu/mem caps hold strictly. The fee
dimension leaves one systematic residue class at -O1: the datum-stage decode
walk (Spending cast + record projection + Tag/interval gates) unrolls
~+28-32 witness bytes, and the larger corpus programs unroll more. No
decided-check allowance covers it (both routes decode the same datum), so the
cap outcome stands as measured. Full table:
`T/l88-pascard/r11/fee_r11.tsv` (twins) + `T/l88-pascard/r11/stop_r11.tsv`
(rewrite pairs).

- **TOLERANCE (passes only by the 2% tolerance; tracked here, closable by
  the final optimisation run):** twin15b-dyn-mul -O1 (+1.56%: fee 65320.78
  vs 64317.27, +28 bytes); twin15b-dyn-div -O1 (+1.54%: 66103.86 vs
  65100.34, +28 bytes); twin15b-dyn-mod -O1 (+1.54%, same figures);
  twin15b-leg-pays -O1 (+1.45%: 70424.81 vs 69421.30, +28 bytes);
  twin15b-leg-paid -O1 (+1.36%: 74586.38 vs 73582.87, +28 bytes);
  twin15b-leg-spends -O1 (+1.40%: 75694.92 vs 74647.40, +29 bytes).
- **FAIL (beyond tolerance; dedicated shrink work in the FAM-1 final
  optimisation run; retirement stays disarmed):** twin1 -O1 (+13.64%:
  45764.04 vs 40271.93, +160 bytes OutputDatum walk unroll);
  twin9-datum -O1 (+2.61%: 47351.68 vs 46146.64, +32 bytes);
  twin14-upper-strict -O1 (+2.66%: 38673.32 vs 37669.80, +28 bytes);
  twin14-upper-nonstrict -O1 (+2.66%, same figures);
  twin15b-leg-exact -O1 (+2.66%: 40448.48 vs 39400.96, +29 bytes);
  twin15b-leg-mints -O1 (+2.57%: 41799.51 vs 40751.99, +29 bytes);
  CU-117 -O1 (+29.12%: 108678.73 vs 84172.04, +531 bytes);
  vault -O1 (+29.56%: 106894.97 vs 82507.11, +528 bytes).
- **RewardCredIsPubKey variant gap (no locked spelling; not a fee row):**
  the locked surface has `RewardCredIs` (payload equality, twin battery
  `test_cred_agrees` green default + -O1) but no PubKey-variant leg, so the
  older `RewardCredIsPubKey()` nullary check has no same-semantics locked
  twin; the locked const twin accepts script credentials with equal bytes
  where the older PubKey leg rejects. Forward path: locked `RewardCredIs`
  with a pubkey const. Review to adjudicate: add a variant leg vs accept
  the documented gap.

## 2026-11-18 CardaLog FAM-1 r12: review-r4 notes N1-N3 (lane 91, r12)

- **N1 (dead `:- param` now type-gated; commits 5583e8131).** The r10
  R3-B2 row above overstated the gate ("validates every sidecar
  value"): a declared parameter no clause calls compiled any sidecar
  value into an inert, byte-identical artifact. The expectations are
  now declaration-driven (`Locked_typed.program.param_types`: the
  resolved position-1 `:- argument` type of EVERY declared `:- param`,
  called or not) instead of the call-site walk — the
  PasCard/AdaBasic/Karda posture (every `checked_param`/binding/declared
  name). Pinned in `test/cardalog/test_locked_params.ml` (`dead param
  misfits refused`: wrong-length key + non-integer sidecars refuse with
  located BE-PARAM-TYPE at default and -O1; fitting values compile at
  both).
- **N2 (depth metric exact for var/builtin/error leaves; commits
  54f822009, 3a7185126).** `term_nesting_depth` counted those leaves 1
  while the pinned pluc counts 0 (conservative by one per leaf); now 0,
  exactly as pluc counts, while constants keep the full type-tree count.
  Re-calibrated against pluc on the review's 36 depth probes
  (var/builtin/error, unit/integer/bytestring/Data, list/pair nestings):
  metric <= 1024 iff pluc loads, 36/36 (`r12/calib_depth.py`). New leaf
  cell `guard counts var builtin error leaves as zero` next to the
  `test_guard_type_nesting_*` cells (the constant-leaf arithmetic cell
  is unchanged). Shared file `src/uplc/optimize.ml` changed: pre-vs-post
  five-language sweep over all 3122 tracked-source rows at default and
  -O1 (post-N2 binaries vs the review's kept pre-N2 rows + artifacts,
  `r12/sweep12b.py`): 2472 ok rows byte-identical (CABOL 1322, PasCard
  342, Karda 300, AdaBasic 274, CardaLog 234 — zero movement outside
  CardaLog), 648 refused rows code-identical, 2 diffs both CU-229 CABOL
  rows where the review recorded a 600 s harness timeout and the longer
  run completes as the same BE-UPLC-DEPTH refusal. CU-229 still refuses
  with no artifact at both levels; only the message depth moves 1331 ->
  1330 (default) and 1164 -> 1163 (-O1), the corrected leaf (`r12/cu229`
  logs). No other language changes bytes, status, or code.
- **N3 (shipped FC05 fee rise is the FAM-2 key-width allowance).** The
  r11 row's +50 flat bytes (582 -> 632 default, 1187 -> 1237 -O1: the
  3-byte atom `ben` -> the 28-byte frozen key at two constant sites)
  cost exactly 50 x 44 = 2200 lovelace. Re-measured lane-side (main text
  on the MAIN-ref compiler vs shipped text on HEAD, accepting ok_45 and
  split_20_20 vectors, `r12/fee12.py`): default ok_45 30494.40 ->
  32694.43 (+2200.03, +7.21%), split_20_20 +2200.05 (+6.80%); -O1 ok_45
  +2200.03 (+3.49%), split +2200.05 (+3.30%); memory +0, cpu +450/+675.
  The rise is the decided FAM-2 key-width allowance, not codegen drift.

## 2026-11-18 CardaLog FAM-1 r11: R3-B1 decision (C) + cost-unit pin (lane 91, r11)

- **R3-B1 decision (C) (shipped FC05 claim; r11).** The controller
  rejected both (A) ship-it-refusing and (B) weaken-FAM-2 and ordered
  (C): keep the shipped
  `examples/family/contracts/FC05-vault-claim-cancel/cardalog/claim.clog`
  on main's text and main's older every-output-counting route, changing
  ONLY the key literal `ben` (line 8) to the FAM-2-valid frozen
  beneficiary key `82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b`
  (the FC05 SPEC / sibling PasCard value; mirrors the r7 FC06 buyer fix).
  It compiles on HEAD again; verdicts equal main's text on main's
  compiler for every key-substituted vector (20+20, 25+25, 15x3 accept;
  underpaid, wrong beneficiary, wrong signer reject; plus ok/exact/
  split-distinct/early cells), default and -O1, real pluc probe
  `T/l91-cardalog/r11/probe_b1_r11.py`. Flat bytes (main text vs
  key-substituted, MAIN-ref compiler): 582 B -> 632 B default,
  1187 B -> 1237 B -O1; the pretty-UPLC diff is exactly 2 lines, each a
  key-constant-only swap at the signer-match and paid-to-match sites
  (2 sites x 25 B = +50 B). HEAD vs MAIN-ref on the new text is
  flat-byte-identical at both levels (same route/codegen). The locked
  rewrite stays `test/cardalog/fixtures/fc05_locked_claim.clog` with its
  equal-split expected failures (lane 94). Supersedes the r10 row's
  "flat-identity unreachable" NOTE below (kept as history).
- **test-cost-unit pin (r11).** `test_the_five_gaps_are_named` failed
  because lane 91 r2's FC04 cardalog-port rewrite gave the port
  accepting/rejecting contexts, so `fc04-cardalog-port` is no longer a
  declared gap. Proven lane-caused (on MAIN 50d59c95e the row is
  note-only CLOG-E2001, so the five-list passes; only the manifest row
  changed). Re-pinned to the exact four remaining gaps with the reason
  (commit 610ca6313); the assertion stays an exact equality.

## 2026-11-17 CardaLog FAM-1 r10: review-r3 blockers + controller rulings (lane 91, r10)

- **R3-B1 (shipped FC05 claim; commit e611f6822).** The shipped
  `examples/family/contracts/FC05-vault-claim-cancel/cardalog/claim.clog`
  is main's text again (byte-identical; verified empty diff). The locked
  rewrite lives on as `test/cardalog/fixtures/fc05_locked_claim.clog`
  with the equal-split rows as expected failures (user decision +
  lane 94). NOTE: main's text carries the atom key `ben`, so on HEAD it
  refuses with the located FAM-2/LD-D4 key error (CLOG-E2013, decided
  class, same as the fc01 raw-atom files) instead of compiling to main's
  artifact — "flat bytes == main" is unreachable without weakening FAM-2
  (controller decision recorded in the lane 91 r10 report). BASE accepts
  20+20 / 25+25 / 15x3; the fixture collapses them (reject, default and
  -O1, ON and OFF). The reviewer N8 cost pair belongs here: claim.clog
  old vs twin OFF FAILs the ADDENDUM 7 cap (+62.9%/+34.8%); part of the
  rise is the FAM-2 key width (3-byte atom vs 28-byte key), an allowance
  that has not been measured.
- **R3-B2 (BE-PARAM-TYPE on `:- param`; commit 0e4dda2b3).** FIXED. The
  locked `:- param` route validates every sidecar value against the
  checker's own resolved `:- argument` types (payment_key_hash: 28
  bytes; integer: integer; tx_info/data/untyped: any Data), with a
  located error naming the parameter (expected + actual type/length) —
  the family posture, as in pascard/adabasic/karda. 12 misfit rows +
  4 fitting rows through the real CLI seam in
  `test/cardalog/test_locked_params.ml`.
- **R3-B3 (installed API baseline; commit 3c6379597).** Re-pinned for the
  two r9 readers; additive only; ox_h11 (2), ox_h12 (3), rb01 (10) green.
- **RULING 1 (depth guard; shared code `src/uplc/optimize.ml`,
  `src/backend/compile.ml`).** The guard may rewrite an artifact (and
  thin its -O1 source map) ONLY where the unguarded artifact cannot load
  in the evaluator; everywhere else it returns the term physically
  unchanged. The measure now counts type nesting in list/pair constants
  as pluc does (calibrated 2026-11-17: list-of-int fails under 1021 lams
  and loads under 1020; list-of-pair under 1019; pair under 1020; atoms
  and Data add nothing). Where the ladder still ends over the limit
  (CABOL CU-229), the compile refuses with located BE-UPLC-DEPTH naming
  the measured depth and the 1024 limit — never a silent unloadable term
  (proved: pre-fix CU-229 emitted 1344593 B of text pluc refuses with
  "Term nesting too deep"; post-fix it refuses BE-UPLC-DEPTH with no
  artifact). The four rescued non-CardaLog artifacts, before (BASE -O1,
  unloadable) vs after (HEAD -O1, loads in pluc), map density
  segments/names:

  | unit | BASE map | HEAD map | HEAD flat |
  | CU-006 (CABOL) | 19757 / 671 | 14253 / 228 | 6329 B |
  | CU-059 (CABOL) | 107257 / 2177 | 67497 / 497 | 29675 B |
  | CU-017 (PasCard) | 14641 / 898 | 9009 / 206 | 3788 B |
  | CU-106 (PasCard) | 8857 / 547 | 5511 / 135 | 2335 B |

- **RULING 2 (five unported tx_info `:- param`s reverted; in tree).** The
  deployment-value sanction (ADDENDUM 6(4)) does not cover checks: the
  five tx_info-typed parameters standing in for unported logic are back
  to main's text (`:- predicate` + `:- argument` + `:- determinism`, no
  clauses) — ledger_mint_redeemer_present (CU-051),
  validity_entirely_before_epoch + groth16_proof_verifies (CU-063),
  guess_verified (CU-141), unvested_value_preserved (CU-154) — and all
  four units refuse located CLOG-E3013 on HEAD (decided class, same as
  the nine sweep units). They are UNPORTED (logic in the off-chain
  remainder / CLG-15): no sidecar, no artifact, no accepting context.
  CU-154 keeps `:- param(vesting_owner/1)` (payment_key_hash deployment
  value, sanctioned) but the unit stays refused on the unported check.
- **RULING 3 (what the migrations preserve + sizes).** The `:- param`
  migrations preserve verdicts vs main ONLY for non-matching sidecar
  values (0 diffs on the compiling corpus units x contexts x levels);
  matching values newly ACCEPT, by design — the deployed leg can now
  pass (42 accepting rows: CU-031 8, CU-035 12, CU-111 20, CU-214 2). Applied
  flat sizes, BASE (main text) vs HEAD (applied, non-matching sidecar),
  default and -O1:

  | unit | default | -O1 |
  | CU-031 | 1256 -> 1279 (+23) | 3244 -> 3254 (+10) |
  | CU-035 | 579 -> 619 (+40) | 1656 -> 1691 (+35) |
  | CU-111 | 728 -> 791 (+63) | 1981 -> 2061 (+80) |
  | CU-144 | 495 -> 762 (+267) | 1436 -> 1761 (+325) |
  | CU-203 | 306 -> 564 (+258) | 843 -> 1340 (+497) |
  | CU-214 | 940 -> 3680 (+2740) | 2487 -> 6937 (+4450) |

  BASE's clauseless relations lowered to `false` with the continuation
  dropped, pruning the guarded legs; `:- param` performs the real check
  (decode + unify + surviving leg).
- **RULING 4 (round-trip cell; in tree).** `test_pluc_roundtrip.ml` no
  longer evaluates the curried CU-214 audit form with the context as its
  first argument: the verdict-agreement cell compiles CU-214 applied
  (expiry 999999, owner 28x0x44, both levels) and evaluates the true
  single-argument application (reject/reject).

## 2026-11-17 CardaLog FAM-1 r9b: R2-B2 fixed, :- param convention shipped (lane 91, r9b)

- **R2-B2 FIXED (commits 071d573a0..4a5ac211d + test, r9 + r9b).**
  User decisions (ADDENDUM 6(4), 2026-11-17): CLOG-E3013 stays and names
  `:- param(p/n)`; `:- param` compiles on the locked route (deployment
  values bound at apply time, leading-binder seam, hash-after-apply);
  the 10 corpus files + 9 sweep units with deployment values migrated
  from dummy `1 = 0` clauses (CU-125 arity-2 unported logic stays
  explicit-empty); verdicts preserved (0 diffs). Two evaluator-defects
  fixed: (a) text printer spelled Data constructors lowercase, which
  pinned pluc rejects — every applied (`--params`) artifact text was
  unloadable (uppercase now; maps stable, same length); (b) -O0/-O1 ran
  no depth compression, so CU-214 (CPS depth 611) and the FC05 locked
  dispatch (810756 B text) exceeded pluc's 1024-AST-level limit — the
  backend now guards nesting depth after UPLC optimize (beta+deadbind,
  then +constfold, then full O3 shaping, only when over the calibrated
  limit; at-or-under returns physically unchanged). CU-214 audit
  3612/6867 B and applied 3680/6937 B flat (default/-O1) load; FC05
  fixture 2518/5084 B loads; O3 bytes identical pre/post fix.
  `test/cardalog/test_pluc_roundtrip.ml` pins it: depth arithmetic, the
  two repros (load + verdict agreement across levels), and the
  family-wide sweep (269 tracked `.clog` at default and -O1, 240
  artifacts, 0 load failures).
- **CU-144/CU-203 -O1 rises explained (not removed).** Applied -O1:
  CU-144 1758 B (BASE 1442), CU-203 1340 B (BASE 849). BASE's clauseless
  relations lowered to `false` with the continuation dropped, pruning the
  guarded legs; `:- param` performs the real deployment check (decode +
  unify + surviving leg). Verdicts preserved.
- **FC05 -O1 note for the r8 line above:** the locked rewrite lives as
  `test/cardalog/fixtures/fc05_locked_dispatch.clog` (R2-B1); its -O1
  now encodes via the depth guard. The equal-payout verdict gap still
  needs lane 94's every-output fold.

## 2026-11-17 CardaLog FAM-1 r8: size state, N3 rows, E2001 main defect, R2 dispositions (lane 91, r8)

- **Size state (merged main 50d59c95e; witness bytes; r8 fee_rerun + r2
  batteries corroborate).** FC04 ON 808/1947, OFF 393/639 B (old seam
  artifact 360/651 B re-verified r8 via the residual `--source`
  profile, verdicts identical: mint_one accept, zero/two/no-input
  reject/check). Residue +33 B default / -12 B (-O1 passes): 12
  single-use non-total lets (~2.75 B each) — authority walk 5
  (ll_r_58/72/76/78/80), mint walk 6 (ll_r_6/31/115/123/125/131),
  purpose/head 1 (clog_psg_16). Locked-side exhausted (CPS prims
  mandatorily letcont-bound; all 12 uses conditional; fault-timing
  load-bearing; no O3 pass takes them); needs shared CPS Case node
  or totality-lane coordination (F4). FC06 ON 1451/3881, OFF 682/1780
  (old 808/1893; margins 126/113 B). Twin ON-vs-OFF verdicts
  identical on the 39-vector FC04, FC02 and FC06 batteries except the
  documented checks-OFF disclosure rows (ruling 18/09/02) and the
  pre-existing ctx_two_fields kind move. N10: the r7 ITEM 1(a) size
  patch also moves checks-ON bytes (FC04 848->808, FC06 1503->1451
  default) with identical verdicts.
- **N3 FC03/FC05 fee rows (refreshed r18 with the r16 reviewer's
  measured values, `T/l88-pascard/review-r16/logs/q3c_fee*.log`,
  corroborated on the merged tree: FC03 port flat 1515/1303 B default,
  4336/2860 B -O1).** FC03 old (older-route original, main binary)
  408/22437 and 812/45395; twin ON 1515/70153-72053 and 4336/203855-208740,
  OFF 1303/59624-61357 and 2860/130492-134497 — OFF exceeds old by
  895 B / 2048 B. Main's locked compiler on the merged source is 448 B
  default but mis-lowers the 2-of-3 or-chain (rejects the valid a2+a3 /
  a1+a3 pairs), so its bytes are not a cost baseline; the twin agrees
  with the older-route original on every accept/reject vector at default
  and -O1. Single-signer cells stay cheaper than the original OFF
  (shared_signer/FC05-cancel 148/7556 vs 310/15902 default, 267/13922 vs
  674/35697 -O1; FC07 194/10065 vs 280/14800 default, 540/28292 vs
  685/36570 -O1) and near-identical ON (331 vs 343 B / 1721 vs 1744 B
  against main's binary on the same source). FC05 dispatch-claim old 1029/53398.14 and
  2311/121775.28; twin ON 2524/124665.71 and (-O1 unencodable),
  OFF 1441/73228.53 and 3240/161706.85 — OFF exceeds old by
  412 B / 929 B (cancel: old 50292.74/115127.94, ON 119784.85, OFF
  68635.26/156504.84). ADDENDUM 4/5 caps not met; retirement OFF so
  this blocks the flip, not the merge. RULING (ADDENDUM 12(5)(6),
  user decision 2026-11-23, recorded lane 88 r22): the fee cap is NO
  LONGER a release or retirement gate — twin parity is not required
  either — so these misses no longer block; they stand as measured
  cost-optimisation items on their own measure-first track. R2-B2.1: FC05 dispatch ON -O1
  (810756 B text) is unencodable by pinned pluc on the merged tree
  too (pre-existing since d50b29976; needs lane-94 fold work).
- **ITEM 3 E2001 main defect (r8 archaeology, reported not fixed).**
  The FC04 old program (f173c321b^ port.clog, 4 lines) still compiles
  on the older route (library `Surface.compile` green;
  `compile --source` exit 0 with map; 360 B artifact above). The
  default CLI refuses it: bounded-auth plan check runs first
  (CLOG-E2001, needs declarations; ordering from 8ee26cd69, Aug 27)
  and the surface fallback — which compiles fine — is failed by the
  nonempty-source-map gate the residual cardano-policy path does not
  satisfy (7575104ad, Aug 29, "fallback success requires nonempty
  Source Map v3"). Candidate fixes (controller): emit maps from
  `compile_cardano_policy_with`, or route cardano-policy shapes to
  the mapping public-line path.
- **R2 dispositions (review r2, VERDICT: REVISE).** Fixed r8: R2-B3
  (claim.clog verdict pins), N1/N2/N4/N7/N8/N10. Needs controller:
  R2-B1 (FC05 equal-payout accept-vs-reject needs lane 94; sequence
  or explicit gap acceptance), R2-B2.2 + NOTE 1 (E3013 posture is a
  user decision: keep+document, downgrade, or lower `:- param`),
  N5 docs gated on NOTE 1. Retirement stays OFF.
- **Retirement: OFF** (FC04 default pair 393 > 360 fails; -O1 passes;
  no CLOG-SURFACE-RETIRED pins in HEAD tests).

## 2026-11-17 ox-h11 installed-interface digest baseline stale — RESOLVED (lane 91 r7)

- **FINDING (pre-existing, test-only, no verdict or byte impact):** six
  digest rows were stale against approved lane-91 interface changes
  (r2 FAM-2 validated keys 521fddf99: `fc01_live_plan.mli`,
  `fc03_live_plan.mli`, `fc05_cancel_plan.mli`, `fc05_claim_plan.mli`,
  `syntax.mli` token `Equals_token` d328f006a; r7 B2 bridge spelling:
  `fc03_fixture_plan.mli`). A further eleven apparent mismatches are
  false positives of a naive file-md5 audit: those interfaces carry
  the approved explicit-request variant lines the test strips before
  hashing (verified with an exact port of
  `strip_explicit_request_variants_mli`; 18/29 pins reproduce
  byte-exact, and the `syntax.mli` pin reproduces exactly after the
  `Equals_token` needle refresh — the needles absorb the drift).
- **FIXED in lane 91 r7:** all six rows re-pinned to exact normalized
  digests (each change attributed to its approved commit; the
  `syntax.mli` digest pin is unchanged, only its Q-R needle gains
  `Equals_token`). Suite 2/2 green on HEAD. BASE (main) is unaffected:
  r2 is not on main and the F1-F3 rows are strip-immunized.

## 2026-11-15 CardaLog FAM-1 r5 item-1 attribution + prefix-walk fix — DONE (lane 91, r5)

- **Attribution (measured, ledger-context off, witness bytes).**
  Sequential peels (one check class/leg removed at a time, exact
  telescoping sums) plus full-context one-removal variants:
  - FC02 (old 285B, twin-off 351B, residue +66): purpose 96 /
    message-eq 19-20 / message-read 5 / signature 186-217 (includes
    the runtime per-element 28-byte key-width validation, no
    short-circuit) / min-scaffold 14. Old-route removals refused
    (CLOG-LC2-E-SHAPE: authorization rule must contain exactly one
    negated deny goal), so no old-side marginals exist. Purpose is
    same-check: old rejects a rewarding purpose with correct message
    and owner signature (also with inputs present) while the
    purpose-free twin accepts. FAM-2 key validation is static
    (checker refuses non-56-hex, CLOG-E3011) with ~0 runtime bytes
    (G2-form+Key-equality twin measures byte-identical to enrolled
    at default, 351B). Allowance 0; uncaused 66B.
  - FC04 (old 360B, twin-off 505B, residue +145; -O1 old 651B vs
    721B, residue +70; N3: the old bytes are the library-seam
    artifact via Surface.compile_with — the BASE CLI refuses
    port.clog with CLOG-E2001, so no public-route old program
    exists): authority 197 (old 138) / mint-check 121 /
    mint-read 56 (old mint leg total 132) / head+purpose 117 /
    min-scaffold 14. Purpose pair: purpose-carrying 346 vs
    purpose-free 251 (95B) and 401 vs 309 (92B). Old route already
    has Guard_minting purpose gate, own-policy projection, and both
    legs (`Residual_sc_pred.compile_minting_legs_with`,
    `Fragment.minting_exactly_one_token` /
    `minting_authority_input_spent`), so every twin check is a
    same-check. Allowance 0; uncaused all (145/70).
  - FC06 (old 808B, twin-off 883B, residue +75): refund leg 383 /
    claim leg 249 (preimage 67 + sha 7 + sign/head rest) /
    tag+dispatch-call 20 / head+datum+purpose 218 / min-scaffold
    14. Full-context: validity pair 339, both-sigs 282 (includes the
    runtime per-element 28-byte key-width validation on both signer
    walks, no short-circuit), sha 7.
    Old FC06 port (`Fc06_dispatch_family`: "purpose gate ->
    datum envelope -> context") already gates purpose, checks the
    strict Constr-0/4 datum envelope, and dispatches both legs, so
    every twin check is a same-check. Old-route removals refused
    (CLOG-E2792 exact-shape port, CLOG-E2011). Allowance 0;
    uncaused 75B.
  Verdicts identical on all accept/reject vectors for every variant
  that keeps the checked leg; old-route purpose enforcement
  re-verified by rewarding-purpose probes (old rejects, nopurp twin
  accepts).
- **Size fix F1 (this session): prefix walk for skip-arity ledger
  patterns** (`src/cardalog/locked_lower_common.ml`,
  `decode_constr` + P_constr site): with ledger-context off, a
  ledger-shape pattern now walks only to the last field the pattern
  reads instead of the full width (arity checks stay on the checks-on
  `take` path; tag/kind handling unchanged; cache key gains the walked
  prefix). Effect on twin-off bytes: FC02 414->351, FC06 939->883,
  FC04 757->505 (default); FC04 -O1 994->721, FC02 -O1 534->466
  (now passes with margin), FC06 -O1 1728->1670. Checks-on (`on`)
  bytes unchanged everywhere (848/1985 FC04 etc.), verdicts
  unchanged. Durable test:
  `test_locked_mint_once.ml` prefix-probe verdicts + 340B bound
  (pre-fix 407B).
- **F1 checks-off disclosure (r7; rulings 02/09/18):** with
  ledger-context off, the twin additionally accepts three shapes the
  base route faulted or rejected: too-short ledger lists (a list
  shorter than the walked prefix is an evaluator fault; ruling 02),
  one-bound validity intervals (ruling 09), and ScriptContext tag 1
  (ruling 18). All three stay inside the opted-out class; the
  checks-on rows keep the full shape. See USAGE.md
  `--unchecked=ledger-context`.
- **Remaining uncaused residues (next):** FC04 145/70 (authority
  197 vs 138; mint 177 vs 132; head 117), FC06 75 (validity
  interval decode 339; claim/refund sign walks), FC02 66
  (signature walk 186). Suspects: per-row rep-conversion layers in
  the locked G4/G8 lowerings vs the older fragments' flat prim
  nesting; interval-decode density for validity. Retirement stays
  OFF.
- **Size fix F2 (session 2, committed 1a6e77873 signed):**
  terminal-miss error at terminal Bool points
  (`locked_lower_common.ml` `terminal_miss` + 12 call-site
  swaps; Fold/Count keep accumulator failure; `locked_fold.ml`
  untouched per lane 94). Twin-off bytes now FC02 347, FC04
  498 / 713 (-O1), FC06 864; residues 62 / 138+62 / 56.
  Checks-on bytes and all verdicts unchanged; whole
  test/cardalog + test/family green.
- **F3 dead (session 2):** `lower_endpoint` dispatch shares
  (sharing probe FORK2-OK); the tx_info miss is single-pattern
  lib inlines, not the endpoint.
- **Residue mechanism (session 2, measured):** old FC06 uses 84
  delay-free `case`s and zero ifThenElse; twin keeps 12
  force+ifThenElse+2delay sites (FC04 10 vs old 4; FC02 3 vs
  old 0). Backend o3 pv11case rewrites force(ifThenElse) to
  `case` only for statically-known-Bool conditions with
  Delay-safe branches; locked CPS let-chains (unknown-typed
  links, nested TIfs, case-conditions) defeat it.
- **F4 verdict (session 2):** dead-let census (binder-only
  `ll_r_` vars) FC02 12 / FC04 9 / FC06 30, head-dominant
  (10/5/24 heads, rest tails). Lowering binds head+tail with
  both used at emission; o3 pv11pair/pv11list absorbs head
  uses into case-lambdas, orphaning the head prim; deadbind
  keeps it because headList/tailList fail on empty (probed
  pluc 0.2.0: both error on `[]`). beta's strictness gate
  refuses single-use inline of partial args used non-strictly
  (under Delay). Backend verdict-safe and correct. No sound
  locked-side-only win remains. Removal needs shared work
  (case-aware orphan elimination in deadbind with
  totality-lane coordination, or a CPS Case node), each with
  the family-wide 5-language BASE/HEAD sweep. Retirement
  stays OFF.
- **F5/F6 landed (session 3, committed 25cd144ab signed):**
  the dead heads were bound-but-never-used at EMISSION (all-opt
  bisection: dead with every o3 pass off): descending to a deep
  read binds intermediate heads nothing wants. `decode_constr`
  skip-arity walk (`project`, ledger-context off only, where
  readers are provably pattern-only) binds just read heads and
  leaves a unit dummy at ignored positions; the mask (pattern +
  record/si-slot readers, conservative) joins the decoded-fields
  cache key; take/fold walks always bind. F6 drops the dead
  last-level tail. Twin-off now FC02 268, FC04 431, FC06 643
  (old 285/360/808): FC02/FC06 PASS with margin; FC04 residue
  71/26. Verdicts identical old/on/off on every vector.
- **F2 REVERTED (session 3, in 25cd144ab):** terminal-miss
  error aborted fold rows — 4 locked_m3 failures (own hash
  joins/spending, sum at script, at-script rows: accept->
  reject). The terminal cell leaks into fold-row bodies (its
  own doc requires "no enclosing fold"); a row miss must
  filter the row, not abort the script. F1 tree m3 47/47 OK,
  F2 tree 4 failures, post-revert 47/47 OK. Proper fix needs
  lane-94 coordination (clear terminal in walk_list_fold /
  walk_map_fold row bodies). F2's -4/-7/-19B forfeited.
- **F5 key fix (session 3, committed 5bda9690e):** splitting
  the cache key on every pattern mask duplicated shared walks
  on pipelines without CSE; fc06 on-O1 nested past pluc's flat
  limit (506KB text, unencodable). Split only when a dummy is
  actually bound (partial skip mask); all-full masks share the
  unmasked key (old sharing exactly). on-O1 flat-encodes again
  (3629); checks-on back at F1 bytes (650/848/1347).
  Retirement stays OFF (FC04 71/26 remains).

## 2026-11-15 CardaLog FAM-1 FC02 fee-hunt reshape — DONE (lane 91, session 3)

- **DONE 2026-11-15 (lane 91, fee-hunt):** the enrolled FC02 port
  reads the hello message explicitly (`redeemer_as_bytes/2` + string
  `=` over G1/G6) instead of head-spelling it (G2): the explicit
  form lowers leaner under -O1 (534B vs 554B old, cpu/mem also
  below old) and keeps the older route's rejection kinds on
  non-bytes redeemers (evaluator fault, as on the typed route;
  the head-literal form checks there instead — pinned G2
  behavior in `test_locked_head_redeemer.ml`). Verdicts identical
  on all seven hello vectors (ok/padded/bad/unsigned/datum-owner/
  constr/padded-constr) at default, -O1, and checks-off.
- Cost table (hello_ok accept, cpu / mem / witness bytes / fee):
  default old 6554648 / 24937 / 285B / 14451.4550, twin
  checks-on 14061821 / 58313 / 650B / 32978.5174, twin
  checks-off 11301766 / 39891 / 414B / 21332.57; -O1 old
  15584404 / 60409 / 554B / 28985.2348, twin checks-on
  48678336 / 193172 / 1744B / 91391.7324, twin checks-off
  15510286 / 58392 / 534B / 27983.51. All three reject vectors
  reject with kind check on every build; Constr redeemers fault
  with kind evaluator, as on the older route (the head-literal
  form checks there instead). Twin-on exceeds twin-off by the
  measured ruling-18 ledger-context class (default +11646, -O1
  +63408). Parity: twin-off <= old HOLDS at -O1 (27983.51 <
  28985.23, all of cpu/mem/bytes below old); default still
  misses (+47%). l4 trailing-garbage pin unchanged (24 lines,
  26:1). G2 stays a pinned language capability; the shipped
  port uses the explicit form.

## 2026-11-15 CardaLog FAM-1 FC06 fee-hunt reshape — DONE (lane 91, session 2)

- **DONE 2026-11-15 (lane 91, fee-hunt):** the enrolled FC06 dispatch
  keeps its verdicts and shrinks from 1261B to 939B (twin-off,
  default): the entry `htlc/1` destructures the script context and
  `htlc_datum_v1` Just-datum once, reads the redeemer tag with
  `redeemer_constr_tag/2`, and selects a semidet `dispatch/7` leg
  over disjoint literal tag heads (0 claim, 1 refund; LD-D3-clean,
  no tag facts). The tag tests stay load-bearing (redeemer-shape
  strictness, phase-8 ADDENDUM 3). Honesty pins re-cut to the new
  idiom (27/27, each mutation re-verified: swapped/retagged heads
  compile or refuse via LD-D3 overlap, miswirings differ-or-refuse);
  l4 trailing-garbage re-pinned to 56:1 (CLI-verified
  CLOG-LC2-E-PARSE 56:1-56:1, same code moved span).
- Cost table, claim accept (cpu / mem / witness bytes / fee):
  default: old 18165512 / 69281 / 808B / 40859.2471152,
  twin checks-on 18791886 / 77426 / 1347B / 65090.3751806,
  twin checks-off 16063831 / 59204 / 939B / 45890.2730151;
  -O1: old 47814032 / 182240 / 1893B / 97254.6397072,
  twin checks-on 66843687 / 267780 / 3629B / 179946.3358327,
  twin checks-off 33675637 / 133000 / 1728B / 86134.1134277.
  Refund accept: default old 41522.98093, on 66247.1733612,
  off 46399.639735; -O1 old 99176.6881189, on 182769.8055991,
  off 86549.6060809. All four reject rows reject with kind `check`
  on every build. Twin-on exceeds twin-off by the measured
  ruling-18 ledger-context class (default claim +19200, refund
  +19848; -O1 claim +93812, refund +96220).
- Parity: twin-off <= old HOLDS at -O1 on both legs (claim -11121,
  refund -12627). At default it misses by 5031 (claim) / 4877
  (refund): 939B costs 41316 lovelace in bytes alone, above the
  40859 cap at zero cpu/mem, so no source-level cut inside the
  decided check set (envelope R2, datum-shape strictness, FAM-2
  widths, tag/arity checks; lowerer bool-branch style) can close
  it. Attribution probes: head+datum+tag alone 265B; claim leg
  +352B; refund leg +322B (validity read alone +133B);
  traversal_bound costs 0B; semidet literal heads lower
  byte-identical to body integer tests. The retirement therefore
  stays OFF; recorded under DECISIONS NEEDED as the fee-cap STOP
  row for item 6.

## 2026-11-14 CardaLog FAM-1 Item-4 FC06 dispatch rewrite — DONE (lane 91)

- **DONE 2026-11-14 (lane 91, item 4):**
  `FC06-htlc-hashlock/cardalog/dispatch.clog` rewritten as a locked
  module (FAM-1 forward surface): `htlc/1` over the `htlc_datum_v1`
  Just-datum; redeemer Constr 0 [preimage] is the claim leg (G9b
  preimage read + G5 sha256 against the datum hashlock, buyer signs),
  Constr 1 the refund leg (seller signs, lower strictly after the
  datum deadline). Keys come from the datum (FAM-2 validated, no baked
  keys). Verdicts preserved (family vectors claim/refund/wrong-preimage/
  refund-equality/unknown-tag/wrong-arity; frozen contract-context
  vectors on the pre-rewrite program; G9/G9b twins on the pre-rewrite
  inline, md5 6b20d97d8b02fb33e9bab14689b80d64). The FC06 claim/port
  support files stay typed (not the enrolled policy).
- Cost table, claim accept (cpu / mem / witness bytes / fee):
  default: old 18165512 / 69281 / 808B / 40859.2471152,
  twin checks-on 24182506 / 101303 / 1802B / 86876.7417826,
  twin checks-off 20081191 / 76384 / 1261B / 61339.2106711;
  -O1: old 47814032 / 182240 / 1893B / 97254.6397072,
  twin checks-on 71091335 / 284135 / 4977B / 240508.2747535,
  twin checks-off 34940323 / 137355 / 2496B / 120268.5807883.
  Refund accept: default old 41522.98093, on 89064.3273141,
  off 63629.9607815; -O1 old 99176.6881189, on 253413.4277752,
  off 127082.7996767. All four reject rows reject with kind `check`
  on every build.
- The parity fee condition (twin checks-off <= old) does NOT yet
  hold: twin-off exceeds old by ~50% at default and ~24% at -O1,
  almost entirely witness bytes (+453B default, +603B O1) from the
  forward route's decided checks (ruling-18 entry gates, FAM-2 key
  widths, datum-shape strictness). Twin-on exceeds twin-off by the
  measured ruling-18 ledger-context class (default claim +25537,
  refund +25434; -O1 claim +120239, refund +126330). The retirement
  therefore stays OFF; the rewrite lands with this attribution
  (FC02/FC04 precedent).

## 2026-11-14 CardaLog FAM-1 G9b claim-preimage gap — RESOLVED (lane 91)

- **RESOLVED 2026-11-14 (lane 91, item 3 G9b):** the locked schema gains
  `redeemer_field_bytes/3` (`redeemer` in, `integer` in, `string` out,
  `semidet`, library primitive `data_constr_field` — the same builtin
  path as `datum_field_bytes/3`; the wrong kind is the goal's ordinary
  failure, as on the older route's `Datum_bytes` redeemer-field read):
  the FC06 claim-leg preimage read. A tag-1 refund redeemer or a
  field-less Constr 0 fails the leg fail-closed. Cells in
  `test/cardalog/test_locked_claim_preimage.ml`
  (19/19: locked claim accept/reject at default and -O1 through pinned
  pluc, enrolled FC06 dispatch claim leg as the older-route twin with
  identical verdicts on the same contexts). Library fingerprint
  re-pinned (a4251e1e5fed00c20ae3ed9bd35f4361, independently
  md5-verified). The refund leg lands with the FC06 dispatch rewrite.

## 2026-11-14 CardaLog FAM-1 G9 htlc-datum gap — RESOLVED (lane 91)

- **RESOLVED 2026-11-14 (lane 91, item 3 G9):** the locked schema gains
  `htlc_datum/4` over the new `htlc_datum_v1` schema module (`:- use_module(htlc_datum_v1).`):
  Constr 0 with exactly four fields — seller/buyer
  `payment_key_hash` (FAM-2 validated keys), hashlock digest `string`
  bytes, deadline `integer` — the family's FC06 datum shape. A wrong
  tag or field count fails the match fail-closed (datum-shape
  strictness, phase-8 ADDENDUM 2). Cells in
  `test/cardalog/test_locked_htlc_datum.ml`
  (14/14: locked accept/reject at default and -O1 through pinned
  pluc, enrolled FC06 dispatch as the older-route twin with identical
  verdicts on the same contexts, E3010 field conflict, E3103
  wrong-arity refusal). No library change, so the fingerprint stands.
  The full claim leg (sha256 over the redeemer preimage) needs G9b;
  the refund leg lands with the FC06 dispatch rewrite.

## 2026-11-14 CardaLog FAM-1 G8 mint-exactly-one gap — RESOLVED (lane 91)

- **RESOLVED 2026-11-14 (lane 91, item 3 G8):** the locked schema gains
  `mints_exactly_one/2` (library primitive `mints_exactly_one`):
  (`currency_symbol` in, `map(currency_symbol, map(token_name,
  integer))` in), `semidet`; walks the mint Value bare and succeeds
  iff the policy's own entry holds exactly one token name with
  quantity one — the same property the older route's
  `minting_exactly_one_token` core enforces (other policies skipped;
  absent own entry fails; second own entry, second token name, or
  non-one quantity is the mode's ordinary failure; malformed mint
  faults in the unwrap builtins, as on the older route). Entries are
  pairs: the key is the first projection, the token map the second.
  There is no nullary clause (import resolution is by name): callers
  pass the policy and the mint explicitly. Cells in
  `test/cardalog/test_locked_mint_once.ml`
  (35/35: locked accept/reject/fault at default and -O1 through pinned
  pluc, direct `mints_exactly_one/2` calls, enrolled FC04 port as the
  older-route twin with identical verdicts, E3009/E3010/E3011/E3017 +
  E3103 refusals). Library fingerprint re-pinned
  (dcf500e76c4ac07b669e4624141319c4, independently md5-verified).

## 2026-11-14 CardaLog FAM-1 Item-4 FC02 rewrite — DONE (lane 91)

- **DONE 2026-11-14 (lane 91, item 4):** `FC02-hello-owner/cardalog/port.clog`
  rewritten as a locked module (FAM-1 forward surface): validated
  `pkh('0ee8…f898')` owner fact, head-spelled `"Hello, World!"`
  redeemer literal (G2), `tx_signer` then `owner` test. Verdicts
  preserved (portfolio 33/33; fee-harness hello_ok accept,
  hello_bad_message + hello_unsigned reject, kind `check` both
  routes). G1/G2/G6/G7 older-route twins now run on a byte-identical
  inline of the pre-rewrite program (md5
  d87e63ec3fbae9c6429c0a15b7efdb4d).
- Fees (rule 5, before -> after): 14451.4550208 -> 33804.3766599
  (+19353, +134%; cpu 6554648 -> 14469919, mem 24937 -> 59915,
  witness 285 -> 666 B). The rise is the forward route's decided
  checks: ruling-18 entry-gate shape validation at every projection
  (entry gate alone measures 26918 with a trivial body; short-TxInfo
  goes from a legacy evaluator fault to a locked named check),
  FAM-2 per-element key-width validation with no short-circuit, and
  ADDENDUM-3 redeemer-shape strictness. Cross-language FC02 fees for
  context: karda 12681, cabol 16694, adabasic 21512, pascard 28543.
  Listed as a top rise; no programs outside the STOP set change fee.

## 2026-11-14 CardaLog FAM-1 G7 user-primitive gap — RESOLVED (lane 91)

- **RESOLVED 2026-11-14 (lane 91, item 3 G7):** user programs can wire
  a locally declared relation to a UPLC builtin with
  `:- primitive(name/arity, builtin).` (new skeleton directive,
  `D_primitive` through parse/check). The wiring needs complete
  predicate/argument/determinism declarations (E3006 otherwise), no
  source clauses in either order (E3015 — a relation has clauses or a
  primitive, never both), a known builtin (E3015) and a matching arity
  against the table in `Locked_primitive` (E3017). Library names cannot
  collide by construction (predicate declarations refuse imported
  names, CLG-06 deferred). Wired calls check as imports against the
  user signature (so a mistyped wired call is E3010) and lower through
  the same builtin path as library primitives (`lower_imported` /
  `fold_imported` consult the program's wiring table first). Cells in
  `test/cardalog/test_locked_user_primitive.ml` (15/15: a user
  `copy_bytes/2` wired to `bytes_identity` threads redeemer bytes
  through the cast into a `=` test, accept/reject at default and -O1
  through pinned pluc, shipped FC02 port as the twin with identical
  verdicts, E3006/E3010/E3015/E3017 refusals). No library change, so
  the fingerprint stands.

## 2026-11-14 CardaLog FAM-1 G6 equality-goal gap — RESOLVED (lane 91)

- **RESOLVED 2026-11-14 (lane 91, item 3 G6):** the locked surface gains
  `Left = Right` equality goals (new `=` token; `G_equal` through
  parse/check/lower/fold). One nominal type tests or binds (bytes,
  integers); Data-carried bytes test against a bytes side, unwrapping
  with unBData first and faulting fail-closed on non-bytes Data — the
  same fault the older route raises (straight builtin, no kind probe).
  Cross-nominal bytes are E3010 (FAM-2: a quoted string is not a key
  literal; nominal casts are program-level primitives, G7); two opaque
  Data sides are E3010 (no older-route twin, no rewrite consumer);
  two unbound sides are E3009; atoms defer to the lowerer (E3103).
  Cells in `test/cardalog/test_locked_equal.ml` (34/34: locked
  bytes/bind/mixed/int tests and UPLC embeds at default and -O1
  through pinned pluc, shipped FC02 port as the bytes/mixed twin,
  enrolled FC06 dispatch as the integer twin with identical verdicts,
  E3009/E3010/E3103 + parse refusals). No library change, so the
  fingerprint stands. The skip-analysis treats `G_equal` like
  `G_compare` (mentioning the tracked variable disqualifies).

## 2026-11-14 CardaLog FAM-1 G4 input-authority equality gap — RESOLVED (lane 91)

- **RESOLVED 2026-11-14 (lane 91, item 3 G4):** the locked schema gains
  `input_authority_spent/3` (library primitive `input_authority_spent`):
  (`list(tx_in_info)` in, `tx_out_id` in, `integer` in), `semidet`;
  walks the inputs list bare, projects each TxOutRef (field 0) then TxId
  bytes (field 0) and index (field 1), and succeeds iff exactly one input
  matches — the same exactly-once property the older route's
  `minting_authority_input_spent` core enforces (second occurrence
  rejects; mismatch is the mode's ordinary failure; malformed inputs
  fault in the unwrap builtins, as on the older route). The
  `authority_spent/2` clause mirrors the older spelling over the
  context. Cells in `test/cardalog/test_locked_authority.ml` (26/26:
  locked accept/reject/fault at default and -O1 through pinned pluc,
  UPLC embeds the authority bytes at both levels, enrolled FC04 port as
  the older-route twin with identical verdicts, E3009/E3010/E3017 +
  E3011 + E3103 refusals). Library fingerprint re-pinned
  (c108dc560ec7415565a6b33907fa7575, independently md5-verified).

## 2026-11-14 CardaLog FAM-1 G3 tx_out_id literal gap — RESOLVED (lane 91)

- **RESOLVED 2026-11-14 (lane 91, item 3 G3):** `tx_out_id` joins the hex
  scalars with an exactly-64-hex rule (E3011 otherwise), decoded to 32
  bytes by the generic payload. Cells in `test/cardalog/test_locked_txid.ml`
  (9/9 check-time: valid 64-hex accepted incl. a full module compile,
  56/63/65-hex, non-hex, odd-length and empty refused). No library change,
  so the fingerprint stands; the decoded bytes reach the chain with G4.

## 2026-11-14 CardaLog FAM-1 G2 head redeemer literal gap — RESOLVED (lane 91)

- **RESOLVED 2026-11-14 (lane 91, item 3 G2):** locked heads take a
  string literal in the `script_context` redeemer position (checker-only
  change in `locked_heads.ml`; lowering reuses the generic literal-pattern
  path). Every other opaque head position keeps the E3007 refusal.
  Cells in `test/cardalog/test_locked_head_redeemer.ml` (13/13: locked
  accept/reject at default and -O1 through pinned pluc, Constr redeemer
  hits the named bytes-tag check at both levels, shipped FC02 port as the
  older-route twin with identical verdicts, E3007 refusals elsewhere).
  No library change, so the fingerprint stands.

## 2026-11-14 CardaLog FAM-1 G1 locked redeemer-bytes gap — RESOLVED (lane 91)

- **RESOLVED 2026-11-14 (lane 91, item 3 G1):** the locked schema gains
  `redeemer_as_bytes/2` (library primitive `redeemer_as_bytes`):
  (`redeemer` in, `string` out), `semidet`; unwraps a raw-bytes redeemer
  with unBData. A Constr redeemer faults in the builtin — the same fault
  the older route's `redeemer_message_is` core raises (no kind probe), so
  verdicts agree at default and -O1. Cells in
  `test/cardalog/test_locked_redeemer.ml` (13/13: locked accept/reject/
  fault at default and -O1 through pinned pluc, shipped FC02 port as the
  older-route twin with identical verdicts, E3009/E3010 + E3103 refusals).

## 2026-11-14 CardaLog FAM-1 G5 locked sha256 gap — RESOLVED (lane 91)

- **RESOLVED 2026-11-14 (lane 91, item 3 G5, controller ruling option B):**
  the locked schema gains `sha256_eq/2` (library primitive `sha256`):
  both sides bound `string` (bytes), `semidet`; the preimage hashes with
  SHA-256 and the digest compares equal through the same core the typed
  route lowers. Gap inventory in the lane r2 report (item 2, row G5);
  cells in `test/cardalog/test_locked_sha256.ml` (11/11: locked
  accept/reject at default and `-O1` through pinned pluc, older-route
  GEN-6 twin with identical verdicts, E3009/E3010/E3017/E3103 refusals).
  Older routes support only sha256, so no blake/sha3 was added.
## 2026-11-14 Midnight docs-state verification — standalone map insert enrollment and scalar DATA lowering

- **Rust proof adapter (6 enrolled rows in `map_registry.rs`):**
  `src/midnight_audit/proof_adapter/src/map_registry.rs`
  `enrolled_map_boundaries()` enrolls six boundaries: `MAP-READ-JS` /
  `insert_and_read` (`c1-bytes32-uint64-v1`, `insert5-read4`, `Uint<64>`),
  `MAP-READ-JS` / `read_balance` (`c1-bytes32-uint64-v1`, `read4`,
  `Uint<64>`), `MAP-INSERT-ABI` / `update_balance`
  (`c1-bytes32-uint64-v1`, `insert5`, `[]`), `MAP-DATA-INSERT` /
  `update_registry` (`c1-bytes32-field-v1`, `insert5`, `[]`, 32-byte
  `Field` value), and `MAP-DATA-READ` / `insert_and_read_registry`
  (`c1-bytes32-field-v1`, `insert5-read4`, `Field`) plus `MAP-DATA-READ` /
  `read_registry` (`c1-bytes32-field-v1`, `read4`, `Field`), with request
  validation and verify-mode transcript replay in `map_request.rs` and
  `map_adapter.rs` (`lookup_enrollment` fails any other triple with
  `map-enrollment-missing`).
  `test/golden/midnight/map_insert_abi/zkir.update_balance.zkir.golden`,
  `test/golden/midnight/map_data_insert/zkir.update_registry.zkir.golden`,
  and `test/golden/midnight/map_data_insert/zkir.update_registry.bzkir.golden`
  are committed repository goldens whose SHA-256 digests are pinned in
  `UPDATE_BALANCE_ENROLLMENT` and `UPDATE_REGISTRY_ENROLLMENT` in
  `src/midnight_audit/proof_adapter/src/map_registry.rs`, leaving only the
  `prover-key` and `verifier-key` slots on deterministic
  pending-certificate placeholders
  (`cabol-midnight-map-adapter:v1:pending-controller-certificate-digest:<contract>:<circuit>:<slot>`
  with `<slot>` in `{prover-key, verifier-key}`, plus `bzkir`/`zkir-text`
  documented for the helper) that fail closed at runtime until
  controller-certificate digests are captured.
- **Scalar `Field` and `USAGE DATA` (direct-ZKIR lowering):** both native
  `ZK-FIELD-ELEMENT` (`COMPUTATIONAL-X`) and scalar `USAGE DATA` (`Field`:
  public input, `identity<Field>`, `GOBACK RETURNING` for `Field` exports,
  `=` / `<>`, conditional selection, working `MOVE`, disclosed scalar
  ledger writes with `fieldByteWidths: [32]`, disclosed map value inserts,
  `includes` needles on `Vector<Field>`, branch-selected disclosed `Field`
  ledger writes, and branch-return-reject on `Field`) lower on the
  direct-ZKIR path (`src/midnight/direct_zkir_emit.ml`), with
  `official-irsource-assign-type-mismatch` and
  `official-irsource-return-type-mismatch` guarding all wires at the IR
  emitter boundary; pure circuits stay `ir_source_ready=false` via
  `official-irsource-pure-circuit-platform-unprovable`. Rejection layers: a
  CABOL source author hitting arithmetic/ordering on `USAGE DATA` fails at
  the lowering/plan stage with `unsupported-binary-numeric-operand-type`;
  cross-type assignments and `IDENTITY` operations between `USAGE DATA`
  (`Field`) and numeric `PIC 9(...)` items (`Uint<64>`) fail at the
  frontend with `MIDNIGHT-TYPE-001` / `MIDNIGHT-TYPE-002`, while
  cross-type `GOBACK RETURNING` (returning a `USAGE DATA` item from a
  `Uint<64>` entry or vice versa) fails at the frontend with
  `MIDNIGHT-GOBACK-001` (`Midnight_ir.return_type_for_body` via
  `goback_return_type_diagnostic` validates `GOBACK RETURNING` against the
  entry's inferred return type and emits `MIDNIGHT-GOBACK-001`); the
  emitter codes `official-irsource-data-boundary-semantics-not-lowered`
  and `official-irsource-{assign,return}-type-mismatch` defend direct IR-level
  inputs. Plutus `Constr` tag/field extraction (`Expr_data_constr_call` /
  `WHEN CONSTR` / `data_constr_*`) stays fail-closed with
  `official-irsource-data-constr-semantics-not-lowered`; Uint arithmetic
  outside the pinned exact-or-abort range policy stays refused. Standalone
  disclosed `Field` map (`Map<Bytes<32>, Field>`, capability
  `c1-map-bytes32-field-v1`, `MAP-DATA-INSERT`, audited via
  `Direct_executor_template.validate_field_map_audit` and
  `Midnight_map_policy`) now has full C1 query-shape parity (`insert-unit`,
  `present-read` returning `Field`, `insert-present-read` returning `Field`,
  including multi-entry) supported end-to-end across all five languages
  (`CABOL`, `AdaBasic`, `PasCard`, `Karda`, `CardaLog`) for source checking,
  `prepare_map` / bundle compilation, ZKIR v2 (`--ir-major 2`) and ZKIR v3
  (`--ir-major 3`) `.zkir` / `.bzkir` artifact emission, Rust audit
  proof-adapter enrollment for standalone `insert-unit` (`c1-bytes32-field-v1`;
  `Field` reads prove via Direct ZKIR transcript + JS/product runtime), product
  CLI runtime argument encoding
  (`Midnight_product_values.encode_arguments`), and the JS runtime
  (`runtime/midnight/values.mjs` public-argument codec,
  `map-capability.mjs` derivation, `abi.mjs` loading, `call` checkedCall,
  `read` map readback, `describe`). Witness-guarded private ownership
  (`c3-map-guarded-bytes32-field-v1`: `GET-LOCAL-WITNESS` + `bboard:pk:`
  `persistent_hash` + key equality guard) covers `Map<Bytes<32>, Field>`
  (`guarded-insert-unit`, `guarded-present-read`,
  `guarded-insert-present-read`, plus unguarded cell-0 helpers) across all
  five frontends, the JS runtime (`abi.mjs`, `map-capability.mjs`), and ZKIR
  v2 and v3. The scalar value codec stays closed on
  `raw-data` (only public `Field` arguments for the enrolled field map decode
  via the sanitized scalar; `valueFieldByteWidths: [32]` pinned by
  `test_midnight_field_map_three_entry_end_to_end` with `ir_source_ready` and
  `[]` blockers on v2 minor 0/1 and v3). Arithmetic credit/debit RMW
  (`c2`/`c3` `Uint<64>`) and multi-key/cross-cell value transfers
  (`c4`/`c5`/`c7`/`c8` `Uint<64>`) remain `Uint<64>`-specific (`Field` has no
  ordered non-negative balance subtraction); arbitrary `member()` / nested
  maps stay out of scope. Both `c1-map-bytes32-field-v1` and
  `c1-map-bytes32-uint64-v1` admit `insert-unit`/`present-read`/`insert-present-read`,
  including multi-entry contracts combining all three shapes on one cell,
  supported standalone and
  multi-entry across all five frontends for ZKIR v2 and ZKIR v3; the product
  CLI hardens the `Map<Bytes<32>, Field>` storage-row invariant
  (`Midnight_product_values.encode_arguments`) and the JS runtime checks the
  enrolled capability on load (`abi.mjs`), with `Frontend_cli` bundle
  compilation covering both capabilities end to end. `Mzkr_readiness_inventory`
  is synced with October MRE map capabilities, scalar `USAGE DATA` (`Field`), and
  opt-in ZKIR v3 / `ledger-v9`.
- **Paths that do not exist at HEAD:** `src/midnight/main.ml`
  (`cabol_midnight` / `src/midnight/main.exe`), `src/midnight/loop_unroll.ml`,
  and `tools/midnight-zkir-v3-probe/`. The CLI surface is `cabol`
  (`src/cli_args.ml`, `src/cabol.ml`) plus
  `src/midnight_product_cli.ml` / `src/midnight_frontend/frontend_cli.ml`;
  loop coverage is `examples/midnight/r7_ledger_loop.cabol` with
  `test/test_midnight_ledger_loop.ml`; the v9 fixture is
  `test/midnight_product/fixtures/profile-v9-zkir-v3.json`
  (`@midnightntwrk/ledger-v9` `9.1.0.1`, zkir `3.0.0`/`3.1.0`).

## 2026-11-14 lane 97 paid-sum Set-dedup — wrong-verdict defect FIXED in four lowerings; CardaLog value-dedup relayed to lane 94

- **DEFECT (pre-existing on main, wrong verdict, found via l96-adabasic
  review-r1 N1):** the paid-sum folds summed DISTINCT outputs: two
  beneficiary outputs paying the same amount counted once, so equal-amount
  rows wrongly rejected although the paid sum met the minimum (AdaBasic
  FC05 claim `[20,20]`, `[25,25]`, `[10,10,10,10]`, `[13,13,14]`,
  `[20,20,1]`, `[25,other 7,25]` vs minimum 40 — "Encountered error
  term"; distinct-amount rows accepted). Root cause: a seen-list +
  `PEqualsData` dedup over serialized TxOut Data (or asset outputs)
  threaded through the fold, documented as "Set semantics".
- **FIXED in lane 97 (branch `family/paid-sum-equal-20261114`):** every
  matching output counts (one row per list element), including
  byte-identical outputs — the ledger's outputs form a list, not a set,
  and the family SPECs state the threshold over the paid total while
  silent on byte-identity (user decision 2026-11-14: "every output
  counts"; byte-identical outputs are distinct rows, identity includes
  the output index; `[20,20]` sums to 40). Fixed in `src/backend/residual_sc_fragment.ml`
  (shared `bounded_value_paid_to_at_least` core: AdaBasic claim/port,
  Karda claim/port/FC01-live/FamilyPolicy, PasCard family claim, CardaLog
  family claim/dispatch/shared sum), `src/backend/residual_sc_pred.ml`
  (W6-003 walk), `src/pascard/value_predicates.ml` (`output_sum_leg` for
  V2 `AssetPaidToAtLeast`), and the `src/kernel/sc_predicates.ml`
  `value_paid_to` reference oracle. Equal-amount matrices now accept on
  every route (bare/contract, O3/O1); no fee rise on programs whose BASE
  verdict was already correct (defect-path artifacts shrink; e.g. v2 FC05
  Claim CPU 16,453,637 -> 15,835,599). Evidence: lane report
  `T/muse/l97-paidsum/report.md` and probes under `T/l97-paidsum/r1/`.
- **OPEN (lane 94 owns, do not fix here):**
  `src/cardalog/locked_fold.ml` `cons_value` dedups by integer VALUE
  (broader than the byte-identity dedup above): a locked-module sum over
  `tx_output` rejects `[20,20]` even with different serializations.
  Probe `T/l97-paidsum/r1/matrix_lockedmod.py` + `locked_mod.clog`
  demonstrates it; relayed to lane 94 (branch
  `family/cardalog-count-20261114`, ruling: sum over distinct bindings,
  direct tx_output rows by row identity).
- **FIXED in lane 97 r2 (same branch):** the CardaLog reference model
  (`src/cardalog/cardano_relations.ml` `materialize_typed`) admitted one
  row per DISTINCT output tuple and the shipped `cardalog plan` JSON /
  `explain` text claimed parity with the on-chain walk on that basis —
  false after the r1 fix (model rejected, chain accepted `[3,3]` vs 5).
  The `tx_output` tables (shared with the `tx_output_lovelace` view of
  the same ledger outputs) now admit one row per fixture occurrence —
  rows distinct by output index — so the model sums every output exactly
  like the residual walk; status stays `Supported` with a truthful
  reason. Other fixture tables keep Set materialization (declared
  multiplicity stays Set everywhere).
- **DISCLOSED (kept, not a defect on ledger contexts):** PasCard V2
  `SpendsAssetAtLeast` (`input_sum_leg` in
  `src/pascard/value_predicates.ml`) still dedups byte-identical
  `TxInInfo` via a serialized seen-list. Two inputs sharing one
  `TxOutRef` are not a valid ledger transaction, so the dedup is dead on
  reachable contexts (verdicts identical); removing it would re-emit
  every `SpendsAssetAtLeast` program's UPLC bytes (fingerprints, fees),
  so it stays as dead code rather than churn. Outside the "every output"
  decision's wording (inputs, not outputs).

## 2026-11-14 CABOL datum role sharp edges (lane 95 r2 N3)

- **OPEN (pre-existing, not introduced by lane 95).**
  `Linkage_role.payload_name` resolves the datum role of an untagged
  script-info group positionally (one named child is the payload; two
  named children are leading Constr field then payload). Two sharp
  edges, confirmed by reviewer probes on BASE and HEAD alike:
  (a) a REDEFINES alias counted as a child — FIXED in lane 95 r2
  (aliases occupy no position and are now skipped, so a datum group
  followed by its own REDEFINES alias resolves to the base group;
  pinned by `test_v3_preamble_spending_redefines_datum` — reads
  through the base group then take the real datum (well-formed Just
  accepts), while reads through the alias keep generic REDEFINES
  storage semantics (alias picture over base storage), so a base
  group and an alias whose pictures disagree (e.g. 1-field Constr
  group vs bare int) read different Data shapes: no tracked corpus
  source declares either shape, and the reviewer probes cover both);
  (b) a datum group declared before a named SPENDING-REF
  (`rd-datum-first`): positionally the declaration reads as
  leading-field-then-payload, so the TxOutRef bytes are bound as the
  datum (always-fault on Just; on HEAD the reader path rejects
  Nothing named). Names are arbitrary — no checkable rule
  distinguishes intent here — so the compiler follows the contract
  and this shape stays a user error, not a silent rebind. Refusing
  it at compile time would need name-based heuristics (larger than
  the helper, fragile, and a new rejection of BASE-compiling
  programs); no tracked corpus source declares either shape
  (surveyed all 696), so nothing in the corpus depends on them.
  `T/l95-datumnone/review-r1/probes/rd-redef-root-base.cabol`,
  `rd-datum-first.cabol`.

## 2026-11-14 CABOL datum-less spends — slice limitation closed (lane 95)

- **RESOLVED (lane 95, commit `3678856c9`; user decision 2026-11-13
  "ignorers accept, readers reject").** `generate_v3_preamble`'s
  Spending arm ran `validate_constr` over the V3 `Maybe Datum`
  against `Just` for every SPENDING program whose LINKAGE
  script-info group is untagged — added in `bd5981404` as a slice
  limitation ("keeps Nothing unsupported in this slice"), pinned by
  `test/test_v3_preamble.ml` "Nothing datum" `assert_reject` — so a
  datum-ignoring program (CABOL range fixture,
  `test/contracts/blaster_range_accepts_theorem_test.cabol`; CABOL
  FC00 port with `SPEND-DATUM FILLER`) rejected a ledger-valid
  datum-less spend (`SpendingScript TxOutRef (Maybe Datum)`,
  `Constr 1 []`, CIP-69) that PasCard, AdaBasic, Karda, and CardaLog
  all accept. Now: an untagged SPENDING program that never reads its
  datum (no datum LINKAGE reference in the lowered body on any path,
  no datum-root presence probe; a FILLER-only datum group is not a
  read) accepts both Just and Nothing, while a program that reads a
  datum field still rejects Nothing fail-closed with the named check
  (`S-02A: Spending datum is not Just` kept). Malformed Maybe shapes
  still reject with the named `S-02A` checks at every level; the
  tagged M4 walker path is unchanged. Pinned by the converted
  "Nothing datum" `assert_accept` plus a reader twin that keeps
  `assert_reject`, both at default and `-O1`.
- Matches `lode/GAPS.md` ox-alpha R-1/R-2 (2026-08-23: readers reject,
  ignorers accept) and the lane 93 survey
  (`T/muse/btriage-r2/report.md` "DATUM-NONE SURVEY").
## 2026-10-15 Midnight loop-wire assertions — resolved 2026-10-16

The two reported failures in `Midnight backend:15:loop temp wiring (MZK-O R7)`
were stale test predictions; generated execution behavior was correct:

- `16:exec-IR stale dup fires` looked for `#` in the replacing return wire.
  Exec-IR's collision-safe duplicate spelling is `_dup_N`, so the actual fresh
  wire was `wire-0028_dup_1`. The test now checks that it is separately and
  uniquely declared, differs from its base wire, and is consumed by the return.
  It also runs the generated Exec-IR through the embedded Lane E interpreter.
  `SEARCH-TEXT` A returns `ZBZBZBZBZBZB`, B returns `AZAZAZAZAZAZ`, and absent C
  returns the unchanged `ABABABABABAB`. This confirms read-after-write behavior.
- `17:exec-IR stable sharing unsplit` counted `#` characters in serialized JSON.
  That count missed the `_dup_N` spelling. It now compares duplicate wire-table
  entries against each fixture's golden and requires unique IDs in every
  circuit; `ledger_read_abi` retains its one expected fresh ledger-read wire.
- The exact exec-IR goldens for `r7_inspect_replacing` and `ledger_read_abi` now
  record `_dup_N` names and their updated references.

The bounded build passed:

```sh
timeout --kill-after=10s 240 /bin/bash -p scripts/test/midnight_ocaml_env.sh \
  dune build -j 1 test/test_midnight.exe
```

The exact sequential selection passed in 23.16 seconds; it ran 3 selected tests
and skipped 772 unrelated rows:

```sh
timeout --kill-after=10s 180 /bin/bash -p scripts/test/midnight_ocaml_env.sh \
  _build/default/test/test_midnight.exe \
  -only-test 'Midnight backend:15:loop temp wiring (MZK-O R7):16:exec-IR stale dup fires' \
  -only-test 'Midnight backend:15:loop temp wiring (MZK-O R7):17:exec-IR stable sharing unsplit' \
  -only-test 'Midnight backend:250:exec-IR goldens match' -runner sequential
```

No Exec-IR emitter change was needed. The earlier
broad run was stopped with exit 143 and still does not establish a full-suite
pass; the composition handoff records its affected checks and actual native
proof results separately.

## 2026-10-03 Midnight MAP-OF type pincer — original report retained; two M2b emission bugs resolved; DATA identity remains open

- **RESOLVED in M2b (2026-10-06):** repeated unrolled map inserts now use
  distinct per-generation output wires; DATA map-value field widening is
  implemented and pinned. See the captured [M2b finisher report](critical-review/midnight-membership-reverse-eng-2026-10-04/captured/lanes/M2b/finisher/REPORT.md)
  and [review](critical-review/midnight-membership-reverse-eng-2026-10-04/captured/lanes/M2b/REVIEW.md)
  for exact scope and tests.
- **UPDATE:** `map_data_insert` (`MAP-OF ... TO DATA` disclosed insert of a
  `USAGE DATA` public input) and general scalar `USAGE DATA` (`Field`)
  lowering (public input, `identity<Field>`, `GOBACK RETURNING` for `Field`
  exports, `=` / `<>` equality, conditional selection, working assignment,
  and disclosed scalar `Field` ledger writes) now lower on the direct-ZKIR
  path (`officialIrSourceJsonCandidateReady = true`), while Plutus `Constr`
  extraction (`Expr_data_constr_call` / `WHEN CONSTR` / `data_constr_*`),
  arithmetic/ordering on `USAGE DATA`, and cross-type non-`Field`
  returns/assigns remain fail-closed. Keep this separate from the fixed
  field-width encoding. No general DATA map proof qualification is claimed.
- The original type-pincer and OCCURS findings below are historical context;
  their resolved dispositions remain as recorded.

- **RESOLVED 2026-10-03 (FIX1, dossier
  `lode/critical-review/midnight-mapof-type-pincer-fix-2026-10-03/`,
  controller-verified ACCEPT):** `classify_data_desc` gained a `map_of`
  arm — MAP-OF destinations classify by declared VALUE type
  (MapInteger→Numeric, MapData→RawData, MapBytestring→Alphanumeric),
  explicit USAGE arms still win. ox_d03 10/10, test_validation 21/21;
  the shipped golden now promotes `officialTextCandidateReady` +
  `officialIrSourceJsonCandidateReady` (only the environmental
  no-toolchain gate failure remains). Original finding below for the
  record:
  `src/validation/type_checker.ml` classified every MAP-OF destination as
  Alphanumeric, so any numeric-valued map write (variable or literal, any
  key type) dies with `TYPE004`/`TYPE001` before artifacts exist; the
  Midnight backend simultaneously REQUIRES Uint values
  (`MIDNIGHT-TYPE-002`). Empty intersection via CLI. Pre-existing and
  loop-independent: the shipped golden
  `test/golden/midnight/map_insert_abi/map_insert_abi.cabol` exits 1 with
  `TYPE004` at 20:4 via CLI (controller-verified 2026-10-03); the unit
  tests pass only because they invoke lowering directly, bypassing the
  checker. Found by Lane DEMO (dossier
  `lode/critical-review/midnight-ledger-loop-demo-2026-10-03/`, all claims
  controller-reproduced). Blocks the ledger-effect loop demo
  (`CURRENT-LIMITATIONS.md` §9(a) stays open) and any integer-valued map
  contract via CLI.
- Companion findings in the same dossier, current status:
  - **RESOLVED M2b:** repeated unrolled `wire.map-insert`s use separate
    output wires (`official-duplicate-output-wire` removed).
  - **RESOLVED M2b:** DATA map-value field widening is handled. DATA identity
    and transcript semantics remain open as stated above.
  - **RESOLVED 2026-10-03 (FIX2 Track A, dossier
    `lode/critical-review/midnight-occurs-honesty-fix-2026-10-03/`):**
    OCCURS working tables are no longer silently dropped in compact
    emission — `MIDNIGHT-WORKING-OCCURS-UNSUPPORTED` names the item
    and location instead of emitting a miscompile.
  - **RESOLVED 2026-10-03 (FIX2 Track B, same dossier):**
    OCTET-VECTOR + OCCURS now parses and fails by design with located
    `PARSE-038` (location at the OCCURS clause — itself exact after
    FIX3, `lode/critical-review/midnight-parse-loc-double-map-2026-10-03/`,
    which repaired the M8 double-mapping that had mislocated ALL
    grammar-action diagnostics on the CLI path since `76ceb999c`).
- The unblock proposal below is historical. The duplicate-wire and DATA
  field-width issues it described were resolved by M2b; remaining DATA
  identity/transcript work follows the [MRE work order](critical-review/midnight-membership-reverse-eng-2026-10-04/WO-MAP-EMISSION-E1-E6.md).

## 2026-10-02 property harness — midnight-proof-runner-replay-schema fails at iteration 72 despite full mock delegation — RESOLVED (2026-10-03, Lane B amendment; dossier `lode/critical-review/property-replay-schema-iter72-2026-10-02/`)

- **MEDIUM (test tooling / gate-contract drift, pre-existing,
  flip-campaign-independent):** `test_generated_properties.exe`
  property `midnight-proof-runner-replay-schema`, iteration 72,
  scenario `verified-ledger-vector-success`:
  `compileResult.hasErrors expected false but got true`. The dumped
  diagnostics are the environmental gate pair
  (`MIDNIGHT-BACKEND-OFFICIAL-DIRECT-AVAILABILITY` + `...-FAILED`)
  despite full mock delegation configs (fake serializer/proof-tool/
  runner) that the scenario expects to satisfy the gate
  (`scenario_official_success = true`). Found by flip+verify LANE 6
  (dossier
  `lode/critical-review/property-renderers-rootcause-2026-10-02/` §5)
  after the renderers + comparison fixes unmasked it; masked since
  ≤2026-10-01. Proven independent of every flip-campaign lane
  (lexer-revert, lane-stash, and flip-pin controls all reproduce it
  identically) — the campaign's own fixes are exonerated.
- **Ranked suspects (from the lane dossier, for the follow-up WO):**
  1. **Mock-delegation drift (prime):** the fake configs no longer
     satisfy a gate link — suspect a recently-added/tightened link
     (digest binding? lifecycle check?). Supporting: the dump shows
     ONLY the two gate diagnostics, no validation errors, so the
     generated program itself is clean.
  2. **Scenario-program drift:** the generated
     `verified-ledger-vector-success` program trips a new validation
     refusal — disfavored (no validation diagnostics), re-check after
     the mocks are refreshed.
  3. **Environmental dependency:** an uncovered PATH/network input —
     disfavored (sibling mock scenarios 0–71 pass in the same
     environment).
- **Unblock condition:** a follow-up WO investigating the gate's mock
  contract (which link the fakes fail to satisfy), fixing mock or
  gate-side accordingly, then a full-harness-green run (further
  masked failures may sit behind this one).
- **Lane B verdict 2026-10-02 (dossier
  `lode/critical-review/property-replay-schema-iter72-2026-10-02/`,
  honest STOP — fix belongs src-side, not attempted):** mock drift
  EXONERATED (identical mocks pass the scalar sibling; failure is
  pre-runner). Convicted instead: **Lane S emitter regression**
  (`2a4e131b5`): transcript binding skips ledger-wire init, so a
  vector-typed ledger wire's widths fall back to the scalar-only
  type-string path → `type-unsupported` → cascade
  (`vector-return-length-missing`, `wire-memory-unbound`) →
  candidate never Ready → gate FAILED. Proven by pre/post control
  (green at `2a4e131b5^`, red at HEAD) + blame. Re-ranked suspects:
  (1) Lane S regression [convicted], (2) mock drift [dead],
  (3) environmental [disfavored]. L6's "program is clean" over-read
  a diagnostics-only dump — structural blockers live at artifact
  level (see dossier §2 reconciliation). A model-side dodge would
  mask the regression (rejected as weakening). Next: controller
  sign-off + src-side emitter fix (vector-aware widths under
  transcript binding), then full-range replay-schema green.
- **Fix attempt 2026-10-02 (dossier §9, scope STOP — still OPEN):**
  signed-off shape (a) (vector-aware `wire_widths` memo-miss
  fallback) implemented exactly; seed-76 still red identically.
  Correction: `type-unsupported` surfaces from the Lane S prologue's
  type-string-only `transcript_query_widths`
  (`src/midnight/direct_zkir_emit.ml:12486`, via `widths_or_blocker`
  :12528), not from reference lowering (first-error-wins + defer
  masks the fallback there) — the prologue never calls `wire_widths`,
  so shape (a) cannot unblock it. Same exposure at the `Q_witness`
  prologue site (:12557) and the `Q_write` epilogue site (:12589).
  The required edit lives inside `emit_transcript_skeleton_prologue`
  + epilogue, explicitly out of the signed-off scope → STOP with a
  concrete emission-shape-preserving amendment proposal (dossier §9).
  Shape (a) kept (harmless: controls byte-identical, suite green);
  OUnit regression test + long profile + RESOLVED all deferred
  pending the amendment.
- **Amendment 2026-10-03 (dossier §10, controller-approved —
  RESOLVED):** new `transcript_query_widths_for_wire` (scalar
  first, vector-record fallback via `wire_vector_field_byte_widths`,
  scalar reason kept) at all three Lane S call sites (prologue
  `Q_read`/`Q_witness`, epilogue `Q_write`). Seed-76 green;
  seeds 4/74 byte-identical; `--count 118` long profile green with
  zero behind-72 findings (+ index-99 probe green — all 119
  indices); full midnight OUnit suite 759 OK; full property harness
  green incl. replay-file roundtrips (120/18/122 exact replays).
  OUnit regression pin added (`read_only_ledger_vector_*` in the
  external-proof-tool lifecycle test: irReady + zero blockers).

## 2026-10-02 Midnight backend marks platform-unprovable pure circuits provable — RESOLVED (2026-10-02, Lane A; commit: <controller fills on merge>)

- **HIGH (artifact soundness, Midnight backend):** for a circuit with
  no ledger interactions (stateless/pure), the backend emits exec-ready
  `provableCircuits={...}`, IrSource Ready status, and keygen-able text
  IR — artifacts that claim provability the platform denies. Proven on
  preprod 2026-10-02 (flip+verify campaign LANE 3, dossier
  `lode/critical-review/midnight-onchain-r7-native-2026-10-02/`,
  controller-verified incl. independent indexer re-query): the
  512-unrolled `r7_dyn_until` package deployed `SucceedEntirely`
  (block 2800696, VKs 3-way match) but the first call can never prove —
  proof-server 8.0.3 `/check` 400 `Public transcript input mismatch
  expected=None computed=Some(..)`, deterministic. Mechanism: zkir
  public-input consumption (`declare_pub_input` + `pi_skip`)
  cross-checks against preimage `public_transcript_inputs`
  (`zkir/src/ir_vm.rs:425-449`), and transcript entries arise only from
  ledger transcript ops (`ledger/src/construct.rs:527-541`) — a
  stateless circuit's transcript is always empty. compactc 0.31.1
  refuses this class at compile time (`"pure": true, "proof": false`,
  no zkir/keys emitted); keygen success ≠ provability.
  The fail-closed per-compile gate (`official_direct_success`) does not
  cover the gap: its key link passes (keygen is pure crypto) and
  unprovability only manifests at `/check`.
- **Fix (implemented, Lane A 2026-10-02, dossier
  `lode/critical-review/midnight-pure-circuit-fail-closed-2026-10-02/`):**
  predicate `not uses_ledger_wires` (transcript-grounded, upstream-cited);
  pure circuits get `ir_source_ready=false` + blocker
  `official-irsource-pure-circuit-platform-unprovable`, package
  `pure:true/proof:false` partition (compactc parity), candidate files
  withheld, runner never invoked (`blocked-before-artifact-generation`
  cascade). Ledger-op circuits unaffected (M4a controls pinned); managed
  route agrees with compactc reference (M4b). Midnight OUnit +
  property harness green (see dossier EVIDENCE.md).
- Also recorded as `lode/CURRENT-LIMITATIONS.md` §9 (platform truth kept;
  backend note updated).

## 2026-10-01 property harness — generated-model-positive-renderers midnight LENGTH OF expectation fails at default seed — RESOLVED (2026-10-02, flip+verify LANE 6)

- **MEDIUM (test tooling, correctness-suspect):**
  `test_generated_properties.exe` fails at
  `generated-model-positive-renderers` (seed 51888, iteration 0,
  phase=source-only): scenario "midnight fixed-byte LENGTH OF renderer
  length official immediate" expects rendered source to contain
  `"op": "load_imm", "imm": "0000000000000020"`. Reproduced
  **identically at HEAD** (controller control run with the FU2 changes
  stash-isolated, 2026-10-01), so it is pre-existing and unrelated to
  R7-FOLLOWUP-2. The midnight OUnit gate is green (731/731 including
  official-emitter golden pins), which points toward harness-side
  expectation staleness (renderer text drift in an earlier lane — the
  Lane X official-emitter work is a candidate source) rather than a
  renderer regression — but root cause is NOT assigned; either is
  possible until investigated. Same shape as the R11 harness entry
  below (stale prediction vs producer).
- **Unblock condition:** a harness-round investigation assigning root
  cause (stale expectation vs renderer drift), then re-pin or fix
  accordingly, with a regression pin at default seed/count.
- **RESOLVED by flip+verify LANE 6 (2026-10-02).** Root cause (mus's
  diagnosis, dossier
  `lode/critical-review/property-renderers-rootcause-2026-10-02/`):
  harness-side stale prediction — Lane S `2a4e131b5` (2026-10-01)
  flipped `decimal_to_fixed_width_bytes` from big- to little-endian
  (correctly per pinned `Fr::from_le_bytes`, `zkir/src/ir.rs`
  `field_deser`) without updating the July (`05ba5618b`) BE
  predictions (`0000000000000020`/`...0003`). Producer correct
  (renderer contract comment, upstream decoder, and endian-neutral
  OUnit single-byte pins all agree on LE); no producer/golden/pin
  moves. Fix: predictions corrected to LE (`2000000000000000`/
  `0300000000000000`) with a contract comment; the fixed (seed-
  independent) assertion bundle is the regression pin (negative
  control: BE prediction fails at default seed). Verified:
  `generated-model-positive-renderers` ok at default and `--seed
  51888`. Same lane also pinned the managed route on the two direct-
  comparison compile calls (flip fallout, LANE-1 shape; proven by a
  managed-default control run). Follow-up (STOP-and-report, not
  LANE 6): unmasking revealed `midnight-proof-runner-replay-schema`
  failing at iteration 72 (`verified-ledger-vector-success`,
  environmental gate error despite mock delegation) — pre-existing,
  independent, ranked suspects in the dossier §5; full-harness-green
  is blocked on it.

## 2026-10-01 lexer `*` before column 20 silently eaten as comment — RESOLVED (2026-10-02, lexer-star-comment-fix lane)

- **RESOLVED 2026-10-02** (user-directed fix, LANE 4 of the flip+verify
  campaign; dossier `lode/critical-review/lexer-star-comment-fix-2026-10-02/`,
  controller-verified): the column test is gone. New rule — a `*`
  starts a comment ONLY as the first non-whitespace character of its
  line (full-line comment, any column); a `*` after any token is ALWAYS
  `MULTIPLY`, at any column (`src/parser/lexer.mll`, `line_has_token`
  emission record; the L5 error hint in `src/parser/syntax_helper.ml`
  corrected to match). A would-be trailing `*` comment now FAILS the
  parse loudly instead of being silently eaten. Controller
  independently verified: indent matrix 0..19 keeps `(A * B)` at every
  column (incl. the GAPS witness), full-line comments at cols
  0/6/19/24 still parse, trailing-star line fails parse; regression
  binaries 11/11 + 3/3; property harness unchanged (pre-existing
  renderers failure only). The stale-format corpus concern below was
  adjudicated by the user direction; no corpus golden depended on the
  quirk (zero `test/golden/**` diffs across all suites).
- Original entry (kept for provenance):
  `src/parser/lexer.mll:121-131` treats any `*` *beginning* before
  column 20 as a comment start — a deliberate CABOL leniency beyond
  COBOL's column-7 indicator area (see the DEF-C-10 comment there).
  Effect: `COMPUTE C = A * B` written at early columns silently
  becomes `COMPUTE C = A` (the `* B` is eaten as a comment), with no
  diagnostic. Found by mus during R7-FOLLOWUP-2 test authoring
  (dossier
  `lode/critical-review/midnight-r7-followup2-compact-typing-2026-10-01/`
  §8.4): an embedded-source test had to indent COMPUTE past column 20
  to survive; the same file at column 4 pretty-prints `COMPUTE C = A`.
  Both the Plutus/UPLC line and the Midnight line consume this lexer —
  exposure is symmetric. Not touched by FU2 (out of WO scope).
- **Why not fixed on sight:** the leniency is documented and may be
  load-bearing for existing corpus sources written in fixed-format
  style; narrowing it (e.g. comment only at column ≤ 7, or only when
  `*` is the first non-whitespace character of the line) is a breaking
  surface change needing a corpus audit + user sign-off per the
  breaking-change rule.
- **Unblock condition:** controller-run corpus audit of inline `*`
  usage before column 20, a decision on the intended format rule
  (fixed vs free), then either the lexer narrowing or a loud
  diagnostic for `*` in the ambiguous zone.

## 2026-09-29 property harness — replay-schema digestBinding.missingDigestFields at higher iteration counts — RESOLVED (2026-09-29, R11)

- **RESOLVED by R11 commit `892b9b899`.** Root cause (mus's
  diagnosis, controller-reviewed): harness-side stale prediction — the
  `Static_readiness` scenario (index 0) supplies no replay input and
  never writes `contract.proof-artifacts.json`, so the producer
  contractually reports **4** missing digest fields including
  `proofArtifactIndexDigest` (schema freeze MZK-J-01, `f0fa219c1`);
  the harness prediction kept the pre-MZK-J-01 3-field list
  (`d4e32c1ed`). Producer correct; no producer/golden/pin moves; the
  universal exact-match assertion kept at full strength. Hidden
  because no standard (seed, count) window covers scenario index 0.
  Fix: prediction corrected to the contractual 4-field list in
  producer order; regression pin executes `Static_readiness`
  explicitly as a preamble, independent of seed/count (negative
  control: the stale prediction fails in the pin at default seed
  count 1). Evidence: replay-schema count 24 at seeds 51984 and 51888
  EXIT=0 (25 ok); `--property all` count 19 (50 ok) and count 24
  (60 ok, zero residual); controller spot-check reproduced green.
  Report: `implementer/midnight-r11/REPORT.md`.
- **Follow-up recorded (not R11):** a rotating-seed or sharded
  property CI leg — most of the 119-scenario rotation stays uncovered
  by every standard (seed, count) window (this defect is the
  demonstrated instance). Tracked in `lode/ROADMAP.md`.

<details><summary>Original OPEN entry (2026-09-29)</summary>

- **MEDIUM (test tooling, correctness-suspect):** the
  `midnight-proof-runner-replay-schema` generated property fails at
  iteration 19 when run at `--count 24`
  (`digestBinding.missingDigestFields`). Reproduced identically on
  pristine HEAD during the MZK-P R10 Item 1 review (mus's stashed-tree
  control), so it is pre-existing and unrelated to R10; the midnight
  OUnit gate and `--property all --count 19` (48 ok) are green and do
  not include this iteration. Either the replay-input generator emits a
  schema-invalid digestBinding shape at that draw while the leg expects
  validity, or the schema validator wrongly rejects a legal shape —
  root cause not yet assigned. Surfaced by mus's R10 Item 1 evidence
  NOTE; recorded by the controller for an R11 property-harness round
  (owner: mus, ACL re-grant for test/property/ at dispatch).

</details>

## 2026-09-13 defect-remediation campaign — L55 vesting cross-implementation disagreements — OPEN

- **L55 residual**: the equivalence suite's two vesting property cases
  (`vesting_equivalence`, `vesting_accept_when_signed_after_deadline`)
  surface REAL CABOL-vs-Aiken verdict disagreements on property-generated
  inputs (e.g. `{beneficiary=382f3ac3, deadline=7567, range_start=8770,
  signers=[382f3ac3,b6643fbf,f94a87e9]}` — both implementations REJECT but
  with different error causes). Hidden for the suite's whole life by the
  dual-Error-counts-as-agreement collapse that L55 fixed (b321ff7cd).
  These are pre-existing semantic divergences in the vesting corner
  (deadline/range-start interplay), NOT campaign regressions. The
  equivalence suite is CI-advisory (`continue-on-error` with documented
  external-tooling caveat); resolution belongs to vesting-semantics work
  against the Aiken reference. Failure inputs are printed by the suite on
  each run for reproduction.

## 2026-09-13 defect-remediation campaign — L26 documented behavior note — OPEN

- **L26** Kernel non-Spending purpose views report `is_stub=true`. This is
  documented behavior (the stub flag marks that non-Spending purpose
  views are not yet fully lowered), but it was absent from GAPS. Tracked
  here so the purpose-completeness roadmap work (non-Spending lowering)
  resolves it; not a silent drop.

## 2026-09-13 NEW CRITICAL — CABOL vesting golden wrongly rejects deadline < range_start — RESOLVED (2026-09-14)

- **RESOLVED (2026-09-14)**: root cause was NOT the vesting lowering —
  the equivalence HARNESS encoded the interval Bound closure as a
  bytestring (`B #01`) instead of canonical constructor Data
  (`Constr 1 []`). The closure-honoring TIME-RANGE lowering (2026-08-21)
  correctly forces the closure via UnConstrData, so accept-corner
  scenarios died in the walk while reject corners masked it at verdict
  level. Fixed by canonicalizing the closure encoding in the harness
  (test/equivalence/test_equivalence.ml b88d96f0c) and the two dev
  scripts with legacy shapes; equivalence suite 15/15 green, full
  @runtest green.

- **Discovered** by the equivalence suite's verdict-level L55 comparison
  (previously masked by dual-Error agreement): for property-generated
  inputs where `deadline < range_start` (e.g. `{beneficiary=a2121399,
  Reproduced inputs (exact): `{beneficiary=a2121399, deadline=2893,
  range_start=8521, signers=[a2121399]}` and `{beneficiary=382f3ac3,
  deadline=7567, range_start=8770, signers=[382f3ac3,b6643fbf,f94a87e9]}`.

  CABOL vesting artifact REJECTS a claim that the oracle model and the
  Aiken reference both ACCEPT. Reproduces at the pristine campaign base
  e57b844b4 (verified) — pre-campaign, not a campaign regression.
- The equivalence suite's two vesting property cases
  (`vesting_equivalence`, `vesting_accept_when_signed_after_deadline`)
  fail on this and stay red, honestly, until fixed. The suite is
  CI-advisory (`continue-on-error`), so the red does not block the
  semantic gates but is visible on every run.
- Update (2026-09-13, later): the vesting golden was recompiled with the
  current compiler and the two property inputs STILL reject — the defect
  is in the vesting contract's deadline/range lowering (current
  compiler), not only a stale artifact.

- ROOT CAUSE FOUND (2026-09-14, fixed): the equivalence harness encoded
  the interval Bound closure as a BYTESTRING (`B #01`) instead of
  canonical constructor Data (`Constr 1 []`). The closure-honoring
  TIME-RANGE lowering (2026-08-21) forces that closure with
  UnConstrData, so every accept-corner scenario died in the walk;
  reject corners masked it at verdict level. The harness now emits
  canonical `Constr 1 []` closures (test/equivalence, fixed), matching
  the adjudication in scripts/test_pluc_integration.sh
  (assert_canonical_interval_closures). Aiken only appeared to accept
  the malformed closure because its validator never forces
  `is_inclusive`. Fixed in test/equivalence/test_equivalence.ml; the
  suite is 15/15 green.

- Reproduction detail (pluc): the failing accept-side scenario errors with
  `Evaluation error: tailList: empty list` — the lowered vesting walks a
  list structure that is empty for this ctx shape (signature/list
  navigation or range-walk arity), i.e. a lowering/layout mismatch rather
  than a comparison inversion.
- Fix path (needs its own focused effort, controller scope): recompile
  `examples/*/vesting.cabol` with the current compiler, compare the
  oracle verdict per input, and either fix the contract source's
  deadline/range comparison or the compiler's validity-range lowering;
  then re-pin the golden. The stale golden artifact vs current compiler
  output must also be reconciled.

## 2026-09-13 defect-remediation campaign — substrate deferral (M3) — OPEN

- **M3** `--parallel` is parsed+advertised and never read
  (`src/cli_args.ml:192`; `src/batch_compile.ml`). Deferred rather than
  fixed in-place: removing an advertised CLI flag is a user-facing
  surface change, and the honest alternative — actually implementing
  parallel batch compilation — is performance work, which the campaign
  explicitly excludes as a non-goal. Disposition chosen: DEFER to the
  CLI-surface review with the two allowed resolutions recorded
  (remove the flag + usage text, or implement bounded parallel batch
  under the campaign scheduling rules). Rationale recorded here per the
  campaign's "resolved or explicitly deferred" completion criterion;
  not silently dropped.

## 2026-09-13 defect-remediation campaign — DESIGN-ACTION DEFERRALS (sign-off gated) — OPEN

Campaign: `lode/GOAL-DEFECT-REMEDIATION-2026-09-12.md`. The following items
from
`lode/critical-review/controller-full-code-review-2026-09-12/CHECKLIST.md`
are **explicitly deferred, not forgotten**: they change an accepted language
surface or a behavioral contract (breaking changes — memory rule 7), so
GOAL §8 requires user sign-off in the ledger before any code lands. Each is
recorded here with its rationale and lands later as its own user-approved
work order with migration notes, spec/doc updates, and retirement
diagnostics.

- **USER DIRECTION (2026-09-14): no migration window.** Nothing of any of
  the languages has been released, so retired surfaces are removed
  outright — no `--migrate-from` flags, no grace periods. Applies to every
  surface-retirement row below (FAM-1, LD-K2, LD-A3, LD-P2/P4) and to the
  PHASE8-DESIGN-ACTIONS.html examples.
- **FAM-1** — adopt a hard canonical-surface rule per language (promote
  narrowing ideas/constr-case/ledger paths/thresholds/subranges/narrowing
  clause to canonical; keep routes as provenance only). Rationale:
  family-wide surface consolidation; supersedes several per-language LD
  rows; breaking. AdaBasic lane l96 (2026-11-14): retirement ARMED at
  parity — `Residual_sc_surface.retirement_enabled` is an immutable
  constant `true` (src/adabasic/residual_sc_surface.ml:40), so
  `ABAS-SURFACE-RETIRED` fires, located, on every older route (CLI, both
  installed facades, legs). Item-1 parity audit
  (`T/l96-adabasic/parity-table.md`): 25 of 221 tracked files reach an
  older route, each with a forward twin and agreeing verdicts/fees; the
  one twin-less shape (paid-only legs with a constant key) is
  STOP-reported as a language decision. Other languages pending, so the
  row stays open.
  AdaBasic lane l89: retirement implemented but GATED OFF
  pending forward parity (FAM-1 parity rule, user decision 2026-11-13):
  `Residual_sc_surface.retirement_enabled = ref false`
  (src/adabasic/residual_sc_surface.ml:35), so the older routes compile
  exactly as on main and no `ABAS-SURFACE-RETIRED` fires on any route;
  re-arming is the controller's one-line parity flip. Rewrites, test
  conversions and verdict-parity evidence done (LD-A3 below). Other
  languages pending, so the row stays open.
  PasCard status 2026-11-13 (lane l88): rule adopted — the locked surface
  is the one forward form; all tracked older-route programs rewritten or
  listed (below). 59/163 tracked older-route programs rewritten to the
  locked surface with verdict-pair agreement in r1; the remaining ~102
  wait on controller per-program picks (lane l88 report, DECISIONS NEEDED).
  Row stays OPEN for the other languages and the PasCard rollout.
  PasCard status 2026-11-14 (lane l88 r2, item 4 complete): the
  remaining ~102 tracked older-route programs are rewritten on the
  locked surface with verdict-pair agreement (BASE-vs-HEAD, pinned
  pluc, default and -O1): pairs-3 55/55, pairs-4 24/24, pairs-5 12/12,
  pairs-6 7/7 (with documented partial-twin allow_flip rows: value legs
  the older teaching route refuses with PASC-P5-E022, and the non-64hex
  authority txid the older route refuses with PASC-P5-E010 — the locked
  rewrite enforces the full check), pairs-7 4/4. Six programs are
  listed, not rewritten (no narrowing): CU-019 (mint observation under
  a spending purpose — older E2330, locked fail-closed), CU-022/024/141/
  142 (datum-held 32-byte sha digests — cap-5 fail-closed datum rule),
  canonical_recovery_vault (integer-tag redeemer dispatch — frozen FC05
  lit-vault path on the older route, locked `case` is constr-only).
  PasCard status 2026-11-14 (lane l88 r3): retirement stays OFF on the
  branch per Addendum 4 + UPDATE (no twin-less retirement; cost cap with
  checks off) — older routes compile as on main; the 6 listed programs
  are STOP rows under DECISIONS NEEDED in the lane r3 report.
  PasCard status 2026-11-14 (lane l88 r4, controller rulings 2026-11-14):
  STOP-1..5 (CU-019, CU-022, CU-024, CU-141, CU-142) are refused on the
  older route at compile time (PASC-E2330 / PASC-P5-E022, no artifact),
  so they need no twin and do not block retirement; the locked surface
  keeps today's fail-closed behaviour (cap-4 mint-under-spending rejects
  every context, cap-5 fail-closed datum digest — both pinned in
  test/pascard; the cap-5 and E2330 rules are unchanged). STOP-6
  (canonical_recovery_vault) is closed by capability 12 (integer-tag
  case arms, same verdicts by construction): the vault is rewritten on
  the locked surface with a 21-context verdict-kind battery agreeing at
  default and -O1 (lane l88 r4 report). Retirement still OFF pending the
  cost-cap round.
  PasCard status 2026-11-15 (lane l88 r6, ADDENDUM 5 decided-check
  allowance, user decision 2026-11-15): per-pair twin(ledger-context
  off)-old breakdown measured in witness bytes and lovelace at default
  and -O1, every byte attributed to a named decided check or `uncaused`
  (table T/l88-pascard/r6/allowance.tsv; probes: same-program
  check-class toggles, artifact-subterm FAM-2 surgery with accept-row
  verification, leg drops; old-side verdict probes plus BASE refusal
  probes). PASS (residue fully covered by the measured eligible cost):
  CU-170 (+310/+4238B; enforced value legs x5, 607/5201B, old refuses
  E022), CU-172 (+732/+1670B; legs x2, 918/2083B), CU-174 (+814/+3212B;
  legs x4, 1059/4160B), CU-175 (+1286/+3407B; legs x4, 1531/4160B),
  CU-182 (+732/+1670B; legs x2, 918/2083B), CU-205 (+830/+1693B; legs
  x2, 976/2047B), CU-201 (+29B, O1 holds; authority leg as-spelled with
  short txid, 183/372B, old refuses E010). Eligible rules: FAM-2 key
  checks (old accepts short-key datum while the twin rejects —
  verdict-proven skip; CU-117/vault 29B over 3 length-28 sites) and
  enforced legs absent from the baseline (Class B; E022/E010-verified).
  Purpose, datum/redeemer shape and overflow gates duplicate old-route
  gates (old enforces each — verdict-proven on purpose-swap, tag-5
  datum and fielded redeemer — so those twin costs are excluded). STOP
  with uncaused residue (no safe shrink; the r5 lowering attempt
  reverted byte-identical): CU-053 (+15B default, O1 holds; FAM-2
  sites 0), canonical_claim_v2 (+38/+119B; const key, FAM-2 0), CU-117
  (+103/+688B; FAM-2 29B eligible, U 74B), vault (+103/+684B; FAM-2 29B
  eligible, U 74B). STOP-1..5 (CU-019, CU-022, CU-024, CU-141, CU-142)
  stand as in r4: refused on the older route at compile time, no twin,
  non-blocking per the controller ruling 2026-11-14. The cap-12 vault
  (canonical_recovery_vault) stands rewritten with the 21-context
  battery agreeing (r4); the FC05 vault pair row above is the
  family-contract vault unit. Retirement stays OFF: 4 of 11 pairs carry
  uncaused residue, so the item-3 conversion condition fails.
  PasCard status 2026-11-15 (lane l88 r8, blockers B1+B2): the six
  locked value legs honor the fail continuation under connectives
  (verdict sites route to fail; malformed/overflow/negative-minimum/
  duplicate entries stay located rejects; purpose-gate failure is
  leg-false under connectives), and quoted strings are refused in key
  slots (PASC-P5-E005 naming PaymentKeyHash('hex')). No-cast locked
  programs are R2 (any purpose) while flat older-route programs
  default to spending; the sha256 twin pair is purpose-faithful (the
  flat twin declares `purpose spending`, matching the locked
  SpendingScript casts). Malformed-key/arity rows are pinned in the
  committed suites (m26 hex-const E002, B2 E005 refusal cells, leg
  arity/kind E008 cells) rather than the shared pair files.
  PasCard status 2026-11-17 (lane l88 r9, Fable review REVISE): the r9
  retirement (gate + nongoal conformance, ~330 converted cases) is
  twin-less for older-route capabilities with no locked spelling
  (output-datum `.Tag` reads, `Redeemer.Tag` operand, two-sha256
  conjunction, duplicate-type E2502, gov/rewarding guards, validity
  upper bounds, asset/token legs, menhir narrowing/redeemer-key/infix
  arithmetic) and deleted value assertions for four of them; the
  two-sha256 shape crashed the locked compiler
  (`A4G-E-UNGATED-CONTEXT`, fixed in r10). The r9 "all fees fall" claim
  is corrected: at default with ledger-context OFF the twin fee rises
  for CU-117/vault by the FAM-2 allowance (39370.29 -> 39611.84 and
  38975.15 -> 39204.45 lovelace). Retirement DISARMED in r10
  (re-arm only at full twin parity); rows 1/2/4 value assertions
  restored on the older route; twins 1-6 landed (Tag, two-sha256,
  CountUniqueAtLeast, MintsAssetAtLeast, MintsAssetExactly,
  SpendsAssetAtLeast). OPEN: twins 7-15, ADDENDUM 6(3) purpose-cast
  refusal, 6(2) -O1 prepass removal + map re-pin revert, 6(1) re-baseline
  vs MAIN artifacts, remaining retire-pin conversions, final batteries
  and family gates.
  PasCard status 2026-11-18 (lane l88 r10): twins 7-15 landed with
  verdict agreement default AND -O1 and cost caps (default all held;
  -O1 OPEN for twins 3, 9, 13, 14-upper and 15b-dyn, pending the 6(1)
  re-baseline). ADDENDUM 6(3) LANDED: purpose-bound legs without the
  matching cast are located `PASC-EP-E008` (runtime leg-false path
  removed; explicit-key mint legs stay purpose-free). ADDENDUM 6(2)
  LANDED: PasCard-only -O1 prepass removed, nine map re-pins reverted
  to full-map pins; caps met by lowering (unused-TxInfo skip, redundant
  fragment-guard skip). MintLock fixed: the sha256 fragment declares
  the envelope purpose (Minting under a Minting cast) instead of
  hardcoded Spending. OPEN: 6(1) MAIN-baseline campaign for the -O1
  caps, remaining retire-pin conversions (~50 cells), twin-9 datum -O1
  mem (+21 words), final 102-pair/B1/B2/STOP/full test-pascard +
  test-family gates, DONE report.
  Update 2026-11-18 (lane l88 r10, HEAD 52a69f6e3):
  retire-pin conversions COMPLETE (zero call sites; full `test/pascard`
  gate DUNE-EXIT=0 over 96 suites, `test/family` gate DUNE-EXIT=0);
  twin-9 -O1 cap HOLDS (SI-tag skip; exclusive re-measure
  off=29599160/115660 vs MAIN 30563114/117973); MintLock twin battery
  NEW — default and -O1 caps both HOLD (old numbers reproduce the
  MAIN baseline to the digit; the session-8 default OPEN measured the
  ledger-ON artifact); 102-pair battery ALL-AGREE (pairs-3/4/5/7,
  refusals; pairs-6 flip set byte-identical to baseline); B1 33/33.
  STOP re-measured on the final tree: def rows PASS (CU-53 much
  better; CU-117/vault PASS caused-only as in r9; cc2 PASS), O1 rows
  CU-53/cc2 PASS but CU-117 O1 (+531) and vault O1 (+528) OVER —
  regression from the controller-ordered 6(2) prepass removal, not yet
  offset by lowering on those corpus programs; binding 6(1) twin-vs-
  MAIN caps all hold. Retirement still DISARMED. OPEN: STOP O1
  lowering for CU-117/vault, BL-1 locked twins for the remaining
  twin-less rows, family gate targets, DONE report.

- **FAM-2** — shared identity-literal discipline: validated `pkh("hex")`
  everywhere; free identifiers/atoms never denote key hashes. Rationale:
  breaking (outlaws today's bare-identifier PKHs and teaching atoms).
  AdaBasic lane l89 done (`aa5126ca9`, `e7704342a`, `215ff25bb`: key slots
  take `PaymentKeyHash("56-hex")` or a declared key constant; plain
  string/name refused ABAS-E2315/E2316; 4 tracked `.abas` + 23 test files
  rewritten; verdicts+fees agree BASE-vs-HEAD). Other languages pending,
  so the row stays open.
- **LD-C1** — IMPLEMENTED (user decision 2026-11-13, lane 92): a `*`
  comment line inside an unfinished statement is a located PARSE-044
  refusal (`'*' starts a comment inside an unfinished statement; use *>`
  ...). Unfinished = the controller ruling's two parser states: (i) the
  previous significant token is an operator or `=`/`(` that needs an
  operand, or (ii) the line could continue an arithmetic/relational
  expression (COMPUTE right-hand side; IF/ELSIF/WHEN incl. EVALUATE and
  SEARCH, PERFORM UNTIL, ASSERT conditions); it fires whatever the line's
  text is. `*>` is the escape hatch; well-formed programs byte-identical
  (USAGE.md "A `*` comment inside an unfinished statement"). Regression:
  test/reg_LDC1_star_comment.ml. Rationale: behavioral lexer change.
- **LD-C2** — retire `SET id TO operand`; keep `SET id TO TRUE/FALSE` as
  the sole 88-level writer. Rationale: breaking grammar change.
- **LD-C3** — bind LINKAGE roles by recognized names with position fallback
  that must diagnose. Rationale: behavioral binding-contract change.
- **LD-C4** — IMPLEMENTED (user decision 2026-11-13, lane 92; r2
  revision): one canonical spelling per builtin FUNCTION/CALL name
  (84 canonical FUNCTION keys, 39-entry alias map; 108 canonical CALL
  names); alias spellings are refused with a located TYPE009 naming
  the canonical (checker + lowering; builtin names case-sensitive;
  Midnight intrinsics exempt). A dynamic CALL target with a
  statically-known VALUE literal that is never written is checked like
  a literal CALL; genuinely runtime-valued targets dispatch through
  retired-alias rows mapped to the canonical builtin (no fault).
  Tracked sources rewritten to canonical with byte-identical UPLC,
  except CU-020 and CU-043 which are alpha-equivalent only at `-O1`
  (binder renaming only; same evaluated values).
  Regression: test/reg_LDC4_canonical_spellings.ml. Rationale: behavioral
  (breaks sources using aliases).
- **LD-C5** — make `EXIT PERFORM` a compile error until it actually exits.
  Rationale: turns a documented no-op into a refusal — behavioral.
- **LD-C7** — `cabol preprocess` COPYBOOK resolution against the contract's
  directory or explicit `--copy-dirs` (runtime-verified V8). Rationale:
  behavioral change to CLI resolution semantics.
- **LD-K1** — commit to real-k semantics or rename the honest fragment.
  Rationale: product-identity decision requiring user direction.
- **LD-K2** — canonical-array as the only forward surface; demote
  narrowing/constr-case/script-argument/vector to migration-only.
  Rationale: breaking surface retirement.
- **LD-K3** — purpose-from-type endpoint; `purpose:` headers become
  migration cross-checks then retire. Rationale: breaking.
- **Karda Phase-8 direction (user decisions 2026-11-13, lane l90-karda)
  — DONE, flipped lane 90 r19 (`1ed6543bc`):**
  the locked module form — not canonical-array — is the one forward
  surface (FAM-1; narrowing, constr-case, script-argument, vector and
  canonical refuse with located `KARD-SURFACE-RETIRED`, no artifact;
  they kept compiling as on main only until the flip);
  payment key hashes are typed `0x` + 56 hex literals, strings/symbols
  refused in key slots (FAM-2); the supported q/K subset is published
  with bounds and prefix `|` refused by name (LD-K1); purpose comes from
  the purpose combinator, `purpose:` headers are refused (LD-K3).
  Supersedes the LD-K2 canonical-array endpoint above for Karda.
  **Lane l90 r9 twin-cost allowance rows, reconciled with the r8 review
  measurement (2026-11-17, post F1-F3, evidence
  `T/l90-karda/r9/probe_isolation_n2.json` + `pairs_measure_f1.json`,
  reproduced against the r8 numbers byte-for-byte, fee-for-fee, plus
  review `T/l90-karda/review-r8/probes/ruling1_rows.json`):** per-pair
  overage (off − old, off-basis, accepting context; cap = main's shipped
  artifact) with the ruling (1) -O1 probe split the review measured: the
  keep_kind probe bytes divide into a duplicated ScriptInfo-kind group
  (~38 B — the whole FC04 probe; the old route also names those rows,
  never allowance) and decided outref/Maybe rows (twin names where the
  old route accepts or faults: D2 datum/outref-shape strictness,
  allowance candidates). Only the decided group counts as allowance.
  Per pair at -O1 (cap B/fee; off B/fee; over; probe B/fee; verdict):
  FC01-refund 476/25009.7; 577/30235.7; +101/+5226.0; 111/5627.1 — FAIL
  (allowance ≈73 B < +101 B; the noprobe twin passes the cap at 466 B
  but the duplicated 38 B keeps it at 504 B > 476 B);
  FC02 528/27651.5; 751/39242.8; +223 — FAIL;
  FC03 797/44586.4; 784/44804.2; −13/+217.8 — PASS (bytes pass outright
  at 784 < 797; the +217.8 fee sits inside the decided probe fee
  ≈3650; default +826.8 fee overage is pure pass-count residue, not
  allowance, so the default level stays OVER);
  FC04 1127/59949.5; 1280/77532.5; +153 — FAIL (probe = 38 B duplicated
  only, 0 decided rows, allowance 0; F-B 2026-11-17: this row describes
  the pre-fusing tree and is SUPERSEDED — P2 fusing moved the FC04 off
  twin to 437 B / 24041.5 default and 700 B / 38667.0 -O1, passing the
  cap at both levels with no allowance; see the r10 row below);
  FC05-claim 1172/62016.5; 1543/79314.1; +371 — FAIL;
  FC05-port 1556/81651.0; 1941/100872.4; +385 — FAIL (allowance ≈226 B
  < +385 B; residue +121 B and fee uncaused — fusing must remove it);
  FC06-port 1137/57086.4; 1317/68418.0; +180 — PASS on bytes (1091 <
  1137 with the duplicated group); fee MARGINAL (noprobe 55277.8 +
  duplicated flat 1672 ≈ 56950 < 57086.4 passes by ~136, but adding the
  duplicated group's cpu/mem ≈260 flips it to ≈57210 > 57086.4 by ~124
  — set-level vs strict-subset reading is the controller's call);
  FC06-refund 840/44629.9; 1050/55355.9; +210 — FAIL;
  shared_paid_to 842/44769.1; 1045/53079.4; +203 — FAIL;
  vector_paid_to 719/37826.3; 1045/53079.4; +326 — FAIL.
  Ruling (2) default purpose-narrow, reviewer-confirmed: the old route
  named-rejects all 90 wrong-purpose vectors (9 pairs × 5 purposes × 2
  levels), so purpose bytes are DUPLICATED everywhere — NO allowance
  for any pair (FC06-port +46 B, FC05-port +65 B, FC01-refund +20 B
  default stand); dispatch structure never allowance. N3 locked rewrites
  of main originals, parity rows in `T/l90-karda/r9/parity_n3.md`:
  `shared_valid_from.karda` and `vault_s3_cancel.karda` each reject the
  same 21 malformed spent-TxOutRef / Maybe rows the main artifact
  accepts (ruling-18 Spending-narrow strictness, decided).
  **Lane l90 r10 ITEM 1 (2026-11-17, HEAD `d1fc83313`, ADDENDUM 6(1) old
  column, evidence `T/l90-karda/r10/fee_table_r10.md` from
  `pairs_r10.json`; 0 verdict flips on all 84 rows at both levels):**
  P2 fusing moved FC04 off to 437 B / 24041.5 (default) and 700 B /
  38667.0 (-O1): FC04 now passes outright at both levels, no allowance
  needed (the r9 1280 B / 77532.5 row is superseded); FC03 -O1 passes
  (784 B < 797 B; +217.8 fee inside the decided probe fee ~3650).
  Still OVER with ledger-context off — default (allowance 0):
  FC01-refund +20 B, FC02 +99 B, FC03 +826.8 fee (-1 B), FC05-claim
  +106 B, FC05-port +65 B (both legs), FC06-port +46 B (both legs),
  FC06-refund +64 B, shared_paid_to +28 B, vector_paid_to +71 B; -O1:
  FC01-refund +101 B (allowance 73 B, insufficient), FC02 +223 B,
  FC05-claim +371 B, FC05-port +385 B (allowance 226 B, insufficient),
  FC06-refund +210 B, shared_paid_to +203 B, vector_paid_to +326 B;
  -O1 marginal (controller call): FC06-port +180 B both legs (bytes
  pass with the 226 B decided allowance; fee inside the probe fee).
  FC04 ON-path ruling-18 attribution (evidence `regions_r10.md`): lock
  minus off (same binary+source, only `--unchecked=ledger-context`
  differs; the dropped set is exactly the ruling-18 class) is +119 B /
  +5981.7 fee default and +592 B / +31397.9 fee -O1; net ON overage
  +16 B / +165 B is ruling-18 checks offset by P2 savings — no uncaused
  ON-path residue. OFF-switch byte identity: lane binary on main sources
  reproduces main's shipped artifact byte-for-byte, so the off-vs-old gap
  is 100% locked rewrite. Pilot region splits (off-basis): hello narrow
  91 B default (purpose-tag + unused-`s` casts) with body at parity;
  shared_paid_to narrow 97 B with body 84 B better than canonical. Probe
  `strictness_r10.md`: two unlisted decided strictness rows for hello
  (malformed outref index, datum tag 9; N3 family).
  **Lane l90 r10b P3 (narrow-cast skip, `cnarrow` + `live_names`):**
  unread narrow nominal casts (all six narrows) and dead aliases skip
  under ledger-context off only; lock artifacts byte-identical, lock
  verdicts unchanged, off now matches the older route on every si row
  except SI-arity-1 (off accepts, old rejects — listed in
  `strictness_r10.md`, same class as the survey envelope off-accepts).
  Maintained cell `spending-unused-cast-off` in
  `test/karda/test_karda_locked_route.ml` (lock rejects malformed
  outref at default/-O1, off accepts, wrong purpose rejects
  everywhere). New standing (off vs old, `fee_table_r10.md`): default
  OVER (7): FC02 +29B, FC05-claim +36B, FC05-port +26B x2, FC06-port
  +5B x2, FC06-refund +24B; o1 OVER (5): FC05-claim +98B, FC05-port
  +186B x2, FC06-refund +11B, vector +53B; o1 marginal (controller
  call): FC06-port x2 (bytes pass outright, fee +968/+889).
  New passes: FC01-refund both levels, FC03 both, shared_paid_to
  both, vector default, FC05-cancel both, FC02-o1. Verdict gates
  green: locked suite 111/111, pairs 84 rows 0 flips, survey lock 0
  flips, share battery only the known S7/N1 float-arms off-difference.
  **Lane l90 r10b F-A/N3 + ADDENDUM 7 (2026-11-17, evidence
  `T/l90-karda/r10/tol_table_r10.md` from `pairs_r10.json` +
  `probe_isolation_r10b.json`):** Fable r9 F-A (lane-introduced crash:
  `=`/`<>` over a where-bound bare name died unlocated with
  `unbound name sel`) fixed in ECmp by resolving the list side through
  `resolve_where_alias` to the nest; N3 (pre-existing scalar-left crash
  on both routes) fixed by normalizing element-wise legs list-first
  (equality is symmetric; the emitter's eq fold assumes the list left).
  Cells: `sel = k`, `sel <> k`, `+/ int[sel = k]`, scalar-left `0 = …`
  and `2 <> …`, each at default/-O1, checks ON and ledger-context off.
  ADDENDUM 7 2% fee-tolerance re-classification
  (`off_fee <= (old_fee + allowance_fee) * 1.02`, allowance_fee 0 at
  default, decided-bytes*44 at -O1, conservative): 9/15 contracts PASS.
  Tolerance-only passes (stop size work; tracked under the FAM-1 final
  optimisation run DEBT row): FC06-port o1 claim fee +967.9 (+1.70%,
  -19 B), FC06-port o1 refund +889.1 (+1.51%, -19 B), FC06-refund o1
  +362.4 (+0.81%, +11 B). Remaining size work: FC02-default, FC05-claim
  both, FC05-port all 4, FC06-port/refund default, vector o1.
  **Lane l90 r10b ITEM 2 close-out (2026-11-17, same evidence dir):**
  d2-gated exact small-count fuse (`n = count l`, 2<=n<=8, user
  requires only — adapter checks and dispatch arities keep the walk so
  the FC00 Aiken parity pin holds). 15/15 contracts PASS; every default
  row passes STRICT (FC05-port -2.16%/-1.58%, FC06-port -1.23%/-0.60%).
  No remaining size work; the FAM-1 final optimisation run DEBT row
  closes.
  **Lane 90 r11 R2 correction (2026-11-18, measured with the pinned
  pluc, evidence `T/l90-karda/r11/q4_pairs.json` + `q4_r11.out`):**
  there are NO tolerance-only pairs on this tree — the r10b
  "Tolerance-only rows now just the 4 o1 rows" line is superseded.
  FC05-port o1 (claim +0.45%, cancel +2.72% over old) and FC06-port
  o1 (claim +1.70%, refund +1.51%) pass on the decided-check
  allowance alone (154 B / 6776 fee each; margins vs old + allowance:
  FC05-port claim -7.25%, cancel -5.79%; FC06-port claim -9.09%,
  refund -8.95%), so no pair passes only by the 2% tolerance.
  Without the allowance FC05-port o1 cancel would fail at +2.72% >
  2%, so its pass rests on the per-mutant decided rows. The B1 fix
  (fused single-needle membership) moved FC02-port, FC05-claim,
  FC05-cancel and FC06-refund DOWN (e.g. FC02-port off 213->209 B
  default / 376->370 B -O1; FC06-refund off 750->743 B -O1); every
  other pair is byte- and fee-identical to the r10 table.
  N1 (controller ruling, ledger-unreachable shape, PRE == HEAD): the
  FC04 twin ACCEPTS a mint Value whose own policy appears twice with an
  EMPTY second token map (`{POL: {nft: 1}, POL: {}}`), which main's
  shipped artifact rejects by a named check. Ledger-unreachable (a
  ledger Value is a canonical map: unique keys, no empty inner maps);
  documented, not changed. N2: the fused walkers decode every
  quantity and outer-policy cell fail-closed — stricter than the old
  route on malformed inputs only (same shape class as the KRD-08
  refusals).
  **Lane 90 r14 B1 correction (2026-11-21, measured with the pinned
  pluc, evidence `T/l90-karda/r14/q4_pairs.r14.json` +
  `q4_tol.r14.md`):** the fused mint (count, sum) memo keys by
  resolved denotation, not spelling; all 38 accepting Q4 rows PASS
  (34 strict, 0 FAILs, no tolerance-only pair). FC05-port o1 (claim
  +0.07%, cancel +2.28%) and FC06-port o1 (claim +1.16%, refund
  +0.95%) still pass on the decided-check allowance alone (margins
  -7.60% / -6.20% / -9.58% / -9.45% — the r13 shipped figures,
  unchanged). FC04-port mint_one, the only tracked program on the
  expression memo, moves DOWN on the fix (lock 545->537 B default /
  1245->1232 B -O1; off 430->422 B / 696->683 B; off fees -21.75% /
  -39.86% vs old, strict pass): the same one walk is still shared
  (same denotation), minus the r12 keep_used identity primops. Every
  other pair is byte- and fee-identical to the r13 table.
  **Lane 90 r26 ADDENDUM 12(5)(6) ruling (2026-11-23, initial release):**
  the twin-cost allowance rows and the fee caps above are NO LONGER
  release or retirement gates — cost is its own measure-first
  optimisation track (ADDENDUM 12(5)), and twin parity is not required
  before release (ADDENDUM 12(6)). The rows stay as optimisation-track
  evidence (they are not deleted); the r26 battery re-proves the
  verdict layer instead (218 tracked .karda x default/`-O 1`, 0
  mismatches vs BASE f000687ab).
  **Lane 90 r11 R1 (paid_to match-before-lovelace parity, fixed-HEAD
  evidence `T/l90-karda/r11/q2_paid_r11.out`):** a malformed output
  Value under a NON-matching credential no longer faults — the
  credential match runs before the lovelace lookup, mirroring the
  older filter-then-sum route. FC05-claim, FC05-port and
  shared_paid_to now ACCEPT where PRE rejected by evaluator, agreeing
  with main's shipped artifact (which accepts there too).
  vector_paid_to is the one ledger-unreachable shape where the twin is
  MORE lenient than main (main rejects by evaluator, HEAD accepts: a
  Value whose non-matching output carries `I 5` or bytes lovelace):
  documented per the N1 ruling, not changed. A malformed Value under
  the MATCHING credential still faults everywhere, and every
  well-formed row agrees BASE == PRE == HEAD. The same commit also
  fixed a PRE-only defect (PRE never shipped): PRE read a script
  credential as credential `""` and summed it, so FC05-port with an
  empty-bytes datum beneficiary accepted a payment to ANY script
  address under ledger-context off — BASE and HEAD reject.
  **Lane 90 r19 THE FLIP (2026-11-22, flip commit `1ed6543bc`,
  `src/karda/surface.ml:2630` `retirement_enabled` false→true):**
  parity held at r18 — every tracked non-`lode/` Karda source on the
  locked surface (r2 + r18 rewrites, verdict-preserved; ADDENDUM 7
  38/38 PASS; no twin missing) — so the older routes are retired:
  narrowing, constr-case, script-argument, vector and canonical
  refuse located `KARD-SURFACE-RETIRED` naming the retired shape and
  the locked forward form, and never produce an artifact. Only
  `lode/` review artifacts and
  `test/karda/array_showcase_malformed.karda` (which pins the
  refusal) remain on retired routes. LD-K2/LD-K3 DONE for Karda:
  canonical-array is not the endpoint (locked module form is),
  `purpose:` headers are refused (`KARD-E2801` on the locked route,
  `KARD-SURFACE-RETIRED` naming the combinator off it). FAM-2 DONE:
  payment key hashes are typed `0x` + 56 hex literals.
  Docs commit `0eb98cdb9` (USAGE, `examples/karda/README.md`,
  `docs/family-site/karda.html`).
  **Lane 90 r20 CORRECTION (review r18 B1+B2, 2026-11-22):** the r19
  "verdict-preserved" claim for the r18 rewrites was wrong on two units.
  CU-129 took a whole-mint census the source never takes — fixed r20 to
  read only the own-policy map (`count_at(`script) = 1`, `n = own_total`);
  **Lane 90 r21 CORRECTION (review r20 D2):** the r20 "all ==" claim for
  the review's 40-row battery was wrong on one row — the replay is 39/40
  == the source verdict at default and -O1 incl. all three SOURCE-ACCEPTS
  rows; the 40th row CORNER/own-zero-qty-foreign-name(unreachable) accepts
  on HEAD while the source rejects (exact singleton name equality,
  Minting.hs:97-102), and is unreachable on chain (protocol version >= 9
  rejects zero mint amounts; earlier decoders prune them;
  [Mary Value decoder](https://github.com/IntersectMBO/cardano-ledger/blob/e236411501c5929fdbf88ce265a294e8a11d1c55/eras/mary/impl/src/Cardano/Ledger/Mary/Value.hs#L320-L348)).
  CU-201 compared six ASCII
  bytes where the source declares three bytes ab c1 23 — unspellable on
  the locked surface, so the rewrite is WITHDRAWN to a recorded gap
  (located `KARD-E2800` at 65:37, compile default/-O1 and check exit 1,
  no artifact). B3 also restores all 21 listed forward assertions to run
  in the shipped (ON) state per FAM-1 rule 4 (they ran only OFF before),
  and corrects the r19 "switch-conditional registration" count story:
  registration is switch-independent; 100/1693 vs 102/1722 is two unrerun
  output suites (C01 agreement 16 + residual-operation origins 13).
  **Lane 90 r23 B1/B2/B3 close-out (2026-11-23, review r22 REVISE):** one
  provenance mechanism (`resolve_origin` through the check env and the
  shared checked prefix, sound by the r15 B2 unique-internal law;
  `src/karda/locked_check.ml:171-230,703-730,800-810`) closes every
  remaining route by which a quoted literal reaches the input-txid slot:
  the `in` haystack, bound lists, helper arguments, and nested helpers
  at any depth. A use-site `TString` resolving to terminal `LBytes` is a
  quoted literal and refuses located `KARD-E2823` unless 64 hex; 64-hex
  decodes to the same 32 bytes as the direct form (pluc: real txid
  accepts, other txid and 64-ASCII reject; one `(con bytestring
  #11..11)` in every artifact). Refusal span is the comparison /
  membership operator, as in r22. OUnit: width tables for the `in`
  needle, bound list, helper and nested-helper routes plus 64-hex
  accept/reject verdicts on all four new routes
  (`test/karda/test_karda_locked_route.ml`). Docs
  (`examples/karda/README.md`, `USAGE.md`, register `karda.md`) state the
  closed rule with the real compiler wording; CU-201's stale "six ASCII
  bytes" note now states the slot refuses `KARD-E2823`.
  **Lane 90 r24 (ADDENDUM 12 (8), user decisions 2026-11-23) decides
  the open questions above — the txid slot is now an allow-list by
  origin** (`src/karda/locked_check.ml:171-420`, arm chain `2770`;
  replay probes under `T/l90-karda/r24/probes/`, OUnit
  `test/karda/test_karda_locked_route.ml` "txid-key-slot",
  "txid-known-views", "txid-own-ref", "txid-dispatch-arm",
  "txid-ownref-verdicts"):
  N3a DECIDED — a non-quoted 28-byte key against a txid refuses located
  `KARD-E2823` (`a payment-key literal (0x followed by 56 hex
  characters, 28 bytes) is not a transaction id: the txid slot accepts
  only a 64-hex literal (32 bytes) or a value read from the ledger
  context (Karda has no txid-typed constant or script-parameter
  spelling)`; `k0x_eq/k0x_in/k0x_bound/k0x_arm/k0x_own`, default/-O1 and
  check, exit 1, no artifact). A 0x key of another width cannot reach
  the slot: the parser refuses it (`KARD-E2801`, `k0x_short_parse`).
  Lane 90 r25: the message no longer offers (ii) — there is no Karda
  spelling for it — and the rule text says so.
  N3b DECIDED — a concat/slice/sha256 result of known bytes against a
  txid refuses located `KARD-E2823` (`a compile-time-known
  bytes[`concat] result (6 bytes) is not a transaction id: the txid
  slot accepts only a 64-hex literal (32 bytes) or a value read from
  the ledger context (Karda has no txid-typed constant or
  script-parameter spelling)`; `xc_concat_eq/xc_slice_eq/xc_sha_eq` and
  the `in`/bound/arm/own routes, default/-O1 and check, exit 1, no
  artifact). Lane 90 r25 extends the class to every constructor
  (computed slice bounds, `first`, nested views) with the same tail. A
  concat with a ledger-read input is not known and still compares
  (`xc_unknown_ok`, pluc: accepts exactly the crafted live input).
  N4 DECIDED — the own spent `txOutRef` txid IS a txid slot: a short
  quoted literal against `field[sp`txOutRef; 0]` (or the bytes below
  it) refuses located `KARD-E2823` (`quoted authority TxId must be
  exactly 64 hexadecimal characters (32 bytes), got 6 characters`;
  `yo_eq_short/yo_deep_short/yo_ne_short/yo_left_short/yo_in_short/yo_arm`,
  default/-O1 and check, exit 1, no artifact). A 64-hex literal
  decodes and compares by value, and input-txid against own-TxOutRef
  (both ledger reads) compiles and accepts exactly on match
  (`yo_eq_64/yo_in_64/yo_vs_in/yo_bound`, pluc accept/reject pairs at
  default and -O1).
  Review r23 B1 is closed by the arm prefix chain (every route reachable
  inside dispatch arms — nested dispatch, helpers called from arms —
  resolves origins; the 8 dispatch-arm probe families refuse every
  non-64-hex width and accept 64-hex). Review r23 B2 is closed by
  keeping the original term when no element is decoded or refused, so
  programs untouched by the rule stay byte-identical to BASE (the old
  concat-of-literals reproducers now refuse by the decided N3b rule;
  ledger-read multi-use lists are byte-identical to BASE).
  **Lane 90 r25 (review r24 REVISE, Opus 2026-11-23) closes the
  widened-rule gaps B1-B5 as a real allow-list by leaves
  (`src/karda/locked_check.ml`, `txid_has_ledger_leaf`):** a value
  reaching the txid slot passes only as a 64-hex literal (decoded to 32
  bytes — directly, bound, as a `first` head, or as an `in` element) or
  with some ledger/datum/redeemer leaf; every other known value refuses
  located `KARD-E2823` in the default arm. B1: slices with computed
  bounds (`1+2`, `2*3`, `bytes[`len(...)]`), bound or inline, refuse
  (`bytes[`slice] result (3 bytes)` etc.); B2: `first` of a literal
  list refuses, except a 64-hex head which decodes (pluc: accepts
  exactly `0x11*32`, rejects 64 ASCII); B3: `needle in [o]` with `o`
  the own txid gates the needle element-wise; B4: the own TxOutRef
  `id` is a txid source positionally, via
  `cast[PlutusV3.TxOutRef; ...]`, and via `PlutusV3.TxOutRef $ ...`.
  The `KARD-E2823` text and the docs (`examples/karda/README.md`,
  `USAGE.md`, `karda.md`) now say (ii) has no Karda spelling today and
  offer only what ships. Reviewer `z_*` probes plus per-shape OUnit
  cells (`test/karda/test_karda_locked_route.ml`); pluc accept/reject
  pairs at default and -O1 for every decode route.
  **Lane 90 r25 N1 FIXED (was: fail-closed wrong reject):**
  `r: PlutusV3.TxOutRef $ sp`txOutRef` faulted on every well-formed
  spending context even when `r` was unused — the `CastNominal` `$`
  branch mirrored `unwrapJust` (tag 0, exactly one field) for every
  target, but a ledger cell is never Maybe-wrapped (a TxOutRef is tag
  0 arity 2), so `Expected exactly one Just field` failed at runtime.
  The `$` cast of a `PlutusV3` ledger nominal now checks the subject
  cell directly, exactly like `cast[...]` (local to the `$` lowering;
  datum-module targets keep the Just unwrap). Value-proven with pluc:
  the unused-`r` program accepts on every txid, `r`id` against the
  input txid accepts exactly on match, a short literal refuses located
  `KARD-E2823`, a 64-hex literal decodes.
  **Lane 90 r27 (review r25 REVISE B1-B4, 2026-11-24; closes the
  gameable leaf test):** the controller's strict reading of ADDENDUM
  12(8) replaces `txid_has_ledger_leaf` with a trigger-plus-gate split
  (`src/karda/locked_check.ml:425` `expr_derives_from_txid`, `470`
  `is_ledger_read_path`, `511` `gate_txid_candidate`, both-sides gating
  in the membership/scalar arms). B1 FIXED: a ledger leaf that
  contributes no bytes no longer passes — `concat("abc";
  slice(t;0;0))`, zero-width-slice mixes in bindings/`in`-elements,
  slices with ledger bounds and sha256 of ledger bytes all refuse
  located `KARD-E2823` (`a compile-time-known value is not a
  transaction id: a txid comparison takes a 64-hex literal (32 bytes)
  or a value read from the ledger (Karda has no txid-typed constant or
  script-parameter spelling); computed bytes (concat, slice, sha256,
  arithmetic-dependent widths) are not allowed`; line 6/7, exit 1, no
  artifact). B2 FIXED: the own txid behind `first[[o]]`, `[first[l]]`
  or `concat(o;"")` triggers the gate — `first[l] = "abc123"` and
  `concat(o;"") = "abc123"` refuse (`got 6 characters`), while
  `first[[o]] = <64hex>` still decodes to the same 32 bytes (one
  literal, one meaning) and ledger-read-path comparisons stay
  byte-identical to BASE. B3 FIXED: the r25 N1 direct cast applied to
  every `PlutusV3` ledger-typed `$` target, but a ledger-typed datum
  is Maybe-wrapped — `PlutusV3.TxOutRef $ s`datum` rejected every
  well-formed transaction where BASE accepts. The `$` cast now keeps
  the Just unwrap for every datum/redeemer subject and casts directly
  only for the ledger-built non-Maybe spending outref
  (`is_spending_outref`); OUnit value cells prove
  `Just(TxOutRef(T,7))` accepts and idx 8 rejects, and redeemer
  `Constr 0 [TxOutRef(T,7)]` accepts while the raw TxOutRef rejects,
  at default and -O1. B4: `examples/karda/README.md`, `USAGE.md` and
  the register state the strict rule and the `$` behaviour with the
  real compiler wording above. Survey: no tracked source, corpus unit,
  example or test that compiles on BASE uses a computed value in a
  txid comparison (all txid-touching units either refuse on BASE
  already — CU-053/108/125/203/201 — or use a 64-hex literal/parameter),
  so the strict rule moves no shipped program; the tracked sweep
  confirms (CU-201 line move only).
  **Lane 90 r26 ADDENDUM 12(3)(7) (2026-11-23, this round): the older-route
  code is deleted.** `retirement_enabled` is gone (no switch, env var,
  flag, or test hook can re-enable an older route); the narrowing,
  constr-case, script-argument, vector, canonical and purpose-header
  compile bodies, their helpers, the CLI `--mode` flag, and the
  installed vector compile entries are deleted (slices 2a-2e); only the
  split/owns classifiers stay, feeding the one plain located
  KARD-SURFACE-RETIRED refusal (same code, span and text; raising
  entries render it as `Invalid_argument`). Evidence: 218 tracked
  .karda x default/`-O 1` vs BASE f000687ab — 0 mismatches (302
  forward byte-identical, 134 retired identical); 8-case injected-fault
  matrix (no artifact, located diagnostics); full route sweep 775 HOLD,
  0 REGRESS. Corpus dispositions unchanged: 16 KARD-SURFACE-RETIRED
  sources (15 lode/ read-only + 1 intentional fixture), no CU-* on an
  older route.
  **Lane 90 r30 (review r27 REVISE B1-B5, 2026-11-24; closes the spelling
  trigger for good):** the spelling-based trigger/gate
  (`is_txid_source`, `expr_derives_from_txid`, `is_ledger_read_path`,
  `gate_txid_candidate`) is replaced by ONE semantic analysis over the
  normalised form (`src/karda/locked_check.ml:171-198` rule, `430`
  lattice, `465` normaliser, `527` classifier, `598` judge,
  `580` slot rule, arms `1105`/`1268`). `norm_txid` resolves EVERY
  nested name through the check env and the dispatch-arm prefix chain
  before matching, so a bound outref (`ref: sp`txOutRef`,
  `field[ref; 0]`), a helper parameter/result cell (`$aN`), a caller
  rebinding (`$bN`), a dispatch-arm field, or
  `first[constrFields[sp`txOutRef]]` (field 0 of the outref Constr)
  can no longer hide the own txid; the abstract value lattice
  (`Known`/`Txid`/`LedgerRead`/`Computed`/`Unknown`, transferred
  through every expression form) makes every comparison or membership
  with either side including `Txid` a txid comparison, and the
  ADDENDUM 12(8) strict rule is applied by ONE function whose default
  arm refuses located KARD-E2823. B2 is closed in the same analysis:
  the element-wise arm triggers when EITHER the row list or the scalar
  includes `Txid`, judges the scalar strictly, and requires the row
  list to be a ledger read. Every r22-r27 probe plus new variants
  refuses located KARD-E2823 or decodes (64-hex) by construction.
  B3: the installed flagship source-ingesting entries
  (`Fc01_live`/`Fc03_live`/`Fc05_live`/`Fc01_residual`/`Fc03_residual`
  `lower_source`, `Fc03_residual.compile_source`, `Fc05.lower_source`)
  and `karda plan`/`audit-normalize --flagship` refuse located
  KARD-SURFACE-RETIRED with no artifact (dead `first_span` helpers
  deleted; lowering bodies stay unreachable). B4: the installed
  source-truth client drops the deleted `Narrowing.compile` /
  `Script_argument.compile` expectations and pins the seven retired
  entries. B5: `USAGE.md`, `examples/karda/README.md`, `karda.mli`
  describe only the shipped surface. ADDENDUM 13(5):
  `LANE90_DUMP_ELIDABLE` is removed (release builds ignore every
  compiler debug env var).
  **Closed by lane 90 r32 (ADDENDUM 12(1), this round): wrong-width dead
  checks on NON-txid fixed-width ledger fields refuse located
  `KARD-E2823`** — one analysis (`ledger_field_width_of` over the r30
  normalised form, default refuse for known-wrong): mint-policy rows (28),
  signatory scalar needles (28), declared `PubKeyHash` reads (28), and
  `bytes[`len]` views of the own txid (32) and of declared keys (28).
  `tx[`mint;`policy] = "abc"` and `bytes[`len(o)] = 3` refuse at default,
  `-O1` and `check` with no artifact; right-width cells are byte-identical
  to r31 HEAD and value-proven with pluc; token names stay capped at 32
  bytes (`KARD-E2827`, pre-existing). Deliberate non-gated shapes,
  recorded: paid-to filter keys and single-needle list membership (the
  `"ben"`/`"seller"` teaching fragments, dead-on-ledger by construction,
  kept with crafted-context proofs); datum hashes (no byte view on the
  surface); DRep/committee and pool-id raw reads (only inside user-typed
  cells); `bytes[`at]` value ranges (e.g. `= 300`) and `<>` against an
  equal bound (statically false). Evidence: field x width matrix (widths
  0/1/27/28/29/31/32/33/64 x
  literal/bound/helper/dispatch-arm-or-nested-helper/list-member x
  default/`-O1`/`check`), all tracked sources default/`-O1` vs r31 HEAD
  (moves=0, trips=0), route sweep 775 (karda HOLD 155, REGRESS 0), OUnit
  cells per field class, family checks.
  **Closed by lane 90 r33 (review r30 REVISE, this round): the r30
  review class.** B1: the own txid is decided by origin, not by type
  name — `norm_is_outref_data` recurses into any cast spelling and
  `$` over the spending outref takes the direct cast, so user-module
  casts gate exactly like `PlutusV3.TxOutRef` (short/`<>`/`in`/concat
  refuse `KARD-E2823`, 64-hex decodes on every route; OUnit
  `txid-user-cast-own`; probe matrix 41 files x default/`-O1`/`check`
  uniform; pluc accepts exactly 32 decoded bytes). B2: authentic
  purpose evidence — the voting/certifying/proposing/rewarding tracked
  programs read real Plutus V3 constructors (CommitteeVoter credential
  key signs; RegStaking credential is 0xbb; ScriptCredential is 0xcc;
  ProposalProcedure deposit field 0 >= 500) over real-width TxInfo;
  purpose-evidence gate green (Ran 8) and always-accept mutants fail on
  the reject twin. B3: quoted strings in key slots refuse —
  list-left needles (`KARD-E2825`) and `paid_to` keys (`KARD-E2827`);
  `shared_paid_to` and FC05 `claim` rewritten to the 0x ben key
  (pluc-proven accept/reject); `legacy/` sources keep refusing.
  B4/docs: the Karda OCaml library is internal and unsupported (use the
  `karda` executable; ADDENDUM 15), and `compile --source` prints
  `KARD-W001` like every CLI path. R2 ruling: unconditional
  `anyValidator` bodies warn. N3: fully-known needle lists decode
  element-wise. Field-layout audit: all six narrows match real Plutus
  V3 (deposit at Procedure field 0, never ScriptInfo field 0); Karda
  exposes no TxInfo governance views. Evidence: B1 probe matrix,
  authentic purpose table + mutation proof, key-slot matrix, tracked
  sources default/`-O1` vs r32 HEAD with every move listed, route
  sweep 775.
- **KRD-20/KRD-42 locked ports** — DONE (Karda lane 90 r4 `97dceb28d`,
  refreshed r5): view-comparison disjunction and view arithmetic over
  checked views run as locked-surface twins in
  `test/karda/test_pluc_value_battery.ml` (`view_disjunction`,
  `view_arithmetic`; `|` is the locked or, `*` the locked product).
  Rationale: new forward-surface coverage, not a regression.
- **LD-P2 / LD-P4** — merge PasCard type sections; promote OX-E10 subranges
  to canonical. Rationale: breaking grammar changes (same work).
  PasCard status 2026-11-13 (lane l88): done on the locked surface, which
  is the only forward form — one const/type/var section set, inclusive
  subranges; the older routes that kept `set of` and one-line record forms
  retire (FAM-1), and every rewritten program carries a single section set.
  DONE (lane l88): the locked surface enforces a single section set and
  inclusive subranges; `set of` sources retire at the product route with
  PASC-SURFACE-RETIRED, pinned in test_forward_set_decl.ml (bridge
  deleted in the r22 dedicated deletion lane — no E004 kept anywhere;
  product pins retired, forward threshold is the locked FC03 port)
  and test_named_not_set.ml; docs in USAGE.md, examples/pascard/README.md
  and docs/family-site/pascard.html describe only the locked form
  (commits f416c3665, 518f9f3e4, 73bee6f71). Remaining older-route sources
  are tracked by the FAM-1 rollout, not this row.
- **LD-P3** — deprecate bare-label atoms (silent identity forgery).
  Rationale: breaking (FAM-2 prerequisite).
  PasCard status 2026-11-13 (lane l88): done on the locked surface —
  key slots take only `PaymentKeyHash('hex')` (bare labels, plain strings
  and 56-hex-in-quotes are located errors); the older routes that honored
  them retire (FAM-1). Verdict evidence: a 3-byte bare-label key accepted
  by the old route is refused by the locked checked cast.
  DONE (lane l88): locked key slots take only `PaymentKeyHash('hex')`,
  declared consts, datum fields — bare labels refuse with PASC-EP-E008,
  plain strings and bare hex with PASC-EP-E002, pinned in
  test_undeclared_ident_atoms.ml (7 locked positions + 16 retired-route
  retirement pins, 23/23) and test_approved_public_routes.ml (typed
  constructor needle); FC07 pluc probe proves non-28-byte signatories are
  malformed rejects with no length-cap change (commits c9798700b,
  6f5b85740, 67e89cbe2).
- **LD-A2** — move `ABAS-E2401`-class "no supported lowering" refusals to
  check time with a span. Rationale: behavioral (check-time contract).
  DONE (AdaBasic lane l89, `6fa7cf3b9`): `Basic_purpose_read.refuse_unlowered`
  refuses unlowerable bodies at check time with the construct's span
  (ABAS-E2401); ABAS-CTX-CORE refusals keep compile time with real positions.
  Gap matrix 104 cells / 5 intended SPC CTX-CORE gaps; full
  `test/adabasic` green (94 suites).
- **LD-A3** — port narrowing's ideas into canonical; retire the third
  surface. Rationale: breaking (FAM-1 dependent).
  AdaBasic lane l89 (retirement + rewrites `52b85623`–`775d6dbb3`):
  narrowing/record `PLUTUS V3` surfaces carry the located
  `ABAS-SURFACE-RETIRED` diagnostic on every route, but retirement is
  GATED OFF pending forward parity (FAM-1 parity rule): the gate
  (`Residual_sc_surface.retirement_enabled`, off) means no retirement
  diagnostic fires and older routes compile as on main. 6 tracked `.abas`
  rewritten to the forward CONTRACT surface with verdict parity
  (stricter-by-datum-shape rows listed per ADDENDUM 2); 10 test files
  converted (retirement-diagnostic pins become forward-route pins at
  re-arm). **DONE for AdaBasic (lane l96, 2026-11-14):** the flip commit
  armed retirement; the wave-2 conversions route factory-owned bodies
  through the enrolled/contract route; full `test/adabasic` (95 runners)
  and `test/family` green; q2 matrices show check==compile on every
  in-scope cell; the q4 sweep shows 0 BASE-ok -> HEAD-fail outside the
  twinned factory-owned stems.
  **Lane l98 follow-up (2026-11-15, Fable r3 N2/N5):** the ruling-18
  spent-TxOutRef check now covers every forward Spending arm; measured
  ON deltas, default / -O1 (accept cell fees,
  `T/l98-adabasic/probe/n2-{pre,post}.json`): structural accept
  +3389.73/+9448.77, deadline +3463.89/+9492.77, shared signer-present
  +3412.97/+9448.77, shared valid-from +3463.89/+9492.77, FC05 Cancel
  +3345.73/+9448.77, FC05 Claim +2880.05/+9492.77 (vs lane-96 head;
  +2836.05/+9492.77 vs main `f15e8565b`), FC06 Refund
  +3450.03/+9492.77, core IF +3389.74/+9492.77, core enrolled
  (FC02-port shape, lane l98 r2 item (a)) +3382.81/+9448.76, flat
  +64/+178 (evidence `T/l98-adabasic/r2/enrolled-cost-{before,after}.json`).
  The FC05 Claim plan replaces the stale combo pin: ON 32754.93 / 68057.32,
  OFF 28154.91 / 57641.68 at lane-96 HEAD (OFF unchanged by lane l98; the
  N2 fused check raised the ON figure to 35634.98 / 77550.09 on the lane-98
  branch). On the merged tree (main f15e8565b, with lane 97's per-output paid
  walk): FC05 Claim ON 33041.55 / 71779.11 (flat 629/1353), OFF 25545.18 /
  51914.69 (flat 487/980); the paid twin ON 24839.97 / 55317.89, OFF
  19102.93 / 35570.30 (evidence `T/l98-adabasic/r2/claim-cost.json`).
  FC01 `refund.abas`
  (lane-96 item 3, N5): BASE default flat 214 / fee 10877.86, -O1 flat
  476 / fee 25009.72; HEAD default flat 278 / fee 14267.60, -O1 flat
  655 / fee 34502.49 — deltas +3389.74 / +9492.77, exactly the item-3
  fused spent-ref cost (identical pre/post flats to the signer twin),
  nothing else; HEAD OFF flat 161 / fee 8145.63.
  **Lane l99 item 1 (DEBT-ABAS-D2-FAULTS, 2026-11-16):** the D2 decided
  kind checks land at -O1 as named rejections (default keeps the fault,
  byte-identical). q4 sweep BASE `a26f2e900` vs HEAD over all 221
  tracked `.abas`: 0 BASE-ok→HEAD-fail, 0 HEAD-ok→BASE-fail, 0 default
  byte diffs; 125 -O1 byte diffs, every one a size rise with identical
  verdicts (evidence `T/l99-adabasic/r1/q4-sweep.json`): 13 family
  ports/plans (FC00 port +1822, FC01 claim +41231 / port +41189 /
  refund +6743, FC02 port +8016, FC03 port +4242, FC04 port +11691,
  FC05 cancel +4159 / claim +5883 / port +92419, FC06 port +95980 /
  refund +5063, FC07 port +31708), 105 corpus-idiomatic programs, 7
  others (examples/adabasic/shared_signer +4261, shared_valid_from +23222,
  ledgershape general/unused-spending +947/+915, locked_fc01
  family_vesting_claim +846). No other -O1 change in the lane with
  checks ON (default OFF bytes identical on all 221 files).
  **Lane l99 r2 B4 (Fable review r1, 2026-11-17):** with
  `--unchecked=ledger-context` at -O1 — the ADDENDUM 4 UPDATE / ADDENDUM 5
  twin cost-cap configuration — ten tracked programs grow (UPLC text
  bytes, BASE `50d59c95e` vs HEAD, measured `T/l99-adabasic/r2`
  off-bytes): `examples/adabasic/shared_signer.abas` 26331->27800
  (+1469), FC01-vesting `claim.abas` 63866->84471 (+20605), `port.abas`
  63383->83949 (+20566), `refund.abas` 20178->21559 (+1381), FC05
  `cancel.abas` 22083->23501 (+1418), `claim.abas` 103144->105424
  (+2280), `port.abas` 175725->235677 (+59952), FC06-htlc `port.abas`
  132594->195576 (+62982), `refund.abas` 37122->39164 (+2042), FC07
  `port.abas` 41443->57991 (+16548); default OFF bytes identical on all
  221 files. Cause: the D2 signatories kind probe, the datum kind/null
  probes and the spent-ref null proofs stay under OFF — they are decided
  checks (D2 named rejects; spent-ref walk; datum-shape ADDENDUM 2), not
  the ledger-context class — so ADDENDUM 5 allows the rise once listed
  here with the per-check cause. Verdicts identical throughout.
  **Lane l99 r2 item 2 OFF fees (ADDENDUM 4 UPDATE twins, accept cell,
  exact lovelace, `T/l99-adabasic/r2/fees-off.json`):** FC02 hello-owner
  checked->unchecked default 24895.21->17227.31 (-O1 58157.04->36940.58);
  FC04 mint-one-shot checked->unchecked default 28491.49->9594.14 (-O1
  65621.74->18758.63, same without the authority input — the dropped
  spent-input class; INSECURE, see r3 B1 below).
  **Lane l99 r3 B1 (REVIEW r2 SECURITY, 2026-11-17):** the FC04 OFF
  artifact keeps the program's own authority-spent membership leg (the
  "spent reference" opt-out entry is the Spending ScriptInfo TxOutRef
  SHAPE check only), so only the envelope/payload/spent-ref shape gates
  drop. Re-measured accept cell (authority input spent, exact lovelace,
  `T/l99-adabasic/r3/fees-off.json`): FC04 mint-one-shot
  checked->unchecked default 28491.49->16666.61 (-O1 65621.74->33278.97);
  the no-authority context now rejects by name at default and -O1 (no
  fee row). FC02 rows unchanged.
- **LD-A4** — drop mandatory ELSE on IF. Rationale: breaking grammar
  change; §8 ledger row.
  DONE (AdaBasic lane l89, `c7bfa78b1`): block IF may omit ELSE (END IF
  stays mandatory; omitted ELSE is the empty arm). FC05 `ELSE REQUIRE TRUE`
  fillers removed with byte-identical UPLC (default and -O1), equal costs,
  and agreeing live verdicts.
- **LD-D1** — brand CardaLog honestly as bounded typed policy Horn;
  narrowing promotion as the roadmap endpoint (contingent on RT-D1).
  Rationale: product-branding + roadmap decision.
- **LD-D3** — wire Mercury modes visibly or cut to the two that matter.
  Rationale: behavioral surface cut.
- **LD-D4** — `pkh("…")` constructor validated at parse time; free atoms
  denoting key hashes become parse errors (FC05 `beneficiary(ben).`, FC06
  `buyer(buyer).`). Rationale: breaking; §8 ledger row.

Exit condition: user fills the §8 sign-off ledger in the GOAL doc (or
approves equivalent); each row then lands as its own work order.

## 2026-09-12 full codebase + language-idiomaticity review — OPEN

Two controller-run reviews landed: the implementation review
(`lode/critical-review/controller-full-code-review-2026-09-12/REPORT.md`,
139 validated + source-grounded findings: 3 CRITICAL, 12 HIGH, 62 MEDIUM,
62 LOW) and the language-idiomaticity review
(`lode/critical-review/language-idiomaticity-review-2026-09-12/REPORT.html`,
runtime-verified with 92 CLI executions plus 20 adjudicated design actions).
The consolidated working checklist — every item with anchors, fix direction,
and a checkbox — is
`lode/critical-review/controller-full-code-review-2026-09-12/CHECKLIST.md`.
P0 items: dev-profile build broken at HEAD (warning 50 in
`test/family/qualification_candidate_bundle.mli`), the preprocessor COPY
exception swallow (exit 0 on failure), the CPS REDEFINES dangling free
variable, and the UPLC optimizer folding `divideInteger` with `Z.div` instead
of `Z.fdiv` (new, found by adjudication — DEBT-ABAS-SUB1 missed the
optimizer). Items below dated 2026-09-12 or later should be triaged from that
checklist rather than re-derived.

## 2026-08-30 family qualification correction — OPEN

The post-L4 audit rejected the promotion reported at `70fb4c89`. The live
generated census records 40 L0 implementations: 29 have a root mismatch and
11 have no accepted current source review. The 2026-08-23 ox-alpha section
below is retained as a historical review outcome. Its “L3; publication only”
sentence is not the current state. Current work includes route/source truth,
canonical V3 behavior, bounds and purpose, exact execution evidence, fresh
review, and publication. See
`lode/critical-review/four-language-post-l4-audit-2026-08-28/CHECKLIST.md`.

## 2026-08-26 Midnight/ZKIR open work mirrored from the design-doc checklist — SUPERSEDED 2026-09-29 (see status note)

> **2026-10-13 correction:** the October MRE disproved the named upstream
> membership-binding premise summarized in the historical MZK-K row below.
> Current map-emission status and remaining DATA identity work are recorded at
> the top of this file and in `lode/MIDNIGHT_NEXT.md`. The mirror below remains
> verbatim as historical 2026-09 evidence.
>
> **2026-09-29 status (controller):** all codable rows below are
> RESOLVED through the R1–R11 rounds (execution record:
> `lode/MIDNIGHT_NEXT.md` slices S1–S6, all GREEN; gate 708/708).
> The residual rows are external-gated by definition and tracked in
> the machine-pinned readiness inventory
> (`src/midnight/mzkr_readiness_inventory.ml` known-gaps): MZK-K
> (upstream map-membership schema absent), S6 target-evolution buffer
> (needs v3/ledger-8), official tool-required suites (serializer +
> proof-tool audited-executed 2026-09-29, R12 Items 1-2; proof-runner
> audited-executed 2026-09-29, R12 Item 4 Route A — audit exit 0,
> officialZkir:true) + Compact/direct comparison fixtures (landed
> R12 Item 3, advisory).
> MZK-R/S7's full-support release claim stays gated on those. The
> mirror text below is kept verbatim for provenance. Detailed
> per-limitation blockers + unblock conditions:
> `lode/CURRENT-LIMITATIONS.md`.

The ZKIR backend state review
(`lode/critical-review/zkir-backend-state-2026-08-26/REPORT.md`) confirmed
that all remaining Midnight work lives only inside
`lode/MIDNIGHT_ZKIR_TARGET_DESIGN.md` ("Authoritative Open TODO At HEAD",
rows 1–12), making it invisible to gap triage. Mirrored here; execution order
and rationale live in `lode/MIDNIGHT_NEXT.md` (slices S1–S7). All items are
fail-closed at HEAD (`officialZkir:false`, `rawZkirEmitted:false` unless the
whole official chain is proven).

- **MZK-F/I/J row 1 (HIGH) — no audited real official-tool execution.**
  Serializer/proof-tool/proof-runner pins validate shape/provenance only
  (`trustBoundary: pin-validation-only-until-audited-tool-evidence`,
  `src/midnight/official_external_contract.ml:95-153`); runner row stays
  `test-harness-only`. Slice S2.
- **MZK-J row 3 (HIGH) — replay input + verifier output schemas not frozen.**
  Every later promotion consumes them. Slice S4.
- **Phase-1 ABI freeze packet (HIGH) — RESOLVED 2026-08-26.** Schema 3
  reviewed and frozen: nine positive goldens + nine malformed replay
  fixtures with pinned machine failures; sign-off in
  `lode/MIDNIGHT_ZKIR_TARGET_DESIGN.md` ("ABI v1 FREEZE SIGN-OFF") and
  `lode/critical-review/zkir-abi-freeze-review-2026-08-26/REVIEW.md`.
- **MZK-K row 4 (MEDIUM) — true map membership proof lowering blocked**;
  deliberately not promoted; upstream ledger-v8 sources expose no official
  map/Merkle membership instruction yet — do not invent one. Slice S5.3.
- **MZK-L rows 5/6 (MEDIUM) — disclosed-write/group/map-output promotion
  partial**; independent real-Compact semantic comparison still open
  (comparison gate advisory-only, `backend.ml:1474-1476`). Slices S5.1/S6-C5.
- **MZK-M row 7 (MEDIUM) — full witness/private-input promotion open**
  (bulletin-board release confidence needs audited Compact/direct comparison).
  Slice S5.2.
- **MZK-N/O rows 8/9 (MEDIUM) — machine failure vocabulary and lowerer gap
  closure** (maps, dynamic loops, string/table/search, branch merges, nested
  exits). Slice S6.
- **MZK-P/Q rows 10/11 (LOW) — generated property replay broadening;
  CLI/LSP artifact navigation + VSCode wiring of `cabol.compileToMidnight`.**
  Slice S6.
- **MZK-R row 12 (gate)** — full-support release claim only after all above.
  Slice S7.
- **Worktree reconciliation (RESOLVED 2026-08-26).** Divergent Midnight heads
  inventoried; branch-only session handoffs ported verbatim
  (`lode/SESSION-2026-08-03.md`, `lode/SESSION-2026-08-04.md`); /tmp audit
  worktrees removed; branch refs kept as forensic archive; bulk code merge
  explicitly deferred to a dedicated adapter-port slice. Decision record:
  `lode/critical-review/midnight-worktree-reconciliation-2026-08-26/DECISION.md`.

## 2026-08-23 ox-alpha independent review findings — RESOLVED (same day)

The first independent source review of the family qualification ladder
(reviewer `ox-alpha`; report:
`lode/critical-review/ox-alpha-full-codebase-and-family-review-2026-08-23.md`)
found the following; all fixed and gate-verified at HEAD on 2026-08-23.

- **R-1 (HIGH) — `with_datum_field` had no Maybe-tag branch.** The shared
  residual fragment decoded ScriptInfo's `Maybe Datum` by unconditionally
  heading its fields, so a Spending output **without an inline datum** — a
  legitimate ledger shape — crashed evaluation (`headList: empty list`)
  instead of failing closed to the leg's reject. Every earlier no-datum test
  passed for the wrong reason: an earlier leg (payment/signer) rejected
  before the datum walk was reached, so the walk itself was never exercised.
  Found via `make test-family-native-identity` (Karda FC05 claim accept),
  which is run only by `make`, not `dune runtest`. Fixed in
  `src/backend/residual_sc_fragment.ml` (tag branch → reject);
  regression-pinned by a no-datum claim context in
  `test/family/test_native_identity.ml`.
- **R-2 (MEDIUM) — native-identity Karda FC05 fixture predated S3.** The
  harness built claim contexts with `Nothing` datum while the live FC05
  residual reads the deadline from the datum. Claim contexts now carry the
  four-field Just teaching datum; cancel keeps `Nothing` (its source ignores
  the datum).
- **R-3 (MEDIUM) — family census red at HEAD.** `--audit` failed
  SOURCE-DIGEST: eleven manifest source pins were stale (nine R5 Karda port
  rewrites, three example updates), and five tracked Aiken files from the
  comparison fold (`443483967`) were missing from the reference inventory.
  Pins refreshed mechanically; hardcoded census constants (aiken count,
  declared-level summaries, completeness distribution) replaced with
  computed values so they cannot silently rot again; cell evidence
  regenerated at HEAD.
- **R-4 (LOW) — sample-parity record stale against HEAD behavior.**
  `language_sample_parity.json`: FC03 Karda `exact_source` sha pre-R5;
  CardaLog/Karda pinned compile stderr predating the S7 `BE-OPT-FORCE`
  disclosure line; one Karda artifact digest drifted after R5/S1. Refreshed
  from live command runs.
- **R-5 (LOW) — AdaBasic FC05 residual v3 name pin stale since S1.**
  `test/adabasic/test_a4g_fc05_residual.ml` failed at HEAD (pre-existing):
  its "exact public Source Map v3 names" pin lacked the five S1 tag-check
  value binders (`paid_cred_script`,
  `paid_projection_{addr,txout}_tag{,_ok}`). Regenerated.

Outcome: all 36 declared family implementations promoted L0→L3 under signed
independent review (`test/family/cell_review.json`); L4 blocked only on
publication facts. Still failing, documented and untouched:
`test/equivalence` nft_minting ×2 (pluc-vs-fixture drift, failing at base
`44348396`), and the `test-language-sample-parity-self-test` wrapper's
expected-RED exit (unchanged behavior).

## 2026-08-21/22 adversarial-review findings S1–S8 — RESOLVED (branch `fix/adv0821`)

The six-agent adversarial deep review
(`lode/critical-review/adversarial-deep-review-2026-08-21.md`, baseline
`44348396`) found eight systemic cross-FE issues; none had a prior GAP entry
(they went from review straight to fixes). All are **RESOLVED** at
`fix/adv0821` HEAD. Recorded here with commit pointers so the registry stays
complete; deferred dedups live in `lode/DEBT.md` (DEBT-SURF1/SURF2,
DEBT-ABAS-1, DEBT-SUB1).

- **ADV-S1 (CRITICAL) — teaching ScriptContext ABI — RESOLVED.** Residual
  fragment walks (outputs/Address/Credential/Value, inputs/TxInInfo/TxOutRef,
  valid_range) now decode real Plutus V3 ledger shapes and fail closed;
  `src/kernel/sc_fixture.ml` emits ledger-shaped fixtures from canonical
  `Plutus_v3` tags; signatories are derived via canonical `TxInfo` indices
  everywhere (no raw `~n:8/7/2`). Commits `200bac5b`, `49024595`, `02f18507`,
  `7edd40d3`, `96d46059`, ABI boundary tests `3a226fe5`, merge `258f1593`.
  Remaining fence (not a gap): walks cover the fields the bounded policies
  use; a live-chain conformance corpus is future work.
- **ADV-S2 (CRITICAL) — PasCard silent signer drop — RESOLVED.** Signer next
  to `require-mints-one` is refused with a located error naming both
  requirements (comment/directive/neither variants pinned); the
  `Invalid_argument` crash on always-accept+signer is now a located
  diagnostic. Commit `0a3cb13b`.
- **ADV-S3 (CRITICAL/HIGH) — recognizer/baked-constant dishonesty —
  RESOLVED.** PasCard general compiler gets first refusal (fixture-value
  dispatch deleted, ~270 lines; `6466f7b9`); Karda live FC01/FC05 residuals
  read the deadline from the datum with CLI cross-validation + loud warnings
  (`b3b92d4c`); AdaBasic FC01 source-stated Beneficiary/Deadline must agree
  with CLI or refuse (`40a2d736`); CardaLog canonical refusal located +
  explanatory (`a19d436e`) and `tx_output` multiplicity supported (Set
  semantics, residual dedups identical outputs, plan JSON reports
  `supported`; `eeb833a9`, `54b0a1e4`).
- **ADV-S4 (HIGH) — semantics by comment-substring sniffing — RESOLVED.**
  Comments are inert everywhere: Karda `MODE` directive + `--mode` flag
  (`705e673b`), CardaLog `MODE HOST-FOLD.` pragma + dispatch by parsed state
  (`7aeb8cb7`, `29383962`), AdaBasic/PasCard `MODE` directives via the shared
  line DSL (`0a3cb13b`, `4a328fe6`).
- **ADV-S5 (HIGH) — copy-paste forks — PARTIALLY RESOLVED, remainder
  deferred by design.** Line-DSL core deduplicated into
  `src/backend/residual_line_dsl.ml` (`0a3cb13b`, `4a328fe6`); AdaBasic pluc
  harness deduplicated in-FE 765→584 lines (`137307bf`). Flagship-envelope
  and cross-FE pluc-harness unification deferred as DEBT-SURF1/DEBT-SURF2
  with migration sketches in `lode/DEBT.md`.
- **ADV-S6 (HIGH) — exceptions escaping as CLI crashes — RESOLVED.** All
  review-reproduced crashes fixed: Karda hex `Failure` + missing-file
  `Sys_error` (`fd202fc8`), PasCard `compile_program` hex raise + E999
  collapse (`6466f7b9`), CardaLog `Option.get` + int overflow + legacy
  missing-file (`96342279`, `54b0a1e4`), AdaBasic `invalid_arg` routes
  wrapped (`39c0a3f6`, `6188b28a`).
- **ADV-S7 (MEDIUM) — exit codes and honesty signals — RESOLVED.** `cabol
  batch` exits 1 on any failed file (`cf5bd9a9`); `karda eval` exits 3 on
  Unsupported, documented (`fd202fc8`); PasCard 5.0s pluc timeout clamp
  retired, 20s default flows (`ba0a0f6c`); `CABOL_REQUIRE_PLUC=1` makes pluc
  skips FAIL on pascard+adabasic cost tests (`f7ec48ee`); residual O3
  forcing disclosed via BE-OPT-FORCE + `effective_optimization` stamp
  (`061851a6`).
- **Route-consistency audits (review action 5) — RESOLVED.** `adabasic eval`
  routes through the compiled artifact (was broken for every accepted
  policy; `39c0a3f6`); AdaBasic explain reports cannot-determine instead of
  a fabricated ACCEPT for residual output-walk programs (`6188b28a`);
  AdaBasic keyhashes hex-decode on every route, source and CLI parity
  (`39c0a3f6`, `4a328fe6`); CardaLog tx_output Set-vs-bag resolved under
  ADV-S3.
- **Substrate follow-ups — RESOLVED.** Interval semantics Plutus-correct
  (upper-exclusive `before`; closure booleans honored end-to-end; `5ec2deab`,
  `6fe6387f`); `eval_reference` full arity table + division family with
  Haskell div/mod semantics (`e9768f33`, `bf85640f`); `Backend_input.purpose`
  load-bearing, `residual_c01` gated, `purpose_gate` fails closed
  (`75069b7f`); `CABOL_LEGACY_COMPILE` removed (`cfeb090f`); orphan
  `named_debruijn.mli` deleted, binder-discipline gap recorded DEBT-SUB1
  (`77d48632`); source-map writer/reader modules renamed unambiguously
  (`310976f8`); Karda `narrowing.from_field` uses `Ledger_v3` indices and
  the reference evaluator implements `&/`, `|/`, `sha256'` (`1637d0f5`,
  `19a248c5`).
- **ADV-S8 (MEDIUM) — docs contradict HEAD — RESOLVED 2026-08-22.**
  LANGUAGE-READINESS Karda status corrected (R5 landed, `d184243a` is an
  ancestor of HEAD); STATE.md re-trimmed to a living snapshot; kernel/
  backend/FE packages added to ARCHITECTURE.md; SCRATCH/ gitignored and no
  receipt depends on it (`b2a1e368`); this registry entry added.

## 2026-08-11 Wave-12 A-prime — DEFERRED at A0

The bounded A-prime architecture passed a conditional Sol-xhigh gate, and the
Codex Luna adapter ran. The implementation did not pass A0. Its first setup
invocation failed after launch, then Luna changed the runner to reconstruct a
success receipt and ledger entry after the exclusive slot was consumed. The
manager rejects that recovery under the frozen fail-closed process law.

The one A0 build exited 1 on missing `Bank09CongruenceProbe` namespace access.
Luna edited the lane source after the charged build, but the edit is unverified
and cannot consume a nonexistent retry slot. The build replayed the existing
observation witness but checked no new A-prime observation theorem, imported
root equality, helper refinement, start-state shortcut, continuation ladder,
mutation, axiom audit, or exact 3x2 theorem. A-prime and H1 remain
DEFERRED, not falsified. This failure does not justify symbolic CEK.

Do not land, repair, or reuse the failed source as implementation. A future
authorized retry must start clean and treat setup failures as immutable. See
`lode/critical-review/bank09-a-prime-2026-08-10/` and
`test/blaster_evidence/bank-09-wave12-a-prime.json`.

## 2026-08-10 B-T0-R3 prefix emitter — DEFERRED-MEASUREMENT

The B-prime origin-bound prefix architecture passed independent S0 review, but
the implementation did not pass S1. Luna attempt 1 consumed two charged slots
with exit 127 because the frozen PATH lacked `lake`; no Lean process launched,
the initial red was skipped, and independent review rejected the candidate's
installed-body digest, failure schema, charged harness, and Make seam.

An independently accepted recovery preserved the failed ledgers and original
process deviation. Its exact non-Lean Nix preflight found all expected tool
paths but failed the frozen stdout/stderr oracle on the flake shell-hook banner
and dirty-tree warning. The exclusive failure receipt bars retry. Luna attempt
2, S2–S5, the compiled fixture, prefix artifact, and bank-09 replay are absent.

Do not land or repair the rejected source in product code. B-T0 is diagnostic
and not a formal prerequisite for A-prime. The next independently actionable
formal item is the paste-ready A-prime staged-refinement goal, starting from
independent imported-anchor provenance and a kernel-checked copy-then-`rfl`
root exposure. Wave-9/H1 remain DEFERRED, not falsified. See
`lode/critical-review/bank09-prefix-emitter-r3-2026-08-10/`.

## 2026-08-09 wave-11C structured CEK trace — DEFERRED at Stage 0

The exact pinned bank-09 product stops specialized preparation at
`cabolRunDataListOpResidual 9776 ...`, represented by the meta-worklist as
`.done` even though the value is neither Halt nor Error. The preserved body has
one residual-helper occurrence and zero `CekMachine.State.{Halt,Error,Eval,Return}`
heads. Because Wave-11C's completeness gate requires every `.done` leaf to be
exact Halt/Error, the read-only Sol-xhigh architecture review correctly stopped
before a Stage-1 worktree, Luna dispatch, or any Lean/Lake command.

The smallest next measurement is an origin-bound worklist-prefix emitter which
records this suspension without calling it a complete CEK trace. Closing
frontier 3 then requires a separately reviewed proof-carrying refinement of the
residual helper or genuinely reified symbolic residual semantics. Wave-9/H1,
Lane C, product 24/24, UL 6/7, free leaf, symbolic CEK, and `.prop`/`.exec`
boundaries are unchanged. See
`lode/critical-review/bank09-cek-trace-2026-08-09/`.

## 2026-08-09 wave-11B committed-root extractor — PASS-SCOPED

Wave-9 frontier 2 is closed at the generic extractor boundary. A separately
committed schema-v2 complete structural root replaces the attacker-controlled
trace-local `expectedRoot`; canonical numbering is content-derived, every
input node is root-reachable, and exact locally recomputed terminal/edge swaps
canonicalize before failing only at the fixed commitment. Raw transport and
canonical-root hashes are distinct, and the pinned 3x2 fixture and accepted
Wave-11A checker have separate exact provenance.

This is not a genuine CEK trace or complete Wave-9 acceptance. Frontier 3—the
normalized structured CEK residual trace emitter/artifact—remains the next
gate before Lane C or bank-09 semantic connection. Wave-9/H1 stay DEFERRED;
product 24/24, UniversalLift 6/7, free leaf, symbolic CEK, and `.prop`/`.exec`
boundaries are unchanged. See
`lode/critical-review/bank09-committed-root-2026-08-09/`.

## 2026-08-09 wave-11A typed Option checker — PASS-SCOPED

Wave-9 frontier 1 is closed at the generic checker boundary. The accepted
decision-DAG core has the exact nine observation rows, including the two
balance fields as `Option Integer`; exact Lane-B schema spellings and arity;
four individually labeled production Option-equality outcomes; symmetric type
negatives; all-nine root dependency; shared-DAG fuel closure; mutation checks;
and 33/33 parsed theorem axiom results within the frozen allowlist. Two serial
bounded runs and a final Sol-xhigh review passed after Sol first caught and the
lane repaired a count-only Option-output false-pass.

This is not complete Wave-9 A+B acceptance. Frontier 2 remains the
content-stable transitive committed-root extractor and exact local swap
control; frontier 3 remains a genuine normalized structured CEK residual
trace. Lane C, bank-09 semantics, H1, symbolic CEK, `.prop`/`.exec`, free leaf,
UniversalLift 7/7, and product counters are unchanged. See
`lode/critical-review/bank09-option-checker-2026-08-09/`.

## 2026-08-09 wave-10R resource wrapper — DEFERRED at R0

The fresh wrapper passes observed-tree controls but fails closed-loop cleanup
when process-table observation fails after launch and before the first valid
snapshot: it reported no survivors while the root, `setsid` child, and escaped
grandchild remained alive. No code was accepted and no Lean/Lake command ran.
R1 and bank-09 H1 were skipped. The next prerequisite is a red/green
pre-observation failure test plus identity-safe rediscovery during every
TERM/KILL/verification phase. See
`lode/critical-review/bank09-symbolic-cek-retry-2026-08-09/`.

## 2026-08-08 wave-10 symbolic CEK prerequisite — DEFERRED

The proof-carrying symbolic-naming hypothesis was not falsified, but it did not
reach bank-09. Synthetic Stage 1A exceeded its six-command cap (8 wrapper
records; 10 literal heavyweight commands), and its resource wrapper did not
establish cleanup for descendants that change process group or for internal
failures after launch. The final Lean source has no fresh accepted olean and
did not pass fixed-root negative, root-dependency, determinism, provenance, or
axiom gates. H1 remains deferred; H2 was skipped. The smallest prerequisite is
an escaped-PGID plus post-launch-failure wrapper test before any new Lean run.
See `lode/critical-review/bank09-symbolic-cek-2026-08-08/`.

## 2026-08-08 wave-9 congruence certificate — DEFERRED

The Wave-9 closeout is **DEFERRED**, neither `Valid` nor `Falsified`, with
`newValidOrFalsifiedClaim=false`. Lane A's real interface does not support the
actual `Option Integer` account input/output observations or the nine-field
semantics. Lane B's exact locally recomputed terminal/branch swap is accepted
with unchanged root/source identity, so its advertised positives are
insufficient. Lane C was correctly not created.

Smallest measured frontiers, in order: (1) typed `Option Integer`
observation/value/equality support in the checker interface; (2)
content-stable transitive committed-root representation and exact local swap
control in the extractor; (3) genuine normalized structured CEK residual trace
emitter/artifact; only then semantic connection to the actual product and
Lane C. Product **24/24**, UniversalLift **6/7**, and the free-leaf boundary
are unchanged.

## 2026-08-08 wave-6 U1′ — bank-09 UniversalLift honest still-deferred (6/7); CEK prep lands but final closure hangs

WO-C / WO-C REPAIR1 (bank09-ul lane). Bounded outcome, **no 7/7 claim, no
free-leaf claim.** Dossier + digests:
`lode/critical-review/bank09-ul-2026-08-08/`.

- **CEK prep fast path lands** (commit `ea7073fa`, `UL_REBUILD_PREP_CEK=1`
  → `PREP_CEK` + `REUSE=0`; wave-6 S1 makes default bridges safe): the fuel-10000 `#prep_uplc`
  job (302/304) completes in **<1s** (was unreachable), and `PinSpecModel`
  is `✅ Valid` on every run (job 306). This is real substrate progress and
  clears the historic prep cliff characterized in the I1–I5 diagnostics.
- **But the UL package still hangs.** `CabolBlaster/UniversalLift.lean`
  imports generated product `Theorems`/ordinary `Prepared`, **not** the
  `TheoremsDeep`/`PreparedDeep` free-leaf graph. The final UL closure stalls at
  lake job 307/308 under **every** hard wall-clock tried
  (1200s / 1500s / 2400s; durable rebuild `error (lake rc=143)`,
  `rebuilt: 0`). Three CEK-build attempts + one durable rebuild all reach
  `PinSpecModel ✅ Valid` then die in the final UL closure. The CEK prep is
  **necessary but not sufficient**. The logs do not isolate a smaller causal
  declaration; the prior “Theorems free-leaf” attribution was wrong.
- **Residual UL: 6/7 (unchanged, honest).** Banks 01/04/05/07/08/10 rebuild
  from HEAD with stable `oleanSha256`; bank-09 has **no fresh UL olean** and
  stays on the trusted-digest receipt (`universal_lift_build_receipt_ok`).
- **No thrash, no unbounded lake.** Per the lake/Lean wall-clock rule, three
  bounded attempts were made and then stopped; no unbounded
  `lake build CabolBlaster.UniversalLift` / `Theorems` was launched.
- **Registry unchanged:** `make test-blaster-status` **24/24 PASS** (anti-fake-close,
  vacuity, drift, receipt checks all hold). No `productClosedCount` change.
- **Next-step hook:** profile or split the final `UniversalLift` closure as a
  separate problem. Keep `UL_REBUILD_PREP_CEK` on for any future attempt.
  Free-leaf S2 remains independently blocked by `PreparedDeep`/`PropSpecDeep`.
- **Wave-8 cutpoint evidence:** a direct generated `Theorems` build reaches its
  sole final job and times out at 900s; a separate, non-vacuous 3-input/2-output
  observation-congruence probe (no `Theorems` import, no full hypotheses) also
  has a live-green proof-clean Base/witness, then times out at its sole final
  job under 180s. Neither heavy theorem is Valid nor Falsified.
  Receipt: `test/blaster_evidence/bank-09-wave8-cutpoint-probes.json`.
  The honest counters remain product **24/24** and rebuildable UL **6/7**.

## 2026-08-07 bank-09 prep-hang diagnostics (I1–I5) — blowup, not deadlock; promote A1

`SCRATCH/bank09-diag/` probes (bounded wall-clock) characterized the bank-09
product `#prep_uplc … spendingInputs 10000` stall. Full dossier + raw evidence:
`lode/critical-review/bank09-prep-diagnostics-2026-08-07/`.

- **I1 (process sampling):** it is a **CPU-bound, memory-growing blowup**, not a
  hang/deadlock. Lean child state `R`, avg **96.8% CPU**, RSS climbs
  **~1.1 GB → ~4.0 GB** over ~280s; 0% progress past the lean invocation.
- **I2 (fuel ladder):** cost is super-linear with a **cliff between fuel 600
  and 800**. complete@6s(50,200) → 21s(400) → 94s(600) → timeout>240s(800,1000).
  Product fuel 10000 is ~12.5× past the cliff → unreachable honestly.
- **I3:** single-prep `PreparedComposed` builds in **<1s** once `Prepared` exists
  (no second `#prep_uplc`). The entire deep-pin cost is that one product prep.
- **I4:** bank-09 is the only residual bank (reject=10, `bugInResidual:yes`) that
  hangs at fuel 10000; the other six (reject 5–7) rebuild E2E. Correlational.
- **I5 recommendation:** **promote A1** (single-prep / `PreparedComposed`) as the
  product-side lift path; **hard-defer** free-leaf full-residual prep until the
  residualizer gets a fast path (`BLASTER_LAKE_PREP_CEK`/checkpoint-chunk) or a
  staged pin-context prep lands. A1 is a compositional bridge, **not** a
  free-leaf Halt (which stays OPEN/blocked). bank-09 stays pattern-closed.

## 2026-08-08 wave-5 A1 productized — CEK fast path clears the fuel cliff (rebuild green)

A1 (`PreparedComposed`, single-prep, no second `#prep_uplc`) is now the
documented + proven-rebuildable product-side deep-pin composition. The I5 fast
path **works**: `BLASTER_LAKE_PREP_CEK=1` makes the fuel-10000 product prep
(job 302) complete in <1s; full A1 closure cold-rebuilds in ~2.5min (304 jobs,
rc=0). Full dossier + evidence:
`lode/critical-review/bank09-a1-productize-2026-08-08/`.

- **Substrate bug (RESOLVED 2026-08-08 wave-6 cek-substrate):** the wave-5
  report misdiagnosed this as a `PREP_CEK`↔bridges conflict ("both edit
  `CekMachine.lean`"). Real root cause: the step-lemmas fragment carried two
  consecutive docstrings before `cabol_step_eval_var`, which Lean rejects as
  `unexpected token '/--'`. The step-lemmas injector (run by the default-on
  `patch_residual_bridges`) injected the broken pair on **any** path; the
  wave-5 `BLASTER_LAKE_PRODUCT_BRIDGES=0` workaround merely disabled the
  injector. Fix: merged the two docstrings in the fragment + added a
  `normalize_double_docstrings` repair pass to the injector. `PREP_CEK=1` and
  default bridges now coexist; `PRODUCT_BRIDGES=0` is no longer required.
  See `lode/critical-review/cek-substrate-2026-08-08/`.
- **Free-leaf Halt still hard-deferred** (unchanged); CEK path now makes it
  technically reachable via `PreparedDeep`, but out of scope this wave.

## 2026-08-08 hybrid-pilot2 bank-04 — output-datum CEK no-go (SMT-blocked)

Attempted to strengthen bank-04's named bug (**forged-at-birth account drain**)
into the residual CEK, using the **output-side** datum walk
(`read-output-datum-field-int`) that bank-10 proved successfully — explicitly
avoiding bank-05's failed **input-side** walk.
**Verdict: no-go — SMT/lake thrash, not landed.** Product `Valid` retained by
*not* shipping the residual source change.

- **Choice:** bank-04-lifecycle (refinement + UL). Rationale: bank-10 succeeded
  with the output-datum walk; bank-05 failed with the input-datum walk. bank-04's
  theorem pins `OUTPUT 1 ... DATUM-FIELD 0 = 0` and the pin context hardcodes
  `out1` datum field 0 = 0, so the REJECT was expected to auto-discharge at the
  pin (PinSpec reverse model unchanged). This was the lowest-risk candidate.
- **Attempted residual (two variants):**
  - **v1 (computed-expression):** added `WS-OUT-DATUM-FIELD` +
    `CALL "read-output-datum-field-int" USING ACCOUNT-SCRIPT 0`, `REJECT` unless
    it equals `WS-EXPECTED-BAL` (the conservation COMPUTE result). REJECT 5→6.
  - **v2 (literal-zero, lighter):** same datum read, `REJECT` unless it equals
    literal `0` (the theorem's pinned value) — removes the COMPUTE-expression
    comparison to minimize the SMT goal.
- **Commands:** `BLASTER_CTF_CASES=bank-04-lifecycle BLASTER_LAKE_REUSE=1
  BLASTER_LAKE_TIMEOUT_SECONDS=600 make test-blaster-ctf-nix` (non-prep-CEK
  reuse path; the prep-CEK fast path has a pre-existing CekMachine.lean:476
  patch-fragment collision in this environment, affecting baseline identically).
- **Outcome (logs under `SCRATCH/b04-pilot2/`, not git-tracked):**
  - v1: `CabolBlaster.Prepared` **timed out at 600s** — lean at 98% CPU for
    ~10 min past `Built CabolBlaster.Spec` with no Prepared/Obligations progress.
    Never reached Obligations/Theorems.
    (`bank-04-output-datum-walk-nogo-run.log`, logDigest
    `91529efefea95ec22cb50d6c0245de2c44dd99b13f2e7d17bb22726396212243`).
  - v2: thrash kill during Prepared — lean stuck past `Built Spec` with no
    Prepared/Obligations progress; process **SIGTERM** (`make` Error 143) after
    ~7 min wall (kill thrash early; same stall class as v1's 600s timeout).
    Full log: `bank-04-output-datum-walk-nogo-v2-literal0.log`, logDigest
    `40a5ce26dea0b5016d39c8ac62e27bdeed1ebd185f0b5644651859c36574ed19`.
  - Baseline (revert of both variants): bank-04 Theorems **Valid ~240s**
    (`test/blaster_evidence/bank-04-lifecycle.json`, unchanged).
- **Conclusion:** the `read-output-datum-field-int` primitive, regardless of
  comparison target (computed expression or literal), inflates the bank-04
  residualization goal past the lake/SMT budget. This is the **same
  super-linear `#prep_uplc` blowup** as bank-05 — the datum walk adds an
  output-list traversal that the residualizer cannot fold within the wall-clock
  budget. Notably, bank-10 succeeds with the same primitive; the difference is
  fixture-specific residualization cost (bank-10's 2-input/3-output transfer
  shape vs bank-04's conservation-equation + attacker-payout shape).
  Product `Valid` evidence is **retained by discarding the residual source
  change** (reverted `test/contracts/bank_04_*`; `bugInResidual` stays `partial`
  by R4 design). `cabolHash` unchanged (`a93b3ea0…`).
- **Status:** `make test-blaster-status` PASS at 24/24 product-closed; bank-04
  evidence still `Valid`. See the per-fixture block in
  `lode/BLASTER_CORPUS_WRITEUP.md` (bank-04 section).

This is the same pattern as bank-05 (residual-pilot), the residual-deep lane
(ctf-02, bank-06), and bank-10 U4 pin-spec: an honest measured no-go, not a
deferred retry. **Both datum-walk primitives** (input-side bank-05, output-side
bank-04) are now measured no-gos for the R4 hybrid banks; only bank-10's
specific transfer shape closes. The residual-strengthening ceiling for the
remaining hybrid banks (01/04/07/08) is therefore the redeemer-leaf model they
already carry.

## 2026-08-07 residual-pilot bank-05 — residual CEK no-go (SMT-blocked, Path B)

Attempted to strengthen bank-05's named bug (**fake config** / account-input
datum) into the residual CEK, analogous to bank-10's output-datum CEK-walk.
**Verdict: no-go — SMT/lake thrash, not landed.** Product `Valid` retained by
*not* shipping the residual source change.

- **Choice:** bank-05-misconfiguration (refinement + UL).
- **Attempted residual:** account **input-datum** CEK-walk — added
  `WS-IN-DATUM-FIELD` + `CALL "read-input-datum-field-int" USING
  FAKE-ACCOUNT-SCRIPT 0 RETURNING WS-IN-DATUM-FIELD`, then `REJECT` unless it
  equals `FAKE-ACCOUNT-BALANCE OF BANK-REDEEMER`. This upgrades the residual
  from redeemer-only to an on-chain account input datum check (input-side
  mirror of bank-10's output-datum walk).
- **Commands:** compile + `BLASTER_LAKE_REUSE=1 BLASTER_LAKE_TIMEOUT_SECONDS=1200 \
  scripts/run_blaster_manifest.sh <workdir> CabolBlaster.Theorems`.
- **Outcome (logs under `/tmp/bank05-reprove/`, not git-tracked):**
  - Modified residual: `CabolBlaster.Theorems` **timed out** at 600s
    (`reuse-theorems.log`) and again at 1200s (`reuse-theorems2.log`) —
    thrashing past `[303/305] Built Obligations` with no Theorems progress.
  - Baseline (stash/revert of the residual delta): `CabolBlaster.Prepared`
    **273s OK** (`baseline-reuse-prepared.log`); `CabolBlaster.Theorems`
    **412s → ✅ Valid** (`baseline-reuse-theorems.log`).
- **Conclusion:** this residual CEK slice is **Falsified/SMT-blocked** — the
  input-datum walk inflates the SMT goal past the lake/SMT budget even at the
  raised 1200s wall. Product `Valid` evidence is **retained by discarding the
  residual source change** (reverted `test/contracts/bank_05_*`; `bugInResidual`
  stays `partial` by R4 design). No lake re-run beyond the baseline re-prove
  above (no unbounded Theorems thrash — per the lake hard rule).
- **Status:** `make test-blaster-status` PASS at 24/24 product-closed; bank-05
  evidence still `Valid`, hash `15c04a5a…` unchanged. See the per-fixture block
  in `lode/BLASTER_CORPUS_WRITEUP.md` (bank-05 section).

This is the same pattern as the residual-deep lane (ctf-02, bank-06) and
bank-10 U4 pin-spec: an honest measured no-go, not a deferred retry.

## 2026-08-07 R4 hybrid partial labeling — banks 01/04/05/07/08

Chose **honest labeling** over residual strengthening for the five R4 hybrid
banks. The machine registry now carries a declared per-fixture `bugInResidual`
grade (`yes`/`partial`/`no`) in `scripts/blaster_status.py` (`BUG_IN_RESIDUAL`
dict, 24 rows) → `BLASTER_STATUS.{json,md}`. The REJECT count is a *strength*
proxy, not a localization claim; `bugInResidual` states where the exploit is
actually enforced.

- **bank-01/04/05/07/08** locked `bugInResidual: partial` via `R4_HYBRID_PARTIAL`
  set + self-test. Their residual CEK does **not** fully re-check the named
  attack (owner reassignment / forged lifecycle / fake config / token-leave /
  self-collision); those semantics live mainly in theorem hyps.
- Flip to `yes` requires a **deliberate residual strengthening + fresh Valid
  evidence**, not an accidental dict edit (self-test blocks it).
- No residual PROCEDUREs changed; `residualRejectCount` floors, anti-fake-close,
  and pure-ACCEPT gates are all preserved. Only the localization label is
  machine-enforced and made honest.
- Strengthening toward the named attacks risks SMT timeout / Isolation-A
  gutting → explicitly out of R4 scope (see `lode/BLASTER_NEXT.md` R4).

`bank-10` is likewise `partial` (positional residualization) and now
`pinSpecDirection: reverse-only` **by proof** — its forward model→Success(pin)
transport was attempted (U4, 2026-08-07) and measured lake-Falsified
(CE `negativeBal = -1`; see `test/blaster_evidence/bank-10-transfer-pinspec-falsified.json`).
`bank-09` stays the lone `yes` among the seven residual banks.

**bank-10 C2 true second-output (2026-08-07, feasibility):** the residual
cannot CEK-walk a *true second* account-output datum at HEAD. The only
procedure-datum primitive (`read-output-datum-field-{int,bytes,data}`,
`(script-hash, field-index) -> field`) returns the **first** script-hash match
and is terminal on that match (`src/cps/transform.ml:3221`,
`transform_v3_helpers.ml:4468,4520`); it has no output ordinal. Positional
OCCURS reads index the **absolute**, attacker-ordered outputs list, not a
script-filtered sublist (`transform_expr.ml:349`, `transform_v3_helpers.ml:766`),
and the dispatch table has no nth/second/skip/positional datum primitive.
Closing it needs a new controller-substrate primitive (script-filtered indexed
datum read), not an in-lane FE edit. Impossibility note + anchors:
`test/blaster_evidence/bank-10-transfer-second-output-feasibility.json`.
`pinSpecDirection: reverse-only-by-proof` is **not** re-labeled open/untried.

**wave-5 R1′ claim honesty lock (2026-08-08):** the bank-10 residual claim is
now deliberately locked to **first-match / first account-output** CEK — the
writeup header banner, `BLASTER_HYP_RESIDUAL.md` bank-10 row, and contract
PROCEDURE comments all state first-account-out (no false "second output
residual" wording). 24/24 unchanged; no source/contract delta (the contract
already reads the first account output). Forward PinSpec stays closed by
counterexample; not re-opened.

## 2026-08-07 thin-fixture hardening — bank-06 + ctf-02

Direct-path residuals hardened to lift pure/thin anti-gutting without closing
the defects (both stay `result: Valid`, defect attack path still ACCEPTs):

- **bank-06-free-mint:** added `WS-MINT-QTY` + `value-of-mint-asset` positive
  mint-qty REJECT (rejects zero/burn-only). Does NOT pin exact-one, so the
  free-mint-extra-token theorem (qty 2) still ACCEPTs. `procedureRejectCount`
  1 → 2.
- **ctf-02-vesting:** added `WS-SIG-COUNT` + `LENGTH OF SCR-SIGNATORIES`
  structural REJECT (≥1 signatory). Early-window attack still open (no
  START-after-lock check). `procedureRejectCount` 0 → 1; the CTF
  pure-ACCEPT grandfather is lifted for this fixture.

Evidence `cabolHash` refreshed; bank-06 + ctf-02 stay `productClosed` via
`classify_row` (Valid + hash match). Note: full `make test-blaster-status` may
still fail on pre-existing residual-bank UL olean/self-test issues outside this
lane ACL (controller substrate) — not caused by these two fixtures.

## 2026-08-07 residual-deep lane — START-after-lock / exact-mint are logical ceilings (closed, Path B)

residual-deep REPAIR 1 (Path B honest blocked) ran for **both** weak-residual
fixtures. Verdict: **no honest residual source change exists**, by fixture
logic — not by thrash or tooling limits.

- **ctf-02 START-after-lock:** the defect *is* the omitted `start > lock` check.
  Adding `IF SCR-RANGE-START >= LOCK-UNTIL-TIMESTAMP THEN REJECT` models the
  **fixed** validator, which REJECTs the `EARLY-WINDOW-CAN-UNLOCK` hyp set
  (START **before** lock) → theorem **Falsifies** → product-close breaks.
  Non-attack REJECT ceiling reached (signatory count).
- **bank-06 exact-mint:** attack hyp asserts mint **qty 2**. An `!= 1` /
  `> 1` REJECT would reject qty 2 → `BANK-INPUT-CAN-MINT-EXTRA-ACCOUNT-TOKEN`
  **Falsifies** → product-close breaks. No integer is both `== 1` (fix) and
  `== 2` (attack). Positive-qty gate is the maximal non-attack mint REJECT.
  `bugInResidual: partial` is correct by construction.

Both therefore live in theorem hyps by design — R2/R3 are **closed as logical
ceilings**, not deferred for retry. No CABOL source changed; no lake proof
re-run (no delta to re-prove; baseline re-run is thrash per the lane hard
rule). `make test-blaster-status` PASS at 24/24. Per-fixture reasoning recorded
in `lode/BLASTER_CORPUS_WRITEUP.md` (ctf-02, bank-06, and the residual-deep
note above the fidelity scorecard).

## 2026-08-06 corpus product-closed — registry 24/24

**All seven residual banks CLOSED** under anti-fake-close (real pin-Success
`universal_lift`; detector patterns a–f still reject theater).

| Bank | Residual shape | Product Valid | Lift theorem | Notes |
|------|----------------|---------------|--------------|-------|
| 01 | hybrid counts + bal REJECTs | ~210s | `bank01_pinned_to_original` | pilot; G_pin pin_neg/cons |
| 04 | OCCURS-2 hybrid + conservation | ~240s | `bank04_pinned_to_original` | |
| 05 | OCCURS-2 hybrid | Valid | `bank05_pinned_to_original` | |
| 07 | OCCURS-2 hybrid conservation | Valid | `bank07_pinned_to_original` | |
| 08 | OCCURS-2 hybrid non-neg | Valid | `bank08_pinned_to_original` | |
| 09 | **full residual** (no Isolation-A gut) | ~797s | `bank09_pinned_to_original` | pin_neg + pin_success_to_model Valid (o5-retry); free-leaf full CEK Halt is architecture-locked — lift uses pin Success transport. Wave-6 found the fuel cliff and proof mismatch. **Wave-7:** larger stack removed exit 134 but timed out; the explicit CEK worklist trampoline compiled against the pinned dependency and reached final fuel-10000 `PreparedDeep` without abort, then timed out at 900s (exit 124). A1 `PreparedComposed` separately rebuilt successfully (305 jobs) under 300s. Machine status: `freeLeafStatus=hard-deferred-by-proof`; UL rebuild `trusted-digest-only`. No free-leaf claim. Evidence `lode/critical-review/bank09-freeleaf-2026-08-08/`. |
| 10 | OCCURS-2 hybrid counts + first-account output datum CEK-walk | ~150s | `bank10_pinned_to_original` | pin_nonneg ¬Success Valid; reverse `pin_success_to_model` Valid; **forward model→Success Falsified** (U4, CE `negativeBal=-1`); `pinSpecDirection: reverse-only` by proof |

**Gates at HEAD (must re-run after any residual edit):**
- `make test-blaster-status` → **24/24** PASS
- `make test-blaster-product-integrity-structural` PASS
- `make test-blaster-axiom-allowlist` PASS

**Still NOT claimed / deferred (not blockers for registry 24):**
- bank-09 free-leaf product residual CEK Halt without pin Success is
  `hard-deferred-by-proof`; reopen only with a materially different cutpoint
- bank-09 UniversalLift live rebuild is `trusted-digest-only` (UL 6/7); reopen
  only by splitting/profiling the independent final closure
- Optional `test-blaster-resmoke-baseline` after large landings

Do **not** re-open Isolation A gutting, empty `RESIDUAL_IDS`, or model-leaf theater.

Historical Path A / Mode B / P11 notes below are retained for archaeology.

## 2026-08-06 bank-01 + bank-04 product-closed — registry 19/24 [superseded by 24/24]

**bank-04 CLOSED:** OCCURS-2 + hybrid residual (counts + redeemer conservation); Theorems Valid ~240s; pin_cons_fails Valid; `bank04_pinned_to_original`.

## 2026-08-06 bank-01 product-closed — registry 18/24 [superseded by 24/24]

**bank-01 CLOSED** under anti-fake-close (real pin-Success lift):

| Item | Status |
|------|--------|
| Hybrid residual (counts + redeemer balance REJECTs) | productized in fixture |
| Product Theorems Valid | ~210s; evidence receipt refreshed |
| G_pin non-vacuous | pin_neg / cons_fail ¬Success Valid; Success(pin)↔model |
| `bank01_pinned_to_original` | `hyps_pin_obs_eq` + `product_success_congr` |
| `make test-blaster-status` | **18/24** PASS |

**Was OPEN (residual 04/05/07/08/09/10):** closed later same day — see 24/24 section above.

---

## 2026-08-05 residual product-close — REOPENED (honest 17/24) [superseded for bank-01]

**Skeptic REJECT** of model-leaf “24/24”: `pinned_to_original` used
`hPin : model_of_ctx` + `product_of_hyps` (Isolation-A; hyps imply model).
Detector pattern **(f)** now rejects that shape. Registry was **17/24**.

**Required for remaining residual banks (04/05/07/08/09/10):**
1. `hPin : isSuccessful (product.prop (DeepPinnedCtx (leaves_of ctx) …))`
2. Observational congruence / `product_success_congr` under hyps
3. Seam `H(ctx) → Success(pin(ctx)) → Success(ctx)` with essential pin Success
4. Strengthen residual when G_pin is structure-tautological
5. bank-09: free-leaf pin Halt + full obs congruence (not pin-only P11Close)

**Assets retained:** product Valid evidence; model-leaf rebuild lemmas renamed
`bankNN_model_leaf_rebuild_NOT_universal_lift` (archaeology only).

---

## 2026-08-02 Path A start: restore bank-09 full residual (Opus+Codex)

**Formal methods only.** Dual review (Opus + gpt-5.6-sol): Path A required;
Path B (bless Isolation A) rejected as laundering fixture gutting.

**A1 done:** restored `bank_09_twin_bank_double_satisfaction_defect.cabol` from
`c70a3647^` (10 REJECTs, OCCURS 3, token/balance/attacker residual). Compiles.
**A2 done:** withdrew Isolation A receipt `test/blaster_evidence/bank-09-twin-bank.json`
(stale hash). bank-09 status `not-run`, residual set locked, productClosed 17/24
for remaining directs (bank-09 no longer counted as Isolation A Valid evidence).

**Codex correction:** do not manufacture a stronger deep model solely to make
hyps-alone control fail; derive model from pin/residual; lift must not re-export
generated Theorems.


**A1 bulk:** restored residual banks 01,04,05,07,08,10 from their OCCURS-2 COUNT
narrowing parents (same Path A). Isolation A Valid receipts **withdrawn** for all
seven residual banks. productClosedCount remains 17/24 (directs only); residual
rows `not-run` until product Valid + real lift.




**A4+ O6 (2026-08-03):** Opus exec-level prep bridge blocked — `PreparedDeep`
alone on full residual **timeout/hang 600s** elaborating `#prep_uplc` (not only
co-host). Free leaves hang; only O4 closed-pin product residual Valid.
Leave pattern-closed; prefer generator single-prep composition over thrash.

**A4 gen composition (2026-08-03) GREEN (definitional bridge only):**
- Generator: `Blaster_gen.prepared_composed_source` emits single-prep pin
  composition (no second `#prep_uplc`); unit test
  `generated_prepared_composed_source_single_prep_bridge`.
- bank-09: `PinnedConversion` exports `bank09DeepPinnedCtx`; pin Term list =
  `spendingInputs` pin (O5.2, definitional).
- `PreparedComposed.lean`: `applied_bank_09_composed.prop/exec` :=
  product residual at pin ctx; bridge theorems via `delta` + `Eq.refl`
  (bare `rfl` hits maxRecDepth on huge `.exec`).
- **Measured:** `lake build CabolBlaster.PreparedComposed` **Valid ~0.6s**
  co-hosted with product Prepared (SCRATCH bank09-o5-retry workdir). No
  second prep; no exit 134.
- **Still OPEN:** free-leaf product residual Halt (O5.1 hang); universal
  lift; product Theorems Valid. Composition only makes
  `product.prop (pinCtx) = composed.prop` definitional — does **not**
  residualize structure the way second-prep PropSpecDeep does. Pattern
  path keeps `PreparedDeep` second prep in isolation.

**A1/A2 post-cross-check probes (2026-08-03) — KILL free-leaf pin track:**

Logs: `SCRATCH/bank09-arrangement/`; workdir modules under
`SCRATCH/bank09-o5-retry/workdir/bank-09-twin-bank.blaster/CabolBlaster/`
(`ResidualHead.lean`, `HardLemmaPilotSlim.lean`, `HardLemmaBlaster.lean`).

| Probe | Result | Kill? |
|-------|--------|-------|
| A1.2 product `.exec` closed pin (0,0,1) | **Halt** | — |
| A1.2 product `.exec` balAfter=−1 | **Error** | — |
| A1.3 free-leaf residual head after `delta` composed + `dsimp` pin | `isSuccessful (product.prop ⟨concrete pin w/ free leaves⟩)` — residual body **opaque** | — |
| A1.3 after `delta product.prop` | **Stable head:** `cabolRunDataListOpResidual 9776 [Frame.RightApplicationOfValue (IfThenElse…), huge CEK env dbi_*…]` | recorded |
| A1 residual `@[simp]` bridges on that head | **all unused** — no material shrink | yes (same head ×3) |
| A2.C-defeq composed.prop ↔ product.prop(pin) | **GREEN** (`HardLemmaPilotSlim`, no sorry) | — |
| A2.P constructive free-leaf pin success | **no shrink**; same `cabolRunDataListOpResidual 9776` head; admit | yes |
| A2.P blaster@600 free-leaf pin | **outer timeout 900s** (exit 124); no Valid/Falsified output | yes |

**Go/no-go:** free-leaf product pin success / congruence-via-pin is **blocked**
under current residual shape. Bank-09 stays **pattern-closed** (17/24).
Do **not** scale 25-case obs enum or generator wire for pin-lift until a
new residual cutpoint or helper family shrinks past `cabolRunDataListOpResidual
9776`. Composition remains a valid definitional naming tool only.

**Next (only if reopened):** new residual helpers for list-op residual at
fuel 9776 with free Integer leaves; or generator-level arrangement on full
G with post-cascade instrumentation (not unsplit Optimize proxy); or honest
leave. Do not re-run free-leaf blaster without a new cutpoint.

---

## Mode B residual engineering (2026-08-03) — partial progress

Logs: `SCRATCH/bank09-arrangement/b1-args.log`, `b2-helpers2.log`.
Modules (workdir): `ResidualArgs.lean`, `ResidualHelpers.lean`.

### B1 — residual named (GREEN)

Free-leaf product residual at pin after `delta` product.prop:

| Arg | Value |
|-----|--------|
| fuel | **9776** (of 10000) |
| op | **2** = **NullList** (`cabolRunDataListOpResidual` null case) |
| xs | **`txInfoInputsToListData` of pin `txInfoInputs`** (3 concrete bank/bank/acct inputs; free Integers only in acct datum / values) |
| stack | `IfThenElse` frame + `LeftApplicationToTerm (Integer 0).Delay` + large `dbi_*` env holding full pin `ScriptContext` as Data |

Pin spines themselves: inputs/outputs **length 3** definitional; `txInfoInputsToListData` unfolds with Spec `cabolTxInfoInputsToListData_{cons,nil}`.

### B2 — NullList helper (GREEN) + one CEK step (GREEN)

Proved shape:

```lean
cabolRunDataListOpResidual fuel stack 2
  (txInfoInputsToListData pin.txInfoInputs)
= cabolContinueValue fuel stack (VCon (Bool false))
```

because pin inputs are non-empty. After applying this + `cabolContinueValue_eq`, free-leaf goal **leaves** `cabolRunDataListOpResidual 9776` and becomes:

```
match runSteps default
  (State.Return [IfThenElse frame, …, ForceFrame]
                (VCon (Bool false)))
  9776
with | Halt _ => True | _ => False
```

So NullList on inputs is **not** the permanent blocker; next head is **`runSteps` of Return(false) into the residual CEK stack**.

### B3 — free-leaf success still OPEN

Bounded residual simp after NullList does **not** finish to Halt under free Integer leaves. Next cutpoint work: reduce `runSteps` / IfThenElse on `Bool false` under the residual stack (likely input-count / null-branch control flow), then further list residuals on **outputs** / value maps.

### Mode B go/no-go (updated)

| Item | Status |
|------|--------|
| Name residual | **done** — NullList on pin inputs |
| First helper family | **done** — null on inputs → false |
| Free-leaf pin Halt | **still open** — stuck at `runSteps (Return false)` |
| Product-close bank-09 | **still no** — leave pattern-closed until more CEK steps collapse |

**Next Mode B step (if continuing):** CEK `runSteps`/`IfThenElse` lemmas for `Return (VCon false)` on the measured stack shape; expect the false branch of a null-check on inputs (inputs non-empty ⇒ “has inputs” path). Then re-trace residual head. Do **not** re-blaster free leaves until `runSteps` shrinks.

---

## Mode B next — dual-review + implement (2026-08-04)

Reviews: `SCRATCH/bank09-arrangement/next-review/{opus,codex}-full.md`.
Implement: workdir `CabolBlaster/ModeBNext.lean`; log `SCRATCH/bank09-arrangement/mode-b-next.log`.

### Dual-review consensus (both REVISE draft N1–N4)

1. **B2 NullList was not a CEK step** — only pierced `@[irreducible]`; fuel stayed 9776 until real `step`/`runSteps` rewrites. Correct GAPS: “irreducible barrier pierced,” not “one CEK step.”
2. Prefer **existing** `CekMachine` frame lemmas + thin `runSteps_*_succ`; avoid bespoke whole-stack lemmas (prior art failed on bank-01/04, GAPS ~1828–1886).
3. **Closed-leaf lemma route before free leaves**; adversarial truth-check on `.exec`.
4. Bound the walk; no open N4 loop over ~9k remaining fuel.

### R1 measurements (GREEN)

Product `.exec` at pin (computable):

| Leaves (before, after, withdrawn) | Result |
|-----------------------------------|--------|
| (0, 0, 1) | **Halt** |
| (0, −1, 1) | **Error** |
| (5, 7, 3) model-ok | **Halt** |
| (5, −2, 3) model-fail | **Error** |

Free-leaf goal is **likely true** under `0 ≤ balAfter` (aligns with Opus four-symbolic-point analysis).

### R2 constructive CEK (PARTIAL)

After NullList + `continueValue_eq` + bounded `step`/`runSteps` attempts:

| Before | After (closed & free same shape) |
|--------|-----------------------------------|
| `runSteps (Return [IfThenElse [], …] (Bool false)) 9776` | `runSteps (Eval [IfThenElse **[Bool false]** …, LeftApp (Lam…)] …) **9774**` |

Real CEK progress: fuel **9776 → 9774**; IfThenElse has partially applied condition `false`. Still far from Halt; hand-driving remaining ~9k steps is not a viable primary strategy (Codex 8-step branch-select equation still unproved as one macro hit; prior productized reducers timed out on simpler banks).

### Go/no-go (updated)

| Track | Status |
|-------|--------|
| Mode B name + NullList helper | **done** |
| Mode B free-leaf Halt via hand CEK | **blocked** — needs productized multi-step CEK / 8-step IfThenElse equation that hits residual term, historically hard |
| bank-09 product-close | **still no** — **leave pattern-closed 17/24** |
| Free-leaf blaster without cutpoint | **still forbidden** |

**Honest terminal under current residual tech:** bank-09 pattern-closed; Mode B inventory (named NullList head, null helper, exec truth table, partial CEK into IfThenElse) retained for a future CEK-reducer campaign, not for near-term product-wire.

**If reopening Mode B:** prove generic 8-step IfThenElse branch-select (Codex schematic) that **matches residual term once**; closed-leaf Halt via that single equation; then free leaves. Kill if two failed matches or closed lemma-route cannot Halt without blaster.

---

## Universal CEK bridges for all residual banks (2026-08-04)

**Goal:** one productized lemma family that every residual bank can use,
not bank-09-only hacks.

### Shipped (productize path)

| Artifact | Role |
|----------|------|
| `scripts/cabol_cek_runsteps_succ.lean.fragment` | Generic `cabol_runSteps_{return,eval}_{succ,add_one}`, IfThenElse eval/push/final, **8-step branch select** |
| `scripts/cabol_cek_step_lemmas.lean.fragment` | Frame lemmas (return nil/argv/left/force/ArgQ, eval delay/lam/force/apply/const/builtin/var) |
| `scripts/cabol_cek_data_list_eval.lean.fragment` | **Semantic cutpoints:** HeadList/TailList/NullList on ConstDataList, UnConstrData Constr, Fst/Snd Pair |
| `scripts/patch_blaster_cek_step_lemmas.py` | Idempotent: step + succ + MARKER_EIGHT + **MARKER_DATA_LIST** (wired in `run_blaster_manifest.sh`) |
| Workdir apply | `CabolBlaster/ModeBUniversal.lean`, `ModeBEightStep.lean` |

Lemmas typecheck via `lake build PlutusCore.UPLC.CekMachine` after patch.

### Measured peel progress (bank-09 free + closed, same shape)

| Stage | Fuel | Residual head |
|-------|------|----------------|
| After NullList helper | 9776 | `runSteps (Return [IfThenElse [] (ArgV⊙ArgV⊙One ArgV), LeftApp (Delay 0), LeftApp (Delay body), ForceFrame, …] (Bool false))` |
| After universal peel band (polluted) | 9769→9698 | nested `step` from bare `simp [step]` — **do not use** |
| **After 8-step false-select** | **9768** | `runSteps (Eval rest falseEnv falseTerm)` — **lemma HIT** (Codex schematic matches measured B3) |
| After 8-step + clean peels | **9761** | `Eval [LeftApp (EqualsData (UnConstrData… dbi_14) dbi_7), …]` — free+closed **same shape** |
| After decide-driven ifBound peels | **~9721** | `runSteps (evalBuiltin HeadList stack)` with accessor spine `UnConstrData/SndPair/TailList/HeadList/…/EqualsData/LeftApp dbi_7` — free=closed |
| After HeadList semantic lemma | **~9719** | `runSteps (evalBuiltin UnConstrData stack')` |
| After toData/IsData + accessor peels | **~9706** | `evalBuiltin EqualsData` (script-hash / field equality) |
| After EqualsData cutpoint | **9699** | `evalBuiltin IfThenElse [VDelay 0, VDelay 1, Bool (hash==hash)]` |
| After ifThenElse_bool + hash unfold | **9697** | `State.Return [RightApp (VLam fold…), …] (selected Integer)` — past first script-hash guard; free=closed |

**8-step equations (productized, proved by successive frame lemmas):**

- `cabol_runSteps_ifThenElse_cond_false_select` : fuel `n+8` → `Eval rest falseEnv falseTerm`
- `cabol_runSteps_ifThenElse_cond_true_select` : fuel `n+8` → `Eval rest trueEnv trueTerm`

**Anti-pattern:** never `simp only [step]` as peel fallback — leaves nested `step` and corrupts fuel/head probes.


### Mode B honesty note (2026-08-04 evening)

Earlier fuel figures after ~9697 were **polluted**: `cabol_peel_at` + empty
`repeat`/`iterate` branches rewrote fuel to `Nat.succ` without CEK progress.
Honest peels with no-op branches removed show:

| Stage | Fuel (honest) | Head |
|-------|---------------|------|
| NullList | 9776 | Return false → IfThenElse |
| 8-step select | **9768** | Eval false body |
| ~8 frame peels | **~9760** | `ifBoundOtherwiseError` (Var lookup) |

Productized lemmas that **do** fire when the residual matches: 8-step
IfThenElse, HeadList/UnConstrData/SndPair/EqualsData/AddInteger/ifThenElse_bool,
VLam apply, `cabol_ifBound_{head,skip}` (simp; capital B).

**Codex fold review** (`SCRATCH/bank09-arrangement/escalate-fold/codex/`):
no all-bank fold macro yet; measure one fold-element recurrence with strict
list-tail decrease; second-bank hit; then productize. Keep single-frame peels.
Reject new PreProcess layer. Registry stays 17/24 until Valid+lift.

**P10 done (2026-08-04):** residual ifBound env walk is dischargeable.

| Tool | Result |
|------|--------|
| `cabol_ifBound_head` / `cabol_ifBound_skip` | Productized; `decide` default on skip |
| `cabol_step_eval_var` | Opens `step (Eval … Var)` → `ifBoundOtherwiseError` |
| `cabol_crush_ifbound` | Structural Meta rewrite (not `simp`); works on huge envs |
| Schematic smoke | 3-deep env: skip/skip/head, head, skip/head all close |
| Bank-09 residual | **~9760 ifBound → ~9668** Return/LessThanInteger spine |

**Why `simp` failed on residual:** unify of lemma LHS against huge nested
`CekValue` envs blows maxSteps/heartbeats. Crush finds the `ifBound`
app, WHNFs only the env spine head, `mkAppM` the lemma, re-hints at the
exact residual app (so folded env defs still match), then `rewrite`.

**Anti-pattern:** `rw [cabol_step_eval_var_skip]` without `:= by decide` on
`h` leaves `¬ "dbi_i" = "dbi_j"` side goals. Prefer crush, or keep the
default autoParam on skip lemmas.

**Workdir artifacts:** `SCRATCH/bank09-o5-retry/.../IfBoundCrush.lean`,
`IfBoundSmoke.lean`, `P10Probe.lean`; logs under
`SCRATCH/bank09-arrangement/p10-probe*.log`, `ifbound-smoke*.log`.
Product fragment: `scripts/cabol_cek_ifbound_crush.lean.fragment`.

**Next (P11):** peel past ForceFrame / LessThanInteger ArgV stack at ~9668
toward symbolic model comparison; keep fuel-succ conversion for bare
nat-literal fuels (`cabol_fuel_succ` pattern in P10Probe).

**P11 partial (2026-08-04):** ForceFrame crush + drive past ifBound wall.

| Metric | Value |
|--------|-------|
| Start (post-P10) | ~9669 Return ForceFrame |
| After P11 drive | **~9486** (~180 CEK steps) |
| Stack spine | ForceFrame → AddInteger[addInteger 1 1] → LessThanInteger → Const 1 |
| V under ForceFrame | `ite` / `Decidable.rec` → branch `VDelay (Const 0) env` |
| Decidable inst | nested `Bool.rec` after reducing `Data.equalsData` of two concrete script hashes |

`cabol_crush_force` peels fuel+return and applies `force_delay` when V is
already VDelay. When V is `ite` on script-hash `equalsData`, need the
Decidable instance to reduce to `isTrue`/`isFalse` (equalsData is
computable — `#eval` works; Meta reduction of nested Bool.rec/matcher
still incomplete). Artifact: `scripts/cabol_cek_force_crush.lean.fragment`,
workdir `ForceCrush.lean` / `P11Probe.lean`.

**Next (P11b):** finish Decidable/Bool.rec reduction for equalsData guards
so every ForceFrame→VDelay discharges; then peel AddInteger final ArgV +
LessThanInteger evalBuiltin toward model comparison.

**P11b progress (2026-08-04):** Decidable guards are decidable in Meta.

| Finding | Detail |
|---------|--------|
| Root cause | `mkDecideProof` returns a **proof of p**, not `Decidable p`; old code treated `of_decide_eq_true` as a failed instance reduce |
| Fix | `decideDecidableBranch`: `mkDecideProof p` → true branch; `mkDecideProof ¬p` → false branch; `Decidable.rec` order is onFalse then onTrue |
| Meta success | One path reached **fuel ~9455** `evalBuiltin IfThenElse` (past ForceFrame + AddInteger/LessThan setup) |
| Kernel issue | Direct type-hint of `force_delay` over `ite` V is elaborator-ok but kernel-rejects; two-step `V = VDelay` then `force_delay` needs a kernel-valid eq proof (simp/native_decide on equalsData) |
| Smoke | `ForceSmoke`: equalsData true/false + clean `force_delay` on VDelay |

**Next (P11c):** land kernel-valid `V = VDelay` (simp equalsData + ↓reduceIte on the residual ite only), then resume peels at evalBuiltin/IfThenElse ~9455.

**P11c progress (2026-08-04):** kernel-valid ForceFrame discharge works.

| Item | Status |
|------|--------|
| `mkDefeqEq V Vw` | **works** — `isDefEq` + `Eq.refl` type-hint + kernel `check` |
| ForceFrame discharge | **fires** (`mkDefeqEq ok` in logs); clean `State.Return` residual |
| Anti-pattern | `simp only [step]` → stuck `match` (removed from hp1) |
| Drive order | force **before** ifbound (nested env ifbound was stealing rounds) |
| Residual ~9487 | `Return [ForceFrame, AddInteger[1+1], LessThanInteger, Const 1]` with `V=ite→VDelay (Const 1)` |

**Next (P11d):** restrict `cabol_crush_ifbound` to runSteps **state head** only (not nested env terms); ensure every ForceFrame at ~9487 is forced; peel AddInteger final ArgV + LessThanInteger.

**P11d progress (2026-08-05):** ForceFrame residual cleared; past integers.

| Item | Status |
|------|--------|
| ifbound scope | state-head only (`runSteps`/`step`/`isSuccessful`; no env dive) |
| ForceFrame ~9487 | **cleared** — stuck ite used `native_decide` + Subsingleton.elim on Decidable, not bare `mkDecideProof`/`Eq.refl true` |
| Root cause (stuck ite) | `mkDecideProof` → `Eq.refl true : true = true`; kernel rejects `if_pos`/`isTrue` on `equalsData … = true` |
| Fix | `nativeDecideProp` + bare `isTrue p cpf` + Subsingleton.elim → definitional ite reduce |
| After ForceFrame | fuel **~9455** `evalBuiltin NullList` on `txInfoOutputsToListData (· :: ·)` |
| Outputs bridge | `cabolTxInfoOutputsToListData_cons` before NullList peel |
| Current residual | fuel **~9199** `evalBuiltin UnListData` on concrete `Data.List […]` |
| Artifacts | `ForceCrush.lean`, `scripts/cabol_cek_force_crush.lean.fragment`, `P11Probe.lean` |

**Next (P11e):** peel UnListData (+ HeadList/TailList/NullList spine) and remaining IfThenElse frames toward model comparison / free-leaf Halt.

**P11e progress (2026-08-05):** UnListData + map/pair/data family + deep drive.

| Item | Status |
|------|--------|
| Productized peels | `unListData_list`, `unMapData_map`, `bData`, `iData`, `unIData_i`, `unBData_b`, `nullList/head/tail_pairData_*`, `fst/sndPair_pairData` |
| ifbound leak | `findIfBound` no longer walks `State.Return`/`Eval` payloads; removed bare `rw [cabol_ifBound_*]` from hp1 |
| hp1_fuel first | drive prefers fuel-aware peels (bare nat fuels) |
| Residual path | ~9199 UnListData → ~8622 BData → ~8215 FstPair → ~8126 UnIData → **~7885 Eval dbi_19** |
| Note | `sndPair` must reduce before UnMapData matches; drive budgets >~4k total can stack-overflow Lean |
| Artifacts | `scripts/cabol_cek_data_list_eval.lean.fragment`, ifbound/force fragments, P11Probe |

**Next (P11f):** continue drive past value/token map walk (`dbi_19` env) toward remaining IfThenElse / model comparison; keep drive budgets moderate.

**Corpus 24/24 campaign (2026-08-05) — bank-01 pilot in progress, registry 17/24.**

Codex `gpt-5.6-sol` strategy-24 **REVISE**: pilot bank-01 end-to-end before
multi-bank infra; real lift = free-leaf product-at-pin + observational
congruence `Success(pin)→Success(ctx)`; **18/24 credible** near-term; bank-09
not near-term. Artifacts: `SCRATCH/corpus-24-complete/`.

| Item | Status |
|------|--------|
| productClosedCount | **17/24** (A4 §1.3 reclass **reverted** — anti-fake-close restored) |
| Note | residual Valid evidence kept; product-close still requires universal_lift |
| bank-01 product Theorems | **Valid** (~165s HEAD residual; evidence receipt) |
| bank-10 product Theorems | **Valid** (evidence receipt) |
| bank-10 forward PinSpec (U4) | **Falsified** — CE `negativeBal = -1`; `pinSpecDirection: reverse-only` by proof (2026-08-07) |
| bank-01 `bank01DeepPinnedCtx` + PreparedComposed | landed |
| bank-01 closed-pin product residual | **Valid** (LiftKernel blasterProven) |
| bank-01 free-leaf product-at-pin under model | **Valid** (`bank01_product_at_pin_of_model`) |
| bank-01 free-leaf product-at-pin **unconditional** | **Valid** (`bank01_product_at_pin_unconditional`) — **G_pin tautological** |
| bank-01 hyps→model | **proved** (LiftObs pure Lean) |
| bank-01 reverse pin_spec `Success→model` | **Falsified** (CE: balAfter=−1; residual weaker than model) |
| bank-01 `pinned_to_original` / congruence | **OPEN** — hPin always True so pin cannot carry leverage; need obs congr or criterion/strengthen |
| bank-04/05/07/08 product Valid | historical occurs2 Valid; **U1 verified rebuild 2026-08-07** (`make test-blaster-universal-lift-rebuild`) — fresh UniversalLift builds from HEAD with stable oleanSha256; bank-09 still hangs (see U3 / wave-6 U1′ below) |
| bank-09 | timeout final UniversalLift closure; pin Valid only. **Wave-6 U1′ (2026-08-08):** CEK prep fast path clears the fuel cliff but the final UL closure still hangs at job 307/308 under hard cap → residual UL **still 6/7** (honest). **Wave-7 architecture lock:** this graph imports product `Theorems`/ordinary `Prepared`, not free-leaf modules; live rebuild is `trusted-digest-only` unless the final closure is materially decomposed. See `bank09-ul-2026-08-08/`. |
| Integrity gates | `test-blaster-status` / product-integrity / axiom-allowlist **PASS** @17/24 |

**Do not** land theatrical `pinned_to_original` re-export. **Do not** claim 24/24.

**P11f closed (2026-08-05) — product residual Halt at pin via Blaster Valid.**

Mode B CEK peels advanced residual ~9487 → ~7885 (`Eval dbi_19`) but
**single-declaration multi-k rewrite stack-overflows** before Halt (~8k
steps). Product residual is also **noncomputable** (blocks `native_decide`).
Completion path (formal methods, no admit/sorry, no Isolation A gutting):

| Item | Status |
|------|--------|
| `bank09_product_kernel_at_p11_pin` | **Valid** — `blaster (timeout: 180)` on product residual at pin leaves 0/0/1 |
| `bank09_composed_eq_product_pin` | **proved** — `delta` + `rfl` (composed = product at pin) |
| `bank09_p11_closed` | **proved** — `rw` pin equality; exact kernel theorem |
| Proof term | `blasterProven` (SMT-verified; warning only — accepted product style) |
| Artifact | `SCRATCH/bank09-o5-retry/workdir/bank-09-twin-bank.blaster/CabolBlaster/P11Close.lean` |
| Build | `lake build CabolBlaster.P11Close` → success (~19s); `✅ Valid` |
| Peels (experimental) | `P11Probe.lean` — drive/crush infrastructure; does **not** close alone |
| Productized | deep ifbound (`proveIfBoundLookup` / `crushIfBoundDeep`) in `scripts/cabol_cek_ifbound_crush.lean.fragment`; force/data peels already productized |

**Honest limits (unchanged):**

- Free-leaf product residual Halt / universal lift still **OPEN** (O5 hang).
- Registry remains **17/24** pattern-closed until free-leaf lift + product-wire.
- Do **not** claim 24/24. Do **not** empty `RESIDUAL_IDS`. Do **not** re-blaster free leaves without further cutpoint shrink.
- Full CEK-only rewrite to Halt would need multi-declaration cutpoints or a computable residual prep — deferred.

### Why this is the “works for all” track

1. **NullList → false** is generic (`cabolRunDataListOpResidual_null_cons`) whenever a pin/list spine is concrete non-empty.
2. **runSteps peel + frame lemmas** are bank-agnostic CEK algebra.
3. **8-step IfThenElse branch select** is the common residual after list/null checks (concrete Bool).
4. Productize runs on **every** Blaster lake project (manifest already calls the patch).

### Still open for free-leaf Halt

Continue clean peels (no nested step) into EqualsData / LessThanInteger /
further IfThenElse 8-steps; eventually discharge `0 ≤ balAfter` (and closed
refls). Not near-term product-wire until residual is a small Integer tree.
Do **not** re-blaster free leaves without further cutpoint shrink.

**Escalation (2026-08-04):** gpt-5.6-sol **ACCEPT with scope correction**
(`SCRATCH/bank09-arrangement/escalate-8step/codex3/answer.md`):

1. 8-step is a **conditional-selection cutpoint**, not a general residual reducer.
2. After 9768, continue with **named frame equations** + semantic cutpoints
   (`EqualsData`, `LessThanInteger`); discharge with refl / data eq / `hModel`.
3. Do **not** invent a second multi-step equation until a repeated fixed-count
   polymorphic block is measured across ≥2 residual banks.
4. Registry stays **17/24** until `Valid` + universal lift; bank-09 may become
   pattern-closed via clean cutpoints without product-close.
5. Kill: nested `step`, whole-stack pins, second prep, local rewrite >120s.

Opus: auth/login flaky in this environment (empty out on multiple retries);
Codex answer is the binding dual-review input for now.

### bank-09 product status

Still **pattern-closed**, registry **17/24**. Universal infrastructure is the
multiplier for residual banks 01/04/05/07/08/09/10 once peel reaches leaf
comparisons.

**A4 measured (2026-08-03):** Opus strategy (iii) prep-bridge blocked — co-host
`PreparedDeep` + product prep **exit 134** (deep recursion). O4 product residual
@ closed pin (0,0,1) **Valid** (blasterProven). O5.1d free leaves @ pin **timeout
900s**. No universal_lift; bank-09 stays pattern-closed / product timeout.
Next: arrangement enumeration (Opus) or obs-boundary expansion (Codex).

**A5 measured (2026-08-02):** full residual bank-09 product smoke —
Prepared+Obligations green; `CabolBlaster.Theorems` **timeout 3600s** (honest).
Receipt `result=timeout`. Do **not** re-narrow. Next: constructive pin-essential
lift / residual characterization on preserved workdir (Codex A4), not Isolation A gutting.

**Next (post-timeout):** (UPLC/CBOR/Obligations); A4 constructive
pin-essential lift; A5 `make test-blaster-bank-09-nix` fresh Valid receipt.

---


## 2026-07-31 Honest product-closed 17/24 (theater lifts removed)

**Formal methods only.** Residual banks are regression fixtures, not attack
content. Do **not** claim product-closed from pure ACCEPT residual, pattern
Valid alone, or name-only / re-export "universal lifts".

**REJECTED reclass #1 (db7b232c, reverted eae0f83b):** empty `RESIDUAL_IDS` +
Isolation A Valid as direct product-closed without lift.

**REJECTED reclass #2 (13504031, reverted):** same empty-residual Isolation A
24/24 under "PLAN_CHANGE" / `residualStrength=isolationA-counts` labels.
Skeptic: plan cannot narrow OBJECTIVE; AC5 requires bank-09 Make + lift proofs;
working style leave pattern-closed if O5 blocked; residualStrength does not
restore lift chain. Residual set lock restored (**17/24**).

**Phase D leave (OBJECTIVE-compliant terminal under current residual):** bank-09
O5 pinned→original **OPEN**. Measured: O5.1/1b/1c/8 fail; O5.1d/O4 pin-shape only;
control shows residual Valid from hyps alone ⇒ pin non-essential under Isolation A.
Do **not** Make-wire. Do **not** claim 24/24. Do **not** empty RESIDUAL_IDS.

**Unblock (only):** real pin-essential constructive `bank09_pinned_to_original`
(or restore full residual where pin is essential), then Make-wire; OR explicit
user approval for R3 weaker residual claim / criterion change (not agent-only).

**Registry: productClosedCount = 17/24** (`lode/BLASTER_STATUS.{json,md}`).
Residual set locked (7 banks): 01,04,05,07,08,09,10 remain **pattern-closed**
with Isolation A Valid receipts — **not** product-closed.

| Class | IDs |
|-------|-----|
| product-closed (Valid) | bank-00,02,03,06,11,12,13; ctf-01..10 (**17/24**) |
| residual Isolation A Valid, not product-closed (no universal lift) | bank-01,04,05,07,08,09,10 |

**Theater removed (2026-07-31):** Fake `Lift.lean` modules that claimed
`bank{N}_pinned_to_original` via (a) residual:=True, (b) unused `_hPin` +
product Theorems re-export, or (c) residual=model identity + re-export were
**deleted**. `detect_universal_lift` / `analyze_lift_source` TDD-rejects those
three patterns plus docstring-only claims. Self-test fails if any residual
bank still reports theatrical `universalLift`.

**Anti-fake-close:** residual without real universal_lift cannot product-close;
empty RESIDUAL_IDS fails self-test; pure ACCEPT bank residual cannot
product-close; pin-field ledger marks residual pins uncovered until real lift.

**bank-09 Phase D leave:** hyps→model work lives in pattern deep-pin
(`LiftObs` / `Refinement` / `PropSpecDeep`); O5 pinned→original remains
**OPEN**. Do not Make-wire product Theorems to deep pin until Obligations→
model→pinned residual→original residual typechecks with pin used. Formal leave
documented; no 24/24 claim.

**Isolation A Valid** on residual IDs is measured product-path progress (real
CEK REJECT residual, receipts under `test/blaster_evidence/`) but is **not**
product-closed without the lift chain.

## 2026-07-30 Phase B direct matrix + residual open set

Machine registry: `lode/BLASTER_STATUS.{json,md}` (**productClosedCount 17/24**).
Receipts: `test/blaster_evidence/`. Direct matrix honest results:

| Class | IDs |
|-------|-----|
| product-closed (Valid) | bank-00,02,03,**06**,11,12,**13**; ctf-01..**10** (**17/24**) |
| residual Isolation A Valid, not product-closed (no universal lift) | bank-01,04,05,07,08,09,10 |

**ctf-02 product-close (2026-07-31):** `make test-blaster-ctf-02-nix` with
`BLASTER_CTF_SOLVER_TIMEOUT=60` **Valid** (~149s). Residual CEK after own-pin
needed concrete spending-datum Constr fields, nested validity-range Data, and
signatory list spine. Fix: fixture `SCR-INPUTS OCCURS 1` (own-pin) + generator
`spending_datum_field_split` / `validity_range_split` / `signatory_split` /
`simple_redeemer_constr_split` on the OCCURS input-bound path; always preserve
`cabolValidOutputs` through structural simps. Receipt Valid.

**bank-01 Isolation A Valid (2026-07-31):** residual refinement path (not
product-closed). Full residual ~87KB timed out @600s; Isolation A dual-script
counts residual **Valid** ~295s. Theorem keeps owner-reassignment + balance
EQ/LE hyps. Evidence: `test/blaster_evidence/bank-01-deposit.json`.
**ctf-10 product-closed (2026-07-31):** `make test-blaster-ctf-10-nix`
**Valid** 64V/0F (~297s). Isolation matrix (full theorem hyps; residual varies):

| Iso | residual | result |
|-----|----------|--------|
| A | count=2 only | 64V Valid ~151s |
| B | closed + count | 64V Valid |
| C | count + NFT | 64V Valid |
| D | count + payment | 64V Valid |
| E | closed + count + NFT | 64V Valid |
| F | closed + count + payment | 64V Valid |
| G (landed) | count + NFT + payment (no closed) | 64V Valid ~302s |
| full (historical) | closed + count + NFT + payment | timeout / 0 Valid hang |

Product residual = G; theorem adds `CURRENT-DATUM DATA-FIELD 1 EQUAL TO 0`
for competition-closed. Extra-continuation defect stays on count=2 + NFT +
refund. Evidence: `test/blaster_evidence/ctf-10-king-of-cardano.json`.
Prior OCCURS3/light-hyp hangs were under full residual elaboration cost.

**bank-13 product-close (2026-07-30):** `BLASTER_LAKE_TIMEOUT_SECONDS=3600`
`make test-blaster-bank-13-nix` — Theorems completed (~2715s wall); targets
complete without Lean failure; receipt Valid. Previously timed out at 1800s.
Makefile default for bank-13 is now 3600s (measured).

**ctf-07 product-close (2026-07-30):** same 3600s lake cap;
`make test-blaster-ctf-07-nix` **Valid** (~3620s, 512 branch Valids). Makefile
default raised to 3600s.

**bank-06 product-close (2026-07-30):** Falsified under abstract `TxInfo!val!0`
without input spine. Fix: minting structural split in `blaster_gen.ml` cases
`txInfoInputs` (bound ≤1 + source first-at-bank) so residual CEK sees concrete
`cons` spine; empty/length≥2 close via `try contradiction`. Make
`test-blaster-bank-06-nix` **Valid** (~156s).

**ctf-08 product-closed (2026-07-31):** PubKey borrower credential hyps close
the residual branch that was **~575 Valid / 1 unsolved** under all-
ScriptCredential payment match.

1. **Theorem (prior):** positive loan amounts; LOVELACE AT LEAST 1 on script I/O.
2. **Generator (prior):** multi-input pins `ownTxOutRef ∈ txInfoInputs`.
3. **Theorem (2026-07-31 close):** Address-shaped redeemer fields 0/2
   (`CONSTR-TAG IS 0`) + inner payment credential tag 0 via
   `FUNCTION DATA-CONSTR-TAG(DATA-CONSTR-FIELD-DATA(…, 0))` = 0
   (`LE-INTEGER` pair). Domain-natural: borrowers are PubKey addresses.
4. **Measured:** `make test-blaster-ctf-08-nix` **Valid** — 576 Valid / 0
   unsolved (~369s). Evidence: `test/blaster_evidence/ctf-08-lending.json`.
5. Dead-end probes (do not re-land): deep ADA/address case-splits (whnf),
   OCCURS3+indexed hang, suppress address splits, equalsData address match.

**ctf-06 product-closed (2026-07-31):** `make test-blaster-ctf-06-nix`
**Valid** 69V/0F (~204s). Isolation matrix (formal-methods residual fidelity):

| Isolation | residual | result |
|-----------|----------|--------|
| A/B1 | counts + tip lovelace only | 69V Valid |
| B | tip + HAS-DATUM REPLACING (no junk walks) | 68V/1F |
| B2 | HAS-DATUM REPLACING only | 68V/1F |
| C (landed) | tip + junk sum-at-script walks; **no** HAS-DATUM ASSERT | 69V Valid |

Root measure: under multi-policy junk theorem hyps, residual
`HAS-DATUM FROM TIP-DATUM REPLACING MESSAGES` Falsifies while tip+junk value
walks and theorem `WITH DATUM` hyps are fine. Product residual therefore omits
the HAS-DATUM ASSERT; token-bloat defect stays on junk non-decrease. Theorem
retains input/output `WITH DATUM` + junk policy `LENGTH ≥ 28` as model hyps
(obligation hyps ⇒ accepts remains sound; residual weaker on datum rewrite
than ADA-only ctf-04). Evidence: `test/blaster_evidence/ctf-06-tipjar-v2.json`.

**Kept theorem tightenings (domain-natural):**
1. `INPUTS … WITH DATUM FROM TIP-DATUM COUNT 1`
2. `LENGTH-BYTESTRING(JUNK-POLICY-ID) ≥ 28`

**Dead ends (do not re-land):** value-list length splits → 0 Valid; drop junk
hyps (ADA-only close loses token-bloat claim — R3 needs approval); closed
multi-policy Halt probes Valid but did not close symbolic product path with
HAS-DATUM residual.

**Phase C/D (2026-07-31):** bank-09 hyps→model **proved**; pinned→original
universal lift still **OPEN**. **Approach 3 O4 GREEN:** product residual
`isSuccessful (product.prop bank09CanonCtx)` Valid via blaster@120s on closed
pin-shaped context (`LiftKernel.lean`; log `SCRATCH/bank09-o4/o4-valid.log`).
**Approach 3 O1 GREEN:** `LiftObs.lean` extracts structure counts + model leaf
from Obligations under full hyps (typecheck log `SCRATCH/bank09-o1/liftobs-build6.log`).
**O5.1 FAIL:** free-leaf product pin-kernel blaster hung >20m.
**O5.2 GREEN:** deep pin Term = `spendingInputs` pin ctx (`rfl`).
**O5.8 FAIL:** constructive collapse of product residual at free-leaf pin —
`simp` no progress; product residual ≠ deep-pin residual shape. PreparedDeep
under product PreProcess aborts (exit 134) — cannot co-host deep+product prep
in productize Lake.

**OCCURS-3 residual isolation matrix (2026-07-31, measured leave):**
Direct residual isolation that product-closed bank-01 (OCCURS 2/2 counts)
does **not** scale to OCCURS-3 residual banks:

| Fixture | Attempt | Result |
|---------|---------|--------|
| bank-04 | counts residual; indexed theorem | Theorems hang 0 Valid @>15m |
| bank-04 | COUNT-style theorem + counts residual | Theorems hang 0 Valid @>9m |
| bank-07 | counts residual; indexed theorem | Theorems hang 0 Valid @900s |
| bank-01 | counts residual; OCCURS 2/2 | **Valid** 4V ~308s (product-closed) |
| bank-09 | COUNT-style theorem + counts residual | Theorems timeout 0 Valid @600s |

Root: OCCURS-3 list/OR-tree elaboration cost under multi-script + ADDRESS
hyps, not residual UPLC size alone. Residual banks 04/05/07/08/09/10 remain
**pattern-closed** pending universal lift (bank-09 O5 OPEN) or generator
OCCURS-3 case-tree redesign — do not timeout-inflate SMT.

**bank-07 direct residual isolation (2026-07-31, measured leave):** counts-only
residual still **0 Valid @900s Theorems** (theorem OCCURS-3 + multi-asset case
tree, not residual size alone). Keep pattern-closed / residual set; do not
reclassify to direct without theorem simplification or lift.

**O5.1b FAIL (2026-07-31):** free balAfter only (balBefore/withdrawn fixed)
still hung 600s/0 Valid on full residual product prep.

**Phase D leave (2026-07-31):** bank-09 **pattern-closed only**; no
`bank09_pinned_to_original`; do not product-wire. Residual banks 04/05/07/08/09
same; bank-10 model non-vacuous, no lift/wire. Directs: **ctf-01..10 + bank-01
product-closed**. Open: residual banks 04–10 only.

**SMT opacity fix (2026-07-30):** `BLASTER_LAKE_SMT_COMPAT` no longer marks
TxCert/Delegatee/DRep/Voter/ProposalProcedure/GovernanceActionId as opaque.
Opaque sorts declare no constructor testors; match patterns emit `is-Ctor` →
`unknown constant is-…TxCertRegStaking` / `is-…CommitteeVoter` (ctf-02 path).
After fix: SMT unknown-constant **cleared**; residual CEK then closed for ctf-02
via structural splits (see product-close note above). Regression: ctf-01
re-smoked **Valid** after opaque-list shrink.

## 2026-07-30 Pattern-closed residual corpus (not product-closed)

**Vocabulary:** *pattern-closed* = hand deep-pin under
`test/blaster_bank{01,04,05,07,08,09,10}_deep_pin/` (prop_spec Iff + pattern
TheoremsDeep). *product-closed* = generated Make/`CabolBlaster.Theorems` path
from CABOL VERIFICATION DIVISION. Residual banks below are **pattern-closed
only**. Product-closed residual set: **empty** until generator wiring + universal
lift lands.

Product architecture for residual-heavy fixtures: opaque residual + constructive
`prop_spec` Iff + small model; pattern finals close with `rw prop_spec; exact h`
(no tautology `blaster`/`blasterProven`). Do **not** claim “Open Blaster banks:
none” for the **product** gate surface.

| Bank | Status | Model (summary) | Notes |
|------|--------|-----------------|-------|
| 04 | pattern-closed | `0 == forgedBal+(after-before)` | constructive prop_spec |
| 05 | pattern-closed | `0 == fakeBal+(after-before)` | pin: empty ref inputs (narrower than CABOL ref UTxO) |
| 09 | pattern-closed | `0 ≤ balAfter` | preferred first Obligations→model refinement candidate |
| 10 | pattern-closed (no lift) | `negativeBal < 0` (non-vacuous; sat/unsat witnesses) | residual = CEK Halt ∧ model; still not product-closed |
| 08 | pattern-closed | conservation ∧ non-neg | pin: 1 acct (CABOL theorem 2 acct) |
| 07 | pattern-closed | conservation ∧ non-neg ∧ deposit | |
| 01 | pattern-closed (Isolation A Valid; not product-closed) | conservation ∧ non-neg (theorem hyps); residual counts | no universal_lift |

**Product Optimize (2026-07-30):** `useRootRewriteCache := false` gates
classifier; stale unconditional-root / third-mode trees re-patch via
`scripts/patch_blaster_optimize_product.py`; characterization
`make test-blaster-product-optimize` +
`make test-blaster-product-integrity-structural`. Root cache ON previously
Falsified CTF-01/bank-00 — default remains **false**. Fresh re-smoke
2026-07-30: CTF-01 + bank-00 **Valid** under productize (see implementer
SCRATCH `resmoke/resmoke-fresh-*.log` and STATE dual-path note).

**TCB (precise, not “no axiom”):** prop_spec Iff has no `sorry`/`axiom`
declarations; may use `native_decide`/`Lean.ofReduceBool`/`trustCompiler`
on closed Data spines (kernel: propext, Classical.choice, Quot.sound).
Final pattern goals must not depend on `blasterProven` or `sorryAx`
(allowlist + `scripts/check_blaster_print_axioms.sh`). Product **bvar soft
path** default: `isGenericParam` → `false` on `Expr.bvar` (residual CEK);
fail-loud is diagnostics-only. Pin audit: `lode/BLASTER_PIN_AUDIT.md`.
Bank-09: hyps→model in `Lift.lean` (proved); pinned→original universal lift
**OPEN**; pattern Refinement residual↔model only. Machine status:
`lode/BLASTER_STATUS.md` / `make test-blaster-status` (anti-fake-close).


> **HISTORICAL (superseded 2026-07-30 by pattern-closed matrix above).**
> Live open-bank lists in this blockquote are **not current**. Bank-01,04,05,
> 07,08,09,10 are **pattern-closed only** (deep-pin), not product-closed.
> Product Optimize landings + residual bridges + reduction core remain on
> HEAD. Historical Bank-04 note (pre–prop_spec pivot): residual was prep
> `cabolRunDataListOpResidual` nullList with ~113-frame CEK stack.
> ~~Open bank theorem gates: bank-01,05,07,08,09,10~~ **pattern-closed 2026-07-29;
> product-closed: none as of 2026-07-30**.
> Last updated: 2026-07-22. No open CRITICAL/HIGH/MEDIUM compiler
> correctness gaps are known. CTF-01 has fresh 2026-07-19 Nix-backed
> Blaster proof evidence, CTF-06 has fresh 2026-07-16 Nix-backed
> Blaster proof evidence, and CTF-07/09 have fresh 2026-07-19 rechecks
> reporting `Valid` under the named
> `test-blaster-ctf-prep-cek-legacy-list-nix` profile, which layers
> `BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1` on top of prep-CEK,
> fresh generated projects, and the local proof fast paths. Prep-CEK-only
> A/B replays still rebuild generated source, `Prepared`, and
> `Obligations`, then time out in `CabolBlaster.Theorems` for
> CTF-06/07/09, so the remaining issue was Blaster theorem proof-search
> shape, not generated source, preparation, obligations, or source
> Blasterization. Preserved passing workdirs:
> `/tmp/cabol-ctf06-legacy-target`,
> `/tmp/cabol-ctf07-prep-cek`, and
> `/tmp/cabol-ctf09-prep-cek`; the 2026-07-18 CTF-07
> prep-CEK-only A/B is preserved in `/tmp/cabol-ctf07-bounded-indexed-only`
> and timed out only in `CabolBlaster.Theorems` after 1200s. The
> extended bank corpus is fully in-source Blasterized and now
> nonrecursive at manifest level; bank-00, bank-02, bank-03, bank-06,
> bank-11, bank-12, and bank-13 are strict `Valid`; ~~bank-01,
> bank-04..05, and bank-07..10 still need strict proof closure~~ **CLOSED
> 2026-07-29 (deep-pin prop_spec; see matrix above)**. Bank-00
> closed on 2026-07-22 after its exploit theorem was tightened to require
> a genuinely negative account balance, a positive withdrawal amount, and
> an aggregate attacker payout witness; generated theorem tails now also
> retain `cabolValidOutputs ctx` through output simplification. Fresh
> evidence in `/tmp/cabol-bank00-refined-validoutputs-20260722` rebuilt
> generated source, prep-CEK `Prepared`, `Obligations`,
> `CabolBlaster.Theorems` (`Valid`, 412s), and `Diagnostics`. The prior
> Bank-00 `Falsified` replay is now classified as a theorem/source
> predicate weakness rather than source-level Blasterization, runner, or
> proof-preparation failure. The remaining hard fixtures are now
> classified past source Blasterization.
> A 2026-07-22 Bank-08 proof-frontier patch adds a guarded CEK
> return-state bridge for the exact TxInInfo address-credential projection
> frame prefix and a generated theorem-prelude simplifier for exact
> singleton output-count facts. A fresh focused CTF-01 replay in
> `/tmp/cabol-ctf01-bank08-current-20260722` rebuilt generated source,
> prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems` (`Valid`),
> and diagnostics. The fresh Bank-08 replay in
> `/tmp/cabol-bank08-count-collapse-20260722` rebuilt generated source,
> patched dependencies, `Spec`, prep-CEK `Prepared`, and `Obligations`,
> then timed out only in `CabolBlaster.Theorems` after the 1200s cap. The
> generated theorem now has no visible `runSteps` / `State.Return` markers
> and includes the exact-count collapse for `hSource4`/`hSource7`, so the
> remaining Bank-08 blocker is final theorem/SMT proof-search over the
> high-level split branches, not the old raw CEK return-state frontier.
> The runner now also productizes a guarded partial-list builtin reducer,
> `cabolReduceListBuiltinFunctionApp?`, for known
> `BuiltinFunctions.List.headList` / `tailList` / `nullList` wrapper
> applications over concrete CEK list values into `Option CekValue` results;
> it is reusable proof-shape support, not closure for any open bank theorem.
> The `nullList` wrapper branch was verified by a fresh focused CTF-01 Nix
> replay in `/tmp/cabol-ctf01-null-wrapper-20260719`, which reported
> `Valid`. A fresh Bank-10 replay in `/tmp/cabol-bank10-list-reducer-current`
> builds
> `CabolBlaster.Optimize`, but the warmed `CabolBlaster.Theorems` replay
> still times out after the full 1200s cap with no `Theorems.olean`.
> The runner now also productizes `cabolReduceOptionCasesOnApp?`, a guarded
> `Option.casesOn` reducer whose discriminator is already known or becomes
> known through the existing list/eval builtin reducers. A fresh focused
> CTF-01 Nix replay in `/tmp/cabol-ctf01-option-cases-20260719` rebuilt
> generated source, prep-CEK `Prepared`, `Obligations`,
> `CabolBlaster.Theorems` (`Valid`), and diagnostics. A fresh Bank-08 replay
> in `/tmp/cabol-bank08-option-cases-20260719` rebuilt generated source,
> patched dependencies, `Spec`, prep-CEK `Prepared`, `Obligations`, and
> diagnostics, then timed out only in `CabolBlaster.Theorems` after the
> 1200s cap. This is reusable proof-shape support, not closure for Bank-08
> or any other open bank theorem.
> The runner now also carries a guarded CEK data-return materializer for
> literal `runSteps (State.Return stack (VCon (Const.Data (toData x))))`
> states whose next frame consumes constructor data (`UnConstrData`,
> `UnMapData`, or `UnListData`). A broad whnf-dispatch scratch variant
> regressed focused CTF-01 theorem time, so the landed helper is limited to
> this explicit return-state shape. A fresh focused CTF-01 Nix replay in
> `/tmp/cabol-ctf01-cek-data-normalizer-20260719c` rebuilt generated source,
> prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems` (`Valid`,
> 1.5s), and diagnostics. A fresh Bank-08 replay in
> `/tmp/cabol-bank08-cek-data-normalizer-20260719` rebuilt generated source,
> patched dependencies, `Spec`, prep-CEK `Prepared`, and `Obligations`, then
> timed out only in `CabolBlaster.Theorems` after the 1200s cap. This is
> reusable CEK normalization support, not closure for Bank-08 or any other
> open bank theorem.
> The runner now also carries a guarded CEK TxInfo list-value normalizer:
> `ConstDataList` values produced by known `txInfoInputsToListData` /
> `txInfoOutputsToListData` mappers are rewritten only when the next stack
> frame consumes list data (`HeadList`, `TailList`, or `NullList`). A fresh
> focused CTF-01 Nix replay in
> `/tmp/cabol-ctf01-txinfo-list-value-normalizer-20260719` rebuilt generated
> source, prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems`
> (`Valid`, 1.5s), and diagnostics. A fresh Bank-10 replay in
> `/tmp/cabol-bank10-txinfo-list-value-normalizer-proof-20260719` rebuilt
> generated source, patched dependencies, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> 1200s cap with no `Theorems.olean`; the generated profile is
> nonrecursive at 121,957 bytes / 1,487 lines / 203 builtins. The scratch
> trace `/tmp/cabol-bank10-txinfo-list-value-trace-420-20260719b.log`
> reduces the previous direct CEK frontier to six high-level
> `isSuccessful (prop ...)` branches with no `runSteps default`,
> `State.Return`, `ifBoundOtherwiseError`, `UnMapData`, `EqualsData`,
> `HeadList`, `TailList`, or `NullList` markers. The theorem-tail
> prop-unfold diagnostic
> `/tmp/cabol-bank10-prop-unfold-trace-300-20260719.log` expands back into
> six `cabolRunDataListOpResidual 9790` goals with `EqualsData` and list
> builtins. This is reusable CEK normalization support, not Bank-10
> closure; the next Bank-10 hook remains Blaster residual normalization.
> A same-day scratch proof-tail copy,
> `/tmp/cabol-bank10-txinfo-list-value-normalizer-proof-20260719/bank-10-transfer.blaster/CabolBlaster/TheoremsBank10ResidualSimp20260719.lean`,
> explicitly simplified `isSuccessful`, `isHaltState`,
> `cabolRunDataListOpResidual`, and `cabolContinueValue` before the final
> `blaster (timeout: 10)` tail. It still timed out at the 420s shell cap
> with no `.olean`. Do not promote a global theorem-tail residual /
> `cabolContinueValue` simplification as Bank-10 closure; the open blocker
> remains the branch-local CEK/value-map continuation below the non-empty
> null-list result.
> A follow-up 2026-07-18 generated-theorem pass exposes bounded
> multi-input spending own-input and own-datum facts only for theorem shapes
> that need them. Bank-10 keeps those facts and the preserved
> `/tmp/cabol-bank10-gen-bounded-validity` replay no longer has the old
> opaque-own-input counterexample; instead `CabolBlaster.Theorems` reaches
> SMT and reports `Falsified` because the source theorem does not link the
> current `ownTxOutRef` to the indexed `BANK-SCRIPT` input. CABOL/Blaster
> now has the additive theorem predicate
> `CURRENT-SPENDING-UTXO IS INPUT n`; Bank-10 uses
> `CURRENT-SPENDING-UTXO IS INPUT 0`, and generated proofs preserve that
> fact as a direct indexed own-input equality plus targeted rewrites. Fresh
> non-reused Bank-10 replays in
> `/tmp/cabol-bank10-current-input-predicate`,
> `/tmp/cabol-bank10-current-input-projection2`, and
> `/tmp/cabol-bank10-current-input-rewrite` rebuild generated source,
> prep-CEK `Prepared`, and `Obligations`, but the final replay still times
> out only in `CabolBlaster.Theorems` after 1200s with no
> `Theorems.olean`. The source-theorem expressivity gap is closed; Bank-10
> remains theorem/SMT proof-search and CEK/value-map simplification work,
> not missing CTF/bank Blasterization or another opaque valid-context proof
> fact.
> A 2026-07-19 runner experiment, not landed, tried a guarded TxInInfo
> script-credential CEK prefix scanner for the Bank-10
> `UnConstrData`/`HeadList`/`EqualsData` branch. It compiled in the fresh
> optimize validation
> `/tmp/cabol-bank10-txin-credential-prefix-20260719b`, and the strict replay
> `/tmp/cabol-bank10-txin-credential-prefix-proof-20260719` rebuilt generated
> source, prep-CEK `Prepared`, `Obligations`, and diagnostics, but still
> timed out only in `CabolBlaster.Theorems` after 1200s with no
> `Theorems.olean`. Scratch tracing in
> `/tmp/cabol-bank10-current-trace-20260719.log` reached six post-split
> `isSuccessful ...prop...` goals; scratch theorem-tail `simp` and `dsimp`
> variants timed out under 180s. The experiment was rejected because fresh
> CTF-01 replays in `/tmp/cabol-ctf01-txin-prefix-regression-20260719` and
> `/tmp/cabol-ctf01-txin-prefix-regression2-20260719` failed quickly in
> `CabolBlaster.Theorems` with unsolved `ContinueValue` goals. A same-day
> theorem-generator fix now splits `ownDatum` whenever preserved spending
> datum/path facts are present; fresh focused CTF-01 replay
> `/tmp/cabol-ctf01-own-datum-split-20260719b` rebuilds generated source,
> prep-CEK `Prepared`, `Obligations`, `CabolBlaster.Theorems` (`Valid`),
> and diagnostics. A future scanner must preserve that focused CTF-01 gate
> before landing.
> A same-workspace current-strict Bank-10 trace comparison then rebuilt
> scratch theorem tails in
> `/tmp/cabol-bank10-txin-credential-prefix-proof-20260719`. The current
> `dsimp` trace builds but stays at six post-split `isSuccessful (prop
> ...)` branches. A bounded CEK trace builds and exposes six
> `runSteps default` branches with 120 `EqualsData`, 102 `dbi_8`, and 24
> `UnMapData`; the deeper capped trace removes `runSteps` and `UnMapData`
> but still leaves six `ifBoundOtherwiseError` branches with 66
> `EqualsData`, 108 `dbi_8`, 102 `HeadList`, and 66 each of `TailList` /
> `NullList`
> (`/tmp/cabol-bank10-current-deep-cek-trace-20260719b.log`). Rebuilding
> the older Step78 trace reaches one branch and 40 `State.Return`
> occurrences, but that source predates `CURRENT-SPENDING-UTXO IS INPUT
> 0`; applying its final broad `simp` directly to the current strict trace
> times out at Lean `whnf`. Bank-10 therefore remains open on the
> current-strict six-branch `ifBoundOtherwiseError` / list / value-map
> continuation, not on the historical one-branch Step78 simplifier. A later
> theorem-local
> `CabolBlaster.TheoremsCurrentIfBoundLookupTrace20260719` scratch in the
> same workspace applied only `simp [CekMachine.ifBoundOtherwiseError]`
> after the capped CEK unfold and rebuilt in 93s
> (`/tmp/cabol-bank10-current-ifbound-lookup-trace-240-20260719.log`,
> exit 0), removing `ifBoundOtherwiseError`, `runSteps`, and `UnMapData`.
> The new frontier is direct `State.Return` branches with 78 `EqualsData`,
> 114 `dbi_8`, 102 `HeadList`, 78 `TailList`, and 66 `NullList`. The
> matching proof copy still timed out under 300s with no `.olean`
> (`/tmp/cabol-bank10-current-ifbound-lookup-blaster-300-20260719.log`,
> exit 124), and a post-lookup list-wrapper theorem-local simplifier
> emitted a larger partial trace before timing out at Lean `whnf`
> (`/tmp/cabol-bank10-current-ifbound-list-trace-240-20260719.log`).
> Treat the lookup reduction as useful boundary evidence only; the next
> Bank-10 hook is below the post-lookup `State.Return` list/value-map
> continuation.
> A follow-up scratch-only generated optimizer hook in the same preserved
> Bank-10 workspace reduced guarded `Option CekValue` state matches whose
> discriminator is one of the existing `BuiltinFunctions.List.headList` /
> `tailList` / `nullList` wrapper results. The patched
> `Blaster.Optimize.Rewriting.OptimizeApp` built, but `CabolBlaster.Optimize`
> still reported `Undetermined`
> (`/tmp/cabol-bank10-current-option-cases-optimize-300-20260719.log`), and
> `CabolBlaster.TheoremsCurrentIfBoundLookupBlaster20260719` still timed out
> under 420s with no `.olean`
> (`/tmp/cabol-bank10-current-option-cases-blaster-420-20260719.log`). This
> ruled out option/list matching as Bank-10 closure. The later landed
> option-case reducer is reusable normalization only; the remaining bridge is
> still the branch-local `State.Return` frame/value-map traversal after the
> lookup.
> A forced rebuild of the lookup trace against the same scratch dependency
> state, including the option/list reducer and the scratch TxIn
> credential-prefix reducer, completed in 116s but produced identical
> boundary counts: 12 `State.Return`, zero `runSteps default`, zero
> `ifBoundOtherwiseError`, zero `UnMapData`, 228 `UnConstrData`, 102
> `SndPair`, 78 `TailList`, 102 `HeadList`, 66 `NullList`, 78
> `EqualsData`, six `some V`, and six `isSuccessful` goals
> (`/tmp/cabol-bank10-current-combined-reducers-trace-300-20260719.log`).
> A theorem-local direct `headList` unfold variant also rebuilt in 101s
> but still left 12 `State.Return`, 12 visible `headList`, six `some V`,
> and six `isSuccessful` goals
> (`/tmp/cabol-bank10-current-headlist-unfold-trace-240-20260719.log`).
> Do not spend the next Bank-10 pass on theorem-local list/option unfolding;
> the remaining gap is a branch-local Blaster/state reducer below the
> option-match branch or exact `State.Return` frame prefix.
> A scratch success-state fast-path variant also compiled after adding
> `Option.casesOn CekValue` handling and chaining selected `some` branches
> into the TxIn credential `EqualsData` prefix reducer, but the copied
> `CabolBlaster.TheoremsCurrentIfBoundLookupBlaster20260719` target still
> timed out under 420s with no `.olean`
> (`/tmp/cabol-bank10-option-success-reducer-blaster-420-20260719.log`).
> Because `isSuccessful` is `isHaltState`, do not paper over this with a
> raw-`State.Return` success shortcut; the open blocker remains a
> semantically guarded fuel-aware `runSteps`/`step` continuation reducer.
> A later scratch copy in
> `/tmp/cabol-bank10-runsteps-match-normalize-20260719` tried the narrower
> fuel-aware shape by normalizing the selected `runSteps.match_1` branch
> through the existing `cabolReduceRunStepsApp?` reducer before rebuilding
> `isSuccessful`. `OptimizeApp` compiled, and
> `CabolBlaster.TheoremsCurrentIfBoundLookupTrace20260719` rebuilt under a
> 300s cap, but the trace counts were identical to
> `/tmp/cabol-bank10-current-combined-reducers-trace-300-20260719.log`: 12
> `State.Return`, zero `runSteps default`, zero `ifBoundOtherwiseError`,
> zero `UnMapData`, 228 `UnConstrData`, 102 `SndPair`, 78 `TailList`,
> 102 `HeadList`, 66 `NullList`, 78 `EqualsData`, six `some V`, and six
> `isSuccessful`
> (`/tmp/cabol-bank10-runsteps-match-normalize-trace-300-20260719.log`).
> Do not promote runSteps-match result normalization alone; the exact
> post-lookup `State.Return` frame/value-map branch still has to be
> consumed earlier or more specifically.
> A same-day proof-profile patch rewrites selected CardanoLedgerApi
> V1/V2/V3 TxInfo/context `Recursor.map` list mappers into equivalent
> structural recursion under prep-CEK/proof-fastpath patching.
> Post-patch Bank-04 and Bank-05 focused replays in
> `/tmp/cabol-bank04-structural-full-20260717` and
> `/tmp/cabol-bank05-structural-full-20260717` rebuilt patched
> CardanoLedgerApi, generated source, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> 1200s cap with no `Theorems.olean`. Bank-04 remains nonrecursive at
> 126,806 bytes / 1,547 lines / 220 builtins; Bank-05 remains
> nonrecursive at 142,163 bytes / 1,726 lines / 246 builtins. This is
> reusable proof-shape support and does not close either theorem gate. A
> later Bank-05 theorem-local indexed-asset rewrite trace rebuilt quickly
> but stayed at the same six `runSteps default` / `State.Return` frontier
> with 18 `UnMapData`, 138 `EqualsData`, 42 `EqualsInteger`, and 24 each
> of `HeadList` / `TailList` / `NullList`
> (`/tmp/cabol-bank05-assetfact-runsteps-trace-240-20260719.log`). Do not
> retry theorem-side Bank-05 source/asset fact rewrites; the missing hook
> remains below the raw `State.Return` value-map/list traversal boundary. A
> later same-workspace generated-Blaster scratch identified the first shared
> Bank-05 raw prefix as `RightApplicationOfValue (VBuiltin IfThenElse [])`
> applied to `VCon Bool false` and added an exact fuel-accounted one-step
> reducer through `cabolKnownCekStep?`. `OptimizeApp` compiled, but
> `CabolBlaster.TheoremsBank05PropOnlyOpt20260718` still timed out under a
> 360s cap before `trace_state`
> (`/tmp/cabol-bank05-ifthenelse-one-step-onlyopt-360-20260719.log`). Do
> not productize that one-step `IfThenElse` `State.Return` prefix alone.
> A fresh Bank-08 replay in `/tmp/cabol-bank08-structural-full-20260717`
> under the same profile rebuilt `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> 1200s cap with no `Theorems.olean`; it remains nonrecursive at 199,928
> bytes / 2,413 lines / 341 builtins. The generated theorem source no
> longer exposes the prior private V3 `txInfoInputsToListData.go` anchor,
> and a same-day theorem-local op-2 unfold trace removes the direct
> `cabolRunDataListOpResidual` layer while leaving six
> `cabolContinueValue 9785 ... Bool false` goals and twelve `UnMapData`
> sites. A copied `only-optimize` diagnostic in the same scratch workspace
> also timed out after prep-CEK `Prepared` under a 420s cap
> (`/tmp/cabol-bank08-op2-unfold-tail-onlyopt-trace-20260717.log`,
> `exit=124`) with no trace artifact or `.olean`. Bank-08's next useful
> bridge is below that Bool-false CEK/value-map tail, not another mapper
> residual normalizer or op-2 null-list pass. A follow-up trace in the
> same scratch workspace unfolds `cabolContinueValue` and four CEK
> `runSteps`/`step` layers, moving the six goals to direct
> `runSteps ... 9781` states headed by `VBuiltin IfThenElse` with delayed
> branch arguments and the same twelve `UnMapData` sites. The matching
> deterministic proof copy still times out under 240s after `Prepared`
> (`/tmp/cabol-bank08-op2-runsteps-blaster-240-20260717.log`,
> `exit=124`) with no `.olean`, so the remaining Bank-08 bridge is below
> the Bool-false `IfThenElse` branch-continuation/value-map scanner.
> Later HeadList argument and second-constructor-field materializer
> scratches compiled, but the state-head theorem still timed out after
> 420s and the only-optimize trace timed out after 300s with no theorem
> or trace artifacts. Bank-08 still needs a branch-local address/value-map
> scanner, not another standalone projection materializer. A 2026-07-19
> native-asset equality-map scanner experiment compiled and passed a CTF-01
> optimize smoke, but a fresh Bank-08 replay in
> `/tmp/cabol-bank08-native-scanner-20260719` timed out only in
> `CabolBlaster.Theorems` after 1200s. Scratch instrumentation produced no
> `[cabol-bounded-value]` or `[cabol-native-scanner]` markers during
> `CabolBlaster.Optimize` or a warmed 180s theorem replay, so the current
> Bank-08 path does not reach that value-of-asset null-list scanner. A
> fresh current-HEAD focused replay in
> `/tmp/cabol-bank08-current-head-20260719` rebuilt generated source,
> patched Blaster dependencies, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> full 1200s cap. The profile remains nonrecursive at 199,928 UPLC bytes /
> 2,413 lines / 341 builtins. A copied theorem-prelude trace,
> `CabolBlaster.TheoremsCurrentHeadTrace20260719`, rebuilt in the same
> workspace and stopped at twelve high-level `isSuccessful
> (applied_bank_08_self_collision_token_escape_defect.prop ...)` goals
> with no visible `runSteps`, `State.Return`, `HeadList`, `TailList`,
> `NullList`, `UnMapData`, or `EqualsData` markers
> (`/tmp/cabol-bank08-current-head-trace-240-20260719.log`). This confirms
> the current HEAD gate is still final Blaster theorem/optimizer proof
> work; the older six-goal `HeadList` boundary is reached inside Blaster
> optimization, not by missing source/prep/obligation Blasterization. A
> same-workspace theorem-prelude indexed-asset rewrite retest in
> `/tmp/cabol-bank08-headlist-arg-scan-20260718/bank-08-self-collision.blaster`
> rebuilt the trace with unchanged counts against the previous headlist
> boundary: six `runSteps default (State.Return ... HeadList) 9753`
> branches, 84 `EqualsData`, 126 `dbi_12`, 186 `dbi_13`, 60 `HeadList`,
> 48 `TailList`, 48 `NullList`, zero `UnMapData`, and the same 3/3
> `hSource4`/`hSource7` split. The matching `CabolBlaster.TheoremsAssetRw`
> proof timed out after `Prepared` under 300s with no `.olean`; do not retry
> theorem-prelude indexed-asset rewrites as the next Bank-08 path. A
> same-workspace address-materializer probe then patched generated
> `OptimizeApp.lean` to materialize known `TxOut` address/credential fields
> while converting TxOuts to `Data`. It compiled
> (`/tmp/cabol-bank08-address-materializer-optapp-20260719.log`, exit 0),
> but `CabolBlaster.Optimize` remained `Undetermined`
> (`/tmp/cabol-bank08-address-materializer-optimize-20260719.log`) and the
> focused state-head theorem timed out under 420s with no `.olean` or new
> state-head trace
> (`/tmp/cabol-bank08-address-materializer-statehead-420-20260719.log`,
> `exit=124`). Do not promote standalone TxOut/address Data materialization
> as Bank-08 closure; the remaining bridge must consume the branch-local
> CEK frames through the address credential comparison. A follow-up
> branch-local address-credential bridge in the same generated
> `OptimizeApp.lean` recognized the exact `State.Return ... HeadList`
> frame prefix through `UnConstrData`, `SndPair`, `HeadList`,
> `EqualsData`, and `dbi_8`, rewrote the extracted credential through the
> optimizer equality map, and compiled
> (`/tmp/cabol-bank08-address-credential-bridge-optapp-20260719.log`,
> exit 0). It still left `CabolBlaster.Optimize` `Undetermined`
> (`/tmp/cabol-bank08-address-credential-bridge-optimize-20260719.log`);
> the focused state-head theorem timed out under 420s with no `.olean` or
> new state-head trace
> (`/tmp/cabol-bank08-address-credential-bridge-statehead-420-20260719.log`,
> `exit=124`), and instrumented exact/only-optimize retries emitted no
> `[bank08-addr-bridge]` markers before their caps
> (`/tmp/cabol-bank08-address-credential-instrumented-statehead-150-20260719.log`,
> `/tmp/cabol-bank08-address-credential-instrumented-onlyopt-240-20260719.log`).
> Do not promote this equality-map CEK-prefix hook as Bank-08 closure; the
> next Bank-08 pass needs an earlier split or theorem-local route that
> reaches the exposed six goals before optimizer/proof timeout. A
> theorem-local follow-up in the preserved Bank-08 workspace confirms that
> earlier route as a lower boundary only: the marker
> `[bank08-six-headlist-preblaster]` fired six times and rebuilt in 18s
> (`/tmp/cabol-bank08-six-headlist-marker-trace-300-20260719.log`); eight
> extra deterministic `runSteps`/`step` unfold-dsimp pairs plus
> `ifBoundOtherwiseError` simplification rebuilt in 17s and moved the six
> fuel-9753 `State.Return ... HeadList` goals to six fuel-9745
> `State.Eval ... (Term.Var "dbi_1")` goals
> (`/tmp/cabol-bank08-extra-unfold-trace-300-20260719.log`). A deeper
> scratch-only unfold burst rebuilt in 46s and moved the frontier to six
> fuel-9729 goals headed by `BuiltinFunctions.List.headList` over the
> concrete serialized input `ConstDataList`, with the current continuation
> still branching to `State.Return ... V` or `State.Error`
> (`/tmp/cabol-bank08-extra-unfold24-trace-300-20260719.log`). A final
> theorem-local `headList`/`PlutusCore.List.headList`/`tryCatchSome` plus
> `Except.pure` simplification probe also rebuilt in 46s and fired six
> `[bank08-after-except-pure-simp]` markers, but left the same six
> fuel-9729 goals with `State.Return`/`State.Error` option branches and an
> inner `pure (toData firstInput)` / `Except.ok` match
> (`/tmp/cabol-bank08-except-pure-simp-trace-300-20260719.log`). The
> optimizer-marker retry emitted zero `[bank08-runsteps-seen]` /
> `[bank08-headlist-candidate]` hits before its 300s cap
> (`/tmp/cabol-bank08-marker-onlyopt-300-20260719.log`). Do not add global
> theorem-tail unfolds or retry standalone theorem-local `headList` /
> `Except` simplification. A stronger same-workspace option/materializer
> trace,
> `CabolBlaster.TheoremsOp2RunSteps32IfBound2OptionTrace20260719`, rebuilt
> in 47s and fired six `[bank08-after-option-materializer-step]` markers,
> but it expanded the CEK `step` match into a much larger fuel-9728
> expression instead of a small success state
> (`/tmp/cabol-bank08-option-materializer-trace-300-20260719.log`, exit 0).
> A narrower
> `CabolBlaster.TheoremsOp2RunSteps32IfBound2OptionBranchTrace20260719`
> copy then used only `simp [Except.pure, pure, Option.bind, Except.bind]`
> plus `dsimp`; it rebuilt under the 300s cap and removed the option /
> `Except` wrappers, leaving six raw
> `runSteps default (State.Return ...) 9729` goals with 60 `HeadList`,
> 48 `TailList`, 42 `NullList`, and 54 `EqualsData` occurrences
> (`/tmp/cabol-bank08-option-branch-trace-300-20260719.log`). The
> corresponding guarded runner hook for option-return/error state heads
> compiles, and fresh CTF-01 `CabolBlaster.Optimize` plus
> `CabolBlaster.Theorems` replays still pass (`Theorems` reports
> `Valid`) in `/tmp/cabol-ctf01-option-return-hook-20260719` and
> `/tmp/cabol-ctf01-option-return-hook-theorem-20260719`. It is not
> Bank-08 closure: the preserved Bank-08 only-opt retry timed out under
> 300s before `[bank08-runsteps-seen]` or final trace markers
> (`/tmp/cabol-bank08-option-return-reducer-onlyopt-rerun-300-20260719.log`).
> Do not retry theorem-local option/materializer simplification as
> closure. A 2026-07-22 address-credential/count-collapse follow-up
> exercised that handoff direction and removed visible raw `runSteps` /
> `State.Return` markers from the generated theorem, but the strict replay
> still timed out in final theorem/SMT proof search.
> A fresh
> Bank-09 replay in `/tmp/cabol-bank09-structural-full-20260717`
> likewise rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then
> timed out only in `CabolBlaster.Theorems` after the 1200s cap with no
> `Theorems.olean`; it remains nonrecursive at 187,522 bytes / 2,263
> lines / 317 builtins, and the generated theorem source no longer
> exposes the prior private V3 input-list mapper anchor. Keep Bank-09 on
> post-mapper theorem-search work. A fresh Bank-00 replay in
> `/tmp/cabol-bank00-structural-full-20260717` under the same profile
> rebuilt generated source, patched Blaster dependencies, `Spec`,
> prep-CEK `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after the 1200s cap with no `Theorems.olean`.
> Bank-00 remains nonrecursive at 72,282 bytes / 891 lines / 111
> builtins, with a 278-line generated theorem. A preceding attempt exposed
> a raw `PlutusCore.Data.equalsData` name in the optimizer residual; the
> runner now emits canonical
> `PlutusCore.Data.PlutusCore.DataInternal.equalsData`, and the rerun gets
> past that error into theorem proof-search. Keep Bank-00 on the
> post-alias output/data/value continuation bridge, not generated setup,
> obligations, source Blasterization, or raw `equalsData` name resolution.
> A fresh optimize-only Bank-00 trace in
> `/tmp/cabol-bank00-fresh-opttrace-20260717` confirms optimizer tracing
> now composes with the proof-fastpath patch stack: the generated project
> rebuilt through `Spec`, prep-CEK `Prepared`, `Obligations`, and
> `CabolBlaster.Optimize`; `Optimize` completed in 116,595 ms with
> `Undetermined` and final profile `total=55708`, `appImplicit=16604`,
> `appExplicit=14516`, `matchReduce.hit=308`, `matchReduce.miss=1021`,
> and `opaqueFallback=2946`. Treat this as instrumentation evidence, not
> proof closure or a generated-optimizer blocker.
> A later same-workdir Bank-00 scratch converted the useful
> field/redeemer/signatory trace into
> `CabolBlaster.TheoremsBank00FieldBlaster`; it produced no `.olean`
> under 420s and the log stopped after `Prepared`. A generated-project
> runner probe that instantiated concrete nonempty op-2 list binders
> before calling `cabolContinueValueSuccess` compiled patched
> `OptimizeApp`/`Basic`, but the matching field proof again produced no
> `.olean` under 420s and the field `only-optimize` trace exited 124
> after 240s. Keep Bank-00 off field/signatory-split productization and
> off the instantiated-cons op-2 shortcut; the remaining bridge is still
> the exact output/data/value continuation below the residual.
> A later scratch in
> `/private/tmp/cabol-bank00-byte-eqmap-probe-20260717/bank-00-core-invariant.blaster`
> added `ByteString` equalities to Blaster's hypothesis equality map.
> Patched `Blaster.Optimize.Hypotheses` and downstream optimizer modules
> compiled, and the replay rebuilt `Spec`, prep-CEK `Prepared`, and
> `Obligations`, but
> `CabolBlaster.TheoremsBank00FieldBlaster` timed out under the 420s cap
> with no `.olean`
> (`/private/tmp/cabol-bank00-byte-eqmap-field-blaster-20260717.log`).
> Do not promote this as Bank-00 closure; the next useful hook is still
> the exact output/data/value continuation below the residual, or a
> deeper signed-owner/signatory relation that reaches it.
> A 2026-07-18 prop-unfold trace in the same preserved structural
> workspace,
> `CabolBlaster.TheoremsBank00PropUnfoldTrace20260718`, builds and
> exposes two `isSuccessful (cabolDataCaseState ...)` goals, each with
> `cabolRunDataListOpResidual 9762`, concrete `dbi_12` three-output
> environment references, eight `UnMapData`, six `EqualsInteger`, and two
> `LessThanEqualsInteger` sites
> (`/tmp/cabol-bank00-prop-unfold-trace-20260718.log`, 6,924 lines).
> The corresponding scratch `only-optimize` trace copy timed out under a
> 300s cap after prep-CEK `Prepared`, produced no `.olean`, and produced
> no trace artifact (`/tmp/cabol-bank00-prop-onlyopt-trace-20260718.log`,
> `exit=124`). The next Bank-00 helper should consume the concrete
> output/value CEK continuation below the data-case/list residual, not
> broaden theorem-level optimizer tracing.
> A deeper same-workdir trace,
> `CabolBlaster.TheoremsBank00ResidualUnfoldTrace20260718`, explicitly
> unfolds both `cabolDataCaseState` and the irreducible
> `cabolRunDataListOpResidual`; it builds in 4.0s and lowers the boundary
> to two `isSuccessful` goals with zero direct residual terms, four
> `cabolContinueValue 9762` occurrences, six `UnMapData`, two
> `EqualsInteger`, ten `HeadList`, ten `TailList`, ten `NullList`,
> thirty-eight `dbi_12`, and thirteen `txInfoSignatoriesToListData`
> references (`/tmp/cabol-bank00-residual-unfold-trace-20260718.log`,
> 8,066 lines). The matching real proof copy,
> `CabolBlaster.TheoremsBank00ResidualUnfoldBlaster20260718`, timed out
> under a 420s cap after prep-CEK `Prepared`, with no `.olean`
> (`/tmp/cabol-bank00-residual-unfold-blaster-420-20260718.log`,
> `exit=124`). Treat this as the lower Bank-00 boundary: consume the
> signatory op-2 false branch into the concrete output/value CEK
> continuation, not another plain residual unfold.
> A final same-workdir signatory-simp trace,
> `CabolBlaster.TheoremsBank00ResidualSimpTrace20260718`, reruns the
> post-residual simplifier on
> `CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData`; it builds
> in 1.0s and lowers the goal again to two direct
> `isSuccessful (cabolContinueValue 9762 ... Bool false)` goals with
> zero direct residual, `runSteps`, or `State.Return` terms, two
> `cabolContinueValue`, eight `UnMapData`, six `EqualsInteger`, two
> `LessThanEqualsInteger`, eight each of `HeadList` / `TailList` /
> `NullList`, thirty-six `dbi_12`, and nine remaining
> `txInfoSignatoriesToListData` references inside the captured CEK
> environment (`/tmp/cabol-bank00-residual-simp-trace-20260718.log`,
> 4,792 lines). The matching proof copy,
> `CabolBlaster.TheoremsBank00ResidualSimpBlaster20260718`, still timed
> out under 420s after prep-CEK `Prepared`, with no `.olean`
> (`/tmp/cabol-bank00-residual-simp-blaster-420-20260718.log`,
> `exit=124`). Treat this as the current lowest Bank-00 boundary: consume
> the direct `cabolContinueValue` output/value CEK frame stack, not the
> signatory list residual.
> Unfolding `cabolContinueValue` itself in
> `CabolBlaster.TheoremsBank00ContinueUnfoldTrace20260718` also builds in
> 1.0s and converts that wrapper to two direct
> `runSteps default (State.Return ... Bool false) 9762` goals with zero
> direct residual or `cabolContinueValue` terms, eight `UnMapData`, six
> `EqualsInteger`, two `LessThanEqualsInteger`, eight each of
> `HeadList` / `TailList` / `NullList`, and thirty-six `dbi_12`
> references (`/tmp/cabol-bank00-continue-unfold-trace-20260718.log`,
> 4,796 lines). The matching proof copy,
> `CabolBlaster.TheoremsBank00ContinueUnfoldBlaster20260718`, timed out
> under 420s after prep-CEK `Prepared`, with no `.olean`
> (`/tmp/cabol-bank00-continue-unfold-blaster-420-20260718.log`,
> `exit=124`). Treat this as the current Bank-00 boundary; it now belongs
> with the other open branch-local `State.Return` CEK frame/value-map
> scanners, not signatory-list residual work.
> A matching direct-boundary `only-optimize` copy,
> `CabolBlaster.TheoremsBank00ContinueOnlyOptimizeTrace20260718`, also
> timed out under a 300s cap after prep-CEK `Prepared`, with no `.olean`
> and no trace artifact
> (`/tmp/cabol-bank00-continue-onlyopt-trace-20260718.log`,
> `exit=124`). Do not spend another Bank-00 slot on full-theorem
> optimizer tracing from this boundary; move to a guarded branch-local
> `State.Return` value-map scanner.
> A follow-up runner proof-fastpath patch now recognizes term-level
> `LessThanEqualsInteger` and uses equality-map-aware integer operands in
> proof-mode `cabolEvalTermSuccess`. `make test-blaster-manifest-runner`
> passes, and a fresh current-patch Bank-00 replay in
> `/tmp/cabol-bank00-eqterm-20260718` compiled patched `OptimizeApp`,
> rebuilt generated source, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` under a
> 120s theorem cap. The reduced
> `TheoremsBank00ContinueUnfoldBlaster20260718` harness in that same
> workdir still timed out under 180s after `Prepared`. Keep the remaining
> Bank-00 gap off plain integer builtin coverage or equality-map operand
> normalization. A 2026-07-19 runner patch productizes a guarded
> symbolic ADA value-of-asset skeleton scanner for the generated
> `HeadList`/`UnMapData`/`UnIData` branch and rewrites the recognized
> amount to `lovelaceOf xs` before the existing equality-map
> normalization. The fresh replay in
> `/tmp/cabol-bank00-symbolic-ada-20260719` compiled patched
> `Blaster.Optimize.Rewriting.OptimizeApp`, rebuilt generated source,
> `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` under the intentional 120s cap. The copied
> reduced `TheoremsBank00ContinueUnfoldBlaster20260718` harness in that
> workdir also timed out under 180s after `Prepared`. Treat this as
> reusable scanner support, not closure. At that checkpoint the apparent
> Bank-00 blocker was deeper branch-local `State.Return`
> value-map/valid-output proof search; this historical classification is
> superseded by the 2026-07-22 strict `Valid` Bank-00 proof.
> A fresh 2026-07-19 current-HEAD Bank-00 replay after the CTF-01
> `ownDatum` split fix preserved
> `/tmp/cabol-bank00-fresh-20260719` and again rebuilt generated source,
> patched Blaster dependencies, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> full 1200s cap. Current scratch traces in
> `/tmp/cabol-bank00-current-prop-unfold-trace-20260719.log`,
> `/tmp/cabol-bank00-current-residual-unfold-trace-20260719.log`, and
> `/tmp/cabol-bank00-current-continue-unfold-trace-20260719.log` move the
> boundary from two `cabolDataCaseState` goals through zero direct
> residuals to two direct
> `runSteps default (State.Return ... Bool false) 9762` goals. The final
> trace has four `runSteps` / `State.Return` occurrences, two
> `UnMapData`, two `EqualsInteger`, no `LessThanEqualsInteger`, twelve
> each of `HeadList` / `TailList` / `NullList`, and fourteen
> `txInfoSignatoriesToListData` references. A scratch signer split exposes
> `hSource1` as the expected first-signatory equality, but the matching
> real proof still timed out under a 240s cap
> (`/tmp/cabol-bank00-signatory-case-blaster-20260719.log`, `exit=124`),
> and a corrected signer-list simplification trace kept the same printed
> `txInfoSignatoriesToListData` boundary
> (`/tmp/cabol-bank00-signatory-simp-trace3-20260719.log`). A subsequent
> scratch in
> `/tmp/cabol-bank00-symbolic-ada-20260719/bank-00-core-invariant.blaster`
> added a generated-Blaster helper guarded on default semantics, exact
> `State.Return`, fuel `9762`, and the known delayed `IfThenElse` stack;
> `Blaster.Optimize.Rewriting.OptimizeApp` compiled, but
> `CabolBlaster.Theorems` still timed out under a 300s cap after
> rebuilding `Spec`, prep-CEK `Prepared`, and `Obligations`. Do not spend
> another Bank-00 slot on signer splitting, signer-head rewriting,
> signer-list simp, guarded runSteps-return delegation, or broad
> equality-map normalization; the next useful patch is a deeper
> branch-local output/value-map scanner that proves trace movement on
> this exact boundary before it is productized.
> A same-day fresh non-reused current replay in
> `/tmp/cabol-bank00-next-proof/bank-00-core-invariant.blaster` rebuilt
> generated source, patched Blaster dependencies, `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` under a 300s cap. The profile stayed
> nonrecursive at 72,282 UPLC bytes, 891 lines, and 111 builtins.
> `/tmp/cabol-bank00-next-proof-continue-unfold-trace-20260719.log`
> confirms the same direct `runSteps default (State.Return ...)`
> theorem boundary, widened only by unsplit redeemer/signatory cases:
> four `runSteps` / `State.Return`, sixteen `UnMapData`, twelve
> `EqualsInteger`, four `LessThanEqualsInteger`, and sixteen each of
> `HeadList` / `TailList` / `NullList`. Keep the next Bank-00 patch
> state-valued and fuel-accounting: consume exact `State.Return`
> value-map frames into smaller `runSteps` states and require cheap
> trace movement before productizing it. Do not classify this as missing
> source Blasterization.
> A follow-up generated-Blaster runner experiment in
> `/tmp/cabol-bank00-whnf-runsteps/bank-00-core-invariant.blaster` added a
> monadic WHNF direct-`runSteps` fallback and passed
> `make test-blaster-manifest-runner`, but the strict Bank-00 replay still
> timed out only in `CabolBlaster.Theorems` under a 300s cap. The scratch
> trace `/tmp/cabol-bank00-whnf-runsteps-trace-20260719.log` exactly
> matches the current direct-boundary class: four `runSteps default` /
> `State.Return`, sixteen `UnMapData`, sixty-eight `EqualsData`, twelve
> `EqualsInteger`, four `LessThanEqualsInteger`, and sixteen each of
> `HeadList` / `TailList` / `NullList`. The patch was not landed; keep
> Bank-00 away from generic WHNF direct-`runSteps` fallback work unless a
> lower trace first proves movement.
> A later same-day return-like bounded reducer scratch in
> `/tmp/cabol-bank00-return-scan-20260719/bank-00-core-invariant.blaster`
> compiled, but the exercising `blaster (only-optimize: 1); trace_state;
> admit` copy timed out under 420s after prep-CEK `Prepared`, before trace
> emission. A non-optimizer trace still matched the same four raw
> `runSteps default` / `State.Return` goals plus the same value-map/list
> pressure. Do not retry generic limit-selection patches; the remaining
> Bank-00 blocker is a branch-local `State.Return` value-map scanner that
> returns smaller `runSteps` states.
> A narrower same-day state-valued Bool-`IfThenElse` shortcut scratch in
> `/tmp/cabol-bank00-state-valuemap-20260719/bank-00-core-invariant.blaster`
> compiled `OptimizeApp`, but the reduced Bank-00
> `blaster (only-optimize: 1); trace_state; admit` harness timed out after
> prep-CEK `Prepared`, before trace emission (`exit=124` on the 60s
> pipefail rerun). Do not retry branch selection alone; the remaining
> blocker is below the selected branch, in the value-map continuation.
> A follow-up probe in the same workspace showed the selected false branch
> begins with `EqualsData` over two `HeadList` operands; `hSource1 :
> accountOwnerPkh = head` is available after simplification, but theorem-side
> rewriting did not move the CEK probe counters. Corrected ByteString/Data
> equality-map rewriting compiles, but `CabolBlaster.Optimize` remains
> `Undetermined` and the reduced theorem still times out after 420s. Do not
> classify equality-map rewriting alone as a Bank-00 blocker fix.
> A follow-up equality-aware direct `runSteps` reducer also compiles and
> threads the equality map into `State.Eval` known-term folding, but the
> quick optimize target remains `Undetermined` and the exact reduced
> harness still times out after 420s. Keep Bank-00 on the selected
> value-map/list continuation, not another shallow CEK-step wrapper.
> A later same-workspace direct success-expression handoff also fails to
> move the proof boundary: a broad delayed-`IfThenElse` `State.Return`
> shortcut times out under 180s, and a narrower guarded
> `EqualsData (HeadList _) (HeadList _)` equality-map version times out
> under 240s after `Prepared` and `Obligations`, with no trace output in
> either run. Do not classify direct success-expression branch handoff as
> the Bank-00 fix; the blocker now needs an earlier split or a
> state/materializer helper that reaches the selected value-map
> continuation before optimizer timeout. A follow-up current scratch in
> `/tmp/cabol-bank00-state-headeq2-20260719/bank-00-core-invariant.blaster`
> confirmed the fuel accounting: `8` is justified only for the outer
> delayed-`IfThenElse` selection, while the attempted `64`-fuel state jump is
> unsupported. After removing the guessed-fuel and direct-success shortcuts,
> an evaluator-only `EqualsData (HeadList _) (HeadList _)` equality-map
> extension and an equality-aware `IfThenElse` condition-recursion variant
> compiled, but direct `CabolBlaster.Optimize` still reported
> `Undetermined` with no marker, the exact reduced trace timed out under
> 300s after `Prepared`/`Obligations`, and a debug rerun timed out under 180s
> with no `[bank00-eval-head-eq]` marker. Do not retry guessed-fuel
> `State.Return` jumps or standalone head-list equality folding as closure.
> A current-workdir follow-up identified the top visible `State.Return`
> frame as a final `IfThenElse` whose condition slot is already
> `VCon (Const.Data x)`, not a Bool. The sound CEK shortcut is therefore
> `State.Error`, not branch selection. A scratch non-Bool final-builtin
> error hook compiled and left `CabolBlaster.Optimize` `Undetermined`;
> the exact reduced trace harness timed out under 300s before trace output
> (`/tmp/cabol-bank00-nonbool-ite-trace-300-20260719.log`, `exit=124`).
> Keep this unproductized until an earlier contradiction split or lower
> trace demonstrates movement.
> A same-workdir redeemer constructor/tag split follow-up built quickly
> but still left two `isSuccessful` goals, four `runSteps default`
> states, four `State.Return` states, sixteen `UnMapData` sites, 124
> `UnConstrData` sites, and fourteen each of `HeadList`, `TailList`, and
> `NullList`
> (`/tmp/cabol-bank00-redeemer-contradiction-trace-240-20260719.log`,
> `/tmp/cabol-bank00-redeemer-tag-close-trace-240-20260719.log`). Treat
> redeemer/tag contradiction splitting as ruled out for Bank-00 closure;
> the remaining hook is still the selected value-map/list continuation or
> a deeper field/materializer bridge.
> Fresh Bank-01, Bank-07, and Bank-10 replays under the same structural
> mapper profile in `/tmp/cabol-bank01-structural-full-20260717`,
> `/tmp/cabol-bank07-structural-full-20260717`, and
> `/tmp/cabol-bank10-structural-full-20260717` rebuilt generated source,
> patched Blaster dependencies, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> 1200s cap with no `Theorems.olean`. Bank-01 remains nonrecursive at
> 86,899 bytes / 1,069 lines / 157 builtins with a 389-line theorem,
> Bank-07 at 142,939 bytes / 1,736 lines / 247 builtins with a 390-line
> theorem, and Bank-10 at 121,957 bytes / 1,487 lines / 203 builtins with
> a 402-line theorem. Their theorem sources no longer expose the prior
> private mapper `.go` anchors; keep all three on final theorem/proof
> search below the mapper boundary, not source Blasterization or mapper
> residual recovery. A same-workdir Bank-01 structural trace copy,
> `CabolBlaster.TheoremsStructuralTrace20260717`, built and confirmed the
> current residual has moved from the hidden `txInfoInputsToListData.go`
> worker to concrete `ConstDataList [IsData.toData ...]` CEK values plus
> `UnMapData` continuations. A scratch-only generated-Blaster patch that
> normalized CEK `VCon (Data (IsData.toData ...))` and
> `VCon (ConstDataList [...])` values through `cabolKnownToData?` compiled
> `Blaster.Optimize.Rewriting.OptimizeApp`, but
> `CabolBlaster.TheoremsStructuralConstNormBlaster20260717` still timed out
> under 240s with no `.olean`. Do not productize that constant-value
> normalizer alone as Bank-01 closure. A follow-up scratch in
> `/private/tmp/cabol-bank01-structural-eval-probe-20260717/bank-01-deposit.blaster`
> built `CabolBlaster.TheoremsStructuralEvalLayerTrace20260717`,
> `CabolBlaster.TheoremsStructuralIfBoundTrace20260717`,
> `CabolBlaster.TheoremsStructuralTryCatchTrace20260717`, and
> `CabolBlaster.TheoremsStructuralExceptPureTrace20260717`. Eval-layer
> simplification selects `IfThenElse false`; `ifBoundOtherwiseError`
> unfolding reaches a concrete list-head boundary; and narrow
> `tryCatchSome` / `PlutusCore.List.headList` plus sequential
> `pure` / `Except.instMonad` / `Except.pure` unfolding reduces the top
> goals further to `runSteps default (State.Return [...])` over the
> serialized first-input `TxInInfo` value. Keep Bank-01 on CEK
> `State.Return` builtin-frame traversal, not private-worker recognition,
> list-head simplification, or broad builtin unfolding. A later fresh
> Bank-01 replay in
> `/tmp/cabol-bank01-runsteps-return-txinfo-20260717` tried a guarded
> scratch Blaster hook that bridged
> `isSuccessful (runSteps ... (State.Return stack value) fuel)` into the
> existing continuation reducer only for large literal fuel, plus a
> V3 `TxInInfo`-only CEK `IsData.toData` materializer. The generated
> `OptimizeApp` compiled and the run rebuilt `Spec`, prep-CEK
> `Prepared`, and `Obligations`, but the full strict theorem replay timed
> out after the 1200s cap with no `Theorems.olean`; a copied
> `only-optimize: 1` diagnostic theorem also timed out after 420s with no
> residual or `.olean`
> (`/tmp/cabol-bank01-runsteps-return-txinfo-onlyopt-20260717.log`). The
> scratch hook was backed out. Bank-01 is therefore optimizer-scale work
> below the CEK `State.Return` frame boundary, not merely SMT timeout or
> missing TxInInfo materialization. A 2026-07-18 fresh Bank-01 scratch in
> `/tmp/cabol-bank01-head-20260718/bank-01-deposit.blaster` combined the
> old CEK constant-value normalizer with a continuation-local residual
> retry inside `cabolContinueValueSuccessWhnf?`. Patched `OptimizeApp`
> compiled (`/tmp/cabol-bank01-head-cont-retry-optapp2-20260718.log`,
> `exit=0`) and `CabolBlaster.Optimize` built quickly as `Undetermined`
> (`/tmp/cabol-bank01-head-cont-retry-optimize-420-20260718.log`,
> `exit=0`), but `CabolBlaster.Theorems` still timed out under a 900s cap
> after `Spec`, prep-CEK `Prepared`, and `Obligations`
> (`/tmp/cabol-bank01-head-cont-retry-theorems-900-20260718.log`,
> `exit=124`) with no `Theorems.olean`. Do not productize the combined
> normalizer/retry helper as Bank-01 closure. A 2026-07-19 fresh current
> replay in `/tmp/cabol-bank01-current-replay-20260719/bank-01-deposit.blaster`
> rebuilt generated source, patched Blaster dependencies, `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after a 300s cap with no `Theorems.olean`. The
> manifest remains nonrecursive at 86,899 bytes / 1,069 lines / 157 builtins,
> and the generated theorem source is 456 lines. Same-workdir scratch traces
> now refine the lower boundary: a `dsimp`-only copy leaves four direct
> `cabolRunDataListOpResidual` goals, residual unfolding leaves eight
> `cabolContinueValue` goals, and continuation unfolding lowers those to
> eight direct `runSteps default (State.Return ...)` branches with no
> residual/continuation anchors. The matching continuation-unfold proof copy
> timed out under 420s after `Prepared` with no theorem `.olean`. A fresh
> focused replay in
> `/tmp/cabol-bank01-option-cases-20260719/bank-01-deposit.blaster` rebuilt
> generated source, patched dependencies, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> 1200s Lake cap. No `Theorems.olean` was produced, and a separate
> `CabolBlaster.Diagnostics` build in the preserved project succeeded. Keep
> Bank-01 classified as final theorem/proof-search below the CEK
> `State.Return` / value-map traversal boundary, not source Blasterization or
> generated-project prep. A
> post-patch
> `nix develop -c make test-blaster-ctf-09-nix` regression still reports
> `Valid` (`Theorems` 7.9s) with the mapper rewrite active.
> A fresh 2026-07-17 Bank-10 replay in
> `/tmp/cabol-bank10-fresh-20260717` rebuilt generated source, patched
> Blaster dependencies, `Spec`, prep-CEK `Prepared`, and `Obligations`,
> then timed out only in `CabolBlaster.Theorems` after 300s. Follow-up
> raw optimizer instrumentation showed the op-2 residual still reaches a
> projection-chain mapper argument, theorem-prelude `only-optimize` timed
> out after 360s, and a `whnf` reducer produced an invalid `_fvar.328`;
> Bank-10 remains bounded native-asset/value-map continuation proof work
> rather than a missing Blasterization item or shallow projection-chain or
> `whnf` normalization problem.
> A same-day scratch in
> `/tmp/cabol-bank10-valuemap-bridge-20260717/bank-10-transfer.blaster`
> narrowed that boundary: `CabolBlaster.TheoremsTxInfoListChangeTrace`
> builds and changes the op-2 `txInfoInputsToListData.go✝` residual into
> `cabolContinueValue 9790 ... (Bool false)`, but the matching
> `TheoremsTxInfoListChangeBlaster` strict proof variant still timed out
> under a 420s cap with no `.olean`. Keep the next Bank-10 work below the
> post-nullness CEK/value-map continuation; op-2 input-list nullness
> itself is no longer the primary blocker.
> A follow-up trace module
> `CabolBlaster.TheoremsContinueStep12BoolTrace` in the same workspace
> unfolds `cabolContinueValue`, takes twelve bounded CEK steps, reduces
> the `IfThenElse false` builtin wrapper, and lands in the selected
> delayed native-asset/value-map branch with the four `UnMapData`
> continuation sites still present. The matching
> `TheoremsContinueStep12BoolBlaster` proof variant timed out under both
> 420s and warmed 600s caps with no `.olean`, so the next Bank-10 bridge
> is the branch-local `UnMapData -> ConstPairDataList` / value-map
> continuation handoff, not CEK Boolean branch selection.
> Same-workspace scratch proof-fastpath probes then ruled out broad
> `runSteps` success rewriting as the bridge: a direct
> `State.Eval`/`State.Return` success hook compiled but made
> `TheoremsContinueStep12BoolBlaster` report `Falsified` after 73s
> (`/tmp/cabol-bank10-continue-step12-bool-runsteps-success2-scratch-20260717.log`),
> and a safer bounded-96 wrapper around the existing
> `cabolReduceRunStepsApp?` reducer produced no theorem result or
> `.olean` under the 180s scratch cap
> (`/tmp/cabol-bank10-continue-step12-bool-runsteps-bounded96-timeout180-20260717.log`).
> A follow-up `TheoremsContinueStep24BoolTrace` scratch takes twelve more
> deterministic CEK steps and exposes
> `isSuccessful (match 9774, CekMachine.ifBoundOtherwiseError ... with ...)`
> as the next top-level shape, with the `UnMapData` calls still embedded
> in the selected native-asset/value-map branch. The runner now includes
> guarded concrete CEK environment reducers for direct
> `ifBoundOtherwiseError` calls and the generated `.match_1` split; they
> compile in patched `OptimizeApp` and `Basic`, but a patched throwaway
> Bank-10 replay still timed out in
> `CabolBlaster.TheoremsContinueStep24BoolBlaster` at the 240s theorem
> cap after rebuilding `Spec`, prep-CEK `Prepared`, and `Obligations`.
> A follow-up copied `only-optimize` trace with the matcher reducer also
> timed out at the 240s cap after `Spec`, prep-CEK `Prepared`, and
> `Obligations` (`/private/tmp/cabol-bank10-ifbound-match-step24-opttrace-20260717.log`,
> `exit=124`). Keep those reducers as reusable proof support, not Bank-10
> closure.
> A follow-up state-head composition helper now tries the existing
> concrete CEK-state reducers beneath `runSteps.match_1` state arguments:
> direct `ifBoundOtherwiseError` and CEK argument-guard apps can reduce
> before the matcher falls back to `whnf`. Fresh Bank-10 generated
> projects in `/tmp/cabol-bank10-statehead-compile-20260717` and
> `/tmp/cabol-bank10-statehead-opt-20260717` rebuilt patched
> `OptimizeApp`/`Basic`; the optimize replay built
> `CabolBlaster.Optimize` in 1.1s with `Undetermined`, but the profile was
> unchanged at `total=153130`. Scratch
> `CabolBlaster.TheoremsContinueStep24IfBoundTrace` and
> `CabolBlaster.TheoremsContinueStep30IfBoundTrace` modules in
> `/private/tmp/cabol-bank10-valuemap-bridge-20260717/bank-10-transfer.blaster`
> show the top-level `ifBoundOtherwiseError` reduces to direct
> `runSteps default (State.Eval ...) 9766` and then reaches another
> concrete `ifBoundOtherwiseError` at fuel 9764. Keep the helper as
> reusable CEK proof support only; Bank-10 remains the chained
> native-asset/value-map continuation proof, not profile closure.
> The matching current-stack
> `CabolBlaster.TheoremsContinueStep30IfBoundBlaster` copy in
> `/tmp/cabol-bank10-statehead-opt-20260717/bank-10-transfer.blaster`
> still timed out under the 420s shell cap
> (`/tmp/cabol-bank10-statehead-step30-ifbound-blaster-20260717.log`,
> `exit=124`), so Step30 ifBound simplification is also not a Bank-10
> closure bridge.
> A same-day current-head Bank-10 baseline in
> `/tmp/cabol-bank10-direct-continuation-head-20260717/bank-10-transfer.blaster`
> rebuilt generated source, patched dependencies, `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after 420s. A follow-up runner patch lets
> `cabolOptimizeSuccessState?` reduce the state argument under
> `isSuccessful` with the existing guarded `runSteps.match_1` and direct
> `runSteps` reducers before unfolding. Fresh Bank-10 validation in
> `/tmp/cabol-bank10-success-runsteps-statearg-compile-20260717` rebuilt
> patched `OptimizeApp`/`Basic`; the matching theorem replay in
> `/tmp/cabol-bank10-success-runsteps-statearg-theorem-20260717/bank-10-transfer.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> in `CabolBlaster.Theorems` after 420s. Keep this as reusable
> `isSuccessful` state-argument simplification support only, not Bank-10
> closure.
> A follow-up proof-fastpath patch beta-reduces selected
> `runSteps.match_1` branch applications with `headBeta'`, allowing the
> existing direct `runSteps` / `step` reducers to see recursive CEK redexes
> sooner. Fresh Bank-10 validation in
> `/tmp/cabol-bank10-runsteps-match-beta-compile-20260717` rebuilt
> patched `OptimizeApp`/`Basic`; the matching theorem replay in
> `/tmp/cabol-bank10-runsteps-match-beta-theorem-20260717/bank-10-transfer.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then still
> timed out in `CabolBlaster.Theorems` after 420s. The closed-profile
> regression `nix develop -c make test-blaster-ctf-09-nix` still reports
> `Valid` (`Theorems` 6.5s). Keep this as reusable runner simplification
> support only, not Bank-10 closure.
> A follow-up runner patch now adds bounded direct `runSteps` reduction
> using the existing one-step direct reducer, and recognizes
> `UnMapData (IsData.toData txOut)` by projecting the serialized `TxOut`
> value field as `Data.Map txOutValue`. Fresh Bank-10 compile gates in
> `/tmp/cabol-bank10-bounded-runsteps-compile2-20260717` and
> `/tmp/cabol-bank10-txout-unmap-compile-20260717` rebuilt patched
> `OptimizeApp`/`Basic`; matching theorem replays in
> `/tmp/cabol-bank10-bounded-runsteps-theorem-20260717/bank-10-transfer.blaster`
> and
> `/tmp/cabol-bank10-txout-unmap-theorem-20260717/bank-10-transfer.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then still
> timed out in `CabolBlaster.Theorems` after 420s. The shared CTF
> regression `nix develop -c make test-blaster-ctf-09-nix` still reports
> `Valid` (`Theorems` 8.4s) under the legacy list-case profile. Keep
> these as proof support only. Bank-10 remains open on the
> resolved-`TxInInfo` / private-worker native-asset value-map handoff, not
> missing source Blasterization, broad `runSteps` success rewriting, or
> `whnf` normalization.
> A follow-up runner patch recognizes the direct serialized
> `TxInInfo -> txInInfoResolved.txOutValue` path and returns
> `Data.Map txOutValue` for that resolved output value. Fresh Bank-10
> compile validation in
> `/tmp/cabol-bank10-txininfo-valuemap-compile-20260717` rebuilt patched
> `OptimizeApp`/`Basic`; the theorem replay in
> `/tmp/cabol-bank10-txininfo-valuemap-theorem-20260717/bank-10-transfer.blaster`
> rebuilt generated source, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after
> 420s. The copied Step12 trace rebuilt successfully in
> `/tmp/cabol-bank10-txininfo-valuemap-step12-trace-20260717.log` and
> still shows the same four selected-branch `UnMapData` applications,
> with the arguments hidden behind higher-order `dbi_1 (dbi_2 dbi_n)`
> value-map thunks while nearby hypotheses already expose concrete
> `Data.Map tokenMap` matches. Keep this as reusable proof support only;
> the next Bank-10 bridge is the higher-order private-worker/value-map
> thunk, not another direct serialized `TxOut`/`TxInInfo` projection.
> A follow-up local guarded lambda-argument beta-recognition probe
> compiled patched `OptimizeApp`/`Basic` in
> `/tmp/cabol-bank10-lamarg-compile-20260717` and, after moving the
> helper into the first mutual known-data/list/pair recognizer group, in
> `/tmp/cabol-bank10-lamarg-mutual-compile-20260717`. Both fresh theorem
> replays rebuilt generated source, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> 420s cap:
> `/tmp/cabol-bank10-lamarg-theorem-20260717/bank-10-transfer.blaster`
> and
> `/tmp/cabol-bank10-lamarg-mutual-theorem-20260717/bank-10-transfer.blaster`.
> The copied Step12 trace stayed at the same four
> `UnMapData (HeadList (TailList dbi_n))` sites
> (`/tmp/cabol-bank10-lamarg-step12-trace-20260717.log`), and the
> optimizer target remained `Undetermined`
> (`/tmp/cabol-bank10-lamarg-mutual-optimize-20260717.log`). Do not
> promote generic term-level beta recognition alone as the next Bank-10
> bridge.
> Two later local-only probes are also negative. A narrow
> `cabolTermUnMapDataList?` second-field fallback compiled
> `OptimizeApp`/`Basic` in
> `/tmp/cabol-bank10-secondfield-compile-20260717`, but
> `/tmp/cabol-bank10-secondfield-theorem-20260717/bank-10-transfer.blaster`
> still rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then
> timed out only in `CabolBlaster.Theorems` after 420s. A guarded
> source-equality-map amount handoff compiled in
> `/tmp/cabol-bank10-sourceeq-compile-20260717`, but
> `/tmp/cabol-bank10-sourceeq-theorem-20260717/bank-10-transfer.blaster`
> hit the same theorem-phase timeout. The copied Step12 trace
> `/tmp/cabol-bank10-sourceeq-step12-trace-20260717.log` stayed unchanged
> at the four selected-branch `UnMapData` sites (lines 2111, 2246, 2315,
> and 2476), and no `Theorems.olean` was produced. Do not retry either
> probe shape without new trace evidence; target the branch-local
> higher-order value-map thunk.
> A follow-up term-level `UnMapData` evaluator fallback that reused the
> second-field recognizer is also negative. The fresh scratch
> `/tmp/cabol-bank10-term-unmap-bridge-20260717/bank-10-transfer.blaster`
> rebuilt patched `OptimizeApp`, `Prepared`, and `Obligations`; the trace
> module logged to `/tmp/cabol-bank10-term-unmap-trace-20260717.log` but
> still showed the same four selected-branch `UnMapData` sites at lines
> 2097, 2232, 2301, and 2462 under `runSteps default (State.Eval ...)`
> with fuel 9778. The real theorem replay timed out under 420s
> (`/tmp/cabol-bank10-term-unmap-theorems-420-20260717.log`) with no
> `Theorems.olean`; do not retry or promote that term-eval fallback alone.
> A follow-up scratch in
> `/private/tmp/cabol-bank10-headtail-probe-20260717/bank-10-transfer.blaster`
> instrumented the generated proof-fastpath around the `UnMapData`
> evaluator branch, `cabolBoundedValueOfAssetNullListSuccess?`, and the
> op-2 pair-data-list residual reducer. The full theorem replay rebuilt
> through patched optimizer modules, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out under the 300s cap
> (`/private/tmp/cabol-bank10-headtail-probe-theorems-20260717.log`);
> copied Step12 strict-proof and optimize-only variants also timed out
> with no probe lines and no fresh theorem artifact. The head/tail
> bounded-value hook was not reached, so do not productize a standalone
> `HeadList (TailList dbi_n)` / bounded-asset reducer without new trace
> evidence. Bank-10 remains on the branch-local higher-order value-map
> thunk feeding the selected `UnMapData` sites.
> A later throwaway compiler-profile experiment in
> `/tmp/cabol-bank10-inline-bounded-20260717/bank-10-transfer.blaster`
> disabled repeated bounded-asset lookup sharing, removing the generated
> `voab_lookup_fn` / `voab_lookup_pairs` shape and open-coding the
> bounded value scans in the source-level theorem obligation. The replay
> built generated source, patched dependencies, `Spec`, prep-CEK
> `Prepared`, `Obligations`, and `CabolBlaster.Optimize`, but full
> `CabolBlaster.Theorems` still timed out after the 1200s cap with no
> `Theorems.olean`. The temporary CABOL knob was backed out; do not add a
> Bank-10 Make profile for bounded-lookup inlining unless new evidence
> shows it composes with a deeper continuation bridge.
> A same-day Bank-01 side probe adapted the Bank-10 TxInfo-list residual
> classifier. In
> `/tmp/cabol-bank01-current-20260716b/bank-01-deposit.blaster`,
> `TheoremsTxInfoListChangeTrace` and `TheoremsTxInfoListChangeTrace3`
> built and reduced the three final op-2 input-list residual branches to
> `cabolContinueValue 9789 ... (Bool false)` below the concrete
> `txInfoInputsToListData.go` worker. The matching proof copy timed out
> under 420s, and the same proof copy rerun in fresh current-stack
> `/tmp/cabol-bank01-statehead-compile-20260717/bank-01-deposit.blaster`
> after patched `OptimizeApp`/`Basic` rebuilt `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then timed out in
> `CabolBlaster.TheoremsTxInfoListChangeBlaster` under the 420s cap
> (`/tmp/cabol-bank01-statehead-txinfo-list-change-blaster-20260717.log`,
> `exit=124`). Keep Bank-01 on a deeper TxInfo-list worker / CEK
> continuation bridge, not theorem-local op-2 unfolding.
> A follow-up runner patch added a guarded
> `cabolContinueValueSuccess?` entry point and lets `cabolSuccessState?`
> reduce direct `isSuccessful (cabolContinueValue ...)` goals only when
> the existing CEK continuation interpreter can make a concrete step.
> The fresh Bank-01 replay in
> `/tmp/cabol-bank01-continuevalue-compile-20260717/bank-01-deposit.blaster`
> rebuilt patched `OptimizeApp`/`Basic`; the copied
> `CabolBlaster.TheoremsTxInfoListChangeBlaster` proof rebuilt `Spec`,
> prep-CEK `Prepared`, and `Obligations`, then still timed out under the
> 420s theorem cap
> (`/tmp/cabol-bank01-continuevalue-txinfo-list-change-blaster-20260717.log`,
> `exit=124`). The direct continuation reducer is reusable support, not
> Bank-01 closure.
> A later runner patch added term-level `MapData` recognition to
> `cabolTermKnownData?` when the pair-data list argument is known. Fresh
> Bank-01 generated-project validation in
> `/tmp/cabol-bank01-term-mapdata-compile-20260717/bank-01-deposit.blaster`
> rebuilt patched `OptimizeApp` and `Basic`, but the copied
> `CabolBlaster.TheoremsTxInfoListChangeBlaster` proof still timed out
> under the 420s theorem cap after `Spec`, prep-CEK `Prepared`, and
> `Obligations`
> (`/tmp/cabol-bank01-term-mapdata-txinfo-list-change-blaster-20260717.log`,
> `exit=124`). Keep this as reusable proof support, not Bank-01
> closure.
> A generator-side V3 input-list follow-up added
> `cabolTxInfoInputsToListData_nil` / `cabolTxInfoInputsToListData_cons`
> to `CabolBlaster.Spec`; fresh Bank-01 `Spec` validation in
> `/tmp/cabol-bank01-v3-input-list-spec-20260717/bank-01-deposit.blaster`
> built successfully and generated those lemmas. The matching fresh
> prep-CEK Bank-01 theorem replay in
> `/tmp/cabol-bank01-v3-input-list-theorem-20260717/bank-01-deposit.blaster`
> rebuilt `Spec`, `Prepared`, and `Obligations`, then timed out in
> `CabolBlaster.Theorems` after 420s with no `Theorems.olean`. Keep
> Bank-01 open on the private `txInfoInputsToListData.go` worker / CEK
> continuation boundary.
> A follow-up runner patch added direct `runSteps` state-head
> normalization for transparent CEK guards and a WHNF-exposed direct
> `cabolContinueValue` success path that reuses the existing
> frame-by-frame continuation interpreter. Fresh Bank-01 generated
> project validation in
> `/tmp/cabol-bank01-continuation-whnf-compile-20260717/bank-01-deposit.blaster`
> rebuilt patched `OptimizeApp` and `Basic`; the fresh theorem replay in
> `/tmp/cabol-bank01-continuation-whnf-theorem-20260717/bank-01-deposit.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> in `CabolBlaster.Theorems` after 420s with no `Theorems.olean`. Keep
> these as reusable CEK simplification support, not Bank-01 closure. A
> local-only binder-free nonempty op-2 shortcut then compiled
> `OptimizeApp`/`Basic` and replayed Bank-01 in
> `/tmp/cabol-bank01-consprop-20260717/bank-01-deposit.blaster`; it rebuilt
> `Spec`, prep-CEK `Prepared`, and `Obligations`, but
> `CabolBlaster.Theorems` still timed out after 420s with no
> `Theorems.olean`, and the generated theorem stayed byte-identical to the
> continuation-WHNF baseline. The patch was backed out; do not retry the
> `consProp.hasLooseBVars` shortcut as closure without new trace evidence.
> Two additional scratch-only Bank-01 traces are also negative evidence:
> a copied full-theorem `only-optimize: 1` trace in
> `/tmp/cabol-bank01-consprop-20260717/bank-01-deposit.blaster` timed out
> under 180s while replaying only through `Prepared`, with no `.olean`
> artifact
> (`/tmp/cabol-bank01-consprop-onlyopt-trace-20260717.log`), and the
> successful
> `CabolBlaster.TheoremsTxInfoContinueArgTrace20260717` trace in
> `/private/tmp/cabol-bank01-v3-input-list-theorem-20260717/bank-01-deposit.blaster`
> still leaves three top-level `isSuccessful` goals under the private
> `txInfoInputsToListData.go` worker plus twelve `UnMapData`
> continuation anchors after unfolding `runSteps`, `step`,
> `ifArgVOtherwiseError`, and `evalBuiltin`; `ifArgQOtherwiseError` was
> unused. Keep the next Bank-01 work on an isolated post-worker
> continuation branch or a proved worker-to-concrete-list bridge, not
> full-theorem `only-optimize` tracing or bare `ifArgV` / `ifArgQ` /
> `evalBuiltin` unfolding.
> A same-workspace public-list rewrite trace
> `CabolBlaster.TheoremsTxInfoPublicListTrace20260717` built
> successfully, but the generated public V3 `txInfoInputsToListData`
> nil/cons simp lemmas were unused and the trace stayed at the same three
> private-worker-headed goals with twelve `UnMapData` anchors. A
> first-branch-only Blaster scratch
> `CabolBlaster.TheoremsTxInfoFirstBranchBlaster20260717` timed out under
> a 240s shell cap with no `.olean`; its log only reached `Prepared`
> replay. Treat branch splitting and public-list simp rewrites as ruled
> out for Bank-01 closure unless a new bridge changes the residual shape.
> A 2026-07-17 worktree audit also found no committed Blaster branch
> ahead of this worktree; the clean `cabol-blaster-master` sibling is
> `master` behind this branch (`audit/2026-06-17-findings..master` has
> no commits), and the dirty `cabol-midnight-zkir` sibling has no runner,
> CEK patch, Makefile, manifest, or Bank-10 proof changes to port. Keep
> Bank-10 on a narrower branch-local value-map handoff, not
> missed-worktree recovery or broad `runSteps` shortcuts.
> A later instrumentation scratch in
> `/tmp/cabol-bank10-thunk-probe-20260717/bank-10-transfer.blaster`
> added probe logging to the HeadList known-data recognizer, term-level
> `UnMapData` pair-list recognizer, second-field value-map recognizer,
> and `cabolEvalKnownTermValue?` `UnMapData` branch. The manual
> `CabolBlaster.TheoremsTermUnMapTrace` module rebuilt but emitted no
> probe lines because it bypasses Blaster optimizer traversal; the
> instrumented `CabolBlaster.TheoremsContinueStep12BoolBlaster` copy
> reached prep-CEK `Prepared` and timed out under 240s
> (`/tmp/cabol-bank10-thunk-probe-step12-blaster-240-20260717.log`,
> `exit=124`) with no probe lines and no `.olean`. Existing term-level
> recognizers are not being reached by proof search here, so the next
> bridge should expose or materialize the higher-order value-map thunk
> before the current `UnMapData` helper layer.
> A fresh current-run scratch in
> `/tmp/cabol-bank10-current-materializer-20260717/bank-10-transfer.blaster`
> tested that recommendation against the current runner. The generated
> project rebuilt source, patched dependencies, `Spec`, prep-CEK
> `Prepared`, and `Obligations`; a throwaway generated-Blaster patch made
> pure `cabolLookupVar?` use the same string-name fallback as
> `cabolLookupVarState?` and logged `cabolTermUnMapDataList?` hits. The
> copied Step12 proof still timed out under 240s with no probe lines and
> no `.olean`. A current Step42 trace built and eliminated the four
> `UnMapData` anchors, but stopped at one `isSuccessful` goal headed by
> `match 9758, CekMachine.ifBoundOtherwiseError ... "dbi_1" with ...`;
> the matching Step42 proof timed out under 240s with no `.olean`. Keep
> Bank-10 on CEK continuation reduction below that Step42
> `ifBoundOtherwiseError` boundary, not on pure lookup fallback or a
> standalone term-level value-map materializer. Follow-up Step54 and
> Step66 traces in the same preserved workspace both built successfully:
> Step54 reduced the fuel to `9746` with the `SndPair (UnConstrData
> (HeadList ...))` projection still under `ifBoundOtherwiseError`;
> Step66, after an explicit `simp [CekMachine.ifBoundOtherwiseError]`
> plus twelve more CEK unfolds, reduced the fuel to `9735` and exposed a
> deeper builtin-frame continuation ending in `EqualsData` and
> `LeftApplicationToTerm (Var "dbi_8")`. A scratch state-lookup fallback
> did not move Step54, and
> `CabolBlaster.TheoremsContinueStep66IfBoundSimpBlaster` timed out under
> 240s with no `.olean`
> (`/tmp/cabol-bank10-current-materializer-step66-ifbound-simp-blaster-240-20260717.log`,
> `exit=124`). The next bridge should target repeated
> `ifBoundOtherwiseError` / `runSteps.match_1` reduction through builtin
> frames. A follow-up scratch generated-Blaster helper composed
> `runSteps.match_1`, direct `runSteps`, and `ifBoundOtherwiseError`
> state-head reductions under bounded 24-step and 48-step loops. Both
> variants compiled patched optimizer modules and rebuilt `Spec`,
> `Prepared`, and `Obligations`, but
> `CabolBlaster.TheoremsContinueStep66IfBoundSimpBlaster` still timed out
> under 240s with no `.olean`
> (`/tmp/cabol-bank10-step66-bounded-match-blaster-240-20260717.log` and
> `/tmp/cabol-bank10-step66-bounded48-match-blaster-240-20260717.log`).
> Treat that generic bounded-loop reducer as ruled out for productization;
> the next useful Bank-10 hook is more specific handling below the
> `EqualsData` / `LeftApplicationToTerm (Var "dbi_8")` continuation.
> A later branch-local `UnMapData (HeadList (TailList x))` helper,
> guarded by concrete second-field `Data.Map` recognition and wired only
> through `cabolBoundedValueOfAssetElse?`, compiled in the preserved
> Bank-10 value-map bridge workspace, but the Step12 proof copy still
> timed out under 360s after `Prepared` / `Obligations`
> (`/tmp/cabol-bank10-valuemap-branchlocal-step12-blaster-360-20260717.log`,
> `exit=124`) with no `.olean`. Do not productize that branch-local
> value-map thunk helper as closure; Bank-10 remains on the deeper
> Step42/Step66 builtin-frame continuation. Two follow-up generated-only
> Step66 probes in
> `/tmp/cabol-bank10-current-materializer-20260717/bank-10-transfer.blaster`
> also failed to close that boundary. A direct
> `ifBoundOtherwiseError` success-state reducer compiled
> (`/tmp/cabol-bank10-step66-direct-ifbound-opt-20260717.log`,
> `exit=0`), but
> `CabolBlaster.TheoremsContinueStep66IfBoundSimpBlaster` still timed
> out under 300s with no `.olean`
> (`/tmp/cabol-bank10-step66-direct-ifbound-blaster-300-20260717.log`,
> `exit=124`). A narrower `Data` equality-map / `EqualsData` operand
> rewrite compiled
> (`/tmp/cabol-bank10-step66-dataeq-opt-20260717.log`, `exit=0`), but
> the same Step66 proof copy again timed out under 300s with no `.olean`
> (`/tmp/cabol-bank10-step66-dataeq-blaster-300-20260717.log`,
> `exit=124`). Do not promote either helper as Bank-10 closure without a
> new trace showing the final `EqualsData` / `LeftApplicationToTerm`
> continuation actually reduces. A follow-up scratch in
> `/tmp/cabol-bank10-step66-return-bridge-20260717/bank-10-transfer.blaster`
> made `cabolWhnfDispatchValue` normalize
> `VCon (Const.Data (IsData.toData ...))` through `cabolKnownToData?`.
> The patched optimizer rebuilt
> (`/tmp/cabol-bank10-step66-return-bridge-opt-20260717.log`, `exit=0`),
> and the Step66 trace target still built, but
> `CabolBlaster.TheoremsContinueStep66IfBoundSimpBlaster` timed out under
> 300s with no `.olean`
> (`/tmp/cabol-bank10-step66-return-bridge-blaster-300-20260717.log`,
> `exit=124`). The trace
> (`/tmp/cabol-bank10-step66-return-bridge-simptrace-180-20260717.log`)
> retained the same `ifBoundOtherwiseError` stack with `HeadList` /
> `TailList`, `EqualsData`, and `LeftApplicationToTerm (Var "dbi_8")`.
> Treat value-dispatch `KnownToData` normalization as another negative
> Step66 probe unless a future hook changes that continuation shape.
> A 2026-07-18 Step78 follow-up in
> `/tmp/cabol-bank10-step78-20260718/bank-10-transfer.blaster` did change
> that boundary: the theorem-local
> `CabolBlaster.TheoremsContinueStep78IfBoundSimpTrace` built under the
> 240s cap and exposed a concrete
> `PlutusCore.UPLC.BuiltinFunctions.List.headList` match over the
> serialized three-input `ConstDataList` at fuel 9734, followed by the
> same `State.Return` builtin-frame stack containing `UnConstrData`,
> `SndPair`, `TailList`, `HeadList`, `EqualsData`, and
> `LeftApplicationToTerm (Var "dbi_8")`. A scratch generated-Blaster
> reducer for concrete `BuiltinFunctions.List.headList` / `tailList`
> helper applications compiled patched `OptimizeApp`
> (`/tmp/cabol-bank10-step78-listhelper-optapp2-20260718.log`,
> `exit=0`), but
> `CabolBlaster.TheoremsContinueStep78IfBoundSimpBlaster` still timed out
> under 300s after prep-CEK `Prepared`
> (`/tmp/cabol-bank10-step78-listhelper-blaster-300-20260718.log`,
> `exit=124`) with no `.olean`. Keep Bank-10 on a branch-local
> `State.Return` builtin-frame/value-map traversal after the concrete
> input-list head; the helper-list reducer is now productized as reusable
> runner support for known `headList` / `tailList` / `nullList` wrapper
> applications and covered by manifest-runner plus a fresh focused CTF-01
> Nix `Valid` proof smoke. A fresh current-stack Bank-10 replay also builds
> `CabolBlaster.Optimize`, but warmed `CabolBlaster.Theorems` still exits
> 124 after the 1200s cap with no `Theorems.olean`; it is not closure. A
> same-day pp-all trace
> (`/tmp/cabol-bank10-step78-ppall-trace-20260718.log`) confirmed the raw
> theorem head is
> `PlutusCore.UPLC.CekMachine.runSteps.match_1` whose state argument is
> `PlutusCore.UPLC.CekMachine.evalBuiltin.match_1` over the same
> `BuiltinFunctions.List.headList` call. A matcher-level reducer for that
> `evalBuiltin.match_1` shape compiled
> (`/tmp/cabol-bank10-evalmatch-optapp-20260718.log`, `exit=0`), but the
> focused Step78 Blaster copy still timed out under 420s with no theorem
> `.olean` (`/tmp/cabol-bank10-evalmatch-blaster-420-20260718.log`,
> `exit=124`). A narrower direct success hook for
> `runSteps.match_1`/`evalBuiltin.match_1` selecting a literal
> `State.Return stack value` branch also compiled
> (`/tmp/cabol-bank10-directsuccess-optapp-20260718.log`, `exit=0`), but
> the focused theorem again timed out under 420s after `Spec`,
> `Prepared`, and `Obligations`, with no
> `TheoremsContinueStep78IfBoundSimpBlaster.olean`
> (`/tmp/cabol-bank10-directsuccess-blaster-420-20260718.log`,
> `exit=124`). The scratch-only edits were reverted and the scratch
> optimizer rebuilt (`/tmp/cabol-bank10-scratch-revert-optapp-20260718.log`,
> `exit=0`). Do not productize the matcher-level or direct-success hook
> without a new trace showing the `State.Return` value-map continuation
> has actually moved.
> Restoring singleton output-tail splitting, scratch disabling of
> `runSteps.match_1` conditional distribution, and TxInfo residual-state
> normalization changes are ruled out as standalone CTF closure paths;
> keep the legacy list-case prep profile as the focused mitigation for
> CTF-06/07/09.
> Bank-00 is theorem/SMT proof-search after fast warmed
> `CabolBlaster.Optimize`, with fresh selector/output-continuation
> replays plus known TxOut/V3 TxInInfo data-list head and guarded
> CEK-success fastpaths for lambdas, applications, variables,
> force/delay, list/pair/data/integer builtins, `AddInteger`,
> `SubtractInteger`, `UnIData`, and a pure known-signatory list mapper
> normalizer. Fresh exact traces now show the full theorem still stops at
> two `cabolRunDataListOpResidual 9762` signatory-mapper branches before
> the concrete `dbi_12` output-list continuation; simple signatory
> splitting is ruled out as closure. A fresh 2026-07-08 combined runner
> replay in `/tmp/cabol-bank00-nonempty-unidata-codex` rebuilt `Spec`,
> prep-CEK `Prepared`, `Obligations`, and `CabolBlaster.Optimize`, then
> timed out only in `CabolBlaster.Theorems` after the full 1200s cap. An
> unfolded prop trace still has the two residual signatory branches, and
> the copied signatory-split theorem still timed out under 600s. A fresh
> `/tmp/cabol-bank00-output-tail-next` focused gate with the current
> mapped-list emptiness support again rebuilt `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after 1200s. Current traces still leave the two
> signatory op-2 residuals, and a scratch op-2 `whnf` hook over local
> `Recursor.map` workers compiled but left the same trace shape; the
> matching signatory-split proof timed out under 600s. The remaining
> bridge is the concrete `dbi_12` output/data/value continuation or a
> materially deeper semantic helper. A clean 2026-07-16 Bank-00
> legacy-list replay in `/tmp/cabol-bank00-legacy-list-20260716`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then
> `CabolBlaster.Theorems` reported `Falsified` after 288s, so
> `BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1` should not be generalized
> to Bank-00. A separate prep-CEK scratch in
> `/tmp/cabol-bank00-validoutputs-clean-20260716` kept
> `hValidContext18 : cabolValidOutputs ctx` and threaded it through the
> generated output/value simplification lists; it compiled but warmed
> `CabolBlaster.Theorems` still exited 124 after 1200s. Keep Bank-00 on
> a deeper output/data/value CEK bridge rather than aggregate valid-output
> preservation alone. A fresh 2026-07-17 replay in
> `/private/tmp/cabol-bank00-next-20260717/bank-00-core-invariant.blaster`
> copied the current theorem to
> `CabolBlaster.TheoremsSignerSplitOptimizeTrace`, added the known
> signatory split, and replaced the final solver with
> `blaster (only-optimize: 1); trace_state; admit`; it still hit the
> 300s shell cap before producing an optimize trace, with the log stopping
> after prep-CEK `Prepared`
> (`/private/tmp/cabol-bank00-signer-split-opttrace-20260717.log`,
> `exit=124`). Do not spend another Bank-00 pass on theorem-level signer
> splitting or `only-optimize` tracing as a closure path;
> fresh 2026-07-15 current-run Bank-01 and Bank-04 optimize replays in
> `/private/tmp/cabol-bank01-current-run-20260715b/bank-01-deposit.blaster`
> and
> `/private/tmp/cabol-bank04-current-run-20260715b/bank-04-lifecycle.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> in generated `CabolBlaster.Optimize` after 300s. Bank-01 reached
> `progress@35159000` for the current nonrecursive 86,899-byte /
> 1,069-line / 157-builtin profile, with app traversal led by
> `CekMachine.step.match_3`, `evaluateBuiltinFunction.match_1`,
> `ifBoundOtherwiseError`, `runSteps`, and `runSteps.match_1`. Bank-04
> reached `progress@25204000` for the current nonrecursive 126,806-byte /
> 1,547-line / 220-builtin profile, with the same CEK-step/builtin/runSteps
> family dominant. A fresh 2026-07-16 strict Bank-04 replay in
> `/tmp/cabol-bank04-e28fff39/bank-04-lifecycle.blaster` rebuilt patched
> Blaster dependencies, `Spec`, prep-CEK `Prepared`, and `Obligations`,
> then timed out only in `CabolBlaster.Theorems` after the full 1200s
> Lake cap. No `Theorems.olean` was produced; `Spec`, `Prepared`, and
> `Obligations` build artifacts are present. This reclassifies the
> current strict Bank-04 gate as final theorem/proof-search work under
> the latest runner stack, while the older traced optimize diagnostic
> remains separate evidence for optimizer-scale shape. A 2026-07-17
> scratch trace in the same workspace built
> `CabolBlaster.TheoremsCurrentTrace` and
> `CabolBlaster.TheoremsCurrentTraceSimp`; final `simp` only removed the
> `have x := ctx` wrapper and left six direct `isSuccessful` goals. The
> matching `CabolBlaster.TheoremsCurrentSimpProof` copy still exited 124
> under a 300s shell cap after replaying prep-CEK `Prepared`, so final
> wrapper simplification is trace hygiene rather than Bank-04 closure. A
> 2026-07-18 corrected `.prop` trace in the current structural-mapper
> workspace
> `/tmp/cabol-bank04-structural-full-20260717/bank-04-lifecycle.blaster`
> builds `CabolBlaster.TheoremsBank04PropTrace20260718` and reaches six
> raw `runSteps default (State.Return ...) 9789` success matches with no
> direct `cabolRunDataListOpResidual`, `cabolContinueValue`, or private
> mapper anchors, six `UnMapData` sites, and 414 `UnConstrData`
> occurrences (`/tmp/cabol-bank04-prop-trace-20260718.log`). The real
> proof copy, `CabolBlaster.TheoremsBank04PropBlaster20260718`, exited
> 124 under a 420s cap after `Prepared`, with no `.olean`
> (`/tmp/cabol-bank04-prop-blaster-420-20260718.log`). Bank-04 is now
> classified at the same branch-local CEK `State.Return`
> builtin-frame/value-map boundary as Bank-05/09/10, with the heaviest
> current `UnConstrData` pressure; avoid more wrapper cleanup, source
> Blasterization, mapper recovery, or shallow raw-match reducers. A
> 2026-07-19 `State.casesOn`/runSteps scrutinee reducer scratch compiled
> `OptimizeApp` and `Basic`, but the rebuilt trace in
> `/tmp/cabol-bank04-statecases-runsteps-trace-20260719.log` was unchanged
> from the prior Bank-04 `.prop` trace, so do not productize that shallow
> hook. A same-workspace follow-up raised `cabolRunStepsReducerLimit` from
> 24 to 96 in generated `OptimizeApp.lean`; `OptimizeApp` compiled and
> the trace target rebuilt, but
> `/tmp/cabol-bank04-runsteps-limit96-prop-trace-240-20260719.log`
> stayed at the same counts: six `runSteps default`, six `State.Return`,
> 414 `UnConstrData`, six `UnMapData`, 120 `EqualsData`, and 24 each of
> `HeadList` / `TailList` / `NullList`. Bank-04 still needs a
> branch-local CEK builtin-frame/value-map bridge, not a generic
> `runSteps` reducer-budget increase. A
> fresh 2026-07-16 Bank-05 current-stack replay in
> `/tmp/cabol-bank05-current-20260716` now builds `CabolBlaster.Optimize`
> with `Optimize.olean` present, but warmed `CabolBlaster.Theorems` still
> times out after 1200s with no `Theorems.olean`; Bank-05 is now
> classified as final theorem/proof-search work under the current runner,
> not generated-optimizer build work. A 2026-07-17 scratch
> `CabolBlaster.TheoremsBank05SimpAllProof` copy kept the existing
> `simp_all` trace prelude and replaced the trace/admit tail with
> `blaster (timeout: 10)`, but it also exited 124 under a 300s shell cap
> after replaying `Prepared`; the admitted `simp` and `simp_all` traces
> both remain at six `match
> applied_bank_05_misconfiguration_fake_config_defect.prop ...` goals.
> Do not spend another Bank-05 pass on final `simp`/`simp_all`
> pre-normalization alone. A same-workspace Bank-05 redeemer-field split
> probe built `CabolBlaster.TheoremsBank05RedeemerTrace` and produced
> `TheoremsBank05RedeemerTrace.olean` plus a 4,665-line trace, but the
> matching strict `CabolBlaster.TheoremsBank05RedeemerProof` copy exited
> 124 under a 420s cap after replaying `Prepared`, with no proof
> `.olean`. Do not productize redeemer-field splitting alone as Bank-05
> closure; the remaining work is a smaller residual theorem/proof
> bridge. A 2026-07-18 corrected `.prop` trace in the current
> structural-mapper Bank-05 workspace
> `/tmp/cabol-bank05-structural-full-20260717/bank-05-misconfiguration.blaster`
> builds `CabolBlaster.TheoremsBank05PropTrace20260718` and removes the
> old `match applied_bank_05...prop` layer plus all direct
> `cabolRunDataListOpResidual`, `cabolContinueValue`, and private
> `txInfoInputsToListData.go` anchors. The remaining boundary is six
> direct `runSteps default (State.Return ...) 9789` goals with 18
> `UnMapData` sites. The matching real proof copy,
> `CabolBlaster.TheoremsBank05PropBlaster20260718`, exited 124 under a
> 420s cap after replaying `Prepared` and produced no `.olean`; a
> theorem-local CEK `runSteps`/`step` unfold trace also builds but stays
> in the same `State.Return` class. The next Bank-05 hook is a
> branch-local raw `runSteps` / `State.Return` value-map continuation
> reducer, not mapper/list recovery, final pre-normalization, or
> redeemer-field splitting. A follow-up Bank-05 expression inspector
> shows the apparent raw match elaborates as an `mdata`-wrapped
> `PlutusCore.UPLC.Utils.fromHaltState.match_1` application rather than
> `State.casesOn`/`State.rec`
> (`/tmp/cabol-bank05-expr-inspect6-20260718.log`). A sound scratch
> generated-Blaster helper for exact `fromHaltState.match_1`
> `Halt => True` / `other => False` branches compiled, but the
> full-theorem `only-optimize` diagnostic still timed out under 300s with
> no `.olean`
> (`/tmp/cabol-bank05-fromhalt-hook-onlyopt-300-20260718.log`). Unsound
> `return True` and explicit hit-probe variants also timed out under
> 180s/120s without closing or raising the hook diagnostic
> (`/tmp/cabol-bank05-fromhalt-trueprobe-onlyopt-180-20260718.log`,
> `/tmp/cabol-bank05-fromhalt-hitprobe-onlyopt-120-20260718.log`). Do not
> productize a raw `fromHaltState` matcher reducer as Bank-05 closure;
> the timeout occurs before that goal-app hook is reached. A 2026-07-19
> theorem-local source-output split in the same structural Bank-05
> workspace added `hSource11IndexedAddress` and
> `hSource11IndexedLovelace` after redeemer-field normalization, but
> `/tmp/cabol-bank05-outputfact-runsteps-trace-20260719.log` stayed at the
> same six `runSteps default (State.Return ...) 9789` goals with unchanged
> residual counts: 18 `UnMapData`, 138 `EqualsData`, 42 `EqualsInteger`,
> and 24 each of `HeadList`/`TailList`/`NullList`. Do not promote
> theorem-side attacker-output fact splitting as a Bank-05 bridge. A
> follow-up first-frame audit identified the first shared raw CEK redex in
> the six Bank-05 branches as
> `State.Return (RightApplicationOfValue (VBuiltin IfThenElse [] ...) ::
> rest) (VCon (Const.Bool false))`, visible in
> `/tmp/cabol-bank05-structural-prop-trace-20260718.log` at lines 516,
> 3243, 5972, 8704, 11437, and 14172, and again after local CEK unfolding
> in `/tmp/cabol-bank05-outputfact-runsteps-trace-20260719.log` at fuel
> 9785. A scratch generated `OptimizeApp.lean` hook matched exactly this
> prefix and used `cabolKnownCekStep?` to return the one-step smaller
> `runSteps` state with decremented literal fuel. The helper compiled, but
> `CabolBlaster.TheoremsBank05PropOnlyOpt20260718` still timed out under a
> 360s cap before emitting `trace_state`, with no `.olean`
> (`/tmp/cabol-bank05-ifthenelse-one-step-onlyopt-360-20260719.log`). Do
> not land a standalone `RightApplicationOfValue IfThenElse` one-step
> fast path as Bank-05 closure; the next useful reducer must cheaply move
> the lower value-map/list traversal or prove movement before the full
> `only-optimize` theorem copy. A scratch Bank-01
> `ifBoundOtherwiseError.match_1` / direct-app reducer compiled, but
> direct `CabolBlaster.Optimize` still
> timed out after 300s with no `Optimize.olean`; it reduced only the narrow
> matcher samples and left broader CEK execution heads dominant. Bank-01
> and Bank-04 were therefore CEK optimizer/proof-shape scale at that
> checkpoint, not source Blasterization. A follow-up productized a guarded
> CEK `runSteps` one-step reducer in the Blaster manifest runner. The
> fresh non-reused Bank-01 replay in
> `/private/tmp/cabol-bank01-runsteps-runner-20260715/bank-01-deposit.blaster`
> built patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`,
> `Obligations`, and `CabolBlaster.Optimize` in 173s under the 300s cap.
> `Optimize.olean` is present; `Theorems.olean` is still absent because
> strict theorem closure remains open. Keep Bank-01 on final theorem /
> CEK builtin-tail proof work rather than generated-optimizer or source
> Blasterization work; Bank-04 strict-gate reclassification is covered by
> the current 2026-07-16 replay above. A later Nat-literal match-gate
> follow-up expanded the existing
> direct constructor match fast path so literal `Nat` discriminants pass
> `allMatchDiscrsAreCtor`. The fresh Bank-01 traced optimize replay in
> `/private/tmp/cabol-bank01-natmatch-trace-20260715/bank-01-deposit.blaster`
> built `CabolBlaster.Optimize` in 163s with `Optimize.olean` present,
> replacing the earlier trace-only timeout; the same-stack strict Bank-01
> run in
> `/private/tmp/cabol-bank01-natmatch-20260715/bank-01-deposit.blaster`
> still timed out in `CabolBlaster.Theorems` after 1200s with no
> `Theorems.olean`. A fresh Bank-04 optimize replay in
> `/private/tmp/cabol-bank04-natmatch-20260715/bank-04-lifecycle.blaster`
> still timed out in generated `CabolBlaster.Optimize` after 300s, so
> Bank-04 remains optimizer-scale CEK residual work. A follow-up
> generated-workspace Bank-04 `runSteps.match_1` reducer prototype
> compiled but still timed out in `CabolBlaster.Optimize` after 300s with
> no `Optimize.olean`; do not promote that matcher bridge by itself.
> A Bank-01 final-theorem trace copy in
> `/private/tmp/cabol-bank01-natmatch-20260715/bank-01-deposit.blaster`
> showed the theorem prelude reaches three residual `isSuccessful`
> branches, all differing only by the bank input datum constructor. A
> scratch copy that left that datum symbolic reduced the trace to one
> residual branch, but the matching `blaster (timeout: 10)` proof copy
> still timed out under a 300s shell cap with no theorem `.olean`; simple
> bank-input-datum branch pruning is proof-shape progress, not Bank-01
> closure. 2026-07-16 Bank-01 runner follow-ups added safe fresh/full-arity
> environment-bound builtin recognition, residual list-op success bridges,
> `Term.Error` CEK handling, symbolic `IfThenElse` state branching, Nat
> `OfNat.ofNat` fuel recognition, terminal `Basic` `runSteps` retry
> ordering, and a guarded final-eta `FstPair` / `SndPair` `PairData`
> projection shortcut. Fresh non-reused replays through
> `/tmp/cabol-bank01-pair-20260716/bank-01-deposit.blaster` rebuilt
> patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after
> 300s. No `Theorems.olean` was produced. The final current residual moved
> to `CekMachine.step.match_3` over a CEK `UnIData` value-argument
> continuation, so Bank-01 remains final theorem/CEK builtin-tail proof
> work, not missing source Blasterization or generated optimizer build. A
> later fresh 2026-07-16 replay in
> `/tmp/cabol-bank01-argmatch-20260716/bank-01-deposit.blaster`
> productized direct WHNF-backed reducers for generated
> `CekMachine.step.match_3` and `CekMachine.runSteps.match_1` apps plus
> CEK builtin-tail dispatch normalization for observed builtin eta
> payloads and generated `ifArgV/ifArgQOtherwiseError` guards. It rebuilt
> patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then still timed out only in `CabolBlaster.Theorems`
> after 300s with no `Theorems.olean`. The final replay produced no
> `cabol-reduce-match.log`; the profile reached `progress@31274000`, with
> 2,508 app-traversal samples. Bank-01 therefore remains final theorem /
> CEK builtin-evaluation and `runSteps` proof work rather than source
> Blasterization, generated optimizer build, or generic `step.match_3`
> reduce-match closure. A later fresh 2026-07-16 current-stack Bank-01
> replay in `/tmp/cabol-bank01-current-20260716b/bank-01-deposit.blaster`
> includes the evaluator-dispatch compaction and guarded
> `runSteps.match_1` / `Bool.ifThenElse` runner support from HEAD. It
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> only in `CabolBlaster.Theorems` after the full 1200s Lake cap with no
> `Theorems.olean` and no reduce-match log. The final theorem profile
> reached `progress@51237000`, with app traversal led by `runSteps`,
> `List.cons`, `Blaster.dite'`, `Data.Constr`, and `ifThenElse`. A scratch
> trace copy in `/tmp/cabol-bank01-current-trace-20260716b.log` built in
> 6.4s and leaves three concrete `isSuccessful` goals after the theorem
> prelude. A deeper scratch trace in
> `/tmp/cabol-bank01-current-dsimp-trace-20260716c.log` expands those to
> three datum-constructor branches, each starting at
> `cabolRunDataListOpResidual 9789` over the private V3
> `txInfoInputsToListData.go` worker. A direct Lean environment query
> confirms the generated worker names already have an exact `go`
> component, so private mapper recognition is not missing. Keep Bank-01
> on final theorem/proof-search, not missing Blasterization or generated
> setup. A fresh non-reused HEAD replay in
> `/tmp/cabol-bank01-head-trace-20260716/bank-01-deposit.blaster`
> rebuilt patched dependencies, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` under a
> 300s cap with no `Theorems.olean`. Its final profile reached
> `progress@21377000`, led by `runSteps`, `Blaster.dite'`, `List.cons`,
> `Eq`, and `ifThenElse`; this is the same final theorem/proof-search
> classification at HEAD.
> Bank-09's
> residual-error proof is now
> classified as a hand-isolated negative control, and a scratch
> direct-recursive V3 input-mapper probe removes the private `go✝`
> boundary only for the isolated three-input mapper case, leaving the full
> theorem open below the mapped-input CEK continuation. A fresh
> non-reused 2026-07-08 Bank-09 replay in
> `/tmp/cabol-bank09-next-bridge` still rebuilds `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then times out only in
> `CabolBlaster.Theorems` after the 1200s Lake cap; a trace-only scratch
> copy leaves six `cabolRunDataListOpResidual 9776` goals over V3
> `txInfoInputsToListData.go`, zero output-mapper anchors, twelve
> `UnMapData` occurrences, and the concrete output-list environment at
> `dbi_13`. A current-run explicit list-normalized trace removes the
> direct residual terms but still leaves six `isSuccessful` branches
> below twelve `cabolContinueValue 9776` anchors; the matching normalized
> theorem times out under a 300s cap with no `.olean`, so Bank-09 remains
> prepared-CEK/value continuation proof-bridge work rather than source
> Blasterization; Bank-10 now has
> exact-one output-count and unique-output lovelace lowering in generated
> UPLC but still times out in `CabolBlaster.Theorems` after
> preparation/obligations, with the
> current pair-data mapper fast path ruled out as closure. A follow-up
> Bank-10 generated-theorem normalization rewrites indexed script-hash
> projections into broad input/output script-hash aggregate hypotheses
> and simplifies selected script-hash constants, pruning the trace to the
> residual exploit branch, but a stronger source-equality probe still
> timed out under 600s. A follow-up runner-side `UnMapData` /
> `cabolRunUnMapDataResidual` fast path compiled and rebuilt `Spec`,
> prep-CEK `Prepared`, and `Obligations`. A fresh current-stack strict
> replay in `/tmp/cabol-bank10-current-codex/bank-10-transfer.blaster`
> again rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then
> timed out only in `CabolBlaster.Theorems` after the full 1200s Lake
> cap; a current-run explicit list-normalized theorem copy removes direct
> `cabolRunDataListOpResidual` terms and leaves one `isSuccessful` branch
> below two `cabolContinueValue 9790` anchors, five TxInfo
> list-normalization references, four native-asset `UnMapData`
> occurrences, and the value-total equality facts. The matching normalized
> theorem still times out under 300s after `Prepared` replay with no
> `.olean`; adding indexed per-slot account-token facts for Bank-10
> produces `hSource8IndexedAsset`, `hSource9IndexedAsset`,
> `hSource12IndexedAsset`, and `hSource13IndexedAsset`, and the theorem
> generator now emits those bounded indexed native-asset facts in the
> same first-policy/first-token scan shape as the compiled lookup when
> linkage value-map bounds are present. A regenerated current workdir in
> `/tmp/cabol-bank10-bounded-indexed2-codex/bank-10-transfer.blaster`
> builds `CabolBlaster.Obligations`, but a direct strict
> `CabolBlaster.Theorems` replay still times out after 1200s
> (`exit=124`) with no `Theorems.olean`. Bank-10 is past source
> Blasterization and the recursive-vs-bounded indexed fact mismatch, but
> remains a value-map continuation/proof-search bridge. A fresh
> `/tmp/cabol-bank10-bdata-codex/bank-10-transfer.blaster` replay with
> constant data constructor/projection CEK reducers for `MapData`,
> `ListData`, `IData`, `BData`, `UnListData`, and `UnBData` compiled the
> patched `OptimizeApp` and rebuilt `Spec`, prep-CEK `Prepared`, and
> `Obligations`, but direct strict `CabolBlaster.Theorems` still timed
> out after the full 1200s cap (`exit=124`) with no `Theorems.olean`.
> Keep those reducers as reusable support, not Bank-10 closure. Fresh
> opt-trace evidence from
> `/tmp/cabol-bank10-opttrace-bdata-codex/bank-10-transfer.blaster`
> then rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, but
> generated `CabolBlaster.Optimize` timed out after 300s with no
> `Optimize.olean`. The trace reached `progress@5789000`, with about
> 1.07M function-property checks / 956k misses, 536k opaque fallbacks,
> and 452k structural-cache stores; app/fallback samples are dominated by
> `List.cons`, CEK environments/frames, Data constructors/wrappers, and
> TxInfo serializer workers. Treat Bank-10 as structural optimizer /
> CEK-value continuation work over full context/Data payloads, not
> missing source Blasterization or a single remaining data builtin. A
> 2026-07-09 private generated-mapper recognizer scratch in
> `/private/tmp/cabol-bank10-next-bridge/bank-10-transfer.blaster`
> compiled `Blaster.Optimize.Rewriting.OptimizeApp` but did not close the
> real theorem: `CabolBlaster.Theorems` still timed out under a 300s cap
> after prep-CEK `Prepared`
> (`/private/tmp/cabol-bank10-private-mapper-theorems-300.log`). Do not
> promote private `txInfo*ToListData.go` name-string recognition as
> Bank-10 closure. A fresh 2026-07-16 Bank-10 current-stack trace replay
> in `/tmp/cabol-bank10-current-20260716` rebuilt patched Blaster
> dependencies, `Spec`, prep-CEK `Prepared`, `Obligations`, and
> `CabolBlaster.Optimize`; `Optimize.olean` is present and the final
> optimizer profile finishes at `total=153130` for the current
> 121,957-byte / 1,486-line UPLC profile and 402-line theorem. A warmed
> `timeout 1200 lake build CabolBlaster.Theorems` replay exited 124 with
> no `Theorems.olean`. Bank-10 is therefore final theorem/proof-search
> work under the latest runner, not generated optimizer, source
> Blasterization, prep-CEK, obligations, or malformed theorem generation.
> A same-workdir scratch trace
> `/tmp/cabol-bank10-current-dsimp-trace-20260716c.log` exact-unfolds the
> prepared prop and still starts at one `cabolRunDataListOpResidual 9790`
> over the private V3 `txInfoInputsToListData.go` worker, with the
> native-asset/value-map continuation below it. This keeps Bank-10 on the
> bounded value-map continuation/proof-search bridge rather than another
> shallow mapper recognizer. A later fresh non-reused
> `/tmp/cabol-bank10-txinfo-residual-norm-20260716/bank-10-transfer.blaster`
> replay with the TxInfo residual-normalization runner rebuilt patched
> `OptimizeApp`, `Spec`, prep-CEK `Prepared`, and `Obligations`, then
> timed out only in `CabolBlaster.Theorems` after the full 1200s Lake cap
> with no `Theorems.olean`. The final theorem profile reached
> `progress@63383000`, and app traversal remained led by `List.cons`,
> `runSteps`, `Data.Constr`, `toData`, and `BData`; this is a negative
> Bank-10 result for shallow TxInfo residual normalization, not proof
> closure. A follow-up nested known-ledger serializer compaction probe in
> `/tmp/cabol-bank10-known-ledger-20260716/bank-10-transfer.blaster`
> rebuilt patched `OptimizeApp`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> full 1200s cap with no `Theorems.olean`. Its optimize-trace replay in
> `/tmp/cabol-bank10-known-ledger-opttrace-20260716/bank-10-transfer.blaster`
> finished at the same `total=153130` optimizer profile as the current
> baseline, so that experimental runner patch was backed out and should
> not be retried as-is. A follow-up generic `List.isEmpty` known-list
> reducer probe in
> `/tmp/cabol-bank10-listisempty-20260716/bank-10-transfer.blaster`
> compiled patched `OptimizeApp`, rebuilt `Spec`, prep-CEK `Prepared`,
> and `Obligations`, then timed out in `CabolBlaster.Theorems` under a
> 300s cap with no `Theorems.olean`. Direct `fn=List.isEmpty` traversal
> samples only changed from 13 to 12 versus the current Bank-10 baseline,
> while traversal stayed under CEK `runSteps` / `State.Return`,
> `List.cons`, `Data.Constr`, and `toData`. The experimental runner patch
> was backed out; do not retry generic `List.isEmpty` reduction as the
> next Bank-10 bridge without new trace evidence. A scratch
> `TheoremsTimeout60.lean` copy in
> `/tmp/cabol-bank10-current-20260716/bank-10-transfer.blaster` raised
> only the final `blaster` tactic timeout from 10s to 60s and was stopped
> after the profile climbed past `progress@32387000` on the same
> CEK/list/data traversal family, with no `TheoremsTimeout60.olean`.
> Treat simple solver-time tuning as a ruled-out Bank-10 bridge; target a
> bounded native-asset/value-map continuation helper instead.
> A fresh 2026-07-16 op-2 normalization guard probe in
> `/tmp/cabol-bank10-op2-skip-20260716/bank-10-transfer.blaster` rebuilt
> patched `OptimizeApp`, `Spec`, prep-CEK `Prepared`, and `Obligations`,
> then timed out only in `CabolBlaster.Theorems` after the full 1200s
> Lake cap with no `Theorems.olean`. The probe skipped recursive
> known-TxInfo data-list serializer expansion for
> `cabolRunDataListOpResidual` operation `2`; the final profile still
> reached `progress@82496000` with CEK `runSteps` / `State.Return`,
> `List.cons`, `Data.Constr`, `Data.Map`, and `toData` leading the trace.
> A follow-up fresh `test-blaster-ctf-06-nix` run with that broad skip
> regressed the known CTF-06 strict gate by timing out in
> `CabolBlaster.Theorems` after the full 1200s cap, so the runner change
> was reverted and must not be promoted without a much narrower proof.
> A private worker-prefix recognizer was also not promoted because
> generated names already include an exact `go` component, and a scratch
> one-step TxInfo list normalizer in the same workspace timed out under a
> 900s cap at `progress@66722000` with no `Theorems.olean`. Keep Bank-10
> open for the bounded native-asset/value-map continuation bridge rather
> than more shallow TxInfo list normalization. A fresh 2026-07-17 raw
> optimizer probe in `/tmp/cabol-bank10-fresh-20260717/bank-10-transfer.blaster`
> confirmed the remaining op-2 miss is a projection-chain mapper argument;
> theorem-prelude `only-optimize` still timed out after 360s and a
> `whnf`-based reducer produced invalid free variable `_fvar.328`, so do
> not retry projection-chain or `whnf` residual normalization as closure.
> A fresh Bank-10 legacy-list profile replay in
> `/tmp/cabol-bank10-legacy-list-20260716-codex` failed earlier, during
> `CabolBlaster.Prepared`, with Lean deep recursion inside
> `cabolOptimizePrepSpecialized` / `cabolRunPairDataListOp`; unlike
> CTF-06/07/09, Bank-10 must stay on the normal prep-CEK profile. A
> same-workdir multi-argument private-worker list recognizer compiled and
> rebuilt `CabolBlaster.Optimize` with the unchanged `total=153130`
> profile, then still timed out under a warmed 300s theorem replay, so it
> is not closure.
> A later current-head baseline in
> `/tmp/cabol-bank10-direct-continuation-head-20260717/bank-10-transfer.blaster`
> and a patched replay in
> `/tmp/cabol-bank10-success-runsteps-statearg-theorem-20260717/bank-10-transfer.blaster`
> both rebuilt through `Spec`, prep-CEK `Prepared`, and `Obligations`,
> then timed out only in `CabolBlaster.Theorems` after 420s. The patched
> runner now reduces `isSuccessful` state arguments with existing guarded
> `runSteps` state reducers before unfolding, but Bank-10 remains
> proof-search work below the native-asset/value-map continuation.
> A later runSteps-match beta-reduction patch compiled on Bank-10 in
> `/tmp/cabol-bank10-runsteps-match-beta-compile-20260717`, but the
> theorem replay in
> `/tmp/cabol-bank10-runsteps-match-beta-theorem-20260717/bank-10-transfer.blaster`
> still timed out after rebuilding `Spec`, prep-CEK `Prepared`, and
> `Obligations`; CTF-09 remained `Valid` under the legacy list-case
> focused gate. Bank-10 is still below the branch-local value-map
> continuation.
> A fresh 2026-07-15 current-stack Bank-04 optimize
> trace in
> `/private/tmp/cabol-bank04-current-trace-20260715/bank-04-lifecycle.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> in generated `CabolBlaster.Optimize` after 300s for the current
> nonrecursive 126,806-byte / 1,547-line / 220-builtin profile. The
> trace reached `progress@27427000`, with 4.73M function-property
> checks, 2.36M opaque fallbacks, 2.47M structural-cache stores, and
> app/fallback samples dominated by `List.cons`, Data constructors and
> wrappers, CEK environments/frames, and TxInfo serializers. Bank-04 is
> therefore still structural optimizer/proof-shape scale, not missing
> source Blasterization. A fresh 2026-07-15 Bank-05 optimize trace in
> `/private/tmp/cabol-bank05-current-trace-20260715/bank-05-misconfiguration.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> in generated `CabolBlaster.Optimize` after 300s for the current
> nonrecursive 142,163-byte / 1,726-line / 246-builtin profile. The last
> complete profile reached `progress@41288000`, with 7.12M
> function-property checks, 3.55M opaque fallbacks, 3.68M
> structural-cache stores, and app/fallback samples dominated by the same
> `List.cons` / Data / CEK environment-frame / TxInfo serializer family.
> Bank-05 is likewise structural optimizer/proof-shape scale, not source
> Blasterization. A fresh 2026-07-15 current-stack Bank-09 strict replay
> in
> `/private/tmp/cabol-bank09-yolo-current-20260715/bank-09-twin-bank.blaster`
> rebuilt prep-CEK `Prepared` and `Obligations` for the nonrecursive
> 187,522-byte / 2,263-line / 317-builtin profile, then timed out only in
> `CabolBlaster.Theorems` after the 300s cap with no `Theorems.olean`.
> A same-workdir output-credential split probe built and exposed the
> expected bank/account script-hash contradictions, but after local
> contradiction cleanup it still expanded the trace to ten residual
> branches, and the matching `CabolBlaster.TheoremsOutputAddrBlaster`
> proof timed out under a 300s cap with no theorem `.olean`; do not
> classify output-address splitting as the missing Bank-09 bridge.
> A same-day env-compaction replay in
> `/private/tmp/cabol-bank09-env-runner-20260715/bank-09-twin-bank.blaster`
> built patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after 300s
> with no `Theorems.olean` / `Optimize.olean`. The final profile reached
> `progress@40984000`; samples still sat under `step.match_3`,
> `ifBoundOtherwiseError`, `evaluateBuiltinFunction.match_1`, `runSteps`,
> and 946 `runSteps.match_1` reduce-match entries. Do not classify CEK
> environment constructor compaction as the missing Bank-09 bridge either.
> A fresh 2026-07-16 TxInfo residual-normalization optimizer replay in
> `/tmp/cabol-bank09-txinfo-residual-norm-20260716/bank-09-twin-bank.blaster`
> builds patched `OptimizeApp`, `Spec`, prep-CEK `Prepared`,
> `Obligations`, and `CabolBlaster.Optimize` with `Optimize.olean`
> present; the final optimize profile finishes at `total=151873`. Keep
> Bank-09 strict-open for the mapped-input CEK/value continuation theorem,
> not generated optimizer setup. A fresh non-reused 2026-07-16
> current-stack strict replay in
> `/tmp/cabol-bank09-current-strict-20260716/bank-09-twin-bank.blaster`
> rebuilt patched Blaster dependencies, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> full 1200s Lake cap with no `Theorems.olean`. The final theorem profile
> reached `progress@46420000`; app traversal still sat under CEK
> `runSteps` / `step` / `State.Return`, builtin evaluation, `List.cons`,
> and Data/TxInfo serialization heads. Keep Bank-09 classified as final
> theorem/proof-search over the mapped-input CEK/value continuation, not
> source Blasterization, generated setup, or shallow TxInfo residual
> normalization. A same-workdir 2026-07-17 trace
> `/tmp/cabol-bank09-current-trace-20260717.log` reproduces six
> `isSuccessful (cabolRunDataListOpResidual 9776 ...)` branches over the
> private `V3.Contexts.txInfoInputsToListData.go*` worker with twelve
> `UnMapData` anchors. A scratch generated-Blaster private-worker `go*`
> recognizer compiled but did not produce `Theorems.olean` before 600s,
> and `CabolBlaster.TheoremsCurrentUnfoldResidual20260717` unfolded the
> residual into six private-mapper / `cabolContinueValue` branch goals
> rather than `State.Error`. Keep Bank-09 below the mapped-input
> continuation; do not reopen source Blasterization, private-mapper
> recognition, or the old hand-isolated residual-error probe. A fresh
> 2026-07-17 non-reused replay in
> `/tmp/cabol-bank09-fresh-20260717/bank-09-twin-bank.blaster` rebuilt
> `Spec`, prep-CEK `Prepared`, and `Obligations`; the preserved project has
> those `.olean` artifacts and no `Theorems.olean`. A warmed direct
> `timeout 120s lake build CabolBlaster.Theorems` replay logged `exit=124`
> in `/tmp/cabol-bank09-fresh-theorem-120-20260717.log`, keeping Bank-09
> classified as theorem-phase proof-search below the mapped-input
> CEK/value continuation rather than a stale workdir result. A
> 2026-07-18 continuation trace in the current structural-mapper
> workspace,
> `CabolBlaster.TheoremsBank09ContinueTrace20260718`, reaches six raw
> `runSteps default (State.Return ...) 9776` success matches with no
> direct `cabolRunDataListOpResidual`, `cabolContinueValue`, or private
> mapper anchors, twelve `UnMapData` sites, and 306 `UnConstrData`
> occurrences (`/tmp/cabol-bank09-continue-trace-20260718.log`). The real
> proof copy, `CabolBlaster.TheoremsBank09ContinueBlaster20260718`,
> exited 124 under a 420s cap after `Prepared`, with no `.olean`
> (`/tmp/cabol-bank09-continue-blaster-420-20260718.log`). Bank-09 is now
> classified at the same branch-local CEK `State.Return`
> builtin-frame/value-map boundary as Bank-05/08/10, with heavier
> `UnConstrData` pressure; avoid more source Blasterization, mapper
> recovery, shallow residual normalization, or raw
> `fromHaltState`/`State.casesOn` match hooks as closure paths. A 2026-07-19
> fresh current replay in
> `/tmp/cabol-bank09-current-replay-20260719/bank-09-twin-bank.blaster`
> rebuilt generated source, patched Blaster dependencies, `Spec`, prep-CEK
> `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after a 300s cap with no `Theorems.olean`. The
> manifest remains nonrecursive at 187,522 bytes / 2,263 lines / 317
> builtins, and the generated theorem source is 319 lines. A copied
> `CabolBlaster.TheoremsBank09CurrentTrace20260719` module that replaced
> only the final `blaster` tail with `trace_state; admit` also timed out
> under 300s before emitting a trace
> (`/tmp/cabol-bank09-current-trace-20260719.log`). A same-day
> pre-redeemer stdin trace skips that generated `cases redeemer` block and
> completes in 5.8s, reaching six `runSteps default (State.Return ...)`
> branches with 12 `UnMapData`, 306 `UnConstrData`, 114 `EqualsData`, 30
> each of `EqualsInteger` / `HeadList` / `TailList` / `NullList`, and no
> `admit` marker in the log
> (`/tmp/cabol-bank09-current-preredeemer-trace-300-20260719.log`). The
> matching pre-redeemer proof-only `try blaster (timeout: 10)` stdin tail
> timed out under 420s with no Lean result
> (`/tmp/cabol-bank09-current-preredeemer-blaster-420-20260719.log`), and
> the final-tail `try blaster` copy after redeemer splitting also timed
> out under 420s
> (`/tmp/cabol-bank09-current-continue-blaster-420-20260719.log`). Treat
> the pre-redeemer split as a diagnostic shortcut only. A scratch marker at
> the narrow `cabolApplyBuiltinSuccess?` hook then showed
> `CabolBlaster.Optimize` reaches six `IfThenElse` builtin frames and one
> `HeadList` frame, but remains `Undetermined`; the `HeadList` argument is
> `ConstDataList` over symbolic
> `CardanoLedgerApi.V3.Contexts.txInfoInputsToListData`
> (`/tmp/cabol-bank09-headlist-inner-head-optimize-240-20260719.log`).
> Adding public `txInfoInputsToListData` unfolding to the pre-redeemer
> trace removes all visible `runSteps default`, `State.Return`, and
> public mapper heads, and leaves six
> `cabolRunDataListOpResidual 9776 ... 2 [...]` goals with 12
> `UnMapData`, 360 `UnConstrData`, 126 `EqualsData`, and 36
> `EqualsInteger` occurrences
> (`/tmp/cabol-bank09-preredeemer-public-mapper-trace-300-20260719.log`).
> The matching public-mapper proof tail timed out under 420s
> (`/tmp/cabol-bank09-preredeemer-public-mapper-blaster-420-20260719.log`).
> A clean pre-redeemer rerun with V3 input-mapper plus
> `cabolRunDataListOpResidual` / `cabolContinueValue` unfolding completed
> quickly and removed visible residual helpers entirely, but it only moved
> the frontier back to six `runSteps default` / `State.Return ... Bool
> false` continuation goals with 30 each `HeadList` / `TailList` /
> `NullList`, 12 `UnMapData`, 306 `UnConstrData`, 114 `EqualsData`, and
> 30 `EqualsInteger`
> (`/tmp/cabol-bank09-preredeemer-public-input-residual-unfold-trace-300-20260719.log`).
> Bank-09 therefore needs a value-map/continuation reducer below the
> public mapper and residual unfolds, not a final-tail proof hook, a pure
> `HeadList` continuation shortcut, or a residual-op-only reducer. The
> matching input-mapper plus residual-unfold proof tail timed out under
> 420s with no Lean result
> (`/tmp/cabol-bank09-preredeemer-public-input-residual-unfold-blaster-420-20260719.log`).
> A scratch residual-state reducer in the preserved Bank-09 workspace
> taught the bounded `runSteps` state-head path to turn known
> `cabolRun{Data,PairData,Const}ListOpResidual` op/list shapes into the
> exact next `cabolContinueValue` or `State.Error`; it compiled, but
> `CabolBlaster.Optimize` still reported `Undetermined` with the same six
> `IfThenElse` builtin-frame markers and one symbolic
> `HeadList`/`txInfoInputsToListData` marker
> (`/tmp/cabol-bank09-list-residual-state-optimize-recheck-240-20260719.log`).
> A broader scratch monadic continuation normalizer failed to compile due
> to mutual-block/forward-reference shape
> (`/tmp/cabol-bank09-monadic-continuation-optimize-240-20260719.log`).
> A follow-up production-shaped monadic `runSteps` retry hook compiled
> through a fresh Bank-09 generated stack
> (`/tmp/cabol-bank09-runsteps-whnf-20260719`): patched Blaster
> dependencies, `Spec`, prep-CEK `Prepared`, `Obligations`, `Diagnostics`,
> `OptimizeApp`, and `Basic` built, but `CabolBlaster.Theorems` timed out
> after 1200s with no `Theorems.olean`; `CabolBlaster.Optimize` remained
> `Undetermined`
> (`/tmp/cabol-bank09-runsteps-whnf-optimize-300-20260719.log`), and a
> scratch marker rebuild recorded zero `[cabol-runsteps-whnf]` hits
> (`/tmp/cabol-bank09-runsteps-whnf-marker-optimize-300-20260719.log`).
> Two smaller follow-up scratch hooks in the same preserved workspace also
> failed to match the live residual: an 8-step false-`IfThenElse` return
> jump compiled but kept `CabolBlaster.Optimize` `Undetermined` with zero
> `[cabol-false-ite-return]` hits
> (`/tmp/cabol-bank09-false-ite-return-optimize3-300-20260719.log`), and a
> fuel-accounted one-step `State.Return` / `VBuiltin IfThenElse` condition
> reducer compiled but kept `Optimize` `Undetermined` with zero
> `[cabol-bank09-return-ite]` hits
> (`/tmp/cabol-bank09-return-ite-scratch-optimize-300-20260719.log`).
> Do not promote these attempts as Bank-09 closure; the next code slot
> should deliberately extend the existing CEK success/step mutual block or
> add an in-place list/value-map normalization that matches below the
> current builtin-frame redex.
> Bank-07 now uses fully indexed source witnesses and a list-normalized trace
> removes direct `cabolRunDataListOpResidual` terms, but six
> `isSuccessful` branches still sit below twelve
> `cabolContinueValue 9789 ... Bool false` continuations. Scratch
> one-step and delayed-`ifThenElse` CEK continuation bridges compile but
> still time out under a 300s theorem cap with no `.olean`, so Bank-07
> remains deeper prepared-CEK/value continuation work. A fresh
> `/tmp/cabol-bank07-current-next` focused gate with the current mapped-list
> emptiness runner support rebuilt `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after
> the full 1200s cap for the same nonrecursive 142,939-byte /
> 1,736-line / 247-builtin profile. A 2026-07-09 stale-artifact audit
> confirmed the apparent Bank-07 `Theorems.olean` in that preserved
> workspace came from the earlier trace/admit build: after removing the
> stale theorem build artifacts, the restored real `blaster (timeout:
> 10)` theorem rebuild timed out under a 300s cap after prep-CEK
> `Prepared` (`/private/tmp/cabol-bank07-real-theorems-300-20260709.log`).
> Keep Bank-07 open. A fresh 2026-07-15 Bank-07 env-compaction replay in
> `/private/tmp/cabol-bank07-env-runner-20260715/bank-07-no-mint-no-problem.blaster`
> built patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after 300s
> with no theorem/optimize `.olean`; the trace still reached
> `progress@38848000` and 1254 `runSteps.match_1` reduce-match samples.
> A fresh 2026-07-16 current-stack Bank-07 strict replay in
> `/tmp/cabol-bank07-current-20260716/bank-07-no-mint-no-problem.blaster`
> used the latest productized frame-list, environment, `runSteps`, and
> Nat-literal match support, rebuilt `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> full 1200s cap. No `Theorems.olean` or generated `Optimize.olean` was
> produced. A trace-only copy
> `CabolBlaster.TheoremsCurrentTrace` built in 4.0s and leaves six final
> residual `isSuccessful` branches after the source/indexed-witness
> theorem prelude, confirming Bank-07 still needs a prepared
> CEK/value-output acceptance bridge rather than source Blasterization or
> another plain compaction replay. A same-day trace replay in
> `/tmp/cabol-bank07-current-trace-20260716/bank-07-no-mint-no-problem.blaster`
> identified the prepared prop head as `cabolRunDataListOpResidual 9789`
> with op `2` over the private `txInfoInputsToListData.go✝` worker.
> Scratch-only mapper-worker recognition, recursive Data/list/pair term
> destructuring, and direct known-term CEK value-evaluation patches
> compiled and reduced trace volume, but still did not close Bank-07 under
> the fast theorem window. Do not promote them as closure; the remaining
> blocker is the prepared CEK/value-output acceptance tail around
> `IfThenElse`, `UnConstrData`, pair/list projections, and integer builtin
> continuations. A later fresh non-reused HEAD-stack replay in
> `/tmp/cabol-bank07-head-current-20260716/bank-07-no-mint-no-problem.blaster`
> rebuilt patched Blaster dependencies, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> full 1200s Lake cap. The manifest stayed nonrecursive at 142,939 bytes
> / 1,736 lines / 247 builtins, and no `Theorems.olean` was produced.
> A follow-up 2026-07-16 runner pass productized a guarded
> `runSteps.match_1` distribution over `Bool.ifThenElse` CEK states.
> A fresh `/tmp/cabol-bank07-ifmatch2-20260716` replay built
> `CabolBlaster.Optimize` with `Optimize.olean` present and lowered the
> optimize-only profile from `total=148505` to `total=148314`, but a
> warmed `timeout 1200 lake build CabolBlaster.Theorems` still exited
> 124 with no `Theorems.olean`; the final theorem profile reached
> `progress@50039000`. Treat this helper as reusable CEK normalization,
> not Bank-07 closure. A 2026-07-17 scratch in
> `/tmp/cabol-bank07-head-current-20260716/bank-07-no-mint-no-problem.blaster`
> rewrote the residual `xs` argument through Blaster's equality map before
> mapped-list emptiness checking; `CabolBlaster.Optimize` built quickly,
> but the real theorem still exited 124 under a 600s cap with no
> `Theorems.olean`, so equality-map `xs` rewriting is not Bank-07 closure.
> A fresh 2026-07-17 replay after the `runSteps.match_1` branch
> beta-reduction patch in
> `/tmp/cabol-bank07-runsteps-beta-head-20260717/bank-07-no-mint-no-problem.blaster`
> rebuilt generated source, patched Blaster dependencies, `Spec`,
> prep-CEK `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after 420s with the same nonrecursive
> 142,939-byte / 1,736-line / 247-builtin profile. This keeps Bank-07
> classified as final theorem/proof-search work, not missing
> source-level Blasterization or generated-project setup. A fresh
> 2026-07-18 scratch in
> `/private/tmp/cabol-bank07-structural-full-20260717/bank-07-no-mint-no-problem.blaster`
> rebuilt the current structural trace and corrected the generated-prop
> unfolding target to `applied_bank_07_no_mint_no_problem_token_escape_defect.prop`.
> `CabolBlaster.TheoremsBank07ContinueTrace20260718` then simplified
> op-2 input-list nullness into six direct
> `runSteps default (State.Return ... IfThenElse false ...) 9789` goals
> with embedded `HeadList`, `TailList`, `UnConstrData`, `UnMapData`, and
> `EqualsData` sites
> (`/tmp/cabol-bank07-continue-trace-op2simp-20260718.log`, `exit=0`).
> The matching deterministic proof copy
> `CabolBlaster.TheoremsBank07ContinueBlaster20260718` timed out under a
> 420s cap after prep-CEK `Prepared`
> (`/tmp/cabol-bank07-continue-blaster-420-20260718.log`, `exit=124`)
> and produced no `.olean`. Do not treat theorem-local op-2
> simplification as Bank-07 closure; the remaining bridge is a
> branch-local `State.Return` CEK frame scanner through `IfThenElse`,
> `HeadList` / `TailList`, and `UnMapData`, connected to indexed
> native-asset source facts. A same-day scratch in
> `/tmp/cabol-bank07-false-if-return-20260718/bank-07-no-mint-no-problem.blaster`
> compiled a guarded `fromHaltState.match_1` / reducible-`runSteps`
> wrapper rewrite (`/tmp/cabol-bank07-fromhalt-runsteps-optapp-20260718.log`,
> `exit=0`), but the trace still exposed the same six fuel-9789
> `State.Return ... IfThenElse false` goals
> (`/tmp/cabol-bank07-fromhalt-runsteps-trace-20260718.log`, `exit=0`) and
> the focused proof timed out after 420s after `Prepared`, with no `.olean`
> (`/tmp/cabol-bank07-fromhalt-runsteps-blaster-420-20260718.log`,
> `exit=124`). Do not productize a raw from-halt/runSteps wrapper rewrite.
> A fresh 2026-07-15 current-stack Bank-08 strict
> replay in
> `/private/tmp/cabol-bank08-yolo-current-20260715/bank-08-self-collision.blaster`
> rebuilt prep-CEK `Prepared` and `Obligations` for the nonrecursive
> 199,928-byte / 2,413-line / 341-builtin profile, then timed out only in
> `CabolBlaster.Theorems` after the 300s cap with no `Theorems.olean`;
> keep Bank-08 classified with the same prepared-CEK/value-tail proof
> bridge work, not missing source Blasterization. A same-day Bank-08
> env-compaction replay in
> `/private/tmp/cabol-bank08-env-runner-20260715/bank-08-self-collision.blaster`
> built patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after 300s
> with no theorem/optimize `.olean`; the trace still reached
> `progress@41364000` and 1167 `runSteps.match_1` reduce-match samples.
> A fresh 2026-07-16 Bank-08 replay in
> `/tmp/cabol-bank08-directbuiltin-safe2-20260716/bank-08-self-collision.blaster`
> productized the known-term / direct-builtin reducer after two soundness
> tightenings: unknown `NullList` shapes now stay unknown, and known-term
> builtin spines are direct `Term.builtin` only. The replay rebuilt
> patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after
> 300s with no theorem/optimize `.olean`. The final profile reached
> `progress@47429000`, and the current state was still inside
> `runSteps.match_1` over an `IfThenElse` delayed Bool. Do not classify
> plain CEK environment constructor compaction or the known-term/direct
> builtin reducer alone as the missing Bank-07/08 bridge. A fresh
> 2026-07-16 strict Bank-08 replay in
> `/tmp/cabol-bank08-e28fff39/bank-08-self-collision.blaster` rebuilt
> patched Blaster dependencies, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> full 1200s Lake cap. No `Theorems.olean` was produced; `Spec`,
> `Prepared`, and `Obligations` artifacts are present. This confirms the
> current strict Bank-08 gate remains final theorem/proof-search work,
> not source Blasterization, generated-source, prep-CEK, or obligations
> failure. A follow-up BData-eta replay in
> `/tmp/cabol-bank08-bdata-eta-20260716/bank-08-self-collision.blaster`
> extended observed-builtin eta handling to `MapData`, `ListData`,
> `IData`, and `BData`; it removed the prior
> `cabol-reduce-match-current.log` `step.match_3` sample over
> `VBuiltin BData` and kept `reduceMatch.hit=0`, but still timed out in
> `CabolBlaster.Theorems` after 300s after rebuilding `Spec`, prep-CEK
> `Prepared`, and `Obligations`. The remaining Bank-08 pressure is broad
> builtin/list-data theorem traversal, not that narrow BData tail. A
> follow-up generated-runner replay in
> `/tmp/cabol-bank08-evalmatch2-20260716/bank-08-self-collision.blaster`
> added unfolded `evaluateBuiltinFunction.match_1` dispatch compaction
> for known `BuiltinFun` constructors; it rebuilt patched `OptimizeApp` /
> `Basic`, `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> only in `CabolBlaster.Theorems` after 300s. The
> `evaluateBuiltinFunction.match_1` app traversal samples dropped from
> 178 to 3 versus the BData-eta trace, while the final profile still
> reached `progress@46066000` and left `runSteps.match_1`,
> `ifArgVOtherwiseError.match_1`, selected builtin branch, and list/data
> traversal pressure. A follow-up exact `.prop` / `dsimp` trace in
> `/tmp/cabol-bank08-exact-dsimp-trace-20260716d.log` exposes six
> `isSuccessful` goals, each over op-2 `cabolRunDataListOpResidual 9785`
> with the private V3 `txInfoInputsToListData.go` worker applied to three
> concrete `TxInInfo` entries; the corresponding exact-`dsimp`
> `blaster (timeout: 10)` copy timed out under the 300s shell cap. A
> guarded runner helper now normalizes recognized V3 TxInfo data-list
> mapper/worker arguments when the success-state optimizer sees the
> residual. The fresh
> `/tmp/cabol-bank08-residual-norm2-20260716/bank-08-self-collision.blaster`
> replay builds patched `OptimizeApp`, `Spec`, prep-CEK `Prepared`,
> `Obligations`, and `CabolBlaster.Optimize`, but warmed
> `CabolBlaster.Theorems` still exits 124 after the full 1200s cap with no
> `Theorems.olean`; the final theorem profile reaches
> `progress@79727000`. A current projection-specific scratch trace in
> `/private/tmp/cabol-bank08-prop-proj-unfold-trace-20260717.log`
> unfolds `applied_bank_08_self_collision_token_escape_defect.prop` and
> confirms six `cabolRunDataListOpResidual 9785 ... op=2` goals over the
> public V3 serialized input list with twelve embedded `UnMapData` sites.
> A same-day theorem-local op-2 unfold scratch in
> `/tmp/cabol-bank08-op2-unfold-tail-20260717/bank-08-self-collision.blaster`
> built `CabolBlaster.TheoremsOp2UnfoldTailTrace20260717` and logged six
> `isSuccessful (cabolContinueValue 9785 ... Bool false)` goals, zero
> direct `cabolRunDataListOpResidual` terms, and the same twelve
> `UnMapData` sites. The matching
> `CabolBlaster.TheoremsOp2UnfoldTailBlaster20260717` proof warmed through
> prep-CEK `Prepared` but timed out under 180s (`exit=124`) with no
> `.olean`. Keep Bank-08 on final theorem/proof-search work below the
> Bool-false `cabolContinueValue` value-map tail, not mapper/residual
> normalization, op-2 null-list rewriting, or source Blasterization. The
> other open bank fixtures remain strict proof-closure work over generated
> nonrecursive profiles.
> A fresh 2026-07-07 Bank-00 exact-one/unique-lovelace lowering run in
> `/tmp/cabol-bank00-unique-lovelace/bank-00-core-invariant.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> only in `CabolBlaster.Theorems` after the full 1200s Lake cap. The
> generated UPLC no longer contains `cto_eq_count`, `cto_eq_is_equal`,
> `sov_lov_bound_*`, or aggregate `addInteger` for the bank lovelace
> check; the old output-count equality and bounded aggregate lovelace
> sum residuals are replaced by branch-local `sov_lov_one_*` comparisons.
> Treat this as proof-shape progress, not strict Bank-00 closure; the next
> Bank-00 step is a theorem-side branch-local acceptance bridge over the
> unique-output lovelace residual.
> A follow-up fresh current-HEAD Bank-00 replay in
> `/tmp/cabol-bank00-current-turn/bank-00-core-invariant.blaster` rebuilt
> `Spec`, prep-CEK `Prepared`, and `Obligations`. The raw trace-only
> theorem copy timed out before `trace_state` under a 300s cap
> (`/tmp/cabol-bank00-current-turn-trace.log`), and an otherwise identical
> no-indexed-script-rewrite trace copy also timed out before `trace_state`
> under 300s (`/tmp/cabol-bank00-current-no-indexed-rw-trace.log`). This
> keeps Bank-00 classified as theorem-side proof-shape/search after
> source Blasterization; the next useful probe remains a branch-local
> bridge for the `sov_lov_one_*` unique-output lovelace path rather than
> another aggregate output-count or broad script-hash rewrite pass.
> A fresh current-stack Bank-00 replay in
> `/tmp/cabol-bank00-current-codex/bank-00-core-invariant.blaster` again
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> only in `CabolBlaster.Theorems` after the full 1200s Lake cap for the
> nonrecursive 72,282-byte / 891-line / 111-builtin profile. A
> signer-split trace in that package still leaves two
> `cabolRunDataListOpResidual 9762 ... 2` branches over
> `txInfoSignatoriesToListData.go (head :: tail)`, and the matching
> proof timed out under 300s. Keep signatory splitting ruled out as
> closure; the remaining Bank-00 gap is the mapper residual or concrete
> output/data/value continuation bridge.
> A follow-up `TheoremsSignerSplitSimp` scratch in the same workspace
> simplified `hSource1` and the goal with the bounded signer predicate,
> signatory list-data encoding, `cabolRunDataListOpResidual`,
> `cabolContinueValue`, `isSuccessful`, and `isHaltState` before final
> `blaster`. It replayed prep-CEK `Prepared` and timed out under 300s with
> no theorem artifact, so source-signer simplification is not enough; move
> Bank-00 to the post-signatory output/data/value continuation or a smaller
> semantic helper.
> A same-workspace optimizer-side scratch added a pure
> `cabolNormalizeKnownSignatoryDataList?` helper that rewrites known
> `txInfoSignatoriesToListData.go (head :: tail)` mapper applications to a
> `Data.B head :: ...` list before op-2
> `cabolRunDataListOpResidualSuccess?` handling. The patched
> `Blaster.Optimize.Rewriting.OptimizeApp` compiled
> (`/tmp/cabol-bank00-signatory-normalizer-optapp.log`) and
> `CabolBlaster.Optimize` still built in 4.3s with `Undetermined`
> (`/tmp/cabol-bank00-signatory-normalizer-optimize-180.log`), but
> `CabolBlaster.TheoremsSignerSplitSimp` again timed out under a 300s cap
> after replaying `Spec`, prep-CEK `Prepared`, and `Obligations`, with no
> theorem `.olean`
> (`/tmp/cabol-bank00-signatory-normalizer-simp-300.log`). A repo-runner
> follow-up combined that normalizer with CEK `AddInteger`,
> `SubtractInteger`, and `UnIData` success-state reducers; the fresh
> `/tmp/cabol-bank00-nonempty-unidata-codex` strict replay still timed out
> only in `CabolBlaster.Theorems` after 1200s, and the unfolded prop trace
> still left two signatory residual branches over the unsplit mapper. Keep
> shallow signatory mapper normalization ruled out as Bank-00 closure.
> A fresh current-stack replay preserved
> `/tmp/cabol-bank00-output-tail-next/bank-00-core-invariant.blaster`.
> The focused `make test-blaster-bank-00-nix` gate rebuilt `Spec`,
> prep-CEK `Prepared`, and `Obligations` for the same nonrecursive
> 72,282-byte / 891-line / 111-builtin profile, then timed out only in
> `CabolBlaster.Theorems` after the full 1200s cap (`exit=124`), with no
> `Theorems.olean`. `CabolBlaster.TheoremsOutputTailTrace` produced
> `/tmp/cabol-bank00-output-tail-trace.log` (4,591 lines), again leaving
> two `isSuccessful` goals and two
> `cabolRunDataListOpResidual 9762 ... op 2` branches over unsplit
> `txInfoSignatoriesToListData.go✝ txInfoSignatories`, with `dbi_12`
> already bound to the concrete three-output `ConstDataList`. A current
> signatory-split trace changes only that boundary to
> `txInfoSignatoriesToListData.go✝ (head✝ :: tail✝)`. A scratch
> generated-Blaster op-2 `whnf` normalization hook for data-list and
> pair-data-list residual arguments compiled but did not change that trace
> shape, and `CabolBlaster.TheoremsSignerSplitCurrentProof` still timed
> out under a 600s shell cap (`exit=124`). Do not productize the op-2
> `whnf` hook or another plain signatory split; the next Bank-00 work
> needs a semantic bridge from the signed-owner source fact to the
> signatory mapper/null-list residual, or direct consumption of the
> concrete `dbi_12` output/data/value continuation.
> A 2026-07-09 scratch in the same
> `/tmp/cabol-bank00-output-tail-next/bank-00-core-invariant.blaster`
> workspace added the missing redeemer constructor/list-field split to the
> current signatory-split theorem prelude. The trace rebuilt quickly
> (`/tmp/cabol-bank00-redeemer-split-trace.log`, 5,027 lines) and
> normalized the owner, negative-balance, remaining-lovelace, and
> withdrawn-lovelace source facts to field-level variables, but it still
> left two `cabolRunDataListOpResidual 9762` anchors over the signatory
> mapper with the concrete `dbi_12` output list below them. The matching
> `CabolBlaster.TheoremsSignerSplitCurrentProof` replay timed out under a
> 600s shell cap (`/tmp/cabol-bank00-redeemer-split-proof.log`,
> `exit=124`). Do not productize redeemer splitting as Bank-00 closure;
> it is useful trace hygiene only.
> A fresh 2026-07-15 current-stack scratch in
> `/private/tmp/cabol-bank00-current-20260715/bank-00-core-invariant.blaster`
> also ruled out private `txInfoSignatoriesToListData.go✝` name-prefix
> recognition and local proof-context clearing as standalone closure:
> both variants rebuilt through prep-CEK `Prepared` and `Obligations`,
> but `CabolBlaster.TheoremsSignerSplitCurrent` and
> `CabolBlaster.TheoremsSignerSplitClearCurrent` each timed out under a
> 360s shell cap with no `.olean`
> (`/tmp/cabol-bank00-private-signatory-worker-prefix-20260715.log`,
> `/tmp/cabol-bank00-signer-split-clear-20260715.log`).
> A same-workspace direct CEK `NullList` scratch that consulted known
> mapped Data/PairData list emptiness rebuilt `OptimizeApp`,
> `CabolBlaster.Optimize`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, but `CabolBlaster.TheoremsSignerSplitCurrent` again
> produced no `.olean` under a 360s shell cap
> (`/tmp/cabol-bank00-null-list-known-mapped-20260715.log`). Keep this
> ruled out as a standalone Bank-00 closure patch.
> A same-workspace theorem-local output-tail bridge scratch copied
> `CabolBlaster.TheoremsSignerSplitCurrent` to
> `CabolBlaster.TheoremsOutputTailBridgeScratch` and simplified concrete
> output serialization/helper definitions after the signatory split:
> `txInfoOutputsToListData`, `IsData.toData`,
> `cabolOutputInlineDatumFieldEquals`, `cabolOutputAddressMatches`,
> `cabolHasScriptAddress`, `cabolScriptCredentialMatches`, `lovelaceOf`,
> and `equalsData`. It replayed `Spec` and `Obligations`, then timed out in
> that theorem target after a 300s Lake cap with no theorem `.olean`. Do not
> productize this shallow output-tail simp bridge as Bank-00 closure.
> A trace-only copy also confirmed that after signatory splitting
> `hSource1` is a direct equality from the redeemer owner public key to the
> first signatory head; a follow-up theorem scratch rewrote the head from
> that equality before final `blaster`, but it also timed out after a 300s
> Lake cap with no theorem `.olean`. Do not promote direct signer-head
> rewriting as Bank-00 closure either. A later 2026-07-17 scratch in
> `/private/tmp/cabol-bank00-next-20260717/bank-00-core-invariant.blaster`
> retried the current theorem with the known signatory split but replaced
> the final solver by `blaster (only-optimize: 1); trace_state; admit`.
> `CabolBlaster.TheoremsSignerSplitOptimizeTrace` still timed out under a
> 300s shell cap before reaching an optimize trace; the log only reaches
> prep-CEK `Prepared`
> (`/private/tmp/cabol-bank00-signer-split-opttrace-20260717.log`,
> `exit=124`). This keeps theorem-level signer splitting and
> `only-optimize` tracing ruled out as the next useful Bank-00 closure
> path.
> A follow-up scratch in the preserved unique-lovelace workdir split the
> redeemer constructor/list spine through fields 0..4 and normalized the
> Bank-00 source facts to field-level owner, attacker, negative-balance,
> remaining-lovelace, and withdrawn-lovelace accessors. The plain trace
> still built quickly
> (`CabolBlaster.TheoremsUniqueLovRedeemerTrace` in 14s,
> `/tmp/cabol-bank00-unique-lovelace-redeemer-trace.log`, 1,477 lines)
> and kept the same two residual branches; exact `.prop` unfolding then
> exposed a direct `cabolDataCaseState` over the concrete redeemer list
> plus `cabolRunDataListOpResidual 9762`
> (`/tmp/cabol-bank00-unique-lovelace-redeemer-prop-trace.log`,
> 4,691 lines). Replacing that trace with `blaster (timeout: 10)` still
> timed out under a 300s shell cap after replaying `Prepared` and
> specializing fuel 10,000
> (`/tmp/cabol-bank00-unique-lovelace-redeemer-prop-proof.log`). A
> constructor-level field split also built, but widened the trace to four
> residual branches over integer constructor cases
> (`/tmp/cabol-bank00-unique-lovelace-redeemer-ctor-trace.log`,
> 9,083 lines), so do not promote broad field-constructor splitting as
> the next Bank-00 move. The next useful pass remains a one-branch helper
> for the concrete PubKeyCredential or ScriptCredential unique-lovelace
> residual, not more redeemer prelude normalization.
> A narrower follow-up unfolded only
> `PlutusCore.UPLC.PreProcess.cabolDataCaseState` after the same
> redeemer-list split. The trace stayed compact enough to build quickly
> (`CabolBlaster.TheoremsUniqueLovDataCaseTrace` in 14s,
> `/tmp/cabol-bank00-unique-lovelace-data-case-trace.log`, 4,661 lines)
> and removed the outer data-case dispatcher, leaving the two direct
> `cabolRunDataListOpResidual 9762` goals. The corresponding proof
> attempt still timed out under a 300s shell cap after replaying
> `Prepared` and specializing fuel 10,000
> (`/tmp/cabol-bank00-unique-lovelace-data-case-proof.log`). This
> confirms the next Bank-00 helper should target the list-operation CEK
> residual itself, not the outer data-case dispatch.
> A fresh current-project `:olean` audit in
> `/tmp/cabol-bank00-current-probe/bank-00-core-invariant.blaster`
> rebuilt the 72,282-byte / 891-line / 111-builtin nonrecursive profile
> and showed the generated theorem prelude is cheap: direct checkpoint
> modules through source extraction, output/address/datum splitting, and
> the complete pre-`blaster` prelude all build in seconds, while
> unchanged `CabolBlaster.Theorems:olean` still times out under a 300s
> direct shell cap with no `Theorems.olean`. Exact `.prop` unfolding
> leaves two `cabolRunDataListOpResidual 9762` goals over the signatory
> mapper and the concrete three-output data environment. A scratch-only
> `OptimizeApp.lean` continuation subset that added environment lookup
> plus `Apply`/`Force`/`IfThenElse`/`NullList`/integer comparison
> handling compiled, rebuilt `Spec`, prep-CEK `Prepared`, and
> `Obligations`, but `CabolBlaster.Theorems:olean` still hit a 600s cap
> (`/tmp/cabol-bank00-cekscratch-theorems-600.log`). Do not promote that
> small CEK subset or retry generic frame stepping as closure; the next
> useful Bank-00 helper needs to consume the exact three-output
> output/data/value tail or bridge the generated count/value expression
> from the already-derived data-level output facts.
> A follow-up scratch in the preserved unique-lovelace workspace split
> `txInfoSignatories` immediately before the final proof. The proof module
> still timed out under a 300s cap
> (`/tmp/cabol-bank00-unique-lovelace-signers-proof-300.log`). A trace-only
> variant built in 26s and showed the split reaches
> `signer :: signerRest`, but the goal still contains
> `cabolRunDataListOpResidual 9762 ... 2
> (txInfoSignatoriesToListData.go✝ (signer :: signerRest))`
> (`/tmp/cabol-bank00-unique-lovelace-signers-trace.log`). A narrower local
> Blaster hook that recognizes known mapped data-list `cons` for op-2
> null-list residuals compiled
> (`/tmp/cabol-bank00-known-mapper-null-optapp.log`), but the matching
> branch-local proof still hit the 300s cap after reaching the theorem
> (`/tmp/cabol-bank00-known-mapper-null-proof-hot-300.log`). Do not promote
> signatory splitting or known-mapper null-list recognition as Bank-00
> closure; the remaining useful target is below that null-list branch in the
> exact output/data/value continuation.
> A later current-workspace scratch replayed the preserved
> signer/redeemer selector proof against
> `/tmp/cabol-bank00-unique-lovelace/bank-00-core-invariant.blaster`
> as `CabolBlaster.TheoremsSignerRedeemerSelectorProof`; it still timed
> out under a 180s manifest-runner cap
> (`/tmp/cabol-bank00-unique-lovelace-selector-proof.log`). A narrower
> output-tail experiment copied the compact data-case trace to
> `CabolBlaster.TheoremsUniqueLovOutputDataTailTrace` and tried to trace
> only the first `PubKeyCredential` payout residual while admitting the
> all-script residual, but that branch-local bullet split also timed out
> before `trace_state` under 180s
> (`/tmp/cabol-bank00-unique-lovelace-output-tail-trace.log`). Keep the
> next Bank-00 attempt on a semantic helper for the exact `dbi_12`
> three-output `txInfoOutputsToListData` continuation; do not repeat the
> selector proof or branch-local output-tail trace split as standalone
> closure paths.
> A fresh non-reused 2026-07-07 Bank-00 optimize replay in
> `/tmp/cabol-bank00-opt-current-turn/bank-00-core-invariant.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, `Obligations`, and
> `CabolBlaster.Optimize`; optimize completed in 1.8s with
> `Undetermined`, so the preserved-workspace `Optimize` timeout was not
> authoritative. The fresh `TheoremsCurrentTrace` copy builds in 3.2s and
> leaves two `cabolRunDataListOpResidual 9762` branches at the
> `txInfoSignatoriesToListData.go✝ txInfoSignatories` boundary, with the
> concrete three-output `txInfoOutputsToListData` value still visible as
> `dbi_12`. Replaying the older signer/redeemer selector scratch in the
> fresh workspace builds in 6.5s and reaches the lower post-signature
> residual, but the matching real `blaster (timeout: 10)` proof produced
> no `.olean` before a 300s shell cap. Do not promote or retry selector
> splitting as Bank-00 closure; the next useful helper must consume the
> concrete `dbi_12` output/data/value continuation.
> A fresh current-state 2026-07-07 Bank-00 replay in
> `/tmp/cabol-bank00-current-inspect/bank-00-core-invariant.blaster`
> rebuilt the nonrecursive 72,282-byte / 891-line / 111-builtin profile.
> `CabolBlaster.Spec`, prep-CEK `CabolBlaster.Prepared`, and
> `CabolBlaster.Obligations` build; `CabolBlaster.Optimize` also builds
> in 2.3s with `Undetermined`. The strict `CabolBlaster.Theorems` target
> still times out after the full 1200s cap with no `Theorems.olean`.
> Keep Bank-00 classified as final theorem/proof-shape closure; the next
> implementation target remains a branch-local bridge for the concrete
> `dbi_12` output/data/value continuation, not source Blasterization or
> optimizer-scale work.
> A follow-up current-workspace signer split in the same
> `/tmp/cabol-bank00-current-inspect/bank-00-core-invariant.blaster`
> workspace also built successfully with only the intentional trace
> `sorry` (`CabolBlaster.TheoremsCurrentSignerSplitTrace`,
> `/tmp/cabol-bank00-current-signersplit-trace.log`). It still leaves the
> same two `cabolRunDataListOpResidual 9762` branches over
> `txInfoSignatoriesToListData.go✝ (head✝ :: tail✝)`, with the concrete
> `dbi_12` output environment below the branch. This confirms the
> current profile should not productize signatory splitting as closure;
> the remaining Bank-00 proof work is the mapper residual or concrete
> output/data/value continuation bridge.
> A follow-up generated-dependency scratch changed
> `CardanoLedgerApi.Recursors` so `Recursor.map` elaborates to
> `List.map` rather than a private local `go`. In the same current
> workspace, `CabolBlaster.TheoremsCurrentSignerUnfoldTrace` rebuilt
> after the dependency change and removed the private
> `txInfoSignatoriesToListData.go✝` head from the signer branch, leaving
> `cabolRunDataListOpResidual 9762 ... 2 (Data.B head✝ :: List.map
> (fun x => Data.B x) tail✝)` with the same concrete `dbi_12` output
> environment visible
> (`/tmp/cabol-bank00-current-listmap-signerunfold-trace.log`). The
> matching proof variant with signer split, property unfold, and the
> `List.map` mapper shape still produced no
> `TheoremsCurrentSignerUnfoldProof.olean` before the 600s shell cap
> (`/tmp/cabol-bank00-current-listmap-signerunfold-proof.log`). Treat
> dependency-level mapper normalization as useful support only, not
> Bank-00 closure.
> A follow-up scratch `CabolBlaster.TheoremsOutputContinuationProbe` in
> that same workspace added local `txInfoOutputsToListData` nil/cons simp
> lemmas and built in 9.4s with only the intentional probe `sorry`
> (`/tmp/cabol-bank00-output-continuation-probe-outputmap-rerun.log`,
> 2,218 lines). It advances past the signer equality into the output-list
> scan over `dbi_12`, beginning with `NullList dbi_12` and nested
> `HeadList` / `UnConstrData` / `EqualsData ... dbi_8` checks. Those
> mapper lemmas are trace support, not closure; the next helper must
> reduce the known CEK environment/list-builtin chain or prove the same
> branch-local output scan from the projected output facts.
> A 2026-07-16 targeted CEK environment data-list reducer experiment in
> `/tmp/cabol-bank00-envlist-opt2-20260716/bank-00-core-invariant.blaster`
> compiled the patched `OptimizeApp` / `Basic` stack and rebuilt
> `CabolBlaster.Optimize` in 1.1s, but `CabolBlaster/Optimize.lean` and
> `CabolBlaster/Theorems.lean` were byte-identical to the pre-patch
> `/tmp/cabol-bank00-head-opt-20260716/bank-00-core-invariant.blaster`
> replay. Both `Optimize.trace` files reported the same artifact hashes
> (`o=3810212627554451815`, `i=2741866805773572017`,
> `c=17102260194789272335`), generated `Optimize.olean`, `Optimize.ilean`,
> and `Optimize.c` were byte-identical, and warmed
> `CabolBlaster.Theorems` still timed out after 600s. Do not productize
> environment-level `ConstDataList(txInfoOutputsToListData ...)`
> normalization as Bank-00 closure without a separate hit-counter or
> fixture showing the CEK environment data-list rewrite firing.
> A fresh 2026-07-07 Bank-10 replay with the same exact-one /
> unique-lovelace lowering preserved
> `/tmp/cabol-bank10-after-unique-lovelace/bank-10-transfer.blaster`,
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> only in `CabolBlaster.Theorems` after the full 1200s Lake cap. The
> generated UPLC contains `cto_one2_*` and `sov_lov_one_*`, with no
> `cto_eq_*` or `sov_lov_bound_*` names. Treat Bank-10 as theorem /
> proof-shape closure after source Blasterization, not a missing
> Blasterization item.
> A follow-up Bank-10 indexed-script theorem normalization now rewrites
> projected `hSource*IndexedScript` facts into broad input/output
> `AT SCRIPT-HASH` aggregate hypotheses and simplifies selected
> script-hash constants before the final `blaster` call. In the preserved
> `/tmp/cabol-bank10-after-unique-lovelace/bank-10-transfer.blaster`
> workspace this shrank the traced residual from eight spending branches
> to the single exploit branch, but a stronger source-equality rewrite
> probe still timed out under 600s. Keep the next Bank-10 pass focused on
> the residual native-asset/value-map proof shape or a branch-local proof
> bridge, not source Blasterization.
> A fresh indexed-script-normalized Bank-10 replay in
> `/tmp/cabol-bank10-indexed-script-current/bank-10-transfer.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> in `CabolBlaster.Theorems` after 1200s. The generated theorem is down
> to 348 lines and includes the indexed-script rewrite block; trace-only
> replay leaves one branch with only the native-token aggregate equalities
> `hSource7Eq` / `hSource9Eq` over `inputValue2/inputValue3` and
> `outputValue2/outputValue3`. A post-unfold rewrite probe still timed
> out under 300s because the source equalities do not syntactically bridge
> the compiled `applied_...prop` goal. A follow-up theorem-local aggregate
> bridge probe deriving `Eq.trans hSource7Eq hSource9Eq.symm` after the
> indexed-script rewrites also timed out under 300s
> (`/tmp/cabol-bank10-agg-bridge-probe.log`). Treat Bank-10's next step as
> a compiled CEK/native-asset value-map bridge, not another source
> aggregate bridge.
> A follow-up runner-side `OptimizeApp.lean` scratch added and compiled
> `cabolKnownValueToData?`, reducing whnf `List (Data × Data)` `Value`
> encodings to `Data.Map value`; the helper is now productized in
> `scripts/run_blaster_manifest.sh`. The focused Bank-10 theorem still
> timed out under 300s (`/tmp/cabol-bank10-value-to-data-theorems.log`),
> so keep Bank-10 open for continuation/value-map CEK replay work.
> A follow-up scratch in
> `/tmp/cabol-bank10-indexed-script-current/bank-10-transfer.blaster`
> made the theorem optimizer's mapped data-list nonempty check monadic so
> it can `whnf` the mapped `txInfoInputsToListData.go✝` source before
> simplifying `cabolRunDataListOpResidual ... null` success states. The
> patched `Blaster.Optimize.Rewriting.OptimizeApp` compiled, but the
> focused `CabolBlaster.Theorems` target still timed out under a 300s cap
> (`/tmp/cabol-bank10-mapped-whnf-theorems.log`). Do not promote the
> mapped-list nonempty/`whnf` hook alone as Bank-10 closure; the next
> Bank-10 reducer needs to bridge the full `head`/`tail` native-asset
> value-map path under the prepared CEK residual.
> A later scratch whole mapped-list residual reducer in the same Bank-10
> workspace reduced known `txInfo...ToListData` mapper applications
> before `cabolRunDataListOpResidualSuccess?`, covering the existing
> head/tail/null residual helper instead of only the null shortcut. The
> patched `Blaster.Optimize.Rewriting.OptimizeApp` compiled and rebuilt
> in the focused Bank-10 theorem run, but `CabolBlaster.Theorems` still
> timed out under a 300s cap
> (`/tmp/cabol-bank10-mapped-list-residual-theorems.log`). Do not
> promote the whole mapped-list residual reducer alone as Bank-10 closure;
> the next useful Bank-10 reducer needs a deeper native-asset/value-map
> continuation bridge or a smaller branch-local theorem.
> A follow-up Bank-10 scratch tested the next narrower mapper idea by
> adding a deep `txInfo...ToListData` reducer that `whnf`s the source
> list and encodes `TxInInfo` / `TxOut` heads through the specialized
> known-data helpers before the residual head/tail/null bridge. The
> patched scratch `OptimizeApp.lean` compiled, but the focused
> `CabolBlaster.Theorems` build again timed out under a 300s cap after
> rebuilding `Spec`, `Prepared`, and `Obligations`, with no
> `Theorems.olean`
> (`/tmp/cabol-bank10-specialized-list-head-theorems.log`). Do not
> promote the specialized list-head encoder as Bank-10 closure; the
> remaining blocker is still the larger native-asset/value-map
> continuation or a branch-local theorem bridge.
> A 2026-07-07 Codex Bank-10 probe rebuilt the trace-only theorem module
> directly and preserved `/tmp/cabol-bank10-rewrite-trace-codex.log`.
> The trace confirms the current residual is one spending branch with
> `hSource7Eq` over `inputValue2/inputValue3`, `hSource9Eq` over
> `outputValue2/outputValue3`, and the compiled
> `isSuccessful (applied_bank_10_transfer_negative_second_output_defect.prop
> ...)` goal. A scratch `#print` / unfold probe preserved
> `/tmp/cabol-bank10-prop-shape-probe.log` and shows the prepared prop starts
> as `cabolRunDataListOpResidual 9790 ... 2
> (CardanoLedgerApi.V3.Contexts.txInfoInputsToListData.go ...
> txInfoInputs)`. A verbose final-theorem probe with `blaster (timeout: 1)
> (verbose: 2)` emitted only `Prepared` replay and mapped-list debug lines
> before the 360s shell cap
> (`/tmp/cabol-bank10-verbose-probe-codex.log`), with no SMT
> `Valid` / `Undetermined` output. Treat this as fresh evidence that
> Bank-10 is still pre-SMT theorem optimizer/elaboration scale below the
> compiled CEK/value-map continuation, not a source-level Blasterization
> gap.
> A follow-up generated-dependency scratch in the same Bank-10 workspace
> changed `CardanoLedgerApi.Recursors` so `Recursor.map` elaborates to
> `List.map` instead of a private local `go`. The trace-only
> `CabolBlaster.TheoremsListMapTrace` module rebuilt successfully
> (`/tmp/cabol-bank10-listmap-trace.log`) and moved the first residual
> from `txInfoInputsToListData.go` to a concrete three-input argument:
> `cabolRunDataListOpResidual 9790 ... 2
> [CardanoLedgerApi.IsData.Class.IsData.toData input1, ...]`. The trace
> still contains the native-asset `UnMapData` path and the branch-local
> `hSource7Eq` / `hSource9Eq` equalities. The unmodified generated
> theorem with the mapper-normalized dependency produced no
> `Theorems.olean` before the 600s shell cap
> (`/tmp/cabol-bank10-listmap-theorems-600.log`), and a property-unfolded
> proof variant likewise produced no
> `TheoremsListMapPropProof.olean` before 600s
> (`/tmp/cabol-bank10-listmap-prop-proof-600.log`). Treat dependency-level
> mapper normalization as useful residual-shape evidence only; Bank-10
> still needs a native-asset/value-map continuation bridge.
> A later scratch in the same preserved Bank-10 workspace copied the
> traced theorem to `CabolBlaster.TheoremsCekBridgeProbe` and explicitly
> unfolded `isSuccessful`, the prepared `.prop`, and the data-list /
> pair-list / unConstr / unMap / continue-value CEK residual helpers after
> the branch-local source rewrites. That probe timed out before
> `trace_state` under a 300s Nix/Lake cap
> (`/tmp/cabol-bank10-cek-bridge-trace.log`), so a direct theorem-side
> compiled-prop unfold is not the next closure path. A scratch-only
> `OptimizeApp.lean` projection-spine normalizer compiled
> (`/tmp/cabol-bank10-projection-spine-optimizeapp.log`) but
> `CabolBlaster.Optimize` still timed out under 600s
> (`/tmp/cabol-bank10-projection-spine-optimize.log`). Do not promote
> projection-only mapper normalization for Bank-10; the remaining useful
> target is a deeper compiled CEK/native-asset value-map continuation
> bridge or a smaller semantic helper.
> A productized Bank-10 `UnMapData` residual follow-up now reduces
> concrete `UnMapData` applications and `cabolRunUnMapDataResidual`
> states over `Data.Map xs` to `ConstPairDataList xs`, with
> manifest-runner coverage. A fresh focused Nix optimize run preserved
> `/tmp/cabol-bank10-unmap-fastpath/bank-10-transfer.blaster`; patched
> `Blaster.Optimize.Rewriting.OptimizeApp` compiled, and the generated
> project rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`; an
> earlier direct optimize replay still timed out after the full 1200s
> Lake cap with no `Optimize.olean`. A fresh current-stack strict replay
> in `/tmp/cabol-bank10-current-run/bank-10-transfer.blaster` now gets
> past preparation and obligations, then times out only in
> `CabolBlaster.Theorems` after the full 1200s Lake cap with no
> `Theorems.olean`
> (`/tmp/cabol-bank10-current-run.log`). Treat this as reusable compiled
> CEK proof support and theorem/proof-shape progress, not Bank-10
> closure; the remaining target is still the whole mapped-input/value-map
> continuation or a smaller branch-local proof bridge.
> A 2026-07-08 current-run list-normalized continuation probe in
> `/tmp/cabol-bank10-current-run/bank-10-transfer.blaster` built
> `CabolBlaster.TheoremsListNormTrace` and removes the direct data-list
> residual from the final trace
> (`/tmp/cabol-bank10-current-listnorm-trace.log`), but still leaves one
> `isSuccessful` branch below two `cabolContinueValue 9790` anchors, five
> TxInfo input/output list-normalization references, four `UnMapData`
> occurrences, and the `hSource7Eq` / `hSource9Eq` native-token equality
> facts. The matching `CabolBlaster.TheoremsListNormBlaster` proof copy
> timed out under a 300s wall-clock cap after prep-CEK `Prepared` replay
> and produced no `TheoremsListNormBlaster.olean`
> (`/tmp/cabol-bank10-current-listnorm-blaster.log`). Keep Bank-10 on
> prepared CEK/native-asset value-map continuation work, not mapper/list
> normalization or source Blasterization.
> A follow-up theorem-side equality-simp scratch in
> `/tmp/cabol-bank10-valuemap-bridge-codex` added
> `simp [hSource7Eq, hSource9Eq, PlutusCore.Data.equalsData]` ahead of
> the final `blaster` call on that normalized theorem. It still stopped
> after `Prepared` with no `TheoremsListNormBlaster.olean`; the initial
> 300s run left no build artifact
> (`/tmp/cabol-bank10-valuemap-bridge-simp-300.log`), and a warmed
> pipefail-checked 60s replay records `EXIT:124`
> (`/tmp/cabol-bank10-valuemap-bridge-simp-60.log`). Do not classify the
> remaining blocker as a shallow source-equality rewrite.
> A 2026-07-08 indexed-asset fact probe strengthened the Bank-10 theorem
> antecedent with per-slot account-token facts for input 1, input 2,
> output 1, and output 2. A fresh non-theorem run in
> `/tmp/cabol-bank10-indexed-assets-codex/bank-10-transfer.blaster`
> rebuilt `Spec` and `Obligations`, and the generated theorem extracts
> `hSource8IndexedAsset`, `hSource9IndexedAsset`,
> `hSource12IndexedAsset`, and `hSource13IndexedAsset`. The direct strict
> theorem build still timed out under the full 1200s cap, and
> `/tmp/cabol-bank10-indexed-assets-trace.log` still leaves one
> `isSuccessful` branch, two `cabolContinueValue 9790` anchors, and four
> `UnMapData` occurrences. Keep the indexed facts, but treat that
> high-level `cabolAssetQuantityInValue ... = 1` trace as the
> pre-bounded-fact baseline, not current closure evidence.
> A same-day generator follow-up now closes that fact-shape mismatch for
> bounded contracts: indexed input/output asset-total predicates lower to
> typed bounded first-policy/first-token native-asset scans when linkage
> declares policy/token value-map bounds, while the no-bounds fallback
> remains recursive `cabolAssetQuantityInValue`. The regression suite has
> a bounded indexed-asset fixture, regenerated Bank-10 sources in
> `/tmp/cabol-bank10-bounded-indexed2-codex/bank-10-transfer.blaster`
> expose the bounded scans in `CabolBlaster/Theorems.lean`, and
> `CabolBlaster.Obligations` builds there. Direct strict
> `CabolBlaster.Theorems` still times out under the full 1200s cap
> (`exit=124`) with no `Theorems.olean`, so Bank-10 remains open as
> bounded value-map continuation/proof-search work rather than source
> Blasterization or recursive-vs-bounded fact mismatch.
> A same-day constant data CEK reducer follow-up taught the manifest
> runner's guarded `cabolEvalBuiltinSuccess?` model to reduce
> already-concrete `MapData`, `ListData`, `IData`, `BData`,
> `UnListData`, and `UnBData` builtin applications. A fresh non-reused
> Bank-10 replay in
> `/tmp/cabol-bank10-bdata-codex/bank-10-transfer.blaster` compiled the
> patched `Blaster.Optimize.Rewriting.OptimizeApp`, rebuilt `Spec`,
> prep-CEK `Prepared`, and `Obligations` for the same nonrecursive
> 121,957-byte / 1,487-line / 203-builtin profile, then timed out in
> direct strict `CabolBlaster.Theorems` after the full 1200s cap
> (`exit=124`) with no `Theorems.olean`. Do not promote constant data
> constructor/projection stepping as Bank-10 closure; keep it as reusable
> CEK proof support.
> A fresh opt-trace replay after those reducers preserved
> `/tmp/cabol-bank10-opttrace-bdata-codex/bank-10-transfer.blaster`.
> The direct warmed run rebuilt `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out in generated `CabolBlaster.Optimize`
> after 300s with no `Optimize.olean`. The last profile line reached
> `progress@5789000`, with `funProp.calls=1076525`,
> `funProp.miss=956328`, `opaqueFallback=536192`, and
> `structCache.store=452050`; traversal samples are still dominated by
> full `ScriptContext` / TxInfo Data serialization, CEK
> `Environment.NonEmptyEnvironment`, `Frame.LeftApplicationToTerm`,
> `VCon`, `List.cons`, and Data wrappers around mapper workers. This
> rules out treating the constant data reducers plus bounded facts as a
> path to SMT by themselves; the next plausible Bank-10 work is a guarded
> `cabolContinueValue` / native value-map continuation bridge, not broad
> constructor compaction or more source Blasterization. A fresh
> `/tmp/cabol-bank10-mapped-empty-codex/bank-10-transfer.blaster` replay
> with a productized known mapped-list emptiness shortcut for op-2
> data-list/pair-data-list residuals compiled the patched optimizer and
> rebuilt `Spec` plus `Obligations`, but strict
> `CabolBlaster.Theorems` still timed out after 1200s (`exit=124`), so
> mapper nonemptiness alone is also reusable proof support rather than a
> Bank-10 fix. A fresh 2026-07-09 current-stack replay in
> `/tmp/cabol-bank10-next-bridge/bank-10-transfer.blaster` again rebuilds
> `Spec`, prep-CEK `Prepared`, and `Obligations`, then times out only in
> `CabolBlaster.Theorems`; its raw trace leaves one
> `cabolRunDataListOpResidual 9790` input-mapper anchor, one
> `isSuccessful`, and four `UnMapData` occurrences, and a scratch
> per-slot asset rewrite trace does not reduce those counts.
> A fresh non-reused current-run replay in
> `/tmp/cabol-bank10-current-prop-run/bank-10-transfer.blaster` confirms
> the current op-2 success-proposition fastpath is not enough: `Spec`,
> prep-CEK `Prepared`, and `Obligations` rebuild, then
> `CabolBlaster.Theorems` times out after 1200s
> (`/tmp/cabol-bank10-current-prop-run.log`). A scratch
> `Frame.CaseScrutinee` continuation step in
> `/tmp/cabol-bank10-case-scrutinee-codex` compiles
> `Blaster.Optimize.Rewriting.OptimizeApp`, but the copied Bank-10
> theorem still times out with no `Theorems.olean` under a warmed 1200s
> cap (`/tmp/cabol-bank10-case-scrutinee-theorems-1200.log`). Do not
> promote CaseScrutinee stepping alone; the blocker remains deeper in the
> native-asset/value-map continuation.
> A CEK arithmetic scratch in `/tmp/cabol-bank10-addinteger-codex` added
> `AddInteger` / `SubtractInteger` handling to
> `cabolEvalBuiltinSuccess?`; a combined scratch in
> `/tmp/cabol-bank10-case-add-codex` layered that arithmetic step with
> the boolean CaseScrutinee frame step. Both variants compiled
> `Blaster.Optimize.Rewriting.OptimizeApp`, but both still timed out
> under warmed 1200s theorem replays with no `Theorems.olean`
> (`/tmp/cabol-bank10-addinteger-theorems-1200.log`,
> `/tmp/cabol-bank10-case-add-theorems-1200.log`). The remaining bridge is
> not a single CEK integer-builtin/frame step.
> A repo-runner follow-up now productizes a narrower op-2 mapped-list
> emptiness shortcut in `cabolRunDataListOpResidualSuccess?` and
> `cabolRunPairDataListOpResidualSuccess?`. The helper recognizes known
> TxInfo/signatory serializer applications over concrete list spines and
> short-circuits nonempty `NullList` results to the direct false
> continuation when `remaining` and `stack` are closed. A fresh
> non-reused Bank-10 replay in
> `/tmp/cabol-bank10-mapped-empty-codex/bank-10-transfer.blaster` compiled
> the patched `OptimizeApp` and rebuilt `CabolBlaster.Spec` plus
> `CabolBlaster.Obligations`, but direct strict
> `CabolBlaster.Theorems` still timed out under the full 1200s cap
> (`exit=124`) after prep-CEK `Prepared`, with no `Theorems.olean`.
> A fresh 2026-07-09 focused replay in
> `/tmp/cabol-bank10-next-bridge/bank-10-transfer.blaster` confirms the
> same phase split under current HEAD: `Spec`, prep-CEK `Prepared`, and
> `Obligations` rebuild, then `CabolBlaster.Theorems` times out after
> 1200s for the same 121,957-byte / 1,487-line / 203-builtin profile.
> The raw trace in `/tmp/cabol-bank10-next-bridge-trace.log` still has
> one `isSuccessful`, one `cabolRunDataListOpResidual 9790` over the V3
> input mapper, and four `UnMapData` occurrences; current aggregate
> equality names are `hSource7Eq` and `hSource11Eq`. A scratch per-slot
> asset rewrite trace compiled but left those raw anchor counts
> unchanged, so it is not a closure candidate. The indexed-asset rewrite
> is now productized in generated theorem preludes and covered by the
> Bank-10 generator regression, but applying it to the preserved
> `/private/tmp/cabol-bank10-next-bridge/bank-10-transfer.blaster`
> theorem still timed out under a 300s cap after prep-CEK `Prepared`
> (`/tmp/cabol-bank10-asset-rw-theorems-300.log`, `EXIT:124`). Treat it
> as durable proof-shape support only; the remaining gap is still the
> bounded native-asset/value-map continuation bridge. A follow-up scratch
> equality-map CEK integer bridge in the same workdir compiled
> `Blaster.Optimize.Rewriting.OptimizeApp` and rebuilt the trace, but
> left the same raw anchor counts; generated `CabolBlaster.Optimize`
> still timed out under a 300s cap. The contained reusable piece is now
> productized in `scripts/run_blaster_manifest.sh`: the equality map
> accepts `PlutusCore.Integer.Integer`, top-level Plutus integer builtin
> operands rewrite through it, the guarded CEK success helpers thread the
> map through recursive success/proposition reductions, CEK integer builtin
> payloads first try the bounded first-policy/first-token native-asset
> amount shape before equality-map rewriting for `AddInteger`,
> `SubtractInteger`, `EqualsInteger`, `LessThanInteger`, and
> `LessThanEqualsInteger`, and closed CEK success states are normalized
> once at the optimizer entry point. `make test-blaster-manifest-runner`
> covers those injected lines. Replaying the preserved Bank-10 workspace
> with the productized native-asset equality helper rebuilt patched
> `OptimizeApp`, Blaster/SMT dependencies, `Spec`, prep-CEK `Prepared`,
> and `Obligations`, then timed out in generated
> `CabolBlaster.Optimize` under a 300s cap with no `Optimize.olean`
> (`/tmp/cabol-bank10-native-eq-optimize-300.log`).
> Do not promote that helper as Bank-10 closure; the remaining bridge is
> still the bounded native-asset/value-map continuation.
> A 2026-07-09 private generated-mapper recognizer scratch in
> `/private/tmp/cabol-bank10-next-bridge/bank-10-transfer.blaster`
> widened known TxInfo mapper detection to private
> `txInfo*ToListData.go` names. The scratch optimizer module compiles
> (`/private/tmp/cabol-bank10-private-mapper-optapp.log`), but the raw
> pre-Blaster trace still shows the same direct
> `cabolRunDataListOpResidual 9790` input-mapper anchor, and a real
> warmed `CabolBlaster.Theorems` rebuild still times out under a 300s cap
> after prep-CEK `Prepared`
> (`/private/tmp/cabol-bank10-private-mapper-theorems-300.log`). Treat
> private mapper-name recognition as non-closing scratch evidence.
> A scratch stack-prefix bridge scaffold for the op-2 false continuation
> identified the right CEK frame shape but was left uncompiled and
> unpromoted: the first useful continuation is a per-slot `= 1` asset
> check, while the broad theorem facts are aggregate `= 2` equalities.
> The anonymous `dbi_*` delayed scanner body must be reified back to the
> exact per-slot source asset expression before equality facts can be
> used soundly.
> A 2026-07-10 repo-runner concrete first-entry bounded value-map bridge
> compiled in `Blaster.Optimize.Rewriting.OptimizeApp` and passed the
> lightweight manifest/CTF/audit gates, but a fresh non-reused Bank-10
> replay in `/tmp/cabol-bank10-bounded-bridge-nix/bank-10-transfer.blaster`
> still rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations` before
> timing out in `CabolBlaster.Optimize` after 300s. This rules out the
> concrete first-policy/first-token value-map spine as the missing
> standalone bridge.
> A 2026-07-15 fresh optimizer classification keeps that result open:
> the baseline Bank-10 trace in
> `/private/tmp/cabol-bank10-yolo-trace-20260715` timed out in
> generated `CabolBlaster.Optimize` after `Spec`, prep-CEK `Prepared`,
> and `Obligations`, reaching about `progress@13592000`. A retained
> wrapper-only compact helper for inert TxInfo serialization wrappers
> over known TxInfo mappers/private workers compiled through patched
> `OptimizeApp`/`Basic` and improved the timeout trace to about
> `progress@41802000` in
> `/private/tmp/cabol-bank10-compact-trace-20260715`, but still produced
> no `Optimize.olean`. A broader guarded `List.cons Data ... ...`
> compact experiment also compiled but regressed to about
> `progress@32153000` in
> `/private/tmp/cabol-bank10-listcompact-trace-20260715`, so it was
> backed out. A later runner follow-up productized a similarly conservative
> CEK environment compact guard for exact `EmptyEnvironment` /
> `NonEmptyEnvironment` apps. A fresh generated Bank-10 replay in
> `/private/tmp/cabol-bank10-env-runner-20260715b/bank-10-transfer.blaster`
> compiled patched `OptimizeApp`/`Basic`, `Spec`, prep-CEK `Prepared`, and
> `Obligations`, then timed out only in `CabolBlaster.Theorems` after the
> 180s Lake cap with no `Theorems.olean`. The last complete profile reached
> `progress@36324000`; hot samples remained `List.cons`, `Data.Constr`,
> `CekMachine.step.match_3`, `ifBoundOtherwiseError`,
> `evaluateBuiltinFunction.match_1`, `runSteps`, and `runSteps.match_1`.
> Keep the wrapper/frame/environment compactions as reusable proof support;
> Bank-10 remains structural optimizer/proof-scale work over the CEK
> `runSteps.match_1` tail, not missing source-level Blasterization.
> A same-workspace exact `runSteps.match_1` early app/match reducer also
> compiled, but a 240s `CabolBlaster.Theorems` replay still timed out with
> no theorem/optimize `.olean`; do not promote it as a standalone fix.
> Keep mapped-list emptiness as reusable proof support only; the Bank-10
> blocker remains bounded native-asset/value-map continuation proof
> search.
> A fresh 2026-07-04 Bank-00 run with the productized known-case
> proof-fastpath kept the generated workdir at
> `/tmp/cabol-bank00-current-strict`; warm `CabolBlaster.Prepared`
> completed, but direct `CabolBlaster.Theorems` still timed out after a
> 600s shell cap with no diagnostics, at the final
> `blaster (timeout: 10)` over the large bounded-output source
> hypotheses.
> A 2026-07-02 bounded theorem FUNCTION operand lowering removed another
> recursive helper source for bounded contexts, but a bank-00
> guard-function theorem probe still timed out in `CabolBlaster.Theorems`
> after 300s. A later bank-00 source-pruning pass removed the proof-only
> account-owner datum assumption plus matching unused redeemer field;
> fresh `Prepared`, `Obligations`, and `Diagnostics` still build for the
> nonrecursive profile, while warmed `Theorems` still times out after
> 300s.
> Earlier payout lower-bound probes tested replacing attacker/cheque payout
> witnesses with `COUNT AT LEAST 1`; a fresh Bank-00 lower-bound run still
> builds `Prepared`, `Obligations`, and `Diagnostics`, while warmed
> `Theorems` still times out after 300s.
> A scratch generated Bank-00 theorem probe that also cleared the
> exploit-only negative-balance datum witness before `blaster` still
> timed out after 300s.
> A later Bank-00 source pass kept the exact account output count but
> lowered that negative-balance datum witness to `COUNT AT LEAST 1`;
> fresh non-theorem targets still build for the nonrecursive profile,
> while warmed `Theorems` still times out after 300s.
> A fresh 2026-07-04 strict recheck in
> `/tmp/cabol-bank00-current-proof/bank-00-core-invariant.blaster` rebuilt
> `Spec`, `Prepared`, and `Obligations` with the current prep-CEK profile;
> direct warmed `CabolBlaster.Optimize` completed in 7.0s with
> `Undetermined`, while strict `CabolBlaster.Theorems` timed out after
> the full 1200s Lake cap. Bank-00 is still theorem/SMT proof-search work
> after optimization, not generated source, CEK preparation, or optimizer
> scale.
> A fresh 2026-07-05 Bank-00 indexed-output recheck in
> `/tmp/cabol-bank00-indexed-output-proof/bank-00-core-invariant.blaster`
> kept exact bank/account output counts while using indexed output
> witnesses for the bank continuation, negative account datum, and
> attacker payout. The generated theorem performed output-only bounded
> output splitting and projected indexed output source facts; `Spec`,
> `Prepared`, and `Obligations` built for the same 61,848-byte /
> 763-line / 99-builtin nonrecursive profile, but strict
> `CabolBlaster.Theorems` still timed out after the full 1200s Lake cap.
> Treat Bank-00 as theorem/SMT proof-search, not missing indexed-output
> Blasterization.
> A fresh 2026-07-06 Bank-00 scratch source probe in
> `/tmp/cabol-bank00-count-atleast-proof/bank-00-core-invariant.blaster`
> replaced only the attacker payout witness with
> `OUTPUTS AT ADDRESS ... WITH LOVELACE AT LEAST ... COUNT AT LEAST 1`.
> The generated project kept the same nonrecursive 61,848-byte /
> 763-line / 99-builtin profile; warmed `Spec`, `Prepared`, and
> `Obligations` built, but strict `CabolBlaster.Theorems` timed out under
> the full 1200s cap with no `Theorems.olean`. Do not promote the payout
> count-at-least rewrite as a Bank-00 closure.
> A later Bank-00 redeemer-split guard keeps deep redeemer field
> destructuring restricted to source predicates that explicitly mention the
> current redeemer. Regenerated Bank-00 now keeps the indexed-output theorem
> prelude without `cases redeemer`; the warmed theorem build times out under
> a 180s shell cap instead of failing early with a deterministic `whnf`
> heartbeat and stack overflow. Do not re-enable broad redeemer splitting
> for Bank-00's valid-context field guards.
> A later warmed trace-only probe in `/tmp/cabol-bank00-theorem-scratch`
> replaced only the final solver with `trace_state; admit`; it built in
> about 15s and printed six residual spending goals. Clearing the broad
> exact bank/account output-count scans (`hSource2`/`hSource4`) before the
> real final solver still timed out under a 300s shell cap after replaying
> `Prepared`, and clearing the exploit-only negative-balance indexed datum
> projection did the same. Naively splitting the exact bank/account count
> disjunctions widened the trace to 24 residual goals. Keep Bank-00 on a
> smaller branch-local acceptance bridge or deeper prepared-residual
> bridge; do not spend the next pass on count-source clearing,
> exploit-datum projection clearing, or broad count-branch splitting.
> A fresh 2026-07-05 Bank-00 current-next run in
> `/tmp/cabol-bank00-current-next/bank-00-core-invariant.blaster` rebuilt
> the current profile with warmed local Blaster patches: `Prepared` and
> `Obligations` pass, and `CabolBlaster.Optimize` reports
> `Undetermined` in 4.3s. Baseline `CabolBlaster.Theorems` still times
> out under a 60s shell cap after replaying `Prepared`. A trace-only
> copy builds in 7.6s and leaves two residual `isSuccessful` spending
> goals in 1,374 log lines. Removing the diagnostic goal's unused
> `let _ := ctx` trims the trace to 1,316 lines but keeps the same two
> residual goals, times out as a real theorem under 120s, and introduces
> an unused-parameter warning; adding theorem-local `dsimp` before the
> final solver also times out under 180s, and `try simp_all` before the
> final solver times out under 300s. Do not promote no-let, `dsimp`, or
> generic `simp_all` as the Bank-00 fix; the next useful work remains a
> branch-local residual acceptance bridge for those two compact branches
> or a deeper CEK/Data residual bridge.
> A follow-up scratch bridge in the same preserved Bank-00 workspace
> captured concrete redeemer accessor witnesses for owner, attacker
> address, negative balance, remaining lovelace, and withdrawn lovelace
> before the generated context split. The trace-only variant normalized
> those facts but still left the same two `isSuccessful` spending goals;
> the real theorem variant timed out under a 300s shell cap. Attempts to
> derive output-2 not-bank/not-account facts from the exact count
> disjunctions did not produce persistent local facts in the generated
> tactic shape. Do not promote redeemer-accessor normalization or the
> current output-count bridge as standalone Bank-00 closure.
> A follow-up Bank-00 generated-theorem pass taught the generic
> output-datum splitter to ignore indexed-output datum predicates that are
> already handled by the indexed output-datum-field splitter. A fresh
> `/tmp/cabol-bank00-indexed-datum-shrink` generation removed the
> unnecessary `outputDatum` split while keeping the needed `outputDatum2`
> split; the warmed trace-only module
> `CabolBlaster.TheoremsIndexedDatumShrinkTrace` built and reduced the
> residual spending goals from six to two (1,426 trace lines). The real
> `CabolBlaster.TheoremsIndexedDatumShrink` build still timed out under a
> 300s shell cap after replaying `Prepared`, so this is proof-shape
> progress, not Bank-00 strict closure.
> A later Bank-00 opaque-payout-tail scratch in
> `/tmp/cabol-bank00-opaque-payout-tail-proof/bank-00-core-invariant.blaster`
> exposed only output 0 bank-lovelace and output 1 account-datum indexed
> projections, omitted the output 2 attacker-payout projection, and left
> the payout tail opaque. Fresh `Spec`, `Prepared`, and `Obligations`
> built, but strict `CabolBlaster.Theorems` still timed out after the
> full 1200s Lake cap. Replacing only the final solver with
> `trace_state; admit` built in 2.0s and left one residual
> `isSuccessful` spending goal, improving on the earlier two-goal trace
> but still not closing the theorem. Do not promote payout-tail opacity
> alone; the next Bank-00 step should target a branch-local helper for
> that one residual goal over the projected output 0/output 1 facts.
> A 2026-07-06 follow-up in the same preserved opaque-tail workspace
> added scratch `CabolBlaster.TheoremsOneResidualBridge`. A broad final
> `simp` bridge timed out before tracing under a 300s manifest-runner cap,
> so it is not a useful generated prelude. Direct `lake env lean` tracing
> of the minimal final `trace_state; admit` form rebuilt quickly and
> confirmed exactly one residual spending branch
> (`mk.mk.SpendingScript.cons.cons.cons.ScriptCredential.ScriptCredential.OutputDatum.Constr.cons`)
> with the output 0 bank/output 1 account indexed facts present. Adding
> only final `dsimp` rebuilt in under 30s and removed the shallow
> `have x := ctx` wrapper, but the goal remained the same prepared
> `isSuccessful` application. Replacing the trace with `dsimp; blaster`
> then timed out under a 300s direct Lean cap with no proof. Treat the
> shallow wrapper as ruled out; the remaining Bank-00 work is still a
> branch-local proof of the prepared `isSuccessful` residual or a deeper
> CEK/Data residual bridge.
> A later scratch pass in that same module named the opaque third output
> and payout tail during the generated output-list split, then used
> `hValidContext9` to case the tail before the final solver. The direct
> trace rebuilt and changed the single residual branch to the exact
> three-output shape
> (`mk.mk.SpendingScript.cons.cons.cons.ScriptCredential.ScriptCredential.OutputDatum.Constr.cons.nil`);
> `hSource6` now points directly at the named `outputData3` payout and
> the trace is 621 lines. The matching strict `blaster` attempt still
> timed out under a 300s direct Lean cap, so exact payout-tail splitting
> is useful residual evidence but not Bank-00 closure. A separate attempt
> to simplify `cabolOutputsAtAddressLovelaceAtLeastCountBounded` before
> opening the prepared residual failed immediately with `simp made no
> progress`, confirming the count helper is not syntactically visible at
> that point.
> A follow-up branch-local facts probe derived explicit
> `hOutput3NotBank` and `hOutput3NotAccount` facts from the exact
> bank/account output-count disjunctions after the exact-tail split, then
> cleared those broad source count scans before the final residual. The
> trace rebuilt cleanly, kept the same exact three-output residual,
> included the two output-3 not-role facts, and shrank to 593 lines. The
> matching strict theorem still timed out under a 300s direct Lean cap, so
> output-role fact extraction and count-hypothesis clearing are ruled out
> as standalone Bank-00 closure. The next Bank-00 pass should target the
> prepared `isSuccessful` residual itself or a deeper CEK/Data bridge.
> A later Bank-00 signer/redeemer-shape scratch in the same preserved
> opaque-tail workspace split the bounded one-signatory witness and the
> `BANK-REDEEMER` field spine after the exact three-output branch facts.
> The signer-only trace kept one residual goal and normalized `hSource1`
> to the first signatory equality
> (`/tmp/cabol-bank00-signer-trace.log`, 568 lines). The combined
> signer/redeemer trace also kept one residual and made the owner,
> negative balance, remaining lovelace, withdrawn lovelace, and attacker
> address facts concrete:
> `hSource1 : owner = first signer`,
> `hSource5IndexedDatumField : account datum head = Data.I negative`,
> `hSource3IndexedLovelace : lovelaceOf output0 = remaining`, and
> `hSource6 : cabolOutputAddressMatches attacker output3 = true ∧
> withdrawn ≤ lovelaceOf output3`
> (`/tmp/cabol-bank00-signer-redeemer-trace.log`, 797 lines). The
> matching strict `CabolBlaster.TheoremsSignerRedeemer` run still timed
> out under a 300s direct Lean cap and left no
> `TheoremsSignerRedeemer.olean`
> (`/tmp/cabol-bank00-signer-redeemer-strict.log`). Treat accessor
> normalization as useful residual evidence, not closure; the remaining
> Bank-00 blocker is now the prepared CEK/Data residual over already
> concrete owner/signatory/output facts.
> A later direct residual probe in the same opaque-tail workspace stopped
> at the `cabolRunDataListOpResidual ... 2 signatories` boundary
> (`/tmp/cabol-bank00-signer-redeemer-boundary-trace.log`, 2,212
> lines). Raw strict `blaster` at that boundary timed out under 300s.
> Adding narrow CEK reductions for `expectedArgs`, `HeadList`,
> `tryCatchSome`, and `Except.pure` replayed the bounded signer-membership
> branch and exposed the next output/datum/value residual
> (`/tmp/cabol-bank00-signer-redeemer-expected-more-trace.log`, 2,184
> lines). The matching strict reduced-boundary theorem still timed out
> under a 300s direct Lean cap
> (`/tmp/cabol-bank00-signer-redeemer-expected-more-strict.log`), so do
> not retry raw signer-boundary Blaster or promote the CEK-step script as
> closure. The remaining Bank-00 blocker is the output/value compiled CEK
> branch after signer membership has been replayed.
> A follow-up data/integer CEK-tail scratch in the same workspace
> confirmed the builtin names and extended the reducer over
> `unConstrData`, `unMapData`, `unIData`, `equalsData`, integer
> arithmetic/comparison, and pair projections. The trace
> (`/tmp/cabol-bank00-signer-redeemer-data-integer-trace.log`) still has
> one `isSuccessful` residual and grows to 2,296 lines, but moves below
> the initial `ForceFrame` / `IfThenElse` return frames to a direct
> `EqualsInteger` output/data-count CEK application. The matching strict
> theorem timed out under 300s
> (`/tmp/cabol-bank00-signer-redeemer-data-integer-strict.log`). Do not
> promote broad data/integer CEK unfolding as Bank-00 closure; the next
> useful target is a branch-local helper for that lowered equality/count
> tail or a prepared CEK helper that avoids serializing full `TxOut` data.
> A later Bank-00 equality-tail scratch in the same opaque-tail workspace
> added local `txInfoOutputsToListData` cons/nil rewrites before opening the
> prepared residual. `CabolBlaster.TheoremsSignerRedeemerEqualsIntegerTailTrace`
> builds quickly and shrinks the trace to 1,522 lines; `dbi_12` is now a
> literal three-element `ConstDataList` instead of ending in
> `txInfoOutputsToListData []`. The matching strict
> `CabolBlaster.TheoremsSignerRedeemerEqualsIntegerTail` still timed out under
> a 300s direct Lean cap
> (`/tmp/cabol-bank00-equals-integer-tail-strict.log`), so output-list nil
> exposure is useful residual evidence but not closure. A validity-tail trace
> that kept `hValidContext18` also built, but the fact remained stuck behind
> `CardanoLedgerApi.V3.Contexts.validOutputs.go✝`; a standalone
> `ProbeValidOutputsThree` could not prove the three-output shape by `rfl` or
> focused `simp`. A generic `ProbeOutputAddressBridge` initially reduced to the
> missing direction from
> `IsData.fromData expected = some output.txOutAddress` to
> `equalsData (IsData.toData output.txOutAddress) expected = true`. A later
> scratch pass proved the supporting `Credential`, `StakingCredential`,
> `Option StakingCredential`, and `Address` `fromData -> toData` roundtrip
> lemmas in `CabolBlaster.ProbeIsDataRoundtrip`, then rebuilt
> `CabolBlaster.ProbeOutputAddressBridge` successfully. Wiring that bridge into
> `CabolBlaster.TheoremsSignerRedeemerEqualsIntegerTailTrace` derived
> `cabolDataTxOutAddressMatches redeemerField_1 (IsData.toData outputData3) =
> true`, but the trace still ended at the same single `IfThenElse` /
> output-data CEK residual (1,526 lines versus the prior 1,522). A separate
> `ProbeValidOutputsProject` confirmed that unfolding
> `CardanoLedgerApi.V3.Contexts.validOutputs` leaves the unreferenceable local
> recursor `validOutputs.go✝ [out1, out2, out3] = true`; `#check` cannot name
> `validOutputs.go`. A later scratch probe found a usable cons-style theorem
> instead: `CabolBlaster.ProbeValidOutputsCons` proves
> `validOutputs (out :: rest) = (validTxOutValue out.txOutValue &&
> validOutputs rest)` by `rfl`, and `probeValidOutputsThird` derives output-3
> value validity for the exact three-output list. A focused
> `CabolBlaster.ProbeOutputLovelaceBridge` then proved
> `cabolDataTxOutLovelace (IsData.toData output) = lovelaceOf output.txOutValue`
> from `validTxOutValue output.txOutValue = true`, with explicit impossible
> non-Ada policy/token branches. Wiring both the address and lovelace bridges
> into `CabolBlaster.TheoremsSignerRedeemerEqualsIntegerTailTrace` derived
> `hOutput3ValidValue`, `hOutput3DataLovelace`, and the rewritten data-level
> lower bound; the trace still ended at one `IfThenElse` / output-data CEK
> residual (1,576 lines), and the matching strict
> `CabolBlaster.TheoremsSignerRedeemerAddressLovelaceTail` timed out under a
> 300s direct Lean cap. Do not retry output-list nil rewriting, broad address
> bridging, direct `validOutputs.go✝` projection, or address+lovelace bridge
> facts as standalone fixes. The next useful Bank-00 pass should target a
> narrow prepared CEK/helper bridge for the exact three-output data/value tail
> after those facts are already available.
> A 2026-07-07 production follow-up moved the useful output-list mapper
> support into generated `CabolBlaster.Spec` as
> `cabolTxInfoOutputsToListData_nil` and
> `cabolTxInfoOutputsToListData_cons`. Focused generator tests pass, a fresh
> `/tmp/cabol-bank00-output-list-spec/bank-00-core-invariant.blaster`
> workspace builds `CabolBlaster.Spec` and `CabolBlaster.Obligations` under
> `BLASTER_LAKE_PREP_CEK=1`, and a direct 300s theorem attempt builds
> `Prepared` but still leaves no `Theorems.olean`
> (`/tmp/cabol-bank00-output-list-theorems-300.log`). The mapper helper is
> therefore productized proof support, not closure; keep the open work on the
> exact three-output CEK/Data/value tail.
> A same-day runner follow-up productized the next narrow proof-fastpath:
> known TxInfo data-list mapper heads now reduce generated `TxOut` values
> to explicit `Data.Constr` values, and V3 `TxInInfo` heads recursively
> reduce their resolved outputs the same way. Manifest-runner regression
> coverage asserts `cabolKnownTxInfoDataListHead?` and its cons-site use;
> focused runner/driver/validator/audit checks pass. A fresh
> `/tmp/cabol-bank00-head-data-fastpath/bank-00-core-invariant.blaster`
> run builds `CabolBlaster.Optimize` in 1.9s with `Undetermined`, but a
> direct 300s `CabolBlaster.Theorems` attempt still rebuilds `Prepared`
> and leaves no `Theorems.olean`
> (`/tmp/cabol-bank00-head-data-fastpath-theorems-300.log`). This keeps
> Bank-00 open on the output/data/value CEK tail or an equivalent
> source-fact bridge; it does not reopen source Blasterization.
> A further same-day runner follow-up also routes generic list-to-data and
> V3 `TxInInfo` resolved-output conversion through that head reducer, and
> adds a narrow success-state reducer for the Bank-00 `IfThenElse` CEK
> branch-frame shape. The real patched Bank-00 workspace
> `/tmp/cabol-bank00-branch-frame-fastpath2/bank-00-core-invariant.blaster`
> builds `CabolBlaster.Optimize` in 2.0s with `Undetermined`, but a direct
> 300s `CabolBlaster.Theorems` attempt still times out after `Prepared`
> replay and leaves no `Theorems.olean`
> (`/tmp/cabol-bank00-branch-frame-theorems-300.log`). Manifest-runner,
> CTF driver, manifest validator, CTF audit, and diff whitespace checks
> pass. Treat this as proof-support only; do not retry the same shallow
> branch-frame reducer as Bank-00 closure.
> A later same-day guarded CEK-success fastpath extended the runner-side
> `OptimizeApp.lean` reducer to value-argument-only (`ArgV`) builtin
> application, `Lam`/`VLam`, environment lookup, `Apply`, `Force`,
> `Delay`, `Builtin expectedArgs`, and the Bank-00 tail builtins
> `HeadList`, `TailList`, `NullList`, `FstPair`, `SndPair`,
> `UnConstrData`, `EqualsData`, `EqualsInteger`, and
> `LessThanEqualsInteger`. The manifest-runner regression asserts the
> `ArgV` guard and lambda/application helper surface. A fresh non-reused
> Bank-00 replay in
> `/tmp/cabol-bank00-cek-eval-argv-fastpath/bank-00-core-invariant.blaster`
> compiled the real patched `OptimizeApp`, rebuilt `Spec`, prep-CEK
> `Prepared`, `Obligations`, and `CabolBlaster.Optimize` in 1.4s with
> `Undetermined`, but direct `CabolBlaster.Theorems` still timed out under
> a 300s shell cap after `Prepared` replay and `PlutusCore.Data.Lemmas`,
> with no `Theorems.olean`
> (`/tmp/cabol-bank00-cek-eval-argv-fastpath-theorems-300.log`). Exact
> `.prop` tracing built quickly
> (`/tmp/cabol-bank00-cek-eval-argv-fastpath-prop-trace.log`, 4,591
> lines) and still leaves `cabolRunDataListOpResidual 9762 ... 2` over
> `CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData.go✝
> txInfoSignatories`; `dbi_12` is already the concrete three-output
> `ConstDataList`. Splitting `txInfoSignatories` from the bounded
> one-signatory source hypothesis changes the trace to
> `go✝ (head :: tail)` but the corresponding real proof still timed out
> under 300s with no olean
> (`/tmp/cabol-bank00-cek-eval-argv-fastpath-signer-split-proof-300b.log`).
> Treat the guarded CEK reducer as reusable proof support, not Bank-00
> closure; do not promote simple signatory splitting. The next Bank-00
> pass should bridge the signatory mapper/null-list residual from the
> signed-owner source fact or consume the concrete `dbi_12`
> output/data/value continuation directly.
> A follow-up Bank-00 CEK-frame scratch added definitional
> `runSteps` rewrite lemmas for `Return (LeftApplicationToTerm ...)`,
> `Eval (Apply ...)`, and `Eval (Builtin ...)` in the same
> `TheoremsSignerRedeemerEqualsIntegerTailTrace` module. The first trace
> (`/tmp/cabol-bank00-frame-step-trace.log`) stepped the residual from a
> `State.Return` with a `LeftApplicationToTerm` frame to the next
> `State.Eval` at fuel 9708. Adding the apply/builtin head reducers moved the
> trace to evaluation of the first `EqualsInteger` argument at fuel 9704
> (`/tmp/cabol-bank00-builtin-arg-trace-3.log`, 1,733 lines), confirming the
> current blocker is the generated output-count term over `dbi_12`, not the
> outer CEK frame plumbing. The matching strict
> `CabolBlaster.TheoremsSignerRedeemerFrameSteppedTail` still timed out under
> a 300s direct Lean cap, so do not retry deterministic CEK frame stepping as
> a standalone closure. The next Bank-00 pass should target the whole
> first-argument output-count term or a semantic bridge from the available
> output-data address/lovelace facts into that generated count expression.
> A follow-up Bank-00 script-hash/data bridge probe split out
> `CabolBlaster.ProbeOutputScriptHashBridge`, proving
> `cabolDataTxOutScriptHashMatches scriptHash (IsData.toData output) =
> cabolHasScriptAddress scriptHash output` for generated `TxOut` values;
> the focused module built successfully in the preserved opaque-tail
> workspace. Wiring those facts into
> `CabolBlaster.TheoremsSignerRedeemerEqualsIntegerTailTrace` derives
> concrete data-level bank-script match facts for output 0, output 1, and
> output 3, but does not by itself rewrite the UPLC CEK residual because
> the current goal is still an unevaluated generated `Apply`/`Var` spine.
> A narrow variable/`NullList` CEK-step trace
> (`/tmp/cabol-bank00-var-step-trace.log`, 2,179 lines) moves past the
> previous first-argument count-fold blocker to an `IfThenElse` return
> frame at fuel 9699. Adding a delay-frame rewrite did not move that
> residual further (`/tmp/cabol-bank00-if-delay-step-trace.log`, also
> 2,179 lines). Treat the script-hash bridge and variable-step replay as
> useful residual evidence, not Bank-00 closure; the next useful helper is
> a precise branch-frame/`IfThenElse` CEK reducer or a prepared residual
> bridge that directly consumes the three data-level output role facts.
> A 2026-07-07 follow-up added the already-derived output 2 data-level
> address match and lovelace lower-bound facts to the lowered tail. The
> trace stayed at 2,179 lines with the same direct `EqualsInteger`
> residual. Adding lowered-boundary `simp_all` was cheap and trimmed the
> trace to 2,172 lines, but the corresponding real solver
> `CabolBlaster.TheoremsSignerRedeemerPayoutFactsSimpAll` still timed out
> under a 180s direct Lean cap. Do not spend the next Bank-00 pass on
> more generic final simplification or payout-fact plumbing; isolate the
> output/data-count CEK equality itself.
> A follow-up Bank-00 constructor-tag/datum-shape scratch in the same
> workspace split the current redeemer `Data.Constr` tag and simplified
> the spending datum shape before tracing the final residual. The
> tag-only trace still kept one residual
> (`/tmp/cabol-bank00-tag-datum-trace.log`, 768 lines). Splitting the
> tag's `Int.ofNat` spine widened the proof surface to two residual
> `isSuccessful` goals, one for tag zero and one for `↑n + 1`
> (`/tmp/cabol-bank00-tag-datum-nat-trace.log`, 955 lines). A local
> `Data.Constr (↑n + 1)` pattern lemma compiles in the generated project
> (`/tmp/cabol-bank00-data-constr-pattern-probe-clean.log`), but adding
> it to the scratch theorem did not reduce the actual branch trace:
> `/tmp/cabol-bank00-tag-datum-simp-lemma-trace.log` still has the same
> two residuals. Do not promote broad redeemer tag/datum splitting or
> constructor-pattern simp lemmas as Bank-00 closure; the useful next
> move remains a branch-local proof of the already-concrete tag-zero CEK
> residual or a deeper `isSuccessful` reducer.
> A fresh 2026-07-05 Bank-02 indexed-projection recheck in
> `/tmp/cabol-bank02-current-projection-proof/bank-02-mutual-exclusion.blaster`
> used the current singular indexed-output theorem prelude, including
> output-record/address/datum splitting plus local projections for the
> output 0 account continuation, output 1 bank lovelace, and output 2
> attacker payout source facts. `Spec`, `Prepared`, and `Obligations`
> built for the same 83,895-byte / 1,030-line / 159-builtin
> nonrecursive profile, but strict `CabolBlaster.Theorems` still timed
> out after the full 1200s Lake cap. Treat Bank-02 as theorem/SMT
> proof-search, not missing indexed-output source-fact projection.
> Scratch theorem modules in that preserved workspace show the current
> generated prelude leaves exactly four residual spending goals before
> the final solver. Adding `try simp_all; try omega` before the final
> solver did not build under a 300s shell cap, and lowering the final
> solver to `blaster (timeout: 1)` still timed out under a 180s shell cap.
> A later transparent-datum contradiction split cases the valid-context
> fact that equates the transparent input datum with the spending input
> datum after the generated own/input datum split. A scratch trace reduced
> the residual Bank-02 spending goals from four to two, but a fresh strict
> run in
> `/tmp/cabol-bank02-transparent-proof/bank-02-mutual-exclusion.blaster`
> still built `Spec`, `Prepared`, and `Obligations` before
> `CabolBlaster.Theorems` timed out after the full 1200s Lake cap.
> A later bounded-context-tail theorem generator pass now splits
> input/output list spines through the declared `FIELD-INDEX ... OCCURS`
> bounds instead of stopping at the highest indexed source predicate. A
> fresh Bank-02 run in
> `/tmp/cabol-bank02-bound-tail/bank-02-mutual-exclusion.blaster`
> generated the expected finite `outputRest3` tail contradiction split and
> rebuilt `Spec`, `Prepared`, and `Obligations`, but strict
> `CabolBlaster.Theorems` still timed out after the full 1200s Lake cap.
> Treat the symbolic output-tail issue as closed; at that checkpoint,
> Bank-02 was still final
> theorem/SMT proof-search work.
> A later redeemer/tag theorem generator pass now splits the current
> redeemer payload, unfolds `cabolCurrentRedeemerConstrTagIs` once, and
> splits the top-level declared redeemer fields used by Bank-02. A fresh
> `/tmp/cabol-bank02-redeemer-tag-proof/bank-02-mutual-exclusion.blaster`
> run rebuilt `Spec`, `Prepared`, and `Obligations`, but strict
> `CabolBlaster.Theorems` still timed out after the full 1200s Lake cap.
> A scratch spending-datum payload split is ruled out as a standalone
> fix: that generated theorem failed earlier with a deterministic `whnf`
> heartbeat and stack overflow at `CabolBlaster/Theorems.lean:14`.
> A fresh post-redeemer-narrowing Bank-02 recheck in
> `/tmp/cabol-bank02-redeemer-narrow-proof/bank-02-mutual-exclusion.blaster`
> rebuilt `Prepared` and `Obligations`; strict `CabolBlaster.Theorems`
> still timed out under a 300s shell cap after replaying `Prepared`. A
> matching high-heartbeat `trace_state; admit` scratch build also timed
> out under a 300s shell cap after replaying `Prepared`, so the narrowed
> redeemer split does not change Bank-02's classification. Do not retry
> the same trace/admit probe without a smaller residual theorem.
> A 2026-07-05 delayed indexed-output clearing probe in
> `/tmp/cabol-bank02-next-session/bank-02-mutual-exclusion.blaster`
> found that the generated projection block was clearing
> `hSource4`..`hSource8` before later datum/redeemer structural split
> tactics that still referenced those names. The original scratch trace
> was 119,003 lines because those guarded `simp` steps no-oped and left
> the redeemer integer-field constructor grid alive; delaying the clear
> until after structural splitting reduced the trace to 2,167 lines with
> two residual goals over integer redeemer fields. The representative
> delayed-clear-plus-final-clear scratch theorem still timed out under a
> 600s shell cap after replaying `Prepared`, so Bank-02 remains final
> theorem/proof-search work. The next non-duplicative Bank-02 pass should
> target attacker-address-match inversion or branch-local residual
> acceptance lemmas, not another broad split/clear ordering pass.
> A follow-up Bank-02 attacker-address probe proved the local helper
> `cabolOutputAddressMatches expected output = true ->
> IsData.fromData expected = some output.txOutAddress` in
> `/tmp/cabol-bank02-next-session/bank-02-mutual-exclusion.blaster`.
> Wiring that helper into the delayed-clear theorem preserved the compact
> two-goal trace, but `CabolBlaster.TheoremsAddressBridge` still timed
> out under a 300s shell cap. A stricter compact-context variant also
> derived the lovelace lower-bound fact, cleared the original boolean
> `hSource8IndexedOutput` predicate, and kept only decoded-address plus
> lovelace facts in the residual context; that trace stayed at two goals,
> but `CabolBlaster.TheoremsAddressCompactProof` also timed out under
> 300s. Treat plain address-match inversion as classified; the next
> non-duplicative pass needs branch-local residual acceptance lemmas or a
> deeper prepared-residual bridge.
> A fresh 2026-07-05 current recheck in
> `/tmp/cabol-bank02-address-bridge-current/bank-02-mutual-exclusion.blaster`
> rebuilt `Prepared` and `Obligations`; strict `CabolBlaster.Theorems`
> still timed out under a 180s shell cap after replaying `Prepared`.
> Replacing only the final solver with `trace_state; admit` exposed an
> unused final indexed-output datum-field tail `rename_i` that could report
> `too many variable names provided` in scratch traces. The generator now
> emits the tail rename only when another field split follows; regenerated
> `CabolBlaster.TheoremsGuardedDatumTrace` builds without generated-name
> errors. The guarded trace still has 256 residual `have x` goals
> (146,956 lines), and a same-project address-match compact trace also has
> 256 goals while growing slightly. Treat this as theorem-shape hygiene and
> traceability progress, not Bank-02 closure; do not promote address-match
> compaction as a standalone fix.
> A follow-up targeted split reintroduced the parent `outputDatum` case split
> for indexed output-datum-field theorems, which reduced the current trace to
> 128 residual goals (73,438 lines). Unguarding only indexed output tail splits
> did not reduce it further. A narrower redeemer-split change now repeats the
> broad redeemer field simplification only when the theorem has indexed output
> datum-field predicates; the preserved broad-redeemer scratch copy built at
> two residual goals (~2,055 lines), matching the older compact scratch shape.
> The regenerated `TheoremsGeneratedBroadTrace` emits the same split profile,
> but a warmed Lake trace run still timed out under a 600s shell cap after
> `Obligations` and before trace output. Treat this as proof-shape recovery for
> Bank-02, not strict proof closure; the next pass remains branch-local
> residual theorem work or a deeper prepared-residual bridge, not global
> redeemer broadening.
> A later Bank-02 branch-local residual probe in the same preserved
> workspace copied the compact theorem to
> `CabolBlaster.TheoremsBranchLocalTrace` and cleared only the output-1 /
> output-2 projection facts (`hSource7IndexedScript`,
> `hSource7IndexedLovelace`, `hSource8AddressMatch`, and
> `hSource8Lovelace`) immediately before the final residual. The trace
> still had two goals, but the actual residual contexts retained only the
> output-0 account-script / datum-field witnesses plus ledger validity
> facts; output-1/output-2 occurrences were limited to earlier linter
> notes. The matching proof module
> `CabolBlaster.TheoremsBranchLocalProof` replayed `Prepared` and then
> timed out under a 300s shell cap, so irrelevant-branch fact clearing is
> classified as useful context reduction but not Bank-02 closure.
> Do not spend the next Bank-02 pass on source count witnesses, generic
> pre-solver simplification, solver-timeout tuning, or transparent-datum
> contradiction splitting; target a smaller residual theorem or a deeper
> prepared-residual bridge.
> A 2026-07-06 Bank-02 opaque-output-tail theorem-shape pass supersedes
> that open classification. The generator now keeps later outputs opaque
> for the Bank-02 indexed-output theorem shape, omits projections for
> opaque tail outputs, skips redundant tail splitting when only output 0
> is exposed, imports `PlutusCore.Data.Lemmas`, and simplifies projected
> `equalsData` facts before the final solver. A fresh non-reused prep-CEK
> gate in
> `/tmp/cabol-bank02-final-proof/bank-02-mutual-exclusion.blaster` built
> `Spec`, `Prepared`, `Obligations`, and `CabolBlaster.Theorems`; the
> theorem target built in 270s and reported `Valid`. Bank-02 is now
> strict focused/Nix Blaster `Valid`.
> A later current-HEAD Bank-00 probe rebuilt `Prepared`, `Obligations`,
> and `Diagnostics`, then confirmed that scratch output-only output/address
> splitting, reduced-hypothesis clearing, and `CabolBlaster.Optimize` all
> still time out after 300s.
> A later Bank-00 LT-negative probe replaced the proof-only datum scan
> with `FUNCTION LT-INTEGER(NEGATIVE-BALANCE, 0) IS TRUE`; non-theorem
> targets still build for the same nonrecursive profile, while warmed
> `Theorems` still times out after 300s. Generated-theorem scratch
> variants that added explicit bounded-count/payment facts, unfolded
> residual list-operation helpers, or retained all valid-context facts
> also timed out. A later bounded structural-split probe that destructured
> `ctx`, `txInfo`, `scriptInfo`, signatories, and the `OUTPUTS OCCURS 3`
> spine before `simp_all; blaster` still timed out after 300s. A later
> residual-list success-state reducer in the local Blaster proof fastpath
> rebuilt Bank-00 `Prepared`, `Obligations`, and `Diagnostics`; with that
> patch, `CabolBlaster.Optimize` completes in 3.5s and reports
> `Undetermined` instead of timing out, but warmed
> `CabolBlaster.Theorems` still times out after 300s. A branch-local
> generated-theorem output split under the same reducer also timed out
> after 300s; adding an explicit signatory-list split from the
> `cabolTxSignedByBounded 1` source hypothesis before that output split
> also timed out after 300s. A scratch bounded CEK continuation reducer
> for concrete `cabolContinueValue` / `State.Return` / lazy
> `IfThenElse` frames compiled and kept the Bank-00 non-theorem targets
> green; it reduced `CabolBlaster.Optimize` to 1.9s, but warmed
> `CabolBlaster.Theorems` still timed out after 300s. A later
> `BLASTER_LAKE_PREP_CEK_TRACE=1` runner patch confirmed the current
> specialized CEK path itself terminates for Bank-00: after applying the
> trace patch in `/tmp/cabol-bank00-inspect`, warmed
> `CabolBlaster.Prepared` completed in 79.954s, ending at a compact
> `cabolDataCaseState` residual, `Diagnostics` completed in 12.212s,
> `Optimize` completed in 7.391s with `Undetermined`, and warmed
> `CabolBlaster.Theorems` still timed out after 300.232s. The next
> Bank-00 work should target solver-side branch proof or a materially
> deeper CEK continuation bridge, not another source theorem,
> residual-list reducer, signatory emptiness split, shallow
> `IfThenElse` continuation reducer, generated structural split pass, or
> prep-CEK termination RCA. A fresh
> `/tmp/cabol-bank00-current-head` current-HEAD run replayed warmed
> non-theorem targets (`Prepared` 11s, `Obligations` 12s, `Optimize`
> 9.7s / `Undetermined`) and timed out in baseline `Theorems` under
> 180s. A scratch-only continuation bridge that consumed shallow concrete
> `cabolContinueValue` return frames compiled and kept `Optimize` green
> (`Undetermined`, 5.7s warm), but `Theorems` still timed out under
> 240s. Do not promote that shallow continuation bridge alone; Bank-00
> still needs a deeper CEK/Data residual proof-shape bridge. A later
> Bank-00 signatory-mapper fastpath
> probe in `/tmp/cabol-bank00-signatory-map` taught the local Blaster
> patch to recognize the V1 signatory list-data mapper and ByteString
> `toData`; fresh non-theorem targets stayed green, warm `Optimize`
> completed in 6.3s with `Undetermined`, and warmed `Theorems` still
> timed out after 300.171s. A deeper symbolic signatory case-split probe
> in `/tmp/cabol-bank00-symbolic-signatory` also kept fresh
> `Prepared`/`Obligations`/`Optimize` green (`Optimize` 4.0s), but
> `OptimizeTrace` still contained both the source
> `cabolDataListContainsBounded 1 ... txInfoSignatoriesToListData.go✝`
> predicate and the prepared `cabolDataListCaseState ... 2
> txInfoSignatoriesToListData.go✝` residual. The experimental runner
> patch was reverted; do not retry signatory-mapper recognition or a
> symbolic signatory list-case split without first changing the residual
> shape those traces expose.
> A fresh 2026-07-03 `/tmp/cabol-bank00-theorem-scratch` workspace
> rebuilt current-HEAD non-theorem targets; warmed `Optimize` completed
> in 1.9s with `Undetermined`, while baseline `Theorems` timed out under
> a 180s shell cap. Raising the final `blaster` timeout to 30s in
> `TheoremsSolver30.lean` and adding `try simp_all; try omega` before
> final `blaster` in `TheoremsSimpOmega.lean` both timed out under 240s.
> Keep Bank-00 classified as theorem-side proof-shape/search, not
> final-SMT underbudgeting or simple arithmetic cleanup.
> A later typed-signatory residual probe in the same workspace changed
> bounded `cabolTxSignedByBounded` to walk typed
> `ctx.scriptContextTxInfo.txInfoSignatories` instead of serialized
> `txInfoSignatoriesToListData` in the source predicate. `Spec`,
> `Prepared`, and `Obligations` rebuilt cleanly, warmed `Prepared`
> replayed in 880ms, and warmed `Optimize` completed in 2.3s with
> `Undetermined`; warmed `Theorems` still timed out under 180s. Do not
> promote the typed bounded-signatory helper as a standalone Bank-00 fix.
> A later fresh current-HEAD `/tmp/cabol-bank00-next` run rebuilt
> `Spec`, `Obligations`, `Diagnostics`, and `Optimize` under
> `BLASTER_LAKE_PREP_CEK=1`; `Optimize` completed in 1.5s with
> `Undetermined`, while unchanged `CabolBlaster.Theorems` timed out under
> a 240s shell cap. Scratch theorem variants that split only
> `ctx.scriptContextScriptInfo` before final `blaster`, or only cleared
> the irrelevant negative-balance output-datum source hypothesis
> (`hSource5`), also timed out under 240s. Do not promote script-purpose
> splitting or single unused-source-hypothesis clearing as standalone
> Bank-00 fixes.
> A later output script-hash contradiction scratch in
> `/tmp/cabol-bank00-theorem-scratch` added concrete bank/account
> script-hash disjointness lemmas and closed branches where the same
> output is forced to match both `BANK-SCRIPT` and `ACCOUNT-SCRIPT`.
> A trace-only checkpoint after the new branch split printed
> `after output contradiction split` and exited with `exit=0`, so the
> contradiction matrix is cheap. The full scratch theorem still timed
> out under a 300s wall cap (`exit=124`), leaving the downstream
> output/address/datum/final proof tail as the blocker. Do not promote
> output script-hash contradiction alone as Bank-00 closure.
> A later branch-role split scratch kept the contradiction lemmas, split
> the bounded output tail to exact two/three-output cases, and
> destructured the bank/account output-count witnesses so same-slot
> bank/account collisions close for the third output too. It replayed
> `Prepared` and entered `CabolBlaster.TheoremsBranchCanonical`, but
> still timed out under a 300s wall cap (`exit=124`). Do not promote
> exact tail/role splitting alone; Bank-00 needs a smaller branch-local
> theorem or deeper CEK/Data residual bridge.
> A fresh `/tmp/cabol-bank00-redeemer-split` current-HEAD run rebuilt
> `Spec`, `Obligations`, `Diagnostics`, and `Optimize` under
> `BLASTER_LAKE_PREP_CEK=1`; warmed `Optimize` completed in 2.2s with
> `Undetermined`, while unchanged `CabolBlaster.Theorems` timed out under
> a 180s shell cap after replaying `Prepared`. A scratch
> `TheoremsRedeemerSplit.lean` variant destructured the current redeemer
> constructor and fields 0 through 4 before final `blaster`; an admitted
> copy of the same split elaborated and built in 12s after `Prepared`,
> but the real theorem still timed out under a 240s shell cap. Do not
> promote Bank-00 redeemer constructor/field-spine splitting alone.
> A 2026-07-19 hSource1 rewrite scratch in
> `/private/tmp/cabol-bank00-state-valuemap-20260719/bank-00-core-invariant.blaster`
> split redeemer fields and the signatory list enough to expose a lower
> signatory-head equality frontier. The trace copy reduced Bank-00 to
> four `runSteps default` states, three `State.Return` states, twelve
> `UnMapData`, 31 `EqualsData`, three `EqualsInteger`, three
> `LessThanEqualsInteger`, and four each of `HeadList`/`TailList`/
> `NullList`; the first stuck condition is
> `EqualsData (HeadList dbi_13) (HeadList dbi_14)` over lists sharing the
> same `Data.B head`. The real
> `CabolBlaster.TheoremsBank00HSource1RewriteBlaster20260719` proof still
> timed out after 600s after `Prepared`
> (`/tmp/cabol-bank00-hsource1-rw-blaster-600-20260719.log`, `exit=124`).
> Do not productize hSource1 theorem-prelude splitting, previous
> state-valuemap/head-equality runner hooks, or equality-map-only
> normalization as Bank-00 closure; the remaining bridge is below the
> selected value-map/list continuation or needs a cheaper reducer with
> observed pre-SMT movement.
> A deeper same-workspace continuation probe rebuilt
> `CabolBlaster.TheoremsBank00HSource1RewriteTrace20260719` and captured
> `/tmp/cabol-bank00-hsource1-rw-trace-restshape-20260719.log`
> (`lake_status=0`). The selected equality branch is already only
> `Delay (Const Bool true)` versus `Delay (Const Bool false)`; the selected
> term has zero `UnMapData` / `LessThanEqualsInteger`, while the continuation
> `rest` has twelve `UnMapData`, three `LessThanEqualsInteger`, and a fresh
> `IfThenElse` frame before the value-of-asset fold. The first continuation
> anchors are `UnMapData (SndPair (Var dbi_18))` and
> `LessThanEqualsInteger (Var dbi_16)` against a forced
> `NullList`/`HeadList (Var dbi_18)` fold. `dbi_16` and `dbi_18` are local
> continuation binders, not false-branch environment bindings, so the next
> useful Bank-00 fix is binder-aware continuation/list-fold reduction or an
> earlier split that exposes that fold, not another hSource1 or source-level
> `SndPair (UnConstrData source)` materializer.
> A scratch-only direct Bool-continuation reducer in the same generated
> workspace compiled patched `OptimizeApp`
> (`/tmp/cabol-bank00-bool-ite-cont-optapp-20260719.log`, exit 0), but
> `CabolBlaster.Optimize` stayed `Undetermined` and the reduced
> `CabolBlaster.TheoremsBank00HSource1RewriteBlaster20260719` proof copy
> still timed out under 420s with no `.olean`
> (`/tmp/cabol-bank00-bool-ite-cont-hsource1-blaster-420-20260719.log`,
> `blaster_status=124`). The scratch edit was backed out. Do not promote or
> retry direct Bool-`IfThenElse` continuation compression alone; Bank-00
> needs the inner list/value-map fold consumed or exposed earlier.
> A current-scratch false-branch-only retry in
> `/private/tmp/cabol-bank00-next-proof/bank-00-core-invariant.blaster`
> compiled patched `OptimizeApp`
> (`/tmp/cabol-bank00-nextproof-false-ite-cont-optapp-20260719.log`, exit 0),
> but the exercising `CabolBlaster.TheoremsBank00NonBoolIteTrace20260719`
> `only-optimize` target timed out under 360s before trace emission
> (`/tmp/cabol-bank00-nextproof-false-ite-cont-onlyopt-trace-20260719.log`,
> exit 124). The scratch edit was backed out; do not spend another Bank-00
> pass on `cabolContinueValueSuccess?` branch selection.
> A lower state-level retry moved the same false-branch shortcut into
> `cabolKnownCekStep?` for `State.Return`. It compiled
> (`/tmp/cabol-bank00-nextproof-state-false-ite-optapp-20260719.log`, exit 0)
> and kept `CabolBlaster.Optimize` fast but `Undetermined`
> (`/tmp/cabol-bank00-nextproof-state-false-ite-optimize-20260719.log`,
> exit 0), but the same `only-optimize` trace target still timed out under
> 420s before trace emission
> (`/tmp/cabol-bank00-nextproof-state-false-ite-onlyopt-trace-20260719.log`,
> exit 124). The scratch edit was backed out; target the value-map fold.
> A scratch hSource1-only `only-optimize` trace copy,
> `TheoremsBank00HSource1RewriteOnlyOptTrace20260719`, inserted
> `blaster (only-optimize: 1)` before the existing `cabol_bank00_probe_target`;
> the unmodified current optimizer still timed out under 420s before trace
> emission
> (`/tmp/cabol-bank00-nextproof-hsource1-onlyopt-baseline-20260719.log`,
> exit 124). Use raw shape traces plus narrow generated-helper builds for the
> next Bank-00 reducer classification.
> A fresh Bank-02 lower-bound run now builds `Prepared`, `Obligations`,
> and `Diagnostics` for a nonrecursive 83,895-byte / 1,030-line /
> 159-builtin profile. A later input-field pass kept exact account
> input/output counts but lowered the remaining input-owner datum-field
> witness to `COUNT AT LEAST 1`; warmed `Theorems` still times out after
> 300s.
> A scratch generated Bank-02 theorem probe that cleared non-runtime
> branch/input/bank/payout facts before `blaster` also timed out after
> 300s.
> A later Bank-02 exact-output probe keeps the account-script output
> count exact because `read-output-datum-field-*` reads the first
> matching script output; the fresh `/tmp/cabol-bank02-exact-output`
> run still builds `Prepared`, `Obligations`, and `Diagnostics` with the
> same nonrecursive profile, but warmed `Theorems` still times out after
> 300s.
> A later Bank-02 source-pruning pass removed the redundant whole-datum
> continuation witness; fresh `/tmp/cabol-bank02-pruned-whole-datum`
> non-theorem targets still build for the same nonrecursive profile, the
> generated theorem shrinks to 8 source hypotheses / 240 lines, and
> warmed `Theorems` still times out after 300s.
> A later current-HEAD Bank-02 recheck in
> `/tmp/cabol-bank02-next-proof` rebuilds the same nonrecursive profile;
> warmed `CabolBlaster.Optimize` now completes in 1.3s with
> `Undetermined`, while warmed `CabolBlaster.Theorems` still times out
> under 180s. Scratch helper-unfold and output-datum split edits prune
> obvious impossible residual branches but the patched theorem still
> times out, and a naive deeper output-tail split hits Lean tactic naming
> errors. A fresh `/tmp/cabol-bank02-datum-split-proof` regeneration
> after datum-field splitting landed confirms the generated theorem now
> includes `cases outputDatum`, `cases ownDatum`, and `cases inputDatum`;
> warmed `CabolBlaster.Theorems` still times out under 180s. A scratch
> helper-unfold variant prunes the first `PubKeyCredential` residuals and
> speeds the no-Blaster residual print, but final theorem search still
> times out. Clearing non-runtime branch/input/bank/payout source facts
> before final `blaster` also still times out under 180s. Keep Bank-02 as
> theorem/proof-shape work, not optimizer-build scale, missing datum
> splitting, or missing source Blasterization.
> A later fresh `/tmp/cabol-bank02-clean-head` HEAD regeneration rebuilt
> `Spec`, `Prepared`, `Obligations`, and `Optimize`; `Optimize` completed
> in 3.9s with `Undetermined`. A scratch theorem edit that only split the
> current redeemer still timed out under 240s. Moving the split after the
> existing input/output/datum splits and exposing the redeemer
> `Data.Constr` field spine for fields 0 through 3 hit Lean's
> 200k-heartbeat `whnf` limit, and a `set_option maxHeartbeats 0` scratch
> rerun still timed out under 240s. Do not promote broad redeemer
> field-spine splitting as a standalone Bank-02 fix. A later
> selected-output bridge copied the exact account-output selector into the
> lower-bound datum-field witnesses after the existing splits; it first
> failed on an unsupported multi-hypothesis `split at`, then with the
> split narrowed and local address/datum helper unfolding it left large
> residual selector branches and hit Lean max recursion depth in branch
> simplification. Do not promote the selected-output bridge as a
> standalone generator fix. A clean regenerated long-baseline rerun of
> `/tmp/cabol-bank02-clean-head` replayed the warm non-theorem targets in
> 6.6s (`Optimize`: `Undetermined`), then timed out in clean
> `CabolBlaster.Theorems` under a 900s shell cap after replaying
> `Prepared` and without Lean tactic errors. Keep Bank-02 classified as
> proof-shape/search, not a short-timeout artifact.
> A later opaque-constructor SMT compatibility probe in
> `/tmp/cabol-bank02-theorem-trace/bank-02-mutual-exclusion.blaster`
> declared scratch tester/selector symbols for V3
> governance/certificate constructors. That removes the previous SMT
> `unknown constant` failures around `Voter.CommitteeVoter`,
> `TxCertRegStaking`, and related delegatee/DRep constructors, but the
> direct theorem and bundled valid-context/source theorem still finish
> optimization around 111k steps and fail with Lean `unsolved goals`;
> the lighter source-hypotheses-only theorem finishes around 59k steps
> and also fails with `unsolved goals`. Do not promote the SMT
> compatibility patch or bundled-valid-context theorem shape alone.
> A follow-up `TheoremsScriptInfoSplit.lean` variant in that workspace
> destructured `ctx` and cased on `scriptInfo`; with the same opaque SMT
> patch it proved the five non-spending script-purpose branches, but left
> the `SpendingScript` branch as a large Lean `unsolved goals` failure.
> The optimizer finished at `total=640251` with no SMT `unknown constant`
> errors. Do not promote script-info splitting alone; Bank-02 needs a
> spending-path residual/proof-shape bridge.
> A follow-up output-0 bridge in the same workspace added theorem-side
> witnesses that output 0 is the account-script continuation and carries
> the expected balance and owner datum fields. The direct bridge again
> proved the five non-spending branches but left `SpendingScript` as Lean
> `unsolved goals` after optimizer `total=12062801`; a generated-prelude
> variant that threaded those witnesses through the main simplification
> path timed out under a 600s shell cap before any Blaster proof marker.
> Do not promote indexed output-0 assumptions alone; they increase proof
> scale without closing the spending-path bridge.
> A fresh current-HEAD `/tmp/cabol-bank02-current-probe` regeneration
> with `BLASTER_LAKE_PREP_CEK=1` rebuilds `Spec`, `Obligations`,
> `Diagnostics`, and `Optimize`; `Optimize` remains fast
> (`Undetermined` in 1.5s). Guarded bounded-output tail splitting still
> fails at the tactic layer with `too many variable names provided` plus
> a deterministic `whnf` heartbeat. An explicit length-alternative split
> avoids the naming error but leaves branch-local `unsolved goals`
> before the shared proof tail. A `case cons` variant reaches the shared
> proof tail but times out under a 600s shell cap before any Blaster
> proof marker. Do not retry bounded output-tail splitting alone.
> A later fresh `/tmp/cabol-bank02-next-strict` focused strict run with
> `BLASTER_LAKE_REUSE=0`, `BLASTER_LAKE_PREP_CEK=1`, and a 1200s Lake
> timeout rebuilt `Spec`, `Prepared`, and `Obligations`, then timed out
> in `CabolBlaster.Theorems`; the manifest remained nonrecursive at
> 83,895 bytes / 1,030 lines / 159 builtins. A scratch finite
> selected-output lemma compiled and derived a combined same-account-
> output field witness from the exact account-output selector plus the
> two lower-bound field witnesses, but importing it into the theorem and
> carrying the combined witness still timed out under a 600s theorem cap.
> Do not promote the finite selected-output lemma alone.
> A follow-up `/tmp/cabol-bank02-selected-clear` scratch copy then tested
> the generator-level shape explicitly: derive the compact witness, clear
> the three broad output source hypotheses, and run later structural
> simplification with only the compact witness plus bank/payment facts.
> The helper module compiled and direct Lake replayed `Prepared`, but
> `CabolBlaster.Theorems` still timed out under a 600s cap while
> compiling the theorem module. Do not promote selected-output clearing
> alone; Bank-02 still needs a materially different spending-path theorem
> layout or proof bridge.
> A later `/tmp/cabol-bank02-codex-next` scratch reducer taught the local
> Blaster `OptimizeApp` success-state path to consume direct
> `cabolContinueValue` frames for final-argument CEK builtins
> `HeadList`, `TailList`, `SndPair`, and `UnConstrData` over known
> `VCon` list/pair/data values. The reducer compiled, kept warmed
> `CabolBlaster.Optimize` fast at 3.5s with `Undetermined`, but warmed
> `CabolBlaster.Theorems` still timed out under 240s. Do not promote the
> direct builtin-return frame reducer alone; Bank-02 needs a deeper
> proof-shape bridge than this local CEK-frame simplification.
> A later `/tmp/cabol-bank02-cont-stack` scratch reducer extended that
> path through concrete CEK continuation frames: `ForceFrame`,
> `RightApplicationOfValue`, `LeftApplicationToValue`, partial
> ArgQ/ArgV builtins, and the same projection builtins
> `HeadList`/`TailList`/`SndPair`/`UnConstrData`. The reducer compiled
> in `OptimizeApp`, kept warmed `CabolBlaster.Optimize` green
> (`Undetermined` in 21s), but `CabolBlaster.Theorems` still timed out
> under a 1200s shell cap after `Spec`, `Prepared`, and `Obligations`
> built and before any Blaster proof marker. Do not promote the
> continuation-stack reducer alone; Bank-02 still needs a different
> spending-path proof-shape bridge.
> A later fresh current-HEAD `/tmp/cabol-bank02-next2` run rebuilt
> `Spec`, `Obligations`, `Diagnostics`, and `Optimize` under
> `BLASTER_LAKE_PREP_CEK=1`; `Optimize` completed in 1.6s with
> `Undetermined`, while unchanged `CabolBlaster.Theorems` timed out under
> a 240s shell cap. A scratch theorem variant that preserved the
> generated structural simplification but cleared the non-runtime
> current-redeemer/input/bank-lovelace/payout source facts immediately
> before final `blaster` also timed out under 240s. Do not promote
> runtime-only source-fact pruning as a standalone Bank-02 fix.
> A 2026-07-04 Bank-02 source-alignment pass replaced the broad
> account-input owner datum witness with a runtime-aligned
> `CURRENT-DATUM DATA-FIELD 1` witness and taught the theorem generator
> to carry `cabolCurrentDatum...` source facts through the existing
> spending datum structural split. The regenerated proof scaffold
> includes the compact current-datum source fact in the `ownDatum` and
> `inputDatum` simplification paths; `Prepared` and `Obligations` build,
> and `CabolBlaster.Optimize` remains fast (`Undetermined` in 3.8s),
> but `CabolBlaster.Theorems` still timed out under a 600s cap. Keep
> Bank-02 open as spending-path proof-shape work.
> A later fresh Bank-02 fact-scoped split probe in
> `/tmp/cabol-bank02-next-layout/bank-02-mutual-exclusion.blaster`
> rebuilt `Spec`, `Prepared`, `Obligations`, and fast `Optimize`
> (`Undetermined` in 2.0s). The generated theorem was patched to clear
> the unused bank-output lovelace equality and attacker-payout output
> witness (`hSource7Eq`, `hSource8`) before the structural script/input/
> output/datum splits and to omit them from all split-time `simp` fact
> sets. Warmed `CabolBlaster.Theorems` still timed out under a 900s shell
> cap. Replacing the final `blaster` tail with `admit` built the same
> split shape in 72s, proving the narrowed structural split elaborates;
> adding `try simp_all; try omega` before the final `blaster` still timed
> out under a 600s cap. Do not promote fact-scoped output-source clearing
> as a standalone Bank-02 fix; the remaining blocker is final
> spending-path proof search over the post-split goals.
> A follow-up helper-unfold bridge now makes generated credential and
> inline-datum structural splits unfold the local CABOL helper predicates
> they just exposed. A fresh
> `/tmp/cabol-bank02-helper-unfold/bank-02-mutual-exclusion.blaster`
> regeneration rebuilt `Spec`, `Prepared`, `Obligations`, and `Optimize`
> (`Undetermined` in 4.9s). Replacing only the final `blaster` tail with
> `trace_state; admit` built in 47s and reduced the residual trace to 11
> post-split branches. In the earlier fact-scoped scratch shape, the same
> helper unfolding reduced the trace from 95 residual branches to 2, but
> the real final `blaster` tail still timed out under a 600s cap. Keep
> Bank-02 classified as proof-shape work over feasible multi-output
> spending branches, not missing source Blasterization.
> A follow-up selected-output witness probe in the same
> `/tmp/cabol-bank02-helper-unfold/bank-02-mutual-exclusion.blaster`
> workspace proved the finite helper that derives a compact selected
> account-output witness from the exact account-output selector plus the
> two lower-bound datum-field witnesses, then cleared the broad output
> source hypotheses before structural simplification. With only the final
> proof tail replaced by `trace_state; admit`, the helper-elaborated
> theorem built but broadened the residual trace to 27 post-split
> branches versus the 11-branch helper-unfold baseline. Do not promote
> the selected-output witness/clearing bridge as a standalone Bank-02
> fix; it increases residual branch surface without proving progress.
> A later current-HEAD Bank-02 contradiction-pruning probe in
> `/tmp/cabol-bank02-current-codex/bank-02-mutual-exclusion.blaster`
> added `try contradiction` immediately after generated output/own/input
> datum structural splits. The trace-only theorem tail now reduces the
> helper-unfold residual from 11 branches to 2 branches. Re-enabling the
> real final `blaster` tail still times out under a 600s shell cap after
> replaying `Prepared`, so this is proof-shape progress but not Bank-02
> closure. A branch-local split of the exact account-output count fact
> widened the trace to 4 branches, and late clearing of the unused
> bank-output/payment facts timed out before trace output; do not promote
> either standalone. Raising the final solver budget to
> `blaster (timeout: 30)` on the same two-branch scaffold still timed out
> under a 900s shell cap after replaying `Prepared`, so the remaining
> blocker is not simple SMT underbudgeting. Rechecking exact
> datum-field `COUNT 1` source witnesses with the contradiction-pruned
> generator kept non-theorem targets green and fast (`Optimize`:
> `Undetermined` in 4.5s), but the trace stayed at the same 2 branches
> and the real final theorem still timed out under 600s. Keep the
> datum-field witnesses lower-bound and target a direct increase-branch
> acceptance bridge for the two residual multi-output spending cases.
> A later ABI-preserving literal exploit-witness probe kept the redeemer
> fields declared but changed only the theorem-side bank-output and
> attacker-payout witnesses to `TOTAL-QUANTITY 0` and
> `WITH LOVELACE AT LEAST 1000000`. The generated nonrecursive profile
> stayed at 83,895 bytes / 1,030 lines / 159 builtins and non-theorem
> targets built in a warmed patched workspace (`Spec` 22s, `Prepared`
> 8.0s, `Obligations` 9.1s, `Optimize` 14s / `Undetermined`), but the
> direct theorem run still timed out under a 900s shell cap after
> replaying `Prepared`. Do not promote literal exploit witnesses alone;
> Bank-02 still needs a stronger final theorem bridge.
> A fresh 2026-07-04 strict recheck in
> `/tmp/cabol-bank02-current-proof/bank-02-mutual-exclusion.blaster`
> rebuilt `Spec`, `Prepared`, and `Obligations` for the same nonrecursive
> 83,895-byte / 1,030-line / 159-builtin profile; direct warmed
> `CabolBlaster.Optimize` completed in 6.1s with `Undetermined`, while
> strict `CabolBlaster.Theorems` timed out after the full 1200s Lake cap.
> At that checkpoint, Bank-02 was still theorem/SMT proof-search work
> after optimization, not generated source, CEK preparation, or optimizer
> scale. A later
> `/tmp/cabol-bank02-natmatch` rerun with the productized Nat-literal
> direct matcher kept `Spec`/`Obligations` green and warmed
> `CabolBlaster.Optimize` fast (`Undetermined` in 3.9s), but warmed
> `CabolBlaster.Theorems` still timed out under a 300s shell cap.
> A later `/private/tmp/cabol-bank02-bridge-codex` scratch pass extracted
> the two account-output datum-field source facts into local conjuncts
> before the final proof, but the real theorem still timed out under a
> 300s shell cap. A follow-up
> `/private/tmp/cabol-bank02-helper-test/bank-02-mutual-exclusion.blaster`
> runtime-facts helper proved a finite bridge from
> `hSource4`/`hSource5`/`hSource6` to bounded account-output count plus
> first-account-output field facts, but wiring the facts into the theorem
> still timed out under a 600s shell cap after replaying `Prepared`.
> Trace-only helper output remained at 3 residual branches, and splitting
> the helper `if` facts with `omega` widened the trace to 11 branches.
> Do not promote simple source-field extraction, the Bank-02-specific
> runtime-facts helper, or helper-fact splitting as standalone closure.
> A later indexed-output predicate pass added singular output witnesses
> and generated inline-datum field splitting; Bank-02 now pins output 0
> account continuation, output 1 bank script output, and output 2 attacker
> payout with indexed predicates. Fresh
> `/tmp/cabol-bank02-indexed-field-split/bank-02-mutual-exclusion.blaster`
> built `Spec`, `Prepared`, and `Obligations`, then strict
> `CabolBlaster.Theorems` timed out after the full 1200s cap. Treat this
> as proof-shape work, not missing indexed output Blasterization.
> Scratch follow-ups should not switch bounded `COUNT AT LEAST` lowering
> to positive-only disjunction globally: Bank-00 and Bank-02 still timed
> out in `Theorems`, and closed CTF-08 regressed to a 1200s theorem
> timeout. A Bank-02 exact datum-field/whole-datum `COUNT 1` source
> probe also still timed out after 300s; datum-field witnesses remain
> lower-bound, while the whole-datum witness is now removed as redundant.
> A 2026-07-06 follow-up closes Bank-02 with the opaque-output-tail
> theorem layout described above. Keep the older timeout probes as
> historical negative evidence, but no remaining Bank-02 item is
> classified as missing Blasterization or strict proof closure.
> A bank-01 guard-aligned source theorem probe now carries
> the validator's balance-transition witnesses. A later pass kept its
> exact account input/output counts but lowered the four account
> datum-field witnesses to `COUNT AT LEAST 1`; fresh `Prepared`,
> `Obligations`, and `Diagnostics` still build for the nonrecursive
> profile, while warmed `CabolBlaster.Theorems` still times out after
> 300s even after scratch generated-theorem simplification/owner-fact
> clearing probes. A later current-HEAD residual-list reducer rerun at
> `/tmp/cabol-bank01-current-residual-list` rebuilt `Prepared`,
> `Obligations`, and `Diagnostics` for the same nonrecursive
> 83,567-byte / 1,027-line / 151-builtin profile, but
> `CabolBlaster.Optimize` timed out after 1200s before theorem replay.
> A fresh `/tmp/cabol-bank01-opt-trace` run with
> `BLASTER_LAKE_OPT_TRACE=1` rebuilt the traced local Blaster checkout;
> the warmed pinned-Lake `CabolBlaster.Optimize` replay still timed out
> after 600s. The last complete optimizer profile snapshot reached
> `progress@32349000`, with about 9.65M implicit-argument app visits,
> 9.58M explicit-argument app visits, 5.96M function-propagation calls
> / 5.43M misses, and 2.97M opaque-recursive fallback visits. Treat the
> next Bank-01 pass as optimizer cache/opaque-fallback scale under the
> current reducer, not source Blasterization or another theorem replay.
> A scratch global Expr-key `funPropagation?` result cache in the
> generated Blaster checkout compiled, but it slowed the same Bank-01
> optimize path: after 128s of Lean time it had reached only
> `progress@1636000`, so the run was terminated and the cache should not
> be promoted. A follow-up head-sampler patch to `BLASTER_LAKE_OPT_TRACE`
> now writes `cabol-opaque-fallback.log`; a 240s Bank-01 scratch run
> reached `progress@14722000` with 1.35M opaque-fallback visits. The
> 335 sampled fallback events were mixed rather than dominated by one
> CABOL helper: top sampled heads were `List.cons` (53), `<fvar>` (41),
> `Data.Constr` (19), `Nat.add` / `Environment.NonEmptyEnvironment`
> / `Not` (16 each), `Data.List` (14), and `Eq` / `Nat.sub` (13 each).
> The next Bank-01 proof-speed pass should target structural CEK/data
> constructor traversal or memoization at that level, not a single custom
> CABOL theorem helper. A later scratch theorem module that inserted
> `try simp_all` before final `blaster` still timed out after 300s.
> A 2026-07-05 Bank-01 indexed-output witness pass changed the account
> continuation datum facts and bank continuation lovelace fact from
> aggregate output scans to concrete `OUTPUT 1` / `OUTPUT 0` witnesses.
> Fresh `/tmp/cabol-bank01-indexed-output-probe/bank-01-deposit.blaster`
> still builds `Prepared` and `Obligations` for the same 83,567-byte /
> 1,027-line / 151-builtin profile. Strict `CabolBlaster.Theorems` still
> timed out under a 300s shell cap after replaying `Prepared`, but a
> trace-only theorem copy reduced the residual pre-solver shape from
> 12 goals / 12,705 lines to 3 goals / 3,314 lines. Keep the source
> tightening, but treat Bank-01 as still open and likely input-side
> aggregate proof-search / structural CEK-data traversal work.
> Inspecting the prepared constant showed the proof starts as
> `cabolRunDataListOpResidual ... 2` over the V3
> `txInfoInputsToListData` worker, with full `ctx` / `txInfo` data
> captured in the CEK environment. A public mapper-list split scratch was
> not promotable: the internal worker name is not stable source syntax,
> and splitting the public mapper before the generated input/output
> destructors broke the later generated variable names. A scratch
> positive-result cache for CABOL `toData` reductions in the generated
> Blaster checkout compiled and improved optimizer throughput, but
> `CabolBlaster.Optimize` still timed out after 240s at about
> `progress@26715000`, and after a fresh 600s run at about
> `progress@49794000` with 4.56M opaque-fallback visits. The final
> samples still hit CEK environment frames, `Data.Constr` / `Data.List`,
> and full-`TxInfo` field mappers such as signatories, withdrawals,
> proposals, and input/output list mappers. Do not promote the `toData`
> cache alone; target structural CEK-environment/data-constructor
> compaction or a mapper residual bridge next.
> A later public TxInfo mapper bridge added local Blaster proof-fastpath
> recognition for V1/V2/V3 public mapper families covering inputs,
> outputs, certs, withdrawals, datum maps, signatories, and proposals. A
> fresh `/tmp/cabol-bank01-txinfo-mapper-bridge` run confirmed the
> expanded patch compiles in `OptimizeApp` and builds generated
> `Spec`, `Prepared`, and `Obligations`, but generated
> `CabolBlaster.Optimize` still timed out after 1200s. Do not spend the
> next Bank-01 pass on another public mapper-name expansion.
> A 2026-07-03 scratch continuation-reducer probe in
> `/tmp/cabol-bank01-continuation-scratch` recognized direct
> `cabolContinueValue` states with the concrete lazy `IfThenElse` stack
> and delayed-constant selected branches. It compiled, but
> `CabolBlaster.Optimize` still timed out: a 300s direct run reached
> `progress@29034000`, and a warmed 600s run also timed out after the
> profile log rolled across multiple optimizer phases, with the final
> saved phase ending near `progress@17841000`. The saved profile samples
> show `opaqueFallback=0`, leaving broad application traversal as the
> bottleneck. Do not promote that shallow continuation reducer alone.
> A later app-traversal trace patch extended `BLASTER_LAKE_OPT_TRACE=1`
> with `cabol-app-traversal.log` sampling for `InitOptimizeExpr`,
> implicit app, and explicit app traversal heads. A preserved
> `/tmp/cabol-bank01-app-trace` workspace reached generated
> `CabolBlaster.Optimize` and timed out after 600s at
> `progress@28825000`; final counters included 9.00M init visits, 8.60M
> implicit app visits, 8.53M explicit app visits, 5.32M
> function-propagation calls / 4.84M misses, and 2.65M opaque fallback
> visits. The 2,181 app samples were led by `List.cons` (905), CEK
> `Environment.NonEmptyEnvironment` (355), `Data.Constr` (213),
> `Data.List` (69), `Data.Map` (56), `VCon` (49), `Term.Const.Data`
> (48), `Data.I` (47), and `Data.B` (45), while TxInfo mapper workers
> were present but much lower. Keep the next Bank-01 pass on structural
> CEK-environment / concrete Data constructor compaction, not another
> public mapper-name bridge.
> A later compact-app probe kept exact `IsData.toData` applications over
> unused V3 `TxInfo` tail projections compact before explicit-argument
> traversal. It still timed out in `CabolBlaster.Optimize` after 2400s
> at `progress@73989000`, with final samples led by `List.cons`,
> CEK `Environment.NonEmptyEnvironment`, and `Data.Constr` rather than
> `toData`. A second CEK-frame/environment compact experiment was
> reverted because it pushed the optimizer into generic `runSteps` /
> `step.match_3` fuel reduction. Do not promote either scratch patch;
> target structural Data/list/CEK environment traversal without
> re-entering generic CEK execution.
> A follow-up constructor-only compaction probe in the same Bank-01
> generated workspace was also non-promotable: pre-argument compaction of
> closed `List`/`Data`/constant constructor apps compiled through the
> patched optimizer but made `CabolBlaster.Optimize` fail quickly with
> `mkCstLet: unexpected pattern expression` on an `OfNat.ofNat Int 2`
> scalar under a constructor. Restricting the compaction to
> already-normalized post-argument constructor apps avoided that
> well-formedness failure, but a warmed 600s `CabolBlaster.Optimize`
> run still timed out at `progress@22196000` with `opaqueFallback=0`.
> Do not promote constructor compaction that skips scalar normalization,
> and do not expect post-argument constructor compaction alone to close
> Bank-01.
> A later closed-constructor memoization probe in
> `/tmp/cabol-bank01-struct-memo/bank-01-deposit.blaster` reused
> Blaster's existing optimized-expression cache without rebuilding or
> normalizing constructor expressions. Fresh Bank-01 `Spec`, `Prepared`,
> and `Obligations` rebuilt cleanly under `BLASTER_LAKE_PREP_CEK=1`;
> the scratch `Basic.lean` patch compiled, but warmed
> `CabolBlaster.Optimize` still timed out under a 600s shell cap. The
> final complete profile line reached `progress@36979000` with
> `funProp.calls=0` and `opaqueFallback=0`; app traversal was still
> dominated by structural heads (`List.cons` 1,144 samples,
> CEK `Environment.NonEmptyEnvironment` 479, `Data.Constr` 285) plus
> residual TxInfo mapper workers. Do not promote closed-constructor
> memoization alone; it removes the fallback/fun-propagation symptom but
> leaves raw structural app traversal as the Bank-01 bottleneck.
> A follow-up in the same workspace relaxed that scratch guard to allow
> constructor shells containing free variables while still rejecting loose
> bound variables and metavariables. The patch compiled, but warmed
> `CabolBlaster.Optimize` again timed out under 600s; the final complete
> profile reached only `progress@14415000`, with `beta=3522`,
> `whnfCache=207149`, `funProp.calls=0`, and `opaqueFallback=0`. App
> traversal shifted to generic CEK execution heads
> (`CekMachine.step.match_3`, `runSteps`, builtin evaluation, and
> `ifBoundOtherwiseError`) instead of the previous constructor/data
> heads. Do not promote fvar-containing constructor-shell memoization
> either; it re-enters generic CEK execution rather than closing Bank-01.
> A 2026-07-04 mapper-residual bridge probe in
> `/tmp/cabol-bank01-mapper-residual` extended the local Blaster monadic
> residual hook for `cabolRunDataListOpResidual` op 0/1 over known TxInfo
> data-list mapper applications. It preserved the original mapper
> expression for tail reconstruction, built `IsData.toData` from the
> explicit source element type, and compiled
> `Blaster.Optimize.Rewriting.OptimizeApp`, but a warmed
> `CabolBlaster.Optimize` replay still timed out after 600s after
> rebuilding `Spec` and `Obligations`. The replay was not opt-traced, and
> copied `cabol-*.log` files in the workspace are stale. Do not promote
> the op 0/1 mapper residual bridge alone; Bank-01 remains structural
> CEK/data-constructor/app-traversal scale work.
> A later runner-level proof-fastpath pass productized the safe init-app
> known-case hook: `Basic.lean` now tries the existing
> `cabolReduceKnownCaseApp?` before lambda/argument traversal when the
> local proof-fastpath patch is enabled. `make test-blaster-manifest-runner`,
> `make test-blaster-ctf-driver`, and
> `make test-blaster-manifest-validator` pass; a fresh Bank-01
> `BLASTER_LAKE_PREP_CEK=1` optimize smoke preserved
> `/tmp/cabol-bank01-knowncase-early/bank-01-deposit.blaster`, confirmed
> the hook was injected, compiled generated `OptimizeApp` and
> `Blaster.Optimize.Basic`, and then timed out at the selected
> `CabolBlaster.Optimize` target after 300s without reaching a proof
> result. Keep Bank-01 open as structural optimizer/proof-shape work; the
> hook is a reusable fast path, not closure.
> A fresh 2026-07-04 strict/prep-CEK Bank-01 recheck in
> `/tmp/cabol-bank01-current-proof/bank-01-deposit.blaster` rebuilt the
> current nonrecursive 83,567-byte / 1,027-line / 151-builtin profile
> through `Spec`, `Prepared`, and `Obligations`; strict
> `CabolBlaster.Theorems` timed out after the full 1200s Lake cap, and
> direct warmed `CabolBlaster.Optimize` timed out under a 900s shell cap
> with no `Optimize.olean`. Bank-01 remains structural optimizer /
> proof-shape scale after preparation, not generated source,
> CEK-preparation, or final-SMT-only work.
> A later Bank-01 indexed spent-input witness pass added theorem syntax
> for `INPUT N AT SCRIPT-HASH ...`, including datum-field equality and
> lovelace total-quantity slot facts, then changed the Bank-01 account
> input datum witnesses and bank input lovelace witness from aggregate
> scans to concrete input slots. The generated theorem now projects
> `hSource5`/`hSource6` account input datum facts and `hSource10` bank
> input lovelace facts, destructures `inputData2`, and splits
> `inputDatum2` field lists. Fresh
> `/tmp/cabol-bank01-indexed-input-proof/bank-01-deposit.blaster` builds
> `Spec`, prep-CEK `Prepared`, `Obligations`, and `Diagnostics` for the
> same 83,567-byte / 1,027-line / 151-builtin nonrecursive profile.
> Direct warmed `CabolBlaster.Optimize` in that preserved workspace still
> timed out after the full 1200s cap with no `Optimize.olean`, so Bank-01
> is not missing indexed spent-input Blasterization; the remaining
> blocker is still structural optimizer/proof-shape scale.
> A 2026-07-07 runner-side data-list residual normalizer probe rewrote
> the `xs` argument of top-level `cabolRunDataListOpResidual` states
> through known TxInfo data-list mapper reductions before
> `cabolOptimizeSuccessState?`. A fresh
> `/tmp/cabol-bank01-datalist-residual/bank-01-deposit.blaster`
> optimize run compiled the patched `Blaster.Optimize.Rewriting.OptimizeApp`
> and built `Spec`, prep-CEK `Prepared`, and `Obligations`, but
> `CabolBlaster.Optimize` still timed out after the full 1200s cap with
> no `Optimize.olean`. The patch was reverted as scratch-only evidence:
> Bank-01 is not missing another data-list mapper residual bridge; keep
> the next pass on the structural `List.cons` / CEK environment /
> `Data.Constr` optimizer traversal class.
> A fresh 2026-07-08 current-stack Bank-01 focused run in
> `/tmp/cabol-bank01-current-20260708/bank-01-deposit.blaster` rebuilt the
> nonrecursive 86,899-byte / 1,069-line / 157-builtin profile through
> `Spec`, prep-CEK `Prepared`, and `Obligations`; strict
> `CabolBlaster.Theorems` timed out after the full 1200s Lake cap with no
> `Theorems.olean`. A warmed direct `CabolBlaster.Optimize` split in the
> same workspace also timed out under 300s with no `Optimize.olean`. This
> keeps Bank-01 in the structural optimizer/proof-shape class under the
> current patch stack, not generated source, preparation, obligations,
> source Blasterization, or final-SMT-only work.
> A 2026-07-08 scratch broad structural compaction retry in the same
> workspace added `cabolKeepStructuralAppCompact?` for inert constructor
> heads and wired it before app-argument traversal. The patched
> `OptimizeApp`/`Basic` modules compiled, but direct
> `CabolBlaster.Optimize` still timed out under a 300s cap after rebuilding
> `Spec`, prep-CEK `Prepared`, and `Obligations`, with no `Optimize.olean`.
> The current `OfNat` literal handling avoids the older immediate
> `mkCstLet` rejection, but broad early structural compaction still is not a
> Bank-01 closure path; keep the next pass on narrower payload
> normalization or representation-level structural sharing.
> A fresh 2026-07-15 Bank-01 optimize trace in
> `/private/tmp/cabol-bank01-current-trace-20260715/bank-01-deposit.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations` for the current
> 86,899-byte / 1,069-line / 157-builtin profile, then timed out in
> generated `CabolBlaster.Optimize` after 300s with no `Optimize.olean`.
> The last complete profile reached `progress@29971000`, with 5.16M
> function-property checks, 2.58M opaque fallbacks, and 2.69M
> structural-cache stores. The trace is dominated by `List.cons`, Data
> constructor/list/map wrappers, CEK `VCon` environments/frames, and
> TxInfo projection payloads; no new narrow source theorem or residual
> bridge appears. Keep Bank-01 grouped with Bank-04/05/10 structural
> optimizer/proof-shape scale.
> A same-workspace 2026-07-15 scratch added a frame-list-only compact
> guard for `List.cons`/`List.nil` over `PlutusCore.UPLC.CekMachine.Frame`.
> `OptimizeApp` and `Basic` compiled, but direct `CabolBlaster.Optimize`
> still timed out under 300s with no `Optimize.olean`; the last complete
> profile reached `progress@45118000`, with 7.78M function-property
> calls, 3.88M opaque fallbacks, and 4.02M structural-cache stores. This
> frame-list guard is now productized in the manifest runner as reusable
> optimizer support, and a fresh generated Bank-01 replay compiled the
> patched `OptimizeApp`/`Basic` plus `Spec`, prep-CEK `Prepared`, and
> `Obligations`, but still timed out in `CabolBlaster.Optimize` under a
> 180s cap with no `.olean`
> (`/tmp/cabol-bank01-framelist-runner-optimize-20260715.log`). A
> follow-up symbolic TxInfo serializer pre-recursion guard for
> `cabolNormalizeProjectionSpine` / `cabolSimplifyKnownCases` also
> compiled, but the combined scratch timed out under 300s at
> `progress@41582000`. Do not promote either as Bank-01 closure; keep the
> next pass on broader structural sharing / representation strategy.
> A fresh non-reused current-run workspace
> `/private/tmp/cabol-bank01-next-20260715/bank-01-deposit.blaster` then
> compiled patched Blaster dependencies but timed out in
> `CabolBlaster.Prepared` under a 180s cap; replaying only
> `CabolBlaster.Prepared` under a 300s cap also timed out with no
> `Prepared.olean`. This keeps Bank-01 on prep/optimizer structural scale,
> not final theorem closure or missing source Blasterization.
> A fresh current-run Bank-01 optimize replay in
> `/private/tmp/cabol-bank01-current-run-20260715b/bank-01-deposit.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> in `CabolBlaster.Optimize` under 300s at `progress@35159000`. The hot
> app traversal is now CEK-centric (`step.match_3`,
> `evaluateBuiltinFunction.match_1`, `ifBoundOtherwiseError`, `runSteps`,
> and `runSteps.match_1`) rather than the older broad Data-list profile.
> A scratch exact `ifBoundOtherwiseError.match_1` / direct-app reducer
> compiled, including a lower-level `optimizeAppAux` hook, but a traced
> direct `Optimize` replay still timed out under 300s with no
> `Optimize.olean`; only the narrow matcher samples dropped. Do not
> productize that reducer alone or route the next pass to typed Data-list
> compaction; target a broader CEK `step`/builtin/`runSteps` residual
> strategy.
> A bank-07 guard-aligned
> theorem witness now carries the deposit-flow/account-balance runtime
> guards and also still times out in `CabolBlaster.Theorems` after 300s.
> A later bank-07 source-pruning pass removed proof-only config,
> owner-datum, and zero-mint assumptions plus matching unused metadata. A
> later source pass kept the exact account input/output counts but lowered
> both account datum-field witnesses to `COUNT AT LEAST 1`; fresh
> `Prepared`, `Obligations`, and `Diagnostics` still build for the
> nonrecursive profile, while warmed `Theorems` still times out after
> 300s. A fresh `/tmp/cabol-bank07-opt-current` current-HEAD run rebuilt
> `Spec`, `Prepared`, and `Obligations` for the nonrecursive
> 132,205-byte / 1,606-line / 235-builtin profile, but
> `CabolBlaster.Optimize` timed out after 600s before theorem replay.
> Bank-07 is therefore optimizer/proof-shape scale work under the current
> reducer, not source Blasterization.
> A later bounded split scratch probe in
> `/tmp/cabol-bank07-datum-current` confirmed the current theorem already
> emits input/output datum splits, then tried splitting the second input,
> second/third outputs, their addresses, and their inline datums before
> final proof search. The branch-wide `rename_i` variant failed with "too
> many variable names provided"; the `rcases` variant hit Lean's
> 200k-heartbeat `whnf` limit; and lifting heartbeats with
> `set_option maxHeartbeats 0` still timed out under 300s. Do not retry
> broad bounded-spine splitting for Bank-07 without a lighter branch-local
> lemma or a materially different residual shape.
> A later fresh Bank-07 optimizer trace under
> `/private/tmp/cabol-bank07-opt-trace-next` rebuilt non-theorem targets,
> then timed out in `CabolBlaster.Optimize` after 600s. The last complete
> profile reached `progress@15004000` with 4.70M init visits, 4.47M
> implicit app visits, 4.43M explicit app visits, 2.78M
> function-propagation calls / 2.50M misses, and 1.38M opaque fallbacks.
> App samples are led by `List.cons`, CEK `NonEmptyEnvironment`, and
> `Data.Constr`, so keep Bank-07 on structural CEK/data-constructor
> optimizer scale.
> A fresh 2026-07-06 fully indexed Bank-07 run in
> `/tmp/cabol-bank07-fully-indexed-20260706` removed the remaining
> aggregate script-count, asset-total, and datum-count source witnesses
> from the exploit theorem. `Spec`, prep-CEK `Prepared`, and
> `Obligations` built for the nonrecursive 132,205-byte / 1,606-line /
> 235-builtin profile, but `CabolBlaster.Theorems` still timed out after
> the full 1200s Lake cap. Bank-07 is now classified as final
> theorem/proof-search work after indexed source Blasterization.
> A later 2026-07-06 source repair restored exact Bank-07 bank/account
> output-count witnesses while keeping the indexed asset/datum/lovelace
> witnesses. This is semantically required because the validator enforces
> exactly one bank continuation and one account continuation. The fresh
> `/tmp/cabol-bank07-indexed-counts-20260706` run still built `Spec`,
> prep-CEK `Prepared`, and `Obligations`, then timed out only in
> `CabolBlaster.Theorems` after the full 1200s Lake cap. A residual
> trace leaves six final branches; a manual redeemer-field split scratch
> also timed out under 240s, so do not promote broad redeemer splitting
> as a standalone Bank-07 fix.
> A follow-up scratch pass in the same preserved Bank-07 workspace tested
> count-disjunction projection around the indexed output facts, targeted
> redeemer accessor simplification, and indexed-script rewrites through
> the final goal. Each variant compiled or reached final proof search but
> still timed out under a 300s shell cap. Do not spend the next Bank-07
> pass on theorem-prelude count projection, generic accessor unfolding, or
> indexed-script `rw at *`; the remaining work is a smaller
> prepared-residual/acceptance bridge for the `isSuccessful` tail.
> A fresh current-HEAD 2026-07-07 strict Bank-07 run in
> `/tmp/cabol-bank07-codex-20260707` rebuilt the generated project from
> scratch with `BLASTER_LAKE_REUSE=0`, prep-CEK enabled, and a 1200s Lake
> cap. `Spec`, prep-CEK `Prepared`, and `Obligations` built for the
> nonrecursive 142,939-byte / 1,736-line / 247-builtin profile, but
> `CabolBlaster.Theorems` timed out after the full 1200s cap. This
> confirms Bank-07 is not missing source Blasterization or generated
> project preparation; it remains final theorem/proof-search work over
> the indexed token-escape residual.
> A follow-up Bank-07 scratch in the same preserved workspace copied the
> theorem to `TheoremsBank07Trace` and
> `TheoremsBank07ListNormTrace`. The raw trace leaves six prepared
> `NullList`/data-list residual branches starting at
> `cabolRunDataListOpResidual 9789`; explicitly unfolding the V3 input
> and V2 output `txInfo*ToListData` mappers only moves those branches to
> `cabolContinueValue 9789 ... Bool false`
> (`/tmp/cabol-bank07-tail-trace.log`,
> `/tmp/cabol-bank07-listnorm-trace.log`). A scratch `OptimizeApp`
> variant that fed the `op = 2` nonempty branch through the existing
> `cabolContinueValueSuccess` helper compiled
> (`/tmp/cabol-bank07-null-op2-optapp.log`), but the matching
> `TheoremsBank07ListNormBlaster` proof still produced no `.olean`
> before a 300s cap
> (`/tmp/cabol-bank07-null-op2-listnorm-blaster-300.log`). Do not
> promote simple list-mapper unfolding or the narrow `NullList` nonempty
> continuation step as Bank-07 closure; the next useful work is deeper
> prepared CEK continuation stepping over the output-list/value checks.
> A 2026-07-08 follow-up in the same workspace rebuilt
> `CabolBlaster.TheoremsBank07ListNormTrace`; the normalized trace has
> six `isSuccessful` branches, zero direct `cabolRunDataListOpResidual`
> terms, twelve `cabolContinueValue 9789` anchors, and forty-two
> `UnMapData` occurrences. The short theorem copy still timed out under
> a 300s cap with no `.olean`; two scratch `OptimizeApp` variants, first
> for one `RightApplicationOfValue` / `ArgV` continuation step and then
> for delayed-`ifThenElse` branch selection over concrete `Bool`, both
> compiled and rebuilt through `Spec`, prep-CEK `Prepared`, and
> `Obligations`, but timed out in the theorem target with no artifact.
> Treat those continuation shortcuts as ruled out for closure; the
> remaining Bank-07 blocker is a broader prepared CEK/value-output tail
> proof strategy.
> A fresh 2026-07-08 focused replay in
> `/tmp/cabol-bank07-current-next/bank-07-no-mint-no-problem.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out
> only in `CabolBlaster.Theorems` after 1200s. The generated
> `Theorems.lean` is present, but no theorem `.olean` was produced; keep
> Bank-07 on theorem/proof-search rather than source Blasterization.
> A 2026-07-09 audit found a later apparent `Theorems.olean` in
> `/private/tmp/cabol-bank07-current-next/bank-07-no-mint-no-problem.blaster`,
> but the corresponding log was the temporary trace/admit build and
> contains `declaration uses 'sorry'`. After deleting only the generated
> theorem build artifacts and rebuilding the restored real theorem, Lake
> again timed out under a 300s cap after prep-CEK `Prepared`
> (`/private/tmp/cabol-bank07-real-theorems-300-20260709.log`). Do not
> count the stale trace artifact as Bank-07 closure.
> A fresh 2026-07-15 env-compaction replay in
> `/private/tmp/cabol-bank07-env-runner-20260715/bank-07-no-mint-no-problem.blaster`
> rebuilt patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`,
> and `Obligations`, then timed out only in `CabolBlaster.Theorems` after
> 300s with no theorem/optimize `.olean`. The last complete profile was
> `progress@38848000`; app traversal still sat under `step.match_3`,
> `List.cons`, CEK/builtin frames, `Data.Constr`, and
> `runSteps.match_1`, with 1254 `runSteps.match_1` reduce-match samples.
> Do not rerun plain env-compaction as the Bank-07 bridge.
> Bank-04 and bank-05 now carry their account-balance transition
> equation witnesses and also still time out in `CabolBlaster.Theorems`
> after 300s. A later bank-04 source-pruning pass removed proof-only
> config-reference, attacker-signature, and owner-datum assumptions plus
> matching unused metadata while keeping the forged-account exploit
> shape. A later source pass kept the exact account input/output counts;
> a 2026-07-05 indexed-slot pass then replaced the lower-bound datum and
> payout witnesses with concrete Bank-04 `INPUT 1`, `OUTPUT 0`,
> `INPUT 0`, `OUTPUT 1`, and `OUTPUT 2` predicates. Fresh
> `/tmp/cabol-bank04-05-indexed-slot-proof/bank-04-lifecycle.blaster`
> builds `Prepared`, `Obligations`, and `Diagnostics`, and the generated
> theorem projects indexed script, datum-field, lovelace, and output
> facts. Warmed direct `CabolBlaster.Optimize` from that workdir timed
> out after the full 1200s cap (`exit=124`) with no `Optimize.olean`, so
> Bank-04 remains optimizer/proof-shape scale, not missing source
> Blasterization.
> A fresh 2026-07-06 strict Bank-04 run in
> `/tmp/cabol-bank04-current-proof-20260706` rebuilt generated source,
> prep-CEK `Prepared`, and `Obligations` for the same nonrecursive
> 116,159-byte / 1,417-line / 208-builtin profile, then timed out only in
> `CabolBlaster.Theorems` after the full 1200s Lake cap. A trace-only
> theorem copy leaves six residual `isSuccessful` branches with exact
> input/output count facts (`hSource1`, `hSource2`, `hSource4`,
> `hSource7`) and indexed datum/lovelace/output projections still
> visible. Keep Bank-04 on prepared-residual/proof-shape work after
> source-witness repair.
> A 2026-07-17 current-stack trace in
> `/tmp/cabol-bank04-e28fff39/bank-04-lifecycle.blaster` built
> `CabolBlaster.TheoremsCurrentTrace` and
> `CabolBlaster.TheoremsCurrentTraceSimp`; the final `simp` trace
> shortened the log from 6,437 to 6,059 lines and left six direct
> `isSuccessful` goals, but the matching
> `CabolBlaster.TheoremsCurrentSimpProof` copy timed out under the 300s
> cap after prep-CEK `Prepared` with no `.olean`. Do not treat final-goal
> `simp` wrapper cleanup as a Bank-04 closure path.
> A fresh 2026-07-07 current-stack Bank-04 strict replay in
> `/tmp/cabol-bank04-current-run/bank-04-lifecycle.blaster` rebuilt
> generated source, prep-CEK `Prepared`, and `Obligations` for the
> current nonrecursive 126,806-byte / 1,547-line / 220-builtin profile,
> then timed out only in `CabolBlaster.Theorems` after the full 1200s
> Lake cap. Keep Bank-04 classified as final theorem/proof-shape work;
> the source theorem remains in-source Blasterized and nonrecursive.
> A 2026-07-03 Bank-04 optimizer check rebuilt fresh non-theorem targets
> in `/tmp/cabol-bank04-proof-scratch`; warmed `Prepared` replay
> completed in 1.1s, but warmed raw `CabolBlaster.Optimize` timed out
> under 120s. Keep Bank-04 grouped with optimizer/proof-shape work under
> the current reducer, not as missing source Blasterization or an
> unprofiled final-theorem-only timeout.
> A later Bank-04 bounded-tail split probe in that scratch workspace used
> grouped `try (rename_i ...; cases ... <;> simp ...)` blocks to split
> the second input tail and second/third output tails without invalid
> optional variable names. It reached the Blaster phase but warmed
> `CabolBlaster.Theorems` still timed out under a 180s shell cap, so do
> not retry bounded input/output tail splitting alone. An adjacent
> guarded destructuring variant for the second input and second/third
> output records/credentials also reached Blaster and timed out under
> the same cap.
> A later `/tmp/cabol-bank04-opt-trace-next` optimizer trace rebuilt the
> same 116,159-byte / 1,417-line / 208-builtin profile with
> `BLASTER_LAKE_OPT_TRACE=1`; raw `CabolBlaster.Optimize` timed out
> after 600s at about 35.0M optimizer steps, dominated by broad
> Init/implicit/explicit app traversal, `funProp` misses, and opaque
> fallbacks over `List.cons`, `Environment.NonEmptyEnvironment`,
> `Data.Constr`, and TxInfo/Data serializers. A scratch
> `OptimizeReduced.lean` probe over the projected theorem shape also
> timed out under 240s after about 12.24M steps with the same traversal
> family. Keep Bank-04 grouped with Bank-01/05 optimizer scale; it is not
> missing source Blasterization or a standalone bounded-tail fix.
> A later fresh current-HEAD Bank-04 projected-optimizer probe rebuilt
> `Spec`, `Prepared`, and `Obligations` in
> `/tmp/cabol-bank04-reduced-opt`. `CabolBlaster.OptimizeReduced`
> copied the theorem proof prelude and used `blaster (only-optimize: 1)`,
> but timed out under 600s; the narrower
> `CabolBlaster.OptimizeProjected` kept only projected/cleared facts,
> skipped structural `cases`/`simp`, and timed out under 300s. A traced
> 180s projected rerun emitted no `cabol-*` optimizer logs. Do not retry
> a plain Optimize-vs-Theorems projection refactor as a standalone
> Bank-04 fix.
> A later Bank-04 constructor-compaction scratch in the preserved
> `/tmp/cabol-bank04-opt-trace-next` workspace extended the local
> `OptimizeApp` experiment to compact closed `List`/`Data`/constant,
> CEK-environment, and CEK-frame constructor applications with attempted
> scalar normalization. The patched Blaster dependency modules compiled,
> but generated `CabolBlaster.Optimize` failed immediately with
> `mkCstLet: unexpected pattern expression` on an `OfNat.ofNat Int 2`
> expression before reaching a useful optimizer profile. Do not promote
> broad constructor compaction as currently shaped; it still violates the
> optimizer's expected expression form and does not close Bank-04.
> A later fresh `/tmp/cabol-bank04-structural-ctor-compact` retry removed
> scalar normalization and placed direct `mkAppN f args` compaction after
> implicit arguments but before explicit-argument traversal. `OptimizeApp`
> and `Basic` compiled, but generated `CabolBlaster.Optimize` failed
> again after 117.512s with the same `mkCstLet` / `OfNat.ofNat Int 2`
> error. Do not retry structural-only constructor compaction without
> first fixing the literal/constant forms accepted by match normalization.
> A follow-up scratch-only `NormalizeMatch.mkCstLet` patch in the same
> workspace recognized `OfNat.ofNat` literal wrappers for `Nat`/`Int`.
> That compiled and got past the immediate normalizer crash, but
> `CabolBlaster.Optimize` then timed out under a 300.203s cap. Literal
> wrapper support alone is not Bank-04 closure. A later runner patch
> productized just that narrow literal-wrapper support inside
> `BLASTER_LAKE_PROOF_FASTPATH`, inherited by `BLASTER_LAKE_PREP_CEK=1`;
> the preserved Bank-04 scratch `NormalizeMatch` module compiled, and a
> fresh CTF-01 generated project built the real patched optimizer/SMT
> stack plus generated `Spec`/`Obligations` after warm direct Lake
> replay. Keep the open Bank classification unchanged: this removes a
> normalizer prerequisite for future constructor-compaction probes, not a
> strict proof closure.
> A fresh 2026-07-15 Bank-04 optimize trace in
> `/private/tmp/cabol-bank04-current-trace-20260715/bank-04-lifecycle.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations` for the current
> 126,806-byte / 1,547-line / 220-builtin profile, then timed out in
> generated `CabolBlaster.Optimize` after 300s with no `Optimize.olean`.
> The final profile reached `progress@27427000`, with 4.73M
> function-property checks, 2.36M opaque fallbacks, and 2.47M
> structural-cache stores. The trace is again dominated by `List.cons`,
> Data constructor/list/map wrappers, CEK `VCon` environments/frames, and
> TxInfo serializer workers; no new narrow source theorem or residual
> bridge appears. Keep Bank-04 grouped with Bank-01/05/10 structural
> optimizer/proof-shape scale.
> A fresh current-run Bank-04 optimize replay in
> `/private/tmp/cabol-bank04-current-run-20260715b/bank-04-lifecycle.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed out in
> `CabolBlaster.Optimize` under 300s at `progress@25204000`. The current
> hot heads are `step.match_3`, `ifBoundOtherwiseError`,
> `evaluateBuiltinFunction.match_1`, `runSteps.match_1`, and `runSteps`.
> Keep Bank-04 on the same broader CEK residual strategy as Bank-01; do
> not reopen source Blasterization or shallow Data-list compaction.
> A later bank-05 source-pruning pass removed proof-only
> attacker-signature and owner-datum assumptions plus matching unused
> signatory/owner metadata while keeping the fake-config exploit shape.
> A later source pass kept the exact fake-account input/output counts; a
> 2026-07-05 indexed-slot pass then replaced the fake-account datum, bank
> lovelace, and attacker-payout witnesses with concrete Bank-05
> `INPUT 1`, `OUTPUT 0`, `INPUT 0`, `OUTPUT 1`, and `OUTPUT 2`
> predicates while leaving the fake-account token total aggregate intact.
> Fresh
> `/tmp/cabol-bank04-05-indexed-slot-proof/bank-05-misconfiguration.blaster`
> builds `Prepared`, `Obligations`, and `Diagnostics`, and the generated
> theorem projects indexed script, datum-field, lovelace, and output
> facts. Bank-05 remains optimizer/proof-shape scale under the prior
> strict proof evidence, not missing source Blasterization.
> A 2026-07-03 Bank-05 optimizer RCA rebuilt fresh non-theorem targets in
> `/tmp/cabol-bank05-proof-scratch`; warmed `Prepared` replay completed
> in 990ms, but warmed raw `CabolBlaster.Optimize` timed out under 120s.
> A fresh traced `/tmp/cabol-bank05-opt-trace` optimize run hit a 360s
> shell cap after starting the actual optimizer phase; fallback samples
> reached event 1,590,000 and were dominated by `List.cons`, `<fvar>`,
> `Data.Constr`, `Environment.NonEmptyEnvironment`, and the internal V2
> `txInfoOutputsToListData.go` mapper. A trace-instrumented theorem
> scratch reached about 16.95M optimizer steps before a 300s cap, mostly
> broad Init/implicit/explicit application traversal with
> `opaqueFallback=0`. Treat Bank-05 like Bank-01/07 optimizer/proof-shape
> scale, not missing source Blasterization or a candidate for another
> plain theorem replay.
> A later V3 mapper bridge added local Blaster proof-fastpath recognition
> for V3 `txInfoReferenceInputsToListData` and `txInfoOutputsToListData`
> mapper families. A fresh `/tmp/cabol-bank05-v3-output-mapper`
> preserved-workspace run confirmed the patch applies and rebuilds
> `Spec`, `Prepared`, and `Obligations`, but generated
> `CabolBlaster.Optimize` still timed out after 1200s. Do not promote the
> V3 mapper-name bridge as a standalone Bank-05 closure.
> A later `/tmp/cabol-bank05-ref-split` probe found a Lean-valid
> linear split for `txInfoReferenceInputs`: unfold
> `cabolReferenceInputUtxoCount`/`utxoConsumed`, close the empty branch by
> contradiction, introduce the single reference input, and let the
> bounded-reference-input guard close the too-long branch before the
> existing input/output continuation. It replayed `Prepared` in 1.9s and
> reached the final theorem/Blaster phase, but warmed
> `CabolBlaster.Theorems` still timed out under a 180s cap. Do not
> promote reference-input splitting as a standalone Bank-05 fix.
> A fresh 2026-07-06 strict Bank-05 run in
> `/tmp/cabol-bank05-current-proof-20260706` rebuilt generated source,
> prep-CEK `Prepared`, and `Obligations` for the same nonrecursive
> 131,429-byte / 1,596-line / 234-builtin profile, then timed out only in
> `CabolBlaster.Theorems` after the full 1200s Lake cap. A trace-only
> theorem copy (`CabolBlaster/ProbeBank05CurrentTrace.lean`) built
> quickly and leaves 12 residual `isSuccessful` branches in a
> 14,212-line trace with exact reference-input/token count facts,
> indexed script/datum/lovelace/output projections, the redeemer
> arithmetic equality, and the prepared tail still visible. Keep Bank-05
> on prepared-residual/proof-shape work, not source Blasterization.
> A fresh 2026-07-15 Bank-05 optimize trace in
> `/private/tmp/cabol-bank05-current-trace-20260715/bank-05-misconfiguration.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations` for the current
> 142,163-byte / 1,726-line / 246-builtin profile, then timed out in
> generated `CabolBlaster.Optimize` after 300s with no `Optimize.olean`.
> The last complete profile reached `progress@41288000`, with 7.12M
> function-property checks, 3.55M opaque fallbacks, and 3.68M
> structural-cache stores. The trace is dominated by `List.cons`, Data
> constructor/list/map wrappers, CEK `VCon` environments/frames, and
> TxInfo projection / serializer payloads; no new narrow source theorem
> or residual bridge appears. Keep Bank-05 grouped with Bank-04/10
> structural optimizer/proof-shape scale.
> A fresh 2026-07-16 current-stack Bank-05 trace replay in
> `/tmp/cabol-bank05-current-20260716/bank-05-misconfiguration.blaster`
> rebuilt patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`,
> and `Obligations`, then built `CabolBlaster.Optimize` in 2.3s with
> `Undetermined`; `Optimize.olean` is present. The current profile is
> 142,163 UPLC text bytes / 1,725 lines with a 391-line theorem. The
> final optimizer counters are `total=148505`, `appImplicit=44628`,
> `appExplicit=41555`, `funProp.calls=21244`, `opaqueFallback=10651`,
> and `structCache.store=7980`. A warmed 1200s theorem replay in that
> workspace timed out in `CabolBlaster.Theorems` with no
> `Theorems.olean`. This moves Bank-05 out of generated-optimizer build
> scale under the current runner; keep it open as final theorem /
> proof-search work, not source Blasterization.
> A 2026-07-17 `CabolBlaster.TheoremsBank05SimpAllProof` scratch copied
> the existing `simp_all` trace prelude and ran the real
> `blaster (timeout: 10)` tail; it exited 124 under a 300s shell cap
> after replaying `Prepared`. The admitted `simp` and `simp_all` traces
> are both 6,915 lines and leave the same six `match
> applied_bank_05_misconfiguration_fake_config_defect.prop ...` goals,
> so final `simp`/`simp_all` pre-normalization is not the next Bank-05
> closure bridge. A follow-up `CabolBlaster.TheoremsBank05RedeemerTrace`
> scratch split the five declared redeemer fields and built a trace
> artifact, but the real `CabolBlaster.TheoremsBank05RedeemerProof` copy
> still timed out under 420s with no `.olean`; redeemer-field splitting
> is trace evidence only, not Bank-05 closure.
> Bank-08 now carries the same account-balance transition
> witnesses and still times out in `CabolBlaster.Theorems` after 300s.
> A later bank-08 source-pruning pass removed proof-only config,
> owner-datum, and zero-mint assumptions plus matching unused metadata;
> a later output-field pass kept the two-account-input datum witness
> exact but lowered the single account-output datum-field witness to
> `COUNT AT LEAST 1`. Fresh `Prepared`, `Obligations`, and `Diagnostics`
> still build for the nonrecursive 194,591-byte / 2,348-line /
> 335-builtin profile, while warmed `Theorems` still times out after
> 300s.
> A later current-HEAD Bank-08 optimizer check rebuilt `Spec`,
> `Prepared`, and `Obligations`; the warm rerun replayed `Prepared`
> quickly but `CabolBlaster.Optimize` timed out under 180s. A source
> variant that lowered the exact account-input datum-field witness to
> `COUNT AT LEAST 1` rebuilt `Obligations` but still timed out in warm
> `Optimize`, so do not promote that input-datum lower-bound as a
> standalone fix.
> A later fresh Bank-08 optimizer trace with `BLASTER_LAKE_PREP_CEK=1`,
> `BLASTER_LAKE_OPT_TRACE=1`, and a 600s Lake timeout rebuilt `Spec`,
> `Prepared`, and `Obligations`, then timed out in
> `CabolBlaster.Optimize` at `progress@23978000`. The app/opaque samples
> are dominated by `List.cons`, CEK environment constructors, and
> Plutus `Data.Constr` / `Data.Map` / `Data.List` / `Data.B`
> constructors. A theorem-tail scratch that cleared the unused
> attacker-address token equality before the final proof tail still
> timed out in warmed `CabolBlaster.Theorems` under 600s. Keep Bank-08 on
> structural optimizer/proof-shape scale, not missing source
> Blasterization or unused-fact cleanup.
> A 2026-07-06 source follow-up rewrote Bank-08 to the same indexed
> asset-total predicate family as Bank-07, eliminating its remaining
> aggregate asset-total and datum-count theorem witnesses. No fresh full
> strict Bank-08 proof run has been promoted from that rewrite yet, so
> it remains open for strict proof closure rather than source
> Blasterization.
> A fresh `/tmp/cabol-bank08-fully-indexed-20260706` run after the
> indexed rewrite built `Spec`, prep-CEK `Prepared`, and `Obligations`,
> then timed out only in `CabolBlaster.Theorems` after the full 1200s
> Lake cap. Bank-08 now also carries the exact bank/account output-count
> witnesses for semantic alignment with the validator. A fresh
> post-count-restoration strict run in
> `/tmp/cabol-bank08-counts-proof-20260706` rebuilt generated source,
> prep-CEK `Prepared`, and `Obligations` for the same nonrecursive
> 194,591-byte / 2,348-line / 335-builtin profile, then timed out only in
> `CabolBlaster.Theorems` after the full 1200s Lake cap. A trace-only
> theorem copy leaves six residual branches; an adapted count-projection
> scratch also timed out under 300s. Treat Bank-08 like Bank-07:
> prepared-residual/acceptance-bridge work after source-witness repair,
> not missing Blasterization or another theorem-prelude count projection.
> A fresh 2026-07-07 Bank-08 run with a productized `LessThanInteger`
> CEK builtin fast path preserved
> `/tmp/cabol-bank08-less-than-fastpath/bank-08-self-collision.blaster`.
> The patched `OptimizeApp` compiled, and `Spec`, prep-CEK `Prepared`,
> and `Obligations` rebuilt for the 199,928-byte / 2,413-line /
> 341-builtin nonrecursive profile, but `CabolBlaster.Theorems` still
> timed out after the full 1200s cap with no `Theorems.olean`. Keep
> `LessThanInteger` as reusable CEK proof support, not Bank-08 closure;
> the next Bank-08 pass remains a branch-local prepared-tail acceptance
> bridge.
> A same-day fresh current-stack Bank-08 replay in
> `/tmp/cabol-bank08-current-run/bank-08-self-collision.blaster` rebuilt
> `Spec`, prep-CEK `Prepared`, and `Obligations` for the same
> 199,928-byte / 2,413-line / 341-builtin nonrecursive profile, then
> timed out in `CabolBlaster.Theorems` after the full 1200s Lake cap.
> Exact `.prop` tracing exposes six
> `cabolRunDataListOpResidual 9785 ... 2` goals over the V3
> `txInfoInputsToListData.go✝` input mapper, while the output data-list
> environment is already concrete (`dbi_12`). A scratch residual-list
> argument normalizer compiled in `OptimizeApp` and rebuilt the generated
> theorem dependencies, but a 300s theorem replay still produced no
> `Theorems.olean`; a final `simp [txInfoInputsToListData,
> cabolRunDataListOpResidual]` trace also left the same six residuals.
> Do not promote shallow mapper/list normalization as Bank-08 closure.
> A 2026-07-08 explicit list-normalized trace in the same current-run
> workspace guardedly unfolded the V3 input and V2 output mappers plus
> `cabolRunDataListOpResidual`; it builds and confirms the output list is
> already concrete, leaving six `isSuccessful` branches, zero direct
> `cabolRunDataListOpResidual` terms, twelve `cabolContinueValue 9785`
> anchors, thirty `txInfo*ToListData` anchors, and twelve `UnMapData`
> occurrences in 26,821 lines. The matching normalized Blaster theorem
> still timed out under a 300s shell cap after replaying prep-CEK
> `Prepared`, with no `TheoremsListNormBlaster.olean`; keep Bank-08 on
> the broader prepared CEK/value-output continuation tail shared with
> Bank-07.
> A fresh 2026-07-15 env-compaction replay in
> `/private/tmp/cabol-bank08-env-runner-20260715/bank-08-self-collision.blaster`
> rebuilt patched `OptimizeApp` / `Basic`, `Spec`, prep-CEK `Prepared`,
> and `Obligations`, then timed out only in `CabolBlaster.Theorems` after
> 300s with no theorem/optimize `.olean`. The last complete profile was
> `progress@41364000`; app traversal still sat under `step.match_3`,
> `List.cons`, CEK/builtin frames, `Data.Constr`, and `runSteps.match_1`,
> with 1167 `runSteps.match_1` reduce-match samples. Do not rerun plain
> env-compaction as the Bank-08 bridge.
> A same-workspace op-2 residual success-proposition scratch added
> `cabolResidualListCasesProp` to `OptimizeApp` and changed op-2 nonempty
> data-list / pair-data-list / const-list residuals to feed
> `cabolContinueValueSuccess` instead of returning a raw
> `cabolContinueValue` state. The patched optimizer module compiled
> (`/tmp/cabol-bank08-op2-success-optapp.log`), but a copied
> `CabolBlaster.TheoremsOp2Success` theorem still timed out under a 300s
> cap after `Prepared` with no `.olean`
> (`/tmp/cabol-bank08-op2-success-theorem.log`). Do not promote the
> shallow op-2 nonempty residual helper as Bank-08 closure; the remaining
> useful target is still the broader prepared CEK/value-output continuation
> tail or a smaller branch-local semantic bridge.
> A later theorem-local unfold tail probe confirms that target: unfolding
> `cabolRunDataListOpResidual` removes the op-2 residual entirely but
> leaves six Bool-false `cabolContinueValue 9785` success goals and twelve
> `UnMapData` sites; the matching proof copy still timed out under 180s
> after `Prepared`
> (`/tmp/cabol-bank08-op2-unfold-tail-blaster-180-20260717.log`). The next
> useful Bank-08 bridge must consume that CEK/value-map tail and connect
> the selected scanner to the indexed token source facts. A follow-up
> `CabolBlaster.TheoremsOp2ContinueTrace20260717` trace in the same
> workspace gets past `cabolContinueValue`, and
> `CabolBlaster.TheoremsOp2RunStepsTrace20260717` unfolds four CEK
> layers to six `runSteps ... 9781` goals headed by `VBuiltin
> IfThenElse` with delayed branch arguments under the remaining
> application/force stack. The deterministic proof copy
> `CabolBlaster.TheoremsOp2RunStepsBlaster20260717` still timed out under
> 240s after `Prepared`
> (`/tmp/cabol-bank08-op2-runsteps-blaster-240-20260717.log`,
> `exit=124`) with no `.olean`; keep the next Bank-08 hook below that
> Bool-false branch continuation.
> A later 32-step trace in the same scratch workspace reached bare
> `ifBoundOtherwiseError` states, and a second explicit lookup
> simplification reached six `runSteps default (State.Return ...
> HeadList) 9753` goals
> (`/tmp/cabol-bank08-op2-runsteps32-ifbound2-trace-20260717.log`).
> Scratch-only generated optimizer probes that tried the existing
> state-head reducer from success-state simplification, and then raised
> the bounded `runSteps` reducer from 24 to 96, both timed out after
> prep-CEK `Prepared` with no `.olean`. A follow-up `only-optimize`
> diagnostic at the same post-lookup boundary also timed out after 420s
> with no trace output; do not promote those generic changes or
> full-expression optimizer tracing as Bank-08 closure. The remaining
> Bank-08 gap is the branch-local `HeadList` / value-map CEK scanner back
> to indexed asset source facts.
> A 2026-07-18 retest confirmed the active worktree is the clean
> `audit/2026-06-17-findings` checkout at `ab327815`; `cabol-blaster-master`
> is only `master` and is an ancestor of the audit branch, while the
> detached `/private/tmp` proof worktrees are prunable dead entries. A
> read-only sidecar confirmed the current Bank-08 phase is theorem-only,
> not missing source Blasterization. A fresh 2026-07-19 current-HEAD
> focused replay in `/tmp/cabol-bank08-current-head-20260719` rebuilt
> generated source, patched Blaster dependencies, `CabolBlaster.Spec`,
> prep-CEK `CabolBlaster.Prepared`, `CabolBlaster.Obligations`, and
> diagnostics, then timed out only in `CabolBlaster.Theorems` after the
> 1200s Lake cap with no `Theorems.olean`. The runner profile stayed
> nonrecursive at 199,928 UPLC text bytes / 2,413 lines / 341 builtins.
> A scratch copied theorem-prelude module in the same workdir,
> `CabolBlaster.TheoremsCurrentHeadTrace20260719`, replaced the final
> `blaster` tail with `trace_state; admit` and rebuilt in 27s
> (`/tmp/cabol-bank08-current-head-trace-240-20260719.log`, exit 0).
> That trace has twelve high-level
> `isSuccessful (applied_bank_08_self_collision_token_escape_defect.prop ...)`
> goals and zero visible `runSteps default`, `State.Return`,
> `BuiltinFunctions.List.headList`, `HeadList`, `TailList`, `NullList`,
> `UnMapData`, `EqualsData`, `ifBoundOtherwiseError`, or
> `cabolContinueValue` markers. Treat this as fresh confirmation that the
> current Bank-08 gate is final theorem/optimizer proof work; the lower
> six-goal `HeadList` boundary remains inside Blaster optimization rather
> than a source theorem/prep/obligation gap. Three scratch probes failed
> to close
> the six `runSteps default (State.Return ... HeadList) 9753` goals: a
> sound `runSteps Return HeadList` to `cabolContinueValueSuccessWhnf?`
> shortcut timed out after 420s
> (`/tmp/cabol-bank08-return-success-20260718`), although an unsound
> `True` instrumentation proved the hook fires; a ByteString equality-map
> plus `EqualsData` rewrite timed out after 420s
> (`/tmp/cabol-bank08-eqmap-script-20260718`); and theorem-local input
> indexed-script rewrites timed out after 300s
> (`/tmp/cabol-bank08-script-rw-20260718`). A later same-day scratch in
> `/tmp/cabol-bank08-headlist-arg-scan-20260718/bank-08-self-collision.blaster`
> added a generated-Blaster monadic known-term materializer for `toData`
> chains plus a guarded `runSteps (State.Return ... HeadList)` bridge that
> computes the known first argument and resumes from the exact
> post-application CEK state with decremented fuel. `OptimizeApp` compiled
> (`/tmp/cabol-bank08-headlist-arg-scan-optapp-20260718.log`, exit 0), and
> the trace module rebuilt
> (`/tmp/cabol-bank08-headlist-arg-scan-trace-20260718.log`, exit 0) but
> still showed the six `State.Return ... HeadList` / fuel 9753 goals. The
> focused state-head theorem timed out after 420s after replaying
> `Prepared` with no
> `TheoremsOp2RunSteps32BlasterStateHead20260717.olean`
> (`/tmp/cabol-bank08-headlist-arg-scan-statehead-420-20260718.log`,
> exit 124). Do not productize that known-argument bridge as a standalone
> Bank-08 fix. A same-day second-field materializer follow-up in
> `/private/tmp/cabol-bank08-headlist-arg-scan-20260718/bank-08-self-collision.blaster`
> added a monadic second-constructor-field projection fallback and a narrow
> `TxInInfo` resolved-output materializer. `OptimizeApp` compiled
> (`/tmp/cabol-bank08-second-field-optapp-20260718.log`, exit 0), but the
> state-head theorem again timed out after 420s with no theorem artifact
> (`/tmp/cabol-bank08-second-field-statehead-420-20260718.log`,
> exit 124), and the matching only-optimize trace timed out after 300s
> with no `.olean` or `.trace`
> (`/tmp/cabol-bank08-second-field-onlyopt-trace-300-20260718.log`,
> exit 124). The next attempt still needs a safe branch-local
> address/value-map scanner bridge, not generic continuation success,
> broad equality rewriting, theorem-prelude rewrites, or standalone
> HeadList argument / second-field materializers.
> A 2026-07-19 indexed-asset theorem-prelude retest in the same preserved
> workspace built
> `CabolBlaster.TheoremsOp2RunSteps32IfBound2AssetRwTrace20260719`, but
> the real `CabolBlaster.TheoremsAssetRw` proof timed out after `Prepared`
> under 300s with no theorem artifact. The trace stayed identical to the
> prior headlist boundary: six `runSteps default`, six `State.Return`, 84
> `EqualsData`, 126 `dbi_12`, 186 `dbi_13`, 60 `HeadList`, 48 `TailList`,
> 48 `NullList`, zero `UnMapData`, zero `cabolContinueValue`, zero
> `cabolRunDataListOpResidual`, and the same 3/3 `hSource4`/`hSource7`
> case split. Keep Bank-08 on the branch-local address/value-map CEK frame
> bridge, not theorem-prelude indexed-asset rewrites.
> Bank-09, bank-10, and the bank-11..13 cheque fixtures now carry their
> remaining obvious runtime-guard witnesses in source; bank-12
> `Spec`/`Obligations` verifies the new owner-hash witness, but a
> post-witness `Prepared` probe still timed out after 600s.
> A later bank-09 source-pruning pass removed proof-only config/UTxO,
> owner, bank-lovelace-output, and zero-mint assumptions plus matching
> unused metadata. A later source pass kept the exact account
> input/output counts but lowered the input/output account datum-field
> witnesses to `COUNT AT LEAST 1`; fresh `Prepared`, `Obligations`, and
> `Diagnostics` still build for the nonrecursive profile, while warmed
> `Theorems` still times out after 300s.
> A later current-HEAD Bank-09 probe rebuilt `Spec`, `Prepared`, and
> `Obligations` quickly, but warmed `CabolBlaster.Optimize` timed out
> under 180s. A scratch three-slot bounded input/output destructuring
> theorem reached Blaster and still timed out under 180s, and a
> `COUNT AT LEAST 2` bank-input source variant preserved the twin-bank
> witness but still timed out in warm `Optimize`; do not promote that
> source variant or shallow bounded-slot split as a standalone fix.
> A later input-disjointness theorem probe split the Bank-09 input tail
> enough to close the impossible exactly-two-input branch from
> bank/account script-hash contradiction; a trace checkpoint after that
> split exits with `exit=0`, but the full theorem still times out under
> 300s (`exit=124`), so the remaining blocker is downstream
> optimizer/proof-shape scale.
> A later output-disjointness scratch in the same workspace confirmed
> the one-output branch has both bank and account script-address facts on
> `outputData1`; the branch-local bank/account disjointness bridge reaches
> a post-output-contradiction trace checkpoint with `exit=0`, but the
> full scratch theorem still times out under 180s (`exit=124`). Do not
> promote output same-slot contradiction alone as Bank-09 closure.
> A follow-up role-dispatch scratch kept those input/output contradiction
> splits, split bounded input/output tails to concrete role cases, and
> destructured bank/account input/output count witnesses before final
> simplification. It replayed `Prepared` and entered
> `CabolBlaster.TheoremsRoleDispatch`, but still timed out under a 600s
> wall cap (`exit=124`). Do not promote role dispatch alone; Bank-09
> needs a deeper optimizer/proof-shape or residual theorem bridge.
> A follow-up Bank-09 generated-theorem pass suppresses broad
> address-credential splitting for non-indexed multi-input / three-output
> spending theorems with output-address scans. This keeps the useful
> `outputData2`/`outputData3` record destructuring, leaves CTF-08's
> two-output shape on the existing address split, and avoids the
> deterministic `whnf` heartbeat seen when the expanded Bank-09 records
> feed the broad address split. The patched warmed trace module
> `CabolBlaster.TheoremsPatchedTrace` builds in 16s and reduces the
> residual goals from the role-dispatch trace's eight to six
> (5,848 trace lines). The real `CabolBlaster.TheoremsPatched` build
> still times out under a 300s shell cap after replaying `Prepared`, with
> no Lean tactic error, so Bank-09 still needs strict theorem closure.
> A fresh 2026-07-05 current recheck in
> `/tmp/cabol-bank09-current-recheck/bank-09-twin-bank.blaster`
> rebuilds `Prepared` and `Obligations`, but strict
> `CabolBlaster.Theorems` still times out under 300s after replaying
> `Prepared`. The current trace/admit checkpoint builds with the same six
> residual goals in 5,832 trace lines. Splitting all candidate
> `outputDatum` records regresses the trace to 28,876 lines and 26
> residual goals, so do not promote that split. A narrow redeemer-field
> split shrinks the trace to 3,235 lines with six residual goals, but the
> real theorem hits the deterministic 200k-heartbeat `whnf` limit at the
> theorem declaration. Treat it as residual-layout evidence only; do not
> promote broad redeemer splitting for Bank-09.
> A fresh 2026-07-06 Bank-09 indexed-role source scratch in
> `/tmp/cabol-bank09-indexed-role-proof/bank-09-twin-bank.blaster` added
> concrete input/output slot witnesses for the two bank inputs, account
> input, bank/account outputs, and attacker payout while keeping the exact
> validator count witnesses. Warmed `Spec`, `Prepared`, and `Obligations`
> built for the same 176,912-byte / 2,134-line / 305-builtin
> nonrecursive profile, but strict `CabolBlaster.Theorems` timed out under
> a 420s cap with no `Theorems.olean`. The trace-only module built in
> 6.9s but kept six residual `isSuccessful` goals and grew to 6,924 log
> lines, so do not promote indexed role witnesses as the Bank-09 fix.
> A later scratch patch in that same indexed-role workspace added the
> broad redeemer constructor/field split before the final theorem search
> and simplified the Bank-09 redeemer accessors against the field-present
> facts. Direct `lake env lean CabolBlaster/Theorems.lean` still timed
> out under a 420s cap (`/tmp/cabol-bank09-redeemer-split-strict.log`)
> with no Lean type error and no `Theorems.olean`. Treat the combined
> indexed-role/redeemer split as ruled out for promotion.
> A later 2026-07-06 redeemer-tag premise probe in
> `/tmp/cabol-bank09-tag-premise-probe/bank-09-twin-bank.blaster` added
> `CURRENT-REDEEMER CONSTR-TAG IS 0` to the theorem premise. The
> generated source hypothesis and valid-context bridge were present, and
> `Prepared` plus `Obligations` built for the same nonrecursive profile,
> but strict `CabolBlaster.Theorems` still timed out after the full
> 1200s Lake cap. The source variant was reverted; do not promote the
> redeemer-tag premise alone or classify Bank-09 as missing
> current-redeemer tag Blasterization.
> A later 2026-07-06 rerun of the preserved current-recheck workspace
> confirmed the baseline trace still has six residual branches
> (5,825 lines), all ending in the shallow `have x := ctx; isSuccessful`
> wrapper. A scratch `CabolBlaster.TheoremsDsimpTrace` added only final
> `dsimp`; it rebuilt and kept the same six branches as direct
> `isSuccessful` goals in 5,669 lines. The matching strict
> `dsimp; blaster` theorem timed out under a 300s direct Lean cap, so
> wrapper removal is useful trace hygiene but not Bank-09 closure.
> A later preserved-workspace combined scratch added the earlier
> bounded input/output-tail record split to the input/output
> bank/account disjointness bridges, then kept final `dsimp`. The
> trace-only `CabolBlaster.TheoremsPatchedOutputContradictionDsimpTrace`
> built and reduced Bank-09 to two direct `isSuccessful` residuals in
> 2,292 lines; adding `simp_all` trimmed that to 2,236 lines but kept the
> same two residuals. The matching strict `blaster` and
> `simp_all; blaster` modules both timed out under 300s direct Lean caps,
> so this is the best current residual-shape evidence, not proof closure
> or a promotion candidate.
> A same-workspace attacker-payout bridge probe proved standalone
> two-output and three-output lemmas from the surviving `hSource9`
> attacker-payout disjunction into
> `cabolIntegerAtLeast (cabolOutputsAtAddressLovelaceAtLeastCount ...) 1`.
> The bridge module builds, and a trace theorem with the derived
> `hAttackerCount` in context reaches the same two direct `isSuccessful`
> residuals in 2,418 lines. The matching strict theorem still timed out
> under a 300s direct Lean cap. A `#print` probe shows the prepared
> `prop` is the generated `cabolRunDataListOpResidual` term; plain
> `unfold applied_bank_09_twin_bank_double_satisfaction_defect` fails at
> the field projection, and `simp [applied_bank_09...]` leaves the same
> two residuals. Do not promote attacker-count bridging or shallow
> prepared-constant exposure alone as Bank-09 closure.
> Exact `.prop` unfolding is the useful boundary, not wrapper unfolding:
> `CabolBlaster.TestPreparedPropDsimp` builds with
> `dsimp [applied_bank_09_twin_bank_double_satisfaction_defect.prop]`,
> exposing the generated `cabolRunDataListOpResidual 9776` term. Carrying
> that projection into
> `CabolBlaster.TheoremsPatchedOutputPropDsimpTrace` produces a
> 5,765-line CEK frame/environment residual trace, but the matching
> strict `CabolBlaster.TheoremsPatchedOutputPropDsimp` theorem still
> times out under a 300s direct Lean cap. At that checkpoint Bank-09 was
> narrowed below `.prop`, not blocked on source Blasterization, source
> witness facts, or shallow wrapper exposure; the residual-error probe
> below supersedes the earlier CEK-success-bridge classification.
> A later txInfo-list NullList residual probe added a scratch
> proof-fastpath branch for `cabolRunDataListOpResidual` operation `2`
> over known `txInfo...ToListData` source lists. The generated Blaster
> checkout compiled the patched `OptimizeApp`, and fresh Bank-09
> `Prepared` plus `Obligations` rebuilt in
> `/tmp/cabol-bank09-known-list-null-probe/bank-09-twin-bank.blaster`.
> `CabolBlaster.Optimize` still timed out after 600s, and a warmed direct
> `CabolBlaster.Theorems` build in the same workdir also timed out after
> 600s with no `Theorems.olean`; the scratch helper was reverted. Do not
> retry that shallow known-list/null-list bridge as standalone Bank-09
> closure. A direct `TheoremsResidualUnfold` scratch that added final
> `.prop` `dsimp`, unfolded `cabolRunDataListOpResidual`, and simplified
> `txInfoInputsToListData` also timed out under a 300s direct Lean cap, so
> direct residual unfolding is ruled out too.
> A later Bool-bridge probe turned the surviving `cabolBoolHolds` and
> `cabolIntegerAtLeast` source facts into Bool equalities, but the trace
> still ended at the same private `txInfoInputsToListData.go✝` residual
> (`/tmp/cabol-bank09-bool-bridge-trace.log`, 5,657 lines). The preserved
> workspace now includes `CabolBlaster.Bank09ResidualErrorProbe`, which
> builds and proves by definitional reduction that the exact exposed
> three-input `IfThenElse` stack turns
> `cabolRunDataListOpResidual 9776 ... 2
> (txInfoInputsToListData [i1, i2, i3])` into `State.Error`; it also
> proves the residual is not `isSuccessful`. Reclassify Bank-09 away from
> “prove this CEK tail succeeds” and toward resolving the theorem/source
> or compiled-branch alignment that led the narrowed accepting theorem to
> an error residual.
> A follow-up fresh non-reused Bank-09 run in
> `/tmp/cabol-bank09-normalized-residual/bank-09-twin-bank.blaster`
> rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, but strict
> `CabolBlaster.Theorems` still timed out after 1200s and the
> only-optimize diagnostic timed out after 300s. A scratch trace showed
> six branch-local `isSuccessful (prop ctx)` goals, while printing the
> prepared prop showed the earlier residual-error proof only covers a
> hand-isolated three-frame stack, not the full generated continuation.
> A tiny isolated `ifThenElse (nullList xs) (delay 0) (delay 1)` prep
> repro reduces correctly for empty and nonempty lists, so do not
> classify this as a generic lazy-`IfThenElse` prep bug. An experimental
> runner-side residual-list normalization compiled but did not improve
> Bank-09 and was reverted. Keep the next pass on the full prepared CEK
> continuation / optimizer proof shape over mapped `txInfoInputsToListData`,
> not source Blasterization or shallow residual-list normalization.
> A 2026-07-07 current-normalized repro copied the best branch-cleanup and
> `.prop`/attacker-count traces into
> `/tmp/cabol-bank09-normalized-residual/bank-09-twin-bank.blaster`.
> The branch cleanup again leaves two direct `isSuccessful` residuals
> (`/tmp/cabol-bank09-current-branch-trace.log`, 2,292 lines), and the
> `.prop`/attacker-count trace again ends at the private
> `CardanoLedgerApi.V3.Contexts.txInfoInputsToListData.go✝` CEK state
> (`/tmp/cabol-bank09-current-prop-dsimp-trace.log`, 5,657 lines) with
> attacker-count and non-negative balance booleans already simplified to
> `True`. Treat this as current confirmation that the next Bank-09 pass
> must target the private mapped-input CEK continuation, not another source
> witness or shallow list/null bridge.
> A current indexed-slot source replay made the theorem concrete over
> bank inputs 0/2, account input/output 1, bank output 0, and attacker
> output 2 while retaining the exact count guards. Fresh non-theorem
> prep-CEK targets built in
> `/tmp/cabol-bank09-indexed-turn/bank-09-twin-bank.blaster`, but direct
> `CabolBlaster.Theorems` still timed out under 600s and a trace-only
> `trace_state; admit` copy timed out before reaching the trace under
> 300s (`/tmp/cabol-bank09-indexed-trace.log`). The scratch source rewrite
> was reverted; do not retry or promote the current indexed-slot rewrite
> as Bank-09 closure without a different residual/continuation bridge.
> A follow-up scratch in the same indexed workdir moved the trace point
> earlier, after the indexed source facts were captured but before the
> late account-input datum split and script-hash rewrite tail. This
> early trace builds quickly (`CabolBlaster.TheoremsIndexedTrace` in
> 5.2s) and leaves two branch goals with the indexed bank/account/attacker
> facts visible
> (`/tmp/cabol-bank09-indexed-early-unfold-trace.log`). Replacing that
> early trace with `dsimp` plus `blaster (timeout: 10)` still timed out
> under a 300s shell cap with no new theorem olean
> (`/tmp/cabol-bank09-indexed-early-dsimp-blaster.log`). A second variant
> kept the early cut, moved the indexed script-hash rewrites before the
> account-input datum split, and then ran the same `dsimp` plus `blaster`
> tail; it also timed out under 300s
> (`/tmp/cabol-bank09-indexed-early-rewrite-blaster.log`). Treat this as
> a smaller Bank-09 proof-shape boundary, not closure: the late datum
> split is a trace-time multiplier, but the remaining work is still a
> branch-local proof bridge or the mapped-input CEK continuation.
> A follow-up at the same early indexed boundary used
> `dsimp [applied_bank_09_twin_bank_double_satisfaction_defect.prop]`
> before tracing. This still builds quickly
> (`CabolBlaster.TheoremsIndexedTrace` in 16s) and exposes the same
> `cabolRunDataListOpResidual 9776` / private
> `txInfoInputsToListData.go✝` tail without the late datum split
> (`/tmp/cabol-bank09-indexed-early-prop-dsimp-trace.log`). The matching
> solver attempt timed out under 300s
> (`/tmp/cabol-bank09-indexed-early-prop-dsimp-blaster.log`). A narrower
> scratch then split only `inputDatum2` enough to normalize
> `hSource8IndexedDatumField` from the stuck `cabolOutputInlineDatumField`
> boolean match into a direct equality on the account input datum head,
> matching the already-normalized output datum equality. That trace still
> builds under the cap (`/tmp/cabol-bank09-indexed-input-datum-prop-trace.log`,
> 29s), but the corresponding proof attempt still timed out under 300s
> (`/tmp/cabol-bank09-indexed-input-datum-prop-blaster.log`). Do not
> promote input-datum normalization alone as Bank-09 closure; the next
> useful local bridge is likely redeemer-field helper extraction/rewrite
> or a deeper mapped-input CEK continuation bridge.
> The follow-up redeemer helper extraction in the same indexed workdir
> split the redeemer constructor and fields enough to expose
> `hSource8IndexedDatumField : ... = redeemerField0`,
> `hSource11IndexedDatumField : ... = redeemerField1`, and
> `hSource12IndexedOutput` over concrete attacker-address /
> withdrawn-lovelace fields. The trace target still builds quickly
> (`CabolBlaster.TheoremsIndexedTrace` in 26s,
> `/tmp/cabol-bank09-indexed-redeemer-tail-trace.log`, 7,048 lines) and
> leaves the same two `cabolRunDataListOpResidual 9776` goals below the
> private `txInfoInputsToListData.go✝` continuation. Replacing the trace
> with `blaster (timeout: 10)` timed out under a 300s shell cap after
> replaying `Prepared` and specializing fuel 10,000
> (`/tmp/cabol-bank09-indexed-redeemer-tail-blaster.log`). Do not
> promote redeemer-field extraction alone as Bank-09 closure; it is a
> useful branch-local normalization step, but the blocker remains the
> mapped-input CEK continuation/proof bridge.
> A follow-up productization attempt reintroduced the indexed-slot
> Bank-09 theorem shape and taught the generated theorem proof the
> scratch projection cleanup, indexed input-datum split, redeemer-field
> split, and `.prop` exposure. The fresh generated scaffold in
> `/tmp/cabol-bank09-productized-smoke` stayed nonrecursive and passed
> `CabolBlaster.Prepared` plus `CabolBlaster.Obligations` under
> `BLASTER_LAKE_PREP_CEK=1`, but the generated UPLC grew to 416,515
> bytes / 4,908 lines / 1,103 builtins and `CabolBlaster.Theorems`
> still timed out after the 600s target cap. Do not promote the indexed
> witness / generated proof-tail normalization as Bank-09 closure; it
> confirms the remaining blocker is still the mapped-input CEK
> continuation or a materially smaller branch-local proof bridge.
> A 2026-07-07 scratch mapper-boundary probe in
> `/tmp/cabol-bank09-indexed-turn/bank-09-twin-bank.blaster` showed the
> isolated V3 `txInfoInputsToListData [i1, i2, i3]` three-element proof is
> blocked by the private `go✝` introduced by the `Recursor.map` helper.
> Editing the generated CardanoLedgerApi dependency scratch-only to direct
> structural recursion makes `CabolBlaster.Bank09MapperProbe` build, but
> the full indexed theorem did not close quickly and a direct trace-only
> build still leaves two `cabolRunDataListOpResidual 9776` goals over
> `Contexts.txInfoInputsToListData`. Treat that mapper rewrite as
> boundary evidence only, not Bank-09 closure; the next Bank-09 work is
> still a full mapped-input CEK continuation bridge or a smaller
> branch-local proof bridge.
> A fresh 2026-07-07 current-stack Bank-09 strict replay in
> `/tmp/cabol-bank09-current-run/bank-09-twin-bank.blaster` rebuilt
> generated source, prep-CEK `Prepared`, and `Obligations` for the
> current nonrecursive 187,522-byte / 2,263-line / 317-builtin aggregate
> profile, then timed out only in `CabolBlaster.Theorems` after the full
> 1200s Lake cap. This confirms the aggregate source theorem is still
> past source Blasterization and preparation; the next useful Bank-09
> work remains the mapped-input CEK continuation or a materially smaller
> branch-local bridge, not another fresh full replay.
> A follow-up local proof-fastpath patch now sends nonempty
> `cabolRunDataListOpResidual` operation-2 branches through
> `cabolContinueValueSuccess`, matching the nil branch instead of leaving
> a raw `cabolContinueValue` state. The generated patch shape is covered
> by `make test-blaster-manifest-runner`, and the patched
> `Blaster.Optimize.Rewriting.OptimizeApp` module built in the preserved
> `/tmp/cabol-bank09-indexed-turn/bank-09-twin-bank.blaster` workspace.
> This did not close Bank-09: after stale theorem artifacts were removed,
> a clean direct `CabolBlaster.TheoremsIndexedTrace` rebuild still timed
> out under 420s with no fresh `.olean`, and direct
> `CabolBlaster.Optimize` still timed out under 180s. Keep Bank-09 open
> on a deeper mapped-input CEK continuation bridge.
> A fresh 2026-07-08 current-stack Bank-09 replay in
> `/tmp/cabol-bank09-next-bridge/bank-09-twin-bank.blaster` rebuilt
> generated source, prep-CEK `Prepared`, and `Obligations` for the same
> 187,522-byte / 2,263-line / 317-builtin nonrecursive profile, then
> timed out only in `CabolBlaster.Theorems` after the full 1200s Lake
> cap. The generated theorem remains compact at 277 lines. A trace-only
> `TheoremsPropTrace` scratch copy builds and exposes six `isSuccessful`
> branches, six `cabolRunDataListOpResidual 9776` goals over the V3
> `txInfoInputsToListData.go` mapper, no `txInfoOutputsToListData.go`
> residuals, twelve `UnMapData` occurrences, and the concrete output-list
> environment at `dbi_13`. Keep Bank-09 classified as mapped-input CEK
> continuation/proof-bridge work, not missing source Blasterization.
> A same-day scratch helper in
> `/tmp/cabol-bank09-next-bridge/bank-09-twin-bank.blaster` added a
> private mapped-TxInfo list-shape detector to
> `cabolRunDataListOpResidualSuccess?` so op-2 null checks over known
> nonempty `txInfoInputsToListData.go` spines can feed `Bool false`
> directly without materializing every `TxInInfo` as `Data`. The patched
> generated `Blaster.Optimize.Rewriting.OptimizeApp` compiled, but a
> pipefail-checked direct `CabolBlaster.Optimize` rebuild still timed out
> under the 300s shell cap with no `Optimize.olean`. A separate
> theorem-prelude `change` probe built as
> `CabolBlaster.TheoremsChangeTrace` and also left all six
> `cabolRunDataListOpResidual 9776` / V3 `txInfoInputsToListData.go`
> goals. Do not promote the private mapped-list op-2 shortcut or a
> definitional-equality theorem-prelude change alone; Bank-09 still needs
> a stronger branch-local proof or continuation bridge.
> A same-day explicit list-normalized trace in
> `/tmp/cabol-bank09-current-run/bank-09-twin-bank.blaster` guardedly
> unfolded the V3 input and V2 output mappers plus
> `cabolRunDataListOpResidual`; it builds and removes direct residual
> terms, leaving six `isSuccessful` branches, twelve
> `cabolContinueValue 9776` anchors, thirty `txInfo*ToListData` anchors,
> and twelve `UnMapData` occurrences in 23,094 lines. The matching
> normalized Blaster theorem still timed out under a 300s shell cap after
> replaying prep-CEK `Prepared`, with no
> `TheoremsListNormBlaster.olean`. Do not promote mapper/list
> normalization as Bank-09 closure; the remaining work is the prepared
> CEK/value continuation tail or a smaller branch-local proof.
> A fresh bank-10 post-witness run rebuilds `Prepared`, `Obligations`,
> and `Diagnostics`, but `Theorems` still times out after 300s; deeper
> scratch bounded-list splitting plus broad simplification also timed out.
> A later bank-10 source-pruning pass removed unused config
> reference-input, owner/inflated redeemer, dead reference-input bound,
> and mint value-map metadata and kept only the negative-balance exploit
> signal plus validator guard witnesses. A later source pass lowered the
> negative-balance output datum witness to `COUNT AT LEAST 1`; fresh
> `Prepared`, `Obligations`, and `Diagnostics` still build, while warmed
> `Theorems` still times out after 300s.
> A 2026-07-05 indexed-slot pass replaced the bank output lovelace,
> bank input lovelace, and negative second account output datum witnesses
> with concrete Bank-10 `OUTPUT 0`, `INPUT 0`, and `OUTPUT 2` predicates,
> while leaving the non-ADA account token totals aggregate. Fresh
> `/tmp/cabol-bank10-indexed-slot-proof/bank-10-transfer.blaster` builds
> `Prepared`, `Obligations`, and `Diagnostics`, and the generated theorem
> projects indexed lovelace and datum-field facts. Warmed direct
> `CabolBlaster.Optimize` from that workdir timed out after the full
> 1200s cap (`exit=124`) with no `Optimize.olean`, so Bank-10 remains
> generic optimizer/proof-shape scale, not missing indexed-slot source
> Blasterization.
> A later current-HEAD Bank-10 optimizer check rebuilt `Spec`,
> `Prepared`, and `Obligations`; the warm rerun replayed `Prepared`
> quickly but `CabolBlaster.Optimize` timed out under 180s, so treat
> Bank-10 as optimizer/proof-shape work rather than only final SMT
> search.
> A 2026-07-07 exact-one/unique-lovelace replay preserved
> `/tmp/cabol-bank10-after-unique-lovelace/bank-10-transfer.blaster`.
> The generated UPLC is nonrecursive at preparation level
> (`uplcTextBytes=121957`, `uplcTextLines=1487`,
> `uplcBuiltinCount=203`) and shows the current `cto_one2_*`
> exact-output-count lowering plus `sov_lov_one_*` unique-output
> lovelace lowering, with no `cto_eq_*` or `sov_lov_bound_*` names.
> The strict prep-CEK run rebuilt `Spec`, `Prepared`, and `Obligations`,
> then timed out in `CabolBlaster.Theorems` after 1200s with no
> `Theorems.olean`. Keep Bank-10 classified as theorem/proof-shape
> closure work after source-level Blasterization.
> A later traced Bank-10 optimizer run preserved
> `/tmp/cabol-bank10-opt-trace-next/bank-10-transfer.blaster`, rebuilt
> `Prepared` in 18s and `Obligations` in 24s, then timed out in direct
> `CabolBlaster.Optimize` after 600s with `BLASTER_LAKE_OPT_TRACE=1`.
> The final optimizer profile reached `progress@21640000` with about
> 4.0M function-property checks, 3.6M misses, and 2.0M opaque fallbacks.
> App-traversal and opaque-fallback samples are dominated by generic
> CEK/list heads (`List.cons`, `NonEmptyEnvironment`, `Data.Constr`,
> `CekMachine.Frame.LeftApplicationToTerm`) plus Cardano API repr
> matchers, so Bank-10 remains generic optimizer-scale work over the
> finite profile rather than missing source Blasterization.
> A later scratch-only Bank-10 inert-constructor-app fast path compiled in
> the local Blaster checkout, but direct `CabolBlaster.Optimize` still
> timed out after 600s. It reached app-traversal `event=24340000`, emitted
> 235 opaque-fallback samples, and stayed dominated by CEK
> `runSteps.match_1` reduce-match diagnostics, so do not promote broad
> constructor-app compaction as the Bank-10 fix.
> A later scratch-only Nat-literal match probe in the same preserved
> workspace patched direct constructor-pattern matching to let Lean Nat
> literals match `Nat.zero` / `Nat.succ` patterns. The patch compiled in
> `Blaster.Optimize.Rewriting.OptimizeMatch`, and a direct
> `CabolBlaster.Optimize` replay still timed out after 600s. The final
> profile reached about `progress@22382000`; the last complete point had
> `reduceMatch.hit=70882`, `reduceMatch.miss=0`,
> `reduceMatch.cacheHit=443125`, `appImplicit=13722562`, and
> `opaqueFallback=268976`. The narrow Nat-literal branch is now
> productized in `patch_match_fastpath()`, and a fresh
> `/tmp/cabol-bank02-natmatch` run rebuilt Bank-02 `Spec`/`Obligations`
> from a clean checkout; warmed `CabolBlaster.Optimize` still completes
> quickly in 3.9s with `Undetermined`. Keep the Nat matcher as useful
> local progress, but do not classify it as Bank-10 closure; the next
> pass should target CEK state/step residual traversal after direct match
> reduction.
> A later scratch CEK-step reducer in `OptimizeApp.lean` compiled and
> reduced obvious `CekMachine.step` / `ifBoundOtherwiseError` states, but a
> direct `CabolBlaster.Optimize` replay still timed out after 300s. The
> final profile reached `progress@16417000` with `reduceMatch.miss=0`,
> `appImplicit=11070029`, and `opaqueFallback=269628`. App traversal
> shifted to `CekMachine.step.match_3` as the clear top head while
> `ifBoundOtherwiseError` dropped out of the top heads, so do not promote
> the shallow CEK-step reducer as Bank-10 closure; the next pass needs a
> more principled `step.match_3` / builtin-return residual strategy.
> A later scratch early direct-match probe exposed a direct-only matcher
> reducer in `OptimizeMatch.lean` and called it from `Basic.lean` before
> implicit traversal walks large matcher alternatives. The touched Blaster
> modules compiled, but direct Bank-10 `CabolBlaster.Optimize` still timed
> out after 900s. The final profile reached `progress@38878000` with
> `reduceMatch.hit=274971`, `reduceMatch.miss=0`, `appImplicit=15204229`,
> and `opaqueFallback=1188218`; app traversal shifted from
> `step.match_3` dominance to `runSteps` / `runSteps.match_1` and CEK
> state traversal. Keep the early hook as useful local evidence, but the
> remaining Bank-10 blocker is broader `runSteps` / CEK-state residual
> strategy, not missing source Blasterization.
> A later scratch `runSteps` reducer plus early `Basic.lean` init-app hook
> compiled and reduced literal-fuel `runSteps` when the next `step` was
> syntactically reducible, but direct Bank-10 `CabolBlaster.Optimize` still
> timed out after 300s at `progress@11981000`. A follow-up CEK
> builtin-frame reducer covered `RightApplicationOfValue`,
> `LeftApplicationToValue`, `ForceFrame`, and known `ifArgV/Q`; it also
> compiled and still timed out after 300s, reaching `progress@12016000`
> with `reduceMatch.miss=0`, `appImplicit=4125937`, and
> `opaqueFallback=450348`. App traversal narrowed to `runSteps` 129,
> `runSteps.match_1` 54, `evalBuiltin.match_1` 31, `step.match_3` 28, and
> `ifArgVOtherwiseError.match_1` 13. Later direct `evalBuiltin` handling
> for concrete integer, `IfThenElse`, data/list/pair wrappers and
> unwrappers compiled, but warm Bank-10 `Optimize` still timed out after
> 300s at `progress@13035000`, with `evalBuiltin.match_1`,
> `evaluateBuiltinFunction.match_1`, `tryCatchSome`, and `Option.some`
> still sampled. An init-app known-case hook improved the 300s profile to
> `progress@14975000` but still timed out, and a bounded 16-step
> `runSteps` chunking probe regressed to `progress@13706000`. The next
> Bank-10 blocker is direct handling of the remaining `runSteps.match_1` /
> `step.match_3` CEK `State.Return` builtin-frame and list/data builtin
> wrapper residuals; direct `evalBuiltin` alone is not enough.
> A fresh 2026-07-04 Bank-10 optimizer trace in
> `/tmp/cabol-bank10-runstates-next` under the productized known-case hook
> first exhausted a cold 300s cap while still compiling shared optimizer
> dependencies, then timed out in warm direct `CabolBlaster.Optimize`
> under a 900s cap. The last complete profile line reached
> `progress@16276000`, with `init=5101178`, `appImplicit=4844642`,
> `appExplicit=4802654`, `funProp.miss=2719017`, and
> `opaqueFallback=1504433`. App traversal samples were led by
> `List.cons` (717), CEK `Environment.NonEmptyEnvironment` (250),
> `Data.Constr` (193), `Data.B/List/Map`, Nat arithmetic, `VCon`, and
> `Term.Const.Data`; opaque fallback samples were similarly led by
> `List.cons`, `<fvar>`, `Data.Constr`, CEK environment constructors,
> Nat arithmetic, and boolean/proposition heads. Keep the next Bank-10
> work on a principled structural CEK/Data traversal bridge rather than
> another direct `evalBuiltin`, bounded `runSteps`, or broad constructor
> compaction probe.
> A follow-up 2026-07-04 structural-cache trace probe extended the
> opt-in `BLASTER_LAKE_OPT_TRACE=1` runner patch with cache hit/miss/store
> counters for inert CEK/Data/List heads. The preserved workspace is
> `/tmp/cabol-bank10-struct-cache-probe`; the cold Make run compiled the
> patched Blaster optimizer modules before timing out in shared
> dependencies, and a warmed direct `CabolBlaster.Optimize` replay entered
> the Bank-10 target and timed out under a 900s shell cap. The last
> complete profile line in `cabol-opt-profile.log` reached
> `progress@13571000`, with `appImplicit=4036662`,
> `appExplicit=4000079`, `funProp.miss=2262368`,
> `opaqueFallback=1255744`, `structCache.inert=3522438`,
> `structCache.hit=1393415`, `structCache.miss=1064527`,
> `structCache.store=1064496`, and `structCache.skip=0`.
> `cabol-struct-cache.log` samples are led by `List.cons` (611),
> `Data.Constr` (241), CEK `Environment.NonEmptyEnvironment` (186),
> `List.nil` (118), `Data.B` (108), `Data.Map` (87), `VCon` (86),
> `Data.I` (83), and `Data.List` (73). The top sampled local miss/store
> spines report `assignedFVarArgs=false`, so the next Bank-10 reducer
> should be a hygiene-preserving local structural sharing/CEK-Data bridge,
> not another source Blasterization pass or a broad constructor compaction.
> A later 2026-07-04 return-frame fastpath probe in
> `/tmp/cabol-bank10-return-frame-next/bank-10-transfer.blaster` added a
> scratch `OptimizeApp.lean` recognizer for `runSteps` / CEK
> `State.Return` with a `RightApplicationOfValue (VBuiltin UnConstrData [])`
> frame over `VCon (Const.Data ...)`. The patched dependency modules
> compiled, but warm direct `CabolBlaster.Optimize` still timed out under
> a 900s shell cap. The trace did not show the recognizer firing: sampled
> logs contained no `UnConstrData`, `State.Return`, `CekMachine.runSteps`,
> `cabolReturnFrameSuccess`, or `cabolRunStepsReturnFrameSuccess`, and the
> lone `RightApplicationOfValue` sample was only a large `List.cons` CEK
> stack argument. The final profile reached `progress@12042000` with
> `funProp.miss=2004546`, `opaqueFallback=1115454`, and
> `structCache.miss=943838`. Do not retry that return-frame hook as the
> next Bank-10 fix; target repeated traversal of full `ScriptContext` /
> ledger serialization paths and large CEK stack frames instead.
> A 2026-07-15 productized CEK environment compaction pass narrows one of
> those traversal families but still does not close Bank-10. The generated
> runner now preserves only exact CEK environment constructor apps through
> `Basic.lean`; a fresh Bank-10 Nix replay built the patched optimizer stack
> plus `Spec`, `Prepared`, and `Obligations`, then timed out in
> `CabolBlaster.Theorems` under 180s. The reduce-match trace still has 338
> `runSteps.match_1` samples over literal fuel and concrete
> `State.Eval` / `State.Return` CEK tails. The next patch should be a
> fail-closed extension of the existing `isSuccessful` / `isHaltState`
> success-state model for exact `runSteps` / `step` shapes, not a broad
> standalone `ifBoundOtherwiseError` or generic app reducer.
> A same-workspace scratch of the shallow success-state version compiled
> `OptimizeApp` and `Basic`, but warmed `CabolBlaster.Theorems` still timed
> out under 180s with no `Theorems.olean` / `Optimize.olean`; the last
> profile reached `progress@37079000` and still sampled 343
> `runSteps.match_1` reductions. Do not promote that recognizer as-is; the
> remaining work is deeper builtin-frame/list-data CEK tail reduction or
> summarization. A follow-up exact `runSteps.match_1` reducer for
> `Halt`, `Error`, zero-fuel, and successor-fuel concrete
> `State.Eval` / `State.Return` cases, wired into early `Basic.lean`
> app/match decision points, rebuilt `OptimizeApp` and `Basic` but still
> timed out in `CabolBlaster.Theorems` after 240s with no
> `Theorems.olean` / `Optimize.olean`. Keep the next Bank-10 attempt on a
> deeper success-state/builtin-frame bridge rather than direct matcher
> reduction alone.
> A 2026-07-18 Step78 trace in
> `/tmp/cabol-bank10-step78-20260718/bank-10-transfer.blaster` narrowed
> the immediate Bank-10 handoff to a partial-builtin option wrapper over
> concrete `headList` followed by the fixed `State.Return` prefix ending
> in `EqualsData` and `LeftApplicationToTerm (Var "dbi_8")`. Theorem-local
> simplification can collapse the wrapper to
> `match 9733, State.Return ... with ...`
> (`/tmp/cabol-bank10-step78-except-pure-full-simp-trace-240-20260718.log`),
> but extra CEK unfolds and post-collapse `simp [step, evalBuiltin,
> evaluateBuiltinFunction]` still leave the same prefix
> (`/tmp/cabol-bank10-step78-after-option-postsimp-trace-240-20260718.log`).
> Do not retry standalone list/option simplification, higher run-step
> limits, or a one-off exact-prefix theorem as Bank-10 closure. The next
> useful Bank-10 helper must wire a guarded partial-builtin option
> normalizer into the generated state-head/success path and prove, by
> trace first, that the branch-local CEK/value-map scanner crosses the
> `EqualsData` / `dbi_8` continuation.
> A fresh Bank-09 replay with the same env-compaction support in
> `/private/tmp/cabol-bank09-env-runner-20260715/bank-09-twin-bank.blaster`
> also rebuilt `Spec`, prep-CEK `Prepared`, and `Obligations`, then timed
> out only in `CabolBlaster.Theorems` after 300s. It left no theorem/optimize
> `.olean` and still sampled `runSteps.match_1` 946 times in the reduce-match
> log, so the CEK environment guard is reusable support, not a Bank-09 or
> Bank-10 closure mechanism by itself.
> A 2026-07-05 `OptimizeStack` structural-cache bridge probe is also
> ruled out as the next Bank-10 fix. The strict all-direct-args-cached
> version compiled in the local Blaster patch stack and preserved
> `/tmp/cabol-bank10-struct-cache-fastpath`, but direct
> `CabolBlaster.Optimize` timed out after 900s at `progress@35225000`
> with only 15 `bulk-hit` events. A recursive constructor-tree variant
> that accepted cached args plus no-value fvars compiled in
> `/tmp/cabol-bank10-struct-cache-recursive`, but was stopped after
> entering `CabolBlaster.Optimize` because it had only 131 `bulk-hit`
> events by `progress@8864000` and added hot-path miss overhead. The
> experiment was not promoted to the runner. Keep Bank-10 focused on
> reducing repeated full `ScriptContext` / ledger serialization and large
> CEK stack traversal, not a generic constructor-cache bridge.
> A 2026-07-06 runner follow-up productized a narrow known TxInfo
> pair-data mapper reducer in the `BLASTER_LAKE_PROOF_FASTPATH` patch:
> V2/V3 `...ToListPairData` mapper applications now reduce concrete list
> spines to `List (Data × Data)` using the existing `IsData.toData`
> synthesis path, and the app/projection/case-simplification hooks try
> that reducer beside the existing `...ToListData` reducer. This compiled
> in a fresh real generated CTF-01 obligations smoke under
> `BLASTER_LAKE_PREP_CEK=1`, but it is not Bank-10 closure by itself;
> a fresh focused Bank-10 replay in
> `/tmp/cabol-bank10-pairdata-opt/bank-10-transfer.blaster` rebuilt
> `Spec`, `Prepared`, and `Obligations`, then timed out in
> `CabolBlaster.Optimize` after the full 1200s Lake cap with no
> `Optimize.olean`. The final traced profile reached
> `progress@48291000`, `funProp.miss=8150825`,
> `opaqueFallback=4447295`, and `structCache.miss=3830381`; hot samples
> were still CEK `Environment.NonEmptyEnvironment` /
> `LeftApplicationToTerm` traversal plus symbolic `ScriptContext` /
> `TxInfo` field serializers and V2/V3 pair-data mappers over TxInfo
> projections. Bank-10 remains optimizer/proof-shape scale until the full
> `ScriptContext` and CEK stack traversal is controlled.
> A 2026-07-08 scratch replay in
> `/tmp/cabol-bank10-current-codex/bank-10-transfer.blaster` applied the
> same private mapped-TxInfo op-2 null-list shortcut tested on Bank-09.
> The generated `Blaster.Optimize.Rewriting.OptimizeApp` module compiled,
> and `Spec`, prep-CEK `Prepared`, and `Obligations` replayed, but the
> pipefail-checked direct `CabolBlaster.Optimize` build still timed out
> under the 300s shell cap with no `Optimize.olean`. Do not promote the
> private mapped-list op-2 shortcut as a Bank-10 fix either; the blocker
> remains broader optimizer/proof-shape traversal below the native-asset
> and value-map continuation.
> A later theorem-side equality-simp scratch in
> `/tmp/cabol-bank10-valuemap-bridge-codex` also failed to close the
> current list-normalized theorem: adding `hSource7Eq` / `hSource9Eq`
> simplification before `blaster` still timed out after `Prepared`
> (`EXIT:124` under a warmed 60s cap, no `.olean`). Keep the next
> Bank-10 helper on the whole prepared CEK/native-asset value-map
> continuation, not another source-total equality bridge.
> A fresh current-run replay in
> `/tmp/cabol-bank10-current-prop-run/bank-10-transfer.blaster` then
> confirmed the latest op-2 proposition helper still leaves Bank-10 at a
> full 1200s `CabolBlaster.Theorems` timeout after `Spec`, `Prepared`,
> and `Obligations` build. A copied-workspace CaseScrutinee fastpath
> compiled (`/tmp/cabol-bank10-case-scrutinee-optapp.log`) but the
> warmed theorem replay also timed out after 1200s
> (`/tmp/cabol-bank10-case-scrutinee-theorems-1200.log`). Keep
> CaseScrutinee frame stepping as useful local evidence only, not a
> promoted Bank-10 fix.
> Add/Subtract CEK builtin stepping alone and combined with the
> CaseScrutinee step are likewise insufficient: both scratch workspaces
> compile `OptimizeApp`, but warmed theorem replays still hit `EXIT:124`
> after 1200s with no `.olean`
> (`/tmp/cabol-bank10-addinteger-theorems-1200.log`,
> `/tmp/cabol-bank10-case-add-theorems-1200.log`).
> A later bank-11 source-pruning pass removed proof-only config,
> victim-owner mirror, attacker-key mirror, and bank-continuation-lovelace
> assumptions plus matching unused metadata. A later source pass kept the
> exact account input/output counts but lowered the account datum-field
> witnesses to `COUNT AT LEAST 1`; fresh `Prepared`, `Obligations`, and
> `Diagnostics` still build for the nonrecursive profile, while warmed
> `Theorems` still times out after 300s. A later bank-input witness pass
> also lowered the Bank-11 bank input premise from exact `COUNT 1` to
> `COUNT AT LEAST 1`, matching the runtime `WS-BANK-INPUTS < 1` guard.
> Fresh `Prepared`, `Obligations`, and `Diagnostics` still build for the
> same nonrecursive 94,262-byte / 1,152-line / 181-builtin profile and
> 12-source-hypothesis / 250-line theorem, while warmed `Theorems` still
> times out after 300s.
> A 2026-07-03 Bank-11 scratch theorem probe added post-structural-split
> `try simp` over the current-redeemer, datum-field, signature, and
> account-balance-equation facts; it elaborated and replayed `Prepared`,
> but warmed `Theorems` still timed out under 180s. A warmed
> `CabolBlaster.Optimize` diagnostic on the same generated obligations
> also timed out under 120s. Do not promote post-split cheque/source
> simplification as a standalone Bank-11 fix.
> A later `/tmp/cabol-bank11-opt-trace` run enabled
> `BLASTER_LAKE_OPT_TRACE=1` and preserved optimizer diagnostics for the
> same nonrecursive 94,262-byte / 1,152-line / 181-builtin profile. The
> initial fresh run and first warmed direct replay spent their 600s caps
> finishing dependency/native builds; a third warmed direct
> `CabolBlaster.Optimize` replay built `Spec`, `Prepared`, and
> `Obligations`, then timed out in generated `Optimize`. Trace counters
> reached `progress@3886000`, with `opaqueFallback=316510`,
> `funProp.calls=649715`, and app traversal dominated by generic
> `List.cons`, `Nat.sub`, `Nat.add`, `Fin.mk`, `List.take/drop`, and
> `List.reverseAux`/`String` construction. At that checkpoint Bank-11 was
> grouped with the cheque optimizer-scale cluster; the fresh evidence
> pointed at generic Lean app traversal/opaque fallback, not missing
> source facts.
> A later `/private/tmp/cabol-bank11-witness-join` probe regenerated
> Bank-11 from scratch with `PREP_CEK=1`; `Spec`, `Prepared`,
> `Obligations`, and `Diagnostics` all built. A trace-only theorem copy
> showed the post-split state still has four broad branches (one/two
> inputs crossed with one/multiple outputs) and disjunctive
> datum-bearing input/output witnesses. A scratch theorem that copied
> and destructured `hSource7`, `hSource9`, and `hSource10` before the
> generated structural splits required `set_option maxHeartbeats 0` and
> still timed out under a 600s wall-time cap; a 30s `pipefail` rerun
> returned `exit=124`. Do not retry witness-copy destructuring or
> broad post-split source-witness joining as a standalone Bank-11 fix.
> A later Bank-11 input/output proof-shape probe added local
> bank/account script-hash disjointness, split the bank/account input
> contradiction, and cleared proof-only account-input datum plus
> attacker-payout witnesses before the output/final tail. It replayed
> `Prepared` and entered
> `CabolBlaster.TheoremsInputContradictionClearUnused`, but timed out
> under a 600s wall cap. A second selected-output probe in
> `CabolBlaster.TheoremsOutputSlot` drove the output side from the exact
> account-output count witness (`hSource8`) and only copied/destructured
> the account-output balance/owner datum witnesses (`hSource9`,
> `hSource10`) after output-list splitting; it also replayed `Prepared`
> and timed out under a 600s wall cap. Do not promote input-role
> contradiction, unused-source clearing, or selected account-output
> co-location alone as the Bank-11 fix.
> A fresh 2026-07-04 strict/prep-CEK Bank-11 recheck in
> `/tmp/cabol-bank11-current-proof/bank-11-cheques.blaster` rebuilt the
> same nonrecursive 94,262-byte / 1,152-line / 181-builtin profile through
> `Spec`, prep-CEK `Prepared`, and `Obligations`; strict
> `CabolBlaster.Theorems` timed out after the full 1200s Lake cap, and
> direct warmed `CabolBlaster.Optimize` timed out under a 900s shell cap
> with no `Optimize.olean`. At that checkpoint Bank-11 was
> optimizer/proof-shape scale after preparation and obligations, not
> missing source Blasterization or final-SMT-only work.
> A 2026-07-05 current-head Bank-11 rerun in
> `/tmp/cabol-bank11-current-head-proof/bank-11-cheques.blaster` exposed
> a generated-theorem bug before proof search: bounded tail splitting used
> unconditional `rename_i` / record destructuring for optional second and
> third input/output branches, producing `too many variable names
> provided` and `Unknown identifier` errors. The generator now guards
> bounded tail renames plus extra output record/address/datum
> destructuring. Replaying the patched theorem in
> `/tmp/cabol-bank11-guarded-tail-proof/bank-11-cheques.blaster` built
> `Prepared` and `Obligations`; `CabolBlaster.Theorems` no longer
> reported bad local names and instead reached a deterministic `whnf`
> heartbeat at the theorem proof state after 21s. At that checkpoint
> Bank-11 was proof-shape work, but the malformed generated theorem shape
> was closed.
> Follow-up scratch probes in the same preserved workspace confirm the
> Bank-11 blocker is structural branch scale before the final SMT tail.
> Replacing only the final `blaster` with `trace_state; admit` still hits
> the default 200k-heartbeat `whnf` limit before printing a trace. A
> tailored no-payout variant that removes the attacker-payout source fact
> from broad split-time `simp` calls and raises `maxHeartbeats` to
> 2,000,000 reaches `trace_state`, but emits roughly 49k lines of
> post-split goals and then times out checking the theorem body. Clearing
> path-presence valid-context guards before the structural split timed out
> under a 300s shell cap before any trace output. Do not promote final
> solver-budget tuning, single attacker-payout clearing, or early
> valid-context clearing as the next Bank-11 fix; the remaining work needs
> a materially smaller branch-local theorem layout or residual bridge.
> A later Bank-11 split-fact narrowing pass keeps the attacker-payout
> `cabolOutputAddressMatches` source fact out of script-info and bounded
> output-list split-time `simp` calls for the non-indexed multi-input /
> three-output address-payout shape, while leaving it in later
> record/datum/redeemer simplification. The patched workspace
> `/tmp/cabol-bank11-list-split-patched/bank-11-cheques.blaster` rebuilds
> `Prepared` and `Obligations`; the default strict theorem still hits the
> 200k-heartbeat `whnf` limit at theorem line 14. A scratch
> `CabolBlaster.TheoremsTrace` with `maxHeartbeats=2000000` and
> `trace_state; admit` builds successfully in 63s, emits 6,161 log lines,
> and leaves six residual `have x` goals, materially smaller than the
> earlier roughly 49k-line no-payout trace. A matching high-heartbeat
> strict scratch theorem timed out under a 300s shell cap, so Bank-11
> still needs a residual proof bridge or smaller final theorem, not just
> heartbeat headroom.
> A later redeemer split narrowing pass makes the repeated
> `redeemerField_n` destructuring simplify only field-index-relevant
> source/valid-context facts and projection definitions, while preserving
> the broad initial top-level redeemer simplification. The regenerated
> `/tmp/cabol-bank11-redeemer-narrow/bank-11-cheques.blaster` project
> rebuilds `Prepared` and `Obligations`; default strict
> `CabolBlaster.Theorems` still hits the 200k-heartbeat `whnf` limit at
> theorem line 14. The high-heartbeat `trace_state; admit` scratch build
> succeeds with six residual `have x` goals, but drops from 6,161 to
> 4,818 log lines and from 119 to 36 unused-simp warnings versus the
> prior split-fact trace. A high-heartbeat real theorem still timed out
> under a 300s shell cap, so at that checkpoint Bank-11 was
> residual-bridge/final-theorem work rather than missing source
> Blasterization.
> A later Bank-11 opaque-tail scratch broadened the Bank-02-style
> output-tail opacity to the cheque shape in
> `/tmp/cabol-bank11-opaque-tail-proof/bank-11-cheques.blaster`, omitting
> the output 2 attacker-payout projection and avoiding the earlier quick
> `whnf` heartbeat. Fresh `Spec`, `Prepared`, and `Obligations` built,
> but strict `CabolBlaster.Theorems` still timed out after the full 1200s
> Lake cap. Do not promote the broad cheque opaque-tail heuristic alone;
> Bank-11 still needs a materially smaller residual helper or theorem
> layout.
> A later Bank-11 final-goal `dsimp` scratch in
> `/tmp/cabol-bank11-redeemer-narrow/bank-11-cheques.blaster` added
> `dsimp` after unfolding the generated goal. The trace-only rerun
> removed the `have x := ctx` wrapper but still left six residual
> `isSuccessful` goals over the same 1/2 input by 1/2/3 output branches
> (4,646 log lines). A matching high-heartbeat strict theorem emitted
> only startup warnings under a 360s cap and left no
> `TheoremsHighHB.olean`. Do not promote final-goal `dsimp`; Bank-11
> still needs a prepared-residual/final theorem bridge.
> A later Bank-11 script-hash disjointness scratch in the same preserved
> workspace added `CabolBlaster.ScriptHashDisjointProbe`, proving that
> one `TxOut` cannot simultaneously match the fixed bank and account
> script hashes. Splicing that helper before first-input destructuring in
> `CabolBlaster.TheoremsDisjointTrace` closed the one-input contradiction
> branches and reduced the trace to three two-input `isSuccessful`
> residual goals over 2,662 lines (`/tmp/cabol-bank11-disjoint-trace.log`,
> down from six goals / 4,646 lines). The matching strict
> `CabolBlaster.TheoremsDisjoint` run still timed out under a 300s shell
> cap and left no `TheoremsDisjoint.olean`
> (`/tmp/cabol-bank11-disjoint-strict.log`). Treat this as a useful
> branch-reduction bridge, not Bank-11 closure.
> A later Bank-11 redeemer-tag bridge supersedes that open status. The
> theorem generator now pairs source-level current-redeemer tag facts with
> direct `ctx.scriptContextRedeemer` / `Data.Constr` valid-context guards,
> rewrites the source tag into those guards after the structural split, and
> gives generated theorem modules a 2,000,000-heartbeat budget. A fresh
> non-reused prep-CEK run in
> `/tmp/cabol-bank11-tag-conflict-proof2/bank-11-cheques.blaster` built
> `Prepared`, `Obligations`, `Theorems` (46s), and `Diagnostics`; the
> strict driver reported all targets complete. Bank-11 is now strict
> focused/Nix Blaster `Valid`.
> The same redeemer-tag bridge also closes Bank-12 and Bank-13 after fresh
> non-reused prep-CEK regeneration. Bank-12 built `Prepared`,
> `Obligations`, `Theorems` (54s), and `Diagnostics` in
> `/tmp/cabol-bank12-post-bank11-proof/bank-12-free-pass.blaster`; Bank-13
> built the same strict targets with `Theorems` in 284s in
> `/tmp/cabol-bank13-post-bank11-proof/bank-13-almost-there.blaster`.
> Both strict drivers reported all targets complete, so Bank-12 and
> Bank-13 are now strict focused/Nix Blaster `Valid`.
> A later bank-12 source-pruning pass removed proof-only config, owner
> mirror, and bank-continuation-lovelace assumptions plus matching unused
> metadata. A later source pass kept the exact account input/output
> counts but lowered the three account datum-field witnesses to
> `COUNT AT LEAST 1`; fresh `Prepared`, `Obligations`, and `Diagnostics`
> still build for the nonrecursive 95,551-byte / 1,167-line /
> 185-builtin profile, while warmed `Theorems` still times out after
> 300s. A later bank-input witness pass lowered the Bank-12 bank input
> premise from exact `COUNT 1` to `COUNT AT LEAST 1`, matching the
> runtime `WS-BANK-INPUTS < 1` guard. Fresh `Prepared`, `Obligations`,
> and `Diagnostics` still build with the same nonrecursive profile and
> 13-source-hypothesis / 254-line theorem, while warmed `Theorems` still
> times out after 300s.
> A later bank-12 hash-binding theorem probe simplified the owner-hash
> `EQ-BYTES(BLAKE2B-224(...), ...)` fact after structural splits and
> exposed that generated `Theorems.lean` used `equalsByteString` without
> opening `PlutusCore.ByteString`. The generator now emits the ByteString
> comparison open in `Theorems.lean`; regenerated Bank-12 theorem text
> confirms the open, and scratch theorem replay gets past name resolution
> but still times out under a 180s cap. At that checkpoint, Bank-12 stayed
> on proof-search/optimizer shape, not theorem-module well-formedness.
> A later current-HEAD Bank-12 recheck in
> `/tmp/cabol-bank12-next-proof` rebuilds `Spec`, `Prepared`, and
> `Obligations` for the same nonrecursive profile, but warmed
> `CabolBlaster.Optimize` times out under 180s. Scratch theorem edits
> that unfold script-address helpers and split datum cases expose
> concrete unequal bank/account script-hash equalities, but localized
> `simp_all` hits Lean's 200k-heartbeat `whnf` limit before Blaster.
> The theorem generator now promotes datum-case splits for bounded
> input/output hypotheses that use `cabolOutputInlineDatumEquals` or
> `cabolOutputInlineDatumFieldEquals`; a fresh
> `/tmp/cabol-bank12-datum-split-proof` regeneration confirms both
> `cases outputDatum` and `cases inputDatum`, but warmed
> `CabolBlaster.Theorems` still timed out under 180s. At that checkpoint,
> Bank-12 stayed optimizer/proof-shape scale work; do not reopen it as a
> missing ByteString open, missing datum split, or source Blasterization
> issue.
> A fresh 2026-07-04 strict recheck in
> `/tmp/cabol-bank12-current-proof/bank-12-free-pass.blaster` rebuilt
> `Spec`, `Prepared`, and `Obligations` for the same nonrecursive
> 95,551-byte / 1,167-line / 185-builtin profile. Strict
> `CabolBlaster.Theorems` still timed out after the full 1200s Lake cap,
> and direct warmed `CabolBlaster.Optimize` also timed out under a 900s
> shell cap with no `Optimize.olean`. At that checkpoint, Bank-12 stayed
> optimizer/proof-shape scale after preparation, unlike Bank-00/02 where
> only-Optimize finishes quickly.
> A later script-hash disjointness scratch in the same preserved
> workspace proved standalone bank/account script-hash non-overlap
> lemmas, but generated-theorem variants exposing the first input, then
> first plus second input disjointness facts still timed out under 300s
> and 120s respectively. Do not promote that disjointness bridge alone; at
> that checkpoint Bank-12 still needed a broader theorem-shape or
> residual-proof bridge.
> A later branch-local contradiction scratch copied `Theorems.lean` to
> `TheoremsInputContradiction.lean`, closed the one-input branch where
> `hSource5` and `hSource6` force the same input to be both bank and
> account, and closed the two-input same-position bank/account cases
> before any output splitting. The full scratch theorem still timed out
> under a 300s wall cap (`exit=124`). A trace-only checkpoint immediately
> after the input contradiction split printed
> `after input contradiction split` and exited cleanly with `exit=0`,
> so the input split itself is cheap; the residual blocker is later
> output/final proof-search scale. Do not retry early input
> contradiction alone as Bank-12 closure.
> A later payout-hypothesis clearing scratch kept that input split and
> cleared the attacker-output/lovelace premise `hSource11` before output
> splitting, because the validator body does not read the attacker
> address. It replayed `Prepared` and entered
> `CabolBlaster.TheoremsInputContradictionClearPayout`, but still timed
> out under a 600s wall cap (`exit=124`). Do not promote payout
> relevance clearing alone; at that checkpoint Bank-12 still needed a
> broader output/final theorem-shape or residual-proof bridge.
> A later output-witness co-location scratch kept the input contradiction
> split, copied/destructured the exact account-output count witness
> (`hSource8`) plus account-output balance/owner datum witnesses
> (`hSource9`, `hSource10`) after output-list splitting, and left the
> attacker-payout premise intact. It replayed `Prepared` and entered
> `CabolBlaster.TheoremsOutputCoLocate`, but still timed out under a 600s
> wall cap (`exit=124`). Do not promote output witness co-location alone
> as Bank-12 closure.
> A later bank-13 source-pruning pass removed proof-only config, owner
> mirror, and bank-continuation-lovelace assumptions plus matching unused
> metadata while preserving the valid-cheque-id before/after witnesses.
> A later source pass kept the exact account input/output counts but
> lowered all five account datum-field witnesses to `COUNT AT LEAST 1`;
> fresh `Prepared`, `Obligations`, and `Diagnostics` still build for the
> nonrecursive 136,161-byte / 1,654-line / 245-builtin profile, while
> warmed `Theorems` still times out after 300s. A later bank-input
> witness pass lowered the Bank-13 bank input premise from exact
> `COUNT 1` to `COUNT AT LEAST 1`, matching the runtime
> `WS-BANK-INPUTS < 1` guard. Fresh `Prepared`, `Obligations`, and
> `Diagnostics` still build with the same nonrecursive profile and
> 16-source-hypothesis / 278-line theorem, while warmed `Theorems` still
> times out after 300s.
> A 2026-07-05 indexed-slot pass then rewrote the cheque cluster's
> bank input, account input datum-field, account continuation datum-field,
> and attacker-payout witnesses to concrete `INPUT 0`, `INPUT 1`,
> `OUTPUT 0`, and `OUTPUT 2` predicates while keeping exact account
> input/output counts aggregate. Fresh
> `/tmp/cabol-bank11-13-indexed-slot-proof` generated projects build
> `Prepared`, `Obligations`, and `Diagnostics` for Bank-11, Bank-12, and
> Bank-13 under `BLASTER_LAKE_PREP_CEK=1`, and the generated theorem
> modules project indexed input, datum-field, and output/payout facts.
> This removes the remaining cheque source-witness co-location cleanup. At
> that 2026-07-05 checkpoint, Bank-11/12/13 still stayed on
> optimizer/proof-shape scale under the prior strict proof evidence, not
> missing indexed source Blasterization.
> A later Bank-13 regeneration confirmed the theorem-module ByteString
> comparison open is now present next to the `equalsByteString`
> owner-hash hypothesis. A warm 180s theorem rerun built `Spec` and
> `Obligations`, then timed out in `Theorems`; at that checkpoint the
> Bank-13 blocker was proof-search/optimizer shape, not theorem-module
> well-formedness.
> A follow-up Bank-13 scratch theorem added post-address-split `try simp`
> over the current-redeemer, signature, balance-equation, owner-hash
> binding, and matching valid-context facts; it elaborated but still
> timed out in warmed `Theorems` under 180s, so do not promote that
> simplification as a standalone fix.
> A later current-HEAD Bank-13 recheck in
> `/tmp/cabol-bank13-next-proof` rebuilds `Spec`, `Prepared`, and
> `Obligations` for the same nonrecursive 136,161-byte / 1,654-line /
> 245-builtin profile, but warmed `CabolBlaster.Optimize` times out under
> 180s. At that checkpoint, Bank-13 stayed grouped with cheque
> optimizer/proof-shape scale work, not ByteString import cleanup or
> missing source Blasterization.
> A fresh 2026-07-04 strict/prep-CEK Bank-13 recheck in
> `/tmp/cabol-bank13-current-proof/bank-13-almost-there.blaster` rebuilt
> the same profile through `Spec`, `Prepared`, and `Obligations`; strict
> `CabolBlaster.Theorems` failed with a deterministic `whnf` heartbeat
> timeout at `CabolBlaster/Theorems.lean:14`, and direct warmed
> `CabolBlaster.Optimize` timed out under a 900s shell cap with no
> `Optimize.olean`. At that checkpoint, Bank-13 stayed on
> optimizer/proof-shape scale after preparation, not generated source or
> theorem-module import cleanup.
> A later input-disjointness theorem probe in the same workspace closes
> the one-input and same-position two-input bank/account script-hash
> contradiction branches; a trace checkpoint exits with `exit=0`, but
> the full theorem still times out under 300s (`exit=124`), so do not
> promote this early input contradiction as standalone Bank-13 closure.
> A follow-up prune-unused scratch kept that input split and cleared the
> account-input datum witnesses plus attacker-output/lovelace premise
> before output splitting; it replayed `Prepared` and entered
> `CabolBlaster.TheoremsInputContradictionPruneUnused`, but still timed
> out under a 600s wall cap (`exit=124`). Do not promote relevance
> pruning alone; at that checkpoint Bank-13 still needed a broader
> output/final theorem-shape or optimizer residual bridge.
> A later output-witness co-location scratch kept the input split, copied
> and destructured the exact account-output count witness (`hSource10`)
> plus account-output balance, owner, and valid-cheque-id-after datum
> witnesses (`hSource11`..`hSource13`) after output-list splitting, and
> left the attacker-payout premise intact. It replayed `Prepared` and
> entered `CabolBlaster.TheoremsOutputCoLocate`, but still timed out under
> a 600s wall cap (`exit=124`). Do not promote output witness
> co-location alone as Bank-13 closure.
> That is not a known CABOL UPLC correctness gap.
>
> Previous
> 2026-06-27 fixture follow-up: the fused
> `COMPUTE ...` / `IF computed < ... REJECT` polarity bug is
> **RESOLVED** with focused CPS and `pluc` regression coverage.)
>
> Previous baseline: 2026-06-17 (deep code audit + remediation. All audit
> correctness findings AUDIT-C1/C2/C3/C5 are now **RESOLVED** — see
> "## Code Audit (2026-06-17)". The two pre-audit LOW items are also
> closed: GAP-L10B verified already-resolved, DEBT-D2 implemented as an
> explicit desugaring stage. GAPS.md now has no open items.)



> **2026-07-29 PropSpec:** `bank04_residual_after_nullList` proven: under model,
> residual = `isSuccessful (runSteps (Return stack (Bool false)) 9789)`. Next:
> CEK-continue the residual stack under model to close `bank04_prop_spec`.

> **2026-07-29 PropSpec step:** Under bank04_model, residual definitionally
> reduces to `cabolContinueValue 9789 stack (VCon false)` (outer nullList
> rewrite; compiles without sorry). Remaining: CEK continue of the residual
> stack (~113 frames) to prove isSuccessful.
## Severity Levels

- **CRITICAL** — Produces incorrect UPLC; will fail on-chain
- **HIGH** — Feature compiles but behavior is wrong or incomplete
- **MEDIUM** — Missing feature or quality issue
- **LOW** — Improvement opportunity

## Snapshot

All previously identified CRITICAL and HIGH gaps are resolved.
A subset of MEDIUM/LOW items remain — see below. The
COMPUTE direct-assignment unwrap bug surfaced in QW3 was
**resolved at root** (commit `830e47d`); the bonding-curve
"nested arithmetic parser limit" turned out **not to exist**
on investigation (commit `42103e4`) and was a memory artifact.

The 2026-06-17 audit's correctness findings (AUDIT-C1/C2/C3/C5) are
**RESOLVED** (see the audit section below). The two pre-audit LOW items
are also closed:

  - **LOW — GAP-L10B — RESOLVED (verified already-handled).** The
    residual was stated as "multiple uses of the same identifier inside
    one statement still collapse to the statement loc." On
    investigation this no longer holds: intra-statement multiplicity
    only arises in arithmetic and conditions, and `collect_arith_locs`
    already attaches each operand its own `arith_expr` node loc, which
    the source-map use-site queues dequeue per-occurrence. Verified by
    compiling `COMPUTE X = A + A` with `--source-map`: the two `A`
    operands map to distinct columns (14:23 and 14:27), not a single
    collapsed loc. The only unhandled positions are bare-operand
    statements (e.g. single-operand DISPLAY) where the AST carries no
    per-operand loc — but those have no multiplicity, so there is
    nothing to distinguish. No code change required.
  - **LOW — DEBT-D2 — RESOLVED (desugaring stage implemented).** Added
    `src/cps/desugar.ml`, an explicit AST→AST stage wired into
    `transform_program` (the single chokepoint all compile paths
    share), closing the "no desugaring stage exists" gap. It rewrites
    conditions to negation-normal form (push `NOT` to atoms via De
    Morgan + comparison-operator negation; fold double negations and
    negated boolean literals). Behavior- and loc-preserving; verified
    by the property suite and by pluc accept/reject on the only two
    contracts it rewrites (`hello_validator`, `hello_pluts`). Further
    lowerings can migrate into this stage incrementally.

No CRITICAL/HIGH/MEDIUM items remain open.

The 2026-08-21 six-agent adversarial review surfaced eight systemic
cross-FE issues (S1–S8) that had no prior GAP entries; all are RESOLVED
on branch `fix/adv0821` (2026-08-21/22) — see the dated
"adversarial-review findings S1–S8 — RESOLVED" section at the top of this
file for per-finding resolutions and commit pointers, and the ADV-* rows
in the Resolved Gaps summary.

Recently shipped (was MEDIUM):

  - **CPS fused COMPUTE reject guard polarity.** Shipped 2026-06-27
    after the CTF-06 native fixture showed valid minimum-tip updates
    rejecting and invalid equal-value updates accepting. The
    `try_reject_guard_fusion` lowering now places `TError` on the
    true/reject branch for `COMPUTE ...` followed by
    `IF computed < ... REJECT`. `compute_reject_guard_test.cabol`
    covers the regression in CPS, positive/negative `pluc`, and O3
    correctness.
  - **EXT2 threshold-sig helper CALL.** Shipped as
    `CALL "count-signatures-in" USING present signer ... RETURNING n`.
    `multisig_rotation` uses it, and
    `count_signatures_in_test.cabol` covers the focused behavior.
  - **Map iteration / Map lookup.** Shipped in commits 015042d,
    3d1fa94, 6b92777 as the MAP-OF declaration family plus
    PERFORM VARYING K, V IN MAP iteration. Conway treasury
    proposer demo lands the end-to-end story.
  - **Constr pattern match.** Shipped as EVALUATE MATCHING WHEN
    CONSTR N (binds) in commit ac674a9.
  - **Parser conflict audit.** Current Menhir output has 3
    shift/reduce states and 6 reduce/reduce states (162 total
    reduce/reduce conflicts), documented in `docs/PARSER-CONFLICTS.md`.

---

## Code Audit (2026-06-17)

Whole-codebase audit + remediation. Build clean, all dune tests
green, no `Obj.magic`, counter-reset complete across CLI+LSP.
Correctness findings below are **RESOLVED**; structural / dead-code /
maintainability findings are in `DEBT.md` (AUDIT-C4 resolved;
AUDIT-D1/D2/M1/M2/M3 open).

Validation after remediation: `dune build @runtest` green
(determinism / O1-O3 optimized-compilation determinism / totality), and
the pluc accept/reject integration went 621→**622** passed with the same 62
pre-existing "Expected bytestring constant" failures (a separate
pluc-side issue, unaffected) — i.e. no regressions, +1 for the new
`evaluate_fallthrough_test`.

### AUDIT-C1 (HIGH) — non-`TRUE` `EVALUATE` only honoured its first Condition/Range clause — **RESOLVED**

The value-`EVALUATE` lowering encoded each WHEN clause as a `TCase`
arm. Condition and RangeCond arms were `PWildcard` arms guarded by an
inner `IF` — but a `PWildcard` arm always "matches" in the `TCase`
codegen, so the **first** such arm was terminal and every later WHEN
clause (and WHEN OTHER) was dead. Confirmed empirically:
`evaluate_range_test` kept only the first of three ranges at O3 (the
others were folded away as dead `IfThenElse true` else-branches).
The separately-flagged `ValueCond(OpIdentifier)` → always-true `PVar`
path turned out to be **unreachable** — the parser routes a bare
identifier WHEN to `Condition(CondIdentifier)`, not
`ValueCond(OpIdentifier)` — so that branch was dead code.

**Fix:** `transform_evaluate.ml` now desugars the whole non-`TRUE`
`EVALUATE` into a fall-through `if`-chain, synthesizing
`<subject> <cmp> <object>` conditions and delegating to
`transform_condition` (reusing its integer/bytestring/TxOutRef
dispatch, LINKAGE unwrap, Bool short-circuit, and `CondAnd` for
ranges). Every clause now falls through to the next on no-match.
`TCase` is no longer produced from any source construct.
Regression: `test/contracts/evaluate_fallthrough_test.cabol` +
pluc case 26b (SUBJECT=15 must hit the second range and reject).

### AUDIT-C2 (MEDIUM) — strictness-changing optimizations on partial builtins — **RESOLVED**

The O2/O3 passes moved partial builtins (`UnIData`, `UnConstrData`,
`headList`/`tailList`, `divideInteger`, …) across thunk boundaries
with no totality guard, which could convert an unconditional abort
into a conditional one (or vice versa).

**Fix:** added a conservative `is_total` predicate (no `Error`, no
possibly-failing builtin — `builtin_may_fail`) in both
`uplc/optimize.ml` and `uplc/cse.ml`, and gated:
- `float_lets_inward` — only floats a binding into a `Delay`'d branch
  when the argument `is_total`.
- `beta_reduce` — only inlines a non-total argument when at least one
  use is strict (`occurs_strict`, i.e. always evaluated), so the
  evaluation stays unconditional.
- `apply_cse` — a non-total candidate is only hoisted to the
  outermost scope when it already occurs on the program **spine**
  (`spine_norms`: positions reached through strict constructors after
  stripping the leading parameter lambdas), so hoisting never adds an
  abort. This preserves the primary CSE benefit (ScriptContext access
  chains, which sit on the spine). O3 size cost is small (e.g.
  `arithmetic_proper` 1879→2061 bytes).

### AUDIT-C3 (MEDIUM) — capture-unsafe substitution in both optimizer stages — **RESOLVED**

`cps/optimize.ml:substitute` and `uplc/optimize.ml:uplc_subst` are
naive (non-alpha-renaming) substitutions.

**Fix:** added free-variable + binder analysis and a capture guard to
both stages (`substitution_is_safe` / `subst_is_safe`,
`cont_inline_is_safe`). Every value-substitution, single-use inline,
and continuation-inline site is now gated: substitution proceeds only
when no binder in the target scope collides with a free variable of
the replacement; otherwise the binding is kept intact. No new
counters → determinism preserved (verified by the property suite).

### AUDIT-C5 (LOW) — `EVALUATE x WHEN TRUE/FALSE` Bool-comparison placeholder — **RESOLVED**

The buggy path was the `TCase` codegen's `VBool → EqualsByteString`
placeholder. With AUDIT-C1's rewrite, value-`EVALUATE` no longer
emits `TCase`; Bool-literal WHEN objects now route through
`transform_condition`'s Bool-literal short-circuit (`X iff true`),
which is correct. The `TCase` Bool placeholder is now unreachable
(`TCase` is vestigial — see DEBT AUDIT-D1).

---

## CRITICAL — Correctness Issues

All previously identified CRITICAL gaps (C1–C4) are **RESOLVED**.

---

## HIGH — Behavioral Issues

All previously identified HIGH gaps (H1–H9) are **RESOLVED** as of 2026-05-14.

### GAP-H7: LINKAGE Positional Field Mapping for V3 Context (Resolved)

Multi-level hierarchical codegen chains UnConstrData destructuring
at each FIELD-INDEX group level. For `SCR-MINTED-QUANTITY(1)` within
`SCR-MINTED-VALUE FIELD-INDEX MINT`:
1. Group access: UnConstrData → SndPair → TailList^4 → HeadList (MINT)
2. Array index: HeadList (COBOL 1-based → 0-based)
3. Sub-field destructure: per Map-vs-Constr classification (GAP-N1).

### GAP-H8: INSPECT TALLYING Type Mismatch for TxInInfo (Resolved)

`InspectIdentifier` now uses `PEqualsData` (not the integer-only
`PEq`), projects field 0 of each `TxInInfo` head when `for_what` is a
SELECT UTXO-REFERENCE binding, and extracts the iterated list via
`with_iter_list` when the target carries a FIELD-INDEX clause. Fixing
this exposed three latent bugs (sequence preservation, loop
accumulator threading for LINKAGE-bound mutables, bytestring hex
rendering) which were resolved alongside.

### GAP-H9: Array Element Assignment (Resolved)

`ListUpdate.update_at_index` builds a fresh list via `headList` /
`tailList` / `mkCons` chains and binds it to the array's name for
`MOVE value TO arr(N)` plus the corresponding ADD / SUBTRACT forms.
The dynamic-index counterpart emits a fix-combinator that walks the
list with a counter, swapping the target element when the counter
reaches zero. Both static and dynamic writes round-trip end-to-end at
O1 and O3.

---

## MEDIUM — Missing Features

### GAP-M9: Named V3 TxInfo Field Access (Resolved)

Resolved by FIELD-INDEX clause. LINKAGE sub-fields specify their
txInfo field position by name (`FIELD-INDEX MINT`) or integer
(`FIELD-INDEX 4`). Names resolve at parse time via
`Plutus_v3.txinfo_field_of_name`.

### GAP-M11: LENGTH-OF operator (Resolved 2026-05-19)

Added `LENGTH OF <id>` (and the equivalent `LENGTH-OF <id>` single-
token form) as an arithmetic-expression atom. The operator lowers
via `Transform_v3_helpers.with_iter_list` + `PListLength`:

- For a FIELD-INDEX'd OCCURS group (e.g. `05 INPUTS FIELD-INDEX
  INPUTS OCCURS 10 TIMES.`) the lowering navigates into
  `txInfo.<idx>`, UnListData's it, then applies `PListLength`.
- For a non-FIELD-INDEX'd identifier the lowering falls back to
  `lookup_var` and applies `PListLength` directly.

Result is wrapped in an identity-cont so the CPS IR stays closed
under the cont-binding invariant. Test: `test/contracts/length_of_test`;
two GAP-L9 contracts unblocked (`plutarch/stake_validator` counts
inputs, `scalus/preimage_validator` counts signatories).

The V3-field helpers (`bind_primop`, `extract_txinfo_field`,
`find_field_index`, `with_iter_list`, etc.) moved from
`transform_validate.ml` to a new `transform_v3_helpers.ml` module
to break the import cycle that would otherwise prevent
`transform_expr.transform_arith_expr` from calling them.

### GAP-M10: SELECT SCRIPT-HASH (Resolved)

`SelectScript` binds the named identifier to a Data ByteString
(`B hash_bytes`) via `PBData`, mirroring `SelectUtxo`. The bound
value is directly comparable via `PEqualsData` against script hashes
pulled from `TxInInfo.outputs` / reference scripts. Tested via
`test/contracts/select_script_hash.cabol`.

---

## LOW — Quality Issues

### GAP-L3: No Property-Based Testing (Resolved 2026-05-19)

QCheck was already in flake.nix (the cross-language equivalence
suite imported it 2026-02). Added a dedicated property suite at
`test/property/test_compiler_properties.ml` that drives QCheck
over the existing `test/contracts/` corpus with three properties:

- **determinism** — `compile(x)` produces byte-for-byte identical
  UPLC across two consecutive runs. Catches mutable-state leaks
  (Hashtbl iteration ordering, fresh-var counters that fail to
  reset, etc.).
- **optimized-compilation determinism** — Compiling from the same source
  at O1 / O2 / O3 twice in a row matches the single-shot output. Catches
  nondeterministic optimized output; this is not a true optimized-term
  reoptimization fixpoint check.
- **totality** — every corpus contract reaches the end of the
  compilation pipeline at O1 without exception. Tripwire against
  global-state bugs the determinism property would notice first.

The suite runs via `dune build @runtest` (one entry: 5 OUnit
cases, each with 60–100 QCheck iterations). All pass on the
current 48-contract corpus.

### GAP-L6: Test Coverage Gaps (Partially Resolved)

Added since 2026-05-13:
- `string_unstring_test.cabol` — STRING DELIMITED BY SIZE + UNSTRING
  DELIMITED BY (runtime-passing).
- `perform_thru_test.cabol` — PERFORM ... THRU with shared accumulator.
- `move_corresponding_test.cabol` — MOVE CORRESPONDING across WS
  groups with overlapping subordinate names.
- `array_assign_test.cabol`, `array_assign_dynamic_test.cabol` —
  static and dynamic-index array writes + reads.
- `search_test.cabol`, `search_all_test.cabol` — SEARCH WHEN over an
  OCCURS table.
- `inspect_all_test.cabol` — INSPECT TALLYING FOR ALL.
- `inspect_replacing_test.cabol` — INSPECT REPLACING ALL with output
  verification.
- `call_test.cabol` — CALL "sha256" determinism check.
- `bytestring_eq_test.cabol` — bytestring equality dispatch.
- `assert_test.cabol` — ASSERT OUTPUT N HAS-DATUM (parse-only;
  fabricating a runtime ScriptContext for V3 assertions is its own
  scope).

**Resolved 2026-05-19.** All four ASSERT variants now have
runtime coverage through hand-crafted V3 ScriptContext fixtures:

- `assert_test.cabol` — `ASSERT OUTPUT N HAS-DATUM <id>` (was the
  existing one).
- `assert_matches_test.cabol` — `ASSERT OUTPUT N MATCHES <id>`.
- `assert_has_value_test.cabol` — `ASSERT OUTPUT N HAS-VALUE <id>`.
- `assert_minted_value_test.cabol` — `ASSERT MINTED-VALUE IS <id>`.

Each contract uses `D-REDEEMER` (a LINKAGE level-01 record) as the
expected-value source, letting the pluc fixture provide matching
and non-matching shapes through a redeemer override added to
`build_spending_ctx`. This required a fix in `lift_identifier_to_data`:
LINKAGE level-01 record names are now recognised as already-Data
sources, so `MATCHES D-REDEEMER` no longer tries to wrap the
redeemer Data through `PIData` and crash with "Type mismatch:
Expected integer".

All variants accept + reject at both O1 and O3 — pluc-integration
runs went from 28/28 to 34/34.

### GAP-L10: Source Maps Resolve Variables To Declaration, Not Use Site (Resolved for repeated statement uses)

**Resolved 2026-06-04: repeated source-level use-site queues.**
`Span_final_complete.generate_complete` now receives the split
procedure-division `use_locs` list in addition to the flattened
`loc_map`. For source-level `Var` spans, the printer advances a
per-name use-location queue, so the same identifier used in multiple
statements no longer resolves to whichever entry `List.assoc_opt`
found first forever. Declaration fallback remains for binder and
structural spans.

The remaining precision opportunity is narrower: multiple uses of
the same identifier inside one source statement can still collapse
to that statement-level loc. Fixing that cleanly would require
attaching locations directly to CPS `TVar` nodes or carrying operand
locations through codegen. That is now tracked as GAP-L10B and is
not blocking current source-map use.

**Resolved 2026-05-19: extended `collect_stmt_locs`.** The
`add_locations_enhanced` use-site collector previously covered only
COMPUTE / MOVE / IF / EVALUATE / PERFORM / DISPLAY / GOBACK. Every
other statement kind (ADD, SUBTRACT, INSPECT, INSPECT REPLACING,
VALIDATE, ASSERT, STRING, UNSTRING, SET, SEARCH, CALL) fell through
the catch-all `_ -> acc` and left identifier references attributing
to their level-01 declaration. Added explicit branches for every
remaining statement variant so identifiers referenced in those
positions get a use-site loc. Source-map shift across the golden
corpus: 12 maps updated, no UPLC change, no semantic regression.

Concrete example: `EXPIRY` referenced in `VALIDATE TIME-RANGE IS
BEFORE EXPIRY.` now maps to that VALIDATE statement (line 22:11
in `time_validation_test.cabol`) instead of the WS declaration.

**Resolved 2026-05-17 for source-level identifiers referenced
inside procedure-division statements.** The fix added a
provenance tag (`loc_kind = LocDecl | LocUseSite | LocStructural`)
to every span, populated from a split decl/use loc map and the
`fresh_var_locs` side-table. `propagate_locations` now promotes a
`LocUseSite` descendant over a `LocDecl` ancestor — turning
"every use of `TOTAL-PRICE` points at the level-05 decl" into
"the use in `IF PAYMENT IS LESS THAN TOTAL-PRICE` points at line
25 col 35". For `test/contracts/arithmetic_proper.cabol`, 189
segments shifted from declaration lines to actual use sites
across the regenerated golden.

**V3-preamble bindings now attribute to the entry paragraph
(Resolved 2026-05-18).** LINKAGE level-01 names (`FORTUNA-DATUM`,
`FORTUNA-REDEEMER`) that only the auto-generated preamble
destructures used to keep their level-01 declaration loc as the
fallback. `Transform.transform_program` now wraps
`generate_v3_preamble` in `with_stmt_loc preamble_loc` (where
`preamble_loc` is the entry paragraph header) AND directly
registers each linkage param name in `Transform_utils.fresh_var_locs`
at the same position. The source-map layer then tags those
Variable spans as `LocUseSite` at the entry paragraph, and
propagation prefers them over the LocDecl ancestors.

For the fortuna contract this collapses three anchors (lines 1,
21, 27) to two (lines 1, 36), with 258 segments now pointing at
`VALIDATE-MINING.` (the entry paragraph header) instead of the
LINKAGE record declarations. For arithmetic_proper, 116 segments
migrated from `CALCULATION-DATUM` / `CALCULATION-REDEEMER` decl
lines to `MAIN-LOGIC.`.

(Original analysis — kept for context.)

Today `span_final_complete.pp_term` resolves the source location of
a UPLC `Var (Name s)` by looking `s` up in `ctx.loc_map` — a
flat `(string * loc) list` indexed by name. The entry for every
ordinary identifier comes from its DECLARATION (data-description
entry or paragraph header). Consequence: every occurrence of
`FORTUNA-REDEEMER` in the procedure division — and there can be
many — maps to the same line/col, namely the level-01 declaration.
"Jump to source" from any UPLC token lands on the declaration, not
the using statement.

The 2026-05-15 fix moved the column from 7 (start of `01`) to the
start of the IDENTIFIER, which is the most useful single point if
you only have one location per name. But the underlying limitation
— one location per name, not per occurrence — remains.

**Target behavior.** Every CPS reference site (`TVar`, `TPrimApp`
operand, paragraph call, etc.) carries the source location of the
*using* statement, threaded into the UPLC term so codegen attaches
that loc to the corresponding `Var` / `Apply` span rather than
looking up by name.

**Fix sketch.** Two layers:

1. **CPS-side**: `add_locations_enhanced.ml` collects use-site locs
   in `collect_stmt_locs` (e.g. `(id, stmt.loc) :: acc`), but those
   entries duplicate the same key with different values — and the
   downstream `find_loc` is `List.assoc_opt` which returns the
   first match. So the use-site locs are *present* in the loc_map
   but masked by declaration locs that get prepended later.
   Either (a) attach loc directly to CPS variable nodes
   (`TVar of name * loc`) so codegen reads from the term, not a
   name table, or (b) change `find_loc` semantics so use-sites
   are looked up by `(name, occurrence_index)` not by `name`.

2. **UPLC-side**: `span_final_complete.pp_term` for `Var` reads
   from the term's attached loc (option a) or from a richer index
   (option b). Today it always calls `find_loc ctx s`.

Option (a) is the cleaner refactor — locs become first-class on
CPS terms — but touches every CPS construction site. Option (b)
is smaller but feels like patching around the real issue.

**Cost.** Medium. Maybe 1–2 days of focused work plus a sourcemap
golden refresh (which will be churn-heavy — every contract's map
will gain genuine use-site lines). Pluc integration unaffected.

### GAP-L9: Example Contracts Fail To Compile (Partially Resolved)

**Resolved 2026-05-19.** 0 of 46 example contracts fail. Six legacy
top-level orphans were modernized in-place; the remaining two
(`plutarch/stake_validator`, `scalus/preimage_validator`) used
`INSPECT FOR ALL <occurs-leaf>` semantics that don't exist in CABOL,
and have been rewritten to use the new `LENGTH OF <field-indexed-id>`
operator instead (see "LENGTH-OF" entry below).

---

#### Historical bucket (pre-2026-05-19 narrative)

Of the 46 `.cabol` files under `examples/`, 13 originally failed to
compile. The failures split into two buckets:

**Parser gaps (9 contracts).** Each hits a Syntax error on a single
line and never reaches CPS:

| File | Line | Construct |
|------|-----:|-----------|
| `examples/aiken/multisig.cabol` | 49 | `EXIT PERFORM` |
| `examples/opshin/oracle.cabol` | 41 | level-20 leaf under nested OCCURS |
| `examples/plutarch/multi_validator.cabol` | 29 | `88 SPENDING VALUE "SPEND"` (condition-name with string VALUE) |
| `examples/plutarch/nft_minting.cabol` | 38 | level-20 leaf under nested OCCURS |
| `examples/plutarch/vesting.cabol` | 31 | level-20 leaf with `COMP-5` usage |
| `examples/pluts/multisig.cabol` | 49 | `EXIT PERFORM` |
| `examples/pluts/nft_minting.cabol` | 68 | `CONTINUE` |
| `examples/pluts/oracle.cabol` | 41 | level-20 leaf under nested OCCURS |
| `examples/plutustx/oracle.cabol` | 56 | `CONTINUE` |

Three independent grammar holes:
1. `EXIT PERFORM` — **Resolved 2026-05-16.** Token + grammar rule
   added. AST gains `ExitPerformStmt`. CPS lowers to `VUnit` (no-op);
   the surrounding fix combinator continues iterating. Semantically
   benign for the multisig contracts that use it (blockchain signer
   uniqueness ensures over-counting doesn't change outcomes), but
   the full early-loop-termination semantics are not yet implemented.
2. `CONTINUE` — **Resolved 2026-05-16.** Token + grammar rule
   added. AST gains `ContinueStmt`. CPS lowers to `VUnit`. Now the
   two contracts that used it (pluts/nft_minting, plutustx/oracle)
   parse past CONTINUE but trip on a pre-existing
   `Free variable: case_scrut1_0` structural error in TCase
   codegen — folded into the free-variable bucket below.
3. Level-20 (and deeper) entries under an OCCURS parent —
   **Resolved 2026-05-16.** Not a grammar bug after all: the lexer
   was measuring the level number's END position (`lex_curr_p`)
   instead of its START position (`lex_start_p`) when deciding
   between LEVEL20 and INTEGER_LITERAL 20. A 2-char "20" at column
   19 (0-indexed) — exactly what doubly-nested OCCURS groups need
   for indentation — ended at column 21, failed the `< 20` cut-off,
   and fell through to INTEGER_LITERAL, leaving the parser
   complaining a few tokens later. Switched all level-number rules
   to `lex_start_p`. Same threshold (`< 20`), same intent.
   Side-effect: condition-name slot (88-level) now also accepts
   `CONTINUE` as a name, since the previous commit reserved it as
   a keyword and `opshin/oracle.cabol` uses it as a condition-name.

   Net result on the GAP-L9 nested-OCCURS bucket:
   - `plutarch/nft_minting.cabol` — now compiles.
   - `plutarch/vesting.cabol` — now compiles.
   - `pluts/oracle.cabol` — now parses + CPS-transforms; trips on
     the pre-existing `case_scrut1_0` TCase free-variable bug.
   - `opshin/oracle.cabol` — now parses past level-20 but hits a
     different issue: the contract uses `ASSET` as a record-field
     name, which is reserved for `INSPECT ANY ASSET`. Either
     rename in the example (one-line fix) or make `ASSET` a
     contextual keyword. Tracked separately below.

**Missing semantic — INSPECT TALLYING list-iteration count.**

`plutarch/stake_validator.cabol` and `scalus/preimage_validator.cabol`
both want to count iterations of an OCCURS list via
`INSPECT <ctx> TALLYING <counter> FOR ALL <leaf-field>`. COBOL's
TALLYING semantic compares against a scalar value; counting list
length needs a CABOL extension. Until that lands, both contracts
fail at CPS time with the diagnostic above.

**Reserved-keyword collisions (1 contract).**

- `examples/opshin/oracle.cabol` — uses `ASSET` as a record-field
  name. `ASSET` is reserved in CABOL for the `INSPECT ANY ASSET`
  construct. Fix would either be a one-line rename in the example
  or making `ASSET` a contextual keyword (only after `ANY`).

**Free-variable cohort — Resolved 2026-05-16.** Six contracts were
parsing but tripping the structural validator with opaque
"compiler bug: free variable" errors:

- `examples/pluts/nft_minting.cabol`, `examples/pluts/oracle.cabol`,
  `examples/plutustx/oracle.cabol` — `case_scrut1_0`. Fixed: the
  TCase codegen in `src/uplc/codegen_textual.ml` was calling
  `fresh_var "case_scrut"` twice (once for the binder, once for
  the inner reference); single shared `fresh_var` now bridges
  both sites. All three contracts compile end-to-end.
- `examples/plutustx/auction.cabol`,
  `examples/scalus/htlc_contract.cabol` — were unblocked as a
  side-effect of the level-20 + TCase fixes. Both compile.
- `examples/plutarch/stake_validator.cabol` (`INPUT_REF_0`) and
  `examples/scalus/preimage_validator.cabol` (`SIGNATORY_0`) — use
  `INSPECT SCRIPT-TRANSACTION TALLYING <counter> FOR ALL <sub-field>`
  where the sub-field is a leaf inside an OCCURS group. COBOL's
  TALLYING expects a scalar comparison value; a leaf-of-OCCURS
  field has no scalar runtime binding, so the codegen silently
  emitted a free TVar. The `InspectIdentifier` and `InspectAll`
  branches in `transform_validate.ml` now check whether `id`
  resolves to a WS variable, a SELECT UTXO binding, or a LINKAGE
  sub-field whose path does **not** cross an OCCURS group; if
  none, they raise `UnsupportedPattern` with a message explaining
  the missing scalar and pointing at the unimplemented "count
  list iterations" CABOL extension. The two contracts now fail
  fast with an actionable diagnostic instead of an opaque
  "compiler bug".

Likely cause: each contract references a LINKAGE/role binding the
codegen didn't synthesize — probably a parameter naming or role-
assignment edge case in the V3 preamble (similar in shape to the
multisig_simple fix that introduced positional fallback). One should
be enough to characterize the class; the rest will likely fall to
the same fix.

**Why this matters but isn't urgent:** none of these contracts are
covered by `test/contracts/`, the pluc integration suite, or the
golden source-map set — so the 41-contract green-bar in `STATE.md`
isn't compromised. They're cross-language reference contracts in
`examples/` and represent real-world idioms we'd want to support
before declaring "any CABOL contract from the literature compiles."

### GAP-L7: Parser Error Accumulation (Resolved)

`Parse.validate_program_all` returns every diagnostic without
short-circuiting; the `parse_result` wrapper prints the trailing
errors via `Parse.print_errors` before surfacing the first.

### GAP-L8: LSP Analysis Engine Dead Code (Resolved)

`src/lsp/analysis_engine.ml` was deleted (no dune target referenced
it and it referenced non-existent AST type constructors). Four stale
test files (`debug_parse.ml`, `trace_parser.ml`, `test_paren_lexer.ml`,
`test_parser_fix.ml`) flagged in DEBT.md were also removed.

---

## "N-series" Gaps (2026-05 correctness rounds)

All resolved.

### GAP-N1: Map-Field Navigation (Resolved)

`Plutus_v3.txinfo_field_is_map` / `txinfo_field_is_nested_map`
classify TxInfo field positions; `Transform_expr.classify_occurs_group`
threads that into the OpArrayAccess OCCURS-subfield path, which
selects between three destructuring strategies (Constr list, flat
Map, nested Map for Value / votes). nft-mint accepts end-to-end at
both O1 and O3.

### GAP-N2: WS-OCCURS Initialization (Resolved)

`Transform_perf.build_data_list_init` emits a Plutus Data list of N
copies of the scalar default via `PMkNilData + PIData + PMkCons`.
`default_value_of_desc` routes OCCURS descriptors through it.
Companion changes (`PIData` wrap inside `ListUpdate`, and
`is_linkage_field_expr` reporting `OpArrayAccess` as Data-encoded)
make WS-array reads / writes / comparisons round-trip end-to-end.

### GAP-N3: COBOL 1-based Indexing in Flat-Array Path (Resolved)

Both flat-array READ and `ListUpdate.update_at_index` apply
`cobol_idx = max 0 (n - 1)`, aligning with the OCCURS-subfield path
and COBOL's 1-based convention. `arr(1)` resolves to UPLC list index
0 throughout.

### GAP-N4: PERFORM ... THRU paragraph binding (Resolved)

`transform_procedure` pre-transforms non-entry paragraphs in reverse
source order and stashes their CPS bodies in `ctx.paragraph_bodies`.
`PerformParagraph` and `PerformThru` splice those bodies inline at
the call site — not via lambda application — so TLet shadows from
ADD / MOVE flow forward through the sequence combinator.
`perform_thru_test.cabol` exercises a 3-step accumulator.
Non-recursive paragraphs keep this inline splice; paragraphs in a
PERFORM cycle lower through shared call/return instead (lane 86
r23), so the splice rule above no longer covers recursive
paragraphs.

### GAP-N5: Qualified WS field access (Resolved)

`Transform_perf.build_var_init_list` emits a qualified
`<record>_q_<field>` binding alongside the bare one for every
level-01 subordinate. `OpQualified` resolution falls through to the
qualified WS binding when the LINKAGE path doesn't match, and
`transform_move_corresponding` reads / writes via the qualified
forms. Same-named subordinates across distinct WS groups
(`WS-SRC.ALPHA` and `WS-DST.ALPHA`) no longer shadow each other.
Tested by `move_corresponding_test.cabol`.

### GAP-N6: Dynamic-index Array READ (Resolved)

The flat-array READ path's non-OpInteger branch emits a fix-
combinator mirroring the WRITE side: walk the list while
decrementing a 0-based counter, return `headList lst` when zero,
recurse on `tailList` otherwise. COBOL 1-based-to-0-based conversion
happens once outside the loop.

### GAP-N7: SEARCH / SEARCH ALL semantic implementation (Resolved)

Both SearchBasic and SearchAll were stubs that tested the WHEN
clause once at the initial index. Reimplemented as a static unroll
over the table's OCCURS count: for each position `i`, the index
variable is bound to literal `i` via `local_overrides` and the WHEN
clauses are tested in order; a match short-circuits, otherwise the
next position is tested. After N positions without a match, the AT
END branch runs. Mutations propagate through the surrounding
sequence combinator. SearchAll is treated as a single-WHEN
SearchBasic since the CABOL grammar carries no sort key for binary
search.

### GAP-N8: UNSTRING split-chain terminator (Resolved)

UNSTRING used to leave the result chain dangling on a stray inner
continuation (`k_dp`) whose body was just `TVar dp_neg` — that
continuation never chained back to `k_neg`, so the entire UNSTRING
reduced to the bool from the internal PLt check and the trailing
ACCEPT got dropped. Fix: target `k_neg` directly from the PLt primop
and drop the redundant `k_dp` middleman. `string_unstring_test`
evaluates to `(con unit ())` end-to-end.

### GAP-N9: Bytestring equality dispatch in IF conditions (Resolved)

`transform_condition` now detects bytestring operands (PIC X
identifiers and `OpLiteral` literals — both lower to `VByteString`)
and dispatches `Equal` / `LessThan` / etc. to `PEqualsByteString` /
`PLessThanByteString` (and operand-flipped variants for `>` / `>=`).
The integer-Data `UnIData` unwrap is skipped on the bytestring path
to avoid double-corruption.

### GAP-N11: ASSERT identifier wrapping (Resolved)

`transform_assert` (all four AssertOutput* / AssertMintedValue
forms) used to compare an extracted TxOut field against the raw
runtime value of the COBOL identifier — for WS scalars (PIC X
bytestring or PIC 9 integer) that's NOT Plutus Data and the
subsequent `PEqualsData` failed with a type mismatch. New helper
`lift_identifier_to_data` wraps the identifier via `PBData` /
`PIData` per its PIC clause when it's a WS scalar; LINKAGE fields
and SELECT UTXO bindings pass through unwrapped (they're already
Data). All four ASSERT branches route through the helper.

### GAP-N12: ASSERT outputs iteration as Data (Resolved)

The three `AssertOutput*` branches indexed into `txinfo.outputs`
directly with `PHeadList` / `PTailList`, but `outputs` is a *Data*
value (list-typed Data) extracted from the TxInfo Constr — not a
native `(list a)`. PHeadList on a Data value fails with "Expected
list constant". Inserted `PUnListData` between the field extraction
and the index walk so the access proceeds against a real list of
TxOut Data values. `assert_test.cabol` now runtime-passes
(OUTPUT 0 HAS-DATUM accept vs reject scenarios both green).

### GAP-N10: INSPECT REPLACING mutation escape (Resolved)

INSPECT REPLACING bound `target_var` inside the fix-combinator body,
so the rebind was trapped in the loop's scope and never reached the
caller. The fix-combinator now returns the rebuilt bytestring; the
outer caller does the `TLet (target_var, replace_fn_result, VUnit)`
so the mutation propagates through the sequence combinator's
terminal-VUnit threading. Also fixed a pre-existing typo: the
"remaining < pat_len" check used `PLessThanByteString` on integer
length values; switched to `PLt`. `inspect_replacing_test` verifies
`REPLACING ALL 'A' BY 'X'` on `"ABCABCABCA"` yields `"XBCXBCXBCX"`.

---

## Resolved Gaps (Summary)

| Gap | Resolution |
|-----|------------|
| GAP-C1: Boolean encoding | Native UPLC Bool constants |
| GAP-C2: Comparison operators | Desugared in CPS |
| GAP-C3: Plutus context stubs | V3 ScriptContext destructuring |
| GAP-C4: Assertion primops | CPS-expanded via txInfo fields |
| GAP-H1: Hardcoded field indices | Compilation error on failure |
| GAP-H2: VALIDATE SIGNATURE bounds | Bounded NullList scan from declared `SIGNATORIES OCCURS n`; recursive fallback for unbounded contexts |
| GAP-H3: SEARCH ALL | Fix combinator iteration |
| GAP-H4: UNSTRING | Byte-level scan |
| GAP-H5: INSPECT stubs | Full implementations |
| GAP-H6: Encoding ambiguity | Type-safe value_encoding |
| GAP-M1: Type system | Basic PIC-type checker |
| GAP-M2: No V3 script purpose | Purpose-specific preambles |
| GAP-M3: No PERFORM UNTIL | Fix combinator loops |
| GAP-M4: No qualified fields | Field resolver |
| GAP-M5: No ON SIZE ERROR (closed 2026-11-13, lane 86: checked ADD/SUBTRACT/COMPUTE lowering, CBL-86; r24 2026-11-24: full picture-editing bounds, unresolvable-bound `[CBL-86]` refusals, `SEARCH`-in-`ON`-handler index threading; open B4/B5 shared-paragraph state and `ROUNDED` pending per ADDENDUM 14; r28 2026-11-25: B4/B5 closed on the probed shapes, `ROUNDED` ships (B2 float runs through `,`/`B`, B3 negative-divisor sign, B4 edited-scale digit positions only, B5 Midnight `TARGET019` refusal)) | Scope terminators |
| GAP-M6: No EVALUATE ranges | THRU/THROUGH support |
| GAP-M7: Validation not in pipeline | Post-parse integration |
| GAP-M8: Dynamic CALL | Compile-time dispatch |
| GAP-L1: No negative tests | Parser + compiler error tests |
| GAP-L2: No roundtrip testing | 27 roundtrip tests |
| GAP-L4: No watch mode | find + entr |
| GAP-L5: Scattered test files | Consolidated to test/ + lode/ |
| ADV-S1: teaching ScriptContext ABI (residual walks/fixtures) | Real Plutus V3 ledger-shape decodes, fail closed; ledger-shaped fixtures (2026-08-21, `fix/adv0821`) |
| ADV-S2: PasCard silent signer drop next to require-mints-one | Located refusal naming both requirements; crash → located diagnostic (2026-08-21) |
| ADV-S3: recognizer/baked-constant dishonesty per FE | General compiler first refusal; datum-driven deadlines; source values must agree with CLI; tx_output Set semantics supported (2026-08-21/22) |
| ADV-S4: semantics by comment-substring sniffing | MODE directives/flags everywhere; comments inert (2026-08-21) |
| ADV-S5: copy-paste forks across FEs | Line-DSL core shared in cabol.backend; AdaBasic pluc harness deduped; remainder deferred as DEBT-SURF1/SURF2 (2026-08-21) |
| ADV-S6: exceptions escaping as CLI crashes (4 FEs) | All reproduced crashes fixed with located diagnostics (2026-08-21) |
| ADV-S7: exit codes / honesty signals lying to CI | batch exit 1; karda eval exit 3 on Unsupported; REQUIRE_PLUC=1; O3 forcing disclosed; timeout clamp retired (2026-08-21) |
| ADV-S8: docs contradict HEAD | Readiness/STATE/ARCHITECTURE/GAPS refreshed; SCRATCH/ gitignored (2026-08-22) |
| Route audits: adabasic eval vs compile; explain honesty; keyhash parity | eval routes through compiled artifact; explain cannot-determine (no fabricated ACCEPT); keyhashes hex-decode on every route (2026-08-21) |
| Interval closure booleans never read; before inclusive | Plutus-correct: upper-exclusive before; closure booleans honored end-to-end (2026-08-21) |

## 2026-11-02 Lane-34 base move re-pins lanes 36/37 MAIN-base suites (lane 41 r8 finding)

- **OPEN (lanes 36/37 owners):** `reg_CBL66_67_68_homonyms` (36 cells) and
  `reg_CBL37_unknown_is_main` (279 cells) pin `CABOL_MATRIX_BASE` to the
  pre-lane-34 main exe (`cost-run/main-618f03406`). Against lane-34 main
  (`l34-e02451ac0`) the MAIN-side pins fail (32 + 225): lane-34 front-end
  kind proofs (`lane34_binder_kind` / `operand_runtime_kind`) flip base-side
  accept/refuse on inline homonym/unknown cells — e.g. `h67-grp-NofH-num`
  and `sh-arith-bare` compile on old main (rc 0) but refuse on lane-34 main
  (rc 1, byte-identical refusal text to the merged HEAD). The merged HEAD
  inherits the lane-34 refusal correctly (all HEAD-side asserts pass); the
  failures are the suites' historical-MAIN pins, not a merge regression.
  With the historical base both suites are green (36/36, 279/279).
  Re-pinning MAIN to lane-34 main is a lanes 36/37 decision. Evidence:
  `scratchpad/takeover/loops/r8/evidence-*.cabol`,
  `scratchpad/takeover/loops/r8/pluc_baseflip.py`.

## 2026-11-03 Lane-44 round-2 pre-existing findings (OPEN; not fixed in lane 44)

- **(a) OPEN: `PIC X(n) VALUE SPACES` folds to an empty bytestring.**
  COBOL fills the item with n spaces; CABOL binds the initial value to
  `(con bytestring #)`. Worked example: `01 WS-S PIC X(3) VALUE SPACES.`
  with a datum-driven `IF INPUT-N IS EQUAL TO 0 MOVE "   " TO WS-S END-IF`
  guard and `IF WS-S IS EQUAL TO "   " ACCEPT ELSE REJECT ... END-IF`.
  At `--no-optimize` the initial binder `(lam WS_S_1 ...)` is applied to
  `(con bytestring #)` while the MOVE arm binds `(con bytestring #202020)`.
  Values with the fixed pluc at default `-O3`: INPUT-N=1 (MOVE skipped)
  fails with `Evaluation error: Encountered error term` (REJECT) where
  COBOL accepts (WS-S is three spaces); INPUT-N=0 gives
  `(program 1.1.0 (con unit ()))` on both. Commands:
  `_build/default/src/cabol.exe compile --no-optimize -I copybooks -o OUT IN.cabol`
  then `grep -n "con bytestring" OUT`; evaluate with
  `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc --timeout 60 OUT --arg '(con data ...)'`.

- **(b) OPEN (mechanism risk; no value divergence on probed shapes):
  `EVALUATE <identifier> WHEN <condition-name>` never references the
  subject.** `src/cps/transform_evaluate.ml` passes the condition through
  (`| Condition cond -> cond`), and the arm test folds against the
  statically-propagated value of the condition's own parent. Worked
  example: `01 WS-SUBJECT PIC X(1) VALUE "A".` plus
  `01 WS-FLAG PIC X(1) VALUE "N". 88 IS-YES VALUE "Y".` with
  `EVALUATE WS-SUBJECT WHEN IS-YES ... WHEN OTHER ... END-EVALUATE`.
  At `--no-optimize` (after `MOVE "Y" TO WS-FLAG`) the arm test is
  `[(builtin equalsByteString) WS_FLAG_4178 (con bytestring #59)]` with
  `WS_FLAG_4178` bound to `(con bytestring #59)` — WS-SUBJECT is absent
  from the test; at default `-O3` this inlines to a literal-literal test.
  Subject-independence per se matches COBOL Format-1 (a condition-name
  WHEN operand is evaluated as a condition, not compared to the subject),
  and pluc values coincide with COBOL on every probed shape (static "N"
  parent takes OTHER; unconditional `MOVE "Y"` takes the IS-YES arm; a
  datum-conditional MOVE takes the correct arm for INPUT-N=0 and 1).
  Related boundary (RESOLVED in lane 44, 94572300e, per the 2026-11-03
  user decision): `WHEN <data-var>` (a non-88 identifier) no longer
  refuses — `EVALUATE <subject> WHEN <data-item>` now compares
  `subject = value` (literals and data items, numeric and
  alphanumeric, kind-checked by CBL-67; kind mismatch refuses located
  with `[CBL-67]`). Value cells in `test/reg_CBL44_perform_control.ml`
  (literal taken 1, item taken 1, miss falls to OTHER 4) compile on
  HEAD where pre-lane-44 MAIN refused (`UndefinedCondition`); the COBOL
  values coincide. Conversely, `WHEN <condition-name>` (88-level)
  under a non-`TRUE` subject is now a located refusal suggesting
  `EVALUATE TRUE` (pre-lane-44 MAIN tested the condition and ignored
  the subject: the recorded cell took OTHER, 2, where HEAD refuses).
  `EVALUATE TRUE` condition arms are unchanged. Commands: same
  compile/evaluate route as (a).

- **Lane-44 round 5 (planned): B1–B3 with minimal Midnight arms.**
  `PERFORM n TIMES`, `PERFORM ... WITH TEST AFTER`, and
  `EXIT PERFORM CYCLE` were implemented as a conflict-clean patch in
  round 3 but not committed: the three new AST nodes make 14 matches
  in `src/midnight/midnight_ir.ml` non-exhaustive, and that file is
  off-limits to lane 44. Round 5 adds the minimal Midnight arms
  (recurse for structural walkers; refuse with a located error on the
  Midnight target where there is no lowering), then lands B1–B3 with
  value cells, Menhir conflict counts, survey, checks, and judge.

- **(c) OPEN: `TError` drops its message at codegen, so REJECT reasons are
  unobservable in pluc.** `src/uplc/codegen_textual.ml:495`
  (`| TError _msg -> Error`) discards the message. Worked example: a
  program with `REJECT BECAUSE "OTHER taken"` fails under pluc with only
  `<file>.uplc:175:69: Evaluation error: Encountered error term`, and
  `grep -c "OTHER taken"` on the compiled UPLC is 0 (same for every
  `REJECT BECAUSE` string probed). Commands:
  `grep -n "TError _msg" src/uplc/codegen_textual.ml`;
  `grep -c "OTHER taken" OUT.uplc`;
  `pluc --timeout 60 OUT.uplc --arg '(con data ...)'`.

## 2026-11-25 lane 86 r29 (ADDENDUM 17(1)): array-element MOVE keeps the raw store

- **CLOSED lane 86 r33: `MOVE` into a subscripted array element now
  aligns to the element picture.** `MOVE 949 TO WS-A (1)` with
  `01 WS-A PIC 9PP OCCURS 2 TIMES` stores `900` (was raw `949`).
  Evidence: `test/reg_CBL86_on_size_error.ml` cell
  `f6-r11-n1-array-move-raw` re-pinned 949 -> 900; `DATA`,
  alphanumeric and group destinations keep the historical store.
  (Historical note: r29 kept the raw store pending scope; the scalar
  `MOVE` path always aligned.)

## 2026-11-28 lane 86 r33: TEST AFTER arm-counter write refused (interim containment)

- **CLOSED lane 86 r34 (review r33 B1): a `WITH TEST AFTER
  VARYING` body that writes its own counter through a checked
  arithmetic arm now threads the counter through the arm exit
  pack.** Restoring the COBOL body-test-step order (GnuCOBOL
  §7.8.29.3) removed the mis-threading the r33 `[CBL-86]`
  refusal contained: the six `reg_CBL85_move_data_to_group`
  refusal cells are re-pinned to `check_fault` (J skips past 1 /
  oscillates, so the loops diverge observably — the COBOL
  outcome), and the t06/t12 reproducer probes evaluate to 306.
  Zero tracked corpus sources use `TEST AFTER`. (Historical note:
  r33 refused the shape loudly rather than silently miscompiling;
  probes preserved under `T/l86-sizeerr/r33/probes/repin33/`.)

## 2026-11-28 lane 86 r33: S2 provable take lapses on exact-intermediate division (lane-43 follow-up)

- **OPEN (missed optimization, values unaffected): the lane-43 S2
  provable sharing take no longer fires on the `SUM-OUTPUT-VALUE`
  division probe.** ADDENDUM 18 routes division `COMPUTE`s through
  the exact intermediate, changing the UPLC shape the take proves;
  all rounds now refuse (`saving-below-margin`, `unbounded-path`)
  and the probe keeps its unshared size (1265 flat bytes, was the
  790-byte shrunk form). Evidence:
  `test/reg_CBL43_uplc_sharing.ml` cell
  `c43_exact_division_untaken`; the value is proved by the
  `c43_accept` cells. Lane-43 follow-up: retune the take for
  exact-intermediate shapes.

## 2026-11-25 lane 86 r29: recursive ON SIZE ERROR PERFORM cycle refused (pre-existing)

- **OPEN (pre-existing at r28, not 17(1)): `onsizeerror-recursive`
  fails to compile.** `ADD 1 TO N ON SIZE ERROR PERFORM Q` inside the
  self-recursive paragraph `P` refuses with the located
  `PERFORM cycle (P -> P) through paragraph P cannot be pasted at this
  PERFORM site` diagnostic: the cycle member's marker reaches the
  pasted-splice fallback at the ON-body handler site (bare-`ADD` and
  `MOVE`-handler variants of the same cycle compile). Bisected
  2026-11-25: fails identically without the r29 integer-drift fix and on
  the r28 baseline worktree (`/tmp/r28base`, same cell, same refusal),
  so it predates ADDENDUM 17(1). The `test/reg_CBL86_recursive_perform`
  assertion stays red as-is; no re-pin (the expected value 7 is
  unchanged — the cell never compiles). Root-cause and fix belong to the
  PERFORM/check-ADD interaction, out of r29 scope.

## 2026-11-25 lane 86 r29: size_error_test golden sourcemap stale (pre-existing)

- **OPEN (pre-existing, not 17(1)): `test-golden-sourcemaps` fails on
  `size_error_test` (UPLC + map, single-line and pretty).** The source
  is integer-only; r29 output is byte-identical to the r28 baseline
  output (3035 bytes both, gate flags), while the checked-in golden
  differs from both — the golden predates r28 and was never re-pinned.
  Not re-pinned in r29 (no 17(1) value change; out of the required
  CHECKS list, which covers golden-uplc and example-sourcemaps only).

## 2026-11-26 lane 86 r31: ledger-impossible byte-length shapes accepted (DISCLOSED, not checked)

- **DISCLOSED (by design, same class as ADDENDUM 13(7) /
  DEBT-ABAS-SPENT-REF-SHAPE; no runtime check added).** CABOL's
  preamble validators check the Data *kind* of fixed-layout byte
  fields but not their exact length, so three ledger-impossible
  shapes accept on every route (dev and release, default and -O1;
  value-proven lane-86 r31 in
  `T/l86-sizeerr/r31/audit/audit_preamble.tsv`): a 31-byte TxId in
  the Spending TxOutRef (`spending-txid31` accepts), a 27-byte
  minting currency symbol (`minting-27B` accepts), and by the same
  kind-only check short credential hashes. The on-chain ledger can
  never produce these shapes (TxId is always 32 bytes, currency
  symbols and key/script hashes always 28), so no well-formed
  transaction changes verdict; adding length checks would grow
  every script's preamble for contexts that cannot occur. The
  32-byte/28-byte authentic rows accept and the malformed-tag/arity
  rows reject (exit 6), pinned by `make
  test-cabol-purpose-evidence`.

## 2026-11-26 lane 86 r32: reg_D9 f9 call-site source mappings fail (pre-existing r25-r31)

- **OPEN (pre-existing, not r32): `reg_D9_perform_calls:22` (f9
  call-site source mappings) fails at r31 eaf9da78a and HEAD
  identically, passes at main 53da77f9c.** A forced-shared paragraph
  with two PERFORM call sites maps every `__cabol_perf_*` span to the
  enclosing paragraph header line (MAIN., line 25) instead of the two
  call-site lines (26/27) and the callee line (34); main maps all
  three. Value behavior is unaffected (26/27 pass; only the
  sourcemap-fidelity cell fails). Cause sits in the r25-r31
  shared-PERFORM join/span propagation, not in r32 (walk untouched
  by r32; verified by CLI map comparison main-vs-HEAD on the
  reconstructed f9 probe). Span-propagation redesign is out of scope
  for r32; do not weaken the cell.

## 2026-12-02 D2 deferred post-release items live in root TODO.md

- **POINTER (not a duplicate ledger):** the 3 approved next-release items
  from USER RULING D2 — CBL-82 `OCCURS DYNAMIC` subscripted reads
  (CU-063/CU-085), optimizer depth `<=1024`/speed (CU-229), and Midnight
  Boolean scalar inputs (`r7_ledger_loop`) — are tracked in root
  `TODO.md` (created at the D2 landing, commit `955da2e4d`). This GAPS
  log keeps recording gaps; `TODO.md` is the single backlog index for
  those three follow-ups.
