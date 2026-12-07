#!/usr/bin/env python3
# PROVENANCE (lane 94 r32, mechanically checked):
#   unit: CU-048-nebula
#   original: spacebudz/nebula @ 4226eae252f35288e2f082ebff72e1573f72f7e1 : contract/src/nebula/validators/nebula.ak
#   + contract/src/nebula/lib/nebula/types.ak, utils.ak, validation.ak, constants.ak (same commit)
#   fetched blob sha: 31881ce5a2cff4b95cc73ce5016289b4c8a10838 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 090b3485706847ffa842e8031dbda413bc6bfba516cbbeb1fd2f79afd20338ae (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: v0.2.0 open-world artifact (see the .clog header).
# DEPLOYMENT: none (no validator params; protocol_key/royalty_token live only
#   inside the dropped Sell/Buy legs and are recorded, not instantiated).
# WIRE SHAPE (verified row-by-row against the fetched originals):
# ENCODER (original type definitions fixing tag/arity/field order):
#   TradeDatum = Listing(ListingDetails) | Bid(BiddingDetails)
#     = Constr 0 [ListingDetails] | Constr 1 [BiddingDetails] (types.ak:71-74)
#   ListingDetails = Constr 0 [Address owner, Int requested_lovelace,
#     Option<Address> private_listing] (types.ak:16-20)
#   BiddingDetails = Constr 0 [Address owner, BidOption requested_option]
#     (types.ak:22-25)
#   BidOption = SpecificValue(Value) Constr 0
#     | SpecificPolicyIdWithConstraints(PolicyId, List<ByteArray>,
#       Option<List<TraitOption>>) Constr 1 (types.ak:57-64)
#   TradeAction = Sell Constr 0 | Buy Constr 1 | Cancel Constr 2 (types.ak:76-80)
#   Cancel reads owner from either datum variant (nebula.ak:48-53) and demands
#   tx_signed_by_address(tx, owner) (nebula.ak:53; utils.ak:43-49):
#   VerificationKeyCredential(keyhash) holds iff the key signs (utils.ak:46);
#   ScriptCredential(script hash) holds iff some input comes from that script
#   (signed_with_input, utils.ak:51-66). Sell (nebula.ak:21-31) additionally
#   demands accepted_lovelace from the own input (nebula.ak:23), paid_fee
#   (nebula.ak:24-25), paid_protocol (nebula.ak:26-30) and paid_buyer;
#   Buy (nebula.ak:32-47) the same fee trail over requested_lovelace
#   (nebula.ak:34) with remaining_lovelace, the private_listing owner check
#   (nebula.ak:37-40), paid_protocol and paid_seller (nebula.ak:41-46).
# WIRE-DATUM: Constr(tags=0..1;arity=1) @ types.ak:71-74 | Constr(tags=0..2;arity=1..3) @ types.ak:16-25 | none @ nebula.ak:14
#   (second alternative: rows 11-13 negative controls - the tag-2 datum and the
#   flat-ABI Listing/Bid fragments are not TradeDatum records; both sides reject.
#   none: row 14 feeds no datum against the required datum argument; both sides reject)
# WIRE-REDEEMER: Constr(tags=0..2;arity=0) @ types.ak:76-80
#   row 1: nebula.ak:48-53; utils.ak:45-46 (Cancel Listing, key owner signs: ACCEPT)
#   row 2: nebula.ak:51-53 (Cancel Bid, key owner signs: ACCEPT)
#   row 3: nebula.ak:48-53 (Cancel Listing, private_listing Some, owner signs: ACCEPT)
#   row 4: utils.ak:44 (Cancel Listing, owner address with staking credential: ACCEPT)
#   row 5: utils.ak:46 (Cancel Listing, other signer: REJECT)
#   row 6: utils.ak:46 (Cancel Bid, no signer: REJECT)
#   row 7: utils.ak:47,51-66 (Cancel Listing, script owner, input from that script: source ACCEPT, artifact REJECT, disclosed fail-closed)
#   row 8: utils.ak:51-66 (Cancel Listing, script owner, no such input: REJECT)
#   row 9: nebula.ak:24-25 (Sell over Bid, owner signs, fee legs missing: REJECT)
#   row 10: nebula.ak:35-46 (Buy over Listing, owner signs, payment legs missing: REJECT)
#   row 11: types.ak:71-74 (Cancel, datum tag 2, no such TradeDatum: REJECT)
#   row 12: types.ak:16-20 (Cancel, flat-ABI Listing shape, not a record: REJECT)
#   row 13: types.ak:22-25 (Cancel, flat-ABI Bid shape, not a record: REJECT)
#   row 14: nebula.ak:14 (Cancel, Nothing datum, datum arg required: REJECT)
#   row 15: utils.ak:15 (Cancel, rewarding purpose, spending only: REJECT)
"""Battery CU-048-nebula (PARTIAL: Cancel key-owner arm exact on original wire; script-owner Cancel, Sell, Buy fail-closed).

Oracle: pinned nebula.ak @ 4226eae with types.ak/utils.ak (same commit).
Cancel (nebula.ak:48-54) reads owner from either datum variant and demands
tx_signed_by_address (key-credential signatory or same-script input). The
open-world artifact declares TradeDatum/Address/TradeAction as `:- data` types
with the original tags (Value map and list fields typed opaque `data`) and
expresses the key-credential Cancel arm exactly for both variants. The
script-credential arm needs the resolved address of each input, which the live
surface does not expose: row 7 (script owner, input from that script) is a
DISCLOSED fail-closed under-accept (source ACCEPT, artifact REJECT). Sell
(nebula.ak:21-31) and Buy (nebula.ak:32-47) demand the fee trail
(paid_fee/paid_protocol/paid_buyer/paid_seller: reference inputs, division,
output/value scans), have no clause, and always reject. Rows 1-4 are honored
original-shaped accepts; rows 5-6, 8-14 are matched rejects. Dual-verdict rows:
(name, ctx, datum, redeemer, orig, art).
"""
import os
import os as _os
import sys
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-048-nebula"
TAG = "cu048"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("a1" * 28)
X = bytes.fromhex("ee" * 28)
OSH = bytes.fromhex("5c" * 28)
CS = bytes.fromhex("cc" * 28)
TN = b"nft1"
TXID = bytes.fromhex("e3" * 32)
OTHER = bytes.fromhex("ff" * 32)


