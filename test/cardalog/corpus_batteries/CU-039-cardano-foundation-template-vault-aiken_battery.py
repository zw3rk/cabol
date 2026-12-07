# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-039-cardano-foundation-template-vault-aiken
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : vault/onchain/aiken/validators/vault.ak
#   fetched blob sha: f6196f0754dd960649ca0aa02e22da7ac3192cd3 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 7b3968ac1ce84a3a7eeb66e195a78d3aba7d2492a6169373b41980dbcdfb32ba (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (disclosed): the source validator is parameterised over owner/waitTime
# (vault.ak:30, applied per deployment in vault.py:244-249). The artifact carries both as
# `:- param` deployment values bound from the sidecar (CU-039-...vault-aiken.deployment.json):
# waitTime 3600 and owner = 28 zero bytes (the battery's owner key OW).
# SOURCE COPY: v0.2.0 open-world artifact (decode_data casts over `:- data` Action and
# WithdrawDatum; only the FINALIZE leg has a clause, WITHDRAW/CANCEL always reject)
# WIRE SHAPE (verified row-by-row against the fetched original vault.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: withdrawn state ignored on WITHDRAW/CANCEL; Some WithdrawDatum{lock_time} on FINALIZE (vault.ak:75)
#   redeemer: Action = WITHDRAW = Constr 0 [] | FINALIZE = Constr 1 [] | CANCEL = Constr 2 [] (vault.ak:20-24)
#   validator core: WITHDRAW -> owner signs + conservation (vault.ak:46-51,66); FINALIZE -> owner signs + From strictly past waitTime + lock_time (vault.ak:71-73, vodka valid_after); CANCEL -> owner signs + conservation (:88-94)
# WIRE-DATUM: none | int | Constr(tags=0;arity=1..2) @ vault.ak:75
#   (the battery feeds absent/int/malformed datums on the negative rows;
#   the original decodes Option<WithdrawDatum>, the artifact the same heads)
# WIRE-REDEEMER: Constr(tags=0..3;arity=0..1) @ vault.ak:20-24
#   (the battery feeds payload-carrying and tag-3 redeemers on the
#   negative rows; dispatch is tag-only with B1 arity gates)
#   row 1: vault.ak:46-51,52-64,66 (vault.ak: W honest back 10 inline lock 100 lower 101; source ACCEPT, disclosed under-accept, WITHDRAW leg dropped r32)
#   row 2: vault.ak:46-51,66 (vault.ak: W honest back 10 no datum (drain-state); source ACCEPT, disclosed under-accept, leg dropped r32)
#   row 3: vault.ak:46-51,66 (vault.ak: W honest split back 4+6 spent Some(lock); source ACCEPT, disclosed under-accept, leg dropped r32)
#   row 4: vault.ak:67 (vault.ak: W stranger signs honest outputs)
#   row 5: vault.ak:67 (vault.ak: W nobody signs)
#   row 6: vault.ak:66 (vault.ak: W conservation short back 9; both reject, leg dropped r32)
#   row 7: vault.ak:47-51 (vault.ak: W drain to owner wallet nothing back; both reject, leg dropped r32)
#   row 8: vault.ak:52-64 (vault.ak: W continuing lock_time future 500; both reject, leg dropped r32)
#   row 9: vault.ak:52-64 (vault.ak: W continuing datum-hash output; both reject, leg dropped r32)
#   row 10: vault.ak:31 Option<WithdrawDatum> cast (vault.ak: W spent datum malformed Some(I 5) (r30 row 10; r31 datum pin; both reject, no WITHDRAW clause r32))
#   row 11: vault.ak:20-24 strict cast (vault.ak: W redeemer Constr 0 [I 1] (r30 row 11; r31 arity gate; both reject, no WITHDRAW clause r32))
#   row 12: vault.ak:88-94 (vault.ak: C honest back 10 no datum spent Some(lock); source ACCEPT, disclosed under-accept, CANCEL leg dropped r32)
#   row 13: vault.ak:95 (vault.ak: C stranger)
#   row 14: vault.ak:94 (vault.ak: C conservation short back 1; both reject, leg dropped r32)
#   row 15: vault.ak:31 shared cast (vault.ak: C spent datum malformed Some(I 5))
#   row 16: vault.ak:20-24 shared cast (vault.ak: C redeemer Constr 2 [I 5])
#   row 17: vault.ak:74-78 (vault.ak: F owner lower closed COOL+1)
#   row 18: vault.ak:74-78 (vault.ak: F owner lower open@COOL (vodka L>=t))
#   row 19: vault.ak:78 strict (vault.ak: F owner lower closed@COOL (strict))
#   row 20: vault.ak:78 (vault.ak: F owner lower open@COOL-1)
#   row 21: vault.ak:78 valid_after finite (vault.ak: F owner lower -inf)
#   row 22: vault.ak:77 (vault.ak: F stranger)
#   row 23: vault.ak:75 expect Some (vault.ak: F no datum)
#   row 24: vault.ak:26-28 WithdrawDatum arity (vault.ak: F datum 2 fields Constr 0 [I 100, I 1])
#   row 25: vault.ak:26-28 lock_time Int (vault.ak: F datum lock_time as bytes)
#   row 26: vault.ak:20-24 strict cast (vault.ak: F redeemer Constr 1 [I 5] (r30 row 24; r31 arity gate))
#   row 27: vault.ak:20-24 3 ctors (vault.ak: redeemer Constr 3 [])
#   row 28: vault.ak:101-103 else fail (vault.ak: minting purpose FINALIZE redeemer)
"""Battery CU-039-cardano-foundation-template-vault-aiken (PARTIAL: WITHDRAW/CANCEL legs fail-closed, disclosed).

Oracle: pinned original vault/onchain/aiken/validators/vault.ak @ cbc86fc5.
WITHDRAW/CANCEL require owner + conservation; FINALIZE requires owner +
strict cool-down. The open-world artifact expresses FINALIZE exactly (strict
decode_data casts, owner and waitTime as `:- param`, validity_starts_after on
waitTime + lock_time). WITHDRAW and CANCEL have no clause: the conservation
equality needs the spent input's resolved value, which the live surface does
not expose (inputs are (tx_id, index) pairs only), and accepting on the owner
signature alone would accept spends the source rejects. The four honest
WITHDRAW/CANCEL accepts (rows 1, 2, 3, 12) are DISCLOSED under-accepts
(fail-closed); every source reject rejects on both sides; nothing is fail-open.
28 rows, dflt/-O1 agree.
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-039-cardano-foundation-template-vault-aiken"
TAG = "cu039"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries",
                       "CU-039-cardano-foundation-template-vault-aiken.deployment.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OW = bytes(28)              # vault_owner placeholder pkh('0000...') in-unit
X = bytes.fromhex("09" * 28)
SH = bytes.fromhex("aa" * 28)
TXID = bytes.fromhex("11" * 32)
WAIT = 3600                 # deployment.json CBOR 0x19 0x0e10 (uint16 3600)
LT = 100
COOL = WAIT + LT
WD = C.Constr(0, ())
FN = C.Constr(1, ())
CN = C.Constr(2, ())
LOCK = C.Constr(0, (C.i(LT),))
MINT = C.minting_script_info(bytes([5]) * 28)


def interval(lo=None, lo_closed=True, hi=None, hi_closed=True):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


def script_out(lovelace, out_datum=None):
    addr = C.Constr(0, (C.Constr(1, (C.b(SH),)), C.nothing()))
    od = C.Constr(0, ()) if out_datum is None else C.Constr(2, (out_datum,))
    return C.Constr(0, (addr, C.ada_value(lovelace), od, C.nothing()))


def own_in(spent_datum):
    od = C.Constr(0, ()) if spent_datum is None else C.Constr(2, (spent_datum,))
    addr = C.Constr(0, (C.Constr(1, (C.b(SH),)), C.nothing()))
    out = C.Constr(0, (addr, C.ada_value(10), od, C.nothing()))
    return C.Constr(0, (C.tx_out_ref(TXID, 0), out))


INL = lambda d: d  # inline datum payload passes straight through


def ctx(red, sigs=(OW,), outs=None, spent_datum=None, val=None,
        purpose=None, ins=None):
    info = C.tx_info(inputs=ins or [own_in(spent_datum)],
                     outputs=[script_out(10)] if outs is None else outs,
                     signatories=list(sigs),
                     validity=interval(LT + 1) if val is None else val)
    si = (purpose if purpose is not None
          else C.spending_script_info(TXID, 0, spent_datum))
    return C.script_context(info, red, si)


cases = [
    ("W honest back 10 inline lock 100 lower 101 (disclosed under-accept, leg dropped)",
     ctx(WD, outs=[script_out(10, INL(LOCK))]), LOCK, WD,
     "accept", "reject", "vault.ak:46-51,52-64,66"),
    ("W honest back 10 no datum (drain-state; disclosed under-accept, leg dropped)",
     ctx(WD), None, WD, "accept", "reject", "vault.ak:46-51,66"),
    ("W honest split back 4+6 spent Some(lock) (disclosed under-accept, leg dropped)",
     ctx(WD, outs=[script_out(4), script_out(6, INL(LOCK))],
         spent_datum=LOCK), LOCK, WD, "accept", "reject", "vault.ak:46-51,66"),
    ("W stranger signs honest outputs",
     ctx(WD, sigs=[X]), None, WD, "reject", "reject", "vault.ak:67"),
    ("W nobody signs",
     ctx(WD, sigs=[]), None, WD, "reject", "reject", "vault.ak:67"),
    ("W conservation short back 9 (leg dropped)",
     ctx(WD, outs=[script_out(9)]), None, WD,
     "reject", "reject", "vault.ak:66"),
    ("W drain to owner wallet nothing back (leg dropped)",
     ctx(WD, outs=[C.tx_out(OW, 10)]), None, WD,
     "reject", "reject", "vault.ak:47-51"),
    ("W continuing lock_time future 500 (leg dropped)",
     ctx(WD, outs=[script_out(10, INL(C.Constr(0, (C.i(500),))))]),
     None, WD, "reject", "reject", "vault.ak:52-64"),
    ("W continuing datum-hash output (leg dropped)",
     ctx(WD, outs=[script_out(10, C.Constr(1, (C.b(bytes(32)),)))]),
     None, WD, "reject", "reject", "vault.ak:52-64"),
    ("W spent datum malformed Some(I 5) (r30 row 10; r31 datum pin)",
     ctx(WD, spent_datum=C.i(5)), C.i(5), WD,
     "reject", "reject", "vault.ak:31 Option<WithdrawDatum> cast"),
    ("W redeemer Constr 0 [I 1] (r30 row 11; r31 arity gate)",
     ctx(C.Constr(0, (C.i(1),))), None, C.Constr(0, (C.i(1),)),
     "reject", "reject", "vault.ak:20-24 strict cast"),
    ("C honest back 10 no datum spent Some(lock) (disclosed under-accept, leg dropped)",
     ctx(CN, spent_datum=LOCK), LOCK, CN,
     "accept", "reject", "vault.ak:88-94"),
    ("C stranger",
     ctx(CN, sigs=[X], spent_datum=LOCK), LOCK, CN,
     "reject", "reject", "vault.ak:95"),
    ("C conservation short back 1 (leg dropped)",
     ctx(CN, outs=[script_out(1)], spent_datum=LOCK), LOCK, CN,
     "reject", "reject", "vault.ak:94"),
    ("C spent datum malformed Some(I 5)",
     ctx(CN, spent_datum=C.i(5)), C.i(5), CN,
     "reject", "reject", "vault.ak:31 shared cast"),
    ("C redeemer Constr 2 [I 5]",
     ctx(C.Constr(2, (C.i(5),)), spent_datum=LOCK),
     LOCK, C.Constr(2, (C.i(5),)),
     "reject", "reject", "vault.ak:20-24 shared cast"),
    ("F owner lower closed COOL+1",
     ctx(FN, spent_datum=LOCK, outs=[C.tx_out(OW, 10)],
         val=interval(COOL + 1)), LOCK, FN,
     "accept", "accept", "vault.ak:74-78"),
    ("F owner lower open@COOL (vodka L>=t)",
     ctx(FN, spent_datum=LOCK, outs=[C.tx_out(OW, 10)],
         val=interval(COOL, False)), LOCK, FN,
     "accept", "accept", "vault.ak:74-78"),
    ("F owner lower closed@COOL (strict)",
     ctx(FN, spent_datum=LOCK, val=interval(COOL)), LOCK, FN,
     "reject", "reject", "vault.ak:78 strict"),
    ("F owner lower open@COOL-1",
     ctx(FN, spent_datum=LOCK, val=interval(COOL - 1, False)), LOCK, FN,
     "reject", "reject", "vault.ak:78"),
    ("F owner lower -inf",
     ctx(FN, spent_datum=LOCK, val=interval(None)), LOCK, FN,
     "reject", "reject", "vault.ak:78 valid_after finite"),
    ("F stranger",
     ctx(FN, sigs=[X], spent_datum=LOCK, val=interval(COOL + 1)), LOCK, FN,
     "reject", "reject", "vault.ak:77"),
    ("F no datum",
     ctx(FN, val=interval(COOL + 1)), None, FN,
     "reject", "reject", "vault.ak:75 expect Some"),
    ("F datum 2 fields Constr 0 [I 100, I 1]",
     ctx(FN, spent_datum=C.Constr(0, (C.i(100), C.i(1))),
         val=interval(COOL + 1)), C.Constr(0, (C.i(100), C.i(1))), FN,
     "reject", "reject", "vault.ak:26-28 WithdrawDatum arity"),
    ("F datum lock_time as bytes",
     ctx(FN, spent_datum=C.Constr(0, (C.b(b"\x00"),)),
         val=interval(COOL + 1)), C.Constr(0, (C.b(b"\x00"),)), FN,
     "reject", "reject", "vault.ak:26-28 lock_time Int"),
    ("F redeemer Constr 1 [I 5] (r30 row 24; r31 arity gate)",
     ctx(C.Constr(1, (C.i(5),)), spent_datum=LOCK,
         val=interval(COOL + 1)), LOCK, C.Constr(1, (C.i(5),)),
     "reject", "reject", "vault.ak:20-24 strict cast"),
    ("redeemer Constr 3 []",
     ctx(C.Constr(3, ()), spent_datum=LOCK, val=interval(COOL + 1)),
     LOCK, C.Constr(3, ()),
     "reject", "reject", "vault.ak:20-24 3 ctors"),
    ("minting purpose FINALIZE redeemer",
     ctx(FN, spent_datum=LOCK, val=interval(COOL + 1), purpose=MINT),
     LOCK, FN, "reject", "reject", "vault.ak:101-103 else fail"),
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
