# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-139-plutus-apps-use-case-simple-escrow
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/SimpleEscrow.hs
#   fetched blob sha: 02c22d4f0cf667220842010938b5fa2d29277bf1 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 04399cfeb4f7be6fec3c07ea847261e06601520c09c0b2680e9584102cc0b756 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# SimpleEscrow.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: SimpleEscrow.hs:48-58 KIND EscrowParams Constr 0 [payee: bytes, paying: Value, expecting: Value, deadline: Int] (unstableMakeIsData, :184)
#   redeemer: SimpleEscrow.hs:67-68 KIND Action Redeem = Constr 0 [] | Refund = Constr 1 [] (unstableMakeIsData, :186)
# WIRE-DATUM: Constr(tags=0|1;arity=3|4)|int|none @ SimpleEscrow.hs:48-58
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0)|int @ SimpleEscrow.hs:67-68
#   row 1: SimpleEscrow.hs:119-123
#   row 2: SimpleEscrow.hs:123
#   row 3: SimpleEscrow.hs:121
#   row 4: SimpleEscrow.hs:123
#   row 5: SimpleEscrow.hs:123
#   row 6: SimpleEscrow.hs:123
#   row 7: SimpleEscrow.hs:123
#   row 8: SimpleEscrow.hs:123
#   row 9: SimpleEscrow.hs:121
#   row 10: SimpleEscrow.hs:121
#   row 11: SimpleEscrow.hs:121
#   row 12: SimpleEscrow.hs:112-118
#   row 13: SimpleEscrow.hs:112-118
#   row 14: SimpleEscrow.hs:116
#   row 15: SimpleEscrow.hs:116
#   row 16: SimpleEscrow.hs:116
#   row 17: SimpleEscrow.hs:114
#   row 18: SimpleEscrow.hs:114
#   row 19: SimpleEscrow.hs:114
#   row 20: SimpleEscrow.hs:116
#   row 21: SimpleEscrow.hs:116
#   row 22: SimpleEscrow.hs:116
#   row 23: SimpleEscrow.hs:116
#   row 24: SimpleEscrow.hs:116
#   row 25: SimpleEscrow.hs:116
#   row 26: SimpleEscrow.hs:116
#   row 27: SimpleEscrow.hs:116
#   row 28: SimpleEscrow.hs:116
#   row 29: SimpleEscrow.hs:114
#   row 30: SimpleEscrow.hs:114
#   row 31: SimpleEscrow.hs:114
#   row 32: SimpleEscrow.hs:114
#   row 33: SimpleEscrow.hs:116
#   row 34: SimpleEscrow.hs:67-68
#   row 35: SimpleEscrow.hs:186
#   row 36: SimpleEscrow.hs:184
#   row 37: SimpleEscrow.hs:48-58
#   row 38: SimpleEscrow.hs:184
#   row 39: SimpleEscrow.hs:54
#   row 40: SimpleEscrow.hs:52
#   row 41: SimpleEscrow.hs:106
#   row 42: SimpleEscrow.hs:106
#!/usr/bin/env python3
"""Battery CU-139 plutus-apps SimpleEscrow (Wave 3c-3 open-world re-expression).

Oracle: pinned original SimpleEscrow.hs @ dbafa0ff, validate (SimpleEscrow.hs:108-126)
over EscrowParams (:48-58, unstableMakeIsData :184) and Action (:67-68, :186).
Redeem (:112-118) accepts iff deadline `after` txInfoValidRange (:114: plutus
Interval.after, upperBound deadline > the range upper bound, so the range must
end strictly before the deadline; an unbounded upper end fails) AND
valuePaidTo txInfo payee `geq` expecting (:116: the sum of every output whose
credential is the payee's public key, compared per asset against the expecting
Value). Refund (:119-126) accepts iff the payee signed (:121) AND
(deadline - 1) `before` txInfoValidRange (:123: plutus Interval.before,
lowerBound (deadline - 1) < the range lower bound). The Interval.after and
Interval.before definitions are plutus-ledger-api code outside the pinned
bytes; those verdicts are source-derived from them. The original is a Plutus V2
script (:33,106) and these rows feed the V3 wire, so every verdict is a
source-derived oracle, not an execution of the original on this wire.
Datum-less spends and datums with more than four fields are not fed.
Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
The unread non-Value paying field, disclosed in Wave 3c-3, now rejects on
both sides (the artifact reads every paying entry). An open lower bound one
before the deadline also agrees: Interval.before compares inclusive lower
bounds, so an open point 999 is the inclusive point 1000 and (deadline - 1)
is before that range (SimpleEscrow.hs:123).
denominators count honored rows only: acc=15/15 rej=27/27 disclosed=0 rows=42.
"""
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
UNIT = "CU-139-plutus-apps-use-case-simple-escrow"
TAG = "cu139"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