def paddr(k, stake=None):
    return C.Constr(0, (C.Constr(0, (C.b(k),)),
                        stake if stake is not None else C.Constr(1, ())))


def saddr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.Constr(1, ())))


def listing(a, lov=5_000_000, priv=None):
    return C.Constr(0, (C.Constr(0, (a, C.i(lov),
                                     priv if priv is not None else C.Constr(1, ()))),))


def bid_value():
    return C.Map(((C.b(CS), C.Map(((C.b(TN), C.i(1)),))),))


def bid(a, opt=None):
    return C.Constr(1, (C.Constr(0, (a, opt if opt is not None
                                     else C.Constr(0, (bid_value(),)))),))


SELL = C.Constr(0, ())
BUY = C.Constr(1, ())
CANCEL = C.Constr(2, ())

L = listing(paddr(OWNER))
BID = bid(paddr(OWNER))


def key_in(txid, idx, k, lov=5_000_000):
    addr = C.Constr(0, (C.Constr(0, (C.b(k),)), C.Constr(1, ())))
    val = C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(lov)),))),))
    out = C.Constr(0, (addr, val, C.Constr(0, ()), C.Constr(1, ())))
    return C.Constr(0, (C.Constr(0, (C.b(txid), C.i(idx))), out))


def script_in(txid, idx, h, lov=2_000_000):
    addr = C.Constr(0, (C.Constr(1, (C.b(h),)), C.Constr(1, ())))
    val = C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(lov)),))),))
    out = C.Constr(0, (addr, val, C.Constr(0, ()), C.Constr(1, ())))
    return C.Constr(0, (C.Constr(0, (C.b(txid), C.i(idx))), out))


