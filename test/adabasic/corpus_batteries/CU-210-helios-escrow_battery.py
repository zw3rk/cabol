# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-210-helios-escrow
#   original: PiotrNap/escrow-smart-contract @ e037ac7ea8543eae147bdcb7aedf35d3350062a7 : src/Escrow/helios/EscrowContract.hl
#   fetched blob sha: c9fdce19b3c0cc1b0e528d84beae63728e842176 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 446be0e8d4fe57858d08f580576e81a002746d45efcf5d15aef7c1e54ca01f65 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# EscrowContract.hl; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: EscrowContract.hl:5-14 KIND struct Datum {beneficiaryPkh, benefactorPkh, releaseDate, cancelFee, cancelWindowStart, cancelWindowEnd, createdAt, paymentTokens} as a bare 8-item Data list (Helios struct ABI, not a Constr)
#   redeemer: EscrowContract.hl:21-30 KIND enum Redeemer Cancel = Constr 0 [txId, utxoIdx] | Complete = Constr 1 [txOutIds] | Recycle = Constr 2 [] (Helios enum ABI; a Helios TxId is Constr 0 [bytes], a TxOutId the bare list [txId, utxoIdx])
# WIRE-DATUM: list|int|none @ EscrowContract.hl:5-14
# WIRE-REDEEMER: Constr(tags=0;arity=2)|Constr(tags=1;arity=1)|Constr(tags=2;arity=0)|int @ EscrowContract.hl:21-30
#   row 1: EscrowContract.hl:84-94
#   row 2: EscrowContract.hl:88
#   row 3: EscrowContract.hl:93-96
#   row 4: EscrowContract.hl:91
#   row 5: EscrowContract.hl:91
#   row 6: EscrowContract.hl:91
#   row 7: EscrowContract.hl:98-99
#   row 8: EscrowContract.hl:87-96
#   row 9: EscrowContract.hl:84
#   row 10: EscrowContract.hl:78
#   row 11: EscrowContract.hl:84-86
#   row 12: EscrowContract.hl:70
#   row 13: EscrowContract.hl:79-82
#   row 14: EscrowContract.hl:91
#   row 15: EscrowContract.hl:79-82
#   row 16: EscrowContract.hl:100-101
#   row 17: EscrowContract.hl:87
#   row 18: EscrowContract.hl:91
#   row 19: EscrowContract.hl:91
#   row 20: EscrowContract.hl:91
#   row 21: EscrowContract.hl:93-94
#   row 22: EscrowContract.hl:93-94
#   row 23: EscrowContract.hl:95-96
#   row 24: EscrowContract.hl:87-96
#   row 25: EscrowContract.hl:98-99
#   row 26: EscrowContract.hl:103-104
#   row 27: EscrowContract.hl:84
#   row 28: EscrowContract.hl:84
#   row 29: EscrowContract.hl:79-82
#   row 30: EscrowContract.hl:79-82
#   row 31: EscrowContract.hl:79-82
#   row 32: EscrowContract.hl:91
#   row 33: EscrowContract.hl:70
#   row 34: EscrowContract.hl:70
#   row 35: EscrowContract.hl:118-125
#   row 36: EscrowContract.hl:120
#   row 37: EscrowContract.hl:125
#   row 38: EscrowContract.hl:122
#   row 39: EscrowContract.hl:122
#   row 40: EscrowContract.hl:108-115
#   row 41: EscrowContract.hl:108-118
#   row 42: EscrowContract.hl:108-115
#   row 43: EscrowContract.hl:108-125
#   row 44: EscrowContract.hl:108-115
#   row 45: EscrowContract.hl:41-45
#   row 46: EscrowContract.hl:46-47
#   row 47: EscrowContract.hl:42-43
#   row 48: EscrowContract.hl:125
#   row 49: EscrowContract.hl:118
#   row 50: EscrowContract.hl:118
#   row 51: EscrowContract.hl:120
#   row 52: EscrowContract.hl:120
#   row 53: EscrowContract.hl:122
#   row 54: EscrowContract.hl:122
#   row 55: EscrowContract.hl:108-115
#   row 56: EscrowContract.hl:125
#   row 57: EscrowContract.hl:125
#   row 58: EscrowContract.hl:125
#   row 59: EscrowContract.hl:125
#   row 60: EscrowContract.hl:46-47
#   row 61: EscrowContract.hl:44-45
#   row 62: EscrowContract.hl:42-43
#   row 63: EscrowContract.hl:125
#   row 64: EscrowContract.hl:70
#   row 65: EscrowContract.hl:129-131
#   row 66: EscrowContract.hl:128-131
#   row 67: EscrowContract.hl:70
#   row 68: EscrowContract.hl:129
#   row 69: EscrowContract.hl:131
#   row 70: EscrowContract.hl:131
#   row 71: EscrowContract.hl:129
#   row 72: EscrowContract.hl:129
#   row 73: EscrowContract.hl:70
#   row 74: EscrowContract.hl:21-30
#   row 75: EscrowContract.hl:5-14
#   row 76: EscrowContract.hl:67
#!/usr/bin/env python3
"""Battery CU-210 Helios escrow (Wave 3d-3 open-world re-expression).

Oracle: pinned src/Escrow/helios/EscrowContract.hl @ e037ac7e. The datum
is the Helios struct Datum as a bare 8-item Data list [beneficiaryPkh,
benefactorPkh, releaseDate, cancelFee, cancelWindowStart,
cancelWindowEnd, createdAt, paymentTokens] (EscrowContract.hl:5-14); the
redeemer is Cancel = Constr 0 [txId, utxoIdx], Complete = Constr 1
[txOutIds] and Recycle = Constr 2 [] (EscrowContract.hl:21-30), a Helios
TxId being Constr 0 [bytes] and a TxOutId the bare list [txId, utxoIdx].
main (EscrowContract.hl:67-133): now = tx.time_range.start is the raw
lower-bound value (infinite bound: no value, every arm rejects);
Cancel (:77-105) needs the named input to exist, cancelWindowEnd > now,
and inside the closed window [cancelWindowStart, cancelWindowEnd] the
benefactor's signature selects the fee arm (benefactor >= the whole
locked value, beneficiary >= max(2000000, lovelace * cancelFee / 100)),
else the beneficiary's signature needs only the refund, else false;
before the window only the refund gates. Complete (:107-126): beneficiary
signs, now > releaseDate, beneficiary >= the sum of the listed inputs
(a filter, each input once), treasury EXACTLY the service fee
(:41-49; zero with a beta-tester token on any input, 3000000 below 300
ada of payout, else zero by integer division). Recycle (:128-131):
treasury signs and now > createdAt + one year. value_sent_to(key) sums
the outputs whose payment credential is the key.

The artifact (open-world AdaBasic SPENDING validator) reads the list
datum by position where each branch uses it, the raw validity interval
for now, and compares the redeemer's inner TxId bytes against the V3
input TxId. The source is a V2 script; the V3 ScriptContext rows feed
its own datum and redeemer wire shapes.

Dual-verdict rows: each row carries the ORIGINAL's verdict (one
EscrowContract.hl cite per row) and the ARTIFACT's documented verdict;
the harness asserts the artifact behaves as documented at default and
-O1. Off-battery (never labelled with an unverified verdict): redeemer
constructor tags outside {0, 1, 2}, ill-typed or over-long datum and
redeemer field lists, duplicate keys in a Value map and a duplicated
out-ref among the inputs (ledger-unreachable shapes).
"""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-210-helios-escrow"
TAG = "cu210"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
TXID = bytes([0x07]) * 32
TXB = bytes([0x08]) * 32
TXC = bytes([0x0B]) * 32
SCRIPT = bytes([0xAA]) * 28
BENE = bytes([0x51]) * 28        # beneficiary
BENEF = bytes([0x52]) * 28       # benefactor
TREAS = bytes.fromhex("acae15d3719c18dc69683f3b4ffe7d83df06303a30ea3ebfaca434f5")
BETA = bytes.fromhex("481146d15d0c9bacc880254f88f944f6a88dba2e917d35fcbf92aa24")
STRANGER = bytes([0x99]) * 28
TOKP = bytes([0x99]) * 28
YEAR = 31_536_000_000
RELEASE, FEE_PCT, WSTART, WEND, CREATED = 9000, 10, 1000, 5000, 0


