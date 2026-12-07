# PROVENANCE (Wave 3a, mechanically checked):
#   unit: CU-018-cardano-foundation-template-escrow-scalu
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : escrow/fullstack/scalus/EscrowValidator.scala
#   fetched blob sha: 36f669c97c4c5874f12a1bd4f38af21a3b7b0ff1 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 0f01f2ac3e639e613358d014a935a594b116d748376edb8d837932c27f66ca1a (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# EscrowValidator.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: EscrowValidator.scala:14-20 KIND case class Config { seller: PubKeyHash, buyer: PubKeyHash, escrowAmount: Lovelace, initializationAmount: Lovelace } (Constr tag 0 arity 4)
#   redeemer: EscrowValidator.scala:28-31 KIND enum Action: Deposit Constr 0 | Pay Constr 1 | Refund Constr 2 (nullary)
# WIRE-DATUM: Constr(tags=0;arity=4)|int|none @ EscrowValidator.scala:14-20
# WIRE-REDEEMER: Constr(tags=0|1|2|3;arity=0)|int @ EscrowValidator.scala:28-31
#   row 1: EscrowValidator.scala:76-109
#   row 2: EscrowValidator.scala:81-88
#   row 3: EscrowValidator.scala:56-57
#   row 4: EscrowValidator.scala:76-79
#   row 5: EscrowValidator.scala:56
#   row 6: EscrowValidator.scala:117-147
#   row 7: EscrowValidator.scala:142-147
#   row 8: EscrowValidator.scala:57
#   row 9: EscrowValidator.scala:155-183
#   row 10: EscrowValidator.scala:180-183
#   row 11: EscrowValidator.scala:76-79
#   row 12: EscrowValidator.scala:90-93
#   row 13: EscrowValidator.scala:95-100
#   row 14: EscrowValidator.scala:95-100
#   row 15: EscrowValidator.scala:85
#   row 16: EscrowValidator.scala:85
#   row 17: EscrowValidator.scala:88
#   row 18: EscrowValidator.scala:88
#   row 19: EscrowValidator.scala:104-107
#   row 20: EscrowValidator.scala:104-107
#   row 21: EscrowValidator.scala:108
#   row 22: EscrowValidator.scala:108
#   row 23: EscrowValidator.scala:137-140
#   row 24: EscrowValidator.scala:127-130
#   row 25: EscrowValidator.scala:132-135
#   row 26: EscrowValidator.scala:142-147
#   row 27: EscrowValidator.scala:142-147
#   row 28: EscrowValidator.scala:117-120
#   row 29: EscrowValidator.scala:175-178
#   row 30: EscrowValidator.scala:180-183
#   row 31: EscrowValidator.scala:180-183
#   row 32: EscrowValidator.scala:165-168
#   row 33: EscrowValidator.scala:170-173
#   row 34: EscrowValidator.scala:155-158
#   row 35: EscrowValidator.scala:51
#   row 36: EscrowValidator.scala:14-20
#   row 37: EscrowValidator.scala:28-31
#   row 38: EscrowValidator.scala:53
#   row 39: EscrowValidator.scala:54
#   row 40: EscrowValidator.scala:45-50
#   row 41: EscrowValidator.scala:45-50
#   row 42: EscrowValidator.scala:45-50
#   row 43: EscrowValidator.scala:45-50
#   row 44: EscrowValidator.scala:45-50
#!/usr/bin/env python3
"""Battery CU-018 escrow (Scalus), PARTIAL (Wave 3a open-world re-expression).

Oracle: pinned original EscrowValidator.scala @ cbc86fc5: spend (:45-67)
requires the datum (:51), decodes it as Config and the redeemer as Action
(:52-53), resolves the own input (:54-56), sums the lovelace of the inputs
at the own credential (:57), then dispatches Deposit (:69-110), Pay
(:112-148) and Refund (:150-184). Only spend is overridden, so every other
purpose is rejected by the Validator base class.

Dual-verdict rows: each row carries the ORIGINAL's verdict (derived by
hand from the cited source lines) and the ARTIFACT's documented verdict;
the harness asserts the artifact behaves as documented at default and
-O1. Rows feed well-formed Config datums and Action redeemers; the
malformed-shape rows are the shapes whose Data decode fails in the source
(an integer datum, an integer redeemer, an Action tag past Refund).
"""
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-018-cardano-foundation-template-escrow-scalu"
TAG = "cu018"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

