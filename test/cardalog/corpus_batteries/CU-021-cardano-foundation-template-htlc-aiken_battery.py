# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-021-cardano-foundation-template-htlc-aiken
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : htlc/onchain/aiken/validators/htlc.ak
#   fetched blob sha: afd432fa42b9b01d26f6078507d25f4a024ee38a (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5068f8f728037e0958c3b1fdf20f51e3a55a771f33e8a42ab46acce4ab2f74ca (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (disclosed): the source validator is parameterised over secret/expiration/owner
# (htlc.ak:8-10, baked into the script hash). The artifact relocates them into the spent
# datum htlc_datum(secretDigest, expiration, owner) (CLG-19.3 default); the battery enrolls
# owner/ob as a 28-byte key and expiration 100, with digest = sha256(b"htlc-secret").
# SOURCE COPY: repo artifact (r31: full GUESS leg via redeemer_field_bytes/3 +
# sha256_eq/2 + B1 arity gate; WITHDRAW gains not(redeemer_field_value) gate)
# WIRE SHAPE (verified row-by-row against the fetched original htlc.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<Data>, IGNORED by the source (htlc.ak:19 `_datum: Option<Data>`; repo driver pycardano/htlc.py:402 "No datum is used")
#   redeemer: Htlc = GUESS{answer: ByteArray} = Constr 0 [bytes] | WITHDRAW = Constr 1 [] (htlc.ak:8-12)
#   validator core: GUESS -> sha2_256(answer) == secret (htlc.ak:29); WITHDRAW -> valid_after strictly past expiration + owner signs (htlc.ak:33-36)
# WIRE-DATUM: Constr(tags=0;arity=3) | none | int @ htlc.ak:19
#   (relocated datum, absent datum, and an int-datum negative row;
#   the source ignores Option<Data>, the artifact the same heads)
# WIRE-REDEEMER: Constr(tags=0..2;arity=0..2) @ htlc.ak:8-12
#   (GUESS/WITHDRAW plus payload-carrying, extra-field, field-less,
#   and tag-2 redeemers on the negative rows; B1 arity gates)
#   row 1: htlc.ak:33-36
#   row 2: htlc.ak:33-36
#   row 3: htlc.ak:33-36
#   row 4: htlc.ak:30-36
#   row 5: htlc.ak:30-36
#   row 6: htlc.ak:30-36
#   row 7: htlc.ak:30 valid_after finite
#   row 8: htlc.ak:36
#   row 9: htlc.ak:36
#   row 10: htlc.ak:12-15
#   row 11: htlc.ak:40-42
#   row 12: htlc.ak:29
#   row 13: htlc.ak:26-29
#   row 14: htlc.ak:26-29
#   row 15: htlc.ak:19 disclosed
#   row 16: htlc.ak:19 disclosed
#   row 17: htlc.ak:8-10 disclosed relocation
#   row 18: htlc.ak:8-10 disclosed relocation
#   row 19: htlc.ak:12-15 r31 arity gate
#   row 20: htlc.ak:12-15 field kind
#   row 21: htlc.ak:12-15 B1 arity
#   row 22: htlc.ak:12-15
#   row 23: htlc.ak:19 disclosed
"""Battery CU-021-cardano-foundation-template-htlc-aiken (PARTIAL: datum-required narrowing disclosed).

Oracle: pinned original htlc/onchain/aiken/validators/htlc.ak @ cbc86fc5.
GUESS accepts on sha2_256(answer) == secret (htlc.ak:29, no signature needed);
WITHDRAW accepts iff the validity range starts strictly after expiration and
the owner signed (:33-36). The source ignores Option<Data> (:19).
The artifact adds the full GUESS leg (exact) and gates WITHDRAW on redeemer
arity. Remaining disclosed deltas: datum-required narrowing and the
parameter-relocation widening (unchanged from the ledger).
23 rows, dflt/-O1 agree.
"""
import hashlib
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-021-cardano-foundation-template-htlc-aiken"
TAG = "cu021"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("0b" * 28)
STRANGER = bytes.fromhex("0c" * 28)
TXID = bytes.fromhex("aa" * 32)
SECRET = b"htlc-secret"
DIGEST = hashlib.sha256(SECRET).digest()
EXP = 100

DAT = C.Constr(0, (C.b(DIGEST), C.i(EXP), C.b(OWNER)))
WITHDRAW = C.Constr(1, ())
GUESS_GOOD = C.Constr(0, (C.b(SECRET),))
GUESS_BAD = C.Constr(0, (C.b(b"wrong-guess"),))
MINT = C.minting_script_info(bytes([5]) * 28)


def interval(lo=None, lo_closed=True, hi=None, hi_closed=True):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


ALWAYS = interval()


def ctx(signers=(OWNER,), validity=None, redeemer=WITHDRAW, datum=DAT,
        purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(signers),
                     validity=WIN_OK if validity is None else validity)
    si = (purpose if purpose is not None
          else C.spending_script_info(TXID, 0, datum))
    return C.script_context(info, redeemer, si)


WIN_OK = interval(EXP + 1, True, EXP + 100, False)