PAYEE = bytes.fromhex("11" * 28)
OTHER = bytes.fromhex("44" * 28)
SCRIPT = bytes.fromhex("5c" * 28)
WALLET = bytes.fromhex("99" * 28)
CUR = bytes.fromhex("77" * 28)
OTHER_CUR = bytes.fromhex("66" * 28)
TOK = b"tok"
TXID = bytes.fromhex("aa" * 32)
FEEID = bytes.fromhex("ee" * 32)
DEADLINE = 1000


def value(lovelace=0, *assets):
    """Value Map: the Ada entry (when non-zero) first, then (policy, name, qty) sorted by policy."""
    pairs = []
    if lovelace:
        pairs.append((C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),))))
    for pol, name, q in sorted(assets):
        pairs.append((C.b(pol), C.Map(((C.b(name), C.i(q)),))))
    return C.Map(tuple(pairs))


PAYING = value(10_000_000)
EXPECTING = value(5_000_000, (CUR, TOK, 3))


def params(payee=PAYEE, paying=PAYING, expecting=EXPECTING, deadline=DEADLINE):
    """EscrowParams = Constr 0 [payee, paying, expecting, deadline] (SimpleEscrow.hs:48-58, :184)."""
    return C.Constr(0, (C.b(payee), paying, expecting, C.i(deadline)))


D0 = params()
REDEEM = C.Constr(0, ())
REFUND = C.Constr(1, ())


def pk_out(val, pkh=PAYEE):
    addr = C.Constr(0, (C.Constr(0, (C.b(pkh),)), C.nothing()))
    return C.Constr(0, (addr, val, C.Constr(0, ()), C.nothing()))


def script_out(val, h=SCRIPT):
    addr = C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))
    return C.Constr(0, (addr, val, C.Constr(0, ()), C.nothing()))


OWN = C.Constr(0, (C.tx_out_ref(TXID, 0), script_out(PAYING)))


def rng(lo, hi):
    """Interval from (extended, closed) pairs."""
    return C.Constr(0, (C.bound(*lo), C.bound(*hi)))


def fin(t, closed=True):
    return (C.finite(t), closed)


NEG = (C.Constr(0, ()), True)
POS = (C.pos_inf(), True)
# A ledger-shaped window before the deadline: [10, 900).
EARLY = rng(fin(10), fin(900, False))


def sctx(redeemer=REDEEM, dat=D0, validity=EARLY, outputs=(), signers=(), purpose=None):
    info = C.tx_info(inputs=[OWN], outputs=list(outputs), signatories=list(signers),
                     validity=validity, tx_id=FEEID)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, redeemer, si)


PAID = [pk_out(value(5_000_000, (CUR, TOK, 3)))]
AFTER = rng(fin(DEADLINE), POS)

