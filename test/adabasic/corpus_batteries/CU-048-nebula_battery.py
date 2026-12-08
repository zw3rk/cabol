# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-048-nebula
#   original: spacebudz/nebula @ 4226eae252f35288e2f082ebff72e1573f72f7e1 : contract/src/nebula/validators/nebula.ak
#   + contract/src/nebula/lib/nebula/types.ak, utils.ak, validation.ak, constants.ak (same commit)
#   fetched blob sha: 31881ce5a2cff4b95cc73ce5016289b4c8a10838 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 090b3485706847ffa842e8031dbda413bc6bfba516cbbeb1fd2f79afd20338ae (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched originals; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: nebula.ak:14-55 KIND Listing = Constr 0 [ListingDetails] | Bid = Constr 1 [BiddingDetails] (ListingDetails = Constr 0 [Address, Int, Option<Address>], BiddingDetails = Constr 0 [Address, BidOption]; types.ak:16-25,71-74)
#   redeemer: nebula.ak:20-55 KIND Sell = Constr 0 [] | Buy = Constr 1 [] | Cancel = Constr 2 [] (types.ak:76-80)
# WIRE-DATUM: Constr(tags=0|1|2;arity=1)|int|none @ nebula.ak:14
# WIRE-REDEEMER: Constr(tags=0|1|2|3;arity=0) @ nebula.ak:20
#   row 1: nebula.ak:48-54
#   row 2: nebula.ak:51-53
#   row 3: nebula.ak:49-53
#   row 4: nebula.ak:53
#   row 5: nebula.ak:53
#   row 6: nebula.ak:53
#   row 7: nebula.ak:53
#   row 8: nebula.ak:53
#   row 9: nebula.ak:53
#   row 10: nebula.ak:53
#   row 11: nebula.ak:53
#   row 12: nebula.ak:53
#   row 13: nebula.ak:53
#   row 14: nebula.ak:53
#   row 15: nebula.ak:16
#   row 16: nebula.ak:22
#   row 17: nebula.ak:33
#   row 18: nebula.ak:24-25
#   row 19: nebula.ak:35-36
#   row 20: nebula.ak:14
#   row 21: nebula.ak:14
#   row 22: nebula.ak:20
#   row 23: nebula.ak:14
#   row 24: nebula.ak:16
#   row 25: nebula.ak:21-31
#   row 26: nebula.ak:32-47
#!/usr/bin/env python3
"""Value battery CU-048 Nebula marketplace (spacebudz/nebula nebula.ak) (adabasic).

Oracle: pinned original nebula.ak @ 4226eae (Aiken, aiken/transaction layout) with
its library modules at the same commit (types.ak, utils.ak, validation.ak).
Wire shapes: TradeDatum = Listing(ListingDetails) Constr 0 | Bid(BiddingDetails)
Constr 1, each a one-field constructor wrapping the details record (nebula.ak:14,
types.ak:16-25,71-74); Address = Constr 0 [Credential, Option<StakeCredential>];
TradeAction = Sell Constr 0 | Buy Constr 1 | Cancel Constr 2 (nebula.ak:20,
types.ak:76-80). The own input must be among the inputs (nebula.ak:16,
utils.ak:14-22). Cancel (nebula.ak:48-54) reads the owner from either datum
variant and demands tx_signed_by_address (utils.ak:43-66): a key credential
holds iff the key is an extra signatory (utils.ak:45-46); a script credential
holds iff some input sits at that script hash (signed_with_input,
utils.ak:51-66, the own input included).

The original is an Aiken V2-layout validator and is not executed here: every
ORIGINAL verdict is a source-derived oracle (file:line cites), and the
contexts fed are V3 ScriptContexts.
Deployment instance for every parameterized row: protocol_key = None
(nebula.ak:11, validation.ak:61,72) and royalty_token = (ROY_CS, ROY_TN);
applied from the --params sidecar generated here. The Cancel verdicts and
the matched rejects do not depend on the instance.

Stated narrow slice: Sell over a Bid with a SpecificValue request and Buy
over a Listing verify when the royalty reference input carries an inline
RoyaltyInfo with an empty recipient list. Fail-closed without a battery row
(hence no disclosure entry): a DatumHash royalty datum (needs the
transaction datums dictionary), a non-empty recipient list (recipient wire
order not re-verified), SpecificPolicyIdWithConstraints arms 2-3 (CIP-68
metadata dictionary keys not re-verified), and a Some protocol key at a
script address (OUTPUT_PAYS_PKH covers key credentials only).
Dual-verdict rows: (name, ctx, datum, redeemer, orig, art).
"""
import json
import os
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
import sys
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-048-nebula"
TAG = "cu048"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

