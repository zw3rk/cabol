# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-097-mesh-swap
#   original: MeshJS/mesh @ bb18f6138413b74a575ab71928e32afc2dd334dc : packages/mesh-contract/src/swap/aiken-workspace-v2/validators/swap.ak
#   fetched blob sha: 5aed108bcf4eaa65a2a19eb3383cf151b92497d8 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 054d752c4b38eff556f0e2ee360f8f5c1e023377d3ba03815fd1eb9ab825a3fa (== SOURCE.md / .abas header)
# DEPLOYMENT: none; the validator carries no parameters (swap.ak:29).
# LIBRARY: the vodka helpers (inputs_at, get_all_value_to, get_all_value_from, value_geq, address_pub_key,
# key_signed) are outside the pinned snapshot; aiken-lang/stdlib v2 assets.from_asset_list fails on a repeated
# policy, an empty token list, token names that are not strictly ascending, or a zero quantity. The file's own
# tests (swap.ak:120-184) fix rows 1-4, 15 and 16.
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: swap.ak:20-22 KIND Option<SwapDatum>: Some(Constr 0 [initiator Address, to_provide MValue, to_receive MValue]) with MValue = Pairs<PolicyId, Pairs<AssetName, Int>> (swap.ak:17-18)
#   redeemer: swap.ak:24-27 KIND SwapRedeemer = Cancel Constr 0 [] | Swap Constr 1 []
# WIRE-DATUM: Constr(tags=0;arity=3)|none @ swap.ak:20-22
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0) @ swap.ak:24-27
#   row 1: swap.ak:120-131
#   row 2: swap.ak:133-144
#   row 3: swap.ak:146-157
#   row 4: swap.ak:159-170
#   row 5: swap.ak:48-50
#   row 6: swap.ak:48-50
#   row 7: swap.ak:48-50
#   row 8: swap.ak:48-50
#   row 9: swap.ak:48-50
#   row 10: swap.ak:51-53
#   row 11: swap.ak:51-53
#   row 12: swap.ak:17-22
#   row 13: swap.ak:41-46
#   row 14: swap.ak:41-46
#   row 15: swap.ak:172-177
#   row 16: swap.ak:179-184
#   row 17: swap.ak:57
#   row 18: swap.ak:57-58
#   row 19: swap.ak:56-59
#   row 20: swap.ak:24-27
#   row 21: swap.ak:36
#   row 22: swap.ak:63-65
#   row 23: swap.ak:50
#   row 24: swap.ak:50
#   row 25: swap.ak:53
#   row 26: swap.ak:39
#   row 27: swap.ak:50
#   row 28: swap.ak:50
#   row 29: swap.ak:50
#   row 30: swap.ak:50
#!/usr/bin/env python3
"""Value battery CU-097 Mesh swap (adabasic).

Oracle: pinned swap.ak @ bb18f613. Swap needs exactly one input at the own
Address, covering to_provide, and outputs to the initiator Address covering
to_receive, both bundles surviving assets.from_asset_list; Cancel needs the
initiator key signature. Rows 1-4, 15 and 16 are the file's own tests
(swap.ak:120-184). The vodka helpers are outside the pinned snapshot and are
read as their documented meaning.
Dual-verdict rows: (name, data, datum, redeemer, orig, art); the harness
asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=11/11 rej=19/19 disclosed=0 rows=30.
"""
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-097-mesh-swap"
TAG = "cu097"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

INIT = bytes.fromhex("11" * 28)
OTHER = bytes.fromhex("22" * 28)
SH = bytes.fromhex("33" * 28)
SH2 = bytes.fromhex("34" * 28)
TXID = bytes.fromhex("bb" * 32)
OWN_TX = bytes.fromhex("aa" * 32)
X_TX = bytes.fromhex("ab" * 32)
TPOL = b"test"
TNAME = b"test"
XPOL = bytes.fromhex("77" * 28)