def V(ada):
    return C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(ada)),))),))


def VT(ada, tokens=0, pol=TOKP):
    """Lovelace plus `tokens` units of one native asset."""
    if not tokens:
        return V(ada)
    return C.Map((
        (C.b(b""), C.Map(((C.b(b""), C.i(ada)),))),
        (C.b(pol), C.Map(((C.b(b"T"), C.i(tokens)),)))))


def pk(h):
    return C.Constr(0, (C.b(h),))


def sc(h):
    return C.Constr(1, (C.b(h),))


def txout(cred, value, stake=False):
    stk = (C.just(C.Constr(0, (pk(bytes([0x55]) * 28),)))
           if stake else C.nothing())
    return C.Constr(0, (C.Constr(0, (cred, stk)), value,
                        C.Constr(0, ()), C.nothing()))


def tin(txid, ix, value, cred=None):
    return C.Constr(0, (C.tx_out_ref(txid, ix),
                        txout(sc(SCRIPT) if cred is None else cred, value)))


def to(who, ada, tokens=0, stake=False, script=False):
    return txout(sc(who) if script else pk(who), VT(ada, tokens), stake=stake)


def datum(release=RELEASE, fee=FEE_PCT, ws=WSTART, we=WEND, created=CREATED):
    return C.List((C.b(BENE), C.b(BENEF), C.i(release), C.i(fee), C.i(ws),
                   C.i(we), C.i(created), C.b(b"{}")))


