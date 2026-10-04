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

## 2. Semantics table (forms accepted)

| Form (surface spelling) | Argument types | Result | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|
| `/ comment` (line start / after whitespace; `//` after whitespace) | — | — | dropped by the lexer | `%` is NOT a comment: `KARD-E2800` located (KRD-02) |
| `imports:`PlutusV3`<Module>;` | module names (backtick symbol vector) | resolved schemas | resolves through `Family_datums` (the mined installed module set) | unknown module: `KARD-E2810` located; `KARD-E2830` when the combinator's type is not declared by the module (shape-unrecorded) |
| `name:{[p1;…;pn] stmts };` (policy + helper lambdas) | params; policy = exactly `[tx;datum]` | the trailing expression (or last binding) | helpers are checked records (closed names, no type discipline); the policy is typed and lowered | unknown name: `KARD-E2821` (no global fallback, KRD-06); user-lambda application: `KARD-E2829` (unattested) |
| `require["msg";cond];` | one scalar Boolean cond | abort-on-false sequence step | `if cond then continue else TError "msg"` at the statement's span | non-scalar: `KARD-E2822` (a membership VECTOR must reduce first, KRD-07/KRD-08) |
| `datum`field` | the declared datum type's fields (schema-typed) | Data (bytes/int width by the mined field type) | `access_field_at datum_flds index` (UnIData at integer uses) | unknown key: `KARD-E2826` located (no fallback, KRD-06); non-integer field at an integer use: CEK failure (fail-closed) |
| `tx`signatories` | the checked TxInfo (field 8) | the signatory Data list | `extract_txinfo_field` + `PUnListData` | non-list: CEK failure (fail-closed) |
| `tx[`validity;`from]` / `tx[`validity;`to]` | the tx parameter | PosixTime (effective finite bound) | mirrors value_view's documented walk: closed t→t, open t→t+1 (lower) / t−1 (upper); KRD-06/KRD-09/T-K | infinite/malformed LOWER bound rejects on access (TError); infinite UPPER bound makes every fence FALSE (fail-closed, never a sentinel) |
| `x in y` | left bytes (or byte list) × right signatory list | scalar Boolean; list-left = Boolean vector | complete no-cap walk of the signatory list, every element validated (PUnBData) before the result is used (KRD-10) | list-left vectors are consumable ONLY by a reduction (fused); malformed signers fail the walk (reject) |
| `+/v` / `&/v` | Boolean vector (fused membership) or unknown-width integer list | count (int) / all-hold (bool) | one no-cap fold (empty vector: count 0, vacuous hold — the corpus's recorded readings) | `+/` over a scalar Boolean: `KARD-E2828`; non-list operand: CEK failure |
| `>` `>=` `<` `<=` `=` `<>` | integer widths (PosixTime/integer) for ordering; same-family (bytes bytewise, per CU-165) for equality | Boolean | PLt/PLte/PEq on UnIData'd widths; PEqualsData on bytes | cross-unit (PosixTime×bytes, bool×int …): `KARD-E2823` located (KRD-09); byte-array ORDERING refuses (no locked comparison) |
| `&` `|`, `+` | Booleans / integer widths | Boolean / width | short-circuit TIf chains; PAdd | vector×scalar composition refuses `KARD-E2823` (reduce first); non-integer `+` refuses |
| `1b` / `0b` | — | Boolean atom | `VBool` | the policy's final `0b` rejects every spend (the combinator boundary) |
| `c:PlutusV3.spendingValidator[M.T; policy];` | imported module M + declared type T (tag, exact arity); policy lambda `[tx;datum]` | the spending entry | ScriptContext decode → spending ScriptInfo (Constr 1) → required-Just datum → tag + exact-arity check → policy | datum absent (Nothing): TError; wrong tag/arity: TError ("the combinator fixes datum type", fail-closed); non-spending ScriptInfo: TError; policy arity ≠ 2: `KARD-E2830` |
| `PlutusV3.exportValidator[`name; value];` | the combinator binding | registers the one entry | the residual is the named policy behind the combinator | missing/multiple exports or a non-combinator value: `KARD-E2832`/`KARD-E2831` (KRD-05) |

## 3. Test evidence

`test/karda/test_karda_locked_route.ml` — 34 cases, ALL GREEN
(`dune test -j 1 test/karda/` = 69 executables OK, exit 0; this suite:
`Ran: 34 tests in: 1.08 seconds. OK`):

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

Gate commands (all serialized, `DUNE_CACHE=enabled direnv exec . …`):

- `dune build -j 1` — exit 0.
- `dune test -j 1 test/karda/` — exit 0; 69 executables, all `OK`.
- Full `dune test -j 1` — 12 failing signatures
  (`constant provenance:6/7`, `CPS producer seams:0/1/10/11/12/13`,
  `flagship-envelope:5`, `pascard-pc03-installed-api:0`,
  `test_blaster_theorem_keywords:2`, `threshold-v2:15`) — every one in
  `base-test-failures.txt`; **zero NEW signatures** (`comm -13` empty).
  The base set's `a4g-fc05-residual:12` did NOT fail on this tree (the
  branch point carries the merged W1/W2 lanes; recorded, not claimed as a
  fix).
- `python3 scripts/test/family/route_sweep.py --langs karda` — **154 rows:
  IMPROVE 101, HOLD 53, REGRESS 0** (exit 0 — the sweep's expected
  direction is IMPROVE; REGRESS would fail the gate).

## 4. Fixture pin check

Before and after are byte-identical (all five):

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

## 5. GAP-class retirement claim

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

## 6. Uncertainties / findings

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
4. **Addition (`+`) on the q-surface vs the M-K amendment.** KRD-21 (M-K,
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
   failure-set ledger.

## 7. REGISTER PROPOSAL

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
  `KARD-E2823` on cross-unit), equality is bytewise on bytes;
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
KRD-02); or register no entry (a KRD-17 no-export posture refuses
`KARD-E2832` — it records the gap in LIMITATIONS, it does not check
green).

---

*Prepared by the QR-karda lane worker (GLM-5.3-Flash); expect an
independent GLM-5.3 review per COMMON-LAWS.*