SELLER = bytes([0x11]) * 28
BUYER = bytes([0x22]) * 28
EXT = bytes([0xee]) * 28
SCR = bytes([0x5c]) * 28
OTHER = bytes([0x7d]) * 28
ESC = 50_000_000
INIT = 2_000_000
FULL = ESC + INIT
TXID = bytes.fromhex("dd" * 32)
INID = bytes.fromhex("ab" * 32)

def cfg(seller=SELLER, buyer=BUYER, esc=ESC, init=INIT):
    return C.Constr(0, (C.b(seller), C.b(buyer), C.i(esc), C.i(init)))

DATUM = cfg()
DEPOSIT = C.Constr(0, ())
PAY = C.Constr(1, ())
REFUND = C.Constr(2, ())

def key_addr(h):
    return C.ledger_address(h)

def script_addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))

INLINE = lambda d: C.Constr(2, (d,))
NO_DATUM = C.Constr(0, ())
HASHED = C.Constr(1, (C.b(bytes([3]) * 32),))

def txout(addr, lovelace, datum=NO_DATUM):
    return C.Constr(0, (addr, C.ada_value(lovelace), datum, C.nothing()))

def txin(idx, addr, lovelace, datum=NO_DATUM):
    return C.Constr(0, (C.tx_out_ref(INID, idx), txout(addr, lovelace, datum)))

