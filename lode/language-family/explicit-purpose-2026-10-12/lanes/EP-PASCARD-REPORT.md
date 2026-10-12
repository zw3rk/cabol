## Progress

Status: BLOCKED
- Done: M1, M2, M3 COMPLETE. M4 done except deletions: 24 M4
  tests green; no Plutus_v3 import in ep_*; UPLC 177579->177547.
- s6 lane suite: green except 2 standing size pins on other
  routes (flagship-envelope, threshold-v2; zero locked refs).
- BLOCKED on M4 deletions: state machine still parses locked
  sources (qr:299); E2320/E2321 pins (qr:377-393); conflicts pin;
  no separable locked Datum_bound use (only older route).

## M1 — locked fixture compiles, real casts

New compiler (all <1000 lines): ep_syntax, ep_lex (no global state),
ep_parse (program + unit entries), ep_check, ep_units (embedded
VestingDatumV1 + PlutusV3 OCaml table), ep_decode (generic builders
moved verbatim from value_predicates + strict V3 walks), ep_lower
(cast-ordered CPS), ep_compile (dispatch/check/compile). Dispatch (M1):
uses + params-ScriptContext + >=2 `as`, no type/purpose/with; parse
stays Menhir. value_predicates aliases Ep_decode (shrinks 1945 lines).
Checks: signed at/after deadline accepts; unsigned/early/Nothing/
malformed-datum/malformed-info/5 purposes reject. Strictness diffs vs
old-A (each: old accepts, new rejects): non-bytes/short signatory
after match; short signed datum pkh; extra datum field. Old-B (claim)
matches new on all well-formed probes. UPLC: new 167834 B vs old
claim 119481 B. Choices: 28-byte signatories; TxId any bytes; TxInfo
upper bound arity-checked, payload opaque.

## M2 — three purpose forms, expressions

R1 (no params, single accept) ignores its argument: accepts all six
+ malformed script info + non-constr junk. R2 (params, no casts) legs
read TxInfo paths, consts, literals; no purpose check (WO timelock
accepts all six at 1790000000, rejects below). A Datum read without
the cast is refused (E008): WO M2 + lane-rules R2 overrule the prior
decode-on-demand draft (2 tests-first cases rewritten). Named: one
purpose cast (minting pinned: own accepts, five + malformed reject);
a second conflicting cast is E011. Expressions: int/const operands,
if/else (via lower.ml), and/or/not, comparisons, subranges (LD-P4,
range-checked at decode), in-file LD-P2 sections, LD-P3 consts.
Dispatch: locked/named (uses + params-SC + 2 as, or 1 naming a known
purpose), R1 (plutus, no params/uses/casts), R2 (uses + params-SC, 0
casts); old-spelling type sections, purpose lines and with stay
legacy.
Legacy fix (one old-route change): Cps branches gate a WRITTEN
purpose on plutus-targeted programs (Purpose_gate); others keep
prior behavior. 14 corpus artifacts now check: CU-001 -025 -026
-064 -081 -083 -084 -086 -087 -104(minting) -113 -124 -152 -207
(dir examples/corpus-idiomatic/cardano-2026-08-29/). Verified by
pre/post UPLC byte-diff (117 files; only these 14 differ).

## M3 — functions, procedures, units

Routines inline at AST level (new ep_routine ~450 lines, before
check): procedure calls splice substituted bodies; function calls
substitute the result expr. Checker/lowering untouched (ep_check was
over budget; resolve_uses moved OUT to ep_units, net shrink).
Procedures hold policy statements; functions hold one `F := <expr>;`
(checked return kind; bare Boolean/value types). No calls/casts in
bodies; calls sit as whole main statements; params are values; arg
kinds surface at E008. WO checks: procedure fixture keeps M1
verdicts; tmpdir unit works; bad field -> E012; wrong ctor rejects
at run time. Units: `<sourcedir>/X.pasunit`, then embedded (V1);
PlutusV3 stays a table; unknown is E003.

## M4 — PlutusV3 as PasCard unit (BLOCKED on deletions)

Schema-as-data (WO deviation: no case/traversal in programs; the WO
guessed decode-in-Pascal but the checks only fix where schema lives).
The unit declares every V3 name, tag, arity, index, signature and
prim linkage; OCaml keeps generic Data validators + named prims fed
from the unit. Bar met: no Plutus_v3 import in ep_* (grep-clean);
validated-fixed arities (context 3, option 0/1, range/bound 2) are
assumed in lowering, everything else is a parameter. UPLC (CLI
compile, wc -c): fixture 177579 -> 177547, claim 119481, A 34757.
Deletions BLOCKED: parse has no Ep route (product_compile.ml:874),
so deleting parser.mly:325-656 breaks qr:299 + E2320/E2321 pins +
conflicts pin; Datum_bound serves only the older route (WO M1).

## Diagnostics

