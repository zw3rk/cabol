## Progress

Status: IN PROGRESS
- Done: M1 COMPLETE (lane suite: all green except 2 pre-existing
  size pins verified identical at base). Fixture check/compile 0;
  10 verdict + 21 unit tests green; sweep 1/155 (fixture only).
  M2 tests written (11 red, R1 green-pinned); R2 designed as
  decode-on-demand (always ctx+TxInfo; spending+datum iff legs use
  Datum paths); LD-P3 fragments complete with locked headers.
- In work: M2 implementation (forms, expressions, legacy fix).
- Next: M2 green + sweep; M3 units/functions; M4 PlutusV3 unit.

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

## M3 — functions, procedures, units

## M4 — PlutusV3 as PasCard unit

## Diagnostics

New range PASC-EP-E001 lex, E002 parse, E003 unknown unit, E004
duplicate unit, E005 unknown type/member, E006 as-type mismatch, E007
dominance/binding, E008 bad require, E009 bad cast, E010
params/plutus, E011 purpose conflict, E012 unit broken, E099 internal.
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

## Commands

Lane cmd: OUNIT_RUNNER=sequential timeout 3600 dune build -j 1
@test/pascard/runtest --force. M1 focused all OK (m1 10, units 21,
qr 11, ox 22, pc03 3, m27 3). Sweep: changed=1 (fixture only).

## Open problems

Pre-existing (fail identically at base, canonical route, not this
lane): flagship-envelope:5 (FC01 pretty 245323 vs pin 243781),
threshold-v2:15. M2 must widen dispatch without stealing routes.
