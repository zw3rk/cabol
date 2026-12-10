# PROVENANCE (lane w3f-clog-kp, mechanically checked against the sha-verified orig-cache ground truth r29 entry CU-085-merkleized-validator):
#   unit: CU-085-merkleized-validator
#   original: Anastasia-Labs/aiken-design-patterns @ dab059406035ed30a9464211822b1e5520d21cfc : lib/aiken-design-patterns/merkelized-validator.ak
#   fetched blob sha: d6c7fc1048b26c45d1e01faa3c3c8804990f2efd (origin: github; bytes fetched at the pinned commit)
#   source sha256: 249ba161d14bf0645c5589e0b206d45331c5198868b78c05d1946d0c23d3b2e4 (== ledger pin)
# DEPLOYMENT: no deployment parameters; the artifact instantiates the library
# wrapper, so no params sidecar is needed.
# SOURCE COPY: v0.2.0 open-world artifact (rewarding wrapper with the doc-example
# summation). The spending half (delegated_compute/validation) and
# validation_withdrawal_wrapper are not rendered (disclosed PARTIAL).
# WIRE SHAPE (verified against the pinned original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   redeemer: ComputationRedeemer = Constr 0 [input_arg, result] @ merkelized-validator.ak:37-40;
#   ValidationRedeemer = Constr 0 [input_arg] @ merkelized-validator.ak:45-47. The
#   instantiation types are List<Int> and Int per the doc example @ merkelized-validator.ak:26-35.
# WIRE-DATUM: Constr:0:1 | none @ merkelized-validator.ak:104-111
# WIRE-REDEEMER: Constr:0:2 | Constr:0:1 | Constr:1:2 | int @ merkelized-validator.ak:37-47
#   row 1: merkelized-validator.ak:104-111 (rewarding wrapper: summation redeemer [1,2,3,4,5] with result 15 (the doc example): both ACCEPT)
#   row 2: merkelized-validator.ak:104-111 (rewarding wrapper: empty input list with result 0: both ACCEPT)
#   row 3: merkelized-validator.ak:104-111 (rewarding wrapper: negative entries summing to 0: both ACCEPT)
#   row 4: merkelized-validator.ak:104-111 (rewarding wrapper: singleton list: both ACCEPT)
#   row 5: merkelized-validator.ak:104-111 (rewarding wrapper: large entries sum exactly: both ACCEPT)
#   row 6: merkelized-validator.ak:108-110 (rewarding wrapper: result one above the sum: both REJECT)
#   row 7: merkelized-validator.ak:108-110 (rewarding wrapper: result one below the sum: both REJECT)
#   row 8: merkelized-validator.ak:108-110 (rewarding wrapper: empty list with result 1: both REJECT)
#   row 9: merkelized-validator.ak:37-40 (rewarding wrapper: a bytes element in the List<Int> input: both REJECT)
#   row 10: merkelized-validator.ak:37-40 (rewarding wrapper: bytes result instead of Int: both REJECT)
#   row 11: merkelized-validator.ak:37-40 (rewarding wrapper: integer input_arg instead of a list: both REJECT)
#   row 12: merkelized-validator.ak:37-40 (rewarding wrapper: wrong constructor tag: both REJECT)
#   row 13: merkelized-validator.ak:104-111 (rewarding wrapper: integer redeemer: both REJECT)
#   row 14: merkelized-validator.ak:104-111 (spending purpose has no wrapper handler: both REJECT)
#   row 15: merkelized-validator.ak:104-111 (minting purpose has no wrapper handler: both REJECT)
#   row 16: merkelized-validator.ak:104-111 (certifying purpose has no wrapper handler: both REJECT)
#   row 17: merkelized-validator.ak:104-111 (voting purpose has no wrapper handler: both REJECT)
#   row 18: merkelized-validator.ak:104-111 (proposing purpose has no wrapper handler: both REJECT)
#   row 19: merkelized-validator.ak:37-47 (rewarding wrapper: ValidationRedeemer-shaped redeemer (no result field): both REJECT)
#!/usr/bin/env python3
"""Battery CU-085-merkleized-validator (PARTIAL).

Oracle: the pinned merkelized-validator.ak @ dab05940. The file is a
pattern library with no validator; the artifact instantiates
computation_withdrawal_wrapper (:104-111) as a rewarding validator
with the doc-comment summation function (:26-35) over
ComputationRedeemer<List<Int>, Int> (:37-40). Verdicts are that
instantiation's reading (disclosed in the ledger row).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts", "cost"))
import contexts as C
import battery_lib_cardalog as B

EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-085-merkleized-validator"
TAG = "cu085"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

PKH = bytes([0x51]) * 28
POL = bytes([0x06]) * 28
TXIDB = bytes([0xAA]) * 32
DATUM = C.Constr(0, (C.i(3),))


def comp(inputs, result):
    return C.Constr(0, (C.List(tuple(C.i(x) for x in inputs)), C.i(result)))


def ctx(purpose, redeemer):
    return C.script_context(C.tx_info(), redeemer, purpose)


def rew():
    return C.rewarding_script_info(PKH)


rows = []


def R(cite, desc, name, data, dt, rd, v):
    rows.append((cite, desc, name, data, dt, rd, v, v))


S = "merkelized-validator.ak"
rd = comp([1, 2, 3, 4, 5], 15)
R(S + ":104-111", "rewarding wrapper: summation redeemer [1,2,3,4,5] with result 15 (the doc example): both ACCEPT",
  "doc example", ctx(rew(), rd), None, rd, "accept")
R(S + ":104-111", "rewarding wrapper: empty input list with result 0: both ACCEPT",
  "empty list zero", ctx(rew(), comp([], 0)), None, comp([], 0), "accept")
R(S + ":104-111", "rewarding wrapper: negative entries summing to 0: both ACCEPT",
  "negatives cancel", ctx(rew(), comp([-3, 3], 0)), None, comp([-3, 3], 0), "accept")
R(S + ":104-111", "rewarding wrapper: singleton list: both ACCEPT",
  "singleton", ctx(rew(), comp([42], 42)), None, comp([42], 42), "accept")
R(S + ":104-111", "rewarding wrapper: large entries sum exactly: both ACCEPT",
  "large sum", ctx(rew(), comp([10**18, 10**18], 2 * 10**18)), None, comp([10**18, 10**18], 2 * 10**18), "accept")
R(S + ":108-110", "rewarding wrapper: result one above the sum: both REJECT",
  "result high", ctx(rew(), comp([1, 2, 3, 4, 5], 16)), None, comp([1, 2, 3, 4, 5], 16), "reject")
R(S + ":108-110", "rewarding wrapper: result one below the sum: both REJECT",
  "result low", ctx(rew(), comp([1, 2, 3, 4, 5], 14)), None, comp([1, 2, 3, 4, 5], 14), "reject")
R(S + ":108-110", "rewarding wrapper: empty list with result 1: both REJECT",
  "empty list nonzero", ctx(rew(), comp([], 1)), None, comp([], 1), "reject")
bad = C.Constr(0, (C.List((C.i(1), C.b(b"x"))), C.i(1)))
R(S + ":37-40", "rewarding wrapper: a bytes element in the List<Int> input: both REJECT",
  "bytes element", ctx(rew(), bad), None, bad, "reject")
bad2 = C.Constr(0, (C.List((C.i(1),)), C.b(b"15")))
R(S + ":37-40", "rewarding wrapper: bytes result instead of Int: both REJECT",
  "bytes result", ctx(rew(), bad2), None, bad2, "reject")
bad3 = C.Constr(0, (C.i(15), C.i(15)))
R(S + ":37-40", "rewarding wrapper: integer input_arg instead of a list: both REJECT",
  "int input arg", ctx(rew(), bad3), None, bad3, "reject")
bad4 = C.Constr(1, (C.List((C.i(1),)), C.i(1)))
R(S + ":37-40", "rewarding wrapper: wrong constructor tag: both REJECT",
  "wrong tag", ctx(rew(), bad4), None, bad4, "reject")
R(S + ":104-111", "rewarding wrapper: integer redeemer: both REJECT",
  "int redeemer", ctx(rew(), C.i(15)), None, C.i(15), "reject")
R(S + ":104-111", "spending purpose has no wrapper handler: both REJECT",
  "spending purpose",
  ctx(C.spending_script_info(TXIDB, 0, DATUM), rd), DATUM, rd, "reject")
R(S + ":104-111", "minting purpose has no wrapper handler: both REJECT",
  "minting purpose", ctx(C.minting_script_info(POL), rd), None, rd, "reject")
R(S + ":104-111", "certifying purpose has no wrapper handler: both REJECT",
  "certifying purpose", ctx(C.certifying_script_info(0), rd), None, rd, "reject")
R(S + ":104-111", "voting purpose has no wrapper handler: both REJECT",
  "voting purpose", ctx(C.voting_script_info(), rd), None, rd, "reject")
R(S + ":104-111", "proposing purpose has no wrapper handler: both REJECT",
  "proposing purpose", ctx(C.proposing_script_info(0), rd), None, rd, "reject")
R(S + ":37-47", "rewarding wrapper: ValidationRedeemer-shaped redeemer (no result field): both REJECT",
  "validation shape", ctx(rew(), C.Constr(0, (C.List((C.i(1),)),))), None,
  C.Constr(0, (C.List((C.i(1),)),)), "reject")

cases = [(n, d, dt, rd_, v, a) for (_c, _d, n, d, dt, rd_, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
