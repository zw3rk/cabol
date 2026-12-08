# PROVENANCE (Wave 3c-3 open-world re-expression, mechanically checked):
#   unit: CU-039-cardano-foundation-template-vault-aiken
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : vault/onchain/aiken/validators/vault.ak
#   fetched blob sha: f6196f0754dd960649ca0aa02e22da7ac3192cd3 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 7b3968ac1ce84a3a7eeb66e195a78d3aba7d2492a6169373b41980dbcdfb32ba (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# vault.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: vault.ak:26-28 KIND Constr 0 [lock_time: Int] (WithdrawDatum, carried as Option<WithdrawDatum> at :32, on the spent input as an inline datum or a datum hash supplied by the witness set; owner and waitTime are validator parameters, :30)
#   redeemer: vault.ak:20-24 KIND Action = WITHDRAW (Constr 0) | FINALIZE (Constr 1) | CANCEL (Constr 2), all nullary
# WIRE-DATUM: Constr(tags=0|1;arity=1|2)|int|none @ vault.ak:26-32
# WIRE-REDEEMER: Constr(tags=0|1|2|3;arity=0|1)|int @ vault.ak:20-24
#   row 1: vault.ak:45-69
#   row 2: vault.ak:52-64
#   row 3: vault.ak:47-51
#   row 4: vault.ak:62
#   row 5: vault.ak:62
#   row 6: vault.ak:62
#   row 7: vault.ak:60
#   row 8: vault.ak:66
#   row 9: vault.ak:66
#   row 10: vault.ak:47-51
#   row 11: vault.ak:67
#   row 12: vault.ak:67
#   row 13: vault.ak:49
#   row 14: vault.ak:61
#   row 15: vault.ak:62
#   row 16: vault.ak:55-64
#   row 17: vault.ak:46
#   row 18: vault.ak:46
#   row 19: vault.ak:32
#   row 20: vault.ak:55
#   row 21: vault.ak:74-80
#   row 22: vault.ak:78
#   row 23: vault.ak:78
#   row 24: vault.ak:78
#   row 25: vault.ak:78
#   row 26: vault.ak:77
#   row 27: vault.ak:77
#   row 28: vault.ak:75
#   row 29: vault.ak:26-28
#   row 30: vault.ak:26-28
#   row 31: vault.ak:74-80
#   row 32: vault.ak:75-78
#   row 33: vault.ak:75-78
#   row 34: vault.ak:85-97
#   row 35: vault.ak:88-92
#   row 36: vault.ak:88-92
#   row 37: vault.ak:85-97
#   row 38: vault.ak:85-97
#   row 39: vault.ak:94
#   row 40: vault.ak:94
#   row 41: vault.ak:95
#   row 42: vault.ak:95
#   row 43: vault.ak:94
#   row 44: vault.ak:86
#   row 45: vault.ak:90
#   row 46: vault.ak:20-24
#   row 47: vault.ak:20-24
#   row 48: vault.ak:39
#   row 49: vault.ak:101-103
#   row 50: vault.ak:75-78
#   row 51: vault.ak:78
#   row 52: vault.ak:39
#   row 53: vault.ak:39
#   row 54: vault.ak:32,:75
#   row 55: vault.ak:75
#   row 56: vault.ak:78
#   row 57: vault.ak:26-28
#   row 58: vault.ak:45-69
#   row 59: vault.ak:85-97
#!/usr/bin/env python3
"""Battery CU-039 vault-aiken (Wave 3d-3 open-world re-expression).

Oracle: pinned original vault.ak @ cbc86fc5, validator
vault(owner, waitTime) (:30) with spend(datum: Option<WithdrawDatum>,
redeemer: Action, utxo, self) (:31-99) and a catch-all else(_) fail
(:101-103). Instance: owner = 0x0a*28 and waitTime = 3600, both applied
per deployment through the --params sidecar (generated here at runtime);
script hash 0x39*28; spent lovelace 10_000_000.

Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited vault.ak lines; the Aiken original was not executed on this
wire) and the ARTIFACT's verdict, asserted at default and -O1. The ledger
fills the ScriptInfo datum from the resolved spent input (the inline datum,
or the witness-set datum named by a datum hash), so every row feeds the
ScriptInfo datum together with the matching spent-input output datum. The
artifact reads that datum in the FINALIZE leg only (vault.ak:75), so
datum-less WITHDRAW and CANCEL accept as in the source; the FINALIZE datum
is read by position (:75-78), so a tag-1 datum and trailing fields accept;
the redeemer is dispatched on its constructor index alone (:39), so a
WITHDRAW redeemer carrying a field accepts. No row is disclosed.
"""
import json
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-039-cardano-foundation-template-vault-aiken"
TAG = "cu039"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