def cancel(txid=TXID, ix=0):
    return C.Constr(0, (C.Constr(0, (C.b(txid),)), C.i(ix)))


def oid(txid, ix):
    return C.List((C.Constr(0, (C.b(txid),)), C.i(ix)))


def complete(*ids):
    return C.Constr(1, (C.List(tuple(ids)),))


RECYCLE = C.Constr(2, ())


def validity(now, closed=True):
    if now is None:
        lo = C.bound(C.Constr(0, ()), True)
    elif now == "pos":
        lo = C.bound(C.pos_inf(), True)
    else:
        lo = C.bound(C.finite(now), closed)
    return C.Constr(0, (lo, C.bound(C.pos_inf(), True)))


def ctx(red, dat, outputs, now=2000, signers=(), inputs=None, closed=True,
        purpose=None):
    ins = [tin(TXID, 0, V(10_000_000))] if inputs is None else inputs
    info = C.tx_info(inputs=ins, outputs=list(outputs),
                     signatories=list(signers), validity=validity(now, closed))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, red, si)


D = datum()
CAN = cancel()
CMP = complete(oid(TXID, 0))
BASE_OUT = [to(BENEF, 10_000_000), to(BENE, 2_000_000)]
IN30 = [tin(TXID, 0, V(30_000_000))]
IN20 = [tin(TXID, 0, V(20_000_000))]
IN_TOK = [tin(TXID, 0, VT(10_000_000, 5))]
IN_SECOND = [tin(TXID, 0, V(10_000_000)), tin(TXB, 1, VT(6_000_000, 2))]
IN_TWO = [tin(TXID, 0, V(10_000_000)), tin(TXB, 1, V(5_000_000))]
IN_BIG = lambda n: [tin(TXID, 0, V(n))]
IN_BETA = [tin(TXID, 0, V(10_000_000)),
           tin(TXC, 0, C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))),
                              (C.b(BETA), C.Map(((C.b(b"B"), C.i(1)),))))))]