INIT_ADDR = C.ledger_address(INIT)
# Some(StakingHash(credential)) = Constr 0 [Constr 0 [Constr 0 [hash]]]
INIT_ADDR_STAKED = C.Constr(0, (C.pubkey_credential(INIT), C.just(C.Constr(0, (C.pubkey_credential(OTHER),)))))
SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(SH),)), C.nothing()))
SCRIPT_ADDR2 = C.Constr(0, (C.Constr(1, (C.b(SH2),)), C.nothing()))
SCRIPT_INIT_ADDR = C.Constr(0, (C.Constr(1, (C.b(SH),)), C.nothing()))


def bundle(*entries):
    """entries: (policy, [(name, qty), ...])."""
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))) for p, toks in entries))


PROVIDE = bundle((b"", [(b"", 15_000_000)]))
RECEIVE = bundle((TPOL, [(TNAME, 1_000)]))


def datum(addr=INIT_ADDR, provide=PROVIDE, receive=RECEIVE):
    return C.Constr(0, (addr, provide, receive))


def value(ada, tokens=()):
    entries = [(C.b(b""), C.Map(((C.b(b""), C.i(ada)),)))]
    for p, toks in tokens:
        entries.append((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(entries))


def txout(addr, ada, tokens=(), dat=None):
    return C.Constr(0, (addr, value(ada, tokens), C.Constr(0, ()) if dat is None else C.Constr(2, (dat,)), C.nothing()))


def txin(tx, idx, out):
    return C.Constr(0, (C.tx_out_ref(tx, idx), out))


D = datum()
OWN_IN = txin(OWN_TX, 1, txout(SCRIPT_ADDR, 15_000_000, dat=D))
PAID = txout(INIT_ADDR, 2_000_000, [(TPOL, [(TNAME, 1_000)])])
SWAP = C.Constr(1, ())
CANCEL = C.Constr(0, ())
R2 = C.Constr(2, ())
PROVIDE_NFT = datum(provide=bundle((b"", [(b"", 15_000_000)]), (XPOL, [(b"nft", 1)])))


def ctx(inputs, outputs, red, dat, signers=(), info=None, ref=(OWN_TX, 1)):
    tx = C.tx_info(inputs=list(inputs), outputs=list(outputs), signatories=list(signers), tx_id=TXID)
    si = C.spending_script_info(ref[0], ref[1], dat) if info is None else info
    return C.script_context(tx, red, si)


cases = [
    ("swap success", ctx([OWN_IN], [PAID], SWAP, D), D, SWAP, "accept", "accept"),  # swap.ak:120-131 success_swapping
    ("swap double satisfaction", ctx([OWN_IN, txin(X_TX, 0, txout(SCRIPT_ADDR, 10_000_000, dat=D))], [PAID], SWAP, D), D, SWAP, "reject", "reject"),  # swap.ak:133-144 fail_swapping_attempting_double_satisfaction
    ("swap script input does not cover to_provide", ctx([txin(OWN_TX, 1, txout(SCRIPT_ADDR, 10_000_000, dat=D))], [PAID], SWAP, D), D, SWAP, "reject", "reject"),  # swap.ak:146-157 fail_swapping_without_sufficient_proceed
    ("swap initiator not paid", ctx([OWN_IN], [], SWAP, D), D, SWAP, "reject", "reject"),  # swap.ak:159-170 fail_swapping_without_proceed_paid
    ("swap initiator paid 999", ctx([OWN_IN], [txout(INIT_ADDR, 2_000_000, [(TPOL, [(TNAME, 999)])])], SWAP, D), D, SWAP, "reject", "reject"),  # swap.ak:48-50 initiator paid 999 of 1000
    ("swap proceeds split over two outputs", ctx([OWN_IN], [txout(INIT_ADDR, 2_000_000, [(TPOL, [(TNAME, 600)])]), txout(INIT_ADDR, 2_000_000, [(TPOL, [(TNAME, 400)])])], SWAP, D), D, SWAP, "accept", "accept"),  # swap.ak:48-50 initiator paid by two outputs, 600 + 400
    ("swap proceeds to another address", ctx([OWN_IN], [txout(C.ledger_address(OTHER), 2_000_000, [(TPOL, [(TNAME, 1_000)])])], SWAP, D), D, SWAP, "reject", "reject"),  # swap.ak:48-50 proceeds paid to another address
    ("swap proceeds to staked variant of initiator", ctx([OWN_IN], [txout(INIT_ADDR_STAKED, 2_000_000, [(TPOL, [(TNAME, 1_000)])])], SWAP, D), D, SWAP, "reject", "reject"),  # swap.ak:48-50 the initiator key with a staking part is a different whole Address
    ("swap two identical outputs of 500", ctx([OWN_IN], [txout(INIT_ADDR, 2_000_000, [(TPOL, [(TNAME, 500)])]), txout(INIT_ADDR, 2_000_000, [(TPOL, [(TNAME, 500)])])], SWAP, D), D, SWAP, "accept", "accept"),  # swap.ak:48-50 identical outputs both count, no deduplication
    ("swap script input holds more than to_provide", ctx([txin(OWN_TX, 1, txout(SCRIPT_ADDR, 20_000_000, dat=D))], [PAID], SWAP, D), D, SWAP, "accept", "accept"),  # swap.ak:51-53 quantity-wise >= over to_provide
    ("swap to_provide token missing in script input", ctx([OWN_IN], [PAID], SWAP, PROVIDE_NFT), PROVIDE_NFT, SWAP, "reject", "reject"),  # swap.ak:51-53 to_provide includes a token the script input lacks
    ("swap to_provide token held by script input", ctx([txin(OWN_TX, 1, txout(SCRIPT_ADDR, 15_000_000, [(XPOL, [(b"nft", 1)])], dat=D))], [PAID], SWAP, PROVIDE_NFT), PROVIDE_NFT, SWAP, "accept", "accept"),  # swap.ak:17-22 to_provide (an MValue inside SwapDatum) names a second policy whose token the script input holds
    ("swap extra input at key address", ctx([OWN_IN, txin(X_TX, 0, txout(C.ledger_address(OTHER), 5_000_000))], [PAID], SWAP, D), D, SWAP, "accept", "accept"),  # swap.ak:41-46 an input at a key address is not from the script
    ("swap extra input at another script address", ctx([OWN_IN, txin(X_TX, 0, txout(SCRIPT_ADDR2, 5_000_000, dat=D))], [PAID], SWAP, D), D, SWAP, "accept", "accept"),  # swap.ak:41-46 an input at another script address is not from the script
    ("cancel initiator signed", ctx([OWN_IN], [], CANCEL, D, signers=[INIT]), D, CANCEL, "accept", "accept"),  # swap.ak:172-177 success_cancel
    ("cancel another key signed", ctx([OWN_IN], [], CANCEL, D, signers=[OTHER]), D, CANCEL, "reject", "reject"),  # swap.ak:179-184 fail_cancel_without_key
    ("cancel initiator at script credential", ctx([OWN_IN], [], CANCEL, datum(addr=SCRIPT_INIT_ADDR), signers=[INIT]), datum(addr=SCRIPT_INIT_ADDR), CANCEL, "reject", "reject"),  # swap.ak:57 address_pub_key is None for a script credential
    ("cancel initiator with staking part", ctx([OWN_IN], [], CANCEL, datum(addr=INIT_ADDR_STAKED), signers=[INIT]), datum(addr=INIT_ADDR_STAKED), CANCEL, "accept", "accept"),  # swap.ak:57-58 the payment key signs, the staking part is not read
    ("cancel pays nothing, bundles unread", ctx([OWN_IN], [], CANCEL, D, signers=[INIT, OTHER]), D, CANCEL, "accept", "accept"),  # swap.ak:56-59 cancel does not read the bundles or the outputs
    ("redeemer constructor 2", ctx([OWN_IN], [PAID], R2, D, signers=[INIT]), D, R2, "reject", "reject"),  # swap.ak:24-27 only Cancel and Swap exist
    ("no datum", ctx([OWN_IN], [PAID], SWAP, None, signers=[INIT]), None, SWAP, "reject", "reject"),  # swap.ak:36 expect Some(datum) = datum_opt
    ("minting purpose", ctx([OWN_IN], [PAID], SWAP, D, info=C.minting_script_info(SH)), None, SWAP, "reject", "reject"),  # swap.ak:63-65 else(_) fail
    ("swap to_receive with zero quantity", ctx([OWN_IN], [PAID], SWAP, datum(receive=bundle((TPOL, [(TNAME, 0)])))), datum(receive=bundle((TPOL, [(TNAME, 0)]))), SWAP, "reject", "reject"),  # swap.ak:50 from_asset_list fails on a zero quantity
    ("swap to_receive names not ascending", ctx([OWN_IN], [txout(INIT_ADDR, 2_000_000, [(TPOL, [(b"b", 1), (b"a", 1)])])], SWAP, datum(receive=bundle((TPOL, [(b"b", 1), (b"a", 1)])))), datum(receive=bundle((TPOL, [(b"b", 1), (b"a", 1)]))), SWAP, "reject", "reject"),  # swap.ak:50 from_asset_list fails on names out of ascending order
    ("swap to_provide with empty token list", ctx([OWN_IN], [PAID], SWAP, datum(provide=bundle((b"", [(b"", 15_000_000)]), (XPOL, [])))), datum(provide=bundle((b"", [(b"", 15_000_000)]), (XPOL, []))), SWAP, "reject", "reject"),  # swap.ak:53 from_asset_list fails on an empty token list
    ("swap own out-ref absent", ctx([OWN_IN], [PAID], SWAP, D, ref=(X_TX, 9)), D, SWAP, "reject", "reject"),  # swap.ak:39 find_input fails when the reference is absent
    ("swap to_receive repeated policy", ctx([OWN_IN], [PAID], SWAP, datum(receive=bundle((TPOL, [(TNAME, 500)]), (TPOL, [(b"u", 500)])))), datum(receive=bundle((TPOL, [(TNAME, 500)]), (TPOL, [(b"u", 500)]))), SWAP, "reject", "reject"),  # swap.ak:50 from_asset_list fails on a repeated policy
    ("swap to_receive repeated token name", ctx([OWN_IN], [PAID], SWAP, datum(receive=bundle((TPOL, [(TNAME, 500), (TNAME, 500)])))), datum(receive=bundle((TPOL, [(TNAME, 500), (TNAME, 500)]))), SWAP, "reject", "reject"),  # swap.ak:50 from_asset_list fails on a repeated token name
    ("swap to_receive ascending names across lengths", ctx([OWN_IN], [txout(INIT_ADDR, 2_000_000, [(TPOL, [(b"a", 1), (b"ab", 1), (b"b", 1)])])], SWAP, datum(receive=bundle((TPOL, [(b"a", 1), (b"ab", 1), (b"b", 1)])))), datum(receive=bundle((TPOL, [(b"a", 1), (b"ab", 1), (b"b", 1)]))), SWAP, "accept", "accept"),  # swap.ak:50 a shorter prefix orders first, so a < ab < b is ascending
    ("swap to_receive prefix after its extension", ctx([OWN_IN], [txout(INIT_ADDR, 2_000_000, [(TPOL, [(b"ab", 1), (b"a", 1)])])], SWAP, datum(receive=bundle((TPOL, [(b"ab", 1), (b"a", 1)])))), datum(receive=bundle((TPOL, [(b"ab", 1), (b"a", 1)]))), SWAP, "reject", "reject"),  # swap.ak:50 ab before a is not ascending
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
