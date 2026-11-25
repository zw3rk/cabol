# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-236-pyscc-prototype-example):
#   unit: CU-236-pyscc-prototype-example
#   original: OpShin/pyscc @ 252a1e091b03785ac0d8240fabcdf6bee8020246 : examples/real_sc.py
#   fetched blob sha: d6b0c8ef10154931797cc946ec63916ddd0f2b4b (origin: github)
#   source sha256: 117a7bbd711281bd8c3213a8b54e832fa832dd1d76ebd08597d2f4716bd686b2
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none parameterised. The authorized key is datum
# configuration (no CLG-19.3 relocation). State schema comes from the
# sibling cancel_datum_v1 datum module.
# SOURCE COPY: repo artifact (r31: sibling installed, E3102 retired; the
# pre-existing complete clause compiles unchanged).
# WIRE SHAPE (verified row-by-row against the fetched original real_sc.py):
# ENCODER (original type definitions fixing tag/arity/field order): CancelDatum(pubkeyhash) (real_sc.py:4-6); CancelRedeemer (real_sc.py:9-10); validator (real_sc.py:13-14)
#   datum: CancelDatum(pubkeyhash: bytes), Constr 0
#   redeemer: CancelRedeemer, Constr 0, never read
#   policy: any(datum.pubkeyhash == s.value for s in signatories)
#     (raw bytes compare, :14)
#   disclosed tightening: the schema types pubkeyhash as payment_key_hash,
#     so a non-28-byte datum key rejects here while the source compares
#     raw bytes (row 5; unreachable on chain — signatories are 28-byte)
# WIRE-DATUM: Constr(tags=0;arity=1) @ real_sc.py:4-6 | none @ real_sc.py:13-14
#   (row 6 negative control: absent datum, typed param: both REJECT)
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ real_sc.py:9-10
#   (CancelRedeemer is never read by the validator)
#   row 1: real_sc.py:14 (datum key signs: both ACCEPT)
#   row 2: real_sc.py:14 (datum key among several signers: both ACCEPT)
#   row 3: real_sc.py:14 (no signer: both REJECT)
#   row 4: real_sc.py:14 (stranger only: both REJECT)
#   row 5: real_sc.py:14 (non-28-byte datum key: disclosed fail-closed tightening)
#   row 6: real_sc.py:13-14 (absent datum, typed param: both REJECT)
"""Battery CU-236-pyscc-prototype-example (PARTIAL: 5/6 match, row 5 disclosed).

Oracle: pinned original real_sc.py @ 252a1e09 (14 lines, read directly).
Datum-key signer gate; non-28-byte key tightens (fail-closed).
6 rows, dflt/-O1 agree.
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-236-pyscc-prototype-example"
TAG = "cu236"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "real_sc.py"

KEY = "00" * 28
STR = "99" * 28
SCRIPT = "ee" * 28


def c(sigs, datum="Constr 0 [B #%s]" % KEY, purpose=None):
    ins = [txin(OWN, 0, txout(SCRIPT, 5000000, script=True, datum="Constr 2 [Constr 0 [B #%s]]" % KEY))]
    return (ctx(ins, [txout(BEN, 4000000)], sigs=sigs, redeemer="Constr 0 []",
                purpose=purpose or spend(datum=datum)),
            datum, "Constr 0 []")


rows = [
  ("datum key signs", "Accept", "Accept", c([KEY]), ORIG + ":14 any(==signatories)"),
  ("datum key among several signers", "Accept", "Accept", c([STR, KEY]), ORIG + ":14"),
  ("no signer", "Reject", "Reject", c([]), ORIG + ":14"),
  ("stranger only", "Reject", "Reject", c([STR]), ORIG + ":14"),
  ("non-28-byte datum key, holder signs", "Accept", "Reject", c(["00" * 27], datum="Constr 0 [B #%s]" % ("00" * 27)), ORIG + ":14 bytes compare"),
  ("absent datum", "Reject", "Reject", (ctx([txin(OWN, 0, txout(SCRIPT, 5000000, script=True, datum="Constr 0 []"))], [txout(BEN, 4000000)], sigs=[KEY], redeemer="Constr 0 []", purpose=spend(datum=None)), None, "Constr 0 []"), ORIG + ":datum typed param"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
