## Progress

Status: IN PROGRESS
- Done: M1 COMPLETE. M2 COMPLETE (lane suite: all green except the
  2 pre-existing pins; gate-v2 scoped to plutus-targeted programs
  after gate-v1 broke 34 teaching-scalar tests; 14-file byte-diff
  re-verified identical under gate-v2).
- In work: M3 (functions/procedures/units).
- M3 implementation COMPLETE (10 M3 + all prior green focused;
  ep_routine inlines at AST level; ep_check shrank via move-out).
- Next: lane suite sign-off; M4 PlutusV3 unit.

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
matches new on all well-formed probes. UPLC text: new 167834 B vs old
claim 119481 B. Choices: signatories must be 28-byte hashes (a
signatory is a PaymentKeyHash); TxId any bytes (design: "direct
byte-string TxId"); TxInfo upper bound arity-checked, payload opaque.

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
Legacy fix (the one old-route change): both Cps branches of
product_compile gate a WRITTEN purpose on plutus-targeted programs
via Purpose_gate.gate_program; plutus-less teaching scalars and
undeclared programs keep prior behavior. The 14 corpus artifacts now
check: CU-001 -025 -026 -064 -081 -083 -084 -086 -087 -104(minting)
-113 -124 -152 -207 (rest spending; dir
examples/corpus-idiomatic/cardano-2026-08-29/). Verified: pre/post
UPLC bytes over 117 compiling files differ in exactly these 14;
locked fixture bytes identical.

## M3 — functions, procedures, units

Routines inline at AST level (new ep_routine ~450 lines, before
check): procedure calls splice substituted bodies; function calls
substitute the result expr. Checker/lowering untouched (ep_check was
over budget; resolve_uses moved OUT to ep_units, net shrink).
Procedures hold policy statements; functions hold one `F := <expr>;`
with checked return kind (Boolean/PosixTime/PaymentKeyHash, bare).
No calls/casts in bodies; calls sit as whole main statements
(branches refused — no Seq); params are values; arg kinds surface
where args land (E008). WO checks: procedure fixture keeps M1
verdicts; tmpdir datum unit works; bad field type -> E012; wrong
constructor index/arity rejects at run time. Units: `uses X` reads
`<sourcedir>/X.pasunit` (exact + declared-name match), then embedded
(VestingDatumV1); PlutusV3 stays a table; unknown is E003. Uncalled
routines are structure-validated only.

## M4 — PlutusV3 as PasCard unit

## Diagnostics

New range PASC-EP-E001 lex, E002 parse, E003 unknown unit, E004
duplicate unit, E005 unknown type/member, E006 as-type mismatch, E007
dominance/binding, E008 bad require (incl. R2 Datum read without the
cast), E009 bad cast, E010 params/plutus, E011 purpose conflict,
E012 unit broken, E013 type/const-section error, E014 routine
structure/call error, E099 internal.
Run-time TError texts exist in CPS but the backend drops them at
codegen (TError _msg -> Error): Eval verdicts are bare "error term",
so Nothing-vs-malformed distinctness is pinned on the CPS (unit test),
not on Eval text.

## Provisional spellings

Unit wrapper `unit U; interface type ... implementation end.` (design
gives no unit text); kept in ep_parse.parse_unit + the .pasunit file.

## Changed assertions

test_qr_locked_route: "exact fixture is fail-closed at compile" now
"exact fixture compiles" (WO-mandated M1 flip). test_pc03: Lower/
Pascard/Surface_bridge CMI re-pinned (WO-mandated new modules move
the wrapper CRC; public signatures + installed inventory unchanged).
M2 lane-own rewrites: r2 verdicts -> E008 refusal; subrange R2 ->
locked form; E2319 test -> gating test (WO's fix is the gate). M3
pc03 re-pin (Ep_routine moves wrapper CRC; signatures unchanged).
No language test weakened.

## Commands

Lane cmd: OUNIT_RUNNER=sequential timeout 3600 dune build -j 1
@test/pascard/runtest --force, after dune build -j 1 @install (the
installed-client test needs cabol.install; a clean _build races it
— pre-existing order dependence, not this lane). M1 focused all OK
(m1 10, units 21, qr 11, ox 22, pc03 3, m27 3). M2+M3: m3 10,
m2 13, m1 10, units 21, pascard 414, l-p2 5, installed-client 7;
lane green except the 2 pins. Sweep: changed=1 (fixture only);
gate byte-diff: exactly the 14 listed above (117 files compared).

## Open problems

Pre-existing (identical at base/M1, not this lane):
flagship-envelope:5 (FC01 pretty 245323 vs pin 243781),
threshold-v2:15 (FC03 pretty envelope); dispatch sweep green.
