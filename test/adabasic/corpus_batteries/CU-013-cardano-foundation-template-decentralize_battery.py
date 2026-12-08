# PROVENANCE (Wave 3a, open-world re-expression; mechanically checked):
#   unit: CU-013-cardano-foundation-template-decentralize
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : decentralized-identity/onchain/aiken/validators/identity.ak
#   fetched blob sha: c8855bebdf3416c7c4aa546c076fa563b3870dd7 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8619fa852e75cc0a25ed758154523c7dccbfd3291a53c4516c717307b5ca1b8a (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# identity.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: identity.ak:20-28 KIND IdentityDatum{owner, delegates: List<Delegate{key, expires}>} (Constr 0 arity 2; Delegate = Constr 0 arity 2)
#   redeemer: identity.ak:30-34 KIND Action = TransferOwner{new_owner} (Constr 0 arity 1) | AddDelegate{delegate, expires} (Constr 1 arity 2) | RemoveDelegate{delegate} (Constr 2 arity 1)
# WIRE-DATUM: Constr(tags=0;arity=2)|none @ identity.ak:20-28
# WIRE-REDEEMER: Constr(tags=0|2;arity=1)|Constr(tags=1;arity=2) @ identity.ak:30-34
#   row 1: identity.ak:20-28
#   row 2: identity.ak:70
#   row 3: identity.ak:77
#   row 4: identity.ak:78
#   row 5: identity.ak:79
#   row 6: identity.ak:61-62
#   row 7: identity.ak:61-62
#   row 8: identity.ak:65
#   row 9: identity.ak:54
#   row 10: identity.ak:30-34
#   row 11: identity.ak:94
#   row 12: identity.ak:94
#   row 13: identity.ak:88
#   row 14: identity.ak:92
#   row 15: identity.ak:91
#   row 16: identity.ak:90
#   row 17: identity.ak:87
#   row 18: identity.ak:95
#   row 19: identity.ak:85
#   row 20: identity.ak:98-107
#   row 21: identity.ak:102
#   row 22: identity.ak:105
#   row 23: identity.ak:103
#   row 24: identity.ak:106
#   row 25: identity.ak:101
#   row 26: identity.ak:94
#   row 27: identity.ak:36-111
#   row 28: identity.ak:53
#   row 29: identity.ak:57-62
#   row 30: identity.ak:57-62
#   row 31: identity.ak:54-55
#!/usr/bin/env python3
"""Battery CU-013 identity (Wave 3d-2 raw validity bounds).

Oracle: pinned original identity.ak @ cbc86fc5, validator identity.spend
(:36-111). The state is read from the SPENT INPUT's inline datum (:54-55),
exactly one output must sit at the spent address with an inline
IdentityDatum (:57-68), then the redeemer's transition rules apply
(:70-107). The script-info datum_opt is not read in the body. Validity
intervals use CLOSED upper bounds (valid_before is `upper < expires`,
identity.ak:94 via vodka); the artifact reads Ctx.RawValidity and compares
the finite upper endpoint exactly, so closed and open upper bounds agree
with the original (no disclosed row).
"""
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
UNIT = "CU-013-cardano-foundation-template-decentralize"
TAG = "cu013"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

OWNER = bytes.fromhex("aa" * 28)
NEWOWNER = bytes.fromhex("bb" * 28)
K2 = bytes.fromhex("22" * 28)
K3 = bytes.fromhex("33" * 28)
K4 = bytes.fromhex("44" * 28)
STRANGER = bytes.fromhex("99" * 28)
H = bytes.fromhex("dd" * 28)
TXID = bytes.fromhex("70" * 32)
TXID2 = bytes.fromhex("71" * 32)
EXP = 2000
MINTING = C.minting_script_info(H)


def delegate(key, exp=EXP):
    return C.Constr(0, (C.b(key), C.i(exp)))


def cell(owner=OWNER, delegates=()):
    return C.Constr(0, (C.b(owner), C.List(tuple(delegates))))


def addr(stake=True):
    return C.Constr(0, (C.Constr(1, (C.b(H),)), C.nothing() if not stake else C.just(C.Constr(0, (C.Constr(0, (C.b(bytes([5]) * 28),)),)))))


def value(lovelace=3_000_000):
    return C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),))),))