New range PASC-EP-E001 lex, E002 parse, E003 unknown unit, E004
duplicate unit, E005 unknown type/member, E006 as-type mismatch, E007
dominance/binding, E008 bad require (incl. R2 Datum read without the
cast), E009 bad cast, E010 params/plutus, E011 purpose conflict,
E012 unit broken, E013 type/const-section error, E014 routine
structure/call error, E099 internal.
Nothing-vs-malformed pinned on CPS (backend drops TError text).

## Provisional spellings

Unit wrapper `unit U; interface type ... implementation end.` (design
gives no unit text); kept in ep_parse.parse_unit + the .pasunit file.

## Changed assertions

test_qr: fail-closed -> compiles (M1 flip). test_pc03 re-pinned M1
+M3+M4 (new private units move wrapper CRC; signatures unchanged).
M2 rewrites: r2 verdicts -> E008; subrange R2 -> locked; E2319 test
-> gating test. M4 keeps the StartsAfter alias as a unit routine.
No language test weakened.

## Commands

Lane cmd: dune build -j 1 @install && dune test -j 1
--no-buffer --display=quiet test/pascard. Focused OK: m4 24, m3
10, m2 13, m1 10, units 21, qr 11, pc03 3. Lane green except 2
standing size pins on other routes (flagship-envelope, v2
envelopes; zero locked refs; pre-date this session).

## Open problems

Pre-existing (identical at base/M1, not this lane):
flagship-envelope:5 (FC01 pretty 245323 vs pin 243781),
threshold-v2:15 (FC03 pretty envelope); dispatch sweep green.

## Review (controller: Claude Opus 5.5, 2026-10-12, at e47a0dea0)

This section does not count toward the report's line limit.

Result: M1, M2 and M3 hold. M4 holds for its check (the unit text drives
the compiler). Its deletion clause is not done, and the reviewer agrees
that it needs the user's word (see the end). Four findings, P-1 to P-4.

Checked by the reviewer (not taken from the report above):
- Lane test command: exit 1, 68 suites OK, 2 FAILED, 1,199 tests. The two
  failures are `flagship-envelope:5` and `threshold-v2:15`. Both predate
  the lane: the integration checkout's own build log of 16:35 has the same
  two failures with the same number (`exceeded 245323 > 30000`).
- 234 sources (fixture, 154 corpus, 79 others), lane head against the
  integration build: 219 rows are identical. The 15 that differ are the
  fixture (compiles now) and the 14 corpus files of M2. Of the sources that
  compile on both, 123 give identical UPLC and 14 differ (those 14).
- Write list respected. No locked fixture changed. No module-level state
  and no `Plutus_v3` import in `ep_*.ml`.
- Purpose forms, by evaluation: a cast to each of the six script types
  accepts only its own purpose, with and without the time lock. R1 accepts
  everything. The R2 time lock accepts all six at 1790000000 and rejects
  all six at 1789999999. Every form except R1 rejects a context with four
  or two fields, a context with tag 1, and a TxInfo with 17 fields, 15
  fields or tag 1.
- Fixture against the older port `FC01-vesting/pascard/claim.pascard`: the
  same verdicts on ok, unsigned, other signer, early, open lower bound,
  absent datum, six purposes and eleven malformed envelopes. One
  difference: a datum with constructor tag 1 rejects on the fixture and
  accepts on the older port. The fixture is right.
- The unit drives the compiler: with an edited `PlutusV3.pasunit` beside a
  copy of the fixture, `SpendingScript: constr 6` rejects every context;
  `interval_lower(validity, Open)` swaps the verdicts of a closed and an
  open bound at 999; `signatories` moved one field down rejects; a 17th
  TxInfo field makes the script require 17 fields. An unchanged copy gives
  byte-identical UPLC (177,547 bytes).
- The 14 corpus files of M2: each accepts only the purpose it writes (13
  spending, CU-104 minting). Before the lane each compiled to 48 bytes.
- Located refusals: two purpose casts (`E011`), unknown unit (`E003`), cast
  against the variable type (`E006`), a `require` before its cast (`E007`),
  an integer where a key hash is expected (`E008`).
- Changed assertions in older tests: the fixture refusal in `test_qr`
  became a compile (ordered by the work order), and three CMI digests in
  `test_pc03` were re-pinned.

Findings:
- **P-1 (wrong meaning):** `StartsAfter` in `PlutusV3.pasunit` has the same
  linkage as `StartsAtOrAfter`. By evaluation, `StartsAfter(range, 1000)`
  accepts a closed lower bound of exactly 1000. On the older surface
  `StartsAfter` is strict. The design has no `StartsAfter`. Remove it from
  the unit; a call is then a located error.
- **P-2 (`parse` and `check` disagree):** `pascard parse` still sends a
  locked source to the old state machine. It answers `PASC-E2001` for
  programs that `check` and `compile` accept: the work order's R2 time
  lock, a program with a procedure, and one with `if … else`. Route `parse`
  of a locked source to `Ep_parse`.
