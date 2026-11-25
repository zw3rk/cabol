# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-201-nft-mint
#   original: lley154/helios-examples @ 186166e1a8dff66b1ddc6a064bc28f322e57150d : nft/contracts/nft.hl
#   fetched blob sha: dc8d0ee250af6a911e4afff6c501702c639532b4 (origin: github; bytes fetched at the pinned commit)
#   source sha256: aeb154b9982fb039278f2771b615adf38d2352deb5840d0f85385769ffa110e3 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (one-shot NFT policy: no parameters; TX_ID = #abc123 and TX_IDX = 0
# are source constants, nft.hl:7-10).
# SOURCE COPY: batch copy rewrite-CU-201-nft-mint.clog (repo artifact with the mint leg
# rewritten onto the now-locked minting_script/1 + tx_info_mint/2 + mint_policy_id/1 +
# mints_exactly_one/2 + tx_mint_asset/3: the pilot "no tx mint field / no MintingScript
# constructor" claims are FALSE as stated - rewritten, not gapped. The input leg stays a
# recorded gap: TX_ID is the 3-byte #abc123 and tx_out_id slots take only 64-hex literals
# (ADDENDUM 12(8), CLOG-E3014), so the authority constant is unspellable). The repo copy
# checks and compiles to an accept-all shell; the batch copy checks and compiles default
# and -O1.
# WIRE SHAPE (verified row-by-row against the fetched original nft.hl):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (a minting policy receives no spent datum; no datum is declared, nft.hl:13)
#   redeemer: Init = Constr 0 [] (nft.hl:3-5, single-constructor enum, ignored by main :13 `_`)
#   validator core: tx.minted == Value((mph, ""), 1) AND tx.inputs.any(input.output_id == TX_ID#0)
#   (nft.hl:15-28); TX_ID = #abc123, TX_IDX = 0 (:7-10); TN = "" (:11)
# WIRE-DATUM: none @ nft.hl:13
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ nft.hl:3-5
#   row 1: nft.hl:15-28 (exact one-unit mint plus authority input: both ACCEPT)
#   row 2: nft.hl:15-23 (quantity two: both REJECT)
#   row 3: nft.hl:15-23 (wrong token name: both REJECT)
#   row 4: nft.hl:24-27 (authority input missing: source REJECTS, artifact ACCEPTS: disclosed)
#   row 5: nft.hl:15-23 (foreign-policy extra mint: source REJECTS whole-Value equality, artifact ACCEPTS: disclosed)
#   row 6: nft.hl:15-23 (empty mint: both REJECT)
#   row 7: nft.hl:15-23 (own policy absent: both REJECT)
#   row 8: nft.hl (spending purpose: not this minting policy: both REJECT)
#!/usr/bin/env python3
"""Battery CU-201-nft-mint (PARTIAL: dropped input leg + foreign-mint disclosed).

Oracle: pinned original nft/contracts/nft.hl @ 186166e (fetched aeb154b9...
bytes, blob dc8d0ee2...). The policy accepts iff the mint is exactly
Value((own policy hash, ""), 1) (nft.hl:15-23) AND some input spends the
fixed outref TX_ID#0 with TX_ID = #abc123, TX_IDX = 0 (:7-10, :24-27).

The r29 rewrite spells the mint leg on the now-locked surface: the
minting head binds the running policy and the clause pins the own entry
to exactly the empty-named token with quantity one. Rows 1-3 and 6-8
match the original exactly on original-shaped data. Rows 4-5 are
DISCLOSED accept-more differences: the input leg is dropped (the 3-byte
authority constant is unspellable under the r28 64-hex tx_out_id rule),
and foreign-policy mint entries ride past mints_exactly_one (G8
"other policies skipped") while the source's whole-Value equality
rejects them.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-201-nft-mint"
TAG = "cu201"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

POLICY = bytes.fromhex("05" * 28)
FOREIGN = bytes.fromhex("06" * 28)
AUTH_TX = bytes.fromhex("abc123")
TXID = bytes.fromhex("aa" * 32)
H = bytes.fromhex("11" * 28)
INIT = C.Constr(0, ())
SPEND = C.spending_script_info(TXID, 0, None)


def mint1(policy, name, qty):
    return C.Map(((C.b(policy), C.Map(((C.b(name), C.i(qty)),))),))


def ctx(mint, inputs, purpose=None):
    info = C.tx_info(inputs=list(inputs), mint=mint)
    si = purpose if purpose is not None else C.minting_script_info(POLICY)
    return C.script_context(info, INIT, si)


AUTH_IN = [C.tx_in(AUTH_TX, 0, H, 5_000_000)]
OTHER_IN = [C.tx_in(TXID, 0, H, 5_000_000)]

cases = [
    ("exact one-unit mint plus authority input (source ACCEPT)", ctx(mint1(POLICY, b"", 1), AUTH_IN), None, INIT, "accept", "accept"),  # nft.hl:15-28
    ("quantity two (source REJECT)", ctx(mint1(POLICY, b"", 2), AUTH_IN), None, INIT, "reject", "reject"),  # nft.hl:15-23
    ("wrong token name (source REJECT)", ctx(mint1(POLICY, b"A", 1), AUTH_IN), None, INIT, "reject", "reject"),  # nft.hl:15-23
    ("authority input missing (source REJECT; artifact ACCEPT: disclosed)", ctx(mint1(POLICY, b"", 1), OTHER_IN), None, INIT, "reject", "accept"),  # nft.hl:24-27
    ("foreign-policy extra mint (source REJECT; artifact ACCEPT: disclosed)", ctx(C.Map(((C.b(POLICY), C.Map(((C.b(b""), C.i(1)),))), (C.b(FOREIGN), C.Map(((C.b(b""), C.i(1)),))))), AUTH_IN), None, INIT, "reject", "accept"),  # nft.hl:15-23
    ("empty mint (source REJECT)", ctx(C.empty_map(), AUTH_IN), None, INIT, "reject", "reject"),  # nft.hl:15-23
    ("own policy absent (source REJECT)", ctx(mint1(FOREIGN, b"", 1), AUTH_IN), None, INIT, "reject", "reject"),  # nft.hl:15-23
    ("spending purpose (source REJECT not-minting; artifact REJECT)", ctx(mint1(POLICY, b"", 1), AUTH_IN, purpose=SPEND), None, INIT, "reject", "reject"),  # nft.hl
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
