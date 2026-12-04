# PROVENANCE (lane 99 r31 B5, mechanically checked):
#   unit: CU-022-cardano-foundation-template-htlc-scalus
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : htlc/fullstack/scalus/HtlcValidator.scala
#   fetched blob sha: f405e07f44fffdf449fcfe4cfa1fd655fea08dff (origin: github; bytes fetched at the pinned commit)
#   source sha256: a5e945cfa5bb41aca44b7dcc8daeffeb0bdd9ca6efeb0bdd9c04afb414aac618 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# HtlcValidator.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: HtlcValidator.scala:14-19 KIND case class Config (committer, receiver, image, timeout)
#   redeemer: HtlcValidator.scala:23-25 KIND enum Action: Timeout Constr 0 | Reveal Constr 1 (preimage)
# WIRE-DATUM: Constr(tags=0|1;arity=3|4|5)|int|none @ HtlcValidator.scala:14-19
# WIRE-REDEEMER: Constr(tags=0;arity=0|1)|Constr(tags=1;arity=1)|Constr(tags=2;arity=0)|int @ HtlcValidator.scala:23-25
#   row 1: HtlcValidator.scala:57-60
#   row 2: HtlcValidator.scala:57-60
#   row 3: HtlcValidator.scala:57-60
#   row 4: HtlcValidator.scala:60
#   row 5: HtlcValidator.scala:60
#   row 6: HtlcValidator.scala:57
#   row 7: HtlcValidator.scala:57
#   row 8: HtlcValidator.scala:60
#   row 9: HtlcValidator.scala:23-25
#   row 10: HtlcValidator.scala:57
#   row 11: HtlcValidator.scala:57
#   row 12: HtlcValidator.scala:57
#   row 13: HtlcValidator.scala:66 (sha3 mismatch, orig REJECT)
#   row 14: HtlcValidator.scala:66 (sha3 mismatch, orig REJECT)
#   row 15: HtlcValidator.scala:64
#   row 16: HtlcValidator.scala:62
#   row 17: HtlcValidator.scala:65
#   row 18: HtlcValidator.scala:66
#   row 19: HtlcValidator.scala:14-19
#   row 20: HtlcValidator.scala:54
#   row 21: HtlcValidator.scala:54
#   row 22: HtlcValidator.scala:14-19
#   row 23: HtlcValidator.scala:14-19
#   row 24: HtlcValidator.scala:14-19
#   row 25: HtlcValidator.scala:23-25
#   row 26: HtlcValidator.scala:23-25
#   row 27: HtlcValidator.scala:43
#   row 28: HtlcValidator.scala:43
#   row 29: HtlcValidator.scala:60
#   row 30: HtlcValidator.scala:57 (NegInf lower, timeout=-5)
#   row 31: HtlcValidator.scala:57 (PosInf lower)
#   row 32: HtlcValidator.scala:60 (committer==receiver)
#   row 33: HtlcValidator.scala:62-66 (genuine sha3-matching reveal)
#!/usr/bin/env python3
"""Battery CU-022-cardano-foundation-template-htlc-scalus (PARTIAL).
Oracle: pinned original htlc/fullstack/scalus/HtlcValidator.scala @ cbc86fc5.
Timeout: source requires config.timeout <= validRange.from (inclusive lower,
:57-60) + committer signature (:60); artifact spells >= per ABA-21,
boundary-exact on the closed-bound ledger class. Reveal: source requires
receiver signature (:65) + sha3_256(preimage)==image (:66); the hash leg is
inexpressible so the arm fails closed (disclosed in header + LIMITATIONS.md
adabasic). Reveal redeemer binds Constr 1 with the preimage payload; the
artifact decodes the payload (GUESS arm) but cannot run the hash leg.
Rows 13-14 use the author's fixed preimage/image pair, which do NOT match
(sha3_256(b"preimage-01") != b"image-digest-..."), so the original rejects
at :66; the one genuine original-accept reveal (row 33) carries a matching
sha3_256 image and stays disclosed artifact-REJECT. Open-lower (999,False)
is a DECIDED corner (row 11: original rejects raw t, artifact accepts).
Dual-verdict rows (lane 99 r31 B5): (name, data, datum, redeemer, orig, art).
Mirrors cu021_battery.py calling convention.
denominators count honored rows only: acc=7/7 rej=20/20 disclosed=6 rows=33."""
import hashlib
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-022-cardano-foundation-template-htlc-scalus"
TAG = "cu022"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-022-cardano-foundation-template-htlc-scalus")