cases = [
    ("refund at the deadline", sctx(REFUND, validity=AFTER, signers=[PAYEE]), D0, REFUND, "accept", "accept"),  # SimpleEscrow.hs:119-123 payee signed, (1000-1) before the range [1000,+inf)
    ("refund well after, bounded range", sctx(REFUND, validity=rng(fin(1500), fin(1600, False)), signers=[PAYEE]), D0, REFUND, "accept", "accept"),  # SimpleEscrow.hs:123 lower bound 1500 is past 999
    ("refund, payee among other signers", sctx(REFUND, validity=AFTER, signers=[OTHER, PAYEE]), D0, REFUND, "accept", "accept"),  # SimpleEscrow.hs:121 txSignedBy looks through every signatory
    ("refund with an open lower bound at the deadline", sctx(REFUND, validity=rng(fin(DEADLINE, False), POS), signers=[PAYEE]), D0, REFUND, "accept", "accept"),  # SimpleEscrow.hs:123 raw lower point 1000 is past 999
    ("refund one tick early", sctx(REFUND, validity=rng(fin(DEADLINE - 1), POS), signers=[PAYEE]), D0, REFUND, "reject", "reject"),  # SimpleEscrow.hs:123 lower bound 999 is not past 999
    ("refund with an open lower bound one before the deadline", sctx(REFUND, validity=rng(fin(DEADLINE - 1, False), POS), signers=[PAYEE]), D0, REFUND, "accept", "accept"),  # SimpleEscrow.hs:123 Interval.before compares inclusive lower bounds, so an open lower at deadline-1 is the next tick and (deadline-1) is before the range
    ("refund with no lower bound", sctx(REFUND, validity=rng(NEG, fin(5000, False)), signers=[PAYEE]), D0, REFUND, "reject", "reject"),  # SimpleEscrow.hs:123 an unbounded lower end is not past 999
    ("refund inside the pre-deadline window", sctx(REFUND, validity=EARLY, signers=[PAYEE]), D0, REFUND, "reject", "reject"),  # SimpleEscrow.hs:123 lower bound 10 is not past 999
    ("refund signed by a stranger", sctx(REFUND, validity=AFTER, signers=[OTHER]), D0, REFUND, "reject", "reject"),  # SimpleEscrow.hs:121 the payee did not sign
    ("refund with no signatures", sctx(REFUND, validity=AFTER), D0, REFUND, "reject", "reject"),  # SimpleEscrow.hs:121 the payee did not sign
    ("refund paid but unsigned", sctx(REFUND, validity=AFTER, outputs=PAID), D0, REFUND, "reject", "reject"),  # SimpleEscrow.hs:121 refund does not read payments, the signature is missing
    ("redeem, payee paid in full inside the window", sctx(REDEEM, outputs=PAID), D0, REDEEM, "accept", "accept"),  # SimpleEscrow.hs:112-118 range [10,900) ends before 1000 and valuePaidTo geq expecting
    ("redeem needs no signature", sctx(REDEEM, outputs=PAID, signers=[]), D0, REDEEM, "accept", "accept"),  # SimpleEscrow.hs:112-118 redeem reads the range and payments only
    ("redeem, overpaid with an extra asset", sctx(REDEEM, outputs=[pk_out(value(9_000_000, (CUR, TOK, 5), (OTHER_CUR, b"x", 1)))]), D0, REDEEM, "accept", "accept"),  # SimpleEscrow.hs:116 geq holds for 9 >= 5 and 5 >= 3
    ("redeem, payment split over two outputs", sctx(REDEEM, outputs=[pk_out(value(2_000_000, (CUR, TOK, 1))), pk_out(value(3_000_000, (CUR, TOK, 2)))]), D0, REDEEM, "accept", "accept"),  # SimpleEscrow.hs:116 valuePaidTo sums every output at the payee key
    ("redeem, payee paid alongside other outputs", sctx(REDEEM, outputs=[pk_out(value(7_000_000), OTHER), PAID[0], script_out(value(1_000_000))]), D0, REDEEM, "accept", "accept"),  # SimpleEscrow.hs:116 other outputs do not matter to geq
    ("redeem, closed upper bound one before the deadline", sctx(REDEEM, validity=rng(fin(10), fin(DEADLINE - 1)), outputs=PAID), D0, REDEEM, "accept", "accept"),  # SimpleEscrow.hs:114 upper 999 closed: 1000 > 999
    ("redeem, open upper bound at the deadline", sctx(REDEEM, validity=rng(fin(10), fin(DEADLINE, False)), outputs=PAID), D0, REDEEM, "accept", "accept"),  # SimpleEscrow.hs:114 the open end 1000 keeps the range below 1000
    ("redeem, range with no lower bound", sctx(REDEEM, validity=rng(NEG, fin(900)), outputs=PAID), D0, REDEEM, "accept", "accept"),  # SimpleEscrow.hs:114 after reads the upper end only
    ("redeem, empty expecting value", sctx(REDEEM, dat=params(expecting=value())), params(expecting=value()), REDEEM, "accept", "accept"),  # SimpleEscrow.hs:116 anything geq the empty value
    ("redeem, Ada-only expecting", sctx(REDEEM, dat=params(expecting=value(5_000_000)), outputs=[pk_out(value(5_000_000))]), params(expecting=value(5_000_000)), REDEEM, "accept", "accept"),  # SimpleEscrow.hs:116 exactly the expected Ada
    ("redeem, Ada short by one", sctx(REDEEM, outputs=[pk_out(value(4_999_999, (CUR, TOK, 3)))]), D0, REDEEM, "reject", "reject"),  # SimpleEscrow.hs:116 4999999 < 5000000
    ("redeem, token short by one", sctx(REDEEM, outputs=[pk_out(value(5_000_000, (CUR, TOK, 2)))]), D0, REDEEM, "reject", "reject"),  # SimpleEscrow.hs:116 token 2 < 3
    ("redeem, token missing", sctx(REDEEM, outputs=[pk_out(value(9_000_000))]), D0, REDEEM, "reject", "reject"),  # SimpleEscrow.hs:116 the expecting token is absent
    ("redeem, same token name under another policy", sctx(REDEEM, outputs=[pk_out(value(5_000_000, (OTHER_CUR, TOK, 3)))]), D0, REDEEM, "reject", "reject"),  # SimpleEscrow.hs:116 the asset class names the policy
    ("redeem, nothing paid", sctx(REDEEM, outputs=[pk_out(value(9_000_000), WALLET)]), D0, REDEEM, "reject", "reject"),  # SimpleEscrow.hs:116 no output pays the payee
    ("redeem, no outputs at all", sctx(REDEEM), D0, REDEEM, "reject", "reject"),  # SimpleEscrow.hs:116 valuePaidTo is empty
    ("redeem, paid to a script credential", sctx(REDEEM, outputs=[script_out(value(5_000_000, (CUR, TOK, 3)), PAYEE)]), D0, REDEEM, "reject", "reject"),  # SimpleEscrow.hs:116 valuePaidTo counts public-key credentials only
    ("redeem at the deadline, closed upper bound", sctx(REDEEM, validity=rng(fin(10), fin(DEADLINE)), outputs=PAID), D0, REDEEM, "reject", "reject"),  # SimpleEscrow.hs:114 upper 1000 closed: 1000 > 1000 fails
    ("redeem, open upper bound past the deadline", sctx(REDEEM, validity=rng(fin(10), fin(DEADLINE + 1, False)), outputs=PAID), D0, REDEEM, "reject", "reject"),  # SimpleEscrow.hs:114 the range reaches 1000
    ("redeem after the deadline", sctx(REDEEM, validity=rng(fin(1500), fin(1600)), outputs=PAID), D0, REDEEM, "reject", "reject"),  # SimpleEscrow.hs:114 the range lies past the deadline
    ("redeem, unbounded upper end", sctx(REDEEM, validity=rng(fin(10), POS), outputs=PAID), D0, REDEEM, "reject", "reject"),  # SimpleEscrow.hs:114 no finite upper bound is below the deadline
    ("redeem, signed but unpaid", sctx(REDEEM, signers=[PAYEE]), D0, REDEEM, "reject", "reject"),  # SimpleEscrow.hs:116 a signature does not stand in for payment
    ("redeemer constructor 2", sctx(C.Constr(2, ()), validity=AFTER, signers=[PAYEE], outputs=PAID), D0, C.Constr(2, ()), "reject", "reject"),  # SimpleEscrow.hs:67-68 Action has two constructors
    ("integer redeemer", sctx(C.i(1), validity=AFTER, signers=[PAYEE], outputs=PAID), D0, C.i(1), "reject", "reject"),  # SimpleEscrow.hs:186 the redeemer decodes as an Action constructor
    ("integer datum", sctx(REFUND, dat=C.i(3), validity=AFTER, signers=[PAYEE]), C.i(3), REFUND, "reject", "reject"),  # SimpleEscrow.hs:184 the datum decodes as EscrowParams
    ("datum with a missing deadline field", sctx(REFUND, dat=C.Constr(0, (C.b(PAYEE), PAYING, EXPECTING)), validity=AFTER, signers=[PAYEE]), C.Constr(0, (C.b(PAYEE), PAYING, EXPECTING)), REFUND, "reject", "reject"),  # SimpleEscrow.hs:48-58 EscrowParams has four fields
    ("datum with constructor tag 1", sctx(REFUND, dat=C.Constr(1, (C.b(PAYEE), PAYING, EXPECTING, C.i(DEADLINE))), validity=AFTER, signers=[PAYEE]), C.Constr(1, (C.b(PAYEE), PAYING, EXPECTING, C.i(DEADLINE))), REFUND, "reject", "reject"),  # SimpleEscrow.hs:184 EscrowParams is Constr 0
    ("datum with a non-Value expecting", sctx(REDEEM, dat=params(expecting=C.i(5)), outputs=PAID), params(expecting=C.i(5)), REDEEM, "reject", "reject"),  # SimpleEscrow.hs:54 expecting decodes as a Value
    ("refund, datum with a non-Value paying", sctx(REFUND, dat=params(paying=C.i(5)), validity=AFTER, signers=[PAYEE]), params(paying=C.i(5)), REFUND, "reject", "reject"),  # SimpleEscrow.hs:52 the typed decode rejects a non-Value paying though validate never reads it; the artifact folds over paying once so the decode fires
    ("minting purpose", sctx(REFUND, validity=AFTER, signers=[PAYEE], purpose=C.minting_script_info(CUR)), None, REFUND, "reject", "reject"),  # SimpleEscrow.hs:106 the wrapped validator is a spending validator only
    ("rewarding purpose", sctx(REFUND, validity=AFTER, signers=[PAYEE], purpose=C.rewarding_script_info()), None, REFUND, "reject", "reject"),  # SimpleEscrow.hs:106 the wrapped validator is a spending validator only
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
