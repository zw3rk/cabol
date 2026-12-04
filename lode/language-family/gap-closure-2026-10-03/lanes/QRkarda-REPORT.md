# LANE REPORT — QR-karda (route landing: accept the locked FC01 surface)

Gap-closure 2026-10-03, Stage W3-QR. Worktree `cabol-qr-karda-gap01`, branch
`family/qr-karda-gap01`, branch point `b85d08649` (the W2-final controller
record). Work order: `work-orders/WO-QR-karda.md`; common laws:
`work-orders/COMMON-LAWS.md` — with the WO's controller-ruled SUCCESS
CRITERION that overrides the common laws' route-behavior pin for the karda
row: **the locked fixture's `karda check` flips exit 1 → exit 0 by design.**

## 1. Summary

The lane lands the route: the base `karda check` route now accepts the
locked FC01 surface. New module `src/karda/locked_surface.ml` owns the
q-shaped locked surface per-form (a comment-aware textual gate on the
locked spellings themselves — an `imports:` line, the
`PlutusV3.spendingValidator[` / `PlutusV3.exportValidator[` combinators, or
a top-level q lambda definition `name:{[…`), lexes it (slash comments per
KRD-02, backtick symbols, `1b`/`0b` atoms; `%` refuses located), parses the
four-part module form (KRD-03), checks it against the installed datum-module
set (lane D-S's `Family_datums` — the mined constrType records ARE the
module form's carrier), and lowers one spending residual per exported
policy: ScriptContext decode → spending ScriptInfo → required-Just datum
with declared Constr tag + exact arity (the combinator fixes datum
presence/type) → policy statements in order (require aborts with its own
message) → the Boolean-to-Unit boundary (1b accepts, 0b rejects).

Surface dispatch is additive at two hook points (`compile_body` for the
`compile_auto`/CLI path, `compile_located_common` for the structured path):
the gate runs BEFORE `Narrowing`/`Script_argument`, is gated on the locked
spellings themselves, and never reroutes a program that parsed before — no
mode flag. `Expected` (flagship) control is never rerouted.

Files touched:

- `src/karda/locked_surface.ml` — the route (lexer, parser, checker, CPS
  lowering, compile entry; the free `KARD-E28xx` diagnostic block, located).
- `src/karda/surface.ml` — the two additive dispatch hooks.
- `src/karda/dune` — `locked_surface` module + the `cabol.family_datums`
  library dependency.
- `test/karda/test_karda_locked_route.ml` — the 34-case suite (§3).
- `test/karda/dune` — suite registration.
- `lode/language-family/gap-closure-2026-10-03/lanes/QRkarda-REPORT.md` —
  this report.

Commits (on `family/qr-karda-gap01`, in order):

1. `gap-closure(qr-karda): locked-surface route — the q-shaped module form lowers and checks`
2. `gap-closure(qr-karda): parser chains, reduce-operand scope, unit lookahead`
3. `gap-closure(qr-karda): value-level test suite for the locked route (34 green)`
4. `gap-closure(qr-karda): lane report — QRkarda-REPORT (census, gates, register proposal)`

Round-2 revise commits (same branch; §8 records them against the review
findings):

5. `gap-closure(qr-karda,r2): fix the three review findings in the locked surface`
6. `gap-closure(qr-karda,r2): value-level tests for the review fixes (37 green)`
7. the round-2 report update (this file)

## 2. Semantics table (forms accepted)

| Form (surface spelling) | Argument types | Result | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|
| `/ comment` (line start / after whitespace; `//` after whitespace) | — | — | dropped by the lexer | `%` is NOT a comment: `KARD-E2800` located (KRD-02) |
| `imports:`PlutusV3`<Module>;` | module names (backtick symbol vector) | resolved schemas | resolves through `Family_datums` (the mined installed module set) | unknown module: `KARD-E2810` located; `KARD-E2830` when the combinator's type is not declared by the module (shape-unrecorded) |
| `name:{[p1;…;pn] stmts };` (policy + helper lambdas) | params; policy = exactly `[tx;datum]` | the trailing expression (or last binding) | helpers are checked records (closed names, no type discipline); the policy is typed and lowered | unknown name: `KARD-E2821` (no global fallback, KRD-06); user-lambda application: `KARD-E2829` (unattested) |
| `require["msg";cond];` | one scalar Boolean cond | abort-on-false sequence step | `if cond then continue else TError "msg"` at the statement's span | non-scalar: `KARD-E2822` (a membership VECTOR must reduce first, KRD-07/KRD-08) |
| `datum`field` | the declared datum type's fields (schema-typed) | Data (bytes/int width by the mined field type) | `access_field_at datum_flds index` — the RAW Data cell; integer uses decode with UnIData AT THE USE, and a name bound to an integer-family field reprs RData so the bound name decodes identically (decode survives alias chains) | unknown key: `KARD-E2826` located (no fallback, KRD-06); non-integer field at an integer use: CEK failure (fail-closed) |
| `tx`signatories` | the checked TxInfo (field 8) | the signatory Data list | `extract_txinfo_field` + `PUnListData` | non-list: CEK failure (fail-closed) |
| `tx[`validity;`from]` / `tx[`validity;`to]` | the tx parameter | PosixTime (effective finite bound) | mirrors value_view's documented walk: closed t→t, open t→t+1 (lower) / t−1 (upper); KRD-06/KRD-09/T-K | infinite/malformed LOWER bound rejects on access (TError); infinite UPPER bound makes every fence FALSE (fail-closed, never a sentinel) |
| `x in y` | left bytes (or byte list) × right signatory list | scalar Boolean; list-left = Boolean vector | complete no-cap walk of the signatory list, every element validated (PUnBData) before the result is used (KRD-10) | list-left vectors are consumable ONLY by a reduction (fused); malformed signers fail the walk (reject) |
| `+/v` / `&/v` | Boolean vector (fused membership — alias chains to the vector fuse transitively: `b:a; +/b` lowers as the same ONE fold) or unknown-width integer list | count (int) / all-hold (bool) | one no-cap fold (empty vector: count 0, vacuous hold — the corpus's recorded readings) | `+/` over a scalar Boolean: `KARD-E2828`; non-list operand: CEK failure |
| `>` `>=` `<` `<=` `=` `<>` | integer widths (PosixTime/integer) for ordering; same-family (bytes bytewise, per CU-165) for equality | Boolean | PLt/PLte/PEq on UnIData'd widths; PEqualsData on bytes | cross-unit (PosixTime×bytes, bool×int …): `KARD-E2823` located (KRD-09); Boolean × unchecked datum field (T_bool/T_data/T_value — no pinned Boolean wire encoding): `KARD-E2823` located (refused, never guessed); byte-array ORDERING refuses (no locked comparison) |
| `&` `|`, `+` | Booleans / integer widths | Boolean / width | short-circuit TIf chains; PAdd | vector×scalar composition refuses `KARD-E2823` (reduce first); non-integer `+` refuses |
| `1b` / `0b` | — | Boolean atom | `VBool` | the policy's final `0b` rejects every spend (the combinator boundary) |
| `c:PlutusV3.spendingValidator[M.T; policy];` | imported module M + declared type T (tag, exact arity); policy lambda `[tx;datum]` | the spending entry | ScriptContext decode → spending ScriptInfo (Constr 1) → required-Just datum → tag + exact-arity check → policy | datum absent (Nothing): TError; wrong tag/arity: TError ("the combinator fixes datum type", fail-closed); non-spending ScriptInfo: TError; policy arity ≠ 2: `KARD-E2830` |
| `PlutusV3.exportValidator[`name; value];` | the combinator binding | registers the one entry | the residual is the named policy behind the combinator | missing/multiple exports or a non-combinator value: `KARD-E2832`/`KARD-E2831` (KRD-05) |

## 3. Test evidence

`test/karda/test_karda_locked_route.ml` — 37 cases at the round-2 head
(34 round-1 + 3 round-2), ALL GREEN (`dune test -j 1 test/karda/` exit 0;
this suite: `Ran: 37 tests in: 0.87 seconds. OK`). Correction (review
MINOR, round 2): the round-1 prose said "69 executables OK"; the real
count of `test/karda/dune` is **73 test actions** — 48 executables in the
`(tests (names …))` stanza + 25 individual `(test …)` stanzas (counted
statically at the round-2 head; unchanged by the round-2 edits, which
extended the locked-route suite in place):

- (a) **Fixture pin + route**: the read-only fixture's sha256 equals the
  style-guide pin `ad279f33…d0b6153`; it checks through
  `Surface.compile_auto` with artifacts and its residual evaluates to Unit
  on a teaching accept context.
- (b) **Per-form check-positives** (this lane's own minimal programs):
  slash comments, imports: resolution, the membership idiom, inclusive and
  strict validity fences, `1b`/`0b` atoms, the CU-039:88 addition fence,
  the CU-144 threshold count (`+/` over a list-left membership vector
  compared with a datum integer field), an uncalled helper record
  (CU-043's "contract records, not entries"), backtick symbol lookups.
- (c) **Located diagnostics** — exact code AND line for a malformed use of
  each form: `KARD-E2800` (% "comment", line 1), `KARD-E2826` (unknown
  datum key), `KARD-E2827` (unknown TxInfo view), `KARD-E2821` (unknown
  name), `KARD-E2822` ×2 (unreduced vector require; non-scalar require),
  `KARD-E2824` (non-Boolean policy result), `KARD-E2823` (PosixTime ≥
  bytes), `KARD-E2810` (unknown module), `KARD-E2829` (user-lambda call),
  `KARD-E2832` ×2 (missing export; missing combinator), `KARD-E2831`
  (wrong export value), `KARD-E2830` (policy arity ≠ 2).
- (d) **Value semantics** (BE-009 CEK on real spending contexts): signer
  in/out/empty; validity boundary ticks — closed lower bound t reads t
  (accept at `>=`), open t reads t+1 (the 1999-open/2000-deadline accept
  and 1998-open reject), infinite lower bound rejects on access; the
  strict `>` fence rejects the tick the inclusive fence accepts (KRD-16
  discrimination); required-Just datum absent / wrong Constr tag / wrong
  arity / non-spending ScriptInfo all reject fail-closed; the `0b` policy
  boundary rejects; the 2-of-3 threshold count accepts at 2-of-3 and
  3-of-3, rejects at 1-of-3 and 0-of-3.
- (e) **Pre-lock regression**: all 13 FC00–FC07 canonical karda examples
  still compile with artifacts (none carries a locked spelling, so the
  gate never reroutes them); CLI-verified identically.
- (f) **Round-2 revise** (the review dossier's fixes, each with its own
  case): the BOUND integer-family datum field ACCEPTS a satisfying
  spending context and rejects on the value (`d:datum`deadline;
  require["too early";d>=1000]` — accept at deadline 2000, reject at 999;
  the discriminating arm is the accept, since the pre-fix residual fed
  raw Data to `lessThanEqualsInteger` and failed every context), repeated
  through an alias chain (`e:d`); Boolean × unchecked datum field
  equality refuses LOCATED (`KARD-E2823` + the line-4 span — was the
  unlocated `emit_as_int on a non-integer operand` crash); the
  doubly-aliased membership vector (`b:a; count:+/b`) lowers as one count
  walk and evaluates the 2-of-3 threshold (accept at 2-of-3, reject at
  1-of-3 — was the unlocated `unbound name b` crash).

