# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-084-transaction-level-minting):
#   unit: CU-084-transaction-level-minting
#   original: Anastasia-Labs/aiken-design-patterns @ dab059406035ed30a9464211822b1e5520d21cfc : lib/aiken-design-patterns/tx-level-minter.ak
#   fetched blob sha: 4d2a22ea00b9b96c7232719daae9d561999e121e (origin: github; bytes fetched at the pinned commit)
#   source sha256: b586a84bf08958e6316f0e8b756d07d5ee4112c33bb65c8405f5b46544d371e2 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite): the library function takes
# mint_script_hash: PolicyId (tx-level-minter.ak:45). The battery instantiates
# a spending validator over validate_mint_minimal with MINT_HASH = 0x84*28;
# `:- param(mint_script_hash, bytes)` is bound from the sidecar (SUB-PARAM-1;
# deployment configuration, never a source literal)
# (CU-084-transaction-level-minting.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3 sweep pass 2:
# tx_mint_data + map_lookup/map_entry non-emptiness).
# WIRE SHAPE (verified row-by-row against the fetched original tx-level-minter.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: the helper takes no datum; the consumer's spent datum is unread (any Data or none)
#   @ tx-level-minter.ak:45;
#   redeemer: unread (the helper takes none) @ tx-level-minter.ak:45
# WIRE-DATUM: Constr(tags=0;arity=0) @ tx-level-minter.ak:45 | none @ tx-level-minter.ak:45
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ tx-level-minter.ak:45
#   row 1: tx-level-minter.ak:45-47 (one token of the policy minted: the token map is non-empty, both ACCEPT)
#   row 2: tx-level-minter.ak:45-47 (one token of the policy burnt: both ACCEPT)
#   row 3: tx-level-minter.ak:45-47 (several tokens and another policy alongside: both ACCEPT)
#   row 4: tx-level-minter.ak:45-47 (a unit datum on the spent input does not matter: both ACCEPT)
#   row 5: tx-level-minter.ak:45-47 (empty mint field: both REJECT)
#   row 6: tx-level-minter.ak:45-47 (only another policy is minted: both REJECT)
#   row 7: tx-level-minter.ak:45-47 (the policy key maps to an empty token dict: dict.is_empty, both REJECT)
#   row 8: tx-level-minter.ak:45-47 (a minting purpose is not a spending consumer: both REJECT)
#!/usr/bin/env python3
"""Battery CU-084 tx-level-minter (PARTIAL: validate_mint_minimal exact).

Oracle: pinned lib/aiken-design-patterns/tx-level-minter.ak @ dab05940,
validate_mint_minimal(mint_script_hash, mint) (:45-47) =
!(mint |> assets.tokens(h) |> dict.is_empty). The library's other
export, validate_mint (:24-40), needs positional redeemers access and a
callback and is not instantiated.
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
UNIT = "CU-084-transaction-level-minting"
TAG = "cu084"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

POLICY = bytes.fromhex("84" * 28)
OTHER = bytes.fromhex("85" * 28)
TXID = bytes.fromhex("ab" * 32)
R0 = C.Constr(0, ())


def mint(*entries):
    inner = {}
    for pol, tok, qty in entries:
        inner.setdefault(pol, []).append((tok, qty))
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))) for p, toks in inner.items()))


def ctx(mnt, datum=None):
    info = C.tx_info(mint=mnt, tx_id=bytes.fromhex("ee" * 32))
    return C.script_context(info, R0, C.spending_script_info(TXID, 0, datum))


rows = []


def R(cite, desc, name, data, dt, v):
    rows.append((cite, desc, name, data, dt, R0, v))


R("tx-level-minter.ak:45-47", "one token of the policy minted: the token map is non-empty, both ACCEPT",
  "mint one", ctx(mint((POLICY, b"t", 1))), None, "accept")
R("tx-level-minter.ak:45-47", "one token of the policy burnt: both ACCEPT",
  "burn one", ctx(mint((POLICY, b"t", -1))), None, "accept")
R("tx-level-minter.ak:45-47", "several tokens and another policy alongside: both ACCEPT",
  "mint several", ctx(mint((POLICY, b"a", 3), (POLICY, b"b", -2), (OTHER, b"z", 9))), None, "accept")
R("tx-level-minter.ak:45-47", "a unit datum on the spent input does not matter: both ACCEPT",
  "mint with datum", ctx(mint((POLICY, b"t", 1)), datum=R0), R0, "accept")
R("tx-level-minter.ak:45-47", "empty mint field: both REJECT",
  "empty mint", ctx(C.Map(())), None, "reject")
R("tx-level-minter.ak:45-47", "only another policy is minted: both REJECT",
  "other policy only", ctx(mint((OTHER, b"t", 1))), None, "reject")
R("tx-level-minter.ak:45-47", "the policy key maps to an empty token dict: dict.is_empty, both REJECT",
  "empty inner map", ctx(C.Map(((C.b(POLICY), C.Map(())),))), None, "reject")
R("tx-level-minter.ak:45-47", "a minting purpose is not a spending consumer: both REJECT",
  "minting purpose", C.script_context(C.tx_info(mint=mint((POLICY, b"t", 1)), tx_id=TXID), R0, C.minting_script_info(POLICY)), None, "reject")

cases = [(n, d, dt, rd, v, v) for (_c, _d, n, d, dt, rd, v) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