def out(dat, lovelace=3_000_000, address=None, kind="inline"):
    a = address if address is not None else addr()
    if dat is None:
        od = C.Constr(0, ())
    elif kind == "hash":
        od = C.Constr(1, (C.b(bytes(32)),))
    else:
        od = C.Constr(2, (dat,))
    return C.Constr(0, (a, value(lovelace), od, C.nothing()))


def own_in(dat, kind="inline"):
    return C.Constr(0, (C.tx_out_ref(TXID, 0), out(dat, kind=kind)))


def closed(lo, hi):
    up = C.pos_inf() if hi is None else C.finite(hi)
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), True), C.bound(up, True)))


def ctx(redeemer, state, outputs, signers=(OWNER,), validity=None, inputs=None,
        si_datum="state", purpose=None, in_kind="inline"):
    ins = inputs if inputs is not None else [own_in(state, kind=in_kind)]
    info = C.tx_info(inputs=ins, outputs=list(outputs), signatories=list(signers),
                     validity=validity if validity is not None else C.interval_closed_from(0))
    d = state if si_datum == "state" else None
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, d)
    return C.script_context(info, redeemer, si)


TRANSFER = C.Constr(0, (C.b(NEWOWNER),))
ADD = lambda who, exp=EXP: C.Constr(1, (C.b(who), C.i(exp)))
REMOVE = lambda who: C.Constr(2, (C.b(who),))
S0 = cell()
S2 = cell(delegates=[delegate(K2), delegate(K3)])
S3 = cell(delegates=[delegate(K2), delegate(K3), delegate(K4)])
VALID = closed(1000, EXP - 1)

