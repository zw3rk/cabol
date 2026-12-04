# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-020-cardano-foundation-template-factory-scal):
#   unit: CU-020-cardano-foundation-template-factory-scal
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : factory/fullstack/scalus/Factory.scala
#   fetched blob sha: 9d64adee0f21166d5258eaf2f3e846fa3fee650d (origin: github; bytes fetched at the pinned commit)
#   source sha256: 610261602ee2859b0abaf770b2515c2dc3f4e41be63733ffed845a4bed1fe846 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: factory policy id bound from the sidecar
# CU-020-cardano-foundation-template-factory-scal.params.json (deployment placeholder;
# Data CBOR 581c + 28 bytes). State schema rides the sibling product_datum_v1.
# SOURCE COPY: repo artifact (r31: spend leg validateSpend exact; Create/Destroy
# mint legs fail-closed, no minting-purpose head).
# WIRE SHAPE (verified row-by-row against the fetched original Factory.scala):
# WIRE-DATUM: Constr(tags=0;arity=2) @ Factory.scala:173 | Constr(tags=1;arity=2) @ Factory.scala:173 | none @ Factory.scala:173
#   (rows 8/9 negative controls: wrong tag-1 datum and absent datum: both REJECT)
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ Factory.scala:172-191
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: ProductDatum(tag, creator) (:173); redeemer unread in spend (:172-191)
#   spend: creator signs (:179); OWN input holds exactly one token pair
#     under factoryPolicyId (:182-186, qty unchecked :184);
#     tx.mint.quantityOf(policy, thatName) == -1 (:189-190)
#   mint legs Create (:88-127) / Destroy (:145-155): no locked purpose head,
#     fail-closed
# WIRE-DATUM: Constr(tags=0;arity=2) @ Factory.scala:173 | Constr(tags=1;arity=2) @ Factory.scala:173 | none @ Factory.scala:173
#   (rows 8/9 negative controls: wrong tag-1 datum and absent datum: both REJECT)
# WIRE-REDEEMER: unit (unread) @ Factory.scala:172-191
#   row 1: Factory.scala:172-191 (creator, one pair, burn -1: both ACCEPT)
#   row 2: Factory.scala:179 (stranger signs: both REJECT)
#   row 3: Factory.scala:182-186 (two pairs: both REJECT)
#   row 4: Factory.scala:189-190 (burn -2: both REJECT)
#   row 5: Factory.scala:189-190 (wrong name: both REJECT)
#   row 6: Factory.scala:189-190 (no mint: both REJECT)
#   row 7: Factory.scala:182 getOrFail (no factory token: both REJECT)
#   row 8: Factory.scala:ToData (wrong datum tag: both REJECT)
#   row 9: Factory.scala:173 (no datum: both REJECT)
#   row 10: no-export posture (minting purpose: both REJECT)
#   row 11: Factory.scala:182-186 own input only (second input other token: both ACCEPT)
#   row 12: Factory.scala:184 (input qty 5 unchecked: both ACCEPT)
#   row 13: Factory.scala:189-190 (mint +1: both REJECT)
#   row 14: Factory.scala:Scalus PubKeyHash FromData (27-byte creator: both REJECT)
"""Battery CU-020-cardano-foundation-template-factory-scal (PARTIAL: spend
leg 14/14 exact; mint legs fail-closed).

Oracle: pinned original Factory.scala @ cbc86fc5.
14 rows, dflt/-O1 agree.
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-020-cardano-foundation-template-factory-scal"
TAG = "cu020"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(os.path.join(W, "test/cardalog/corpus_batteries"), UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

P = bytes.fromhex("ab" * 28)
TN = b"prod1"
TN2 = b"prod2"
CREATOR = bytes.fromhex("cc" * 28)
STRANGER = bytes.fromhex("99" * 28)
H = bytes.fromhex("dd" * 28)
TAGB = b"t"
TXID0 = bytes.fromhex("70" * 32)
TXID1 = bytes.fromhex("71" * 32)
UNIT_DATA = C.Constr(0, ())


def value(entries, lovelace=3_000_000):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    by_cs = {}
    for (cs, tn), q in entries.items():
        by_cs.setdefault(cs, []).append((tn, q))
    for cs in sorted(by_cs):
        pairs.append((C.b(cs), C.Map(tuple((C.b(tn), C.i(q)) for tn, q in sorted(by_cs[cs])))))
    return C.Map(tuple(pairs))


def script_input(txid, idx, h, valmap):
    addr = C.Constr(0, (C.Constr(1, (C.b(h),)), C.Constr(1, ())))
    txout = C.Constr(0, (addr, valmap, C.Constr(0, ()), C.Constr(1, ())))
    return C.Constr(0, (C.tx_out_ref(txid, idx), txout))


def datum(tag=TAGB, creator=CREATOR):
    return C.Constr(0, (C.b(tag), C.b(creator)))


def ctx(signers, inputs, mint, dat, purpose_ref=(TXID0, 0), purpose=None):
    info = C.tx_info(inputs=list(inputs), signatories=list(signers),
                     mint=mint if mint is not None else C.empty_map())
    txid, idx = purpose_ref
    si = purpose if purpose is not None else C.spending_script_info(txid, idx, dat)
    return C.script_context(info, UNIT_DATA, si)


OWN1 = script_input(TXID0, 0, H, value({(P, TN): 1}))
MINT1 = C.mint_value(P, TN, -1)
MINT = C.minting_script_info(P)

cases = [
    # (name, data, datum, redeemer, orig, art, cite)
    ("creator signs, one pair, burn -1",
     ctx([CREATOR], [OWN1], MINT1, datum()), datum(), UNIT_DATA,
     "accept", "accept", "Factory.scala:172-191"),
    ("stranger signs",
     ctx([STRANGER], [OWN1], MINT1, datum()), datum(), UNIT_DATA,
     "reject", "reject", "Factory.scala:179"),
    ("own input holds two pairs",
     ctx([CREATOR], [script_input(TXID0, 0, H, value({(P, TN): 1, (P, TN2): 1}))],
          MINT1, datum()), datum(), UNIT_DATA,
     "reject", "reject", "Factory.scala:182-186"),
    ("burn qty -2",
     ctx([CREATOR], [OWN1], C.mint_value(P, TN, -2), datum()), datum(), UNIT_DATA,
     "reject", "reject", "Factory.scala:189-190"),
    ("burn wrong name",
     ctx([CREATOR], [OWN1], C.mint_value(P, TN2, -1), datum()), datum(), UNIT_DATA,
     "reject", "reject", "Factory.scala:189-190"),
    ("no mint at all",
     ctx([CREATOR], [OWN1], None, datum()), datum(), UNIT_DATA,
     "reject", "reject", "Factory.scala:189-190"),
    ("own input holds no factory token",
     ctx([CREATOR], [script_input(TXID0, 0, H, value({}))], None, datum()), datum(), UNIT_DATA,
     "reject", "reject", "Factory.scala:182 getOrFail"),
    ("wrong datum tag",
     ctx([CREATOR], [OWN1], MINT1, C.Constr(1, (C.b(TAGB), C.b(CREATOR)))), C.Constr(1, (C.b(TAGB), C.b(CREATOR))), UNIT_DATA,
     "reject", "reject", "Factory.scala:ToData"),
    ("no datum",
     ctx([CREATOR], [OWN1], MINT1, None), None, UNIT_DATA,
     "reject", "reject", "Factory.scala:173 decoded ProductDatum"),
    ("minting purpose",
     ctx([CREATOR], [OWN1], MINT1, datum(), purpose=MINT), datum(), UNIT_DATA,
     "reject", "reject", "Factory.scala:no-export posture"),
    ("second input same script other token",
     ctx([CREATOR],
         [OWN1, script_input(TXID1, 5, H, value({(P, TN2): 1}))],
         MINT1, datum()), datum(), UNIT_DATA,
     "accept", "accept", "Factory.scala:182-186 own input only"),
    ("input qty 5 (unchecked), burn -1",
     ctx([CREATOR], [script_input(TXID0, 0, H, value({(P, TN): 5}))],
          MINT1, datum()), datum(), UNIT_DATA,
     "accept", "accept", "Factory.scala:184 qty ignored"),
    ("mint +1 instead of burn",
     ctx([CREATOR], [OWN1], C.mint_value(P, TN, 1), datum()), datum(), UNIT_DATA,
     "reject", "reject", "Factory.scala:189-190"),
    ("27-byte creator key",
     ctx([bytes.fromhex("27" * 27)], [OWN1], MINT1,
         datum(creator=bytes.fromhex("27" * 27))), datum(creator=bytes.fromhex("27" * 27)), UNIT_DATA,
     "reject", "reject", "Factory.scala:Scalus PubKeyHash FromData"),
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
