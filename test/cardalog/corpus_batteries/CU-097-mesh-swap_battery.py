# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-097-mesh-swap):
#   unit: CU-097-mesh-swap
#   original: MeshJS/mesh @ bb18f6138413b74a575ab71928e32afc2dd334dc : packages/mesh-contract/src/swap/aiken-workspace-v2/validators/swap.ak
#   fetched blob sha: 5aed108bcf4eaa65a2a19eb3383cf151b92497d8 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 054d752c4b38eff556f0e2ee360f8f5c1e023377d3ba03815fd1eb9ab825a3fa (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: own_out_ref/3 + tx_input/3
# own input, count_all single-input gate at the own Address, map_entry/sum_all
# value_geq over validated from_asset_list bundles).
# LIBRARY: the vodka helpers are outside the pinned bytes; the oracle reads
# sidan-lab/vodka 0.1.0-beta (value_geq, get_all_value_to, inputs_at,
# address_pub_key, key_signed) and aiken-lang/stdlib v2 (from_asset_list
# fails on a repeated policy, an empty or non-ascending token list, a zero
# quantity), the versions pinned by aiken.toml/aiken.lock of the aiken-workspace-v2.
# WIRE SHAPE (verified row-by-row against the fetched original swap.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: SwapDatum { initiator: Address, to_provide: MValue, to_receive: MValue } = Constr 0 [Address, Map, Map] (swap.ak:20-22), MValue = Pairs<PolicyId, Pairs<AssetName, Int>> (swap.ak:17-18)
#   redeemer: SwapRedeemer = Cancel Constr 0 [] | Swap Constr 1 [] (swap.ak:24-27)
# WIRE-DATUM: Constr(tags=0;arity=3) @ swap.ak:20-22 | none @ swap.ak:36
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) | Constr:2:0 (row 19 unknown redeemer tag) @ swap.ak:24-27
#   row 1: swap.ak:120-131 success_swapping (one script input covers to_provide, initiator paid to_receive: both ACCEPT)
#   row 2: swap.ak:133-144 fail_swapping_attempting_double_satisfaction (a second input at the script address: both REJECT)
#   row 3: swap.ak:146-157 fail_swapping_without_sufficient_proceed (the script input does not cover to_provide: both REJECT)
#   row 4: swap.ak:159-170 fail_swapping_without_proceed_paid (initiator not paid: both REJECT)
#   row 5: swap.ak:48-50 (initiator paid 999 of 1000: both REJECT)
#   row 6: swap.ak:48-50 (initiator paid by two outputs, 600 + 400: both ACCEPT)
#   row 7: swap.ak:48-50 (proceeds paid to another address: both REJECT)
#   row 8: swap.ak:48-50 (proceeds paid to the initiator key with a staking part, a different whole Address: both REJECT)
#   row 9: swap.ak:48-50 (two identical outputs of 500 to the initiator, no deduplication: both ACCEPT)
#   row 10: swap.ak:51-53 (the script input holds more than to_provide: both ACCEPT)
#   row 11: swap.ak:51-53 (to_provide includes a token the script input lacks: both REJECT)
#   row 12: swap.ak:51-53 (to_provide includes a token the script input holds: both ACCEPT)
#   row 13: swap.ak:41-46 (an extra input at a key address is not from the script: both ACCEPT)
#   row 14: swap.ak:41-46 (an extra input at another script address is not from the script: both ACCEPT)
#   row 15: swap.ak:172-177 success_cancel (initiator key signed: both ACCEPT)
#   row 16: swap.ak:179-184 fail_cancel_without_key (another key signed: both REJECT)
#   row 17: swap.ak:57 (initiator has a script credential, no pub key: both REJECT)
#   row 18: swap.ak:57-58 (initiator Address with a staking part, key signed: both ACCEPT)
#   row 19: swap.ak:24-27 (redeemer constructor 2: both REJECT)
#   row 20: swap.ak:36 (no datum: both REJECT)
#   row 21: swap.ak:63-65 (minting purpose: both REJECT)
#   row 22: swap.ak:50 from_asset_list (to_receive with a zero quantity: both REJECT)
#   row 23: swap.ak:50 from_asset_list (to_receive token names not ascending: both REJECT)
#   row 24: swap.ak:53 from_asset_list (to_provide with an empty token list: both REJECT)
#   row 25: swap.ak:38-40 (the own input is at the script address but the redeemed out-ref is absent: both REJECT)
#   row 26: swap.ak:56-59 (cancel does not read the bundles: a transaction paying nothing: both ACCEPT)
#!/usr/bin/env python3
"""Battery CU-097 Mesh swap (FAITHFUL).

Oracle: pinned swap.ak @ bb18f6138. Swap needs exactly one input at the own
Address, covering to_provide, and outputs to the initiator Address covering
to_receive; Cancel needs the initiator key signature.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-097-mesh-swap"
TAG = "cu097"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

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
INIT_ADDR_STAKED = C.Constr(0, (C.pubkey_credential(INIT), C.just(C.Constr(0, (C.Constr(0, (C.pubkey_credential(OTHER),)),)))))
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


OWN_IN = txin(OWN_TX, 1, txout(SCRIPT_ADDR, 15_000_000, dat=datum()))
PAID = txout(INIT_ADDR, 2_000_000, [(TPOL, [(TNAME, 1_000)])])
SWAP = C.Constr(1, ())
CANCEL = C.Constr(0, ())


def ctx(inputs, outputs, red, dat, signers=(), info=None, ref=(OWN_TX, 1)):
    tx = C.tx_info(inputs=list(inputs), outputs=list(outputs), signatories=list(signers), tx_id=TXID)
    si = C.spending_script_info(ref[0], ref[1], dat) if info is None else info
    return C.script_context(tx, red, si)


def row(name, inputs, outputs, red, dat, orig, signers=(), info=None, ref=(OWN_TX, 1)):
    return (name, ctx(inputs, outputs, red, dat, signers, info, ref), dat, red, orig, orig)


D = datum()
cases = [
    row("swap success", [OWN_IN], [PAID], SWAP, D, "accept"),
    row("swap double satisfaction", [OWN_IN, txin(X_TX, 0, txout(SCRIPT_ADDR, 10_000_000, dat=D))], [PAID], SWAP, D, "reject"),
    row("swap script input does not cover to_provide", [txin(OWN_TX, 1, txout(SCRIPT_ADDR, 10_000_000, dat=D))], [PAID], SWAP, D, "reject"),
    row("swap initiator not paid", [OWN_IN], [], SWAP, D, "reject"),
    row("swap initiator paid 999", [OWN_IN], [txout(INIT_ADDR, 2_000_000, [(TPOL, [(TNAME, 999)])])], SWAP, D, "reject"),
    row("swap proceeds split over two outputs", [OWN_IN], [txout(INIT_ADDR, 2_000_000, [(TPOL, [(TNAME, 600)])]), txout(INIT_ADDR, 2_000_000, [(TPOL, [(TNAME, 400)])])], SWAP, D, "accept"),
    row("swap proceeds to another address", [OWN_IN], [txout(C.ledger_address(OTHER), 2_000_000, [(TPOL, [(TNAME, 1_000)])])], SWAP, D, "reject"),
    row("swap proceeds to staked variant of initiator", [OWN_IN], [txout(INIT_ADDR_STAKED, 2_000_000, [(TPOL, [(TNAME, 1_000)])])], SWAP, D, "reject"),
    row("swap two identical outputs of 500", [OWN_IN], [txout(INIT_ADDR, 2_000_000, [(TPOL, [(TNAME, 500)])]), txout(INIT_ADDR, 2_000_000, [(TPOL, [(TNAME, 500)])])], SWAP, D, "accept"),
    row("swap script input holds more than to_provide", [txin(OWN_TX, 1, txout(SCRIPT_ADDR, 20_000_000, dat=D))], [PAID], SWAP, D, "accept"),
    row("swap to_provide token missing in script input", [OWN_IN], [PAID], SWAP, datum(provide=bundle((b"", [(b"", 15_000_000)]), (XPOL, [(b"nft", 1)]))), "reject"),
    row("swap to_provide token held by script input", [txin(OWN_TX, 1, txout(SCRIPT_ADDR, 15_000_000, [(XPOL, [(b"nft", 1)])], dat=D))], [PAID], SWAP, datum(provide=bundle((b"", [(b"", 15_000_000)]), (XPOL, [(b"nft", 1)]))), "accept"),
    row("swap extra input at key address", [OWN_IN, txin(X_TX, 0, txout(C.ledger_address(OTHER), 5_000_000))], [PAID], SWAP, D, "accept"),
    row("swap extra input at another script address", [OWN_IN, txin(X_TX, 0, txout(SCRIPT_ADDR2, 5_000_000, dat=D))], [PAID], SWAP, D, "accept"),
    row("cancel initiator signed", [OWN_IN], [], CANCEL, D, "accept", signers=[INIT]),
    row("cancel another key signed", [OWN_IN], [], CANCEL, D, "reject", signers=[OTHER]),
    row("cancel initiator at script credential", [OWN_IN], [], CANCEL, datum(addr=SCRIPT_INIT_ADDR), "reject", signers=[INIT]),
    row("cancel initiator with staking part", [OWN_IN], [], CANCEL, datum(addr=INIT_ADDR_STAKED), "accept", signers=[INIT]),
    row("redeemer constructor 2", [OWN_IN], [PAID], C.Constr(2, ()), D, "reject", signers=[INIT]),
    row("no datum", [OWN_IN], [PAID], SWAP, None, "reject", signers=[INIT]),
    row("minting purpose", [OWN_IN], [PAID], SWAP, D, "reject", info=C.minting_script_info(SH)),
    row("swap to_receive with zero quantity", [OWN_IN], [PAID], SWAP, datum(receive=bundle((TPOL, [(TNAME, 0)]))), "reject"),
    row("swap to_receive names not ascending", [OWN_IN], [txout(INIT_ADDR, 2_000_000, [(TPOL, [(b"b", 1), (b"a", 1)])])], SWAP, datum(receive=bundle((TPOL, [(b"b", 1), (b"a", 1)]))), "reject"),
    row("swap to_provide with empty token list", [OWN_IN], [PAID], SWAP, datum(provide=bundle((b"", [(b"", 15_000_000)]), (XPOL, []))), "reject"),
    row("swap own out-ref absent", [OWN_IN], [PAID], SWAP, D, "reject", ref=(X_TX, 9)),
    row("cancel pays nothing, bundles unread", [OWN_IN], [], CANCEL, D, "accept", signers=[INIT, OTHER]),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
