# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-147-plutus-apps-use-case-prism
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Prism/StateMachine.hs
#   fetched blob sha: 383029d279290627a97c88f7fd4772fc48c95573 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 56a0a897726e37bab67686c628b63f75f7aafe683874c6c4ce87828b3c726523 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# StateMachine.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: StateMachine.hs:36-40 KIND IDState enum, declaration order Active = Constr 0 [] | Revoked = Constr 1 [] (unstableMakeIsData, :118)
#   redeemer: StateMachine.hs:42-46 KIND IDAction enum, declaration order PresentCredential = Constr 0 [] | RevokeCredential = Constr 1 [] (unstableMakeIsData, :119)
# WIRE-DATUM: Constr(tags=0|1|2;arity=0|1)|int|none @ StateMachine.hs:36-40
# WIRE-REDEEMER: Constr(tags=0|2;arity=0)|Constr(tags=1;arity=0|1)|int @ StateMachine.hs:42-46
#   row 1: StateMachine.hs:71-76
#   row 2: StateMachine.hs:73
#   row 3: StateMachine.hs:74
#   row 4: StateMachine.hs:74
#   row 5: StateMachine.hs:74
#   row 6: StateMachine.hs:74
#   row 7: StateMachine.hs:74
#   row 8: StateMachine.hs:74
#   row 9: StateMachine.hs:73
#   row 10: StateMachine.hs:73
#   row 11: StateMachine.hs:77
#   row 12: StateMachine.hs:84-85
#   row 13: StateMachine.hs:42-46
#   row 14: StateMachine.hs:42-46
#   row 15: StateMachine.hs:42-46
#   row 16: StateMachine.hs:36-40
#   row 17: StateMachine.hs:36-40
#   row 18: StateMachine.hs:36-40
#   row 19: StateMachine.hs:36-40
#   row 20: StateMachine.hs:87-94
#   row 21: StateMachine.hs:87-94
#   row 22: StateMachine.hs:66-69
#   row 23: StateMachine.hs:66-69
#   row 24: StateMachine.hs:68
#   row 25: StateMachine.hs:66-69
#   row 26: StateMachine.hs:69
#   row 27: StateMachine.hs:73-75
#   row 28: StateMachine.hs:66-69
#   row 29: StateMachine.hs:66-69
#   row 30: StateMachine.hs:66-69
#   row 31: StateMachine.hs:66-69
#   row 32: StateMachine.hs:66-69
#   row 33: StateMachine.hs:66-69
#!/usr/bin/env python3
"""Battery CU-147 plutus-apps Prism credential state machine (Wave 3d-2 open-world re-expression).

Oracle: pinned original StateMachine.hs @ dbafa0ff, the transition function
(:62-77) run by the library mkValidator (:92) as a spending validator
(:87-94). State datum IDState: Active = Constr 0 [], Revoked = Constr 1 []
(:36-40, :118); redeemer IDAction: PresentCredential = Constr 0 [],
RevokeCredential = Constr 1 [] (:42-46, :119).
  (Active, RevokeCredential) (:71-76): the authority signs (:73) and the
  credential token is burned: the minted quantity of the token (CredSym,
  CredName) is exactly -1 (:74, mustMintValue (inv ucToken); the token is one
  unit of the authority policy under the credential name, Credential.hs:66-73).
  The next state is the final Revoked with an empty value (:75, :84-85).
  (Active, PresentCredential) (:66-69): the holder signs and the machine
  re-locks Active with the same value in an output at the own script address.
  Every other (state, input) pair is Nothing (:77) and rejects.
The instance (authority, holder, credential policy, token name) is the typed
PARAMETER set of the artifact, delivered through the --params sidecar
(generated here at runtime).

Oracle limits (disclosed): (1) the original is a Plutus V2 script
(Scripts.ScriptContextV2, :93) that was not executed on the V3 wire fed, so
its verdicts are source-derived from the cited lines; (2) the semantics of
mustBeSignedBy (membership among the signatories), mustMintValue (the minted
quantity of the token equals the required one) and the continuing-output
check of mkValidator belong to the plutus-apps library, which is outside the
pinned file; the oracle takes them as such and uses only rows whose verdict
does not depend on whether other assets are minted alongside.
PresentCredential (StateMachine.hs:66-69) is rendered: the holder (the
PARAMETER Holder, ucAddress :51) signs and the outputs at the own input's
address cover the own input's value per (policy, token) while some output
carries the inline datum Active (the library non-final step, as CU-146).
No row is disclosed.
Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only.
"""
import json
import os
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
import sys
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-147-plutus-apps-use-case-prism"
TAG = "cu147"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