def ctx(ins, outs, signers, datum, redeemer, own=0, purpose=None):
    info = C.tx_info(inputs=[txin(n, a, v, d) for n, (a, v, d) in enumerate(ins)],
                     outputs=[txout(a, v, d) for a, v, d in outs], fee=200000,
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(INID, own, datum)
    return C.script_context(info, redeemer, si)

S = script_addr(SCR)
KS, KB, KE = key_addr(SELLER), key_addr(BUYER), key_addr(EXT)
MINT = C.minting_script_info(bytes([5]) * 28)

def i3(a, v):
    return (a, v, NO_DATUM)

def o3(a, v, d=NO_DATUM):
    return (a, v, d)

# Deposit transaction: the contract UTxO (init amount) plus the buyer's
# funding input; one contract output with the datum inline, one buyer output.
DIN = [(S, INIT, INLINE(DATUM)), i3(KB, 60_000_000)]
DOUT = [o3(S, FULL, INLINE(DATUM)), o3(KB, 7_000_000)]
# Pay/Refund transactions: the funded contract UTxO.
FIN = [(S, FULL, INLINE(DATUM))]

cases = [
    ("deposit: buyer signs, one contract + one buyer output", ctx(DIN, DOUT, [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "accept", "accept"),  # EscrowValidator.scala:76-109 deposit legs
    ("deposit with an extra output to a third party", ctx(DIN, DOUT + [o3(KE, 1_000_000)], [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "accept", "accept"),  # EscrowValidator.scala:81-88 other outputs unconstrained
    ("deposit with two contract inputs 1M + 1M", ctx([(S, 1_000_000, INLINE(DATUM)), (S, 1_000_000, NO_DATUM), i3(KB, 60_000_000)], DOUT, [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "accept", "accept"),  # EscrowValidator.scala:56-57 balance sums contract inputs
    ("deposit with extra signers", ctx(DIN, DOUT, [SELLER, BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "accept", "accept"),  # EscrowValidator.scala:76-79 isSignedBy membership
    ("deposit with a foreign input", ctx(DIN + [i3(KE, 5_000_000)], DOUT, [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "accept", "accept"),  # EscrowValidator.scala:56 only contract inputs count
    ("pay: buyer signs, seller gets full, buyer paid", ctx(FIN, [o3(KS, FULL), o3(KB, 1_000_000)], [BUYER], DATUM, PAY), DATUM, PAY, "accept", "accept"),  # EscrowValidator.scala:117-147 pay legs
    ("pay with seller paid by two outputs", ctx(FIN, [o3(KS, 30_000_000), o3(KS, 22_000_000), o3(KB, 1_000_000)], [BUYER], DATUM, PAY), DATUM, PAY, "accept", "accept"),  # EscrowValidator.scala:142-147 seller outputs summed
    ("pay with two contract inputs 50M + 2M", ctx([(S, 50_000_000, INLINE(DATUM)), (S, 2_000_000, NO_DATUM)], [o3(KS, FULL), o3(KB, 1_000_000)], [BUYER], DATUM, PAY), DATUM, PAY, "accept", "accept"),  # EscrowValidator.scala:57 balance sums contract inputs
    ("refund: seller signs, buyer gets escrow, seller paid", ctx(FIN, [o3(KB, ESC), o3(KS, 2_000_000)], [SELLER], DATUM, REFUND), DATUM, REFUND, "accept", "accept"),  # EscrowValidator.scala:155-183 refund legs
    ("refund with buyer paid by two outputs", ctx(FIN, [o3(KB, 30_000_000), o3(KB, 20_000_000), o3(KS, 2_000_000)], [SELLER], DATUM, REFUND), DATUM, REFUND, "accept", "accept"),  # EscrowValidator.scala:180-183 buyer outputs summed
    ("deposit: seller signs instead of buyer", ctx(DIN, DOUT, [SELLER], DATUM, DEPOSIT), DATUM, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:76-79 buyer must sign
    ("deposit: contract input 3M (not init amount)", ctx([(S, 3_000_000, INLINE(DATUM)), i3(KB, 60_000_000)], DOUT, [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:90-93 balance equals init amount
    ("deposit: contract output 51M", ctx(DIN, [o3(S, 51_000_000, INLINE(DATUM)), o3(KB, 7_000_000)], [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:95-100 output holds escrow plus init
    ("deposit: contract output 53M", ctx(DIN, [o3(S, 53_000_000, INLINE(DATUM)), o3(KB, 7_000_000)], [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:95-100 exact amount
    ("deposit: two contract outputs", ctx(DIN, [o3(S, FULL, INLINE(DATUM)), o3(S, 1_000_000, INLINE(DATUM)), o3(KB, 7_000_000)], [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:85 exactly one contract output
    ("deposit: no contract output", ctx(DIN, [o3(KB, 60_000_000)], [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:85 exactly one contract output
    ("deposit: two buyer outputs", ctx(DIN, DOUT + [o3(KB, 1_000_000)], [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:88 exactly one buyer output
    ("deposit: no buyer output", ctx(DIN, [o3(S, FULL, INLINE(DATUM))], [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:88 exactly one buyer output
    ("deposit: output datum escrow amount changed", ctx(DIN, [o3(S, FULL, INLINE(cfg(esc=ESC + 1))), o3(KB, 7_000_000)], [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:104-107 datum preserved
    ("deposit: output datum seller changed", ctx(DIN, [o3(S, FULL, INLINE(cfg(seller=EXT))), o3(KB, 7_000_000)], [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:104-107 datum preserved
    ("deposit: contract output without a datum", ctx(DIN, [o3(S, FULL, NO_DATUM), o3(KB, 7_000_000)], [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:108 expected inline datum
    ("deposit: contract output with a datum hash", ctx(DIN, [o3(S, FULL, HASHED), o3(KB, 7_000_000)], [BUYER], DATUM, DEPOSIT), DATUM, DEPOSIT, "reject", "reject"),  # EscrowValidator.scala:108 expected inline datum
    ("pay: seller signs instead of buyer", ctx(FIN, [o3(KS, FULL), o3(KB, 1_000_000)], [SELLER], DATUM, PAY), DATUM, PAY, "reject", "reject"),  # EscrowValidator.scala:137-140 only buyer releases
    ("pay: no seller output", ctx(FIN, [o3(KB, FULL)], [BUYER], DATUM, PAY), DATUM, PAY, "reject", "reject"),  # EscrowValidator.scala:127-130 seller outputs non-empty
    ("pay: no buyer output", ctx(FIN, [o3(KS, FULL)], [BUYER], DATUM, PAY), DATUM, PAY, "reject", "reject"),  # EscrowValidator.scala:132-135 buyer outputs non-empty
    ("pay: seller gets 51M", ctx(FIN, [o3(KS, 51_000_000), o3(KB, 1_000_000)], [BUYER], DATUM, PAY), DATUM, PAY, "reject", "reject"),  # EscrowValidator.scala:142-147 exact amount
    ("pay: seller gets 53M", ctx(FIN, [o3(KS, 53_000_000), o3(KB, 1_000_000)], [BUYER], DATUM, PAY), DATUM, PAY, "reject", "reject"),  # EscrowValidator.scala:142-147 exact amount
    ("pay: contract holds only the init amount", ctx([(S, INIT, INLINE(DATUM))], [o3(KS, FULL), o3(KB, 1_000_000)], [BUYER], DATUM, PAY), DATUM, PAY, "reject", "reject"),  # EscrowValidator.scala:117-120 fully funded
    ("refund: buyer signs instead of seller", ctx(FIN, [o3(KB, ESC), o3(KS, 2_000_000)], [BUYER], DATUM, REFUND), DATUM, REFUND, "reject", "reject"),  # EscrowValidator.scala:175-178 only seller refunds
    ("refund: buyer gets 49M", ctx(FIN, [o3(KB, 49_000_000), o3(KS, 3_000_000)], [SELLER], DATUM, REFUND), DATUM, REFUND, "reject", "reject"),  # EscrowValidator.scala:180-183 exact escrow amount
    ("refund: buyer gets the full 52M", ctx(FIN, [o3(KB, FULL), o3(KS, 1_000_000)], [SELLER], DATUM, REFUND), DATUM, REFUND, "reject", "reject"),  # EscrowValidator.scala:180-183 exact escrow amount
    ("refund: no seller output", ctx(FIN, [o3(KB, ESC)], [SELLER], DATUM, REFUND), DATUM, REFUND, "reject", "reject"),  # EscrowValidator.scala:165-168 seller outputs non-empty
    ("refund: no buyer output", ctx(FIN, [o3(KS, FULL)], [SELLER], DATUM, REFUND), DATUM, REFUND, "reject", "reject"),  # EscrowValidator.scala:170-173 buyer outputs non-empty
    ("refund: contract holds only the init amount", ctx([(S, INIT, INLINE(DATUM))], [o3(KB, ESC), o3(KS, 2_000_000)], [SELLER], DATUM, REFUND), DATUM, REFUND, "reject", "reject"),  # EscrowValidator.scala:155-158 fully funded
    ("pay: datum-less spend", ctx(FIN, [o3(KS, FULL), o3(KB, 1_000_000)], [BUYER], None, PAY), None, PAY, "reject", "reject"),  # EscrowValidator.scala:51 datum required
    ("pay: integer datum", ctx(FIN, [o3(KS, FULL), o3(KB, 1_000_000)], [BUYER], C.i(7), PAY), C.i(7), PAY, "reject", "reject"),  # EscrowValidator.scala:14-20 datum decodes as Config (:52)
    ("redeemer Action tag 3", ctx(FIN, [o3(KS, FULL), o3(KB, 1_000_000)], [BUYER], DATUM, C.Constr(3, ())), DATUM, C.Constr(3, ()), "reject", "reject"),  # EscrowValidator.scala:28-31 no such Action
    ("redeemer integer", ctx(FIN, [o3(KS, FULL), o3(KB, 1_000_000)], [BUYER], DATUM, C.i(1)), DATUM, C.i(1), "reject", "reject"),  # EscrowValidator.scala:53 redeemer decodes as Action
    ("own input missing from the inputs", ctx(FIN, [o3(KS, FULL), o3(KB, 1_000_000)], [BUYER], DATUM, PAY, own=9), DATUM, PAY, "reject", "reject"),  # EscrowValidator.scala:54 findOwnInputOrFail
    ("pay under minting purpose", ctx(FIN, [o3(KS, FULL), o3(KB, 1_000_000)], [BUYER], DATUM, PAY, purpose=MINT), None, PAY, "reject", "reject"),  # EscrowValidator.scala:45-50 only spend is overridden
    ("pay under rewarding purpose", ctx(FIN, [o3(KS, FULL), o3(KB, 1_000_000)], [BUYER], DATUM, PAY, purpose=C.rewarding_script_info()), None, PAY, "reject", "reject"),  # EscrowValidator.scala:45-50 only spend is overridden
    ("pay under certifying purpose", ctx(FIN, [o3(KS, FULL), o3(KB, 1_000_000)], [BUYER], DATUM, PAY, purpose=C.certifying_script_info()), None, PAY, "reject", "reject"),  # EscrowValidator.scala:45-50 only spend is overridden
    ("pay under voting purpose", ctx(FIN, [o3(KS, FULL), o3(KB, 1_000_000)], [BUYER], DATUM, PAY, purpose=C.voting_script_info()), None, PAY, "reject", "reject"),  # EscrowValidator.scala:45-50 only spend is overridden
    ("pay under proposing purpose", ctx(FIN, [o3(KS, FULL), o3(KB, 1_000_000)], [BUYER], DATUM, PAY, purpose=C.proposing_script_info()), None, PAY, "reject", "reject"),  # EscrowValidator.scala:45-50 only spend is overridden
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