cases = [
    ("transfer owner: valid", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))]), S2, TRANSFER, "accept", "accept"),  # identity.ak:20-28 IdentityDatum decodes, :75-82 TransferOwner holds
    ("transfer owner: stranger signs", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))], signers=(STRANGER,)), S2, TRANSFER, "reject", "reject"),  # identity.ak:70 owner_signed
    ("transfer owner: new state keeps the old owner", ctx(TRANSFER, S2, [out(S2)]), S2, TRANSFER, "reject", "reject"),  # identity.ak:77 new_state.owner == new_owner
    ("transfer owner: delegates changed", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2)]))]), S2, TRANSFER, "reject", "reject"),  # identity.ak:78 delegates unchanged
    ("transfer owner: value changed", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]), lovelace=3_000_001)]), S2, TRANSFER, "reject", "reject"),  # identity.ak:79 input_value == output_value
    ("transfer owner: two continuing outputs", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)])), out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))]), S2, TRANSFER, "reject", "reject"),  # identity.ak:61-62 exactly one continuing UTxO
    ("transfer owner: no continuing output", ctx(TRANSFER, S2, [C.tx_out(OWNER, 3_000_000)]), S2, TRANSFER, "reject", "reject"),  # identity.ak:61-62 length == 1
    ("transfer owner: continuing output has a datum hash", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]), kind="hash")]), S2, TRANSFER, "reject", "reject"),  # identity.ak:65 expect InlineDatum(output_data)
    ("transfer owner: spent input datum is a hash", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))], in_kind="hash"), S2, TRANSFER, "reject", "reject"),  # identity.ak:54 expect InlineDatum(input_data)
    ("add delegate: valid, upper bound EXP-1", ctx(ADD(K4), S2, [out(S3)], validity=VALID), S2, ADD(K4), "accept", "accept"),  # identity.ak:30-34 AddDelegate decodes, :84-96 AddDelegate holds; the artifact reads the raw upper bound, so a closed upper bound EXP-1 accepts
    ("add delegate: upper bound equals expires", ctx(ADD(K4), S2, [out(S3)], validity=closed(1000, EXP)), S2, ADD(K4), "reject", "reject"),  # identity.ak:94 valid_before is upper < expires
    ("add delegate: unbounded upper validity", ctx(ADD(K4), S2, [out(S3)], validity=closed(1000, None)), S2, ADD(K4), "reject", "reject"),  # identity.ak:94 infinite upper fails valid_before
    ("add delegate: already a delegate", ctx(ADD(K3), S2, [out(cell(delegates=[delegate(K2), delegate(K3), delegate(K3)]))], validity=VALID), S2, ADD(K3), "reject", "reject"),  # identity.ak:88 not has_delegate(delegates, delegate)
    ("add delegate: the owner itself", ctx(ADD(OWNER), S2, [out(cell(delegates=[delegate(K2), delegate(K3), delegate(OWNER)]))], validity=VALID), S2, ADD(OWNER), "reject", "reject"),  # identity.ak:92 delegate != owner
    ("add delegate: list grows by two", ctx(ADD(K4), S0, [out(cell(delegates=[delegate(K4), delegate(K2)]))], validity=VALID), S0, ADD(K4), "reject", "reject"),  # identity.ak:91 length + 1
    ("add delegate: another key appended instead", ctx(ADD(K4), S2, [out(cell(delegates=[delegate(K2), delegate(K3), delegate(STRANGER)]))], validity=VALID), S2, ADD(K4), "reject", "reject"),  # identity.ak:90 has_delegate(new_state.delegates, delegate)
    ("add delegate: owner changed", ctx(ADD(K4), S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3), delegate(K4)]))], validity=VALID), S2, ADD(K4), "reject", "reject"),  # identity.ak:87 new_state.owner == owner
    ("add delegate: value changed", ctx(ADD(K4), S2, [out(S3, lovelace=2_000_000)], validity=VALID), S2, ADD(K4), "reject", "reject"),  # identity.ak:95 input_value == output_value
    ("add delegate: stranger signs", ctx(ADD(K4), S2, [out(S3)], signers=(STRANGER,), validity=VALID), S2, ADD(K4), "reject", "reject"),  # identity.ak:85 owner_signed
    ("remove delegate: valid", ctx(REMOVE(K2), S3, [out(cell(delegates=[delegate(K3), delegate(K4)]))]), S3, REMOVE(K2), "accept", "accept"),  # identity.ak:98-107 RemoveDelegate holds
    ("remove delegate: not present", ctx(REMOVE(STRANGER), S3, [out(cell(delegates=[delegate(K3), delegate(K4)]))]), S3, REMOVE(STRANGER), "reject", "reject"),  # identity.ak:102 has_delegate(delegates, delegate)
    ("remove delegate: two removed at once", ctx(REMOVE(K2), S3, [out(cell(delegates=[delegate(K4)]))]), S3, REMOVE(K2), "reject", "reject"),  # identity.ak:105 length delta of one
    ("remove delegate: removed key still listed", ctx(REMOVE(K2), S3, [out(cell(delegates=[delegate(K2), delegate(K3)]))]), S3, REMOVE(K2), "reject", "reject"),  # identity.ak:103 not has_delegate(new_state.delegates, delegate)
    ("remove delegate: value changed", ctx(REMOVE(K2), S3, [out(cell(delegates=[delegate(K3), delegate(K4)]), lovelace=4_000_000)]), S3, REMOVE(K2), "reject", "reject"),  # identity.ak:106 input_value == output_value
    ("remove delegate: owner changed", ctx(REMOVE(K2), S3, [out(cell(NEWOWNER, [delegate(K3), delegate(K4)]))]), S3, REMOVE(K2), "reject", "reject"),  # identity.ak:101 new_state.owner == owner
    ("add delegate: open upper bound equal to expires", ctx(ADD(K4), S2, [out(S3)], validity=C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(1000), True), C.bound(C.finite(EXP), False)))), S2, ADD(K4), "reject", "reject"),  # identity.ak:94 raw upper bound EXP is not < EXP; the artifact reads the open bound normalised to EXP-1
    ("minting purpose", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))], purpose=MINTING), None, TRANSFER, "reject", "reject"),  # identity.ak:36-111 only spend is defined, else defaults to fail
    ("transfer owner: other input with a foreign inline datum", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))], inputs=[C.Constr(0, (C.tx_out_ref(TXID2, 3), out(C.Constr(9, ())))), own_in(S2)]), S2, TRANSFER, "accept", "accept"),  # identity.ak:53 only the spent input is decoded
    ("transfer owner: continuing output with another stake credential", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]), address=addr(stake=False))]), S2, TRANSFER, "reject", "reject"),  # identity.ak:57-62 address equality includes the stake part
    ("transfer owner: plus an unrelated pubkey output", ctx(TRANSFER, S2, [C.tx_out(OWNER, 1_500_000), out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))]), S2, TRANSFER, "accept", "accept"),  # identity.ak:57-62 other outputs are not continuing
    ("transfer owner: script-info datum absent, input datum inline", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))], si_datum=None), None, TRANSFER, "accept", "accept"),  # identity.ak:54-55 state read from the input, datum_opt unused
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
