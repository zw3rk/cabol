# QR-cabol lane report — cabol route landing (accept the locked FC01 surface)

Lane: QR-cabol · worktree `cabol-qr-cabol-gap01` · branch
`family/qr-cabol-gap01` · base `b85d08649` (W2-final). WO:
`work-orders/WO-QR-cabol.md` (controller repo). Status at submission:
**done** — the base `parse` route accepts the locked fixture (exit 0,
bytes unchanged), 130/154 recorded-rejected corpus rows now parse clean
(sweep IMPROVE), zero regressions.

## 0. ACL amendments (controller ruling recorded)

WO-QR-cabol.md names the lane ACL as `src/cabol/` + `test/cabol/`; neither
directory exists (the four family frontends have `src/<lang>/` packages;
cabol's surface lives in the substrate). Escalated before any edit;
controller ruling **dwfq-2d399863-1** amended the ACL to the cabol
substrate ACL, per the WO generator's own note
(`work-orders/gen-w2.py:45-47`: "there is no src/cabol/ — the cabol
surface lives in src/cps (+ src/parser for new spellings) with root-level
test files (as W1's V-C lane correctly used)") and the V-C merge
precedent (c1fdcb4a1):

1. `src/parser/` (grammar/lexer);
2. `src/cps/` + `src/validation/` only if accepted forms need
   checking/lowering (validation: untouched; cps: one additive registry
   primitive, §3);
3. root-level cabol test files — new `test/test_qr_route_landing.ml` +
   additive `test/dune` stanza (the V-C ratification pattern);
4. this report.

Everything else in the WO stands. `src/common/` (the AST) stayed
untouched — see §5 for the design consequence.

## 1. Summary

The locked fixture `test/family/locked_fc01/family_vesting_claim.cabol`
now `parse`es with **exit 0** through the unmodified CLI route
(`dune exec cabol -- parse …`), its bytes unchanged
(sha256 `e04afa5e…` before and after, §4). Acceptance is per-form
additive: each locked/corpus spelling got its own grammar production,
gated on the exact spelling (no blanket mode flag); every pre-existing
production keeps its shape, its priority position, and its lowering.
The other four languages' locked fixtures keep exit 1; FC00–FC07 keep
exit 0; the pre-lock corpus sample flips 130 rows to parsed-clean and
regresses zero.

Commit list (all on `family/qr-cabol-gap01`, no trailers, not pushed):

- `70bf57bc0` — route landing: locked-surface forms (tagged LINKAGE,
  typed usages, OPTIONAL-after-TAG, OCCURS DYNAMIC, integer levels +
  PARSE-041 guard, `*>` inline tails, TIME-RANGE as an entry name,
  PROCEDURE DIVISION USING, OMITTED conditions, qualified VALIDATE
  forms, `validate-time-at-or-after` primitive).
- `79f0a5e48` — `test/test_qr_route_landing.ml` (value-level route
  tests) + `test/dune` stanza.
- `a766d15b4` — strict upper fence (`IS BEFORE`) accepts a qualified
  bound and the locked qualified subject (corpus spelling, CBL-31).
- `90af8231e` + `7e65c37ed` — fixture lookup for the route test:
  candidate cwds, then the upward walk (dune ignores
  `(action (chdir …))` inside a `(test)` stanza and runs from the
  build dir).
- `e7f8c329e` — corpus-form round: `USAGE DATA OPTIONAL.` (OPTIONAL
  without a TAG), `IS GREATER/LESS THAN OR EQUAL TO` word forms,
  qualified `EVALUATE MATCHING` scrutinee, `TX-INPUT` as a data-entry
  name; conflict-audit comment updated.
- `2bfccf675` — this report.

Files touched: `src/parser/parser.mly`, `src/parser/lexer.mll`,
`src/cps/transform.ml`, `src/cps/transform_validate.ml`,
`src/cps/transform_validate.mli`, `test/test_qr_route_landing.ml` (new),
`test/dune` (one additive stanza), this report. No other file changed;
`src/common/`, `src/backend/`, `src/validation/` untouched.

## 2. Semantics table (accepted forms)

Carrier discipline: the shared AST (`src/common/ast.ml`) is outside the
lane ACL, so every new spelling maps onto an existing AST carrier —
nearest-honest where one exists, checked-and-dropped where the datum is
boundary documentation, and fail-closed where a silent carrier would lie.
Each row's lowering note is the exact post-landing compile semantics.

| Locked/corpus spelling | Argument / position | AST carrier | Lowering after landing | Missing/malformed failure mode |
|---|---|---|---|---|
| `USAGE DATA TAG n` on a LINKAGE record (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.`) | record level | usage n/a (record-level clause; checked `USAGE` `DATA` `TAG` `INT`, dropped) | none — the V3 preamble destructures the fixed purpose shapes; the tag documents the boundary (CBL-09) | misspelled keyword → PARSE-001 located at the word |
| `USAGE DATA TAG n` on an entry (`02 TX-INFO USAGE DATA TAG 0.`) | after `USAGE`/`usage_type` | `usage = Some Data` (exact); tag value dropped | as a `Data` group today | as above |
| `… TAG n OPTIONAL.` / `USAGE DATA OPTIONAL.` | after tag / after usage | optional marker dropped (no ADT carrier) | group as today | `OPTIONALLY` → PARSE-001 at the word |
| `USAGE PAYMENT-KEY-HASH` | usage position | `Blockchain PKH` (same 28-byte key hash) | identical to the existing `USAGE PKH` lowering | unknown usage still PARSE-005 |
| `USAGE POSIX-TIME` | usage position | `Blockchain Timestamp` (POSIX ms time) | identical to `USAGE TIMESTAMP` | as above |
| `USAGE POSIX-TIME-RANGE` | usage position | `Data` (the validity interval is a Data structure, not a scalar; the `VALIDATE TIME-RANGE` verb binds the field by name per CBL-18) | opaque Data | as above |
| `USAGE BYTE-STRING` | usage position | `OctetVector` (raw bytes) | identical to `USAGE OCTET-VECTOR` | as above |
| `USAGE INTEGER` | usage position | `Comp5` | as a COMP-5 integer today | as above |
| `OCCURS DYNAMIC` | occurrence clause (shares one grammar slot with `OCCURS n TIMES` — two adjacent option slots would let Menhir's default shift commit the fixed reading) | dropped → `occurs = None` | the unbounded list walks today's lowering already implements (no invented bound — an invented fixed bound would corrupt the bounded scans) | `OCCURS FAST` → PARSE-001 "Expected DYNAMIC" at the word |
| Integer entry levels `02`–`06` | entry level | `2→Level05, 3→Level10, 4→Level15, 5→Level05, 6→Level10` (order-preserving within the locked 01–04 family; 5/6 identity for the col≥20 lexings) | the hierarchy builder nests them exactly as the token levels | outside 02–06 → PARSE-042 located; a desugar that would re-nest (e.g. a 04 group with a 05 child) → PARSE-041 located at the offending entry, never a silently mis-nested tree |
| `*> …` inline comment tail | anywhere after tokens | none (lexer skip) | skipped | — (a bare `*` after tokens stays MULTIPLY per DEF-C-10/M-C; only the `*>` digraph comments) |
| `TIME-RANGE` / `TX-INPUT` as data-entry names | name position | spelled back to `"TIME-RANGE"` / `"TX-INPUT"` | field binds by name (CBL-18) | — |
| `PROCEDURE DIVISION USING <record>.` | division header | dropped (context binds by purpose) | none (LOCK:45, CBL-06) | — |
| `IF x IS [NOT] OMITTED` | condition | `CondIdentifier ("OMITTED", x)` / `CondNot …` — the 88-level condition-name shape | **fail-closed at compile**: `UndefinedCondition` raised by the existing lowering (test-pinned). The lock fixture's omission test parses; compiling it refuses until the locked-surface lowering lane lands real semantics — never a silently-true omission test | `IS NOT GONE` → PARSE-001 "Expected OMITTED" |
| `VALIDATE SIGNATURE OF s [OF rec]* [USING TX-INFO OF SCRIPT-CONTEXT]` | statement | `ValidateSignature s` (base name; USING tail spell-checked, dropped) | identical to the canonical bare form — the signer resolves hierarchically by name (FC01 precedent; the tail names the one implicit context). Disclosure: a name collision between records resolves to the first hierarchical match, same as today's bare spelling | `USING WRONG-INFO …` → PARSE-001 "Expected TX-INFO" |
| `VALIDATE TIME-RANGE [OF TX-INFO [OF SCRIPT-CONTEXT]] IS AFTER <operand>` | statement | `ValidateTimeAfter <base name>` | strict lower fence, unchanged lowering (`deadline < effective start`) | non-name bound → PARSE-001 located |
| `… IS AT OR AFTER <operand>` | statement | `CallStmt "validate-time-at-or-after" [operand]` (desugar; ADT is outside ACL — the T-C lane pattern) | **new primitive**: accepts iff the range's effective inclusive lower endpoint ≥ bound (CBL-27's inclusive reading); NegInf/PosInf → TError fail-closed; compiles end-to-end (test-pinned) | malformed use → located CALL-usage diagnostic |
| `… IS BEFORE <operand>` | statement | `ValidateTimeBefore <base name>` | strict upper fence, unchanged lowering (CBL-31) | as IS AFTER |
| `IS GREATER/LESS THAN OR EQUAL TO` | comparison operator | `NotLessThan` / `NotGreaterThan` (same readings as the `>=`/`<=` glyphs) | unchanged compare lowering | — |
| `EVALUATE MATCHING <field> OF <record>` | scrutinee | `EvaluateMatchingStmt { scrutinee = base name }` | identical to the bare-scrutinee lowering (hierarchical by name) | — |

## 3. Test evidence

New `test/test_qr_route_landing.ml` — 24 OUnit cases, all green
(`Ran: 24 tests … OK` from the workspace root and from the dune build
dir; run commands: `dune build -j 1 test/test_qr_route_landing.exe`,
`dune exec test/test_qr_route_landing.exe`, and under the full
`dune test -j 1` runner). Coverage: the locked fixture through
`Parse.parse_and_validate_file` with its recorded identity; per-form
minimal programs asserted on AST values (carrier choices pinned:
`Blockchain PKH`, `Blockchain Timestamp`, `Data`, `OctetVector`,
`Comp5`, `occurs = None`, faithful 02/03/04 nesting, the OMITTED
desugar shape, the at-or-after CALL desugar with its qualified bound);
the inclusive fence driven through the full parse→CPS→UPLC pipeline;
the OMITTED condition proven **fail-closed at compile** (the CPS
transform raises); bare `*` still MULTIPLY; located diagnostics
(PARSE-041 at the offending entry, PARSE-042, PARSE-001 at the wrong
word for malformed TAG/OPTIONAL/DYNAMIC/OMITTED/USING spellings,
PARSE-005 preserved). Diagnostic positions asserted in the tests were
taken from actual route output, not computed.

Gates (all serialized `DUNE_CACHE=enabled … -j 1` on the lane branch):

- `dune build -j 1` — clean (exit 0) at every commit.
- Full `dune test -j 1` — four runs. **Definitive run 4: zero NEW
  failing signatures** vs the recorded base set
  (`lode/language-family/gap-closure-2026-10-03/base-test-failures.txt`)
  — 12 signatures observed, all in the base record; the base record's
  13th (`a4g-fc05-residual:12`) passed this run (it failed run 1 only —
  flake under the one-rerun law, recorded honestly). The intermediate
  runs surfaced two signatures that investigations cleared, per §6: the
  lane's own fixture test (runs 1/3) failed on runner-cwd path
  resolution until `90af8231e`+walker (green runs 2/4), and the C07
  FIX3 position test (run 3) reproduces its failure at the branch base
  standalone (LOCK-canary-verified) — order-dependent, pre-existing,
  outside this lane's ACL — and was green in runs 1/2/4.
- `python3 scripts/test/family/route_sweep.py --langs cabol` — exit 0:
  **154 rows: HOLD 24, IMPROVE 130, REGRESS 0** (sweep output above;
  IMPROVE is the designed direction).
- FC00–FC07 `dune exec cabol -- parse examples/family/contracts/FC0*/cabol/ref.cabol`
  — exit 0 ×8 before and after.
- Corpus evidence (WO method constraint 5): all 154 `.cabol` rows
  recorded `parse-rejected-route-prelock` in their VERIFICATION.md were
  run through the route at HEAD: **130 parse clean**; 24 still reject,
  and a canary-guarded base run (LOCK exit 1 at base / 0 at head)
  confirms **all 24 reject at the branch base too** — zero rows that
  parsed at base now reject. First-error classes of the 24: 10 ×
  PARSE-041 level-guard (my fail-closed guard on unrepresentable
  nesting, e.g. CU-011's `05 DONATION`/`06 DONOR`), 5 × qualified-list
  `CONTAINS`, 1 × bare `NOT GREATER THAN`, 3 × `MOVE 9223372036854775807`
  (2^63−1 literal), 5 × `INSPECT TX-INPUT` — all pre-existing
  grammar/lexer classes at base, none LOCK-pinned spellings.
- `make test-golden-uplc` / `make compile-examples`: **not run** — the
  WO does not flag codegen impact for this lane (route landing); the
  lane touched no existing lowering (one new registry primitive,
  unreachable from pre-lock programs), and the I-C report records both
  targets red at base, so a red/red diff would prove nothing here. The
  full-suite run covers the compile-path tests that exist as tests.

## 4. Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— before (baseline step) and after (final gate step): **byte-identical**,
including the locked cabol fixture
`e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
(the style-guide pin).

Route exits (corrected zsh word-splitting; the first baseline loop had a
`set -- $cmd` splitting artifact — the base rejection facts themselves
match HARNESS.md and the style-guide A6 record):

| fixture route | before | after |
|---|---|---|
| `cabol parse …claim.cabol` | 1 (`Unknown keyword '0'` at 10:36) | **0** (`Successfully parsed`) — the designed flip |
| `pascard parse …claim.pascard` | 1 | 1 (unchanged) |
| `adabasic parse …claim.abas` | 1 | 1 (unchanged) |
| `karda check …claim.karda` | 1 | 1 (unchanged) |
| `cardalog check …claim.clog` | 1 | 1 (unchanged) |

## 5. GAP-class retirement claim

Retires the GAP-ANALYSIS §9 item **"Route landing + 618-row
re-verification"** for the cabol column: the locked surface spellings
(CBL-09 tagged positional LINKAGE with typed USAGEs / OPTIONAL /
OCCURS DYNAMIC, CBL-12 qualified `OF` access on the locked forms,
CBL-17/CBL-18 locked VALIDATE spellings) are accepted by the base
`parse` route, unblocking the campaign's `accepted-pending-route`
mechanical state — the sweep's 130 IMPROVE rows are the lane's direct
contribution to the 618-row re-verification (the post-merge sweep
measures the full 770).

Narrows the A6 caveat (`sections/cabol.md`, "Surface-baseline caveat"):
the locked forms are no longer "expected to be rejected by today's
route"; new artifacts spell them and parse. Does NOT retire: the
locked-surface **compile** goal (the migration campaign's "one raw
Plutus V3 Data argument and actual UPLC Unit on success") — the OMITTED
condition and the dropped tag/optional carriers fail closed or lower as
disclosed above, and that lane still owns them.

## 6. Uncertainties / findings

1. **AST carriers are least-lying, not exact** (disclosed per row in
   §2): TAG values, the OPTIONAL marker, and OCCURS DYNAMIC have no
   carrier in `src/common/ast.ml` (outside every ACL this lane could
   get). Tag/optional are checked-and-dropped; OCCURS DYNAMIC maps to
   "no fixed bound", which is the safe existing lowering. Programs
   using these spellings parse; their compile semantics are the
   pre-locked shapes until the locked-surface lowering lane extends the
   AST. The one place a silent carrier would have lied — reusing
   `field_index` for TAG — would have corrupted real txInfo positions
   (`field_analysis.ml:81`) and was rejected.
2. **The OMITTED condition is parse-accept, compile-fail-closed**
   (test-pinned). Giving it real semantics requires preamble surgery
   (binding the Maybe-datum into body scope) — explicitly beyond
   "parser-level acceptance is the core" (controller ruling). Fail-open
   was never on the table.
3. **Level numbers**: the ADT cannot express COBOL's 02–49 faithfully
   alongside the token levels; the lane accepts 02–06 (LOCK uses 01–04;
   corpus reaches 06) behind the PARSE-041 nesting guard, which refuses
   (~13% of artifacts, e.g. the 04→05-token pattern) rather than accept
   a mis-nested tree. Deeper integers refuse with PARSE-042. The
   faithful fix is an AST change (true integer levels) — recorded for
   the locked-surface lane.
4. **24-row residual rejection classes are pre-existing** (canary-
   verified at the branch base): qualified-list CONTAINS, bare
   `NOT GREATER THAN`, the 2^63−1 MOVE literal, `INSPECT TX-INPUT`
   (keyword-as-name in *inspect-target* position — my name fix covers
   data-entry names only), and the PARSE-041 guard itself. The
   bare-condition vs qualified-operand r/resolution family is
   documented in the grammar header as load-bearing; moving those
   productions is its own high-risk change, not route-landing scope.
5. **Full-suite failure-set accounting** (runs 1–4): the lane's own
   fixture test failed runs 1 and 3 on runner-cwd resolution
   (dune ignores `chdir` actions in `(test)` stanzas) — fixed in
   `90af8231e` plus the upward-walking lookup (green in runs 2 and 4).
   `reg-c07-lexer-columns` FIX3 failed run 3 and reproduces standalone
   at the **branch base** as well (LOCK-canary-guarded base run:
   base LOCK=1 with the same C07 failure; head LOCK=0) — its FIX3
   probes share one temp-file path and are order/cache dependent; it is
   absent from the base-failures record (recorded on an earlier tree,
   afeeb096 family / 1f60b1cfe re-derivation), green in runs 1/2/4, and
   not fixable inside this lane's ACL (the C07 test file is not this
   lane's). `a4g-fc05-residual:12` failed run 1 only (flake; green in
   runs 2–4). **Definitive run 4: zero lane-caused signatures.**
6. **Grammar conflict budget**: Menhir counts moved 5→10 s/r states
   (7→12 conflicts) and 6→8 r/r states (180→220 conflicts); the delta
   accounting and its rationale are in the re-audited header comment
   (`src/parser/parser.mly`). The existing resolutions the 2026-06-18
   audit pins are behaviorally verified by the suite (condbool,
   parser pins) and FC×8.
7. **Not run**: `make test-golden-uplc`, `make compile-examples`
   (rationale in §3). No lake/Lean commands (none needed).

## 7. REGISTER PROPOSAL

Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`
(controller-owned file). Numbering continues after CBL-30; cite as
**CBL-33** (CBL-31 is taken by the W2 lanes' time-fence/identity/arithmetic
rows).

---

**CBL-33 — The locked surface parses; spell it as LOCK spells it.**
The base `parse` route accepts the locked FC01 surface (QR lane,
2026-10-04): tagged positional LINKAGE (`USAGE DATA TAG n [OPTIONAL]`,
`FILLER USAGE DATA.` with `*>` tails), typed USAGEs
(`PAYMENT-KEY-HASH`, `POSIX-TIME`, `POSIX-TIME-RANGE`, `BYTE-STRING`,
`INTEGER`), `OCCURS DYNAMIC`, integer entry levels `02`–`06`,
`PROCEDURE DIVISION USING SCRIPT-CONTEXT.`, `IF x IS [NOT] OMITTED`,
`VALIDATE SIGNATURE OF s [OF rec]* [USING TX-INFO OF SCRIPT-CONTEXT]`,
`VALIDATE TIME-RANGE [OF TX-INFO [OF SCRIPT-CONTEXT]] IS [AT OR]
AFTER/BEFORE <operand>`, `IS GREATER/LESS THAN OR EQUAL TO`, and
qualified `EVALUATE MATCHING` scrutinees. The A6 caveat is retired for
these spellings: a new artifact that spells them parses; never record
`accepted-pending-route` for one again. Two boundaries stay pinned:
(a) **the route is not the compiler** — `IS [NOT] OMITTED` parses but
fails closed at compile until the locked-surface lowering lane lands
(CBL-28(b) posture; never work around it with a condition-name or a
sentinel), and the level-number family must stay internally consistent
(01/02/03/04 or 01/05/10/15 — a mixed record like a 04 group with a 05
child is refused with PARSE-041 rather than accepted with a re-nested
tree); (b) the bare `*` after tokens is still MULTIPLY — only the `*>`
digraph comments (DEF-C-10 stands as amended).

DO (LOCK:10-22 shape, parses exit 0 at HEAD):

```cobol
      * ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 FILLER         USAGE DATA. *> inputs
             03 SIGNATORY
                PIC X(28) USAGE PAYMENT-KEY-HASH
                OCCURS DYNAMIC.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       CLAIM.
           IF VESTING-DATUM IS NOT OMITTED
               VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM
                   USING TX-INFO OF SCRIPT-CONTEXT
               VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT
                   IS AT OR AFTER DEADLINE OF VESTING-DATUM
               ACCEPT
           END-IF.
```

DON'T: mix level families inside one record (04 parent, 05 child —
PARSE-041, located); spell the omission test as a declared 88-level or
sentinel compare to dodge the compile fail-closed; write a bare `*`
where the `*>` digraph is meant (`COMPUTE X = A * B` is multiply at any
column); or record `accepted-pending-route` for any spelling CBL-33
lists.

---

*Checks run for this report: §3's commands (serialized `-j 1` builds
and tests, the four full-suite runs, the route sweep with its HOLD/
IMPROVE/REGRESS line, the canary-guarded base comparisons for the
corpus residual and the C07 question), §4's pin diff and corrected
route-exit table, FC×8 before/after. Every number above was produced by
a command in this lane session.*
