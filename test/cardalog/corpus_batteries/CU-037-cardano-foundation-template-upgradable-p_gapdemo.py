# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-037-cardano-foundation-template-upgradable-p
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : upgradable-proxy/onchain/aiken/validators/proxy.ak
#   fetched blob sha: fbf52b01a7ba9bd62160808d24aeba30ecd99490 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5e48a45e893c52eb60b3981f3cbc75f3089615aad415b17c6095a085e6b3771a (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the source is parameterised over utxo_ref: OutputReference
# (proxy.ak:37). It feeds only gapped checks and has no locked call site;
# no value fabricated (CU-019 disposition). Battery SRC = batch copy
# (rewrite-CU-037-...clog, reported): UPDATE fail-closed port (datum owner
# key, sha3_256, concat, reference inputs, withdrawals all gapped).
# WIRE SHAPE (verified row-by-row against the fetched original proxy.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: ProxyDatum{script_pointer: ScriptHash, script_owner: VKH} = Constr 0 [bytes28, bytes28] (proxy.ak:22-35)
#   spent datum: Option<Data>, ignored (proxy.ak spend: _datum, ignored)
#   redeemer: ProxySpendRedeemer{SPEND, UPDATE} = Constr 0/1 [] (proxy.ak:22-35)
#   accept rules: UPDATE (proxy.ak:195-216 + rotation 231-234), SPEND (proxy.ak: SPEND arm: non-state + pointed withdrawal)
# WIRE-DATUM: Constr 0 [bytes28, bytes28] @ proxy.ak:22-35
# WIRE-REDEEMER: Constr 0 [] | Constr 1 [] @ proxy.ak:22-35
#   row 1: proxy.ak:195-216 (owner-signed update, owner unchanged: source ACCEPT; artifact REJECT: disclosed)
#   row 2: proxy.ak SPEND arm (non-state spend with pointed withdrawal: source ACCEPT; artifact REJECT: disclosed)
#   row 3: proxy.ak else (minting purpose: source fail; artifact REJECT)
#!/usr/bin/env python3
"""Battery CU-037-cardano-foundation-template-upgradable-p (RECORDED GAP).

Oracle: pinned upgradable-proxy validators/proxy.ak @ cbc86fc5 (fetched
5e48a45e... bytes). UPDATE rotates the logic pointer/owner on the state
UTxO (proxy.ak:195-216, rotation opt-in 231-234); SPEND withdraws a regular
non-state UTxO while invoking the pointed logic's withdrawal; anything else
fails.

The batch rewrite is a fail-closed port (owner key, sha3_256 preimage,
reference-input scan, withdrawals all gapped with probes). All
source-accept rows are DISCLOSED.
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
UNIT = "CU-037-cardano-foundation-template-upgradable-p"
TAG = "cu037"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

POINTER = bytes.fromhex("11" * 28)
OWNER = bytes.fromhex("22" * 28)
TXID = bytes.fromhex("aa" * 32)
DATUM = C.Constr(0, (C.b(POINTER), C.b(OWNER)))
SPEND = C.Constr(0, ())
UPDATE = C.Constr(1, ())


def ctx(signers, datum=DATUM, redeemer=UPDATE, purpose=None):
    info = C.tx_info(signatories=list(signers), tx_id=TXID)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("owner-signed update same owner (source ACCEPT; artifact REJECT: disclosed)", ctx([OWNER]), DATUM, UPDATE, "accept", "reject"),  # proxy.ak:195-216,231-234
    ("non-state spend with withdrawal (source ACCEPT; artifact REJECT: disclosed)", ctx([], redeemer=SPEND), DATUM, SPEND, "accept", "reject"),  # proxy.ak SPEND arm
    ("minting purpose (both REJECT)", ctx([OWNER], purpose=MINT), DATUM, UPDATE, "reject", "reject"),  # proxy.ak else
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
