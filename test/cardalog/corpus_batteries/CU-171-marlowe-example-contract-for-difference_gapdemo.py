# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-171-marlowe-example-contract-for-difference
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/contract-for-differences.yaml
#   fetched blob sha: eb4ea8948d9c3c725c3a75ea350443e451df67a5 (origin: github; bytes fetched at the pinned commit)
#   source sha256: d0df1d1405886a01bed7b069b1689e46baad366f8f607c105bcdcf5bd36f2e1b (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (Marlowe CLI test: no validator parameters; timeouts below are the
# source constants, contract-for-differences.yaml).
# SOURCE COPY: batch copy rewrite-CU-171-marlowe-example-contract-for-difference.clog
# (repo artifact with the four bare-`<` fences spelled `From <= timeout - 1` (exact over
# integers, the CU-169 shard-2 precedent) and the eight gapped-leg carriers given
# unsatisfiable stubs (same precedent), curing the repo form's CLOG-LC2-E-PARSE and
# CLOG-E3013 refusals; heads, tag facts, selectors, gates and fences otherwise
# byte-identical) plus authored cfd_state_v1.clog carrying the four input-reachable
# pre-close stages (outer when = 0 through second-price when = 3). The repo copy
# refuses check (parse + E3013); the batch copy checks and compiles default and -O1
# with identical (reject-all) verdicts.
# WIRE SHAPE (verified row-by-row against the fetched original yaml):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: the four input-reachable pre-close stages in evaluation order: awaiting_party_margin
#   = Constr 0 (:41-182), awaiting_counterparty_margin = Constr 1 (:52-180),
#   awaiting_first_price = Constr 2 (:66-178), awaiting_second_price = Constr 3 (:79-176);
#   the `when []` waits are time transitions, not states (ApplyNoMatchError past the gate)
#   datum: the model datum carries the policy-relevant stage (repo header, yaml :63-64,:76-77)
#   redeemer: the driver's single input per Prepare op, fed here as the stage-tag constructor
#   the dispatch reads (disclosed stand-in; the full Marlowe Input serialization rides the driver)
#   accept rule: timely role-margin deposits before 1929587625000 / 1961123625000 (:42-50,:53-61);
#   first/second price choices inside [1645590825000, 2024195625000] / [1645590885000, 2087267625000]
#   (:67-74,:80-87); settlement compares the prices (:89-174); every stage timeout falls to close
# WIRE-DATUM: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) | Constr(tags=2;arity=0) | Constr(tags=3;arity=0) @ contract-for-differences.yaml:36-41
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) | Constr(tags=2;arity=0) | Constr(tags=3;arity=0) (stage-tag stand-in; disclosed) @ contract-for-differences.yaml:36-41
#   row 1: contract-for-differences.yaml:42-50 (timely party margin: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 2: contract-for-differences.yaml:181-182 (late party margin, timeout close: both REJECT)
#   row 3: contract-for-differences.yaml:67-74 (timely first price: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 4: contract-for-differences.yaml:177-178 (late first price, timeout close: both REJECT)
#   row 5: contract-for-differences.yaml:80-87 (timely second price into settlement: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 6: contract-for-differences.yaml (minting purpose: no entry: both REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-171-marlowe-example-contract-for-difference (RECORDED GAP).

Oracle: pinned original contract-for-differences.yaml @ 99f432d8 (fetched
d0df1d14... bytes, blob eb4ea894...). Rows 1, 3, 5 are timely applies the
source accepts: the party margin deposit (:42-50), the first price choice
in its window (:67-74), and the second price choice into settlement
(:80-87). The artifact rejects all three (stubbed carriers). Rows 2, 4, 6
are matched rejects.

The role-authorization, role-account custody/marriage, stage relock and
settlement legs need input-value marriage, own-output relocks and
partial-pay math (CAP-INPUT-INDEX, CAP-INT-MUL and CAP-FOLD refuse). No
rewrite with existing features exists.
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
UNIT = "CU-171-marlowe-example-contract-for-difference"
TAG = "cu171"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
T1 = 1929587625000
T3 = 1645590825000
T4 = 2024195625000
T5 = 1645590885000
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(lower, stage, tag, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, bytes(28), 5_000_000)],
                     validity=C.interval_closed_from(lower))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, C.Constr(stage, ()))
    return C.script_context(info, C.Constr(tag, ()), si)


cases = [
    ("timely party margin (source ACCEPT; artifact REJECT: the recorded gap)", ctx(0, 0, 0), C.Constr(0, ()), C.Constr(0, ()), "accept", "reject"),  # contract-for-differences.yaml:42-50
    ("late party margin (source REJECT timeout close; artifact REJECT)", ctx(T1 + 1, 0, 0), C.Constr(0, ()), C.Constr(0, ()), "reject", "reject"),  # contract-for-differences.yaml:181-182
    ("timely first price (source ACCEPT; artifact REJECT: the recorded gap)", ctx(T3, 2, 2), C.Constr(2, ()), C.Constr(2, ()), "accept", "reject"),  # contract-for-differences.yaml:67-74
    ("late first price (source REJECT timeout close; artifact REJECT)", ctx(T4 + 1, 2, 2), C.Constr(2, ()), C.Constr(2, ()), "reject", "reject"),  # contract-for-differences.yaml:177-178
    ("timely second price (source ACCEPT; artifact REJECT: the recorded gap)", ctx(T5, 3, 3), C.Constr(3, ()), C.Constr(3, ()), "accept", "reject"),  # contract-for-differences.yaml:80-87
    ("minting purpose (source REJECT no entry; artifact REJECT)", ctx(0, 0, 0, purpose=MINT), C.Constr(0, ()), C.Constr(0, ()), "reject", "reject"),  # contract-for-differences.yaml
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