cases = [
    ("acc-cancel-benefactor-in-window", ctx(CAN, D, BASE_OUT, signers=[BENEF]), D, CAN, "accept", "accept"),  # EscrowContract.hl:84-94 now 2000 inside [1000,5000], the benefactor signs, receives the whole 10000000 and the beneficiary the 2000000 minimum (cFeeLove 1000000 < 2000000)
    ("acc-cancel-fee-above-min", ctx(CAN, D, [to(BENEF, 30_000_000), to(BENE, 3_000_000)], signers=[BENEF], inputs=IN30), D, CAN, "accept", "accept"),  # EscrowContract.hl:88,95-96 locked 30000000 at fee 10 gives cFeeLove 3000000 >= 2000000 so the beneficiary must get >= 3000000
    ("acc-cancel-fee-exactly-two-ada", ctx(CAN, D, [to(BENEF, 20_000_000), to(BENE, 2_000_000)], signers=[BENEF], inputs=IN20), D, CAN, "accept", "accept"),  # EscrowContract.hl:93-96 locked 20000000 at fee 10 gives cFeeLove 2000000, not < 2000000, so the beneficiary needs >= 2000000
    ("acc-cancel-benefactor-outputs-summed", ctx(CAN, D, [to(BENEF, 6_000_000), to(BENEF, 4_000_000), to(BENE, 2_000_000)], signers=[BENEF]), D, CAN, "accept", "accept"),  # EscrowContract.hl:91 value_sent_to sums every output at the benefactor key
    ("acc-cancel-with-token-returned", ctx(CAN, D, [to(BENEF, 10_000_000, 5), to(BENE, 2_000_000)], signers=[BENEF], inputs=IN_TOK), D, CAN, "accept", "accept"),  # EscrowContract.hl:91 the benefactor receives lovelace and the 5 tokens
    ("acc-cancel-benefactor-gets-more", ctx(CAN, D, [to(BENEF, 12_000_000, 9), to(BENE, 2_000_000)], signers=[BENEF], inputs=IN_TOK), D, CAN, "accept", "accept"),  # EscrowContract.hl:91 >= allows an excess of lovelace and extra tokens
    ("acc-cancel-beneficiary-signs", ctx(CAN, D, [to(BENEF, 10_000_000)], signers=[BENE]), D, CAN, "accept", "accept"),  # EscrowContract.hl:98-99 in the window the beneficiary alone may cancel when the benefactor gets everything back, no fee is checked
    ("acc-cancel-both-sign-fee-paid", ctx(CAN, D, BASE_OUT, signers=[BENE, BENEF]), D, CAN, "accept", "accept"),  # EscrowContract.hl:87-96 the benefactor branch is tried first and needs the fee, both signed and the fee is paid
    ("acc-cancel-before-window-no-signature", ctx(CAN, D, [to(BENEF, 10_000_000)], now=500), D, CAN, "accept", "accept"),  # EscrowContract.hl:84,103-104 now 500 is before the window, the end 5000 is ahead, the else arm needs only the refund and no signature
    ("acc-cancel-window-start-boundary", ctx(CAN, D, BASE_OUT, now=1000, signers=[BENEF]), D, CAN, "accept", "accept"),  # EscrowContract.hl:78,86 now == cancelWindowStart is inside the closed range, the benefactor signs and pays the fee
    ("acc-cancel-last-tick-before-end", ctx(CAN, D, BASE_OUT, now=4999, signers=[BENEF]), D, CAN, "accept", "accept"),  # EscrowContract.hl:84-86 now 4999 < 5000 and inside the window
    ("acc-cancel-open-lower-bound-read-raw", ctx(CAN, D, BASE_OUT, signers=[BENEF], closed=False), D, CAN, "accept", "accept"),  # EscrowContract.hl:70 time_range.start is the raw finite lower value whether the bound is open or closed
    ("acc-cancel-names-second-input", ctx(cancel(TXB, 1), D, [to(BENEF, 6_000_000, 2), to(BENE, 2_000_000)], signers=[BENEF], inputs=IN_SECOND), D, cancel(TXB, 1), "accept", "accept"),  # EscrowContract.hl:79-82,91 the redeemer names input #1 with the token, the benefactor must cover that input's value only
    ("acc-cancel-staking-part-ignored", ctx(CAN, D, [to(BENEF, 10_000_000, stake=True), to(BENE, 2_000_000)], signers=[BENEF]), D, CAN, "accept", "accept"),  # EscrowContract.hl:91 value_sent_to tests the pubkey credential only
    ("acc-cancel-spent-script-ref-unrelated", ctx(CAN, D, BASE_OUT, signers=[BENEF], inputs=[tin(TXID, 0, V(10_000_000))], purpose=C.spending_script_info(bytes([0x66]) * 32, 4, D)), D, CAN, "accept", "accept"),  # EscrowContract.hl:79-82 the validator never reads its own out-ref, the cancel is about the redeemer-named input
    ("rej-cancel-no-signature-in-window", ctx(CAN, D, BASE_OUT), D, CAN, "reject", "reject"),  # EscrowContract.hl:100-101 inside the window neither party signed, the final else is false
    ("rej-cancel-third-party-signs", ctx(CAN, D, BASE_OUT, signers=[STRANGER]), D, CAN, "reject", "reject"),  # EscrowContract.hl:87,98,100 a stranger's signature satisfies neither branch
    ("rej-cancel-benefactor-underpaid", ctx(CAN, D, [to(BENEF, 9_999_999), to(BENE, 2_000_000)], signers=[BENEF]), D, CAN, "reject", "reject"),  # EscrowContract.hl:91 the benefactor gets 9999999 < 10000000
    ("rej-cancel-token-not-returned", ctx(CAN, D, [to(BENEF, 10_000_000), to(BENE, 2_000_000)], signers=[BENEF], inputs=IN_TOK), D, CAN, "reject", "reject"),  # EscrowContract.hl:91 the 5 tokens of the locked value are not returned
    ("rej-cancel-token-partly-returned", ctx(CAN, D, [to(BENEF, 10_000_000, 4), to(BENE, 2_000_000)], signers=[BENEF], inputs=IN_TOK), D, CAN, "reject", "reject"),  # EscrowContract.hl:91 4 of 5 tokens returned
    ("rej-cancel-fee-below-min", ctx(CAN, D, [to(BENEF, 10_000_000), to(BENE, 1_999_999)], signers=[BENEF]), D, CAN, "reject", "reject"),  # EscrowContract.hl:93-94 cFeeLove 1000000 < 2000000 needs 2000000 but the beneficiary gets 1999999
    ("rej-cancel-fee-missing", ctx(CAN, D, [to(BENEF, 10_000_000)], signers=[BENEF]), D, CAN, "reject", "reject"),  # EscrowContract.hl:93-94 the benefactor cancels but nothing goes to the beneficiary
    ("rej-cancel-fee-above-min-underpaid", ctx(CAN, D, [to(BENEF, 30_000_000), to(BENE, 2_999_999)], signers=[BENEF], inputs=IN30), D, CAN, "reject", "reject"),  # EscrowContract.hl:95-96 cFeeLove 3000000, the beneficiary gets 2999999
    ("rej-cancel-both-sign-fee-unpaid", ctx(CAN, D, [to(BENEF, 10_000_000)], signers=[BENE, BENEF]), D, CAN, "reject", "reject"),  # EscrowContract.hl:87-96 the benefactor's signature selects the fee arm even when the beneficiary also signed
    ("rej-cancel-beneficiary-signs-benefactor-underpaid", ctx(CAN, D, [to(BENEF, 9_999_999)], signers=[BENE]), D, CAN, "reject", "reject"),  # EscrowContract.hl:98-99 the beneficiary-only arm still requires the benefactor refund
    ("rej-cancel-before-window-benefactor-underpaid", ctx(CAN, D, [to(BENEF, 9_999_999)], now=500), D, CAN, "reject", "reject"),  # EscrowContract.hl:103-104 outside the window the else arm requires the refund
    ("rej-cancel-at-window-end", ctx(CAN, D, BASE_OUT, now=5000, signers=[BENEF]), D, CAN, "reject", "reject"),  # EscrowContract.hl:84 cancelWindowEnd > now fails for now == 5000
    ("rej-cancel-after-window-end", ctx(CAN, D, BASE_OUT, now=6000, signers=[BENEF]), D, CAN, "reject", "reject"),  # EscrowContract.hl:84 cancelWindowEnd > now fails for now 6000
    ("rej-cancel-wrong-index", ctx(cancel(TXID, 1), D, BASE_OUT, signers=[BENEF]), D, cancel(TXID, 1), "reject", "reject"),  # EscrowContract.hl:79-82 no input has index 1, find fails
    ("rej-cancel-wrong-txid", ctx(cancel(TXB, 0), D, BASE_OUT, signers=[BENEF]), D, cancel(TXB, 0), "reject", "reject"),  # EscrowContract.hl:79-82 no input has this TxId, find fails
    ("rej-cancel-named-input-needs-its-own-value", ctx(cancel(TXB, 1), D, [to(BENEF, 6_000_000), to(BENE, 2_000_000)], signers=[BENEF], inputs=IN_SECOND), D, cancel(TXB, 1), "reject", "reject"),  # EscrowContract.hl:79-82,91 the redeemer names the 6000000+2 token input, the benefactor gets only 6000000
    ("rej-cancel-benefactor-hash-at-script-credential", ctx(CAN, D, [to(BENEF, 10_000_000, script=True), to(BENE, 2_000_000)], signers=[BENEF]), D, CAN, "reject", "reject"),  # EscrowContract.hl:91 an output whose SCRIPT credential has the benefactor hash is not sent to the key
    ("rej-cancel-neginf-lower-bound", ctx(CAN, D, BASE_OUT, now=None, signers=[BENEF]), D, CAN, "reject", "reject"),  # EscrowContract.hl:70 time_range.start of a -infinity lower bound has no value to read
    ("rej-cancel-posinf-lower-bound", ctx(CAN, D, BASE_OUT, now="pos", signers=[BENEF]), D, CAN, "reject", "reject"),  # EscrowContract.hl:70 a +infinity lower bound has no value either
    ("acc-complete-honest", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 3_000_000)], now=10_000, signers=[BENE]), D, CMP, "accept", "accept"),  # EscrowContract.hl:118-125 the beneficiary signs, now 10000 > release 9000, receives the input value and the treasury exactly the 3000000 fee since payout/100 = 100000 < 3000000
    ("acc-complete-release-plus-one", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 3_000_000)], now=9001, signers=[BENE]), D, CMP, "accept", "accept"),  # EscrowContract.hl:120 now 9001 > 9000
    ("acc-complete-treasury-two-outputs-sum", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 1_500_000), to(TREAS, 1_500_000)], now=10_000, signers=[BENE]), D, CMP, "accept", "accept"),  # EscrowContract.hl:125 value_sent_to sums the treasury outputs, 1500000 + 1500000 = 3000000
    ("acc-complete-with-token", ctx(CMP, D, [to(BENE, 10_000_000, 5), to(TREAS, 3_000_000)], now=10_000, signers=[BENE], inputs=IN_TOK), D, CMP, "accept", "accept"),  # EscrowContract.hl:122 the beneficiary receives lovelace and the token
    ("acc-complete-beneficiary-gets-more", ctx(CMP, D, [to(BENE, 12_000_000, 3), to(TREAS, 3_000_000)], now=10_000, signers=[BENE]), D, CMP, "accept", "accept"),  # EscrowContract.hl:122 >= allows a surplus
    ("acc-complete-two-listed-inputs", ctx(complete(oid(TXID, 0), oid(TXB, 1)), D, [to(BENE, 15_000_000), to(TREAS, 3_000_000)], now=10_000, signers=[BENE], inputs=IN_TWO), D, complete(oid(TXID, 0), oid(TXB, 1)), "accept", "accept"),  # EscrowContract.hl:108-115 two listed inputs sum to 15000000 and the beneficiary receives 15000000
    ("acc-complete-unlisted-input-not-owed", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 3_000_000)], now=10_000, signers=[BENE], inputs=IN_TWO), D, CMP, "accept", "accept"),  # EscrowContract.hl:108-118 an input not named by txOutIds is not counted
    ("acc-complete-duplicate-id-counted-once", ctx(complete(oid(TXID, 0), oid(TXID, 0)), D, [to(BENE, 10_000_000), to(TREAS, 3_000_000)], now=10_000, signers=[BENE]), D, complete(oid(TXID, 0), oid(TXID, 0)), "accept", "accept"),  # EscrowContract.hl:108-115 filter keeps an input once even if listed twice
    ("acc-complete-empty-id-list", ctx(complete(), D, [to(TREAS, 3_000_000)], now=10_000, signers=[BENE]), D, complete(), "accept", "accept"),  # EscrowContract.hl:108-125 no listed input, payout 0, fee 3000000, the beneficiary is owed zero
    ("acc-complete-unmatched-id-ignored", ctx(complete(oid(TXID, 0), oid(TXB, 9)), D, [to(BENE, 10_000_000), to(TREAS, 3_000_000)], now=10_000, signers=[BENE]), D, complete(oid(TXID, 0), oid(TXB, 9)), "accept", "accept"),  # EscrowContract.hl:108-115 a listed id that matches no input contributes nothing
    ("acc-complete-payout-just-below-300-ada", ctx(CMP, D, [to(BENE, 299_999_999), to(TREAS, 3_000_000)], now=10_000, signers=[BENE], inputs=IN_BIG(299_999_999)), D, CMP, "accept", "accept"),  # EscrowContract.hl:41-45 payout 299999999 gives payout/100 = 2999999 < 3000000, so the fee is 3000000
    ("acc-complete-payout-300-ada-fee-zero", ctx(CMP, D, [to(BENE, 300_000_000)], now=10_000, signers=[BENE], inputs=IN_BIG(300_000_000)), D, CMP, "accept", "accept"),  # EscrowContract.hl:46-47 payout 300000000 gives payout/100 = 3000000, not below the minimum, so the fee is payout * (3/100) = payout * 0 = 0 and the treasury must get nothing
    ("acc-complete-beta-token-fee-zero", ctx(CMP, D, [to(BENE, 10_000_000)], now=10_000, signers=[BENE], inputs=IN_BETA), D, CMP, "accept", "accept"),  # EscrowContract.hl:42-43,71 an input holding the beta-tester policy makes the fee zero, the treasury gets nothing
    ("acc-complete-treasury-zero-lovelace-output", ctx(CMP, D, [to(BENE, 300_000_000), to(TREAS, 0)], now=10_000, signers=[BENE], inputs=IN_BIG(300_000_000)), D, CMP, "accept", "accept"),  # EscrowContract.hl:125 a treasury output that is all zeros leaves the value equal to lovelace(0) when the fee is zero, Value == is quantity-wise
    ("rej-complete-no-signature", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 3_000_000)], now=10_000), D, CMP, "reject", "reject"),  # EscrowContract.hl:118 the beneficiary did not sign
    ("rej-complete-benefactor-signs-not-beneficiary", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 3_000_000)], now=10_000, signers=[BENEF]), D, CMP, "reject", "reject"),  # EscrowContract.hl:118 the benefactor's signature does not count
    ("rej-complete-at-release-date", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 3_000_000)], now=9000, signers=[BENE]), D, CMP, "reject", "reject"),  # EscrowContract.hl:120 now 9000 > release 9000 fails
    ("rej-complete-before-release", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 3_000_000)], now=8000, signers=[BENE]), D, CMP, "reject", "reject"),  # EscrowContract.hl:120 now 8000 is before release
    ("rej-complete-beneficiary-underpaid", ctx(CMP, D, [to(BENE, 9_999_999), to(TREAS, 3_000_000)], now=10_000, signers=[BENE]), D, CMP, "reject", "reject"),  # EscrowContract.hl:122 the beneficiary gets 9999999 < 10000000
    ("rej-complete-token-missing", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 3_000_000)], now=10_000, signers=[BENE], inputs=IN_TOK), D, CMP, "reject", "reject"),  # EscrowContract.hl:122 the listed input's token is not delivered
    ("rej-complete-second-listed-input-unpaid", ctx(complete(oid(TXID, 0), oid(TXB, 1)), D, [to(BENE, 10_000_000), to(TREAS, 3_000_000)], now=10_000, signers=[BENE], inputs=IN_TWO), D, complete(oid(TXID, 0), oid(TXB, 1)), "reject", "reject"),  # EscrowContract.hl:108-115,122 the sum of both listed inputs, 15000000, is owed and only 10000000 arrives
    ("rej-complete-fee-short", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 2_999_999)], now=10_000, signers=[BENE]), D, CMP, "reject", "reject"),  # EscrowContract.hl:125 the treasury gets 2999999 != 3000000
    ("rej-complete-fee-over", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 3_000_001)], now=10_000, signers=[BENE]), D, CMP, "reject", "reject"),  # EscrowContract.hl:125 Value == is exact, 3000001 != 3000000
    ("rej-complete-fee-missing", ctx(CMP, D, [to(BENE, 10_000_000)], now=10_000, signers=[BENE]), D, CMP, "reject", "reject"),  # EscrowContract.hl:125 no treasury output, the treasury value is zero != 3000000
    ("rej-complete-treasury-extra-token", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 3_000_000, 1)], now=10_000, signers=[BENE]), D, CMP, "reject", "reject"),  # EscrowContract.hl:125 the treasury output holds a token besides the fee, so == lovelace(3000000) fails
    ("rej-complete-payout-300-ada-fee-charged", ctx(CMP, D, [to(BENE, 300_000_000), to(TREAS, 3_000_000)], now=10_000, signers=[BENE], inputs=IN_BIG(300_000_000)), D, CMP, "reject", "reject"),  # EscrowContract.hl:46-47,125 at 300000000 the fee is 0 (3/100 = 0 in integer division), so a 3000000 treasury payment is not equal
    ("rej-complete-below-300-ada-fee-skipped", ctx(CMP, D, [to(BENE, 299_999_999)], now=10_000, signers=[BENE], inputs=IN_BIG(299_999_999)), D, CMP, "reject", "reject"),  # EscrowContract.hl:44-45,125 at 299999999 the fee is 3000000, so paying the treasury nothing fails
    ("rej-complete-beta-token-treasury-paid", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 3_000_000)], now=10_000, signers=[BENE], inputs=IN_BETA), D, CMP, "reject", "reject"),  # EscrowContract.hl:42-43,125 with a beta token the fee is lovelace(0), so any payment to the treasury makes value_sent_to != serviceFee
    ("rej-complete-treasury-hash-at-script-credential", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 3_000_000, script=True)], now=10_000, signers=[BENE]), D, CMP, "reject", "reject"),  # EscrowContract.hl:125 a script credential with the treasury hash is not sent to the key
    ("rej-complete-neginf-lower-bound", ctx(CMP, D, [to(BENE, 10_000_000), to(TREAS, 3_000_000)], now=None, signers=[BENE]), D, CMP, "reject", "reject"),  # EscrowContract.hl:70 an unbounded lower bound has no time to read
    ("acc-recycle-honest", ctx(RECYCLE, D, [], now=CREATED + YEAR + 1, signers=[TREAS]), D, RECYCLE, "accept", "accept"),  # EscrowContract.hl:129-131 the treasury signs and now exceeds createdAt + one year by one
    ("acc-recycle-needs-no-outputs", ctx(RECYCLE, D, [to(STRANGER, 5)], now=CREATED + YEAR + 50, signers=[TREAS]), D, RECYCLE, "accept", "accept"),  # EscrowContract.hl:128-131 Recycle checks only the signature and the age, the outputs are free
    ("acc-recycle-open-lower-bound-raw", ctx(RECYCLE, D, [], now=CREATED + YEAR + 1, signers=[TREAS], closed=False), D, RECYCLE, "accept", "accept"),  # EscrowContract.hl:70 an open lower bound is read raw
    ("acc-recycle-extra-signers", ctx(RECYCLE, D, [], now=CREATED + YEAR + 1, signers=[STRANGER, TREAS, BENE]), D, RECYCLE, "accept", "accept"),  # EscrowContract.hl:129 the treasury among several signers
    ("rej-recycle-one-year-exactly", ctx(RECYCLE, D, [], now=CREATED + YEAR, signers=[TREAS]), D, RECYCLE, "reject", "reject"),  # EscrowContract.hl:131 now == createdAt + one year is not strictly later
    ("rej-recycle-too-young", ctx(RECYCLE, D, [], now=YEAR // 2, signers=[TREAS]), D, RECYCLE, "reject", "reject"),  # EscrowContract.hl:131 the UTxO is younger than a year
    ("rej-recycle-no-signature", ctx(RECYCLE, D, [], now=CREATED + YEAR + 1), D, RECYCLE, "reject", "reject"),  # EscrowContract.hl:129 the treasury did not sign
    ("rej-recycle-beneficiary-signs-not-treasury", ctx(RECYCLE, D, [], now=CREATED + YEAR + 1, signers=[BENE, BENEF]), D, RECYCLE, "reject", "reject"),  # EscrowContract.hl:129 only the treasury may recycle
    ("rej-recycle-neginf-lower-bound", ctx(RECYCLE, D, [], now=None, signers=[TREAS]), D, RECYCLE, "reject", "reject"),  # EscrowContract.hl:70 no lower time to read
    ("rej-redeemer-integer", ctx(C.i(0), D, BASE_OUT, signers=[BENEF]), D, C.i(0), "reject", "reject"),  # EscrowContract.hl:21-30 a non-constr redeemer cannot be switched on
    ("rej-datum-integer", ctx(CAN, C.i(7), BASE_OUT, signers=[BENEF]), C.i(7), CAN, "reject", "reject"),  # EscrowContract.hl:5-14 the Helios struct Datum is a bare list, an integer is not a list
    ("rej-no-datum", ctx(CAN, None, BASE_OUT, signers=[BENEF]), None, CAN, "reject", "reject"),  # EscrowContract.hl:67 a spend without a datum leaves no datum argument
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
