# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-031-cardano-foundation-template-simple-walle
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : simple-wallet/onchain/aiken/validators/funds.ak
#   fetched blob sha: 1d9fa58ef29fd8fce3f27e51bc67ac9cdb7c207e (origin: github; bytes fetched at the pinned commit)
#   source sha256: 1bd109cacaa0013b52e60e92f9c927ab43f349fe7a71a843f762e36551f9f019 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite): the source validator is
# parameterised over (owner, wallet_script_hash) (funds.ak:20). Both
# parameters have cardalog call sites (funds_owner/1 over tx_signed_by/2,
# funds.ak:67-70,75; wallet_script_hash/1 over the intent-input marker and
# burn legs, funds.ak:35-49,62-63). The battery instantiates owner and the
# wallet script hash via the sidecar (CBOR bytes of the 28-byte keys).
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
#   row 6: funds.ak:34-70 (ExecuteTx honest intent flow: both ACCEPT)
#   row 7: funds.ak:67-70
#   row 8: funds.ak:35-36
#   row 9: funds.ak:65-67
#   row 10: funds.ak:62-63
#   row 11: funds.ak:15-18
#   row 12: funds.ak:23
#   row 13: funds.ak:15-18 r31 arity gate
#   row 14: funds.ak:15-18 r31 arity gate
#   row 15: funds.ak:79-81
#   row 16: funds.ak:65-67 (ExecuteTx overpayment: both REJECT exact equality)
#   row 17: funds.ak:35-36 (ExecuteTx two intent inputs: both REJECT)
#   row 18: funds.ak:37 (ExecuteTx intent input without inline datum: both REJECT)
#   row 19: funds.ak:35-36,46-49 (ExecuteTx marker under a foreign policy: both REJECT)
#   row 20: funds.ak:35-36 (ExecuteTx marker quantity 2: both REJECT, i_with == 1)
#   row 21: funds.ak:38 (ExecuteTx malformed intent datum: both REJECT)
#   row 22: funds.ak:34-70 (ExecuteTx honest flow plus an extra plain input: both ACCEPT)
"""Battery CU-031-cardano-foundation-template-simple-walle (FAITHFUL: 22/22 match).

Oracle: pinned original simple-wallet/onchain/aiken/validators/funds.ak @ cbc86fc5.
ExecuteTx needs intent flow + exact payment + burn + owner (funds.ak:35-70);
Withdraw needs owner signature only (:75); else fail (:79-81). The source
ignores the datum (:22). The open-world artifact is a Prolog program over
`:- data action/0` (strict decode_data cast, declaration-order tags) with the
owner and the wallet script hash as `:- param` deployment values. Withdraw is
exact; ExecuteTx is exact: exactly one input with marker quantity 1 under the
wallet policy, its inline PaymentIntent datum, exact payment sum to the
recipient, existential marker burn of -1, owner signature. Rows 16-21 pin the
ExecuteTx reject legs (overpayment, two intents, missing datum, foreign
policy, wrong quantity, malformed datum); row 22 shows an extra plain input
is ignored by both sides. 22 rows, dflt/-O1 agree.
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
WALLET = bytes.fromhex("77" * 28)
FOREIGN = bytes.fromhex("99" * 28)
RECIP = bytes.fromhex("55" * 28)
ITXID = bytes.fromhex("bb" * 32)
MARKER = b"INTENT_MARKER"
AMT = 5_000_000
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


def intent_value(marker_qty=1, policy=WALLET, lovelace=6_000_000):
    return C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),))),
                  (C.b(policy), C.Map(((C.b(MARKER), C.i(marker_qty)),)))))


def intent_datum(recipient=RECIP, amt=AMT, payload=b""):
    return C.Constr(0, (C.ledger_address(recipient), C.i(amt), C.b(payload)))


def intent_txout(value_map, datum=None, addr_data=None):
    a = addr_data if addr_data is not None else C.ledger_address(OWNER)
    od = C.Constr(0, ()) if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (a, value_map, od, C.Constr(1, ())))


def intent_txin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def exec_ctx(inputs, outputs, mint, sigs=(OWNER,), red=EXEC, datum=None,
             purpose=None):
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs), mint=mint,
                     signatories=list(sigs), validity=WIN)
    si = (purpose if purpose is not None
          else C.spending_script_info(TXID, 0, datum))
    return C.script_context(info, red, si)


INTENT_IN = intent_txin(ITXID, 0, intent_txout(intent_value(), intent_datum()))
PAY = [C.tx_out(RECIP, AMT)]
BURN = C.mint_value(WALLET, MARKER, -1)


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
    ("ExecuteTx honest intent flow owner (source ACCEPT)",
     exec_ctx([INTENT_IN], PAY, BURN), None, EXEC, "accept", "accept",
     "funds.ak:34-70"),
    ("ExecuteTx honest flow no owner (source REJECT key_signed)",
     exec_ctx([INTENT_IN], PAY, BURN, sigs=[]), None, EXEC,
     "reject", "reject", "funds.ak:67-70"),
    ("ExecuteTx owner no intent input (source REJECT)",
     ctx(EXEC), None, EXEC, "reject", "reject", "funds.ak:35-36"),
    ("ExecuteTx owner exact-payment dropped (source REJECT)",
     exec_ctx([INTENT_IN], [], BURN), None, EXEC,
     "reject", "reject", "funds.ak:65-67"),
    ("ExecuteTx owner marker burn dropped (source REJECT)",
     exec_ctx([INTENT_IN], PAY, None), None, EXEC,
     "reject", "reject", "funds.ak:62-63"),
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
    ("ExecuteTx overpayment (source REJECT exact equality)",
     exec_ctx([INTENT_IN], [C.tx_out(RECIP, AMT + 1)], BURN), None, EXEC,
     "reject", "reject", "funds.ak:65-67"),
    ("ExecuteTx two intent inputs (source REJECT)",
     exec_ctx([INTENT_IN,
               intent_txin(ITXID, 1, intent_txout(intent_value(),
                                                 intent_datum()))],
              PAY, BURN), None, EXEC,
     "reject", "reject", "funds.ak:35-36"),
    ("ExecuteTx intent input without inline datum (source REJECT)",
     exec_ctx([intent_txin(ITXID, 0, intent_txout(intent_value(), None))],
              PAY, BURN), None, EXEC,
     "reject", "reject", "funds.ak:37"),
    ("ExecuteTx marker under foreign policy (source REJECT)",
     exec_ctx([intent_txin(ITXID, 0, intent_txout(intent_value(policy=FOREIGN),
                                                 intent_datum()))],
              PAY, BURN), None, EXEC,
     "reject", "reject", "funds.ak:35-36,46-49"),
    ("ExecuteTx marker quantity 2 (source REJECT)",
     exec_ctx([intent_txin(ITXID, 0, intent_txout(intent_value(marker_qty=2),
                                                 intent_datum()))],
              PAY, BURN), None, EXEC,
     "reject", "reject", "funds.ak:35-36"),
    ("ExecuteTx malformed intent datum (source REJECT)",
     exec_ctx([intent_txin(ITXID, 0, intent_txout(intent_value(),
                                                 C.Constr(0, (C.i(1),))))],
              PAY, BURN), None, EXEC,
     "reject", "reject", "funds.ak:38"),
    ("ExecuteTx honest flow plus extra plain input (source ACCEPT)",
     exec_ctx([INTENT_IN, C.tx_in(TXID, 0, OWNER, 5_000_000)], PAY, BURN),
     None, EXEC, "accept", "accept", "funds.ak:34-70"),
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
