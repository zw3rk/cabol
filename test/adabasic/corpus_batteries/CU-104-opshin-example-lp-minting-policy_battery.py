# PROVENANCE (lane 99 r33, mechanically checked):
#   unit: CU-104-opshin-example-lp-minting-policy
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/lp_minting_policy.py
#   fetched blob sha: 7dd2b790fea3f36b439083aa04f6c66f4cddbd76 (origin: github; == ledger original.blob_sha)
#   source sha256: 5747b066be8cfa3b2fa7a42c8ec689a7da60a3130edfa48bf79c2d68559d972d (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against lp_minting_policy.py; one cite per battery row):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (minting policy, no datum; lp_minting_policy.py:20-31)
#   redeemer: none (the validator takes only the pool parameter and the context and never reads a redeemer, lp_minting_policy.py:20; any shape is admitted on both sides)
# WIRE-DATUM: none @ lp_minting_policy.py:20-31
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ lp_minting_policy.py:20
#   row 1: lp_minting_policy.py:30-31
#   row 2: lp_minting_policy.py:30-31
#   row 3: lp_minting_policy.py:14-17
#   row 4: lp_minting_policy.py:14-17
#   row 5: lp_minting_policy.py:29-31
#   row 6: lp_minting_policy.py:29
#   row 7: lp_minting_policy.py:15-16
#   row 8: lp_minting_policy.py:8
#   row 9: lp_minting_policy.py:8
#   row 10: lp_minting_policy.py:5-17
#   row 11: lp_minting_policy.py:30-31
#   row 12: lp_minting_policy.py:14-16
#   row 13: lp_minting_policy.py:29
#   row 14: lp_minting_policy.py:29
#   row 15: lp_minting_policy.py:11-17
#   row 16: lp_minting_policy.py:27
#!/usr/bin/env python3
"""Battery CU-104 LP minting policy (Wave 3d-2 open-world re-expression, FAITHFUL).

Oracle: pinned examples/smart_contracts/lp_minting_policy.py @ 87081774.
has_nft (lp_minting_policy.py:5-8) is the positional double subscript
value[pool_nft_cs][pool_nft_tn] == 1 (a missing key raises); the scan
spends_pool_nft (:11-17) returns True at the first backing input and
records a missing-key probe as a failure. The validator (:20-31) pins the
pool NFT policy as its sole parameter, takes the own symbol from the
Minting purpose (other purposes fail like assert False, :27), and asserts
the scan for every minted name under the own symbol (:29-31); a missing
own symbol raises (:29). Minted quantities are never read.

The artifact (open-world AdaBasic MINTING validator) renders the scan as
the SpendsPoolNft helper (Backed skips unprobed later inputs, Missed
records the missing-key raise) and the per-name loop over the own-policy
mint entries, requiring at least one such entry. The redeemer is not read.

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict and the ARTIFACT's documented verdict; the harness asserts the
artifact behaves as documented at default and -O1.
"""
import json as _json
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-104-opshin-example-lp-minting-policy"
TAG = "cu104"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
TXID = bytes.fromhex("cc" * 32)
POL = bytes([0x05]) * 28
FOREIGN = bytes([0x06]) * 28
POOLNFT = bytes([0x07]) * 28
WALLET = bytes.fromhex("11" * 28)
A = b"lpA"
BNAME = b"lpB"
OTHER = b"other"
R0 = C.Constr(0, ())
MINT_SI = C.minting_script_info(POL)


def in_value(lovelace, holdings=()):
    pairs = [(C.b(b""), C.Map((((C.b(b""), C.i(lovelace))),)))]
    by_policy = {}
    for pol, tok, q in holdings:
        by_policy.setdefault(pol, []).append((tok, q))
    for pol, toks in by_policy.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def txout(pkh, lovelace, holdings=()):
    return C.Constr(0, (C.ledger_address(pkh), in_value(lovelace, holdings),
                        C.Constr(0, ()), C.nothing()))


def txin(txid, idx, pkh, lovelace, holdings=()):
    return C.Constr(0, (C.tx_out_ref(txid, idx), txout(pkh, lovelace, holdings)))


def mint_of(*entries):
    by_policy = {}
    for pol, tok, qty in entries:
        by_policy.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks)))
             for pol, toks in by_policy.items()]
    return C.Map(tuple(pairs))


def mctx(mint, inputs, redeemer=R0, purpose=None):
    info = C.tx_info(inputs=list(inputs), mint=mint)
    si = purpose if purpose is not None else MINT_SI
    return C.script_context(info, redeemer, si)