OWNER = bytes.fromhex("a1" * 28)
X = bytes.fromhex("ee" * 28)
OSH = bytes.fromhex("5c" * 28)
OTHER_SH = bytes.fromhex("5d" * 28)
CS = bytes.fromhex("cc" * 28)
TN = b"nft1"
ROY_CS = bytes.fromhex("dd" * 28)
ROY_TN = b"roy"
TXID = bytes.fromhex("e3" * 32)
OTHER_TX = bytes.fromhex("e4" * 32)
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu048.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"RoyaltyPolicy": ROY_CS.hex(), "RoyaltyName": ROY_TN.hex(),
               "ProtocolKey": ""}, _f)


def paddr(k, stake=None):
    return C.Constr(0, (C.Constr(0, (C.b(k),)),
                        stake if stake is not None else C.nothing()))


def saddr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def listing(a, lov=5_000_000, priv=None):
    return C.Constr(0, (C.Constr(0, (a, C.i(lov),
                                     priv if priv is not None else C.nothing())),))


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
UNIT_MAP = C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(5_000_000)),))),))


def txin(txid, idx, addr, val=None, datum=None):
    out = C.Constr(0, (addr, UNIT_MAP if val is None else val,
                       datum if datum is not None else C.Constr(0, ()), C.nothing()))
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def key_in(txid, idx, k):
    return txin(txid, idx, C.Constr(0, (C.Constr(0, (C.b(k),)), C.nothing())))


def script_in(txid, idx, h):
    return txin(txid, idx, saddr(h))


def c(datum_obj, red, sigs=(), extra_in=(), own=None, purpose=None, refs=(),
      outputs=None):
    ins = [own if own is not None else key_in(TXID, 0, OWNER)] + list(extra_in)
    info = C.tx_info(inputs=ins, reference_inputs=list(refs),
                     outputs=[C.tx_out(OWNER, 5_000_000)] if outputs is None else outputs,
                     signatories=list(sigs), tx_id=OTHER_TX)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, red, si)


# Source-accept rows: royalty reference input (empty recipient list) and the
# payment output carrying the inline PaymentDatum of the spent input.
ROY_REF = txin(OTHER_TX, 7, paddr(X),
               C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))),
                      (C.b(ROY_CS), C.Map(((C.b(ROY_TN), C.i(1)),))))),
               C.Constr(2, (C.Constr(0, (C.List(()), C.i(1), C.i(0))),)))
PAY_DATUM = C.Constr(2, (C.Constr(0, (C.tx_out_ref(TXID, 0),)),))


def paid_out(val):
    return C.Constr(0, (paddr(OWNER), val, PAY_DATUM, C.nothing()))


def bare_out(val):
    return C.Constr(0, (paddr(OWNER), val, C.Constr(0, ()), C.nothing()))


BUYER_VAL = C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))),
                 (C.b(CS), C.Map(((C.b(TN), C.i(1)),)))))


def roy_ref_qty(q):
    return txin(OTHER_TX, 7, paddr(X),
                C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))),
                       (C.b(ROY_CS), C.Map(((C.b(ROY_TN), C.i(q)),))))),
                C.Constr(2, (C.Constr(0, (C.List(()), C.i(1), C.i(0))),)))


SCRIPT_OWNER_L = listing(saddr(OSH))
SCRIPT_OWNER_B = bid(saddr(OSH))
STAKED = listing(paddr(OWNER, C.just(C.Constr(0, (C.Constr(0, (C.Constr(0, (C.b(X),)),)),)))))
POINTER = listing(paddr(OWNER, C.just(C.Constr(1, (C.i(1), C.i(2), C.i(3))))))
PRIV = listing(paddr(OWNER), priv=C.just(paddr(X)))