- **P-3 (the unit text exists twice):** `ep_units.ml` holds a hand copy of
  the two `.pasunit` files (a test compares them). Generate the embedded
  text from the files with a dune rule.
- **P-4 (dispatch gap):** `uses` + `params ctx: PlutusV3.ScriptContext` +
  one cast that names no purpose (for example
  `ctx.ScriptInfo.Datum as VestingDatumV1.VestingDatum`) is not seen as the
  locked surface. It goes to the old parser and gets `PASC-E2001`. Send it
  to the new compiler, which has the located diagnostic.

For the user, not for the fix-up:
- **The deletion clause of M4.** The state machine at `parser.mly:325-656`
  also serves the old-spelling variant of the locked shape (an in-file
  `type X record …` section). `test_qr_locked_route.ml` compiles such a
  source and pins `PASC-E2320` / `PASC-E2321` on four others. A deletion
  retires that variant. That is a change to an older route, which the work
  order does not allow beyond the M2 fix.
- A `PlutusV3.pasunit` beside the source replaces the shipped one.
- The purpose gate of the older route (the 13 spending files of M2) accepts
  a context with four fields and a TxInfo with 17 fields. It is shared code.
- M4 is schema as data: `SignedBy` and `StartsAtOrAfter` are linkages to
  two primitives, not PasCard bodies, and the new grammar has no `case` and
  no list traversal.

## Fix-up (Claude Sonnet 5.5, 2026-10-12)

- P-1: removed `StartsAfter` from `src/pascard/lib/PlutusV3.pasunit` (the
  embedded copy is now generated from it, P-3). A call is refused at the call
  (PASC-EP-E008). Test: `check: StartsAfter refused (P-1)` in
  `test/pascard/test_ep_locked_units.ml`. The older surface is untouched.
- P-2: `Product_compile.parse_source` sends locked sources to the new
  `Ep_compile.parse_source` (Ep_lex + Ep_parse, syntax only) through a new
  `Parsed_locked` variant; `pascard_main.ml` prints the same three summary
  lines (assignments are not listed, as before). Tests in
  `test/pascard/test_qr_locked_route.ml`: three programs exit 0; a locked
  syntax error gives PASC-EP-E002 from `parse`. Menhir grammar untouched.
- P-3: `src/pascard/dune` rule generates `ep_units_text.ml` from the two
  `.pasunit` files; `ep_units.ml` keeps its functions and reads the text.
- P-4: `Ep_compile.is_locked_surface`: `uses` + context `params` + no legacy
  marker is locked, whatever the cast count. Test:
  `dispatch: single cast is locked (P-4)` (refusal located, PASC-EP-E0xx).
- Changed pins (each forced by P-4 or the new private module):
  * test_ep_locked_units: the "single cast keeps the legacy route" entry was
    removed from `legacy_sources`.
  * test_qr_locked_route `spot: as-type mismatch`: its source has one cast
    naming no purpose, so it is now locked; same location 8:3, code
    PASC-E2321 -> PASC-EP-E006.
  * test_pc03_installed_api: the three CMI digests re-pinned, comment added.
- Open: the two known failures (flagship-envelope:5, threshold-v2:15).
  `pascard parse` skips the routine/predicate checks by design (syntax only).

## Fix-up verified (controller: Claude Opus 5.5, 2026-10-12, at 835ea774f)

All four findings are fixed. Checked by the reviewer:
- Lane test command: exit 1, 68 suites OK, 2 FAILED, 1,203 tests. The two
  failures are still `flagship-envelope:5` and `threshold-v2:15`.
- P-1: a `StartsAfter` call is refused at the call (`PASC-EP-E008`, 6:11).
- P-2: `parse`, `check` and `compile` all give exit 0 on the fixture, the
  R2 time lock, a procedure program, an `if … else` program and three more
  locked programs. `parse` still prints the fixture's three summary lines.
  A locked syntax error from `parse` is located (`PASC-EP-E002`).
- P-3, with `SpendingScript: constr 6` in `src/pascard/lib/PlutusV3.pasunit`
  and a rebuild: the fixture compiles to different bytes, equal to the
  bytes of the same edit in a sibling unit. File restored; the rebuilt
  binary is byte-equal to the fix-up binary.
- P-4: the single-cast example is refused by the new compiler with a
  located `PASC-EP-E002` (was `PASC-E2001` from the old parser).
- Baseline, 260 sources (fixture, corpus, others, the review probes),
  before against after the fix-up: 258 rows identical; the two that differ
  are the `StartsAfter` probe and the single-cast example. All 155 that
  compile on both give identical UPLC.
- Changed pins: the lane's own pin of the P-4 gap is removed; the spot
  `as-type mismatch` keeps its location 8:3 and is now `PASC-EP-E006`
  (was `PASC-E2321`); three CMI digests re-pinned. The other
  `PASC-E2320` / `PASC-E2321` pins pass unchanged.

Still open, for the user: the deletion clause of M4 (see the review).