TXID = bytes.fromhex("aa" * 32)
COMMITTER = bytes([7]) * 28
RECEIVER = bytes([8]) * 28
OTHER = bytes([9]) * 28
TIMEOUT = 1000
CONFIG = C.Constr(0, (C.b(COMMITTER), C.b(RECEIVER), C.b(b"image-digest-0123456789abcdef"), C.i(TIMEOUT)))
CONFIG_TAG1 = C.Constr(1, (C.b(COMMITTER), C.b(RECEIVER), C.b(b"image-digest-0123456789abcdef"), C.i(TIMEOUT)))
CONFIG_EXTRA = C.Constr(0, (C.b(COMMITTER), C.b(RECEIVER), C.b(b"image-digest-0123456789abcdef"), C.i(TIMEOUT), C.i(9)))
CONFIG_SHORT3 = C.Constr(0, (C.b(COMMITTER), C.b(RECEIVER), C.b(b"image-digest-0123456789abcdef")))
# Original-shaped REVEAL: Constr 1 [preimage] (HtlcValidator.scala:23-25).
# The artifact binds the payload but cannot run the hash leg,
# so the accept rows stay disclosed.
PREIMAGE = b"preimage-01"
TIMEOUT_R = C.Constr(0, ())
REVEAL_R = C.Constr(1, (C.b(PREIMAGE),))
TIMEOUT_R_EXTRA = C.Constr(0, (C.i(5),))
REDEEM_CONSTR2 = C.Constr(2, ())
REDEEM_I0 = C.i(0)
MINT = C.minting_script_info(bytes([5]) * 28)
VOTE = C.voting_script_info()
NEGINF, POSINF = C.Constr(0, ()), C.Constr(2, ())
SHA2_IMAGE = C.Constr(0, (C.b(COMMITTER), C.b(RECEIVER), C.b(hashlib.sha256(PREIMAGE).digest()), C.i(TIMEOUT)))
# Genuine original-accept REVEAL: image IS sha3_256(preimage), so the original
# accepts (:62-66); the artifact still fails closed (disclosed).
GEN_PREIMAGE = b"r30-genuine-preimage"
GEN_CONFIG = C.Constr(0, (C.b(COMMITTER), C.b(RECEIVER), C.b(hashlib.sha3_256(GEN_PREIMAGE).digest()), C.i(TIMEOUT)))
GEN_REVEAL_R = C.Constr(1, (C.b(GEN_PREIMAGE),))
NEG5_CONFIG = C.Constr(0, (C.b(COMMITTER), C.b(RECEIVER), C.b(b"image-digest-0123456789abcdef"), C.i(-5)))
SELFCOMMIT_CONFIG = C.Constr(0, (C.b(COMMITTER), C.b(COMMITTER), C.b(b"image-digest-0123456789abcdef"), C.i(TIMEOUT)))

def bnds(lo_ext, lo_cl, hi_ext, hi_cl):
    return C.Constr(0, (C.bound(lo_ext, lo_cl), C.bound(hi_ext, hi_cl)))

def ctx(red, signers, lo, purpose=None, redeemer=None):
    return ctxv(red if redeemer is None else redeemer, signers,
                C.interval_half_open(lo, lo + 1_000_000), CONFIG, purpose)

def ctxv(red, signers, validity, datum=CONFIG, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, COMMITTER, 5_000_000)],
                     signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, red, si)