_sidecar = os.path.join(ART, "cu104.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"PoolNft": POOLNFT.hex()}, _f)

I1 = lambda h, lov=5_000_000: txin(TXID, 0, WALLET, lov, h)
cases = [
    ("acc-single-name-backed", mctx(mint_of((POL, A, 1)), [I1([(POOLNFT, A, 1)])]), None, R0, "accept", "accept"),  # lp_minting_policy.py:30-31 backed name passes
    ("acc-two-names-one-input", mctx(mint_of((POL, A, 1), (POL, BNAME, 1)), [I1([(POOLNFT, A, 1), (POOLNFT, BNAME, 1)])]), None, R0, "accept", "accept"),  # lp_minting_policy.py:30-31 one input backs both names
    ("acc-two-names-two-inputs", mctx(mint_of((POL, A, 1), (POL, BNAME, 1)), [I1([(POOLNFT, A, 1), (POOLNFT, BNAME, 2)]), txin(TXID, 1, WALLET, 5_000_000, [(POOLNFT, BNAME, 1)])]), None, R0, "accept", "accept"),  # lp_minting_policy.py:14-17 B skipped at qty 2, backed by the second input
    ("acc-qty-two-then-backed", mctx(mint_of((POL, A, 2)), [I1([(POOLNFT, A, 2)]), txin(TXID, 1, WALLET, 5_000_000, [(POOLNFT, A, 1)])]), None, R0, "accept", "accept"),  # lp_minting_policy.py:14-17 has_nft False at qty 2, scan continues
    ("acc-burn-name-backed", mctx(mint_of((POL, A, -1)), [I1([(POOLNFT, A, 1)])]), None, R0, "accept", "accept"),  # lp_minting_policy.py:29-31 quantities never read, only names
    ("acc-foreign-mint-ignored", mctx(mint_of((POL, A, 1), (FOREIGN, OTHER, 5)), [I1([(POOLNFT, A, 1)])]), None, R0, "accept", "accept"),  # lp_minting_policy.py:29 only own-symbol names iterated
    ("acc-later-input-not-probed", mctx(mint_of((POL, A, 1)), [I1([(POOLNFT, A, 1)]), txin(TXID, 1, WALLET, 1_000_000)]), None, R0, "accept", "accept"),  # lp_minting_policy.py:15-16 match ends the scan, ada-only tail never probed
    ("rej-no-nft-input", mctx(mint_of((POL, A, 1)), [I1([])]), None, R0, "reject", "reject"),  # lp_minting_policy.py:8 missing pool policy raises
    ("rej-nft-wrong-name", mctx(mint_of((POL, A, 1)), [I1([(POOLNFT, OTHER, 1)])]), None, R0, "reject", "reject"),  # lp_minting_policy.py:8 missing name raises
    ("rej-nft-qty-two-only", mctx(mint_of((POL, A, 1)), [I1([(POOLNFT, A, 2)])]), None, R0, "reject", "reject"),  # lp_minting_policy.py:5-17 has_nft False everywhere
    ("rej-second-name-unbacked", mctx(mint_of((POL, A, 1), (POL, BNAME, 1)), [I1([(POOLNFT, A, 1)])]), None, R0, "reject", "reject"),  # lp_minting_policy.py:30-31 per-name assert fails on B
    ("rej-ada-input-before-nft", mctx(mint_of((POL, A, 1)), [I1([]), txin(TXID, 1, WALLET, 5_000_000, [(POOLNFT, A, 1)])]), None, R0, "reject", "reject"),  # lp_minting_policy.py:14-16 first probe raises before the backing input
    ("rej-empty-mint", mctx(C.empty_map(), [I1([(POOLNFT, A, 1)])]), None, R0, "reject", "reject"),  # lp_minting_policy.py:29 missing own symbol raises
    ("rej-only-foreign-mint", mctx(mint_of((FOREIGN, OTHER, 1)), [I1([(POOLNFT, A, 1)])]), None, R0, "reject", "reject"),  # lp_minting_policy.py:29 no own-symbol key
    ("rej-no-inputs", mctx(mint_of((POL, A, 1)), []), None, R0, "reject", "reject"),  # lp_minting_policy.py:11-17 empty scan returns False
    ("rej-spending-purpose", mctx(mint_of((POL, A, 1)), [I1([(POOLNFT, A, 1)])], purpose=C.spending_script_info(TXID, 0, None)), None, R0, "reject", "reject"),  # lp_minting_policy.py:27 assert False on other purposes
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
