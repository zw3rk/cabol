# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-055-cardano-options
#   original: fallen-icarus/cardano-options @ b69127fd6db0bc48d49aa1f7ab278fc4095b68a8 : aiken/validators/cardano-options.ak
#   fetched blob sha: 97b37c5c542db1b5b0e7e782ec5bb536957db8d3 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 0b8be87670b2eb40b15b2ab7f2fae7c809502e82a193c4443239598e906867ab (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: options_script takes no params; the dropped subjects' params
# (proxy_hash etc.) belong to dropped subjects (CLG-19.3). Battery SRC = repo.
# WIRE SHAPE (verified row-by-row against the fetched original + unit header ABI record):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: ProposalDatum{proposal_beacon_policy_id, active_beacon_policy_id, ..} = Constr 0 [bytes28, bytes28, ..]
#     (cardano-options.ak:93-97; full arity per datums.ak:14-41, sibling cited via unit header:62-65 -- fed prefix disclosed)
#   redeemer: OptionsRedeemer = CloseOrUpdateProposal (0) | PurchaseContract(desired_terms_index) (1)
#     | ExecuteContract (2) | CloseExpiredContract (3) | UpdatePaymentAddress(new_address, deposit_increase) (4)
#     (unit header:67-75, citing redeemers.ak:4-20)
#   accept rules: writer approval + beacon execution per arm (cardano-options.ak:36-226)
# WIRE-DATUM: Constr 0 [bytes28, bytes28] (field-prefix stand-in, disclosed) @ cardano-options.ak:93-97
# WIRE-REDEEMER: Constr 0 [] | Constr 1 [int] | Constr 2 [] @ redeemers.ak:4-20
#   row 1: cardano-options.ak:36-81 (approved close/update: source ACCEPT; artifact REJECT: disclosed)
#   row 2: cardano-options.ak:83-109 (beacon-proper purchase: source ACCEPT; artifact REJECT: disclosed)
#   row 3: cardano-options.ak:36-81 (unapproved close: both REJECT)
#   row 4: cardano-options.ak purpose span (minting purpose: not options_script spending; both REJECT)
#!/usr/bin/env python3
"""Battery CU-055-cardano-options (RECORDED GAP).

Oracle: pinned aiken/validators/cardano-options.ak @ b69127fd (fetched
0b8be876... bytes). The five options_script legs gate closures, purchases,
executions, expiries and address updates on writer approval and beacon
executions (cardano-options.ak:36-226).

The repo artifact is whole-policy reject-all (CLG-17 rung b). Pilot
"missing" claims re-verified: input reads, mint reads and output reads
EXIST now, but no leg composes -- writer approval needs the spent input's
staking credential (no address-internals relation), cross-script
redeemer-map lookups need tx.redeemers keyed by Mint(policy)
(probe-cap-redeemer-map), tokens-present guards need value algebra over the
input value, and the withdrawals probe needs TxInfo field 6
(probe-cap-withdrawals). Datum field prefix fed as a disclosed stand-in
(datums.ak sibling not under a probed path).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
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
UNIT = "CU-055-cardano-options"
TAG = "cu055"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
DATUM = C.Constr(0, (C.b(bytes.fromhex("11" * 28)), C.b(bytes.fromhex("22" * 28))))
CLOSE_UPDATE = C.Constr(0, ())
PURCHASE = C.Constr(1, (C.i(3),))
EXECUTE = C.Constr(2, ())


WRITER = bytes.fromhex("aa" * 28)


def ctx(signers=(WRITER,), datum=DATUM, redeemer=CLOSE_UPDATE, purpose=None):
    info = C.tx_info(signatories=list(signers), tx_id=TXID)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("approved close/update (source ACCEPT; artifact REJECT: disclosed)", ctx(), DATUM, CLOSE_UPDATE, "accept", "reject"),  # cardano-options.ak:36-81
    ("beacon-proper purchase (source ACCEPT; artifact REJECT: disclosed)", ctx(redeemer=PURCHASE), DATUM, PURCHASE, "accept", "reject"),  # cardano-options.ak:83-109
    ("unapproved close (both REJECT)", ctx(signers=()), DATUM, CLOSE_UPDATE, "reject", "reject"),  # cardano-options.ak:36-81
    ("minting purpose (both REJECT)", ctx(purpose=MINT), DATUM, CLOSE_UPDATE, "reject", "reject"),  # cardano-options.ak purpose span
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
