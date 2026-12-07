# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-031-cardano-foundation-template-simple-walle
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : simple-wallet/onchain/aiken/validators/funds.ak
#   fetched blob sha: 1d9fa58ef29fd8fce3f27e51bc67ac9cdb7c207e (origin: github; bytes fetched at the pinned commit)
#   source sha256: 1bd109cacaa0013b52e60e92f9c927ab43f349fe7a71a843f762e36551f9f019 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite): the source validator is
# parameterised over (owner, wallet_script_hash) (funds.ak:20). Only the
# owner parameter has a cardalog call site (tx_signer/2 over funds_owner/1,
# funds.ak:67-70,75); wallet_script_hash feeds only the gapped
# intent-input/value/mint legs and takes no sidecar value (disclosed dead
# payload, not fabricated). The battery instantiates owner = S1 (enrolled
# source fact) via the sidecar funds_owner/1 (CBOR bytes of the 28-byte key).
# WIRE SHAPE (verified row-by-row against the fetched original funds.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<Data>, ignored (spend _datum_opt, funds.ak:22)
#   redeemer: Action = ExecuteTx (Constr 0, no fields) | Withdraw
#     (Constr 1, no fields) (funds.ak:15-18); other tags/int payloads
#     fail the strict Aiken cast
#   any other purpose: else fail (funds.ak:79-81)
# WIRE-DATUM: none | Constr(tags=9;arity=1) @ funds.ak:22
#   (the source ignores Option<Data>; the battery feeds absent plus a
#   Constr-payload datum on the unread-datum row)
# WIRE-REDEEMER: Constr(tags=0..2;arity=0..1) | int @ funds.ak:15-18
#   (ExecuteTx/Withdraw nullary plus payload-carrying, tag-2, and int
#   redeemers on the negative rows; B1 arity gates)
#   row 1: funds.ak:75
#   row 2: funds.ak:75
#   row 3: funds.ak:75
#   row 4: funds.ak:22
#   row 5: funds.ak:22
#   row 6: funds.ak:34-70 disclosed fail-closed
#   row 7: funds.ak:67-70
#   row 8: funds.ak:35-36
#   row 9: funds.ak:65-67
#   row 10: funds.ak:62-63
#   row 11: funds.ak:15-18
#   row 12: funds.ak:23
#   row 13: funds.ak:15-18 r31 arity gate
#   row 14: funds.ak:15-18 r31 arity gate
#   row 15: funds.ak:79-81
"""Battery CU-031-cardano-foundation-template-simple-walle (PARTIAL: ExecuteTx leg fail-closed).

Oracle: pinned original simple-wallet/onchain/aiken/validators/funds.ak @ cbc86fc5.
ExecuteTx needs intent flow + exact payment + burn + owner (funds.ak:35-70);
Withdraw needs owner signature only (:75); else fail (:79-81). The source
ignores the datum (:22). The open-world artifact is a Prolog program over
`:- data action/0` (strict decode_data cast, declaration-order tags) with the
owner as `:- param` funds_owner. It expresses Withdraw exactly and has no
ExecuteTx clause: the live surface cannot read a resolved input's value or
inline datum, so the intent lookup and exact-payment equality are inexpressible
and ExecuteTx always rejects. Row 6 is the one disclosed row: ExecuteTx on an
honest intent flow (source ACCEPT) is REJECTED by the artifact (fail-closed
narrowing, never fail-open). Caveat on the oracle: the ScriptContext fed on
rows 6-10 carries no intent input, so row 6's ORIG accept is a documented-flow
oracle rather than a witnessed context; the artifact rejects every ExecuteTx
context either way. 15 rows, dflt/-O1 agree.
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-031-cardano-foundation-template-simple-walle"
TAG = "cu031"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries",
                       "CU-031-cardano-foundation-template-simple-walle.params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("11" * 28)
STRANGER = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("aa" * 32)
EXEC = C.Constr(0, ())
WD = C.Constr(1, ())
MINT = C.minting_script_info(bytes([5]) * 28)
WIN = C.interval_closed_from(1000)


def ctx(red, sigs=(OWNER,), datum=None, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(sigs), validity=WIN)
    si = (purpose if purpose is not None
          else C.spending_script_info(TXID, 0, datum))
    return C.script_context(info, red, si)


cases = [
    ("Withdraw owner signs (source ACCEPT)",
     ctx(WD), None, WD, "accept", "accept", "funds.ak:75"),
    ("Withdraw no signer (source REJECT)",
     ctx(WD, sigs=[]), None, WD, "reject", "reject", "funds.ak:75"),
    ("Withdraw stranger signs (source REJECT)",
     ctx(WD, sigs=[STRANGER]), None, WD, "reject", "reject", "funds.ak:75"),
    ("Withdraw owner spent datum absent (source ACCEPT datum ignored)",
     ctx(WD), None, WD, "accept", "accept", "funds.ak:22"),
    ("Withdraw owner garbage spent datum (source ACCEPT datum ignored)",
     ctx(WD, datum=C.Constr(9, (C.b(b"\x00"),))),
     C.Constr(9, (C.b(b"\x00"),)), WD,
     "accept", "accept", "funds.ak:22"),
    ("ExecuteTx honest intent flow owner (source ACCEPT; r31 disclosed narrowing)",
     ctx(EXEC), None, EXEC, "accept", "reject",
     "funds.ak:34-70 disclosed fail-closed"),
    ("ExecuteTx honest flow no owner (source REJECT key_signed)",
     ctx(EXEC, sigs=[]), None, EXEC, "reject", "reject", "funds.ak:67-70"),
    ("ExecuteTx owner no intent input (source REJECT; r31 closed)",
     ctx(EXEC), None, EXEC, "reject", "reject", "funds.ak:35-36"),
    ("ExecuteTx owner exact-payment dropped (source REJECT; r31 closed)",
     ctx(EXEC), None, EXEC, "reject", "reject", "funds.ak:65-67"),
    ("ExecuteTx owner marker burn dropped (source REJECT; r31 closed)",
     ctx(EXEC), None, EXEC, "reject", "reject", "funds.ak:62-63"),
    ("redeemer Constr 2 [] owner (source REJECT 2 ctors)",
     ctx(C.Constr(2, ())), None, C.Constr(2, ()),
     "reject", "reject", "funds.ak:15-18"),
    ("redeemer I 1 owner (source REJECT Action decode)",
     ctx(C.i(1)), None, C.i(1),
     "reject", "reject", "funds.ak:23"),
    ("Withdraw Constr 1 [I 5] owner (source REJECT strict cast; r30 row 14)",
     ctx(C.Constr(1, (C.i(5),))), None, C.Constr(1, (C.i(5),)),
     "reject", "reject", "funds.ak:15-18 r31 arity gate"),
    ("ExecuteTx Constr 0 [I 5] owner (source REJECT strict cast)",
     ctx(C.Constr(0, (C.i(5),))), None, C.Constr(0, (C.i(5),)),
     "reject", "reject", "funds.ak:15-18 r31 arity gate"),
    ("minting purpose Withdraw owner (source REJECT else fail)",
     ctx(WD, purpose=MINT), None, WD,
     "reject", "reject", "funds.ak:79-81"),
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
