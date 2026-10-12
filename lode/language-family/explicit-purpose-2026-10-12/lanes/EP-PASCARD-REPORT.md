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
