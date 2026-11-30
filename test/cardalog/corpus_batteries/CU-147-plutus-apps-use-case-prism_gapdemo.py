# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-147-plutus-apps-use-case-prism
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Prism/StateMachine.hs
#   fetched blob sha: 383029d279290627a97c88f7fd4772fc48c95573 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 56a0a897726e37bab67686c628b63f75f7aafe683874c6c4ce87828b3c726523 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (shard-2 rewrite, disclosed): the source validator is parameterised over
# UserCredential{ucAddress (holder), credAuthority} (StateMachine.hs:48-61, applied at :88-93).
# The battery instantiates holder=0x11*28, authority=0x22*28
# (rewrite-CU-147-sidecar.json, CBOR bytes, sha256 bound by the
# checker). The present-leg rule is uniform over deployments.
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: State IDState = Constr 0 [stateData, stateValue] (Plutus state-machine
#     envelope); Active = Constr 0 [], Revoked = Constr 1 [] (StateMachine.hs:35-40).
#     The rewrite matches only the outer Constr tag (inner stateData unchecked: disclosed).
#   redeemer: IDAction PresentCredential = Constr 0 [] | RevokeCredential = Constr 1 []
#     (StateMachine.hs:42-44); the rewrite dispatches on the tag only.
#   Present accept rule: state Active AND mustBeSignedBy ucAddress (StateMachine.hs:66-70)
#   Revoke accept rule: state Active AND mustBeSignedBy authority AND mustMintValue burn
#     (StateMachine.hs:71-78).
#   r34 demote: the present leg is dropped (inner Active/Revoked tag has no
#     locked spelling; the outer-Constr-tag clause accepted Revoked spends).
#     Row 1 is a disclosed under-accept; rows 2-6 match (both REJECT).
# WIRE-DATUM: Constr(tags=0;arity=2) @ StateMachine.hs:63-64
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) @ StateMachine.hs:42-44
#   row 1: StateMachine.hs:66-70 (holder presents Active: source ACCEPT; artifact REJECT: disclosed under-accept, leg dropped r34)
#   row 2: StateMachine.hs:66-70 (non-holder presents: both REJECT)
#   row 3: StateMachine.hs:71-78 (holder revokes: authority check fails -> both REJECT)
#   row 4: StateMachine.hs:71-78 (authority revokes without burn: both REJECT)
#   row 5: StateMachine.hs:77 (Revoked state with holder signature: both REJECT after r34 demote)
#   row 6: StateMachine.hs:77 (minting purpose: not the state machine -> both reject)
#!/usr/bin/env python3
"""Gapdemo CU-147-plutus-apps-use-case-prism (RECORDED-GAP REJECT-ALL r34 demote).

Oracle: pinned original StateMachine.hs @ dbafa0ff (fetched 56a0a897... bytes). Present on
Active with the holder signature accepts (:66-70); revoke needs the authority signature plus
the credential-token burn (:71-78). Lane 94 r34 DEMOTE to REJECT-ALL (CLG-17(b)
fail-closed): the present clause matched only the outer IDState envelope tag and
accepted holder-signed Revoked-state spends the source rejects (inner stateData
has no locked spelling), so the entry predicate has no clause and every row
rejects. Row 1 is a disclosed under-accept (honest present the source accepts);
rows 2-6 are matched rejects; zero over-accepts.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import os as _os
import sys
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT_NAME = "CU-147-plutus-apps-use-case-prism"
TAG = "cu147"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT_NAME, UNIT_NAME + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT_NAME)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-147-plutus-apps-use-case-prism.sidecar.json")

HOLDER = bytes.fromhex("11" * 28)
AUTH = bytes.fromhex("22" * 28)
X = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("aa" * 32)
VAL = C.mint_value(bytes([8]) * 28, b"t", 1)
def STATE(tag):
    return C.Constr(0, (C.Constr(tag, ()), VAL))
PRESENT = C.Constr(0, ())
REVOKE = C.Constr(1, ())
def ctx(signers, datum, redeemer, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, HOLDER, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)
cases = [
    ("holder presents Active (source ACCEPT; artifact REJECT: disclosed under-accept, leg dropped r34)", ctx([HOLDER], STATE(0), PRESENT), STATE(0), PRESENT, "accept", "reject"),  # StateMachine.hs:66-70
    ("non-holder presents (source REJECT; artifact REJECT)", ctx([X], STATE(0), PRESENT), STATE(0), PRESENT, "reject", "reject"),  # StateMachine.hs:66-70
    ("holder revokes (source REJECT authority; artifact REJECT)", ctx([HOLDER], STATE(0), REVOKE), STATE(0), REVOKE, "reject", "reject"),  # StateMachine.hs:71-78
    ("authority revokes no burn (source REJECT; artifact REJECT)", ctx([AUTH], STATE(0), REVOKE), STATE(0), REVOKE, "reject", "reject"),  # StateMachine.hs:71-78
    ("holder presents Revoked (source REJECT; artifact REJECT)", ctx([HOLDER], STATE(1), PRESENT), STATE(1), PRESENT, "reject", "reject"),  # StateMachine.hs:77
    ("minting purpose (source REJECT; artifact REJECT)", ctx([HOLDER], STATE(0), PRESENT, purpose=MINT), STATE(0), PRESENT, "reject", "reject"),  # StateMachine.hs:77

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT_NAME, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT_NAME, cases, arts))