AUTH = bytes.fromhex("aa" * 28)
HOLDER = bytes.fromhex("40" * 28)
OTHER = bytes.fromhex("c3" * 28)
CRED_SYM = bytes.fromhex("cc" * 28)
CRED_NAME = b"credname"
OTHER_NAME = b"othername"
OTHER_SYM = bytes.fromhex("dd" * 28)
SCRIPT = bytes.fromhex("5c" * 28)
TXID = bytes.fromhex("54" * 32)

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu147.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"Authority": AUTH.hex(), "Holder": HOLDER.hex(), "CredSym": CRED_SYM.hex(),
               "CredName": CRED_NAME.hex()}, _f)

ACTIVE = C.Constr(0, ())
REVOKED = C.Constr(1, ())
PRESENT = C.Constr(0, ())
REVOKE = C.Constr(1, ())


def value(*assets, lovelace=10_000_000):
    """Value Map: lovelace first, then (policy, name, qty) entries sorted by policy."""
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, name, q in sorted(assets):
        pairs.append((C.b(pol), C.Map(((C.b(name), C.i(q)),))))
    return C.Map(tuple(pairs))


TOKEN = (CRED_SYM, CRED_NAME, 1)
STATE_VALUE = value(TOKEN)
SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(SCRIPT),)), C.nothing()))
WALLET_ADDR = C.Constr(0, (C.Constr(0, (C.b(HOLDER),)), C.nothing()))
OWN = C.Constr(0, (C.tx_out_ref(TXID, 0),
                   C.Constr(0, (SCRIPT_ADDR, STATE_VALUE, C.Constr(2, (ACTIVE,)), C.nothing()))))
CHANGE = C.Constr(0, (WALLET_ADDR, value(), C.Constr(0, ()), C.nothing()))
CONT = C.Constr(0, (SCRIPT_ADDR, STATE_VALUE, C.Constr(2, (ACTIVE,)), C.nothing()))
BURN = C.mint_value(CRED_SYM, CRED_NAME, -1)


