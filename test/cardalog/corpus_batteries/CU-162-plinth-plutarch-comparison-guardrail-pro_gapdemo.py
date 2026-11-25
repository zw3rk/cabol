# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-162-plinth-plutarch-comparison-guardrail-pro
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/Constitution/Contracts/ConstitutionSorted.hs
#   fetched blob sha: df507da29ef4b8b6e6d370e617e40400681f8954 (origin: github; bytes fetched at the pinned commit)
#   source sha256: ab554403149833dee4d37843488dbdaff4865f5e6d817bde5b43057faeb4bcdc (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (the guardrail configuration is deployment-time data with no locked
# construct; recorded, not relocated - a datum- or redeemer-side relocation would let the
# transaction driver choose its own guardrail configuration).
# NO SOURCE COPY: the repo artifact already checks and compiles (default and -O1)
# to a reject-all validator (no entry clauses). There is nothing to rewrite with:
# the proposing purpose now attests (proposing_script/2) but the governance-action
# constructor decode, the changed-parameters map enumeration, the sorted merge-join
# and the rational/integer predicate arithmetic have no locked spelling
# (re-verified this session; CAP-INT-MUL + CAP-FOLD refuse, decode/map gaps recorded).
# WIRE SHAPE (verified row-by-row against the fetched original ConstitutionSorted.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the script has no spending purpose and declares no spending datum)
#   redeemer: unit, ignored (no tagged redeemer ABI occurs in the source)
#   validator core: ParameterChange whose every changed parameter satisfies its sorted
#   config entry under cross-multiplied rationals (:213-221, :255-262), TreasuryWithdrawals
#   accepted outright (:263); any other purpose fails (:266)
# WIRE-DATUM: none @ ConstitutionSorted.hs:272-273 | Constr(tags=0;arity=0) @ ConstitutionSorted.hs:266
#   (no spending datum declared: proposing-script validator takes PData config;
#    row 3 negative control feeds unit datum into a spending purpose: both REJECT)
# WIRE-REDEEMER: Constr(tags=0;arity=0) (unit, ignored; no tagged ABI in the source) @ ConstitutionSorted.hs:272-273
#   row 1: ConstitutionSorted.hs:263 (TreasuryWithdrawals: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 2: ConstitutionSorted.hs:225-226,231 (ParameterChange with an unsanctioned parameter: both REJECT)
#   row 3: ConstitutionSorted.hs:266 (spending purpose: not a proposing script: both REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-162-plinth-plutarch-comparison-guardrail-pro (RECORDED GAP).

Oracle: pinned original src/Constitution/Contracts/ConstitutionSorted.hs
@ e215326 (fetched ab554403... bytes, blob df507da2...). Row 1 is a
TreasuryWithdrawals proposal procedure the source accepts outright
(ConstitutionSorted.hs:263); the artifact rejects it (no entry
clauses). Rows 2-3 are matched rejects.

The locked surface attests the proposing purpose (proposing_script/2)
but no governance-action constructor decode, no changed-parameters map
enumeration, and no sorted merge-join or rational arithmetic
(re-verified this lane; CAP-INT-MUL + CAP-FOLD refuse). No rewrite with
existing features exists.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import os as _os
import sys
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-162-plinth-plutarch-comparison-guardrail-pro"
TAG = "cu162"
SRC = os.path.join(REPO, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

UNIT_DATA = C.Constr(0, ())
TXID = bytes.fromhex("aa" * 32)


def ctx(action, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, bytes(28), 2_000_000)])
    si = purpose if purpose is not None else C.proposing_script_info(0, C.proposal_procedure(0, bytes(28), action))
    return C.script_context(info, UNIT_DATA, si)


TREASURY_WITHDRAWALS = C.Constr(2, (C.Map(()),))
PARAM_CHANGE_BAD = C.Constr(0, (C.nothing(), C.Map(((C.i(9999), C.b(b"junk")),))))
SPEND = C.spending_script_info(TXID, 0, UNIT_DATA)

cases = [
    ("treasury withdrawals (source ACCEPT outright; artifact REJECT: the recorded gap)", ctx(TREASURY_WITHDRAWALS), None, UNIT_DATA, "accept", "reject"),  # ConstitutionSorted.hs:263
    ("parameter change unsanctioned param (source REJECT; artifact REJECT)", ctx(PARAM_CHANGE_BAD), None, UNIT_DATA, "reject", "reject"),  # ConstitutionSorted.hs:225-226,231
    ("spending purpose (source REJECT not-proposing; artifact REJECT)", ctx(TREASURY_WITHDRAWALS, purpose=SPEND), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # ConstitutionSorted.hs:266
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