cases = [
    # (name, data, datum, redeemer, orig, art, cite)
    ("withdraw owner, lower closed E+1 (source ACCEPT)",
     ctx(), DAT, WITHDRAW, "accept", "accept", "htlc.ak:33-36"),
    ("withdraw owner+other, closed E+1000 finite upper (source ACCEPT)",
     ctx(signers=[STRANGER, OWNER],
         validity=interval(EXP + 1000, True, EXP + 5000, False)),
     DAT, WITHDRAW, "accept", "accept", "htlc.ak:33-36"),
    ("withdraw owner, open lower@E (source ACCEPT, vodka L>=t)",
     ctx(validity=interval(EXP, False)), DAT, WITHDRAW,
     "accept", "accept", "htlc.ak:33-36"),
    ("withdraw owner, closed@E (source REJECT strict)",
     ctx(validity=interval(EXP, True)), DAT, WITHDRAW,
     "reject", "reject", "htlc.ak:30-36"),
    ("withdraw owner, closed@E-1 (source REJECT)",
     ctx(validity=interval(EXP - 1, True)), DAT, WITHDRAW,
     "reject", "reject", "htlc.ak:30-36"),
    ("withdraw owner, open@E-1 (source REJECT)",
     ctx(validity=interval(EXP - 1, False)), DAT, WITHDRAW,
     "reject", "reject", "htlc.ak:30-36"),
    ("withdraw owner, lower -inf (source REJECT)",
     ctx(validity=interval(None)), DAT, WITHDRAW,
     "reject", "reject", "htlc.ak:30 valid_after finite"),
    ("withdraw stranger signs (source REJECT)",
     ctx(signers=[STRANGER]), DAT, WITHDRAW, "reject", "reject", "htlc.ak:36"),
    ("withdraw nobody signs (source REJECT)",
     ctx(signers=[]), DAT, WITHDRAW, "reject", "reject", "htlc.ak:36"),
    ("redeemer Constr 2 [] (source REJECT no 3rd arm)",
     ctx(redeemer=C.Constr(2, ())), DAT, C.Constr(2, ()),
     "reject", "reject", "htlc.ak:12-15"),
    ("minting purpose (source REJECT else fail)",
     ctx(purpose=MINT), DAT, WITHDRAW, "reject", "reject", "htlc.ak:40-42"),
    ("guess wrong preimage (source REJECT)",
     ctx(signers=[], redeemer=GUESS_BAD), DAT, GUESS_BAD,
     "reject", "reject", "htlc.ak:29"),
    ("guess correct preimage, no sig (source ACCEPT; rewrite exact)",
     ctx(signers=[], redeemer=GUESS_GOOD), DAT, GUESS_GOOD,
     "accept", "accept", "htlc.ak:26-29"),
    ("guess correct preimage, owner signs after expiry (source ACCEPT; exact)",
     ctx(redeemer=GUESS_GOOD), DAT, GUESS_GOOD,
     "accept", "accept", "htlc.ak:26-29"),
    ("withdraw no datum (source ACCEPT datum ignored; disclosed narrowing)",
     ctx(purpose=C.spending_script_info(TXID, 0, None)), None, WITHDRAW,
     "accept", "reject", "htlc.ak:19 disclosed"),
    ("withdraw datum I 0 (source ACCEPT datum ignored; disclosed narrowing)",
     ctx(datum=C.i(0)), C.i(0), WITHDRAW,
     "accept", "reject", "htlc.ak:19 disclosed"),
    ("RELOC datum owner=X, X signs (orig instance owner O rejects; disclosed)",
     ctx(signers=[STRANGER],
         datum=C.Constr(0, (C.b(DIGEST), C.i(EXP), C.b(STRANGER)))),
     C.Constr(0, (C.b(DIGEST), C.i(EXP), C.b(STRANGER))), WITHDRAW,
     "reject", "accept", "htlc.ak:8-10 disclosed relocation"),
    ("RELOC datum expiry 0, lower 10 (orig E=100 rejects; disclosed)",
     ctx(signers=[OWNER], validity=interval(10, True),
         datum=C.Constr(0, (C.b(DIGEST), C.i(0), C.b(OWNER)))),
     C.Constr(0, (C.b(DIGEST), C.i(0), C.b(OWNER))), WITHDRAW,
     "reject", "accept", "htlc.ak:8-10 disclosed relocation"),
    ("WITHDRAW payload Constr 1 [I 5] (source REJECT strict cast; r30 finding)",
     ctx(redeemer=C.Constr(1, (C.i(5),))), DAT, C.Constr(1, (C.i(5),)),
     "reject", "reject", "htlc.ak:12-15 r31 arity gate"),
    ("GUESS non-bytes field Constr 0 [I 5] (source REJECT)",
     ctx(signers=[], redeemer=C.Constr(0, (C.i(5),))),
     DAT, C.Constr(0, (C.i(5),)),
     "reject", "reject", "htlc.ak:12-15 field kind"),
    ("GUESS extra field Constr 0 [answer, I 0] (source REJECT arity)",
     ctx(signers=[], redeemer=C.Constr(0, (C.b(SECRET), C.i(0)))),
     DAT, C.Constr(0, (C.b(SECRET), C.i(0))),
     "reject", "reject", "htlc.ak:12-15 B1 arity"),
    ("GUESS field-less Constr 0 [] (source REJECT)",
     ctx(signers=[], redeemer=C.Constr(0, ())),
     DAT, C.Constr(0, ()),
     "reject", "reject", "htlc.ak:12-15"),
    ("GUESS correct preimage, absent datum (source ACCEPT None; disclosed)",
     ctx(signers=[], redeemer=GUESS_GOOD,
         purpose=C.spending_script_info(TXID, 0, None)),
     None, GUESS_GOOD, "accept", "reject", "htlc.ak:19 disclosed"),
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