def sctx(signers, redeemer, datum, mint=None, outputs=(CHANGE,), purpose=None):
    info = C.tx_info(inputs=[OWN], outputs=list(outputs), mint=mint,
                     signatories=list(signers), tx_id=TXID)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("revoke: authority signs, token burned (-1)", sctx([AUTH], REVOKE, ACTIVE, BURN), ACTIVE, REVOKE, "accept", "accept"),  # StateMachine.hs:71-76 authority signature and burn of the credential token
    ("revoke: authority among several signers", sctx([OTHER, AUTH, HOLDER], REVOKE, ACTIVE, BURN), ACTIVE, REVOKE, "accept", "accept"),  # StateMachine.hs:73 mustBeSignedBy needs the authority among the signatories
    ("revoke: nothing minted", sctx([AUTH], REVOKE, ACTIVE), ACTIVE, REVOKE, "reject", "reject"),  # StateMachine.hs:74 mustMintValue (inv ucToken) unmet
    ("revoke: two tokens burned (-2)", sctx([AUTH], REVOKE, ACTIVE, C.mint_value(CRED_SYM, CRED_NAME, -2)), ACTIVE, REVOKE, "reject", "reject"),  # StateMachine.hs:74 quantity -2 is not the required -1
    ("revoke: token minted (+1)", sctx([AUTH], REVOKE, ACTIVE, C.mint_value(CRED_SYM, CRED_NAME, 1)), ACTIVE, REVOKE, "reject", "reject"),  # StateMachine.hs:74 quantity +1 is not the required -1
    ("revoke: zero quantity entry", sctx([AUTH], REVOKE, ACTIVE, C.mint_value(CRED_SYM, CRED_NAME, 0)), ACTIVE, REVOKE, "reject", "reject"),  # StateMachine.hs:74 quantity 0 is not the required -1
    ("revoke: burn of another token name", sctx([AUTH], REVOKE, ACTIVE, C.mint_value(CRED_SYM, OTHER_NAME, -1)), ACTIVE, REVOKE, "reject", "reject"),  # StateMachine.hs:74 the token name is part of ucToken
    ("revoke: burn under another policy", sctx([AUTH], REVOKE, ACTIVE, C.mint_value(OTHER_SYM, CRED_NAME, -1)), ACTIVE, REVOKE, "reject", "reject"),  # StateMachine.hs:74 the policy is part of ucToken
    ("revoke: holder signs, authority does not", sctx([HOLDER], REVOKE, ACTIVE, BURN), ACTIVE, REVOKE, "reject", "reject"),  # StateMachine.hs:73 only the authority signature satisfies revoke
    ("revoke: no signers", sctx([], REVOKE, ACTIVE, BURN), ACTIVE, REVOKE, "reject", "reject"),  # StateMachine.hs:73 unsigned
    ("revoke from the final Revoked state", sctx([AUTH], REVOKE, REVOKED, BURN), REVOKED, REVOKE, "reject", "reject"),  # StateMachine.hs:77 (Revoked, _) is Nothing
    ("present from the final Revoked state", sctx([HOLDER], PRESENT, REVOKED, outputs=[CHANGE, CONT]), REVOKED, PRESENT, "reject", "reject"),  # StateMachine.hs:84-85 Revoked is final, no transition leaves it
    ("redeemer tag 2 (no such action)", sctx([AUTH], C.Constr(2, ()), ACTIVE, BURN), ACTIVE, C.Constr(2, ()), "reject", "reject"),  # StateMachine.hs:42-46 IDAction has two constructors
    ("integer redeemer", sctx([AUTH], C.i(1), ACTIVE, BURN), ACTIVE, C.i(1), "reject", "reject"),  # StateMachine.hs:42-46 the redeemer is an IDAction constructor
    ("revoke redeemer carrying a field", sctx([AUTH], C.Constr(1, (C.i(1),)), ACTIVE, BURN), ACTIVE, C.Constr(1, (C.i(1),)), "reject", "reject"),  # StateMachine.hs:42-46 an enum constructor has no fields
    ("integer datum", sctx([AUTH], REVOKE, C.i(0), BURN), C.i(0), REVOKE, "reject", "reject"),  # StateMachine.hs:36-40 the datum is an IDState constructor
    ("datum tag 2 (no such state)", sctx([AUTH], REVOKE, C.Constr(2, ()), BURN), C.Constr(2, ()), REVOKE, "reject", "reject"),  # StateMachine.hs:36-40 IDState has two constructors
    ("active datum carrying a field", sctx([AUTH], REVOKE, C.Constr(0, (C.i(1),)), BURN), C.Constr(0, (C.i(1),)), REVOKE, "reject", "reject"),  # StateMachine.hs:36-40 an enum constructor has no fields
    ("datum absent on the spent input", sctx([AUTH], REVOKE, None, BURN), None, REVOKE, "reject", "reject"),  # StateMachine.hs:36-40 the typed validator decodes the state datum
    ("minting purpose", sctx([AUTH], REVOKE, None, BURN, purpose=C.minting_script_info(CRED_SYM)), None, REVOKE, "reject", "reject"),  # StateMachine.hs:87-94 typedValidator is a spending validator
    ("rewarding purpose", sctx([AUTH], REVOKE, None, BURN, purpose=C.rewarding_script_info()), None, REVOKE, "reject", "reject"),  # StateMachine.hs:87-94 typedValidator is a spending validator
    ("present: holder signs, Active re-locked with the same value", sctx([HOLDER], PRESENT, ACTIVE, outputs=[CHANGE, CONT]), ACTIVE, PRESENT, "accept", "accept"),  # StateMachine.hs:66-69 mustBeSignedBy ucAddress, State{Active, currentValue}
    ("present: holder among several signers, continuing output first", sctx([OTHER, HOLDER], PRESENT, ACTIVE, outputs=[CONT, CHANGE]), ACTIVE, PRESENT, "accept", "accept"),  # StateMachine.hs:66-69 the holder only needs to be among the signatories
    ("present: holder does not sign", sctx([OTHER], PRESENT, ACTIVE, outputs=[CHANGE, CONT]), ACTIVE, PRESENT, "reject", "reject"),  # StateMachine.hs:68 mustBeSignedBy ucAddress unmet
    ("present: holder signs, no continuing output", sctx([HOLDER], PRESENT, ACTIVE, outputs=[CHANGE]), ACTIVE, PRESENT, "reject", "reject"),  # StateMachine.hs:66-69 the Active state must be re-locked (library continuing-output rule)
    ("present: holder signs, continuing output lacks the token", sctx([HOLDER], PRESENT, ACTIVE, outputs=[C.Constr(0, (SCRIPT_ADDR, value(), C.Constr(2, (ACTIVE,)), C.nothing()))]), ACTIVE, PRESENT, "reject", "reject"),  # StateMachine.hs:69 stateValue=currentValue must be carried over
    ("revoke: authority signs, token burned, holder also signs", sctx([HOLDER, AUTH], REVOKE, ACTIVE, BURN), ACTIVE, REVOKE, "accept", "accept"),  # StateMachine.hs:73-75 extra signers do not matter
    ("present: continuing output carries the token and extra ada", sctx([HOLDER], PRESENT, ACTIVE, outputs=[C.Constr(0, (SCRIPT_ADDR, value(TOKEN, lovelace=12_000_000), C.Constr(2, (ACTIVE,)), C.nothing()))]), ACTIVE, PRESENT, "accept", "accept"),  # StateMachine.hs:69 Value leq: more ada than locked is covered
    ("present: continuing output with less ada", sctx([HOLDER], PRESENT, ACTIVE, outputs=[C.Constr(0, (SCRIPT_ADDR, value(TOKEN, lovelace=9_000_000), C.Constr(2, (ACTIVE,)), C.nothing()))]), ACTIVE, PRESENT, "reject", "reject"),  # StateMachine.hs:69 stateValue = currentValue must be carried over
    ("present: continuing output re-locks Revoked", sctx([HOLDER], PRESENT, ACTIVE, outputs=[C.Constr(0, (SCRIPT_ADDR, STATE_VALUE, C.Constr(2, (REVOKED,)), C.nothing()))]), ACTIVE, PRESENT, "reject", "reject"),  # StateMachine.hs:69 the next state is Active
    ("present: value at the script, datum on another output", sctx([HOLDER], PRESENT, ACTIVE, outputs=[C.Constr(0, (SCRIPT_ADDR, STATE_VALUE, C.Constr(0, ()), C.nothing())), C.Constr(0, (WALLET_ADDR, value(), C.Constr(2, (ACTIVE,)), C.nothing()))]), ACTIVE, PRESENT, "accept", "accept"),  # StateMachine.hs:69 library checks the value at the address and the datum on any output independently
    ("present: continuing output at another script address", sctx([HOLDER], PRESENT, ACTIVE, outputs=[C.Constr(0, (C.Constr(0, (C.Constr(1, (C.b(bytes.fromhex("5d" * 28)),)), C.nothing())), STATE_VALUE, C.Constr(2, (ACTIVE,)), C.nothing()))]), ACTIVE, PRESENT, "reject", "reject"),  # StateMachine.hs:69 the value must be paid to the own input address
    ("present: continuing output with a hash datum", sctx([HOLDER], PRESENT, ACTIVE, outputs=[C.Constr(0, (SCRIPT_ADDR, STATE_VALUE, C.Constr(1, (C.b(bytes(32)),)), C.nothing()))]), ACTIVE, PRESENT, "reject", "reject"),  # StateMachine.hs:69 the new state must be carried inline
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