cases = [
    ("timeout committer-signed lower=1001 (source ACCEPT)", ctx(TIMEOUT_R, [COMMITTER], 1001), CONFIG, TIMEOUT_R, "accept", "accept"),  # HtlcValidator.scala:57-60
    ("timeout committer-signed lower=1000 inclusive-boundary (source ACCEPT)", ctx(TIMEOUT_R, [COMMITTER], 1000), CONFIG, TIMEOUT_R, "accept", "accept"),  # HtlcValidator.scala:57-60
    ("timeout committer-signed lower=999 (source REJECT)", ctx(TIMEOUT_R, [COMMITTER], 999), CONFIG, TIMEOUT_R, "reject", "reject"),  # HtlcValidator.scala:57-60
    ("timeout wrong-signer lower=1001 (source REJECT)", ctx(TIMEOUT_R, [OTHER], 1001), CONFIG, TIMEOUT_R, "reject", "reject"),  # HtlcValidator.scala:60
    ("timeout multi-signer committer+other lower=1001 (source ACCEPT)", ctx(TIMEOUT_R, [COMMITTER, OTHER], 1001), CONFIG, TIMEOUT_R, "accept", "accept"),  # HtlcValidator.scala:60
    ("timeout committer-signed lower=1000 upper PosInf (source ACCEPT lower-only)", ctxv(TIMEOUT_R, [COMMITTER], bnds(C.finite(1000), True, POSINF, True)), CONFIG, TIMEOUT_R, "accept", "accept"),  # HtlcValidator.scala:57
    ("timeout committer-signed open lower (1000,False) (source ACCEPT raw t)", ctxv(TIMEOUT_R, [COMMITTER], bnds(C.finite(1000), False, POSINF, True)), CONFIG, TIMEOUT_R, "accept", "accept"),  # HtlcValidator.scala:57
    ("timeout committer-signed lower=1001 no signers (source REJECT)", ctx(TIMEOUT_R, [], 1001), CONFIG, TIMEOUT_R, "reject", "reject"),  # HtlcValidator.scala:60
    ("timeout redeemer Constr-0-with-extra-field (source ACCEPT nullary+extra; artifact agrees, payload ignored)", ctx(TIMEOUT_R_EXTRA, [COMMITTER], 1000), CONFIG, TIMEOUT_R_EXTRA, "accept", "accept"),  # HtlcValidator.scala:23-25
    ("timeout NegInf lower datum timeout=0 (source ACCEPT; artifact disclosed REJECT)", ctxv(TIMEOUT_R, [COMMITTER], bnds(NEGINF, True, POSINF, True), datum=C.Constr(0, (C.b(COMMITTER), C.b(RECEIVER), C.b(b"image-digest-0123456789abcdef"), C.i(0)))), C.Constr(0, (C.b(COMMITTER), C.b(RECEIVER), C.b(b"image-digest-0123456789abcdef"), C.i(0))), TIMEOUT_R, "accept", "reject"),  # HtlcValidator.scala:57
    ("timeout committer-signed open lower (999,False) (source REJECT; artifact known ACCEPT)", ctxv(TIMEOUT_R, [COMMITTER], bnds(C.finite(999), False, POSINF, True)), CONFIG, TIMEOUT_R, "reject", "accept"),  # HtlcValidator.scala:57
    ("timeout NegInf lower timeout=1000 (source REJECT)", ctxv(TIMEOUT_R, [COMMITTER], bnds(NEGINF, True, POSINF, True)), CONFIG, TIMEOUT_R, "reject", "reject"),  # HtlcValidator.scala:57
    ("reveal receiver-signed in-time preimage/image mismatch (source REJECT sha3; artifact agrees REJECT)", ctx(REVEAL_R, [RECEIVER], -999000), CONFIG, REVEAL_R, "reject", "reject"),  # HtlcValidator.scala:66
    ("reveal receiver-signed hi=995 preimage/image mismatch (source REJECT sha3; artifact agrees REJECT)", ctxv(REVEAL_R, [RECEIVER], C.interval_half_open(-999000, 995)), CONFIG, REVEAL_R, "reject", "reject"),  # HtlcValidator.scala:66
    ("reveal receiver-signed past timeout (source REJECT)", ctx(REVEAL_R, [RECEIVER], 500), CONFIG, REVEAL_R, "reject", "reject"),  # HtlcValidator.scala:64
    ("reveal receiver-signed hi=PosInf (source REJECT)", ctxv(REVEAL_R, [RECEIVER], bnds(C.finite(0), True, POSINF, True)), CONFIG, REVEAL_R, "reject", "reject"),  # HtlcValidator.scala:62
    ("reveal committer-signed in-time (source REJECT)", ctxv(REVEAL_R, [COMMITTER], C.interval_half_open(0, 1000)), CONFIG, REVEAL_R, "reject", "reject"),  # HtlcValidator.scala:65
    ("reveal wrong-preimage receiver-signed in-time (source REJECT)", ctxv(C.Constr(1, (C.b(b"wrong"),)), [RECEIVER], C.interval_half_open(0, 1000)), CONFIG, C.Constr(1, (C.b(b"wrong"),)), "reject", "reject"),  # HtlcValidator.scala:66
    ("reveal receiver-signed sha2-image in-time (source REJECT sha3 != sha2)", ctxv(REVEAL_R, [RECEIVER], C.interval_half_open(0, 1000), datum=SHA2_IMAGE), SHA2_IMAGE, REVEAL_R, "reject", "reject"),  # HtlcValidator.scala:14-19
    ("timeout datum Nothing (source REJECT)", ctxv(TIMEOUT_R, [COMMITTER], C.interval_half_open(1000, 1001000), datum=None), None, TIMEOUT_R, "reject", "reject"),  # HtlcValidator.scala:54
    ("timeout datum I 0 (source REJECT)", ctxv(TIMEOUT_R, [COMMITTER], C.interval_half_open(1000, 1001000), datum=C.i(0)), C.i(0), TIMEOUT_R, "reject", "reject"),  # HtlcValidator.scala:54
    ("timeout datum Config 3 fields (source REJECT)", ctxv(TIMEOUT_R, [COMMITTER], C.interval_half_open(1000, 1001000), datum=CONFIG_SHORT3), CONFIG_SHORT3, TIMEOUT_R, "reject", "reject"),  # HtlcValidator.scala:14-19
    ("timeout datum Config tag 1 (source ACCEPT; artifact stricter REJECT)", ctxv(TIMEOUT_R, [COMMITTER], C.interval_half_open(1000, 1001000), datum=CONFIG_TAG1), CONFIG_TAG1, TIMEOUT_R, "accept", "reject"),  # HtlcValidator.scala:23-25
    ("timeout datum Config extra trailing field (source ACCEPT; artifact stricter REJECT)", ctxv(TIMEOUT_R, [COMMITTER], C.interval_half_open(1000, 1001000), datum=CONFIG_EXTRA), CONFIG_EXTRA, TIMEOUT_R, "accept", "reject"),  # HtlcValidator.scala:14-19
    ("timeout redeemer Constr 2 (source REJECT)", ctx(REDEEM_CONSTR2, [COMMITTER], 1000), CONFIG, REDEEM_CONSTR2, "reject", "reject"),  # HtlcValidator.scala:23-25
    ("timeout redeemer I 0 (source REJECT)", ctx(REDEEM_I0, [COMMITTER], 1000), CONFIG, REDEEM_I0, "reject", "reject"),  # HtlcValidator.scala:23-25
    ("timeout minting-purpose (source REJECT MustBeSpending)", ctx(TIMEOUT_R, [COMMITTER], 1001, purpose=MINT), CONFIG, TIMEOUT_R, "reject", "reject"),  # HtlcValidator.scala:43
    ("timeout voting-purpose (source REJECT)", ctx(TIMEOUT_R, [COMMITTER], 1001, purpose=VOTE), CONFIG, TIMEOUT_R, "reject", "reject"),  # HtlcValidator.scala:43
    ("timeout receiver-only lower=1001 (source REJECT)", ctx(TIMEOUT_R, [RECEIVER], 1001), CONFIG, TIMEOUT_R, "reject", "reject"),  # HtlcValidator.scala:60
    ("timeout NegInf lower datum timeout=-5 (source ACCEPT; artifact disclosed REJECT)", ctxv(TIMEOUT_R, [COMMITTER], bnds(NEGINF, True, POSINF, True), datum=NEG5_CONFIG), NEG5_CONFIG, TIMEOUT_R, "accept", "reject"),  # HtlcValidator.scala:57
    ("timeout PosInf lower timeout=1000 (source REJECT)", ctxv(TIMEOUT_R, [COMMITTER], bnds(POSINF, True, POSINF, True)), CONFIG, TIMEOUT_R, "reject", "reject"),  # HtlcValidator.scala:57
    ("timeout committer==receiver datum committer-signed lower=1001 (source ACCEPT)", ctxv(TIMEOUT_R, [COMMITTER], C.interval_half_open(1000, 1001000), datum=SELFCOMMIT_CONFIG), SELFCOMMIT_CONFIG, TIMEOUT_R, "accept", "accept"),  # HtlcValidator.scala:60
    ("reveal(PRE) receiver-signed in-time sha3-image (source ACCEPT; artifact disclosed REJECT)", ctxv(GEN_REVEAL_R, [RECEIVER], C.interval_half_open(-999000, 1000), datum=GEN_CONFIG), GEN_CONFIG, GEN_REVEAL_R, "accept", "reject"),  # HtlcValidator.scala:62-66
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
