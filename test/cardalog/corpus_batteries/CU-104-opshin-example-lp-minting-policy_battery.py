# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-104-opshin-example-lp-minting-policy):
#   unit: CU-104-opshin-example-lp-minting-policy
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/lp_minting_policy.py
#   fetched blob sha: 7dd2b790fea3f36b439083aa04f6c66f4cddbd76 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5747b066be8cfa3b2fa7a42c8ec689a7da60a3130edfa48bf79c2d68559d972d (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3d-3 sweep): the source validator is parameterised over
# pool_nft_cs: PolicyId (lp_minting_policy.py:20-21). `:- param(pool_nft_cs, bytes)`
# is bound from this sidecar (SUB-PARAM-1; deployment configuration, never source
# literals); the battery instantiates POOL = aa*28.
# (CU-104-opshin-example-lp-minting-policy.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: tx_mint/5 name fold,
# strict-subscript scan via nested tx_input/3 zero counts).
# WIRE SHAPE (verified row-by-row against the fetched original lp_minting_policy.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (a minting policy has no datum; lp_minting_policy.py:20-21)
#   redeemer: none (the source takes the parameter and the context only, :20-21)
# WIRE-DATUM: none @ lp_minting_policy.py:20-21
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ lp_minting_policy.py:20-21
#   row 1: lp_minting_policy.py:29-31 (single name backed by the first input: both ACCEPT)
#   row 2: lp_minting_policy.py:30-31 (two names, one input holds both NFTs: both ACCEPT)
#   row 3: lp_minting_policy.py:14-17 (two names, two inputs, second name backed later (qty 2 then 1): both ACCEPT)
#   row 4: lp_minting_policy.py:8 (two names split across inputs (earlier input lacks the second name): both REJECT)
#   row 5: lp_minting_policy.py:8,17 (quantity two only (scan ends unbacked): both REJECT)
#   row 6: lp_minting_policy.py:8 (ADA-only input before the NFT input: both REJECT)
#   row 7: lp_minting_policy.py:15-16 (NFT input first, ADA-only input after: both ACCEPT)
#   row 8: lp_minting_policy.py:17 (no inputs: both REJECT)
#   row 9: lp_minting_policy.py:8 (input holds the pool policy but another name: both REJECT)
#   row 10: lp_minting_policy.py:8 (input holds the name under a foreign policy: both REJECT)
#   row 11: lp_minting_policy.py:29-31 (burn of a backed name (quantity never read): both ACCEPT)
#   row 12: lp_minting_policy.py:29 (foreign mint entry ignored: both ACCEPT)
#   row 13: lp_minting_policy.py:30-31 (second minted name unbacked: both REJECT)
#   row 14: lp_minting_policy.py:31 (pool NFT only in a reference input: both REJECT)
#   row 15: lp_minting_policy.py:29 (mint has no entry under the own policy: both REJECT)
#   row 16: lp_minting_policy.py:29 (empty mint: both REJECT)
#   row 17: lp_minting_policy.py:30 (empty token map under the own policy accepts vacuously: both ACCEPT)
#   row 18: lp_minting_policy.py:8 (earlier input holds only another pool name: both REJECT)
#   row 19: lp_minting_policy.py:24-27 (spending purpose: both REJECT)
#   row 20: lp_minting_policy.py:24-27 (rewarding purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-104 OpShin LP minting policy (FAITHFUL).

Oracle: pinned lp_minting_policy.py @ 870817746f. Every name minted under
the own policy must be backed by an input holding exactly one pool NFT of
that name; the input scan is strict (a missing policy/name entry raises)
and stops at the first match. Dual-verdict rows:
(name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-104-opshin-example-lp-minting-policy"
TAG = "cu104"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

POOL = bytes.fromhex("aa" * 28)
OTHER = bytes.fromhex("bb" * 28)
OWN = bytes.fromhex("11" * 28)
FOREIGN = bytes.fromhex("22" * 28)
LP1, LP2, LP3 = b"lp-one", b"lp-two", b"lp-three"
TXID = bytes.fromhex("cd" * 32)
SCRIPT_REDEEMER = C.Constr(0, ())


def value(lovelace, assets=()):
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def txin(idx, assets=(), pkh=bytes(28)):
    out = C.Constr(0, (C.ledger_address(pkh), value(2_000_000, assets),
                       C.Constr(0, ()), C.nothing()))
    return C.Constr(0, (C.tx_out_ref(TXID, idx), out))


def mint_of(*entries):
    """entries: (policy, [(name, qty), ...])."""
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks)))
                       for p, toks in entries))


