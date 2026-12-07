# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-148-plutus-apps-use-case-pubkey):
#   unit: CU-148-plutus-apps-use-case-pubkey
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/PubKey.hs
#   fetched blob sha: 8005a08b463913235f42ef5e6764bdec835e5341 (origin: github)
#   source sha256: c16a63c3bf74d3ac33205456e7a37bc7b8a2ec4af7e1b7b4abb0c4fe35f08188
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the key is the validator parameter pk (PubKey.hs:38,47-52),
# carried as `:- param(pubkey_owner, pkh)` bound from the sidecar
# CU-148-plutus-apps-use-case-pubkey.params.json (28 zero bytes; each real
# deployment instantiates a distinct program). Verdicts are for this instance.
# SOURCE COPY: repo artifact (v0.2.0 open-world dialect: spending head with
# just(RawDatum), strict decode_data of datum and redeemer against the
# one-constructor type unit/0 = constr(0), then tx_signed_by the param key).
# WIRE SHAPE (verified row-by-row against the fetched original PubKey.hs):
# ENCODER (original type definitions fixing tag/arity/field order): mkValidator (PubKey.hs:38-39); DatumType/RedeemerType = () (PubKey.hs:42-44)
#   mkValidator pk' _ _ p = txSignedBy ... (datum () and redeemer ()
#     pattern-ignored at the Haskell level, :38-39)
#   DatumType = () / RedeemerType = () decoded by the typed-validator
#     wrapper Scripts.mkUntypedValidator (:42-52): a non-unit datum or
#     redeemer fails the () decode before mkValidator runs; a missing
#     datum fails the V2 spend decode; a non-spending purpose fails the
#     spending-only typed dispatch
# WIRE-DATUM: Constr(tags=0;arity=0) @ PubKey.hs:38-39 | bytes @ PubKey.hs:44-45 | Constr(tags=1;arity=0) @ PubKey.hs:44-45 | none @ PubKey.hs:44-45
#   (unit () required by the () decode: rows 6-7 feed non-unit datum shapes
#   and row 10 feeds an absent datum, all rejected before mkValidator runs)
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ PubKey.hs:38-39 | Constr(tags=5;arity=1) @ PubKey.hs:44-45 | int @ PubKey.hs:44-45
#   (unit () required by the () decode: rows 8-9 feed non-unit redeemer
#   shapes, rejected before mkValidator runs)
#   row 1: PubKey.hs:38-39 (key signs, unit datum/redeemer: ACCEPT)
#   row 2: PubKey.hs:39 (key among several signers: ACCEPT)
#   row 3: PubKey.hs:39 (no signer: REJECT)
#   row 4: PubKey.hs:39 (stranger only: REJECT)
#   row 5: PubKey.hs:39 (one byte flipped: REJECT, exact equality)
#   row 6: PubKey.hs:44-45 (non-unit datum B bytes: REJECT, () decode)
#   row 7: PubKey.hs:44-45 (datum Constr 1 []: REJECT, tag != 0)
#   row 8: PubKey.hs:44-45 (redeemer Constr 5 [I 1]: REJECT, () decode)
#   row 9: PubKey.hs:44-45 (redeemer I 0: REJECT, not a Constr)
#   row 10: V2 spend decode (missing datum Nothing: REJECT)
#   row 11: spending-only typed validator (minting purpose: REJECT)
"""Battery CU-148-plutus-apps-use-case-pubkey (FAITHFUL on the deployed
instance: all 11 rows match).

Oracle: pinned original PubKey.hs @ dbafa0ff (reviewer table r30 q3/C/p148rw.py).
Pay-to-pubkey-as-script: unit datum + unit redeemer, key signs, spending only.
11 rows, dflt/-O1 agree.
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-148-plutus-apps-use-case-pubkey"
TAG = "cu148"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")
ORIG = "PubKey.hs"

KEY = "00" * 28
STR = "99" * 28
SCRIPT = "ee" * 28
U = "Constr 0 []"


def c(sigs, datum=U, red=U, purpose=None):
    ins = [txin(OWN, 0, txout(SCRIPT, 5_000_000, script=True, datum="Constr 2 [%s]" % U))]
    return (ctx(ins, [txout(KEY, 4_000_000, datum="Constr 0 []")], sigs=sigs, redeemer=red,
                purpose=purpose or spend(datum=datum)), datum, red)


rows = [
  ("key signs, unit datum/redeemer", "Accept", "Accept", c([KEY]), ORIG + ":38-39 txSignedBy"),
  ("key among several signers", "Accept", "Accept", c([STR, KEY, "33" * 28]), ORIG + ":39"),
  ("no signer", "Reject", "Reject", c([]), ORIG + ":39"),
  ("stranger only", "Reject", "Reject", c([STR]), ORIG + ":39"),
  ("key with one byte flipped", "Reject", "Reject", c(["00" * 27 + "01"]), ORIG + ":39 exact equality"),
  ("non-unit datum B bytes", "Reject", "Reject", c([KEY], datum="B #78787878"), ORIG + ":44-45 unsafeFromBuiltinData @()"),
  ("datum Constr 1 []", "Reject", "Reject", c([KEY], datum="Constr 1 []"), ORIG + ":44-45 tag!=0"),
  ("non-unit redeemer Constr 5 [I 1]", "Reject", "Reject", c([KEY], red="Constr 5 [I 1]"), ORIG + ":44-45"),
  ("redeemer I 0", "Reject", "Reject", c([KEY], red="I 0"), ORIG + ":44-45 not a Constr"),
  ("missing datum (Nothing)", "Reject", "Reject", c([KEY], datum=None), ORIG + ":V2 needs a datum"),
  ("minting purpose, key signs", "Reject", "Reject", c([KEY], purpose="Constr 0 [B #%s]" % SCRIPT), ORIG + ":38-52 spending-only typed validator"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