Gate commands (all serialized, `DUNE_CACHE=enabled direnv exec . …`):

- `dune build -j 1` — exit 0 (re-run at the round-2 head).
- `dune test -j 1 test/karda/` — exit 0; 73 registered test actions
  (48 + 25, see above), all `OK`.
- Full `dune test -j 1` (re-run at the round-2 head) — 12 failing
  signatures (`constant provenance:6/7`,
  `CPS producer seams:0/1/10/11/12/13`, `flagship-envelope:5`,
  `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
  `threshold-v2:15`) — every one in `base-test-failures.txt`; **zero NEW
  signatures** (`comm -13` empty). The base set's `a4g-fc05-residual:12`
  did NOT fail on this tree (the branch point carries the merged W1/W2
  lanes; recorded, not claimed as a fix).
- `python3 scripts/test/family/route_sweep.py --langs karda` (re-run at
  the round-2 head) — **154 rows: IMPROVE 101, HOLD 53, REGRESS 0**
  (exit 0 — the sweep's expected direction is IMPROVE; REGRESS would fail
  the gate). Identical to the round-1 numbers: the three fixes touch only
  shapes outside the attested corpus.

## 4. Fixture pin check

Before and after are byte-identical (all five; digests and route exits
re-verified at the round-2 head — the `karda check` flip still reads
exit 0, `ok:`):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits, before → after:

| route | before | after |
|---|---|---|
| `cabol parse …cabol` | 1 (`CABOL-SYNTAX-ERROR` region) | **1 (unchanged)** |
| `pascard parse …pascard` | 1 (`PASC-E2001`) | **1 (unchanged)** |
| `adabasic parse …abas` | 1 (`ABAS-E2101`) | **1 (unchanged)** |
| `karda check …karda` | 1 (`karda syntax line 1, column 1-line 1, column 1: unexpected character` — the HARNESS.md baseline, verbatim) | **0 (`ok:` — the WO's controller-ruled flip)** |
| `cardalog check …clog` | 1 (`CLOG-LC2-E-PARSE`) | **1 (unchanged)** |

## 5. Corpus evidence (census over ALL 154 karda artifacts)

Every one of the 154 locked-surface karda artifacts under
`examples/corpus-idiomatic/cardano-2026-08-29/` (read-only) records
`accepted-pending-route` in its VERIFICATION.md; the lane ran the route
over all 154 (the WO asked ≥20), at the lane head, via
`dune exec karda -- check <artifact>`:

- **101 parse clean** (route exit 0) — exactly the sweep's 101 IMPROVE
  rows. The locked fixture's forms now land: imports resolution, policy
  lambdas, the membership idiom, validity fences, threshold counts,
  helper records, registrations.
- **53 still reject**, each with a located first-error class (the 618-row
  post-merge sweep will measure this exactly; this census is the
  prediction):
  - **17 × `KARD-E2832`** — no-export / no-combinator postures (the
    KRD-17 recorded postures: helper-only records, e.g.
    CU-083/CU-084/CU-089, and comments-only artifacts): the locked module
    form demands exactly one `spendingValidator` application and one
    `exportValidator` registration; a no-export posture records the gap
    and does not check green.
  - **13 × `KARD-E2830`** — the combinator's declared datum type is not
    declared by the imported module (shape-unrecorded modules in
    `Family_datums`, or recorded name divergences like
    `AuctionStateV1.Datum`); honest refusal while the module set carries
    no recorded constrType shape.
  - **9 × `KARD-E2826`** — datum keys outside the mined canonical schema
    (`lock_until` on `VestingDatumV1`, `marketOpen` on `PoolDatumV1`, …):
    the D-S lane's recorded corpus COLLISIONS (each schema keeps its
    divergent unit shapes as cited alternates); refusing the
    non-canonical field is the no-fallback law (KRD-06), and fixing it
    needs a controller/D-S decision, not a lane-local edit.
  - **14 unchanged from the base route** — files whose non-comment
    content carries NO locked spelling (comments-only records such as
    CU-001/CU-051/CU-201/CU-227): the per-form gate correctly does not
    route them; they fail exactly as before (`karda vector: empty`).

Prediction for the post-merge census: ~65.6% of karda rows IMPROVE
(101/154), zero REGRESS.

## 6. GAP-class retirement claim

- **GAP-ANALYSIS-2026-10-02 §9, P2 "Route landing + 618-row
  re-verification sweep" — RETIRED for karda.** The route lands at HEAD
  (fixture check exit 0, bytes pinned), and the lane's full census
  predicts the post-merge karda rows: 101/154 IMPROVE, 53 HOLD, 0
  REGRESS. The class it unblocks is exactly the one §5.4 names: the
  **`accepted-pending-route` annotation (checklist A6)** — 101 recorded
  accepted-pending-route artifacts now verify on the route directly; the
  REGISTER PROPOSAL (KRD-22) retires the annotation for the accepted
  forms.
- The 53 HOLD rows are NOT this class's residue: 17 are KRD-17
  no-export/no-combinator postures (a recorded posture, located
  refusal), 13 + 9 are the D-S lane's shape-unrecorded modules and
  recorded schema collisions (cross-lane products), and 14 carry no
  locked spelling at all (unchanged from base). The karda remainder of
  "Route landing" is therefore closed; the 618-row sweep itself is the
  controller's post-merge mechanical step.
- LIMITATIONS-bullet shape unblocked: "value reads on outputs" is NOT
  this lane (that is the V-C/V-K lane's KRD-20 views); this lane unblocks
  the **route-verification bullet** — "artifact verifies on the base
  route" — for every form in §2.

## 7. Uncertainties / findings

1. **`module`/`constrType`/`cast` are module-side vocabulary, not
   artifact spellings.** The WO's form list enumerates the frozen
   extension vocabulary; the census shows `module`/`constrType`/`cast`
   appear ONLY inside comments across all 154 artifacts (the artifacts
   spell `imports:`, `spendingValidator[`, `exportValidator[`). The route
   accepts the module form by RESOLVING `imports:` through the installed
   module set — lane D-S's constrType records are the module form's
   carrier ("resolved from the installed module set like the fixture's
   VestingDatumV1", CU-111's own banner). No invented artifact-side
   spelling for `module`/`constrType`/`cast` exists here; if the
   controller wants inline module files checked, that is a new WO.
2. **User-lambda application refuses located (`KARD-E2829`).** The
   authority sanctions "q lambdas/application", but the census attests
   ZERO user-lambda calls on this surface (the only bracket applications
   are `require[`, `spendingValidator[`, `exportValidator[`); helpers are
   registered records. Implementing closure application would be
   unattested machinery — refused located and recorded instead.
3. **No-export postures do not check green.** `check` demands a compiled
   artifact, so a KRD-17 no-export artifact refuses `KARD-E2832` (located)
   rather than exiting 0. The refusal NAMES the posture ("a no-export
   posture records the gap in LIMITATIONS, it does not check green"). If
   the controller wants no-export artifacts to verify as such, that is a
   controller ruling on the check contract.
4. **Addition (`+`) on the q-surface vs the M-K amendment.** KRD-42 (M-K,
   canonical route) records "subtraction/addition remain unsanctioned on
   this surface"; the q-surface corpus attests `+` once
   (CU-039:88's `(datum`waitTime)+datum`lockTime` window fence, an
   accepted-pending-route record). The lane implements integer-width `+`
   for the q-surface, citing that attestation; the REGISTER PROPOSAL
   states the scope split explicitly.
5. **Public-profile `--source` mode (`output_file`).** The locked route
   accepts and ignores `output_file` (the source map names the source
   path, value_view's shipped convention). The public five-artifact
   profile on a locked source therefore compiles and publishes with a
   source-relative map `file`; matching M42's output-stamping for locked
   sources would be a small follow-up inside the ACL.
6. **Schema-collision refusals (9 × `KARD-E2826`, 13 × `KARD-E2830`) are
   cross-lane products, not lane-local fixes.** They cite the D-S lane's
   canonical schemas and shape-unrecorded modules; resolving them means
   controller decisions on the recorded alternates (or new mining), never
   a karda-side relaxation.
7. **Pre-existing base failure not reproduced**: `a4g-fc05-residual:12`
   (in `base-test-failures.txt`, recorded 2026-10-03 at the campaign
   base) did not fail in this lane's full run. Not investigated further
   (out of lane scope); recorded so the controller can reconcile the
   failure-set ledger. (Re-confirmed at the round-2 head: still absent
   from the 12-signature failure set.)
8. **The `owns` gate is textual, not string-literal-aware (review
   INFORMATIONAL, round 2 — recorded, no code change).**
   `Locked_surface.owns` (`locked_surface.ml:932-984`) scans raw text
   (slash-comment aware only): a PRE-LOCK program that merely CONTAINS
   `PlutusV3.spendingValidator[` inside a string literal would be claimed
   by the locked route and then rejected by its parser — a theoretical
   additive-only violation. No attested instance exists (the round-1
   sweep read REGRESS 0 over all 154 rows, the FC00–FC07 regression is
   green, and the round-1 reviewer's CLI A/B of FC03 `port.karda` against
   the un-merged controller checkout was identical). The
   `output_file`-admission posture stands; a future widening of the gate
   `output_file`-admission posture stands; a future widening of the gate
   should add token-awareness first. (Cross-reference: recorded per the
   round-2 INFORMATIONAL ruling; see §8 F5.)
9. **DISCOVERED at round 2 — FIXED at the NF1 fix round (controller
   ruling took the repr-lattice arm): a bound `tx`signatories` view used
   as membership's right side double-untags.**
   `s:tx`signatories; require["unauthorized";(datum`beneficiary) in s];`
   checked green, but `emit_as_list`'s name branch applied `PUnListData`
   unconditionally (`locked_surface.ml`, the `LName` arm) while
   `signatories_list` already emits the UNTAGGED list — the emitted UPLC
   carried TWO nested `unListData` (reproduced at the fix round: check
   `ok:`, pretty lines 71/73), so the residual failed the CEK on every
   context. Same disease class as the round-1 BLOCKING finding,
   different shape (a bound TxInfo view, not a datum field); NOT
   attested anywhere in the corpus (no artifact binds `tx`signatories`).
   FIX (the ruling's first arm — "consult the bound name's repr like
   `emit_as_int`'s RData branch does", the F1 precedent): the repr
   lattice gains `RList` ("already the untagged list"),
   `preferred_repr LTxSignatories = RList`, and `emit_as_list`'s `LName`
   arm applies `PUnListData` only for `RData` bindings; aliases inherit
   `RList` through the binding's `LName` arm. Post-fix the same probe
   compiles with exactly ONE `unListData` (the view's own field decode)
   and the lane suite proves the shape at the value level:
   `eval-bound-view-member` (beneficiary in a 2-signer list → ACCEPT;
   wrong party → REJECT; alias chain `e:s` both arms) and
   `eval-bound-view-sum` (fused `+/` over the bound view → 2-of-3 ACCEPT
   / 1-of-3 REJECT; a DIRECT `+/s` stays refused located `KARD-E2828`).
   Suite 37 → 39, all green; gates re-run (§8, NF1 fix round): build
   exit 0, `dune test -j 1 test/karda/` exit 0, sweep unchanged
   154/53/101/0, fixture pins byte-identical. Commits: the repr fix and
   the tests (hashes in §8's NF1 fix-round record). The shape was
   fail-closed throughout (never accepted a bad spend).
11. **DISCOVERED at the NF1 fix round — FIXED at the ITEM11 fix round
   (controller ruling took the repr-consult-on-the-needle-path arm): a
   bound `tx`signatories` view as the NEEDLE of a list-left membership
   double-untagged through a different arm.**
   `s:tx`signatories; m:s in (datum`signatories); count:+/m;` checked
   green (`ok:`), but the fused `LInVec` emission sent the needle
   through `emit_as_data` — whose `LName` arm passed the variable
   through regardless of repr — and `vector_membership_fold` then
   applied its unconditional needle `PUnListData` to the view's
   ALREADY-UNTAGGED list: the pretty UPLC carried the illegitimate
   third `unListData` (reproduced at the fix round BEFORE the fix: the
   view's own decode, the needle re-untag, and the datum field's decode
   — `grep -c unListData` = **3**), so the residual failed the CEK on
   every context (`Failure("unListData: expected Data (DataList _)")`
   on the accept context). Direct `require[..., s in ...]` is refused
   located (`KARD-E2822`, a Boolean vector is not a scalar), so the
   shape was reachable only through a fused reduction. Same disease
   class as NF1, fail-closed throughout (never accepted a bad spend),
   and NOT touched by the NF1 diff. FIX (the ruling's repr-consult arm,
   the smallest change consistent with F1/NF1 — the needle path consults
   the SAME law the list side already did, through NF1's proven
   `emit_as_list` helper; the fold's unconditional needle untag is gone
   and its contract is now "the needle ARRIVES as the untagged list"):
   the `LInVec` arm normalizes the needle through `emit_as_list` (an
   `RData` datum-list field untags once there; an `RList` bound view
   passes through), so the walk consumes the untagged list exactly once
   — a non-list needle still fails the CEK at the first head/tail,
   fail-closed. Post-fix the same probe compiles with exactly TWO
   `unListData` (`grep -c unListData` = 2) and the lane suite proves
   the shape at the value level: `eval-bound-view-needle-sum` (needle
   present, 2-of-3 with minimum 2 → ACCEPT via `Eval.is_unit_success`;
   needle absent, 1-of-3 → REJECT on the require's value; a DIRECT
   `require[..., s in ...]` stays refused located `KARD-E2822` — only
   the fused-reduction path is affected). Suite 39 → 40, all green;
   gates re-run (§8, ITEM11 fix round): build exit 0,
   `dune test -j 1 test/karda/` exit 0, sweep unchanged 154/53/101/0,
   fixture pins byte-identical. Commits: the fix and the test (hashes
   in §8's ITEM11 fix-round record). Not attested in the corpus (no
   artifact binds `tx`signatories`, per the round-2 grep).
10. **Pre-existing flake noted (outside the ACL, unrelated to the
    fixes)**: one `dune test -j 1 --force test/karda/` run failed
    `karda-public-compile-profile:13:blueprint pluc output is contained`
    (`test/karda/public_compile_profile_suite.ml` — a pre-existing suite
    this lane never touched); it passed on every other run (the normal
    serialized gate twice, the suite in isolation 26/26, and a second
    `--force` run, all exit 0), so it is a transient, pluc-tooling
    flake, not a round-2 regression. Recorded per the COMMON-LAWS
    pre-existing-breakage clause.

## 8. Round-2 revise record

Reviewer: GLM-5.3 (round-1 dossier
`lode/critical-review/gap-closure-qr/qr-karda/REVIEW.md`, verdict REVISE);
round-2 controller rulings refined each finding. Every finding was
reproduced at the round-1 head BEFORE fixing (probes under `/tmp/qrk2/`,
same shapes as the dossier's), then fixed, then re-proven:

- **F1 (BLOCKING) — a bound integer-family datum field lost its
  `unIData` decode: FIXED by repr.** Repro: `d:datum`deadline;
  require["too early";d>=1000];` checked `ok:` exit 0 while the compiled
  pretty UPLC had `grep -c unIData` = **0** and line 34 fed the raw
  field cell (`lk_field_46_526`) straight to `lessThanEqualsInteger`.
  Fix: `preferred_repr` now types EVERY `LDatumField` `RData` (what
  `access_field_at` actually materializes), so a binding stores the raw
  Data cell under `RData` and `emit_as_int`'s `RData`-name branch decodes
  at the use — the same shape as the direct-use path. Post-fix probe:
  `unIData count: 1`, `[(builtin unIData) lk_field_46_558]` feeding the
  compare. Value-level test: `bound-datum-field-decodes` (accept at
  deadline 2000 / reject at 999, plus the `e:d` alias chain).
- **F2 (MINOR) — Boolean × unchecked datum field equality crashed
  unlocated: FIXED by located refusal.** Repro: `datum`isSealed=1b;`
  (ReferenceNftDatumV1) exited 1 with bare `locked_surface: emit_as_int
  on a non-integer operand`, no code, no position. Fix: the `ECmp`
  Eq/Ne checker refuses `(TBool, TUnknown)` / `(TUnknown, TBool)` with
  `KARD-E2823` located (no Boolean wire encoding is pinned for
  T_bool/T_data/T_value fields — the surface refuses rather than guesses,
  which is what the `ty_of_ftype` header always promised). Chose refusal
  over runtime validation because no Boolean Data encoding is pinned to
  validate against. Post-fix probe: `KARD-E2823 line 3, column 34-line 3,
  column 35: this comparison joins a Boolean with an unchecked datum
  field …`. Test: `bool-datum-field-equality` (code + line-4 span).
- **F3 (MINOR) — a doubly-aliased membership vector crashed unlocated:
  FIXED by transitive fusion.** Repro: `a:(datum`signatories) in
  tx`signatories; b:a; count:+/b;` exited 1 with bare `locked_surface:
  unbound name b` (the `EReduce` fusion followed one alias level; each
  `TBoolVec` link materializes nothing). Fix: the fusion walks `LName`
  chains transitively to the underlying `LInVec` (the check env is
  sequential, so the walk terminates; non-vector chains keep today's
  located refusals). Post-fix probe: checks `ok:` and lowers to the
  `lk_vec_*` fused fold; value-level test `doubly-aliased-vector-fuses`
  (2-of-3 accepts, 1-of-3 rejects).
- **F4 (MINOR, report accuracy) — "69 executables" prose: FIXED.** The
  real `test/karda/dune` count is 73 test actions (48 names-stanza
  executables + 25 individual `(test …)` stanzas), recounted statically
  at the round-2 head; §3 now states 73 and the suite is reported as
  37 cases (`Ran: 37 tests in: 0.87 seconds. OK`). The duplicate "## 5"
  section numbering was also repaired (§4 pins, §5 census, §6 retirement,
  §7 uncertainties, §8 this record, §9 register).
- **F5 (INFORMATIONAL) — the textual `owns` gate: RECORDED** as
  uncertainty 8 in §7; no code change, `output_file` admission stands.

Gates re-run at the round-2 head (all serialized): `dune build -j 1`
exit 0; `dune test -j 1 test/karda/` exit 0 (37/37 in the lane suite);
full `dune test -j 1` → 12 failing signatures, all in
`base-test-failures.txt`, `comm -13` empty (zero NEW); route sweep
`--langs karda` → 154 rows, HOLD 53 / IMPROVE 101 / REGRESS 0 (identical
to round 1 — the fixes touch only unattested shapes); the five fixture
sha256 pins byte-identical and the five route exits unchanged
(`karda check` still exit 0, `ok:`). Commits: `e3d892286` (the three
`locked_surface.ml` fixes), `1eb012bc6` (the three tests, 34 → 37), and
this report commit.

**NF1 fix round (post-ACCEPT, controller ruling).** NF1 (§7 item 9) was
reproduced first at the round-2 head (probe recompiled: check `ok:`,
pretty UPLC `unListData` ×2 at lines 71/73), then fixed by the ruling's
first arm — the repr lattice gains `RList` and `emit_as_list`'s `LName`
branch consults it like `emit_as_int`'s `RData` branch; post-fix the
same probe compiles with exactly ONE `unListData` (the view's own field
decode). Gates re-run at the fix head (all serialized): `dune build -j 1`
exit 0; `dune test -j 1 test/karda/` exit 0 (39/39 in the lane suite,
`Ran: 39 tests in: 0.75 seconds. OK`); route sweep `--langs karda` → 154
rows, HOLD 53 / IMPROVE 101 / REGRESS 0 (unchanged); the five fixture
sha256 pins byte-identical
(`e04afa5e…79e3c` cabol, `3a8ae2ce…36196` pascard, `964b9604…49d9` abas,
`ad279f33…d0b6153` karda, `a806be07…22ff5` clog). Commits: `03d591604`
(the repr fix), `41ab25fff` (the two tests, 37 → 39), and this report
commit. One NEW same-class defect was discovered by the fix worker and
disclosed as §7 item 11 (the needle-position double-untag, a different
emission arm, NOT touched by this diff) — subsequently fixed at the
ITEM11 fix round (below), fail-closed and unattested.

**ITEM11 fix round (post-NF1, controller ruling).** ITEM11 (§7 item 11)
was reproduced first at the NF1 fix head (probe recompiled: check
`ok:`, pretty UPLC `unListData` ×3 — the view's field decode, the
needle re-untag, the datum field's decode; the accept context
CEK-failed `unListData: expected Data (DataList _)`), then fixed by the
ruling's repr-consult arm — the `LInVec` arm routes the needle through
`emit_as_list` (the same repr consult the list side already made,
NF1's proven helper) and `vector_membership_fold`'s unconditional
needle `PUnListData` is gone (the needle ARRIVES as the untagged list;
a non-list still fails the CEK at the first head/tail, fail-closed).
Post-fix the same probe compiles with exactly TWO `unListData` and the
accept context succeeds as Unit. Gates re-run at the fix head (all
serialized): `dune build -j 1` exit 0; `dune test -j 1 test/karda/`
exit 0 (40/40 in the lane suite, `Ran: 40 tests in: 0.56 seconds. OK`);
route sweep `--langs karda` → 154 rows, HOLD 53 / IMPROVE 101 /
REGRESS 0 (unchanged); the five fixture sha256 pins byte-identical
(`e04afa5e…79e3c` cabol, `3a8ae2ce…36196` pascard, `964b9604…49d9`
abas, `ad279f33…d0b6153` karda, `a806be07…22ff5` clog). Commits: the
fix, the value-level test (39 → 40), and this report commit.

## 9. REGISTER PROPOSAL

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(controller applies; numbering continues KRD-01..KRD-21):

---

**KRD-22 — Route landing (2026-10-03, lane QR-karda): the base route
accepts the locked module form.** `karda check` (and compile / plan /
audit-normalize) accepts and lowers the locked q-shaped surface — the
route-landing item is closed, and checklist A6's
`accepted-pending-route` annotation is RETIRED for these forms (new
locked-form artifacts verify on the route directly):

- `/` slash comments (KRD-02 — `%` still refuses, located `KARD-E2800`);
- `imports:`PlutusV3`<Module>;` resolving through the installed module
  set (KRD-14; unknown modules refuse `KARD-E2810`, undeclared types
  `KARD-E2830`);
- policy lambdas `{[tx;datum] … }` with two-argument
  `require["msg";cond];` (KRD-07 — one scalar Boolean; an unreduced
  membership VECTOR refuses `KARD-E2822`);
- symbol-key lookup and the index-at-depth validity views
  `tx[`validity;`from]` / `tx[`validity;`to]` (KRD-06/KRD-09 and the
  T-K upper-bound law: an infinite lower bound rejects on access, an
  infinite upper bound makes every fence FALSE);
- membership `in` (KRD-10 — the complete no-cap validated walk;
  list-left membership is the KRD-08 threshold vector, consumed only by
  a fused `+/` / `&/` reduction);
- comparisons `>` `>=` `<` `<=` `=` `<>` — ordering is integer-width
  only (PosixTime/integer; byte arrays have only bytewise equality,
  `KARD-E2823` on cross-unit), equality is bytewise on bytes; a Boolean
  NEVER equals an unchecked datum field (no pinned Boolean wire
  encoding — `KARD-E2823` located, round 2);
- `&` `|`, and `+` on integer widths (the CU-039:88
  `(datum`waitTime)+datum`lockTime` window fence — this is the
  q-surface's attested addition, distinct from KRD-21's canonical-route
  arithmetic law, which stays as written);
- `1b`/`0b` atoms, the `spendingValidator[M.T; policy]` combinator
  (fixes purpose, required-Just datum presence, and the datum's Constr
  tag + exact arity — absent/malformed datums reject fail-closed), and
  the `exportValidator[`name; value]` registration (KRD-05).

DO (the locked fixture's own shape, now route-verified):

```
/ Pure business logic receives checked TxInfo and VestingDatum values.
imports:`PlutusV3`VestingDatumV1;
claimLogic:{[tx;datum]
  require["unauthorized";(datum`beneficiary) in tx`signatories];
  require["too early";tx[`validity;`from]>=datum`deadline];
  1b
 };
compiledValidator:PlutusV3.spendingValidator[
  VestingDatumV1.VestingDatum;
  claimLogic
 ];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

DON'T: write `module`/`constrType`/`cast` in an artifact (module-side
vocabulary — imports resolve through the installed module set; the census
attests them only inside comments); call a helper lambda (`f[…]` refuses
`KARD-E2829` — helpers are registered records, "contract records, not
entries", until a call is attested); comment with `%` (`KARD-E2800`,
KRD-02); compare a Boolean with an unchecked datum field (`KARD-E2823`
located — no Boolean wire encoding is pinned; round 2); or register no
entry (a KRD-17 no-export posture refuses `KARD-E2832` — it records the
gap in LIMITATIONS, it does not check green).

---

*Prepared by the QR-karda lane worker (GLM-5.3-Flash); expect an
independent GLM-5.3 review per COMMON-LAWS.*