def ctx(inputs, mint, refs=(), info=None):
    ti = C.tx_info(inputs=list(inputs), reference_inputs=list(refs), mint=mint, tx_id=TXID)
    return C.script_context(ti, SCRIPT_REDEEMER, info or C.minting_script_info(OWN))


M1 = mint_of((OWN, [(LP1, 1)]))
M12 = mint_of((OWN, [(LP1, 1), (LP2, 1)]))
NFT1 = txin(0, [(POOL, LP1, 1)])
NFT12 = txin(0, [(POOL, LP1, 1), (POOL, LP2, 1)])
ADA = txin(5)

cases = [
    ("single name backed by the first input", ctx([NFT1], M1), None, SCRIPT_REDEEMER, "accept", "accept"),  # lp_minting_policy.py:29-31
    ("two names, one input holds both NFTs", ctx([NFT12], M12), None, SCRIPT_REDEEMER, "accept", "accept"),  # lp_minting_policy.py:30-31
    ("two names, two inputs, second name backed later (qty 2 then 1)", ctx([txin(0, [(POOL, LP1, 1), (POOL, LP2, 2)]), txin(1, [(POOL, LP1, 1), (POOL, LP2, 1)])], M12), None, SCRIPT_REDEEMER, "accept", "accept"),  # lp_minting_policy.py:14-17
    ("two names split across inputs (earlier input lacks the second name)", ctx([txin(0, [(POOL, LP1, 1)]), txin(1, [(POOL, LP2, 1)])], M12), None, SCRIPT_REDEEMER, "reject", "reject"),  # lp_minting_policy.py:8
    ("quantity two only (scan ends unbacked)", ctx([txin(0, [(POOL, LP1, 2)])], M1), None, SCRIPT_REDEEMER, "reject", "reject"),  # lp_minting_policy.py:8,17
    ("ADA-only input before the NFT input", ctx([ADA, NFT1], M1), None, SCRIPT_REDEEMER, "reject", "reject"),  # lp_minting_policy.py:8
    ("NFT input first, ADA-only input after", ctx([NFT1, ADA], M1), None, SCRIPT_REDEEMER, "accept", "accept"),  # lp_minting_policy.py:15-16
    ("no inputs", ctx([], M1), None, SCRIPT_REDEEMER, "reject", "reject"),  # lp_minting_policy.py:17
    ("input holds the pool policy but another name", ctx([txin(0, [(POOL, LP2, 1)])], M1), None, SCRIPT_REDEEMER, "reject", "reject"),  # lp_minting_policy.py:8
    ("input holds the name under a foreign policy", ctx([txin(0, [(OTHER, LP1, 1)])], M1), None, SCRIPT_REDEEMER, "reject", "reject"),  # lp_minting_policy.py:8
    ("burn of a backed name (quantity never read)", ctx([NFT1], mint_of((OWN, [(LP1, -1)]))), None, SCRIPT_REDEEMER, "accept", "accept"),  # lp_minting_policy.py:29-31
    ("foreign mint entry ignored", ctx([NFT1], mint_of((FOREIGN, [(LP3, 1)]), (OWN, [(LP1, 1)]))), None, SCRIPT_REDEEMER, "accept", "accept"),  # lp_minting_policy.py:29
    ("second minted name unbacked", ctx([NFT1], M12), None, SCRIPT_REDEEMER, "reject", "reject"),  # lp_minting_policy.py:30-31
    ("pool NFT only in a reference input", ctx([ADA], M1, refs=[NFT1]), None, SCRIPT_REDEEMER, "reject", "reject"),  # lp_minting_policy.py:31
    ("mint has no entry under the own policy", ctx([NFT1], mint_of((FOREIGN, [(LP1, 1)]))), None, SCRIPT_REDEEMER, "reject", "reject"),  # lp_minting_policy.py:29
    ("empty mint", ctx([NFT1], C.Map(())), None, SCRIPT_REDEEMER, "reject", "reject"),  # lp_minting_policy.py:29
    ("empty token map under the own policy accepts vacuously", ctx([ADA], mint_of((OWN, []))), None, SCRIPT_REDEEMER, "accept", "accept"),  # lp_minting_policy.py:30
    ("earlier input holds only another pool name", ctx([txin(0, [(POOL, LP3, 1)]), NFT1], M1), None, SCRIPT_REDEEMER, "reject", "reject"),  # lp_minting_policy.py:8
    ("spending purpose", ctx([NFT1], M1, info=C.spending_script_info(TXID, 0, None)), None, SCRIPT_REDEEMER, "reject", "reject"),  # lp_minting_policy.py:24-27
    ("rewarding purpose", ctx([NFT1], M1, info=C.rewarding_script_info()), None, SCRIPT_REDEEMER, "reject", "reject"),  # lp_minting_policy.py:24-27
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
