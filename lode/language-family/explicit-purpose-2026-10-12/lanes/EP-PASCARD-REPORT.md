## Progress

Status: IN PROGRESS
- Done: M1 COMPLETE. M2 COMPLETE (lane suite: all green except the
  2 pre-existing pins; gate-v2 scoped to plutus-targeted programs
  after gate-v1 broke 34 teaching-scalar tests; 14-file byte-diff
  re-verified identical under gate-v2).
- M3 COMPLETE (lane suite green except the 2 pins; ep_routine
  inlines at AST level; file units; pc03 re-pinned for Ep_routine).
- Next: M4 PlutusV3 unit (surveyed; needs variants + case + lists
  + unit routines + prims, atomically — exceeds one run).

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

## M4 — PlutusV3 as PasCard unit (NOT STARTED; surveyed)

Atomic: V3 schema types need payload variants; variants need case;
decode-in-Pascal needs list traversal; SignedBy/StartsAtOrAfter need
unit routines + a prim table; no honest slice exists (a types-only
unit cannot declare TxInfo-16/lists/maps faithfully). Deletion half
is ambiguous headless: "the locked use of datum_bound*" has no
in-tree referent on the new route (zero ep_* references; Datum_bound
serves canonical routes that must keep working); deleting
parser.mly:325-656 breaks `pascard parse` on locked sources (M1 kept
parse on Menhir; WO silent) and risks Menhir conflict-set pins
(parser.conflicts is a test dep; E2320/E2321 pins live only in
test_qr_locked_route). Suggested order: disambiguate deletions
first, then variants -> case -> lists -> unit routines -> prims ->
PlutusV3.pasunit -> check (fixture verdicts = M1 + UPLC sizes).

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
+M3 (new private units move wrapper CRC; signatures unchanged). M2
rewrites: r2 verdicts -> E008; subrange R2 -> locked; E2319 test ->
gating test. No language test weakened.

## Commands

Lane cmd (after dune build -j 1 @install; installed-client needs
cabol.install — pre-existing order dependence): OUNIT_RUNNER=
sequential timeout 3600 dune build -j 1 @test/pascard/runtest
--force. Focused OK: m3 10, m2 13, m1 10, units 21, qr 11, ox 22,
pc03 3, m27 3, pascard 414, l-p2 5, installed-client 7. Lane green
except the 2 pins. Sweep changed=1 (fixture); gate diff = the 14.

## Open problems

Pre-existing (identical at base/M1, not this lane):
flagship-envelope:5 (FC01 pretty 245323 vs pin 243781),
threshold-v2:15 (FC03 pretty envelope); dispatch sweep green.
