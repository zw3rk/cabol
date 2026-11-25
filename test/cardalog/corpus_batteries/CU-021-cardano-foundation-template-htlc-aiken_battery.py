# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-021-cardano-foundation-template-htlc-aiken
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : htlc/onchain/aiken/validators/htlc.ak
#   fetched blob sha: afd432fa42b9b01d26f6078507d25f4a024ee38a (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5068f8f728037e0958c3b1fdf20f51e3a55a771f33e8a42ab46acce4ab2f74ca (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (disclosed): the source validator is parameterised over secret/expiration/owner
# (htlc.ak:8-10, baked into the script hash). The artifact relocates them into the spent
# datum htlc_datum(secretDigest, expiration, owner) (CLG-19.3 default); the battery enrolls
# owner/ob as a 28-byte key and expiration 100, with digest = sha256(b"htlc-secret").
# SOURCE COPY: batch copy rewrite-CU-021/CU-021-....clog (byte-identical to the repo
# artifact) plus authored htlc_datum_v1.clog carrying htlc_datum/3 (bytes, integer,
# payment_key_hash). The repo copy refuses compile (CLOG-E3103: htlc_datum/3 not in the
# resolved schema modules); the batch copy compiles default and -O1. No policy line altered.
# WIRE SHAPE (verified row-by-row against the fetched original htlc.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<Data>, IGNORED by the source (htlc.ak:19 `_datum: Option<Data>`; repo driver pycardano/htlc.py:402 "No datum is used")
#   redeemer: Htlc = GUESS{answer: ByteArray} = Constr 0 [bytes] | WITHDRAW = Constr 1 [] (htlc.ak:8-12)
#   validator core: GUESS -> sha2_256(answer) == secret (htlc.ak:29); WITHDRAW -> valid_after strictly past expiration + owner signs (htlc.ak:33-36)
# WIRE-DATUM: Constr(tags=0;arity=3) @ artifact relocation (source defines no datum schema; see DEPLOYMENT)
# WIRE-REDEEMER: Constr(tags=1;arity=0) | Constr(tags=0;arity=1) @ htlc.ak:8-12
#   row 1: htlc.ak:33-36 (WITHDRAW, owner signs, From=101>100: both ACCEPT)
#   row 2: htlc.ak:33-36 (WITHDRAW, stranger signs: both REJECT)
#   row 3: htlc.ak:33-36 (WITHDRAW, From=100==expiration, strict valid_after: both REJECT)
#   row 4: htlc.ak:29 (GUESS correct preimage: source ACCEPTS, artifact fail-closed REJECTS: disclosed)
#   row 5: htlc.ak:29 (GUESS wrong preimage: both REJECT)
#   row 6: htlc.ak:19 (datum-less WITHDRAW the source accepts: artifact datum-required REJECTS: disclosed)
#   row 7: htlc.ak:18-19 (spend-only validator, minting purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-021-cardano-foundation-template-htlc-aiken (PARTIAL).

Oracle: pinned original htlc/onchain/aiken/validators/htlc.ak @ cbc86fc5
(fetched 5068f8f7... bytes). GUESS accepts on sha2_256(answer) == secret
(htlc.ak:29, no signature needed); WITHDRAW accepts iff the validity range
starts strictly after expiration and the owner signed (:33-36). The source
ignores Option<Data> (:19).

The artifact carries only the WITHDRAW leg (GUESS fail-closed) and requires
the relocated datum. Rows 1-3, 5, 7 match exactly. Rows 4 and 6 are
DISCLOSED narrowings: a correct-preimage GUESS the source accepts (row 4),
and a datum-less WITHDRAW the source accepts (row 6).
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import hashlib
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-021-cardano-foundation-template-htlc-aiken"
TAG = "cu021"
BATCH = "/Users/angerman/Projects/zw3rk/cabol/.controller/l94-count/r29/batches/7/rewrite-CU-021-cardano-foundation-template-htlc-aiken"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("0b" * 28)
STRANGER = bytes.fromhex("0c" * 28)
TXID = bytes.fromhex("aa" * 32)
SECRET = b"htlc-secret"
DIGEST = hashlib.sha256(SECRET).digest()
EXPIRATION = 100

GUESS_GOOD = C.Constr(0, (C.b(SECRET),))
GUESS_BAD = C.Constr(0, (C.b(b"wrong-guess"),))
WITHDRAW = C.Constr(1, ())
DAT = C.Constr(0, (C.b(DIGEST), C.i(EXPIRATION), C.b(OWNER)))
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, validity, redeemer, datum_obj=DAT, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(signers),
                     validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


WIN_OK = C.interval_half_open(101, 200)
WIN_AT = C.interval_half_open(100, 200)

cases = [
    ("withdraw owner after expiry (source ACCEPT)", ctx([OWNER], WIN_OK, WITHDRAW), DAT, WITHDRAW, "accept", "accept"),  # htlc.ak:33-36
    ("withdraw stranger signs (source REJECT)", ctx([STRANGER], WIN_OK, WITHDRAW), DAT, WITHDRAW, "reject", "reject"),  # htlc.ak:33-36
    ("withdraw at expiry edge (source REJECT strict)", ctx([OWNER], WIN_AT, WITHDRAW), DAT, WITHDRAW, "reject", "reject"),  # htlc.ak:33-36
    ("guess correct preimage (source ACCEPT; artifact REJECT: disclosed)", ctx([], WIN_OK, GUESS_GOOD), DAT, GUESS_GOOD, "accept", "reject"),  # htlc.ak:29
    ("guess wrong preimage (source REJECT)", ctx([], WIN_OK, GUESS_BAD), DAT, GUESS_BAD, "reject", "reject"),  # htlc.ak:29
    ("datum-less withdraw (source ACCEPT no-datum; artifact REJECT: disclosed)", ctx([OWNER], WIN_OK, WITHDRAW, datum_obj=None), None, WITHDRAW, "accept", "reject"),  # htlc.ak:19
    ("minting purpose (source REJECT spend-only)", ctx([OWNER], WIN_OK, WITHDRAW, purpose=MINT), DAT, WITHDRAW, "reject", "reject"),  # htlc.ak:18-19
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
