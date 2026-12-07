# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-231-pluto-assembler-examples):
#   unit: CU-231-pluto-assembler-examples
#   original: Plutonomicon/pluto @ e0b3263702329be09a636a16b64251b15f5e1590 : examples/contracts/sample/validator.pluto
#   fetched blob sha: feec5828e939ebfe2cab935b5b9293cb9d26027e (origin: github; bytes fetched at the pinned commit)
#   source sha256: 98ce993ea539a6fed24bfcdb8ffd7607de97e8b27c58d768468d403a6cf20b74 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none parameterised (Pluto.hs assembles the program with no
# parameter application; the beneficiary key is datum-borne).
# SOURCE COPY: repo artifact (v0.2.0 open-world re-expression: bare-bytes datum via
# decode_data, signatory membership via tx_signer/3 and bytes `=`).
# WIRE SHAPE (verified row-by-row against the fetched original validator.pluto):
# WIRE-DATUM: bytes | Constr(tags=0;arity=1) | int @ validator.pluto:50
# WIRE-REDEEMER: Constr(tags=0..1;arity=0..1) | int @ validator.pluto:50
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: single Data value = beneficiary key hash as Data, bare B #pkh
#     (newtype ToData, validator.pluto:50; Offchain.hs:47; Haskell.hs:22-28)
#   redeemer: ignored second argument (validator.pluto:50; Offchain.hs:61 unit redeemer)
#   policy: accept iff datum-Data is an element of the signatory list
#     (hasElem, validator.pluto:28-36; miss -> Error, :58-61)
# WIRE-DATUM: bytes | Constr(tags=0;arity=1) | int | none @ validator.pluto:50
#   (bare bytes honest wire; Constr0/int/absent all reject both sides)
# WIRE-REDEEMER: Constr(tags=0..1;arity=0..1) | int @ validator.pluto:50
#   (unit plus ignored Constr1[I5], I7 rows: both ACCEPT)
#   row 1: validator.pluto:50-60 (beneficiary signs gift datum: both ACCEPT)
#   row 2: validator.pluto:28-36,61 (stranger signs: both REJECT)
#   row 3: validator.pluto:28-36,61 (nobody signs: both REJECT)
#   row 4: validator.pluto:28-36 EqualsData (non-member bytes datum: both REJECT; r29 battery oracle corrected)
#   row 5: V3 application needs datum arg (no datum: both REJECT; r29 battery oracle corrected)
#   row 6: spending-only sample (minting purpose: both REJECT)
#   row 7: validator.pluto:33 EqualsData (Constr0[bytes] datum: both REJECT)
#   row 8: validator.pluto:28-36 (integer datum: both REJECT)
#   row 9: validator.pluto:50 (redeemer Constr1[I5] ignored: both ACCEPT)
#   row 10: validator.pluto:50 (redeemer I7 ignored: both ACCEPT)
#   row 11: validator.pluto:28-36 (27-byte datum key + 27-byte signer: both ACCEPT, raw bytes compare)
#   row 12: validator.pluto:28-36 (27-byte datum, 28-byte signer: both REJECT)
"""Battery CU-231-pluto-assembler-examples (FAITHFUL: 12/12 match).

Oracle: pinned original validator.pluto @ e0b32637.
Bare-bytes datum = compared value; redeemer ignored.
12 rows, dflt/-O1 agree.
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-231-pluto-assembler-examples"
TAG = "cu231"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

BEN = bytes.fromhex("33" * 28)
STRANGER = bytes.fromhex("99" * 28)
Z28 = b"z" * 28
K27 = bytes.fromhex("27" * 27)
TXID = bytes.fromhex("71" * 32)
UNIT_DATA = C.Constr(0, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, datum, redeemer=UNIT_DATA, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, BEN, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    # (name, data, datum, redeemer, orig, art, cite)
    ("beneficiary signs gift datum (source ACCEPT)",
     ctx([BEN], C.b(BEN)), C.b(BEN), UNIT_DATA, "accept", "accept", "validator.pluto:50-60"),
    ("stranger signs (source REJECT)",
     ctx([STRANGER], C.b(BEN)), C.b(BEN), UNIT_DATA, "reject", "reject", "validator.pluto:28-36,61"),
    ("nobody signs (source REJECT)",
     ctx([], C.b(BEN)), C.b(BEN), UNIT_DATA, "reject", "reject", "validator.pluto:28-36,61"),
    ("beneficiary signs, non-member bytes datum (source REJECT decode)",
     ctx([BEN], C.b(Z28)), C.b(Z28), UNIT_DATA, "reject", "reject", "validator.pluto:28-36 EqualsData"),
    ("beneficiary signs, no datum (source REJECT)",
     ctx([BEN], None), None, UNIT_DATA, "reject", "reject", "V3 application needs datum arg; Offchain.hs:47"),
    ("beneficiary signs, minting purpose (source REJECT)",
     ctx([BEN], C.b(BEN), purpose=MINT), C.b(BEN), UNIT_DATA, "reject", "reject", "spending-only sample"),
    ("beneficiary signs, Constr0[bytes] datum (source REJECT)",
     ctx([BEN], C.Constr(0, (C.b(BEN),))), C.Constr(0, (C.b(BEN),)), UNIT_DATA, "reject", "reject", "validator.pluto:33 EqualsData"),
    ("beneficiary signs, integer datum (source REJECT)",
     ctx([BEN], C.i(5)), C.i(5), UNIT_DATA, "reject", "reject", "validator.pluto:28-36"),
    ("beneficiary signs, wrong redeemer Constr1[I5] (source ACCEPT ignored)",
     ctx([BEN], C.b(BEN), redeemer=C.Constr(1, (C.i(5),))), C.b(BEN), C.Constr(1, (C.i(5),)), "accept", "accept", "validator.pluto:50 redeemer ignored; Offchain.hs:61"),
    ("beneficiary signs, wrong redeemer I7 (source ACCEPT ignored)",
     ctx([BEN], C.b(BEN), redeemer=C.i(7)), C.b(BEN), C.i(7), "accept", "accept", "validator.pluto:50 redeemer ignored"),
    ("27-byte datum key + 27-byte signer (source ACCEPT raw; artifact ACCEPT raw bytes)",
     ctx([K27], C.b(K27)), C.b(K27), UNIT_DATA, "accept", "accept", "validator.pluto:28-36 (no width check)"),
    ("27-byte datum key, 28-byte signer (source REJECT)",
     ctx([BEN], C.b(K27)), C.b(K27), UNIT_DATA, "reject", "reject", "validator.pluto:28-36"),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    b = d = disclosed = 0
    fails = 0
    agree = True
    for name, data, datum, redeemer, orig, art, cite in cases:
        ds, rs = B.wire_shape(datum), B.wire_shape(redeemer)
        got = {lvl: (B.run(arts[lvl], data) if arts[lvl]
                     else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
        flag = ""
        if got["dflt"] != got["o1"]:
            agree = False
            flag += " DFLT-O1-SPLIT"
        if got["dflt"] != art or got["o1"] != art:
            fails += 1
            flag += " ART-MISMATCH"
        if orig == "accept" and art == "accept":
            b += 1
        elif orig == "reject" and art == "reject":
            d += 1
        else:
            disclosed += 1
        print("ROW %s\t%s\tdatum=%s redeemer=%s original_verdict=%s "
              "artifact_verdict=%s dflt=%s o1=%s%s"
              % (TAG, name, ds, rs, orig, art, got["dflt"], got["o1"], flag),
              flush=True)
    ok = (fails == 0 and agree)
    total = len(cases)
    print("BATTERY-RESULT: %s %s rows=%d b=%d d=%d disclosed=%d "
          "dflt_o1_agree=%s" % (UNIT, "PASS" if ok else "FAIL",
                                total, b, d, disclosed, agree),
          flush=True)
    raise SystemExit(0 if ok else 1)
