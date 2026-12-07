# PROVENANCE (Wave 3a, open-world re-expression; mechanically checked):
#   unit: CU-030-cardano-foundation-template-simple-trans
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : simple-transfer/fullstack/scalus/SimpleTransferValidator.scala
#   fetched blob sha: bb52ca7682920c23e70b0c31764e24d8787c86b0 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 69b507f8f2aafa1df03bd61d875a6f968f5753b22e7150cf166b9b91f19abecc (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# SimpleTransferValidator.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: SimpleTransferValidator.scala:12-16 KIND case class Parties(owner: PubKeyHash, recipient: PubKeyHash) (Constr 0, arity 2)
#   redeemer: SimpleTransferValidator.scala:19-21 KIND enum Action = Deposit(amount: Value) Constr 0 | Withdraw(amount: Value) Constr 1
# WIRE-DATUM: Constr(tags=0;arity=1|2)|none @ SimpleTransferValidator.scala:12-16
# WIRE-REDEEMER: Constr(tags=0|1;arity=1)|Constr(tags=2;arity=0)|int @ SimpleTransferValidator.scala:19-21
#   row 1: SimpleTransferValidator.scala:65-78
#   row 2: SimpleTransferValidator.scala:52-53
#   row 3: SimpleTransferValidator.scala:73-76
#   row 4: SimpleTransferValidator.scala:73-76
#   row 5: SimpleTransferValidator.scala:53
#   row 6: SimpleTransferValidator.scala:65
#   row 7: SimpleTransferValidator.scala:52
#   row 8: SimpleTransferValidator.scala:65
#   row 9: SimpleTransferValidator.scala:65
#   row 10: SimpleTransferValidator.scala:66
#   row 11: SimpleTransferValidator.scala:66
#   row 12: SimpleTransferValidator.scala:66
#   row 13: SimpleTransferValidator.scala:73-76
#   row 14: SimpleTransferValidator.scala:73-76
#   row 15: SimpleTransferValidator.scala:73-76
#   row 16: SimpleTransferValidator.scala:73-76
#   row 17: SimpleTransferValidator.scala:68-71
#   row 18: SimpleTransferValidator.scala:58-61
#   row 19: SimpleTransferValidator.scala:77-78
#   row 20: SimpleTransferValidator.scala:77-78
#   row 21: SimpleTransferValidator.scala:77-78
#   row 22: SimpleTransferValidator.scala:57
#   row 23: SimpleTransferValidator.scala:50
#   row 24: SimpleTransferValidator.scala:48
#   row 25: SimpleTransferValidator.scala:12-16
#   row 26: SimpleTransferValidator.scala:85-97
#   row 27: SimpleTransferValidator.scala:82-84
#   row 28: SimpleTransferValidator.scala:92-95
#   row 29: SimpleTransferValidator.scala:92-95
#   row 30: SimpleTransferValidator.scala:82-84
#   row 31: SimpleTransferValidator.scala:80
#   row 32: SimpleTransferValidator.scala:80
#   row 33: SimpleTransferValidator.scala:80
#   row 34: SimpleTransferValidator.scala:81
#   row 35: SimpleTransferValidator.scala:81
#   row 36: SimpleTransferValidator.scala:98
#   row 37: SimpleTransferValidator.scala:85-98
#   row 38: SimpleTransferValidator.scala:84
#   row 39: SimpleTransferValidator.scala:87-90
#   row 40: SimpleTransferValidator.scala:92-95
#   row 41: SimpleTransferValidator.scala:92-95
#   row 42: SimpleTransferValidator.scala:92-95
#   row 43: SimpleTransferValidator.scala:96-97
#   row 44: SimpleTransferValidator.scala:96-97
#   row 45: SimpleTransferValidator.scala:58-61
#   row 46: SimpleTransferValidator.scala:57
#   row 47: SimpleTransferValidator.scala:48
#   row 48: SimpleTransferValidator.scala:63
#   row 49: SimpleTransferValidator.scala:19-21
#   row 50: SimpleTransferValidator.scala:42
#   row 51: SimpleTransferValidator.scala:42
#!/usr/bin/env python3
"""Battery CU-030 simple-transfer (Scalus) spending (Wave 3a open-world re-expression).

Oracle: pinned original SimpleTransferValidator.scala @ cbc86fc5 (library
semantics read from scalus 0.18.2, the version in the template's
build.sbt): spend reads the Parties(owner, recipient) datum (:48-49),
finds the own input by output reference (:50), requires exactly one
input and at most one output at the own payment credential (:52-61),
then dispatches on Action.Deposit(amount: Value) / Action.Withdraw(amount)
(:63-98). Deposit: owner signs, amount.isPositive, one contract output
holding balance + amount with the same inline datum (:65-78). Withdraw:
recipient signs, amount.isPositive; withdraw === balance requires no
contract output (:82-84); (balance - withdraw).isPositive requires one
contract output holding balance - withdraw with the same inline datum
(:85-97); anything else fails (:98). The object implements only spend
(:42), so the other ScriptInfo variants have no accepting handler.

The artifact decodes the spent input and every output as shaped records
(value as a nested map) and states the value algebra per asset, so every
row carries the original's verdict (no disclosed differences). All fed
values are canonical (sorted, no zero entries) except the rows that test
isPositive on a zero or negative amount.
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
UNIT = "CU-030-cardano-foundation-template-simple-trans"
TAG = "cu030"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

OWNER = bytes([0x0a]) * 28
RECIPIENT = bytes([0x0b]) * 28
STRANGER = bytes([0x99]) * 28
SCRIPT = bytes([0x30]) * 28
OTHER_SCRIPT = bytes([0x31]) * 28
POL = bytes([0x05]) * 28
POL2 = bytes([0x06]) * 28
TXID = bytes.fromhex("30" * 32)
OTHER_TXID = bytes.fromhex("31" * 32)


def script_address(h=SCRIPT, stake=None):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing() if stake is None else C.just(stake)))


def value(lovelace, *assets):
    pairs = []
    if lovelace != 0:
        pairs.append((C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),))))
    for pol, toks in assets:
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(pairs))


NO_DATUM = C.Constr(0, ())
PARTIES = C.Constr(0, (C.b(OWNER), C.b(RECIPIENT)))
OTHER_PARTIES = C.Constr(0, (C.b(RECIPIENT), C.b(OWNER)))
INLINE_P = C.Constr(2, (PARTIES,))


def out(address, val, datum=NO_DATUM):
    return C.Constr(0, (address, val, datum, C.nothing()))


def tx_in(tx_id, index, o):
    return C.Constr(0, (C.tx_out_ref(tx_id, index), o))


def dep(v):
    return C.Constr(0, (v,))


def wd(v):
    return C.Constr(1, (v,))


def own_in(v):
    return tx_in(TXID, 0, out(script_address(), v, INLINE_P))


def cont(v, datum=INLINE_P, addr=None):
    return out(script_address() if addr is None else addr, v, datum)


PK_IN = tx_in(OTHER_TXID, 2, out(C.ledger_address(OWNER), value(7_000_000)))
PK_OUT = out(C.ledger_address(RECIPIENT), value(1_500_000))


def ctx(bal, red, signers, outputs, inputs=None, datum=PARTIES, purpose=None,
        datum_present=True):
    ins = [own_in(bal)] if inputs is None else inputs
    info = C.tx_info(inputs=ins, outputs=list(outputs), signatories=list(signers))
    if purpose is not None:
        si = purpose
    else:
        si = C.spending_script_info(TXID, 0, datum if datum_present else None)
    return C.script_context(info, red, si)


A5 = value(5_000_000)
A6 = value(6_000_000)
A1 = value(1_000_000)
A4 = value(4_000_000)
A2 = value(2_000_000)
A9 = value(9_000_000)
A500 = value(500)
A1000 = value(1000)
TOK = value(5_000_000, (POL, ((b"tok", 3),)))
TOK_PLUS_ADA = value(6_000_000, (POL, ((b"tok", 3),)))
TOK_PLUS_TOK = value(5_000_000, (POL, ((b"tok", 4),)))
TOK_ADA1 = value(1_000_000, (POL, ((b"tok", 1),)))
TOK_LEFT = value(5_000_000, (POL, ((b"tok", 2),)))
TOK_ONLY_1 = value(0, (POL, ((b"tok", 1),)))
TOK_ONLY_3 = value(0, (POL, ((b"tok", 3),)))
ADA_LEFT_TOK = value(4_000_000, (POL, ((b"tok", 3),)))
ADA_TOK_BAL = value(5_000_000, (POL, ((b"tok", 3),)))
TWO_POL = value(5_000_000, (POL, ((b"tok", 3),)), (POL2, ((b"zzz", 9),)))
ZERO_ENTRY = C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(1_000_000)),))),
                    (C.b(POL), C.Map(((C.b(b"tok"), C.i(0)),)))))
NEG = C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(-1_000_000)),))),))
EMPTY = C.Map(())
RED_INT = C.i(5)
RED_BAD = C.Constr(2, ())
MINT = C.minting_script_info(bytes([6]) * 28)
D_SHORT = C.Constr(0, (C.b(OWNER),))
DH = C.Constr(1, (C.b(bytes(32)),))
INLINE_O = C.Constr(2, (OTHER_PARTIES,))
STAKED = script_address(stake=C.Constr(0, (C.Constr(0, (C.b(bytes([0x77]) * 28),)),)))
SECOND_OWN_IN = tx_in(OTHER_TXID, 5, out(script_address(), value(3_000_000), INLINE_P))
OTHER_SCRIPT_IN = tx_in(OTHER_TXID, 6, out(script_address(OTHER_SCRIPT), value(3_000_000), INLINE_P))
FOREIGN_IN_ONLY = [PK_IN]

DEP1 = dep(A1)
DEP_TOK = dep(TOK_ADA1)
DEP_TOKONLY = dep(TOK_ONLY_1)
DEP_ZERO = dep(ZERO_ENTRY)
WD1 = wd(A1)
WD500 = wd(A500)
WD_TOK = wd(TOK_ONLY_1)
WD_ALLTOK = wd(TOK)

cases = [
    ("deposit: owner adds Ada, output holds balance + amount, datum kept", ctx(A5, DEP1, [OWNER], [cont(A6)]), PARTIES, DEP1, "accept", "accept"),  # SimpleTransferValidator.scala:65-78 all deposit legs hold
    ("deposit: unrelated input and output beside the contract ones", ctx(A5, DEP1, [OWNER], [PK_OUT, cont(A6)], inputs=[own_in(A5), PK_IN]), PARTIES, DEP1, "accept", "accept"),  # SimpleTransferValidator.scala:52-53 only own-credential inputs and outputs count
    ("deposit: native token added together with Ada", ctx(A5, DEP_TOK, [OWNER], [cont(value(6_000_000, (POL, ((b"tok", 1),))))]), PARTIES, DEP_TOK, "accept", "accept"),  # SimpleTransferValidator.scala:73-76 value equality over every asset
    ("deposit: token added to a balance already holding it", ctx(TOK, DEP_TOKONLY, [OWNER], [cont(TOK_PLUS_TOK)]), PARTIES, DEP_TOKONLY, "accept", "accept"),  # SimpleTransferValidator.scala:73-76 balance + amount per asset
    ("deposit: contract output carries a staking credential", ctx(A5, DEP1, [OWNER], [cont(A6, addr=STAKED)]), PARTIES, DEP1, "accept", "accept"),  # SimpleTransferValidator.scala:53 outputs are found by payment credential only
    ("deposit: signers list holds the owner among others", ctx(A5, DEP1, [STRANGER, OWNER], [cont(A6)]), PARTIES, DEP1, "accept", "accept"),  # SimpleTransferValidator.scala:65 isSignedBy membership
    ("deposit: input at another script address is not an own input", ctx(A5, DEP1, [OWNER], [cont(A6)], inputs=[own_in(A5), OTHER_SCRIPT_IN]), PARTIES, DEP1, "accept", "accept"),  # SimpleTransferValidator.scala:52 inputs are found by own credential
    ("deposit: recipient signs", ctx(A5, DEP1, [RECIPIENT], [cont(A6)]), PARTIES, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:65 Deposit must be signed by owner
    ("deposit: unsigned", ctx(A5, DEP1, [], [cont(A6)]), PARTIES, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:65 Deposit must be signed by owner
    ("deposit: zero amount", ctx(A5, dep(EMPTY), [OWNER], [cont(A5)]), PARTIES, dep(EMPTY), "reject", "reject"),  # SimpleTransferValidator.scala:66 amount.isPositive needs a non-zero value
    ("deposit: negative amount", ctx(A5, dep(NEG), [OWNER], [cont(value(4_000_000))]), PARTIES, dep(NEG), "reject", "reject"),  # SimpleTransferValidator.scala:66 Negative amount
    ("deposit: amount with a zero token entry", ctx(A5, DEP_ZERO, [OWNER], [cont(value(6_000_000))]), PARTIES, DEP_ZERO, "reject", "reject"),  # SimpleTransferValidator.scala:66 isPositive needs every quantity above zero
    ("deposit: output one lovelace short", ctx(A5, DEP1, [OWNER], [cont(value(5_999_999))]), PARTIES, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:73-76 incorrect amount
    ("deposit: output one lovelace over", ctx(A5, DEP1, [OWNER], [cont(value(6_000_001))]), PARTIES, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:73-76 equality, not a lower bound
    ("deposit: token amount missing from the output", ctx(A5, DEP_TOK, [OWNER], [cont(A6)]), PARTIES, DEP_TOK, "reject", "reject"),  # SimpleTransferValidator.scala:73-76 value equality over every asset
    ("deposit: output keeps an extra foreign token", ctx(A5, DEP1, [OWNER], [cont(value(6_000_000, (POL2, ((b"zzz", 1),))))]), PARTIES, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:73-76 value equality over every asset
    ("deposit: no contract output", ctx(A5, DEP1, [OWNER], [PK_OUT]), PARTIES, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:68-71 exactly one own output
    ("deposit: two contract outputs", ctx(A5, DEP1, [OWNER], [cont(A5), cont(A1)]), PARTIES, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:58-61 at most one own output
    ("deposit: contract output datum changed", ctx(A5, DEP1, [OWNER], [cont(A6, datum=INLINE_O)]), PARTIES, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:77-78 Output datum changed
    ("deposit: contract output without datum", ctx(A5, DEP1, [OWNER], [cont(A6, datum=NO_DATUM)]), PARTIES, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:77-78 Output datum changed
    ("deposit: contract output with a datum hash", ctx(A5, DEP1, [OWNER], [cont(A6, datum=DH)]), PARTIES, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:77-78 inline datum required
    ("deposit: second input at the contract credential", ctx(A5, DEP1, [OWNER], [cont(A6)], inputs=[own_in(A5), SECOND_OWN_IN]), PARTIES, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:57 exactly one own input
    ("deposit: own input missing from the inputs", ctx(A5, DEP1, [OWNER], [cont(A6)], inputs=FOREIGN_IN_ONLY), PARTIES, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:50 findOwnInputOrFail
    ("deposit: spent output has no datum", ctx(A5, DEP1, [OWNER], [cont(A6)], datum_present=False), None, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:48 Datum not found
    ("deposit: spent datum is one field short", ctx(A5, DEP1, [OWNER], [cont(A6)], datum=D_SHORT), D_SHORT, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:12-16 Parties has two fields
    ("withdraw: recipient takes half, remainder stays with the datum", ctx(A1000, WD500, [RECIPIENT], [PK_OUT, cont(A500)]), PARTIES, WD500, "accept", "accept"),  # SimpleTransferValidator.scala:85-97 remainder output
    ("withdraw: recipient takes everything, no contract output", ctx(A500, WD500, [RECIPIENT], [PK_OUT]), PARTIES, WD500, "accept", "accept"),  # SimpleTransferValidator.scala:82-84 withdraw === balance
    ("withdraw: only Ada leaves a balance with a token", ctx(ADA_TOK_BAL, WD1, [RECIPIENT], [cont(ADA_LEFT_TOK)]), PARTIES, WD1, "accept", "accept"),  # SimpleTransferValidator.scala:92-95 balance - withdraw per asset
    ("withdraw: one token unit leaves two tokens and the Ada", ctx(TOK, WD_TOK, [RECIPIENT], [cont(TOK_LEFT)]), PARTIES, WD_TOK, "accept", "accept"),  # SimpleTransferValidator.scala:92-95 token subtraction
    ("withdraw: whole multi-asset balance leaves nothing behind", ctx(TOK, WD_ALLTOK, [RECIPIENT], [PK_OUT]), PARTIES, WD_ALLTOK, "accept", "accept"),  # SimpleTransferValidator.scala:82-84 multi-asset withdraw === balance
    ("withdraw: signers list holds the recipient among others", ctx(A1000, WD500, [STRANGER, RECIPIENT], [cont(A500)]), PARTIES, WD500, "accept", "accept"),  # SimpleTransferValidator.scala:80 isSignedBy membership
    ("withdraw: owner signs", ctx(A1000, WD500, [OWNER], [cont(A500)]), PARTIES, WD500, "reject", "reject"),  # SimpleTransferValidator.scala:80 Withdraw must be signed by recipient
    ("withdraw: unsigned", ctx(A1000, WD500, [], [cont(A500)]), PARTIES, WD500, "reject", "reject"),  # SimpleTransferValidator.scala:80 Withdraw must be signed by recipient
    ("withdraw: negative amount", ctx(A1000, wd(NEG), [RECIPIENT], [cont(value(2000))]), PARTIES, wd(NEG), "reject", "reject"),  # SimpleTransferValidator.scala:81 Negative amount
    ("withdraw: zero amount", ctx(A1000, wd(EMPTY), [RECIPIENT], [cont(A1000)]), PARTIES, wd(EMPTY), "reject", "reject"),  # SimpleTransferValidator.scala:81 isPositive needs a non-zero value
    ("withdraw: more than the balance", ctx(A500, wd(value(1500)), [RECIPIENT], [PK_OUT]), PARTIES, wd(value(1500)), "reject", "reject"),  # SimpleTransferValidator.scala:98 Withdraw exceeds balance
    ("withdraw: a token the balance does not hold", ctx(A5, WD_TOK, [RECIPIENT], [cont(A5)]), PARTIES, WD_TOK, "reject", "reject"),  # SimpleTransferValidator.scala:85-98 balance - withdraw is not positive
    ("withdraw: everything but a contract output remains", ctx(A500, WD500, [RECIPIENT], [PK_OUT, cont(A500)]), PARTIES, WD500, "reject", "reject"),  # SimpleTransferValidator.scala:84 Contract own output is not empty
    ("withdraw: partial without a contract output", ctx(A1000, WD500, [RECIPIENT], [PK_OUT]), PARTIES, WD500, "reject", "reject"),  # SimpleTransferValidator.scala:87-90 exactly one own output
    ("withdraw: remainder one lovelace short", ctx(A1000, WD500, [RECIPIENT], [cont(value(499))]), PARTIES, WD500, "reject", "reject"),  # SimpleTransferValidator.scala:92-95 Contract balance is incorrect
    ("withdraw: remainder one lovelace over", ctx(A1000, WD500, [RECIPIENT], [cont(value(501))]), PARTIES, WD500, "reject", "reject"),  # SimpleTransferValidator.scala:92-95 equality, not a lower bound
    ("withdraw: remainder drops the token", ctx(TOK, WD1, [RECIPIENT], [cont(A4)]), PARTIES, WD1, "reject", "reject"),  # SimpleTransferValidator.scala:92-95 value equality over every asset
    ("withdraw: remainder datum changed", ctx(A1000, WD500, [RECIPIENT], [cont(A500, datum=INLINE_O)]), PARTIES, WD500, "reject", "reject"),  # SimpleTransferValidator.scala:96-97 Output datum changed
    ("withdraw: remainder output without datum", ctx(A1000, WD500, [RECIPIENT], [cont(A500, datum=NO_DATUM)]), PARTIES, WD500, "reject", "reject"),  # SimpleTransferValidator.scala:96-97 Output datum changed
    ("withdraw: two contract outputs", ctx(A1000, WD500, [RECIPIENT], [cont(A500), cont(A500)]), PARTIES, WD500, "reject", "reject"),  # SimpleTransferValidator.scala:58-61 at most one own output
    ("withdraw: second input at the contract credential", ctx(A1000, WD500, [RECIPIENT], [cont(A500)], inputs=[own_in(A1000), SECOND_OWN_IN]), PARTIES, WD500, "reject", "reject"),  # SimpleTransferValidator.scala:57 exactly one own input
    ("withdraw: spent output has no datum", ctx(A1000, WD500, [RECIPIENT], [cont(A500)], datum_present=False), None, WD500, "reject", "reject"),  # SimpleTransferValidator.scala:48 Datum not found
    ("redeemer is an integer", ctx(A1000, RED_INT, [OWNER], [cont(A1000)]), PARTIES, RED_INT, "reject", "reject"),  # SimpleTransferValidator.scala:63 redeemer.to[Action] fails
    ("redeemer is a third constructor", ctx(A1000, RED_BAD, [OWNER], [cont(A1000)]), PARTIES, RED_BAD, "reject", "reject"),  # SimpleTransferValidator.scala:19-21 Action has two cases
    ("minting purpose", ctx(A5, DEP1, [OWNER], [cont(A6)], purpose=MINT), None, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:42 only spend is implemented
    ("rewarding purpose", ctx(A5, DEP1, [OWNER], [cont(A6)], purpose=C.rewarding_script_info()), None, DEP1, "reject", "reject"),  # SimpleTransferValidator.scala:42 only spend is implemented
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