OW = bytes.fromhex("0a" * 28)
X = bytes.fromhex("99" * 28)
H = bytes.fromhex("39" * 28)
TXID = bytes.fromhex("39" * 32)
OTHER_TXID = bytes.fromhex("38" * 32)
WAIT = 3600
LT = 100
COOL = WAIT + LT
SPENT = 10_000_000
# Deployment sidecar: the two instance values of vault(owner, waitTime)
# (vault.ak:30); the applied instance takes a bare ScriptContext.
os.makedirs(ART, exist_ok=True)
SIDECAR = os.path.join(ART, "cu039.params.json")
with open(SIDECAR, "w") as f:
    json.dump({"Owner": OW.hex(), "WaitTime": WAIT}, f)

WD, FN, CN = (C.Constr(k, ()) for k in range(3))
LOCK = lambda t=LT: C.Constr(0, (C.i(t),))
MINT = C.minting_script_info(bytes([5]) * 28)


def script_addr(stake=None):
    st = C.nothing() if stake is None else C.just(
        C.Constr(0, (C.pubkey_credential(stake),)))
    return C.Constr(0, (C.Constr(1, (C.b(H),)), st))


def sout(lovelace, od=None, addr=None):
    """Output at the script address (or `addr`) with output datum `od`."""
    return C.Constr(0, (addr if addr is not None else script_addr(),
                        C.ada_value(lovelace),
                        C.Constr(0, ()) if od is None else od, C.nothing()))


INLINE = lambda d: C.Constr(2, (d,))
HASHED = C.Constr(1, (C.b(bytes(32)),))


def own_in(lovelace=SPENT, ref=TXID, od=None):
    """The spent vault UTxO; `od` is its output datum (NoDatum if None)."""
    return C.Constr(0, (C.tx_out_ref(ref, 0), sout(lovelace, od)))


def iv(lo, lo_closed=True):
    lower = C.Constr(C.NEG_INF_TAG, ()) if lo is None else C.finite(lo)
    return C.Constr(C.INTERVAL_TAG, (C.bound(lower, lo_closed),
                                     C.bound(C.finite(10**12), False)))


HKEY = bytes.fromhex("77" * 32)


def ctx(red, datum=None, outs=None, signers=(OW,), val=None, ins=None,
        purpose=None, hashed=False, supplied=True):
    """`datum` is the ScriptInfo datum. It is carried by the spent input as an
    inline datum, or (hashed=True) as a datum hash whose datum the transaction
    witness set supplies (supplied=True) or omits."""
    if datum is None:
        od = None
    elif hashed:
        od = C.Constr(1, (C.b(HKEY),))
    else:
        od = INLINE(datum)
    wit = (C.Map(((C.b(HKEY), datum),))
           if hashed and supplied and datum is not None else None)
    info = C.tx_info(inputs=ins if ins is not None else [own_in(od=od)],
                     datums=wit,
                     outputs=[sout(SPENT)] if outs is None else outs,
                     signatories=list(signers),
                     validity=iv(LT + 1) if val is None else val)
    si = (purpose if purpose is not None
          else C.spending_script_info(
              TXID, 0, None if (hashed and not supplied) else datum))
    return C.script_context(info, red, si)


