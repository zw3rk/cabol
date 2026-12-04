# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-014-cardano-foundation-template-decentralize):
#   unit: CU-014-cardano-foundation-template-decentralize
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : decentralized-identity/fullstack/DecentralizedIdentityValidator.scala
#   fetched blob sha: 0a1be8fa45554ec6cf892539ea3cac81751b38dd (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8f13588e07f114d82fcf13b90438d33da2510f2e51e988df6dbe550292d36e57 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none parameterised (DataParameterizedValidator seeded by the
# one-shot TxOutRef; state schemas ride the sibling datum modules).
# SOURCE COPY: repo artifact (r32: TransferOwnership leg dropped,
# CU-214 posture; Revoke + all mint legs fail-closed).
# WIRE SHAPE (verified row-by-row against the fetched original DecentralizedIdentityValidator.scala):
# WIRE-DATUM: Constr(tags=0;arity=1) @ DecentralizedIdentityValidator.scala:16 | Constr(tags=0;arity=5) @ DecentralizedIdentityValidator.scala:19-26 | bytes @ DecentralizedIdentityValidator.scala:273 | none @ DecentralizedIdentityValidator.scala:273
#   (rows 6/9 negative controls: bare-bytes datum and absent datum: both REJECT)
# WIRE-REDEEMER: Constr(tags=0..1;arity=0..2) @ DecentralizedIdentityValidator.scala:38-46
# ENCODER (original type definitions fixing tag/arity/field order):
#   datums: IdentityDatum[ownerPkh] (:16); DelegationDatum[5 fields] (:19-26);
#     AttributeDatum[3 fields] (:29-34); Scalus case-class ToData
#   redeemer: TransferOwnership = Constr 0 [newOwner] / RevokeDelegate /
#     RevokeIdentity ... (:38-43, :46 tag payload decode)
#   TransferOwnership (:271-307): identity token carried, both owners sign,
#     datum updated to the new owner
# WIRE-DATUM: Constr(tags=0;arity=1) @ DecentralizedIdentityValidator.scala:16 | Constr(tags=0;arity=5) @ DecentralizedIdentityValidator.scala:19-26 | bytes @ DecentralizedIdentityValidator.scala:273 | none @ DecentralizedIdentityValidator.scala:273
#   (rows 6/9 negative controls: bare-bytes datum and absent datum: both REJECT)
# WIRE-REDEEMER: Constr(tags=0..1;arity=0..2) @ DecentralizedIdentityValidator.scala:38-46
#   row 1: DecentralizedIdentityValidator.scala:271-307 (honest TransferOwnership: source ACCEPTS; leg dropped r32 -> disclosed under-accept)
#   row 2: DecentralizedIdentityValidator.scala:285-289 (no countersig: leg dropped -> both REJECT)
#   row 3: DecentralizedIdentityValidator.scala:276-277,292-301 (no token carry: leg dropped -> both REJECT)
#   row 4: DecentralizedIdentityValidator.scala:307 (datum not updated: leg dropped -> both REJECT)
#   row 5: DecentralizedIdentityValidator.scala:46 (payload-less tag: leg dropped -> both REJECT)
#   row 6: DecentralizedIdentityValidator.scala:273 (bare-bytes datum: both REJECT)
#   row 7: DecentralizedIdentityValidator.scala:280-283 (stranger signs: both REJECT)
#   row 8: DecentralizedIdentityValidator.scala:309-326 (RevokeDelegate no burn: both REJECT)
#   row 9: DecentralizedIdentityValidator.scala:273 (no datum: both REJECT)
#   row 10: no-export posture (minting purpose: both REJECT)
"""Battery CU-014-cardano-foundation-template-decentralize (RECORDED-GAP
REJECT-ALL gapdemo: TransferOwnership leg dropped r32, all legs
fail-closed; entry predicate has no clause, every row rejects).

Oracle: pinned original DecentralizedIdentityValidator.scala @ cbc86fc5.
The r31 TransferOwnership clause accepted spends the source rejects
(countersig, token-carry, datum-update, payload-blind tag plus the review
r31 B2 wider probe classes: 12 over-accept rows in the 22-row probe), and
none of those checks has a locked-surface spelling, so the leg is dropped
(CU-214 posture): no clause selects any tag. Revoke + all mint legs keep
tag facts with no clause (fail-closed).
Row 1 is the DISCLOSED under-accept (honest transfer the source accepts,
rejected here); rows 2-10 match (both reject).
10 rows, dflt/-O1 agree.
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-014-cardano-foundation-template-decentralize"
TAG = "cu014"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("aa" * 28)
NEWOWNER = bytes.fromhex("bb" * 28)
H = bytes.fromhex("dd" * 28)
POL = bytes.fromhex("70" * 28)
ITN = b"i" + b"u" * 28
TXID0 = bytes.fromhex("70" * 32)
T_TRANSFER = C.Constr(0, (C.b(NEWOWNER), C.i(0)))
T_TRANSFER_BARE = C.Constr(0, ())
T_REVOKE_D = C.Constr(1, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def ident_datum(owner=OWNER):
    return C.Constr(0, (C.b(owner),))


def deleg_datum():
    return C.Constr(0, (C.b(ITN), C.b(bytes.fromhex("22" * 28)),
                        C.i(1000), C.i(2000), C.b(b"read")))


def script_addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.Constr(1, ())))


def valmap(extra=None, lovelace=3_000_000):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    by_cs = {}
    for (cs, tn), q in (extra or {}).items():
        by_cs.setdefault(cs, []).append((tn, q))
    for cs in sorted(by_cs):
        pairs.append((C.b(cs), C.Map(tuple((C.b(tn), C.i(q)) for tn, q in sorted(by_cs[cs])))))
    return C.Map(tuple(pairs))


def txout(addr, v, d):
    return C.Constr(0, (addr, v, inline(d) if d is not None else C.Constr(0, ()),
                        C.Constr(1, ())))


def inline(d):
    return C.Constr(2, (d,))


def script_io(txid, idx, v, d):
    return C.Constr(0, (C.tx_out_ref(txid, idx), txout(script_addr(H), v, d)))


def full_transfer_ctx(dat, signers=(OWNER, NEWOWNER), out_owner=NEWOWNER,
                      token=True, redeemer=None):
    v = valmap({(POL, ITN): 1}) if token else valmap()
    inp = script_io(TXID0, 0, v, ident_datum())
    out = txout(script_addr(H), v, inline(ident_datum(owner=out_owner)))
    info = C.tx_info(inputs=[inp], outputs=[out],
                     signatories=list(signers))
    si = C.spending_script_info(TXID0, 0, dat)
    return C.script_context(info, T_TRANSFER if redeemer is None else redeemer, si)


def simple_ctx(signers, redeemer, dat, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID0, 0, OWNER, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID0, 0, dat)
    return C.script_context(info, redeemer, si)


cases = [
    # (name, data, datum, redeemer, orig, art, cite)
    ("TransferOwnership full accept-shape (Constr datum; leg dropped r32: disclosed under-accept)",
     full_transfer_ctx(ident_datum()), ident_datum(), T_TRANSFER,
     "accept", "reject", "DecentralizedIdentityValidator.scala:271-307"),
    ("new owner does not countersign",
     full_transfer_ctx(ident_datum(), signers=(OWNER,)), ident_datum(), T_TRANSFER,
     "reject", "reject", "DecentralizedIdentityValidator.scala:285-289 countersig"),
    ("no identity token carried",
     full_transfer_ctx(ident_datum(), token=False), ident_datum(), T_TRANSFER,
     "reject", "reject", "DecentralizedIdentityValidator.scala:276-277 i-prefix scan; :292-301"),
    ("output datum not updated to new owner",
     full_transfer_ctx(ident_datum(), out_owner=OWNER), ident_datum(), T_TRANSFER,
     "reject", "reject", "DecentralizedIdentityValidator.scala:307 datum must reflect new owner"),
    ("payload-less Constr0 redeemer, full shape",
     full_transfer_ctx(ident_datum(), redeemer=T_TRANSFER_BARE), ident_datum(), T_TRANSFER_BARE,
     "reject", "reject", "DecentralizedIdentityValidator.scala:46 tag payload decode"),
    ("TransferOwnership full shape, bare-bytes datum",
     full_transfer_ctx(C.b(OWNER)), C.b(OWNER), T_TRANSFER,
     "reject", "reject", "DecentralizedIdentityValidator.scala:273 to[IdentityDatum]"),
    ("stranger-only signs full shape",
     full_transfer_ctx(ident_datum(), signers=(bytes.fromhex("99" * 28),)), ident_datum(), T_TRANSFER,
     "reject", "reject", "DecentralizedIdentityValidator.scala:280-283 current owner"),
    ("DelegationDatum + tag-1 (RevokeDelegate, no burn)",
     simple_ctx([OWNER], T_REVOKE_D, deleg_datum()), deleg_datum(), T_REVOKE_D,
     "reject", "reject", "DecentralizedIdentityValidator.scala:309-326 burn required"),
    ("TransferOwnership shape, no datum",
     full_transfer_ctx(None), None, T_TRANSFER,
     "reject", "reject", "DecentralizedIdentityValidator.scala:273 getOrFail"),
    ("minting purpose",
     simple_ctx([OWNER], T_TRANSFER, ident_datum(), purpose=MINT), ident_datum(), T_TRANSFER,
     "reject", "reject", "no-export posture"),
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