cases = [
    ("Cancel Listing, key owner signs", c(L, CANCEL, [OWNER]), L, CANCEL, "accept", "accept"),  # nebula.ak:48-54 owner key signs
    ("Cancel Bid, key owner signs", c(BID, CANCEL, [OWNER]), BID, CANCEL, "accept", "accept"),  # nebula.ak:51-53 Bid owner key signs
    ("Cancel Listing, private_listing Some(addr), owner signs", c(PRIV, CANCEL, [OWNER]), PRIV, CANCEL, "accept", "accept"),  # nebula.ak:49-53 Cancel ignores the private listing
    ("Cancel Listing, owner address with a stake key hash", c(STAKED, CANCEL, [OWNER]), STAKED, CANCEL, "accept", "accept"),  # nebula.ak:53 only the payment credential is read
    ("Cancel Listing, owner address with a stake pointer", c(POINTER, CANCEL, [OWNER]), POINTER, CANCEL, "accept", "accept"),  # nebula.ak:53 only the payment credential is read
    ("Cancel Listing, script owner, other input at that script", c(SCRIPT_OWNER_L, CANCEL, [], [script_in(OTHER_TX, 1, OSH)]), SCRIPT_OWNER_L, CANCEL, "accept", "accept"),  # nebula.ak:53 signed_with_input finds the script input
    ("Cancel Bid, script owner, own input at that script", c(SCRIPT_OWNER_B, CANCEL, [], own=script_in(TXID, 0, OSH)), SCRIPT_OWNER_B, CANCEL, "accept", "accept"),  # nebula.ak:53 the own input counts as the script input
    ("Cancel Listing, script owner, signer and script input present", c(SCRIPT_OWNER_L, CANCEL, [X], [script_in(OTHER_TX, 1, OSH)]), SCRIPT_OWNER_L, CANCEL, "accept", "accept"),  # nebula.ak:53 the script arm ignores signers
    ("Cancel Listing, other signer", c(L, CANCEL, [X]), L, CANCEL, "reject", "reject"),  # nebula.ak:53 owner key is not a signatory
    ("Cancel Bid, no signer", c(BID, CANCEL, []), BID, CANCEL, "reject", "reject"),  # nebula.ak:53 no signatory
    ("Cancel Listing, script owner, no input at that script", c(SCRIPT_OWNER_L, CANCEL, [OWNER], [script_in(OTHER_TX, 1, OTHER_SH)]), SCRIPT_OWNER_L, CANCEL, "reject", "reject"),  # nebula.ak:53 signed_with_input finds no matching script input
    ("Cancel Bid, script owner, key input with the same hash bytes", c(SCRIPT_OWNER_B, CANCEL, [], [key_in(OTHER_TX, 1, OSH)]), SCRIPT_OWNER_B, CANCEL, "reject", "reject"),  # nebula.ak:53 a key-credential input never signs for a script owner
    ("Cancel Listing, script owner hash among the signers", c(SCRIPT_OWNER_L, CANCEL, [OSH]), SCRIPT_OWNER_L, CANCEL, "reject", "reject"),  # nebula.ak:53 a script owner is not satisfied by a signature
    ("Cancel Bid, key owner, script input with the owner key bytes", c(BID, CANCEL, [], [script_in(OTHER_TX, 1, OWNER)]), BID, CANCEL, "reject", "reject"),  # nebula.ak:53 a key owner is not satisfied by a script input
    ("Cancel, own input missing from the inputs", c(L, CANCEL, [OWNER], own=key_in(OTHER_TX, 3, OWNER)), L, CANCEL, "reject", "reject"),  # nebula.ak:16 get_own_input fails closed
    ("Sell over a Listing datum", c(L, SELL, [OWNER]), L, SELL, "reject", "reject"),  # nebula.ak:22 expect Bid(..) fails on Listing
    ("Buy over a Bid datum", c(BID, BUY, [OWNER]), BID, BUY, "reject", "reject"),  # nebula.ak:33 expect Listing(..) fails on Bid
    ("Sell over a Bid, owner signs, no royalty reference input", c(BID, SELL, [OWNER]), BID, SELL, "reject", "reject"),  # nebula.ak:24-25 paid_fee needs the royalty token reference input
    ("Buy over a Listing, owner signs, no royalty reference input", c(L, BUY, [OWNER]), L, BUY, "reject", "reject"),  # nebula.ak:35-36 paid_fee needs the royalty token reference input
    ("Cancel, datum constructor tag 2", c(C.Constr(2, L.fields), CANCEL, [OWNER]), C.Constr(2, L.fields), CANCEL, "reject", "reject"),  # nebula.ak:14 no such TradeDatum constructor
    ("Cancel, integer datum", c(C.i(3), CANCEL, [OWNER]), C.i(3), CANCEL, "reject", "reject"),  # nebula.ak:14 the datum is a TradeDatum
    ("Cancel, redeemer constructor tag 3", c(L, C.Constr(3, ()), [OWNER]), L, C.Constr(3, ()), "reject", "reject"),  # nebula.ak:20 TradeAction has three constructors
    ("Cancel, no datum", c(None, CANCEL, [OWNER]), None, CANCEL, "reject", "reject"),  # nebula.ak:14 the datum argument is required
    ("Cancel, rewarding purpose", c(L, CANCEL, [OWNER], purpose=C.rewarding_script_info()), None, CANCEL, "reject", "reject"),  # nebula.ak:16 get_own_input demands a Spend purpose
    ("Sell over a Bid, royalty reference input, buyer paid (protocol_key None)", c(BID, SELL, [], refs=[ROY_REF], outputs=[paid_out(C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))), (C.b(CS), C.Map(((C.b(TN), C.i(1)),))))))]), BID, SELL, "accept", "accept"),  # nebula.ak:21-31 fee trail, protocol and buyer payment all hold
    ("Buy over a Listing, royalty reference input, seller paid (protocol_key None)", c(L, BUY, [], refs=[ROY_REF], outputs=[paid_out(UNIT_MAP)]), L, BUY, "accept", "accept"),  # nebula.ak:32-47 fee trail, protocol and seller payment all hold
    ("Buy over a private Listing, royalty reference input, private signer pays seller", c(PRIV, BUY, [X], refs=[ROY_REF], outputs=[paid_out(UNIT_MAP)]), PRIV, BUY, "accept", "accept"),  # nebula.ak:34-36 private listing holds for the private signer
    ("Buy over a private Listing, royalty reference input, owner signs instead", c(PRIV, BUY, [OWNER], refs=[ROY_REF], outputs=[paid_out(UNIT_MAP)]), PRIV, BUY, "reject", "reject"),  # nebula.ak:34-36 the private address must sign
    ("Sell over a Bid, royalty token quantity 2", c(BID, SELL, [], refs=[roy_ref_qty(2)], outputs=[paid_out(C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))), (C.b(CS), C.Map(((C.b(TN), C.i(1)),))))))]), BID, SELL, "reject", "reject"),  # nebula.ak:24-25 paid_fee expects exactly one royalty token
    ("Sell over a Bid, royalty reference input, buyer paid wrong value", c(BID, SELL, [], refs=[ROY_REF], outputs=[paid_out(C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))), (C.b(CS), C.Map(((C.b(b"zz"), C.i(1)),))))))]), BID, SELL, "reject", "reject"),  # validation.ak:130-167 requested value differs from paid value (nebula.ak:21-31 Sell leg)
    ("Sell over a Bid, royalty reference input, payment carries no datum", c(BID, SELL, [], refs=[ROY_REF], outputs=[bare_out(C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))), (C.b(CS), C.Map(((C.b(TN), C.i(1)),))))))]), BID, SELL, "reject", "reject"),  # utils.ak:91-107 the payment must carry the inline PaymentDatum (nebula.ak:21-31 Sell leg)
    ("Sell over a Bid, royalty reference input, buyer paid twice", c(BID, SELL, [], refs=[ROY_REF], outputs=[paid_out(BUYER_VAL), paid_out(BUYER_VAL)]), BID, SELL, "reject", "reject"),  # utils.ak:91-107 the paid value must be the single match (nebula.ak:21-31 Sell leg)
    ("Buy over a Listing, royalty reference input, seller underpaid", c(L, BUY, [], refs=[ROY_REF], outputs=[paid_out(C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(4_999_999)),))),)))]), L, BUY, "reject", "reject"),  # nebula.ak:37-40 paid_seller needs the full remaining amount
    ("Buy over a Listing, royalty reference input, payment carries no datum", c(L, BUY, [], refs=[ROY_REF], outputs=[bare_out(UNIT_MAP)]), L, BUY, "reject", "reject"),  # nebula.ak:37-40 seller payment needs the inline PaymentDatum
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
