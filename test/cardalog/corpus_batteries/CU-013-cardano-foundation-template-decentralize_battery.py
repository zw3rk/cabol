# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-013-cardano-foundation-template-decentralize):
#   unit: CU-013-cardano-foundation-template-decentralize
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : decentralized-identity/onchain/aiken/validators/identity.ak
#   fetched blob sha: c8855bebdf3416c7c4aa546c076fa563b3870dd7 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8619fa852e75cc0a25ed758154523c7dccbfd3291a53c4516c717307b5ca1b8a (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator parameters).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: own_out_ref/3 + tx_input/3
# own-input binding, strict decode_data casts with every datum/redeemer field
# projected, list_elem folds over the delegate list, out_value_data equality).
# WIRE SHAPE (verified row-by-row against the fetched original identity.ak;
# one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: identity.ak:20-28 IdentityDatum{owner, delegates: List<Delegate{key, expires}>} (Constr 0 arity 2; Delegate = Constr 0 arity 2)
#   redeemer: identity.ak:30-34 Action = TransferOwner{new_owner} (Constr 0 arity 1) | AddDelegate{delegate, expires} (Constr 1 arity 2) | RemoveDelegate{delegate} (Constr 2 arity 1)
# WIRE-DATUM: Constr(tags=0;arity=2)|none @ identity.ak:20-28
# WIRE-REDEEMER: Constr(tags=0|2;arity=1)|Constr(tags=1;arity=2) @ identity.ak:30-34
#   row 1: identity.ak:20-28 (transfer owner: valid: both ACCEPT)
#   row 2: identity.ak:70 (transfer owner: stranger signs: both REJECT)
#   row 3: identity.ak:78 (transfer owner: new state keeps the old owner: both REJECT)
#   row 4: identity.ak:79 (transfer owner: delegates changed: both REJECT)
#   row 5: identity.ak:80 (transfer owner: value changed: both REJECT)
#   row 6: identity.ak:61-62 (transfer owner: two continuing outputs: both REJECT)
#   row 7: identity.ak:61-62 (transfer owner: no continuing output: both REJECT)
#   row 8: identity.ak:67 (transfer owner: continuing output has a datum hash: both REJECT)
#   row 9: identity.ak:54 (transfer owner: spent input datum is a hash: both REJECT)
#   row 10: identity.ak:86-97 (add delegate: valid, upper bound EXP-1: both ACCEPT)
#   row 11: identity.ak:94 (add delegate: upper bound equals expires: both REJECT)
#   row 12: identity.ak:94 (add delegate: unbounded upper validity: both REJECT)
#   row 13: identity.ak:90 (add delegate: already a delegate: both REJECT)
#   row 14: identity.ak:93 (add delegate: the owner itself: both REJECT)
#   row 15: identity.ak:92 (add delegate: list grows by two: both REJECT)
#   row 16: identity.ak:91 (add delegate: another key appended instead: both REJECT)
#   row 17: identity.ak:89 (add delegate: owner changed: both REJECT)
#   row 18: identity.ak:95 (add delegate: value changed: both REJECT)
#   row 19: identity.ak:88 (add delegate: stranger signs: both REJECT)
#   row 20: identity.ak:100-109 (remove delegate: valid: both ACCEPT)
#   row 21: identity.ak:104 (remove delegate: not present: both REJECT)
#   row 22: identity.ak:106 (remove delegate: two removed at once: both REJECT)
#   row 23: identity.ak:105 (remove delegate: removed key still listed: both REJECT)
#   row 24: identity.ak:107 (remove delegate: value changed: both REJECT)
#   row 25: identity.ak:103 (remove delegate: owner changed: both REJECT)
#   row 26: identity.ak:36-111 (minting purpose: both REJECT)
#   row 27: identity.ak:50-55 (transfer owner: other input with a foreign inline datum: both ACCEPT)
#   row 28: identity.ak:57-62 (transfer owner: continuing output with another stake credential: both REJECT)
#   row 29: identity.ak:57-62 (transfer owner: plus an unrelated pubkey output: both ACCEPT)
#   row 30: identity.ak:94 (add delegate: upper bound EXP-2: both ACCEPT)
#   row 31: identity.ak:94 (add delegate: upper bound EXP+1: both REJECT)
#   row 32: identity.ak:86-94 (add delegate: redeemer expiry differs from the datum entry: both ACCEPT)
#   row 33: identity.ak:50-62 (transfer owner: other input at the same script address: both ACCEPT)
#   row 34: identity.ak:55 (transfer owner: unread delegate with a non-bytes key: both REJECT)
#   row 35: identity.ak:68 (transfer owner: continuing datum with a malformed delegate: both REJECT)
#   row 36: identity.ak:32 (add delegate: redeemer with a non-integer expiry: both REJECT)
#!/usr/bin/env python3
"""Battery CU-013 identity (Aiken), CardaLog open-world re-expression.

Oracle: pinned original identity.ak @ cbc86fc5, validator identity.spend
(:36-111). The state is read from the SPENT INPUT's inline datum (:54-55),
exactly one output must sit at the spent address with an inline
IdentityDatum (:57-68), then the redeemer's transition rules apply
(:70-107). The script-info datum_opt is not read in the body (every row
carries the ledger-consistent script-info datum, the spent UTxO's datum).
Validity intervals are ledger-built: an inclusive lower and an EXCLUSIVE
upper bound; valid_before (vodka, identity.ak:94) is the strict `upper <
expires` on the raw upper bound. Each row's `orig` verdict is derived from
the cited source lines.
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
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


def opened(lo, hi):
    """Ledger-built interval: inclusive lower bound, EXCLUSIVE upper bound."""
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), True), C.bound(C.finite(hi), False)))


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
VALID = opened(1000, EXP - 1)

cases = [
    ("transfer owner: valid", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))]), S2, TRANSFER, "accept", "accept"),  # identity.ak:20-28 IdentityDatum decodes, :75-82 TransferOwner holds
    ("transfer owner: stranger signs", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))], signers=(STRANGER,)), S2, TRANSFER, "reject", "reject"),  # identity.ak:70 owner_signed
    ("transfer owner: new state keeps the old owner", ctx(TRANSFER, S2, [out(S2)]), S2, TRANSFER, "reject", "reject"),  # identity.ak:78 new_state.owner == new_owner
    ("transfer owner: delegates changed", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2)]))]), S2, TRANSFER, "reject", "reject"),  # identity.ak:79 delegates unchanged
    ("transfer owner: value changed", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]), lovelace=3_000_001)]), S2, TRANSFER, "reject", "reject"),  # identity.ak:80 input_value == output_value
    ("transfer owner: two continuing outputs", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)])), out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))]), S2, TRANSFER, "reject", "reject"),  # identity.ak:61-62 exactly one continuing UTxO
    ("transfer owner: no continuing output", ctx(TRANSFER, S2, [C.tx_out(OWNER, 3_000_000)]), S2, TRANSFER, "reject", "reject"),  # identity.ak:61-62 length == 1
    ("transfer owner: continuing output has a datum hash", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]), kind="hash")]), S2, TRANSFER, "reject", "reject"),  # identity.ak:67 expect InlineDatum(output_data)
    ("transfer owner: spent input datum is a hash", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))], in_kind="hash"), S2, TRANSFER, "reject", "reject"),  # identity.ak:54 expect InlineDatum(input_data)
    ("add delegate: valid, upper bound EXP-1", ctx(ADD(K4), S2, [out(S3)], validity=VALID), S2, ADD(K4), "accept", "accept"),  # identity.ak:86-97 AddDelegate holds; upper bound EXP-1 < expires
    ("add delegate: upper bound equals expires", ctx(ADD(K4), S2, [out(S3)], validity=opened(1000, EXP)), S2, ADD(K4), "reject", "reject"),  # identity.ak:94 valid_before is upper < expires (raw upper EXP)
    ("add delegate: unbounded upper validity", ctx(ADD(K4), S2, [out(S3)], validity=closed(1000, None)), S2, ADD(K4), "reject", "reject"),  # identity.ak:94 infinite upper fails valid_before
    ("add delegate: already a delegate", ctx(ADD(K3), S2, [out(cell(delegates=[delegate(K2), delegate(K3), delegate(K3)]))], validity=VALID), S2, ADD(K3), "reject", "reject"),  # identity.ak:90 not has_delegate(delegates, delegate)
    ("add delegate: the owner itself", ctx(ADD(OWNER), S2, [out(cell(delegates=[delegate(K2), delegate(K3), delegate(OWNER)]))], validity=VALID), S2, ADD(OWNER), "reject", "reject"),  # identity.ak:93 delegate != owner
    ("add delegate: list grows by two", ctx(ADD(K4), S0, [out(cell(delegates=[delegate(K4), delegate(K2)]))], validity=VALID), S0, ADD(K4), "reject", "reject"),  # identity.ak:92 length + 1
    ("add delegate: another key appended instead", ctx(ADD(K4), S2, [out(cell(delegates=[delegate(K2), delegate(K3), delegate(STRANGER)]))], validity=VALID), S2, ADD(K4), "reject", "reject"),  # identity.ak:91 has_delegate(new_state.delegates, delegate)
    ("add delegate: owner changed", ctx(ADD(K4), S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3), delegate(K4)]))], validity=VALID), S2, ADD(K4), "reject", "reject"),  # identity.ak:89 new_state.owner == owner
    ("add delegate: value changed", ctx(ADD(K4), S2, [out(S3, lovelace=2_000_000)], validity=VALID), S2, ADD(K4), "reject", "reject"),  # identity.ak:95 input_value == output_value
    ("add delegate: stranger signs", ctx(ADD(K4), S2, [out(S3)], signers=(STRANGER,), validity=VALID), S2, ADD(K4), "reject", "reject"),  # identity.ak:88 owner_signed
    ("remove delegate: valid", ctx(REMOVE(K2), S3, [out(cell(delegates=[delegate(K3), delegate(K4)]))]), S3, REMOVE(K2), "accept", "accept"),  # identity.ak:100-109 RemoveDelegate holds
    ("remove delegate: not present", ctx(REMOVE(STRANGER), S3, [out(cell(delegates=[delegate(K3), delegate(K4)]))]), S3, REMOVE(STRANGER), "reject", "reject"),  # identity.ak:104 has_delegate(delegates, delegate)
    ("remove delegate: two removed at once", ctx(REMOVE(K2), S3, [out(cell(delegates=[delegate(K4)]))]), S3, REMOVE(K2), "reject", "reject"),  # identity.ak:106 length delta of one
    ("remove delegate: removed key still listed", ctx(REMOVE(K2), S3, [out(cell(delegates=[delegate(K2), delegate(K3)]))]), S3, REMOVE(K2), "reject", "reject"),  # identity.ak:105 not has_delegate(new_state.delegates, delegate)
    ("remove delegate: value changed", ctx(REMOVE(K2), S3, [out(cell(delegates=[delegate(K3), delegate(K4)]), lovelace=4_000_000)]), S3, REMOVE(K2), "reject", "reject"),  # identity.ak:107 input_value == output_value
    ("remove delegate: owner changed", ctx(REMOVE(K2), S3, [out(cell(NEWOWNER, [delegate(K3), delegate(K4)]))]), S3, REMOVE(K2), "reject", "reject"),  # identity.ak:103 new_state.owner == owner
    ("minting purpose", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))], purpose=MINTING), None, TRANSFER, "reject", "reject"),  # identity.ak:36-111 only spend is defined, else defaults to fail
    ("transfer owner: other input with a foreign inline datum", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))], inputs=[C.Constr(0, (C.tx_out_ref(TXID2, 3), out(C.Constr(9, ())))), own_in(S2)]), S2, TRANSFER, "accept", "accept"),  # identity.ak:50-55 only the spent input is decoded
    ("transfer owner: continuing output with another stake credential", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]), address=addr(stake=False))]), S2, TRANSFER, "reject", "reject"),  # identity.ak:57-62 address equality includes the stake part
    ("transfer owner: plus an unrelated pubkey output", ctx(TRANSFER, S2, [C.tx_out(OWNER, 1_500_000), out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))]), S2, TRANSFER, "accept", "accept"),  # identity.ak:57-62 other outputs are not continuing

    ("add delegate: upper bound EXP-2", ctx(ADD(K4), S2, [out(S3)], validity=opened(1000, EXP - 2)), S2, ADD(K4), "accept", "accept"),  # identity.ak:94 valid_before upper < expires
    ("add delegate: upper bound EXP+1", ctx(ADD(K4), S2, [out(S3)], validity=opened(1000, EXP + 1)), S2, ADD(K4), "reject", "reject"),  # identity.ak:94 valid_before upper < expires
    ("add delegate: redeemer expiry differs from the datum entry", ctx(ADD(K4, EXP + 500), S2, [out(S3)], validity=opened(1000, EXP + 400)), S2, ADD(K4, EXP + 500), "accept", "accept"),  # identity.ak:86-94 the redeemer expires bounds the validity, the new entry's own expires is free
    ("transfer owner: other input at the same script address", ctx(TRANSFER, S2, [out(cell(NEWOWNER, [delegate(K2), delegate(K3)]))], inputs=[C.Constr(0, (C.tx_out_ref(TXID2, 3), out(S0))), own_in(S2)]), S2, TRANSFER, "accept", "accept"),  # identity.ak:50-62 only outputs are counted at the spent address
    ("transfer owner: unread delegate with a non-bytes key", ctx(TRANSFER, C.Constr(0, (C.b(OWNER), C.List((C.Constr(0, (C.i(5), C.i(7))),)))), [out(C.Constr(0, (C.b(NEWOWNER), C.List((C.Constr(0, (C.i(5), C.i(7))),)))))]), C.Constr(0, (C.b(OWNER), C.List((C.Constr(0, (C.i(5), C.i(7))),)))), TRANSFER, "reject", "reject"),  # identity.ak:55 expect IdentityDatum casts every delegate
    ("transfer owner: continuing datum with a malformed delegate", ctx(TRANSFER, S0, [out(C.Constr(0, (C.b(NEWOWNER), C.List((C.Constr(0, (C.b(K2),)),)))))]), S0, TRANSFER, "reject", "reject"),  # identity.ak:68 expect new_state: IdentityDatum casts every delegate
    ("add delegate: redeemer with a non-integer expiry", ctx(C.Constr(1, (C.b(K4), C.b(b"x"))), S2, [out(S3)], validity=VALID), S2, C.Constr(1, (C.b(K4), C.b(b"x"))), "reject", "reject"),  # identity.ak:32 AddDelegate expires: Int
]


if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
