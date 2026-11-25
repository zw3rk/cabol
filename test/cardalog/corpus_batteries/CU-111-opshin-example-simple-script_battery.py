# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-111-opshin-example-simple-script
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/simple_script.py
#   fetched blob sha: 3c397221ee25a2d86aafd9098dc292d5707e3560 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 768babf1f304bae2d19f177fa380131e49123cc6ec31a001966aa8240cb4658c (== SOURCE.md cardalog pin and fetch manifest row)
#   artifact: batches/3/rewrite-CU-111-opshin-example-simple-script.clog (batch rewrite: adds the
#   RequireBefore leg over tx_validity_end/2; STALE pilot inexpressibility claim re-verified FALSE)
# DEPLOYMENT (lane 94 r29 rewrite, disclosed): the source Script parameter is one
# Script tree (simple_script.py:111-112); the battery deploys all three grounded legs at
# once with S1 = 0x11*28, After = 1000, Before = 2000 (sidecar, sha256 bound by the
# checker). Rows are read against the matching single-form source deployment:
# sig rows against RequireSignature(S1), after rows against RequireAfter(1000),
# before rows against RequireBefore(2000). Cross-leg contamination is excluded by
# construction (see row comments).
# WIRE SHAPE (verified row-by-row against the fetched original simple_script.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the source declares no spent datum: validator takes only
#   script, signatories, validity_range, simple_script.py:54-55,113-116)
#   redeemer: never read (only signatories and validity_range are touched, :113-116);
#   the battery feeds i(0) as the inert redeemer
#   validator core: validate_script(script, signatories, valid_range) (:54-116)
#   sig accept: script.vkeyhash in signatories (:60-61)
#   after accept: Finite closed lower L with L >= t (:93-101); open lower L with L > t
#   (:99-100); +inf lower accepts (:102-103); -inf lower rejects (:104-105)
#   before accept: Finite closed upper U with U <= t (:80-85); open upper U with U < t
#   (:84-85); +inf upper rejects (:88-89); -inf upper accepts (:90-91)
# WIRE-DATUM: none @ simple_script.py:54-55
# WIRE-REDEEMER: int @ simple_script.py:113-116
#   row 1: simple_script.py:60-61 (S1 signs: member)
#   row 2: simple_script.py:60-61 (nobody signs)
#   row 3: simple_script.py:60-61 (non-member signs)
#   row 4: simple_script.py:93-101 (closed lower 999 < 1000)
#   row 5: simple_script.py:93-101 (closed lower 1000 >= 1000)
#   row 6: simple_script.py:93-101 (closed lower 1001 >= 1000)
#   row 7: simple_script.py:99-100 (open lower 1000: source needs 1000 > 1000, reject; artifact reads 1001: disclosed)
#   row 8: simple_script.py:80-85 (closed upper 1999 <= 2000)
#   row 9: simple_script.py:80-85 (closed upper 2000 <= 2000)
#   row 10: simple_script.py:80-85 (closed upper 2001 > 2000)
#   row 11: simple_script.py:84-85 (open upper 2000: source needs 2000 < 2000, reject; artifact reads 1999: disclosed)
#   row 12: simple_script.py:90-91 (-inf upper: source accepts; tx_validity_end has no row: disclosed)
#   row 13: simple_script.py:111,60-61 (minting purpose: both ACCEPT per Purpose.any)
#!/usr/bin/env python3
"""Battery CU-111-opshin-example-simple-script (PARTIAL: open-bound slack + -inf disclosed).

Oracle: pinned original examples/smart_contracts/simple_script.py @ 8708177.
validate_script dispatches on the deployed Script tree (simple_script.py:54-116):
RequireSignature checks membership (:60-61), RequireAfter checks the lower bound
(:93-105), RequireBefore checks the upper bound (:80-91). The batch rewrite adds
the Before leg over tx_validity_end/2 (the pilot "no upper bound" claim is STALE:
the relation exists and compiles). Closed bounds are exact on both legs; the open
1ms slack and the -inf-upper row are DISCLOSED differences. Dual-verdict rows
(lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
import os as _os
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-111-opshin-example-simple-script"
TAG = "cu111"
BATCH = "/Users/angerman/Projects/zw3rk/cabol/.controller/l94-count/r29/batches/3"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-111-opshin-example-simple-script.params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

S1 = bytes.fromhex("11" * 28)
SX = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("aa" * 32)
REDEEMER = C.i(0)


def closed_validity(lower, upper):
    return C.Constr(0, (C.bound(C.finite(lower), True),
                        C.bound(C.finite(upper), True)))


def ctx(signers, validity, datum=None, redeemer=REDEEMER, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, S1, 5_000_000)],
                     validity=validity, signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


OPEN1000 = C.Constr(0, (C.bound(C.finite(1000), False),
                       C.bound(C.pos_inf(), True)))
OPEN2000 = C.Constr(0, (C.bound(C.finite(0), True),
                       C.bound(C.finite(2000), False)))
NEGINF_UP = C.Constr(0, (C.bound(C.finite(0), True),
                        C.bound(C.Constr(0, ()), True)))
MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    # RequireSignature(S1) deployment: lower 0 < After(1000), upper +inf (before-leg dead).
    ("sig member signs (source ACCEPT)", ctx([S1], C.interval_closed_from(0)), None, REDEEMER, "accept", "accept"),  # simple_script.py:60-61
    ("sig nobody signs (source REJECT)", ctx([], C.interval_closed_from(0)), None, REDEEMER, "reject", "reject"),  # simple_script.py:60-61
    ("sig non-member signs (source REJECT)", ctx([SX], C.interval_closed_from(0)), None, REDEEMER, "reject", "reject"),  # simple_script.py:60-61
    # RequireAfter(1000) deployment: signer absent, upper +inf (before-leg dead).
    ("after closed 999 (source REJECT)", ctx([], C.interval_closed_from(999)), None, REDEEMER, "reject", "reject"),  # simple_script.py:93-101
    ("after closed 1000 (source ACCEPT)", ctx([], C.interval_closed_from(1000)), None, REDEEMER, "accept", "accept"),  # simple_script.py:93-101
    ("after closed 1001 (source ACCEPT)", ctx([], C.interval_closed_from(1001)), None, REDEEMER, "accept", "accept"),  # simple_script.py:93-101
    ("after open lower 1000 (source REJECT; artifact ACCEPT: disclosed)", ctx([], OPEN1000), None, REDEEMER, "reject", "accept"),  # simple_script.py:99-100
    # RequireBefore(2000) deployment: signer absent, lower 0 (after-leg dead).
    ("before closed upper 1999 (source ACCEPT)", ctx([], closed_validity(0, 1999)), None, REDEEMER, "accept", "accept"),  # simple_script.py:80-85
    ("before closed upper 2000 (source ACCEPT)", ctx([], closed_validity(0, 2000)), None, REDEEMER, "accept", "accept"),  # simple_script.py:80-85
    ("before closed upper 2001 (source REJECT)", ctx([], closed_validity(0, 2001)), None, REDEEMER, "reject", "reject"),  # simple_script.py:80-85
    ("before open upper 2000 (source REJECT; artifact ACCEPT: disclosed)", ctx([], OPEN2000), None, REDEEMER, "reject", "accept"),  # simple_script.py:84-85
    ("before -inf upper (source ACCEPT; artifact REJECT: disclosed)", ctx([], NEGINF_UP), None, REDEEMER, "accept", "reject"),  # simple_script.py:90-91
    ("minting purpose (source ACCEPT sig present; artifact ACCEPT)", ctx([S1], C.interval_closed_from(0), purpose=MINT), None, REDEEMER, "accept", "accept"),  # simple_script.py:111 Purpose.any note + :60-61
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
