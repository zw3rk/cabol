# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-081-cardano-ctf-aiken-challenges
#   original: Invariant-0/cardano-ctf @ 43de1e4186674f10563f30b29cc2bc1f743cf30d : bank_10_transfer/validators/bank.ak
#   fetched blob sha: 7bb3dfc0b52437db5cd082b53c464b0969edc91c (origin: github; bytes fetched at the pinned commit)
#   source sha256: 682a8305b27be887940bf44fc5f36f1623ffb4f92858f0d4af433ac0938dea76 (== SOURCE.md cardalog pin and fetch manifest row)
#   sibling grounding: bank_10_transfer/lib/types.ak + lib/utils.ak @ same commit (ConfigDatum Constr 0 [bank, account]; AccountDatum Constr 0 [balance, owner]; CONFIG exactly-1 rule, utils.ak:12-26)
# DEPLOYMENT: none carried (config_policy_id has no locked construct and no call site; the battery enrolls concrete hashes P/H_S/H_A as the deployment would).
# NO SOURCE COPY: the repo artifact already checks and compiles (default and
# -O1) to a reject-all validator (no entry clauses). There is nothing to
# rewrite with: the config scan rides reference inputs, the exactly-one
# scans ride script-credential input/output discovery, and the balance
# equations ride value folds - none attested on the locked surface.
# WIRE SHAPE (verified row-by-row against the fetched original bank.ak + lib):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<Data>, IGNORED by the source (bank.ak:16)
#   redeemer: Void, IGNORED (bank.ak:17)
#   validator core: config decode from the CONFIG-token reference input (bank.ak:23-24, utils.ak:12-26); own-input re-find + Script expect (:25-27); exactly-one bank in/out (:29-35); account in/out scans (:40-58); single-input arm: no mint, "A" on in/out, out.balance == in.balance + fund_difference (:110-135)
# WIRE-DATUM: none @ bank.ak:16
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ bank.ak:17
#   (Void fed as unit)
#   row 1: bank.ak:110-135 (fully-valid single-input deposit: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 2: bank.ak:23-24 (no reference inputs: no config: both REJECT)
#   row 3: bank.ak:164-166 (else arm, minting purpose: both REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-081-cardano-ctf-aiken-challenges (RECORDED GAP).

Oracle: pinned original bank_10_transfer/validators/bank.ak @ 43de1e4
(fetched 682a8305... bytes) with lib/types.ak + lib/utils.ak. Row 1 is a
fully-valid single-input deposit the source accepts: CONFIG-token reference
input with inline ConfigDatum, own bank input re-found by reference, exactly
one bank in/out at the bank script credential, one account in/out carrying
the "A" token with out.balance (7M) == in.balance (5M) + fund_difference
(+2M), empty mint. The artifact rejects it (no entry clauses).

The locked surface has no reference-input read, no script-credential
input/output discovery, and no value fold - re-verified this lane
(CAP-REFERENCE-INPUT, CAP-OUTPUT-COUNT, CAP-FOLD probes refuse). No rewrite
with existing features exists.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import os as _os
import sys
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-081-cardano-ctf-aiken-challenges"
TAG = "cu081"
SRC = os.path.join(REPO, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

P = bytes.fromhex("70" * 28)
H_S = bytes.fromhex("71" * 28)
H_A = bytes.fromhex("72" * 28)
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
TXID3 = bytes.fromhex("cc" * 32)
UNIT_DATA = C.Constr(0, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def script_addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def token_value(lovelace, policy, name, qty):
    return C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),))),
                  (C.b(policy), C.Map(((C.b(name), C.i(qty)),)))))


def txout(addr, value, datum=None):
    d = C.Constr(0, ()) if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (addr, value, d, C.nothing()))


def txin(tx_id, idx, addr, value, datum=None):
    return C.Constr(0, (C.tx_out_ref(tx_id, idx), txout(addr, value, datum)))


CONFIG_DAT = C.Constr(0, (C.b(H_S), C.b(H_A)))
ACC_IN_DAT = C.Constr(0, (C.i(5_000_000), C.b(bytes.fromhex("73" * 28))))
ACC_OUT_DAT = C.Constr(0, (C.i(7_000_000), C.b(bytes.fromhex("73" * 28))))

REF_IN = txin(TXID3, 0, C.ledger_address(bytes.fromhex("74" * 28)),
              token_value(2_000_000, P, b"CONFIG", 1), datum=CONFIG_DAT)
BANK_IN = txin(TXID, 0, script_addr(H_S), C.ada_value(10_000_000))
ACC_IN = txin(TXID2, 0, script_addr(H_A),
              token_value(5_000_000, H_A, b"A", 1), datum=ACC_IN_DAT)
BANK_OUT = txout(script_addr(H_S), C.ada_value(12_000_000))
ACC_OUT = txout(script_addr(H_A),
                token_value(7_000_000, H_A, b"A", 1), datum=ACC_OUT_DAT)


def ctx(inputs, outputs, ref_inputs, purpose=None):
    info = C.tx_info(inputs=inputs, outputs=outputs,
                     reference_inputs=ref_inputs)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, None)
    return C.script_context(info, UNIT_DATA, si)


cases = [
    ("valid single-input deposit (source ACCEPT; artifact REJECTS: recorded gap)", ctx([BANK_IN, ACC_IN], [BANK_OUT, ACC_OUT], [REF_IN]), None, UNIT_DATA, "accept", "reject"),  # bank.ak:110-135
    ("no reference inputs (source REJECT no-config)", ctx([BANK_IN, ACC_IN], [BANK_OUT, ACC_OUT], []), None, UNIT_DATA, "reject", "reject"),  # bank.ak:23-24
    ("minting purpose (source REJECT else-fail)", ctx([BANK_IN, ACC_IN], [BANK_OUT, ACC_OUT], [REF_IN], purpose=MINT), None, UNIT_DATA, "reject", "reject"),  # bank.ak:164-166
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