def c(datum_obj, red, sigs=(), extra_in=(), purpose=None):
    ins = [key_in(TXID, 0, OWNER)] + list(extra_in)
    info = C.tx_info(inputs=ins, outputs=[C.tx_out(OWNER, 5_000_000)],
                     signatories=list(sigs))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, red, si)


cases = [
    ("Cancel Listing, key owner signs", c(L, CANCEL, [OWNER]), L, CANCEL,
     "accept", "accept"),
    ("Cancel Bid, key owner signs", c(BID, CANCEL, [OWNER]), BID, CANCEL,
     "accept", "accept"),
    ("Cancel Listing, private_listing Some(addr), owner signs",
     c(listing(paddr(OWNER), priv=C.Constr(0, (paddr(X),))), CANCEL, [OWNER]),
     listing(paddr(OWNER), priv=C.Constr(0, (paddr(X),))), CANCEL,
     "accept", "accept"),
    ("Cancel Listing, owner addr has staking cred",
     c(listing(paddr(OWNER, C.Constr(0, (C.Constr(0, (C.Constr(0, (C.b(X),)),)),)))),
       CANCEL, [OWNER]),
     listing(paddr(OWNER, C.Constr(0, (C.Constr(0, (C.Constr(0, (C.b(X),)),)),)))),
     CANCEL, "accept", "accept"),
    ("Cancel Listing, other signer", c(L, CANCEL, [X]), L, CANCEL,
     "reject", "reject"),
    ("Cancel Bid, no signer", c(BID, CANCEL, []), BID, CANCEL,
     "reject", "reject"),
    ("Cancel Listing, script owner, input from that script",
     c(listing(saddr(OSH)), CANCEL, [], [script_in(OTHER, 1, OSH)]),
     listing(saddr(OSH)), CANCEL, "accept", "reject"),
    ("Cancel Listing, script owner, no such input",
     c(listing(saddr(OSH)), CANCEL, [OWNER]), listing(saddr(OSH)), CANCEL,
     "reject", "reject"),
    ("Sell over Bid, owner signs, no fee legs", c(BID, SELL, [OWNER]), BID, SELL,
     "reject", "reject"),
    ("Buy over Listing, owner signs, nothing paid", c(L, BUY, [OWNER]), L, BUY,
     "reject", "reject"),
    ("Cancel, datum tag 2 (no such TradeDatum)",
     c(C.Constr(2, (C.Constr(0, (paddr(OWNER), C.i(1), C.Constr(1, ()))),)),
       CANCEL, [OWNER]),
     C.Constr(2, (C.Constr(0, (paddr(OWNER), C.i(1), C.Constr(1, ()))),)),
     CANCEL, "reject", "reject"),
    ("Cancel, flat ABI shapes (not Listing/Bid records)",
     c(C.Constr(0, (C.b(OWNER), C.i(5000000), C.Constr(1, ()))), CANCEL, [OWNER]),
     C.Constr(0, (C.b(OWNER), C.i(5000000), C.Constr(1, ()))), CANCEL,
     "reject", "reject"),
    ("Cancel, flat ABI bid (not a Bid record)",
     c(C.Constr(1, (C.b(OWNER), C.Constr(0, (C.Map(()),)))), CANCEL, [OWNER]),
     C.Constr(1, (C.b(OWNER), C.Constr(0, (C.Map(()),)))), CANCEL,
     "reject", "reject"),
    ("Cancel, Nothing datum", c(L, CANCEL, [OWNER], purpose=C.spending_script_info(TXID, 0, None)),
     None, CANCEL, "reject", "reject"),
    ("Cancel, rewarding purpose",
     c(L, CANCEL, [OWNER],
       purpose=C.Constr(2, (C.Constr(1, (C.b(bytes([9]) * 28),)),))),
     L, CANCEL, "reject", "reject"),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
