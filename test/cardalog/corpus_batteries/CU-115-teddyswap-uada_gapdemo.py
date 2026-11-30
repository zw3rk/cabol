# PROVENANCE (lane 94 r34, mechanically checked):
#   unit: CU-115-teddyswap-uada
#   original: teddy-swap/uada-contracts @ b961f5e9b2516d8aff3956af0bdb610c6e33a5a8 : uada/onchain/uada.py
#   fetched blob sha: 1e45bde1e254db5c31fc34785308f51efe9fce0b (origin: github; bytes fetched at the pinned commit)
#   source sha256: 2045e5ea34cd48842308f7c4b1b4cd5a729a32d88f5ef0035a9ad2189ed8791a (== SOURCE.md cardalog pin and fetch manifest row)
#   sibling grounding: uada/onchain/util.py @ same commit (UAdaStakingPosition CONSTR_ID 1, policy_id + token_name)
# DEPLOYMENT: none (no parameters; auth NFT policy has no call site, CLG-19.3).
# GAP (RECORDED-GAP REJECT-ALL, r34 demote): the spending leg's only
# acceptance condition beyond the tag+datum gate is the
# withdrawal-invocation coupling (uada.py:155, :70-80) plus the
# unique-NFT-in-spent-input check (:159-162). The withdrawals map has no
# attested locked-surface relation and positional inputs reads are
# unexposed, so the missing check is inexpressible: the r29
# tag+datum-guarded clause (which accepted the no-withdrawal spends the
# source rejects) is replaced by clause absence. The module has no entry
# clause; the compiler's CLG-17(b) "no entry clauses" warning fires at
# both compile levels and every context rejects (LD-D1). Source-accepting
# contexts (withdrawal-invoked mint; supply-invariant and fee-conformant
# withdrawal; correctly coupled spending withdrawal) are disclosed
# under-accepts, not row-proven: full source acceptance couples
# withdrawals-map credential presence with NFT custody in indexed
# inputs, beyond certain construction with the ADA-only harness.
# WIRE SHAPE (verified row-by-row against the fetched original uada.py + util.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: UAdaStakingPosition(policy_id, token_name), CONSTR_ID 1 (util.py:36-45) | Nothing
#   redeemer: WithdrawUAdaStakingPosition{unique_nft_input_index} = Constr 1 [int] (uada.py:5-8) | ContractInteractionRedeemer = Constr 2 [int, int] (uada.py:11-15)
#   validator core (uada.py:138-160): spending + UAdaStakingPosition datum + Withdraw redeemer -> withdrawal invoked AND datum NFT present in indexed spent input; minting -> withdrawal invoked; rewarding + ContractInteraction -> supply invariant + reference-input auth + fees
# WIRE-DATUM: Constr(tags=1;arity=2) (UAdaStakingPosition) @ util.py:36-45 | Constr:0:0 (row 3 malformed datum) @ uada.py:149
# WIRE-REDEEMER: Constr(tags=1;arity=1) | Constr(tags=2;arity=2) @ uada.py:162-213
#   row 1: uada.py:138-160 (spending Withdraw, plain ADA context: both REJECT - source for lack of withdrawal, artifact fail-closed)
#   row 2: uada.py:213 (spending ContractInteraction combo invalid: both REJECT)
#   row 3: uada.py:149 (spending Withdraw, malformed datum Constr 0: both REJECT)
#   row 4: uada.py:162-213 (rewarding ContractInteraction, no ref inputs/fees: both REJECT)
#   row 5: uada.py:136-144 (minting Withdraw, withdrawal not invoked: both REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-115-teddyswap-uada (RECORDED GAP).

Oracle: pinned original uada/onchain/uada.py @ b961f5e (fetched 2045e5ea...
bytes) with UAdaStakingPosition from sibling uada/onchain/util.py (same
commit). The spending leg demands the staking-credential withdrawal AND
the datum NFT in the indexed spent input (uada.py:146-160); minting
demands the withdrawal (uada.py:136-144); rewarding demands the supply
invariant, reference-input auth and treasury fees (uada.py:162-213).

The artifact has no entry clause (r34 demote of the r29 tag+datum gate,
which over-accepted no-withdrawal spends): every row rejects on both
sides. Source-accepting contexts are disclosed under-accepts, not
row-proven. Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-115-teddyswap-uada"
TAG = "cu115"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

CS = bytes.fromhex("4a" * 28)
TN = b"uADA"
TXID = bytes.fromhex("aa" * 32)

DAT = C.Constr(1, (C.b(CS), C.b(TN)))
WITHDRAW = C.Constr(1, (C.i(0),))
INTERACT = C.Constr(2, (C.i(0), C.i(1)))
MINT = C.minting_script_info(bytes([5]) * 28)
REWARD = C.rewarding_script_info(bytes.fromhex("4b" * 28))


def ctx(redeemer, datum_obj=DAT, purpose=None, signers=()):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, bytes.fromhex("4c" * 28), 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


cases = [
    ("spend withdraw plain context (source REJECT no-withdrawal; artifact REJECT fail-closed)", ctx(WITHDRAW), DAT, WITHDRAW, "reject", "reject"),  # uada.py:138-160
    ("spend interaction combo (source REJECT invalid)", ctx(INTERACT), DAT, INTERACT, "reject", "reject"),  # uada.py:213
    ("spend withdraw bad datum (source REJECT)", ctx(WITHDRAW, datum_obj=C.Constr(0, ())), C.Constr(0, ()), WITHDRAW, "reject", "reject"),  # uada.py:149
    ("rewarding interaction no ref inputs (source REJECT)", ctx(INTERACT, purpose=REWARD), DAT, INTERACT, "reject", "reject"),  # uada.py:162-213
    ("minting withdraw no withdrawal (source REJECT)", ctx(WITHDRAW, purpose=MINT), DAT, WITHDRAW, "reject", "reject"),  # uada.py:136-144
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
