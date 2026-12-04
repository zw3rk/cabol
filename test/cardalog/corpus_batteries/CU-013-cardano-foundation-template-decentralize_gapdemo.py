# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-013-cardano-foundation-template-decentralize):
#   unit: CU-013-cardano-foundation-template-decentralize
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : decentralized-identity/onchain/aiken/validators/identity.ak
#   fetched blob sha: c8855bebdf3416c7c4aa546c076fa563b3870dd7 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8619fa852e75cc0a25ed758154523c7dccbfd3291a53c4516c717307b5ca1b8a (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none parameterised (DataParameterizedValidator; state schema
# rides the sibling identity_datum_v1 module).
# SOURCE COPY: repo artifact (r31: compiles with sibling; located gap on
# delegate-list transition checks + value preservation).
# WIRE SHAPE (verified row-by-row against the fetched original identity.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: IdentityDatum{owner, delegates} = Constr 0 [owner-B, delegates-List] (identity.ak:20-28);
#     Delegate = Constr 0 [key-B, expires-I] (identity.ak:20-23)
#   redeemer: Action = TransferOwner{new_owner} 0 / AddDelegate{delegate, expires} 1 /
#     RemoveDelegate{delegate} 2 (identity.ak:30-34)
#   every leg: exactly one continuing output at same address with decoded next state (identity.ak:57-68);
#     value preservation input_value == output_value (:80, :95, :107)
# WIRE-DATUM: Constr(tags=0;arity=2) @ identity.ak:20-28 | Constr(tags=7;arity=1) @ identity.ak:54-55 | none @ identity.ak:54-55
#   (rows 5/6 negative controls: malformed tag-7 datum and absent datum: both REJECT)
# WIRE-REDEEMER: Constr(tags=0..2;arity=0..2) @ identity.ak:30-34
#   row 1: identity.ak:57-63 (TransferOwner, no continuing cell: both REJECT after r34 demote)
#   row 2: identity.ak:57-63 (AddDelegate, no continuing cell: both REJECT after r34 demote)
#   row 3: identity.ak:57-63 (RemoveDelegate, no continuing cell: both REJECT after r34 demote)
#   row 4: identity.ak:70 (stranger signs: both REJECT)
#   row 5: identity.ak:54-55 (malformed datum tag: both REJECT)
#   row 6: identity.ak:54-55 (no datum: both REJECT)
#   row 7: identity.ak:75-82 (full valid TransferOwner: source ACCEPT, artifact REJECT: disclosed under-accept)
#   row 8: Action decode payload (payload-less redeemer: both REJECT after r34 demote)
"""Gapdemo CU-013-cardano-foundation-template-decentralize (RECORDED-GAP
reject-all: delegate-list + value-preservation + redeemer-arity unspellable).

Oracle: pinned original identity.ak @ cbc86fc5. Lane 94 r34 DEMOTE
(CLG-17(b) fail-closed): no entry clauses, every row rejects. Row 7 is
the disclosed source ACCEPT; all other rows are matched rejects.
8 rows, dflt/-O1 agree, zero over-accepts.
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-013-cardano-foundation-template-decentralize"
TAG = "cu013"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("aa" * 28)
NEWOWNER = bytes.fromhex("bb" * 28)
K2 = bytes.fromhex("22" * 28)
H = bytes.fromhex("dd" * 28)
TXID0 = bytes.fromhex("70" * 32)
T0 = C.Constr(0, ())
T0_PAYLOAD = C.Constr(0, (C.b(NEWOWNER),))
T1 = C.Constr(1, ())
T2 = C.Constr(2, ())


def delegate(key=K2, exp=2000):
    return C.Constr(0, (C.b(key), C.i(exp)))


def datum(owner=OWNER, delegates=()):
    return C.Constr(0, (C.b(owner), C.List(tuple(delegates))))


def script_addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.Constr(1, ())))


def valmap(lovelace=3_000_000):
    return C.Map((((C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))),))


def txout(addr, v, d):
    return C.Constr(0, (addr, v, d, C.Constr(1, ())))


def inline(d):
    return C.Constr(1, ()) if d is None else C.Constr(2, (d,))


def ctx(signers, redeemer, dat, outputs):
    """Spent input and purpose datum both carry dat (ledger-shaped)."""
    inp = C.Constr(0, (C.tx_out_ref(TXID0, 0),
                       txout(script_addr(H), valmap(), inline(dat))))
    info = C.tx_info(inputs=[inp], outputs=list(outputs),
                     signatories=list(signers))
    si = C.spending_script_info(TXID0, 0, dat)
    return C.script_context(info, redeemer, si)


PUBOUT = txout(C.Constr(0, (C.Constr(0, (C.b(bytes.fromhex("ee" * 28)),)),
                            C.Constr(1, ()))),
               valmap(50), C.Constr(0, ()))
# Full original-shaped TransferOwner: continuing output at the same address,
# same value, updated owner, carried-over delegates (identity.ak:75-82 +
# transfer_owner_updates_state test).
CONT = txout(script_addr(H), valmap(), inline(datum(owner=NEWOWNER, delegates=())))



cases = [
    # (name, data, datum, redeemer, orig, art, cite)
    ("owner TransferOwner, no continuing cell",
     ctx([OWNER], T0_PAYLOAD, datum(), [PUBOUT]), datum(), T0_PAYLOAD,
     "reject", "reject", "identity.ak:57-63"),
    ("owner AddDelegate, no continuing cell",
     ctx([OWNER], T1, datum(), [PUBOUT]), datum(), T1,
     "reject", "reject", "identity.ak:57-63"),
    ("owner RemoveDelegate, nonempty delegates, no continuing cell",
     ctx([OWNER], T2, datum(delegates=[delegate()]), [PUBOUT]), datum(delegates=[delegate()]), T2,
     "reject", "reject", "identity.ak:57-63"),
    ("stranger signs",
     ctx([K2], T0_PAYLOAD, datum(), [PUBOUT]), datum(), T0_PAYLOAD,
     "reject", "reject", "identity.ak:70"),
    ("malformed datum tag",
     ctx([OWNER], T0_PAYLOAD, C.Constr(7, (C.b(OWNER),)), [PUBOUT]), C.Constr(7, (C.b(OWNER),)), T0_PAYLOAD,
     "reject", "reject", "identity.ak:54-55 IdentityDatum decode"),
    ("no datum",
     ctx([OWNER], T0_PAYLOAD, None, [PUBOUT]), None, T0_PAYLOAD,
     "reject", "reject", "identity.ak:54-55 expect Some"),
    ("full valid TransferOwner (continuing cell)",
     ctx([OWNER], T0_PAYLOAD, datum(), [CONT]), datum(), T0_PAYLOAD,
     "accept", "reject", "identity.ak:75-82 + test"),
    ("payload-less Constr0 redeemer, full cell",
     ctx([OWNER], T0, datum(), [CONT]), datum(), T0,
     "reject", "reject", "identity.ak:Action decode payload"),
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
