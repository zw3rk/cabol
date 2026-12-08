# PROVENANCE (Wave 3a, open-world re-expression; mechanically checked):
#   unit: CU-040-cardano-foundation-template-vault-scalus
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : vault/fullstack/VaultValidator.scala
#   fetched blob sha: 9cd229d29f142c362dcc7449667fc844b5851896 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 95e48a9f8c63f2e09538e59eee4bb6e1b7faf3464dd3f5fd0987fe13da7994bc (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# VaultValidator.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: VaultValidator.scala:14-22 KIND case class State(owner, recoveryKey, status, amount, waitTime, finalizationDeadline) (Constr 0 arity 6; status is the Idle|Pending enum of :31-33)
#   redeemer: VaultValidator.scala:25-29 KIND enum Action = Deposit (Constr 0) | InitiateWithdrawal (Constr 1) | FinalizeWithdrawal (Constr 2) | Cancel (Constr 3)
# WIRE-DATUM: Constr(tags=0;arity=6)|none @ VaultValidator.scala:14-22
# WIRE-REDEEMER: Constr(tags=0|1|2|3;arity=0) @ VaultValidator.scala:25-29
#   row 1: VaultValidator.scala:14-22
#   row 2: VaultValidator.scala:89
#   row 3: VaultValidator.scala:91
#   row 4: VaultValidator.scala:213
#   row 5: VaultValidator.scala:102
#   row 6: VaultValidator.scala:94
#   row 7: VaultValidator.scala:200
#   row 8: VaultValidator.scala:215
#   row 9: VaultValidator.scala:95
#   row 10: VaultValidator.scala:102
#   row 11: VaultValidator.scala:188-191
#   row 12: VaultValidator.scala:25-29
#   row 13: VaultValidator.scala:112-115
#   row 14: VaultValidator.scala:106-109
#   row 15: VaultValidator.scala:140-143
#   row 16: VaultValidator.scala:136
#   row 17: VaultValidator.scala:139
#   row 18: VaultValidator.scala:127-130
#   row 19: VaultValidator.scala:136
#   row 20: VaultValidator.scala:136
#   row 21: VaultValidator.scala:146-161
#   row 22: VaultValidator.scala:148
#   row 23: VaultValidator.scala:147
#   row 24: VaultValidator.scala:152-153
#   row 25: VaultValidator.scala:158-160
#   row 26: VaultValidator.scala:157
#   row 27: VaultValidator.scala:158-159
#   row 28: VaultValidator.scala:188-191
#   row 29: VaultValidator.scala:163-184
#   row 30: VaultValidator.scala:167-170
#   row 31: VaultValidator.scala:172
#   row 32: VaultValidator.scala:182
#   row 33: VaultValidator.scala:178-181
#   row 34: VaultValidator.scala:214
#   row 35: VaultValidator.scala:183
#   row 36: VaultValidator.scala:72
#   row 37: VaultValidator.scala:64-79
#!/usr/bin/env python3
"""Battery CU-040 vault (Wave 3a open-world re-expression).

Oracle: pinned original VaultValidator.scala @ cbc86fc5, a Scalus
`Validator` whose spend handler (:66-79) decodes the State datum and the
Action redeemer and dispatches to deposit (:81-103), initiateWithdrawal
(:105-144), finalize (:146-161) and cancel (:163-184). Instance under
test: script hash 0x40*28, owner 0x0a*28, recovery key 0x0b*28, amount
10_000_000, waitTime 1000. Validity intervals are ledger-shaped (closed
lower bound, open upper bound) except where a row says otherwise.
InitiateWithdrawal reads the RAW upper bound (:136); the artifact reads
Ctx.RawValidity (Wave 3d-2) and compares the finite endpoint exactly, so the
closed-upper-bound interval agrees with the original (no disclosed row).
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-040-cardano-foundation-template-vault-scalus"
TAG = "cu040"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

H = bytes.fromhex("40" * 28)
OWNER = bytes.fromhex("0a" * 28)
RECOVERY = bytes.fromhex("0b" * 28)
STRANGER = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("40" * 32)
AMOUNT = 10_000_000
WAIT = 1000
T = 5_000_000           # request time (raw upper bound)
DEADLINE = T + WAIT
IDLE, PENDING = 0, 1
TOKEN_POLICY = bytes.fromhex("77" * 28)
MINTING = C.minting_script_info(H)


def state(owner=OWNER, recovery=RECOVERY, status=IDLE, amount=AMOUNT, wait=WAIT, deadline=0):
    return C.Constr(0, (C.b(owner), C.b(recovery), C.Constr(status, ()),
                        C.i(amount), C.i(wait), C.i(deadline)))


def value(lovelace, tokens=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, name, q in tokens:
        pairs.append((C.b(pol), C.Map(((C.b(name), C.i(q)),))))
    return C.Map(tuple(pairs))


def script_addr():
    return C.Constr(0, (C.Constr(1, (C.b(H),)), C.nothing()))


def vault_out(lovelace, dat, tokens=(), kind="inline"):
    if dat is None:
        od = C.Constr(0, ())
    elif kind == "hash":
        od = C.Constr(1, (C.b(bytes(32)),))
    else:
        od = C.Constr(2, (dat,))
    return C.Constr(0, (script_addr(), value(lovelace, tokens), od, C.nothing()))


def pay(pkh, lovelace):
    return C.tx_out(pkh, lovelace)


def own_in(lovelace=AMOUNT):
    return C.Constr(0, (C.tx_out_ref(TXID, 0),
                        C.Constr(0, (script_addr(), value(lovelace), C.Constr(0, ()), C.nothing()))))


def interval(lo, hi, hi_closed=False):
    up = C.pos_inf() if hi is None else C.finite(hi)
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), True), C.bound(up, hi_closed)))


def ctx(redeemer, dat, outputs, signers=(), validity=None, inputs=None, purpose=None):
    info = C.tx_info(inputs=list(inputs if inputs is not None else [own_in()]),
                     outputs=list(outputs), signatories=list(signers),
                     validity=validity if validity is not None else interval(0, 100))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, redeemer, si)


DEP, INIT, FIN, CAN = (C.Constr(k, ()) for k in range(4))
D_IDLE = state()
D_PEND = state(status=PENDING, deadline=DEADLINE)
IN_V = interval(T - 10, T)                          # ledger-shaped upper bound T (open)
AFTER = interval(DEADLINE + 1, DEADLINE + 5000)     # lower bound strictly after the deadline

cases = [
    ("deposit +2 ADA, same state", ctx(DEP, D_IDLE, [vault_out(AMOUNT + 2_000_000, state(amount=AMOUNT + 2_000_000))]), D_IDLE, DEP, "accept", "accept"),  # VaultValidator.scala:14-22 State decodes, :81-103 deposit checks hold
    ("deposit that adds a token", ctx(DEP, D_IDLE, [vault_out(AMOUNT + 2_000_000, state(amount=AMOUNT + 2_000_000), tokens=[(TOKEN_POLICY, b"t", 1)])]), D_IDLE, DEP, "reject", "reject"),  # VaultValidator.scala:89 CannotAddTokens
    ("deposit with no ADA added", ctx(DEP, D_IDLE, [vault_out(AMOUNT, state())]), D_IDLE, DEP, "reject", "reject"),  # VaultValidator.scala:91 AdaNotConserved
    ("deposit changes the owner", ctx(DEP, D_IDLE, [vault_out(AMOUNT + 2_000_000, state(owner=STRANGER, amount=AMOUNT + 2_000_000))]), D_IDLE, DEP, "reject", "reject"),  # VaultValidator.scala:213 VaultOwnerChanged
    ("deposit flips Idle to Pending", ctx(DEP, D_IDLE, [vault_out(AMOUNT + 2_000_000, state(status=PENDING, amount=AMOUNT + 2_000_000))]), D_IDLE, DEP, "reject", "reject"),  # VaultValidator.scala:102 DepositMustNotChangeStatus
    ("deposit datum amount differs from output", ctx(DEP, D_IDLE, [vault_out(AMOUNT + 2_000_000, state(amount=AMOUNT + 1))]), D_IDLE, DEP, "reject", "reject"),  # VaultValidator.scala:94 VaultAmountChanged
    ("deposit with two vault outputs", ctx(DEP, D_IDLE, [vault_out(AMOUNT + 2_000_000, state(amount=AMOUNT + 2_000_000)), vault_out(2_000_000, state())]), D_IDLE, DEP, "reject", "reject"),  # VaultValidator.scala:200 NotExactlyOneVaultOutput
    ("deposit vault output has no inline datum", ctx(DEP, D_IDLE, [vault_out(AMOUNT + 2_000_000, state(amount=AMOUNT + 2_000_000), kind="hash")]), D_IDLE, DEP, "reject", "reject"),  # VaultValidator.scala:215 NoInlineDatum
    ("deposit changes waitTime", ctx(DEP, D_IDLE, [vault_out(AMOUNT + 2_000_000, state(amount=AMOUNT + 2_000_000, wait=WAIT + 1))]), D_IDLE, DEP, "reject", "reject"),  # VaultValidator.scala:95 WaitTimeChanged
    ("deposit into a Pending vault keeps Pending", ctx(DEP, D_PEND, [vault_out(AMOUNT + 2_000_000, state(status=PENDING, amount=AMOUNT + 2_000_000, deadline=DEADLINE))]), D_PEND, DEP, "accept", "accept"),  # VaultValidator.scala:102 status unchanged
    ("deposit with a stale datum amount", ctx(DEP, state(amount=AMOUNT - 1), [vault_out(AMOUNT + 2_000_000, state(amount=AMOUNT + 2_000_000))]), state(amount=AMOUNT - 1), DEP, "reject", "reject"),  # VaultValidator.scala:188-191 AdaLeftover
    ("initiate: owner signs, upper bound T, deadline T+wait", ctx(INIT, D_IDLE, [vault_out(AMOUNT, state(status=PENDING, deadline=DEADLINE))], signers=[OWNER], validity=IN_V), D_IDLE, INIT, "accept", "accept"),  # VaultValidator.scala:25-29 InitiateWithdrawal decodes, :105-144 initiate checks hold
    ("initiate: stranger signs", ctx(INIT, D_IDLE, [vault_out(AMOUNT, state(status=PENDING, deadline=DEADLINE))], signers=[STRANGER], validity=IN_V), D_IDLE, INIT, "reject", "reject"),  # VaultValidator.scala:112-115 OwnerMustSign
    ("initiate: already Pending", ctx(INIT, D_PEND, [vault_out(AMOUNT, state(status=PENDING, deadline=DEADLINE))], signers=[OWNER], validity=IN_V), D_PEND, INIT, "reject", "reject"),  # VaultValidator.scala:106-109 WithdrawalAlreadyPending
    ("initiate: deadline one past T+wait", ctx(INIT, D_IDLE, [vault_out(AMOUNT, state(status=PENDING, deadline=DEADLINE + 1))], signers=[OWNER], validity=IN_V), D_IDLE, INIT, "reject", "reject"),  # VaultValidator.scala:140-143 IncorrectDatumFinalization
    ("initiate: unbounded upper validity", ctx(INIT, D_IDLE, [vault_out(AMOUNT, state(status=PENDING, deadline=DEADLINE))], signers=[OWNER], validity=interval(T - 10, None)), D_IDLE, INIT, "reject", "reject"),  # VaultValidator.scala:136 finiteOrFail
    ("initiate: output stays Idle", ctx(INIT, D_IDLE, [vault_out(AMOUNT, state(deadline=DEADLINE))], signers=[OWNER], validity=IN_V), D_IDLE, INIT, "reject", "reject"),  # VaultValidator.scala:139 MustBePending
    ("initiate: output lovelace below input", ctx(INIT, D_IDLE, [vault_out(AMOUNT - 1, state(status=PENDING, deadline=DEADLINE))], signers=[OWNER], validity=IN_V), D_IDLE, INIT, "reject", "reject"),  # VaultValidator.scala:127-130 ValueNotConserved
    ("initiate: lower bound backdated, upper T", ctx(INIT, D_IDLE, [vault_out(AMOUNT, state(status=PENDING, deadline=DEADLINE))], signers=[OWNER], validity=interval(0, T)), D_IDLE, INIT, "accept", "accept"),  # VaultValidator.scala:136 only the upper bound is read
    ("initiate: closed upper bound T (raw T read)", ctx(INIT, D_IDLE, [vault_out(AMOUNT, state(status=PENDING, deadline=DEADLINE))], signers=[OWNER], validity=interval(T - 10, T, hi_closed=True)), D_IDLE, INIT, "accept", "accept"),  # VaultValidator.scala:136 raw upper bound value ignores closure; the artifact reads the raw upper endpoint too
    ("finalize: pending, after deadline, owner paid", ctx(FIN, D_PEND, [pay(OWNER, AMOUNT)], validity=AFTER), D_PEND, FIN, "accept", "accept"),  # VaultValidator.scala:146-161 finalize checks hold
    ("finalize: lower bound equals the deadline", ctx(FIN, D_PEND, [pay(OWNER, AMOUNT)], validity=interval(DEADLINE, DEADLINE + 5000)), D_PEND, FIN, "reject", "reject"),  # VaultValidator.scala:148 isEntirelyAfter is strict
    ("finalize: vault is Idle", ctx(FIN, D_IDLE, [pay(OWNER, AMOUNT)], validity=AFTER), D_IDLE, FIN, "reject", "reject"),  # VaultValidator.scala:147 ContractMustBePending
    ("finalize: funds sent back to the vault", ctx(FIN, D_PEND, [pay(OWNER, AMOUNT), vault_out(2_000_000, state())], validity=AFTER), D_PEND, FIN, "reject", "reject"),  # VaultValidator.scala:152-153 WithdrawalsMustNotSendBackToVault
    ("finalize: owner paid less than the amount", ctx(FIN, D_PEND, [pay(OWNER, AMOUNT - 1)], validity=AFTER), D_PEND, FIN, "reject", "reject"),  # VaultValidator.scala:158-160 totalToOwner < amount
    ("finalize: no output to the owner", ctx(FIN, D_PEND, [pay(STRANGER, AMOUNT)], validity=AFTER), D_PEND, FIN, "reject", "reject"),  # VaultValidator.scala:157 WrongAddressWithdrawal
    ("finalize: owner paid in two outputs", ctx(FIN, D_PEND, [pay(OWNER, AMOUNT // 2), pay(OWNER, AMOUNT // 2)], validity=AFTER), D_PEND, FIN, "accept", "accept"),  # VaultValidator.scala:158-159 foldLeft sums every owner output
    ("finalize: datum amount differs from own input", ctx(FIN, state(status=PENDING, deadline=DEADLINE, amount=AMOUNT - 5), [pay(OWNER, AMOUNT)], validity=AFTER), state(status=PENDING, deadline=DEADLINE, amount=AMOUNT - 5), FIN, "reject", "reject"),  # VaultValidator.scala:188-191 AdaLeftover
    ("cancel: recovery key signs, back to Idle", ctx(CAN, D_PEND, [vault_out(AMOUNT, state(deadline=DEADLINE))], signers=[RECOVERY]), D_PEND, CAN, "accept", "accept"),  # VaultValidator.scala:163-184 cancel checks hold
    ("cancel: owner signs instead of recovery key", ctx(CAN, D_PEND, [vault_out(AMOUNT, state(deadline=DEADLINE))], signers=[OWNER]), D_PEND, CAN, "reject", "reject"),  # VaultValidator.scala:167-170 RecoveryKeyMustSign
    ("cancel: vault is Idle", ctx(CAN, D_IDLE, [vault_out(AMOUNT, state())], signers=[RECOVERY]), D_IDLE, CAN, "reject", "reject"),  # VaultValidator.scala:172 NothingToCancel
    ("cancel: output stays Pending", ctx(CAN, D_PEND, [vault_out(AMOUNT, state(status=PENDING, deadline=DEADLINE))], signers=[RECOVERY]), D_PEND, CAN, "reject", "reject"),  # VaultValidator.scala:182 StateNotIdle
    ("cancel: output lovelace differs from the amount", ctx(CAN, D_PEND, [vault_out(AMOUNT + 1, state(deadline=DEADLINE))], signers=[RECOVERY]), D_PEND, CAN, "reject", "reject"),  # VaultValidator.scala:178-181 WrongOutputAmount
    ("cancel: recovery key changed in the output", ctx(CAN, D_PEND, [vault_out(AMOUNT, state(recovery=STRANGER, deadline=DEADLINE))], signers=[RECOVERY]), D_PEND, CAN, "reject", "reject"),  # VaultValidator.scala:214 RecoveryKeyChanged
    ("cancel: output waitTime changed", ctx(CAN, D_PEND, [vault_out(AMOUNT, state(wait=WAIT + 1, deadline=DEADLINE))], signers=[RECOVERY]), D_PEND, CAN, "reject", "reject"),  # VaultValidator.scala:183 WaitTimeChanged
    ("spend without a datum", ctx(DEP, None, [vault_out(AMOUNT + 2_000_000, state(amount=AMOUNT + 2_000_000))]), None, DEP, "reject", "reject"),  # VaultValidator.scala:72 getOrFail(NoDatumExists)
    ("minting purpose", ctx(DEP, None, [], purpose=MINTING), None, DEP, "reject", "reject"),  # VaultValidator.scala:64-79 only spend is overridden
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