cases = [
    ("W honest back 10M, no datum, datum-less spend", ctx(WD, None, [sout(SPENT)]), None, WD, "accept", "accept"),  # vault.ak:45-69 WITHDRAW never reads the datum (:75 is FINALIZE only); the artifact reads the datum in the FINALIZE leg alone
    ("W back 10M with inline lock 100, lower closed 101", ctx(WD, LOCK(), [sout(SPENT, INLINE(LOCK()))]), LOCK(), WD, "accept", "accept"),  # vault.ak:52-64 lock_time in the past
    ("W honest split back 4M+6M, one inline datum, malformed spent datum", ctx(WD, C.i(5), [sout(4_000_000), sout(6_000_000, INLINE(LOCK()))]), C.i(5), WD, "accept", "accept"),  # vault.ak:47-51 sum over outputs, spent datum never read
    ("W continuing lock_time future 500", ctx(WD, LOCK(), [sout(SPENT, INLINE(LOCK(500)))]), LOCK(), WD, "reject", "reject"),  # vault.ak:62 valid_after fails
    ("W continuing lock_time equals closed lower bound 100", ctx(WD, LOCK(), [sout(SPENT, INLINE(LOCK()))], val=iv(LT)), LOCK(), WD, "reject", "reject"),  # vault.ak:62 valid_after strict on a closed bound
    ("W continuing lock_time equals open lower bound 100", ctx(WD, LOCK(), [sout(SPENT, INLINE(LOCK()))], val=iv(LT, False)), LOCK(), WD, "accept", "accept"),  # vault.ak:62 vodka open lower L>=t
    ("W continuing datum-hash output", ctx(WD, LOCK(), [sout(SPENT, HASHED)]), LOCK(), WD, "reject", "reject"),  # vault.ak:60 expect InlineDatum
    ("W short back 9_999_999", ctx(WD, LOCK(), [sout(SPENT - 1)]), LOCK(), WD, "reject", "reject"),  # vault.ak:66 conservation
    ("W over back 10_000_001", ctx(WD, LOCK(), [sout(SPENT + 1)]), LOCK(), WD, "reject", "reject"),  # vault.ak:66 conservation
    ("W drain to owner wallet, nothing back", ctx(WD, LOCK(), [C.tx_out(OW, SPENT)]), LOCK(), WD, "reject", "reject"),  # vault.ak:47-51 sum is 0
    ("W stranger signs", ctx(WD, LOCK(), [sout(SPENT)], signers=[X]), LOCK(), WD, "reject", "reject"),  # vault.ak:67 key_signed
    ("W nobody signs", ctx(WD, LOCK(), [sout(SPENT)], signers=[]), LOCK(), WD, "reject", "reject"),  # vault.ak:67 key_signed
    ("W back at same payment hash, different stake credential", ctx(WD, LOCK(), [sout(SPENT, addr=script_addr(X))]), LOCK(), WD, "reject", "reject"),  # vault.ak:49 full address equality
    ("W continuing inline datum malformed Int 5", ctx(WD, LOCK(), [sout(SPENT, INLINE(C.i(5)))]), LOCK(), WD, "reject", "reject"),  # vault.ak:61 expect WithdrawDatum
    ("W continuing inline datum lock_time bytes", ctx(WD, LOCK(), [sout(SPENT, INLINE(C.Constr(0, (C.b(b"\x00"),))))]), LOCK(), WD, "reject", "reject"),  # vault.ak:62 lock_time Int
    ("W two datum outputs, one past one future", ctx(WD, LOCK(), [sout(5_000_000, INLINE(LOCK())), sout(5_000_000, INLINE(LOCK(500)))]), LOCK(), WD, "reject", "reject"),  # vault.ak:55-64 every datum output checked
    ("W own input second in list, wallet input first", ctx(WD, LOCK(), [sout(SPENT)], ins=[C.tx_in(OTHER_TXID, 0, X, 3_000_000), own_in(od=INLINE(LOCK()))]), LOCK(), WD, "accept", "accept"),  # vault.ak:46 find_input by reference
    ("W own input absent from inputs", ctx(WD, LOCK(), [sout(SPENT)], ins=[own_in(ref=OTHER_TXID)]), LOCK(), WD, "reject", "reject"),  # vault.ak:46 expect Some(spent_utxo)
    ("W spent datum Some(Int 5), honest", ctx(WD, C.i(5), [sout(SPENT)]), C.i(5), WD, "accept", "accept"),  # vault.ak:32 datum unused by WITHDRAW
    ("W datum-less continuing output of 4M plus datum-less 6M", ctx(WD, LOCK(), [sout(4_000_000), sout(6_000_000)]), LOCK(), WD, "accept", "accept"),  # vault.ak:55 datum != NoDatum filter
    ("F owner signs, lower closed COOL+1", ctx(FN, LOCK(), [C.tx_out(OW, SPENT)], val=iv(COOL + 1)), LOCK(), FN, "accept", "accept"),  # vault.ak:74-80 owner + valid_after
    ("F owner signs, lower open COOL", ctx(FN, LOCK(), [C.tx_out(OW, SPENT)], val=iv(COOL, False)), LOCK(), FN, "accept", "accept"),  # vault.ak:78 vodka open lower L>=t
    ("F lower closed COOL (strict)", ctx(FN, LOCK(), [C.tx_out(OW, SPENT)], val=iv(COOL)), LOCK(), FN, "reject", "reject"),  # vault.ak:78 valid_after strict
    ("F lower open COOL-1", ctx(FN, LOCK(), [C.tx_out(OW, SPENT)], val=iv(COOL - 1, False)), LOCK(), FN, "reject", "reject"),  # vault.ak:78 before the cool-down
    ("F lower unbounded", ctx(FN, LOCK(), [C.tx_out(OW, SPENT)], val=iv(None)), LOCK(), FN, "reject", "reject"),  # vault.ak:78 valid_after needs a finite bound
    ("F stranger signs", ctx(FN, LOCK(), [C.tx_out(OW, SPENT)], signers=[X], val=iv(COOL + 1)), LOCK(), FN, "reject", "reject"),  # vault.ak:77 key_signed
    ("F nobody signs", ctx(FN, LOCK(), [C.tx_out(OW, SPENT)], signers=[], val=iv(COOL + 1)), LOCK(), FN, "reject", "reject"),  # vault.ak:77 key_signed
    ("F no datum", ctx(FN, None, [C.tx_out(OW, SPENT)], val=iv(COOL + 1)), None, FN, "reject", "reject"),  # vault.ak:75 expect Some
    ("F datum Int 5", ctx(FN, C.i(5), [C.tx_out(OW, SPENT)], val=iv(COOL + 1)), C.i(5), FN, "reject", "reject"),  # vault.ak:26-28 not a WithdrawDatum
    ("F datum lock_time as bytes", ctx(FN, C.Constr(0, (C.b(b"\x00"),)), [C.tx_out(OW, SPENT)], val=iv(COOL + 1)), C.Constr(0, (C.b(b"\x00"),)), FN, "reject", "reject"),  # vault.ak:26-28 lock_time Int
    ("F no output checks, funds sent back to the vault", ctx(FN, LOCK(), [sout(SPENT)], val=iv(COOL + 1)), LOCK(), FN, "accept", "accept"),  # vault.ak:74-80 no output rule on FINALIZE
    ("F datum with an extra field, otherwise honest", ctx(FN, C.Constr(0, (C.i(LT), C.i(1))), [C.tx_out(OW, SPENT)], val=iv(COOL + 1)), C.Constr(0, (C.i(LT), C.i(1))), FN, "accept", "accept"),  # vault.ak:75-78 field access reads lock_time positionally; WithdrawDatum is OPEN (Wave 3d-2), so the artifact accepts
    ("F datum constructor tag 1, otherwise honest", ctx(FN, C.Constr(1, (C.i(LT),)), [C.tx_out(OW, SPENT)], val=iv(COOL + 1)), C.Constr(1, (C.i(LT),)), FN, "accept", "accept"),  # vault.ak:75-78 field access ignores the tag; the artifact normalises the datum to Constr 0 over its fields
    ("C honest back 10M, no datum, datum-less spend", ctx(CN, None, [sout(SPENT)]), None, CN, "accept", "accept"),  # vault.ak:85-97 CANCEL never reads the datum
    ("C honest back 10M, spent datum Some(lock)", ctx(CN, LOCK(), [sout(SPENT)]), LOCK(), CN, "accept", "accept"),  # vault.ak:88-92 spent datum unused
    ("C split back 4M+6M", ctx(CN, LOCK(), [sout(4_000_000), sout(6_000_000)]), LOCK(), CN, "accept", "accept"),  # vault.ak:88-92 sum over outputs
    ("C continuing datum-hash output, no datum rule", ctx(CN, LOCK(), [sout(SPENT, HASHED)]), LOCK(), CN, "accept", "accept"),  # vault.ak:85-97 CANCEL has no output-datum check
    ("C continuing inline garbage Int 5, no datum rule", ctx(CN, LOCK(), [sout(SPENT, INLINE(C.i(5)))]), LOCK(), CN, "accept", "accept"),  # vault.ak:85-97 CANCEL has no output-datum check
    ("C short back 9_999_999", ctx(CN, LOCK(), [sout(SPENT - 1)]), LOCK(), CN, "reject", "reject"),  # vault.ak:94 conservation
    ("C over back 10_000_001", ctx(CN, LOCK(), [sout(SPENT + 1)]), LOCK(), CN, "reject", "reject"),  # vault.ak:94 conservation
    ("C stranger signs", ctx(CN, LOCK(), [sout(SPENT)], signers=[X]), LOCK(), CN, "reject", "reject"),  # vault.ak:95 key_signed
    ("C nobody signs", ctx(CN, LOCK(), [sout(SPENT)], signers=[]), LOCK(), CN, "reject", "reject"),  # vault.ak:95 key_signed
    ("C drain to owner wallet, nothing back", ctx(CN, LOCK(), [C.tx_out(OW, SPENT)]), LOCK(), CN, "reject", "reject"),  # vault.ak:94 sum is 0
    ("C own input absent from inputs", ctx(CN, LOCK(), [sout(SPENT)], ins=[own_in(ref=OTHER_TXID)]), LOCK(), CN, "reject", "reject"),  # vault.ak:86 expect Some(spent_utxo)
    ("C back at different stake credential", ctx(CN, LOCK(), [sout(SPENT, addr=script_addr(X))]), LOCK(), CN, "reject", "reject"),  # vault.ak:90 full address equality
    ("redeemer Constr 3 []", ctx(C.Constr(3, ()), LOCK(), [sout(SPENT)]), LOCK(), C.Constr(3, ()), "reject", "reject"),  # vault.ak:20-24 no such action
    ("redeemer Int 0", ctx(C.i(0), LOCK(), [sout(SPENT)]), LOCK(), C.i(0), "reject", "reject"),  # vault.ak:20-24 not an Action
    ("W redeemer with an extra field Constr 0 [I 1]", ctx(C.Constr(0, (C.i(1),)), LOCK(), [sout(SPENT)]), LOCK(), C.Constr(0, (C.i(1),)), "accept", "accept"),  # vault.ak:39 when switches on the constructor index; the artifact dispatches on UN_CONSTR_TAG
    ("minting purpose with an honest CANCEL redeemer", ctx(CN, LOCK(), [sout(SPENT)], purpose=MINT), LOCK(), CN, "reject", "reject"),  # vault.ak:101-103 else fail
    ("F datum constructor tag 1 with trailing field, otherwise honest", ctx(FN, C.Constr(1, (C.i(LT), C.i(1))), [C.tx_out(OW, SPENT)], val=iv(COOL + 1)), C.Constr(1, (C.i(LT), C.i(1))), FN, "accept", "accept"),  # vault.ak:75-78 field access reads lock_time positionally
    ("F datum constructor tag 1, lock_time in the cool-down", ctx(FN, C.Constr(1, (C.i(LT),)), [C.tx_out(OW, SPENT)], val=iv(COOL)), C.Constr(1, (C.i(LT),)), FN, "reject", "reject"),  # vault.ak:78 valid_after strict, tag ignored
    ("F redeemer with an extra field Constr 1 [I 1]", ctx(C.Constr(1, (C.i(1),)), LOCK(), [C.tx_out(OW, SPENT)], val=iv(COOL + 1)), LOCK(), C.Constr(1, (C.i(1),)), "accept", "accept"),  # vault.ak:39 when switches on the constructor index
    ("C redeemer with an extra field Constr 2 [I 1]", ctx(C.Constr(2, (C.i(1),)), LOCK(), [sout(SPENT)]), LOCK(), C.Constr(2, (C.i(1),)), "accept", "accept"),  # vault.ak:39 when switches on the constructor index
    ("F datum-hash UTxO, datum supplied by the witness set", ctx(FN, LOCK(), [C.tx_out(OW, SPENT)], val=iv(COOL + 1), hashed=True), LOCK(), FN, "accept", "accept"),  # vault.ak:32,:75 the ScriptInfo datum of a hash UTxO is the supplied datum
    ("F datum-hash UTxO, datum not supplied", ctx(FN, LOCK(), [C.tx_out(OW, SPENT)], val=iv(COOL + 1), hashed=True, supplied=False), None, FN, "reject", "reject"),  # vault.ak:75 expect Some(withdraw_datum): no datum
    ("F datum-hash UTxO, supplied datum still in the cool-down", ctx(FN, LOCK(), [C.tx_out(OW, SPENT)], val=iv(COOL), hashed=True), LOCK(), FN, "reject", "reject"),  # vault.ak:78 valid_after strict
    ("F datum-hash UTxO, supplied datum malformed Int 5", ctx(FN, C.i(5), [C.tx_out(OW, SPENT)], val=iv(COOL + 1), hashed=True), C.i(5), FN, "reject", "reject"),  # vault.ak:26-28 not a WithdrawDatum
    ("W datum-hash UTxO, datum not supplied, honest", ctx(WD, LOCK(), [sout(SPENT)], hashed=True, supplied=False), None, WD, "accept", "accept"),  # vault.ak:45-69 WITHDRAW never reads the datum
    ("C datum-hash UTxO, datum not supplied, honest", ctx(CN, LOCK(), [sout(SPENT)], hashed=True, supplied=False), None, CN, "accept", "accept"),  # vault.ak:85-97 CANCEL never reads the datum
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", SIDECAR])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
