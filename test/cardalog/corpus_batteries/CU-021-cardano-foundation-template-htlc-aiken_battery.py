# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-021-cardano-foundation-template-htlc-aiken
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : htlc/onchain/aiken/validators/htlc.ak
#   fetched blob sha: afd432fa42b9b01d26f6078507d25f4a024ee38a (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5068f8f728037e0958c3b1fdf20f51e3a55a771f33e8a42ab46acce4ab2f74ca (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (r32 ADDENDUM 16 rewrite): the source validator is parameterised over
# secret/expiration/owner (htlc.ak:17-22, baked into the script hash). The artifact carries
# them as `:- param` deployment relations bound from this sidecar (SUB-PARAM-1):
# secret = sha256(b"htlc-secret") (string-typed for sha256_eq), expiration 100,
# owner 0b*28. The r31 datum relocation is retired.
# (CU-021-cardano-foundation-template-htlc-aiken.params.json, sha256 bound by the checker).
# SOURCE COPY: repo artifact (r31: full GUESS leg via redeemer_field_bytes/3 +
# sha256_eq/2 + B1 arity gate; WITHDRAW gains not(redeemer_field_value) gate;
# r32: instance values move from the relocated datum to `:- param`)
# WIRE SHAPE (verified row-by-row against the fetched original htlc.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<Data>, IGNORED by the source (htlc.ak:19 `_datum: Option<Data>`; repo driver pycardano/htlc.py:402 "No datum is used")
#   redeemer: Htlc = GUESS{answer: ByteArray} = Constr 0 [bytes] | WITHDRAW = Constr 1 [] (htlc.ak:8-12)
#   validator core: GUESS -> sha2_256(answer) == secret (htlc.ak:29); WITHDRAW -> valid_after strictly past expiration + owner signs (htlc.ak:33-36)
# WIRE-DATUM: none | int @ htlc.ak:19
#   (the absent datum on every row but one int-datum row: the artifact ignores
#   the datum exactly as the source ignores Option<Data>, so verdicts ride the
#   redeemer and the deployed parameters on both sides)
# WIRE-REDEEMER: Constr(tags=0..2;arity=0..2) @ htlc.ak:8-12
#   (GUESS/WITHDRAW plus payload-carrying, extra-field, field-less,
#   and tag-2 redeemers on the negative rows; B1 arity gates)
#   row 1: htlc.ak:33-36
#   row 2: htlc.ak:33-36
#   row 3: htlc.ak:33-36
#   row 4: htlc.ak:30-36
#   row 5: htlc.ak:30-36
#   row 6: htlc.ak:30-36
#   row 7: htlc.ak:30-34 valid_after finite
#   row 8: htlc.ak:36
#   row 9: htlc.ak:36
#   row 10: htlc.ak:12-15
#   row 11: htlc.ak:40-42
#   row 12: htlc.ak:29
#   row 13: htlc.ak:26-29
#   row 14: htlc.ak:26-29
#   row 15: htlc.ak:19
#   row 16: htlc.ak:19
#   row 17: htlc.ak:17-22
#   row 18: htlc.ak:17-22
#   row 19: htlc.ak:12-15 r31 arity gate
#   row 20: htlc.ak:12-15 field kind
#   row 21: htlc.ak:12-15 B1 arity
#   row 22: htlc.ak:12-15
#   row 23: htlc.ak:19
"""Battery CU-021-cardano-foundation-template-htlc-aiken (FAITHFUL: 23/23 match).

Oracle: pinned original htlc/onchain/aiken/validators/htlc.ak @ cbc86fc5.
GUESS accepts on sha2_256(answer) == secret (htlc.ak:29, no signature needed);
WITHDRAW accepts iff the validity range starts strictly after expiration and
the owner signed (:33-36). The source ignores Option<Data> (:19); the artifact
carries the instance (secret, expiration 100, owner 0b*28) as `:- param` deployment
relations bound from the sidecar, and ignores the spent datum exactly as the source
does. Rows 17-18 judge stranger/other-expiry spends under the deployed parameters
on both sides with no instance datum. 23 rows, dflt/-O1 agree.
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
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-021-cardano-foundation-template-htlc-aiken.params.json")

OWNER = bytes.fromhex("0b" * 28)
STRANGER = bytes.fromhex("0c" * 28)
TXID = bytes.fromhex("aa" * 32)
SECRET = b"htlc-secret"
DIGEST = hashlib.sha256(SECRET).digest()
EXP = 100

WITHDRAW = C.Constr(1, ())
GUESS_GOOD = C.Constr(0, (C.b(SECRET),))
GUESS_BAD = C.Constr(0, (C.b(b"wrong-guess"),))
MINT = C.minting_script_info(bytes([5]) * 28)


def interval(lo=None, lo_closed=True, hi=None, hi_closed=True):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


ALWAYS = interval()


def ctx(signers=(OWNER,), validity=None, redeemer=WITHDRAW, datum=None,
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
     ctx(), None, WITHDRAW, "accept", "accept", "htlc.ak:33-36"),
    ("withdraw owner+other, closed E+1000 finite upper (source ACCEPT)",
     ctx(signers=[STRANGER, OWNER],
         validity=interval(EXP + 1000, True, EXP + 5000, False)),
     None, WITHDRAW, "accept", "accept", "htlc.ak:33-36"),
    ("withdraw owner, open lower@E (source ACCEPT, vodka L>=t)",
     ctx(validity=interval(EXP, False)), None, WITHDRAW,
     "accept", "accept", "htlc.ak:33-36"),
    ("withdraw owner, closed@E (source REJECT strict)",
     ctx(validity=interval(EXP, True)), None, WITHDRAW,
     "reject", "reject", "htlc.ak:30-36"),
    ("withdraw owner, closed@E-1 (source REJECT)",
     ctx(validity=interval(EXP - 1, True)), None, WITHDRAW,
     "reject", "reject", "htlc.ak:30-36"),
    ("withdraw owner, open@E-1 (source REJECT)",
     ctx(validity=interval(EXP - 1, False)), None, WITHDRAW,
     "reject", "reject", "htlc.ak:30-36"),
    ("withdraw owner, lower -inf (source REJECT)",
     ctx(validity=interval(None)), None, WITHDRAW,
     "reject", "reject", "htlc.ak:30-34 valid_after finite"),
    ("withdraw stranger signs (source REJECT)",
     ctx(signers=[STRANGER]), None, WITHDRAW, "reject", "reject", "htlc.ak:36"),
    ("withdraw nobody signs (source REJECT)",
     ctx(signers=[]), None, WITHDRAW, "reject", "reject", "htlc.ak:36"),
    ("redeemer Constr 2 [] (source REJECT no 3rd arm)",
     ctx(redeemer=C.Constr(2, ())), None, C.Constr(2, ()),
     "reject", "reject", "htlc.ak:12-15"),
    ("minting purpose (source REJECT else fail)",
     ctx(purpose=MINT), None, WITHDRAW, "reject", "reject", "htlc.ak:40-42"),
    ("guess wrong preimage (source REJECT)",
     ctx(signers=[], redeemer=GUESS_BAD), None, GUESS_BAD,
     "reject", "reject", "htlc.ak:29"),
    ("guess correct preimage, no sig (source ACCEPT; rewrite exact)",
     ctx(signers=[], redeemer=GUESS_GOOD), None, GUESS_GOOD,
     "accept", "accept", "htlc.ak:26-29"),
    ("guess correct preimage, owner signs after expiry (source ACCEPT; exact)",
     ctx(redeemer=GUESS_GOOD), None, GUESS_GOOD,
     "accept", "accept", "htlc.ak:26-29"),
    ("withdraw no datum (source ACCEPT datum ignored)",
     ctx(purpose=C.spending_script_info(TXID, 0, None)), None, WITHDRAW,
     "accept", "accept", "htlc.ak:19"),
    ("withdraw datum I 0 (source ACCEPT datum ignored)",
     ctx(datum=C.i(0)), C.i(0), WITHDRAW,
     "accept", "accept", "htlc.ak:19"),
    ("stranger signs, no instance datum (params owner O rejects)",
     ctx(signers=[STRANGER]),
     None, WITHDRAW,
     "reject", "reject", "htlc.ak:17-22"),
    ("lower 10, no instance datum (params expiry 100 rejects)",
     ctx(signers=[OWNER], validity=interval(10, True)),
     None, WITHDRAW,
     "reject", "reject", "htlc.ak:17-22"),
    ("WITHDRAW payload Constr 1 [I 5] (source REJECT strict cast; r30 finding)",
     ctx(redeemer=C.Constr(1, (C.i(5),))), None, C.Constr(1, (C.i(5),)),
     "reject", "reject", "htlc.ak:12-15 r31 arity gate"),
    ("GUESS non-bytes field Constr 0 [I 5] (source REJECT)",
     ctx(signers=[], redeemer=C.Constr(0, (C.i(5),))),
     None, C.Constr(0, (C.i(5),)),
     "reject", "reject", "htlc.ak:12-15 field kind"),
    ("GUESS extra field Constr 0 [answer, I 0] (source REJECT arity)",
     ctx(signers=[], redeemer=C.Constr(0, (C.b(SECRET), C.i(0)))),
     None, C.Constr(0, (C.b(SECRET), C.i(0))),
     "reject", "reject", "htlc.ak:12-15 B1 arity"),
    ("GUESS field-less Constr 0 [] (source REJECT)",
     ctx(signers=[], redeemer=C.Constr(0, ())),
     None, C.Constr(0, ()),
     "reject", "reject", "htlc.ak:12-15"),
    ("GUESS correct preimage, absent datum (source ACCEPT None)",
     ctx(signers=[], redeemer=GUESS_GOOD,
         purpose=C.spending_script_info(TXID, 0, None)),
     None, GUESS_GOOD, "accept", "accept", "htlc.ak:19"),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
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
