# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-131-littercoin
#   original: lley154/littercoin @ 1e5a9a71d27d493292766601f76a2118124a4fac : src/lcValidator.hl
#   fetched blob sha: a1a2f61b3866b17dd679db94dedd43630ef0cca3 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 85592aafe041018bd6dda5e75898a57fec6118672a883a528623df8ffbd5ab80 (== SOURCE.md / .abas header)
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: lcValidator.hl:3-5 KIND struct Datum { adaAmount: Int, lcAmount: Int } = a bare Helios list [adaAmount, lcAmount] (not a Constr)
#   redeemer: lcValidator.hl:12-19 KIND enum Redeemer = AddAda (Constr 0 []) | Mint (Constr 1 []) | Burn { pkhBA, tnBA } (Constr 2 [pkhBA, tnBA])
# WIRE-DATUM: list|none @ lcValidator.hl:3-5
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0|2) @ lcValidator.hl:12-19
#   row 1: lcValidator.hl:79-81
#   row 2: lcValidator.hl:72
#   row 3: lcValidator.hl:72
#   row 4: lcValidator.hl:62
#   row 5: lcValidator.hl:62
#   row 6: lcValidator.hl:3-5
#   row 7: lcValidator.hl:80
#   row 8: lcValidator.hl:81
#   row 9: lcValidator.hl:81
#   row 10: lcValidator.hl:81
#   row 11: lcValidator.hl:81
#   row 12: lcValidator.hl:42-47
#   row 13: lcValidator.hl:79
#   row 14: lcValidator.hl:79
#   row 15: lcValidator.hl:71
#   row 16: lcValidator.hl:66
#   row 17: lcValidator.hl:66
#   row 18: lcValidator.hl:67-68
#   row 19: lcValidator.hl:83
#   row 20: lcValidator.hl:80
#   row 21: lcValidator.hl:105-109
#   row 22: lcValidator.hl:109
#   row 23: lcValidator.hl:109
#   row 24: lcValidator.hl:108
#   row 25: lcValidator.hl:108
#   row 26: lcValidator.hl:108
#   row 27: lcValidator.hl:105
#   row 28: lcValidator.hl:107
#   row 29: lcValidator.hl:107
#   row 30: lcValidator.hl:107
#   row 31: lcValidator.hl:107
#   row 32: lcValidator.hl:109
#   row 33: lcValidator.hl:109
#   row 34: lcValidator.hl:109
#   row 35: lcValidator.hl:106
#   row 36: lcValidator.hl:34-39
#   row 37: lcValidator.hl:90
#   row 38: lcValidator.hl:91-92
#   row 39: lcValidator.hl:145-153
#   row 40: lcValidator.hl:126-127
#   row 41: lcValidator.hl:130
#   row 42: lcValidator.hl:12-19
#   row 43: lcValidator.hl:126-127
#   row 44: lcValidator.hl:126-127
#   row 45: lcValidator.hl:153
#   row 46: lcValidator.hl:147
#   row 47: lcValidator.hl:146
#   row 48: lcValidator.hl:145
#   row 49: lcValidator.hl:148
#   row 50: lcValidator.hl:148
#   row 51: lcValidator.hl:125
#   row 52: lcValidator.hl:148
#   row 53: lcValidator.hl:149
#   row 54: lcValidator.hl:150
#   row 55: lcValidator.hl:150
#   row 56: lcValidator.hl:150-151
#   row 57: lcValidator.hl:151
#   row 58: lcValidator.hl:151
#   row 59: lcValidator.hl:50-51
#   row 60: lcValidator.hl:152
#   row 61: lcValidator.hl:129-130
#   row 62: lcValidator.hl:126
#   row 63: lcValidator.hl:118
#   row 64: lcValidator.hl:119-120
#   row 65: lcValidator.hl:60
#!/usr/bin/env python3
"""Value battery CU-131 Littercoin (lcValidator.hl) (adabasic).

Oracle: pinned original lcValidator.hl @ 1e5a9a71 (Helios, fed Plutus V3
contexts), Helios compiler semantics read at HeliosLang/compiler 35440c89
(Int / is quotientInteger, Value == is quantity-wise over merged keys).
The datum is the Helios struct Datum, a bare list [adaAmount, lcAmount]
(:3-5); the redeemer is the enum AddAda = Constr 0 [], Mint = Constr 1 [],
Burn = Constr 2 [pkhBA, tnBA] (:12-19). Every arm needs exactly one output
locked at the validator with an inline datum (:62-68), the value locked
there equal to the thread token plus the datum ada (:79,106,152), and
tx.minted equal to the exact Value (:81,107,148). AddAda (:65-88), Mint
(:89-116) and Burn (:117-160) add their own checks; the owner key signs
Mint and Burn (:108,153).

Dual-verdict rows: each row carries the ORIGINAL's verdict (lcValidator.hl
body, one cite per row) and the ARTIFACT's documented verdict; the harness
asserts the artifact behaves as documented at default and -O1. Every row
agrees (no disclosed difference).

NOT BATTERY-WITNESSED (not claimed): an out-of-range redeemer tag (the
Helios exhaustive switch may treat its last arm as the fallback; the
artifact decodes the redeemer strictly); over-long or ill-typed datum
lists (fields are read by position); duplicate-key Value maps and a
duplicated own out-ref (ledger-unreachable); a datum-less spend.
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
UNIT = "CU-131-littercoin"
TAG = "cu131"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

M = 1_000_000
VH = bytes.fromhex("5a" * 28)           # this validator's script hash
TT_MPH = bytes.fromhex("7cde2c528ab729454520b42c6116f67e312f15c004452cca40a493fd")
TT_NAME = b"Thread Token Littercoin"
LC_MPH = bytes.fromhex("1a1df02adf31cb98acbc7183429948be151715dcd853f529c6035d04")
LC_NAME = b"Littercoin"
RW_MPH = bytes.fromhex("8c74386d45ae55d78f2494e2496af7dac397d65850da6206a547be33")
RW_NAME = b"Donation Rewards Littercoin"
MERCH_MPH = bytes.fromhex("10009086d699dfdd386ab1ddbfb6d6492228e039172f78af780f4686")
OWNER = bytes.fromhex("b9abcf6867519e28042048aa11207214a52e6d5d3288b752d1c27682")
OTHER_MPH = bytes.fromhex("e0" * 28)
K_MERCH = bytes.fromhex("b1" * 28)
K_MERCH2 = bytes.fromhex("b2" * 28)
K_OTHER = bytes.fromhex("b3" * 28)
TN = b"merchant-tn"
TX_OWN = bytes.fromhex("01" * 32)
TX_X = bytes.fromhex("02" * 32)

AddAda = C.Constr(0, ())
MintR = C.Constr(1, ())
def Burn(pkh=K_MERCH, tn=TN):
    return C.Constr(2, (C.b(pkh), C.b(tn)))
TT = (TT_MPH, [(TT_NAME, 1)])

def _addr(kind, h, stake=False):
    cred = C.Constr(kind, (C.b(h),))
    st = (C.just(C.Constr(0, (C.Constr(0, (C.b(bytes.fromhex("99" * 28)),)),)))
          if stake else C.nothing())
    return C.Constr(0, (cred, st))

def _val(lov, assets=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lov)),)))]
    for pol, toks in assets:
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(pairs))

def _datum(d):
    if d is None:
        return C.Constr(0, ())
    if d == "hash":
        return C.Constr(1, (C.b(bytes([0xEE]) * 32),))
    return C.Constr(2, (d,))

def _out(addr, value, datum=None):
    return C.Constr(0, (addr, value, _datum(datum), C.nothing()))

def dat(ada, lc):
    """The Helios struct Datum is a bare list [adaAmount, lcAmount] (:3-5)."""
    return C.List((C.i(ada), C.i(lc)))

def lo(ada, lc=2, ada_val=None, tt=1, extra=(), dk="ok", stake=False):
    """An output locked at the validator: datum [ada, lc], value ada_val
    (default the datum ada) plus the thread token plus extras."""
    d = dat(ada, lc) if dk == "ok" else dk
    assets = ([(TT_MPH, [(TT_NAME, tt)])] if tt else []) + list(extra)
    return _out(_addr(1, VH, stake), _val(ada if ada_val is None else ada_val, assets), d)

def pay(pkh, lov, assets=()):
    return _out(_addr(0, pkh), _val(lov, assets), None)

USER = pay(K_OTHER, 1 * M)
USER2 = pay(K_OTHER, 3 * M)

def mint(*entries):
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks)))
                       for p, toks in entries))

def S(act, din, outs, mnt=None, signers=(OWNER,), purpose=None):
    ada, lc = din
    own = C.Constr(0, (C.tx_out_ref(TX_OWN, 0),
                       _out(_addr(1, VH), _val(ada, [TT]), dat(ada, lc))))
    info = C.tx_info(inputs=[own], outputs=outs, mint=mnt,
                     signatories=list(signers))
    si = (C.spending_script_info(TX_OWN, 0, dat(ada, lc)) if purpose is None
          else purpose)
    return C.script_context(info, act, si)

MINT_P = C.minting_script_info(bytes([5]) * 28)
RW3 = mint((RW_MPH, [(RW_NAME, 3)]))
LC5 = mint((LC_MPH, [(LC_NAME, 5)]))
XTRA = (OTHER_MPH, [(b"X", 1)])
ADD = (2 * M, 2)
MNT = (5 * M, 2)
BRN = (10 * M, 10)

def M1(pkh=K_MERCH, lov=2 * M, pol=MERCH_MPH, tn=TN, tok=1):
    return pay(pkh, lov, [(pol, [(tn, tok)])] if tok else [])

def M2(pkh=K_MERCH, lov=3 * M, assets=()):
    return pay(pkh, lov, assets)

def BURN3(lc_out=7, ada_out=7 * M):
    return [lo(ada_out, lc_out), M1(), M2()]

LC_BURN3 = mint((LC_MPH, [(LC_NAME, -3)]))

cases = [
    ("acc-addada-honest", S(AddAda, ADD, [lo(5 * M)], RW3), dat(*ADD), AddAda, "accept", "accept"),  # lcValidator.hl:79-81 thread token + 5000000 ada locked, 3000000 added, exactly 3 rewards minted
    ("acc-addada-minimum", S(AddAda, ADD, [lo(4 * M)], mint((RW_MPH, [(RW_NAME, 2)]))), dat(*ADD), AddAda, "accept", "accept"),  # lcValidator.hl:72,80-81 exactly 2000000 added mints 2 rewards
    ("acc-addada-rewards-round-down", S(AddAda, ADD, [lo(2 * M + 2999999)], mint((RW_MPH, [(RW_NAME, 2)]))), dat(*ADD), AddAda, "accept", "accept"),  # lcValidator.hl:72 2999999 / 1000000 = 2 rewards (quotient)
    ("acc-addada-other-outputs-ignored", S(AddAda, ADD, [USER, lo(5 * M)], RW3), dat(*ADD), AddAda, "accept", "accept"),  # lcValidator.hl:62 outputs not locked at the validator are not inspected
    ("acc-addada-staking-part-still-locked", S(AddAda, ADD, [lo(5 * M, stake=True)], RW3), dat(*ADD), AddAda, "accept", "accept"),  # lcValidator.hl:62 outputs_locked_by tests the script credential only
    ("acc-addada-lc-field-free", S(AddAda, ADD, [lo(5 * M, lc=999)], RW3), dat(*ADD), AddAda, "accept", "accept"),  # lcValidator.hl:3-5 the datum is a bare list, AddAda reads only adaAmount (:70-81) so the littercoin count may change
    ("rej-addada-add-below-minimum", S(AddAda, ADD, [lo(2 * M + 1999999)], mint((RW_MPH, [(RW_NAME, 1)]))), dat(*ADD), AddAda, "reject", "reject"),  # lcValidator.hl:80 1999999 ada added is below minAda
    ("rej-addada-rewards-too-few", S(AddAda, ADD, [lo(5 * M)], mint((RW_MPH, [(RW_NAME, 2)]))), dat(*ADD), AddAda, "reject", "reject"),  # lcValidator.hl:81 3000000 added needs exactly 3 rewards, 2 minted
    ("rej-addada-rewards-too-many", S(AddAda, ADD, [lo(5 * M)], mint((RW_MPH, [(RW_NAME, 4)]))), dat(*ADD), AddAda, "reject", "reject"),  # lcValidator.hl:81 4 rewards minted for 3000000 added
    ("rej-addada-no-rewards", S(AddAda, ADD, [lo(5 * M)]), dat(*ADD), AddAda, "reject", "reject"),  # lcValidator.hl:81 nothing minted but 3 rewards are due
    ("rej-addada-rewards-plus-extra-mint", S(AddAda, ADD, [lo(5 * M)], mint((RW_MPH, [(RW_NAME, 3)]), XTRA)), dat(*ADD), AddAda, "reject", "reject"),  # lcValidator.hl:81 tx.minted == Value::new(...) is exact, a second minted asset breaks it
    ("rej-addada-wrong-rewards-name", S(AddAda, ADD, [lo(5 * M)], mint((RW_MPH, [(b"Donation Rewards", 3)]))), dat(*ADD), AddAda, "reject", "reject"),  # lcValidator.hl:42-47,81 the rewards asset class has the name 'Donation Rewards Littercoin'
    ("rej-addada-output-lacks-thread-token", S(AddAda, ADD, [lo(5 * M, tt=0)], RW3), dat(*ADD), AddAda, "reject", "reject"),  # lcValidator.hl:79 the locked value must contain the thread token
    ("rej-addada-output-extra-token", S(AddAda, ADD, [lo(5 * M, extra=[XTRA])], RW3), dat(*ADD), AddAda, "reject", "reject"),  # lcValidator.hl:79 value_locked_by must equal ttVal + lovelace exactly
    ("rej-addada-output-ada-differs-from-datum", S(AddAda, ADD, [lo(5 * M, ada_val=5 * M + 1)], RW3), dat(*ADD), AddAda, "reject", "reject"),  # lcValidator.hl:71,79 the output holds 5000001 ada but the datum says 5000000
    ("rej-addada-two-locked-outputs", S(AddAda, ADD, [lo(5 * M), lo(5 * M)], RW3), dat(*ADD), AddAda, "reject", "reject"),  # lcValidator.hl:66,85-87 txOutputs.length == 1 fails
    ("rej-addada-no-locked-output", S(AddAda, ADD, [USER], RW3), dat(*ADD), AddAda, "reject", "reject"),  # lcValidator.hl:66,85-87 no output locked at the validator
    ("rej-addada-datum-hash-output", S(AddAda, ADD, [lo(5 * M, dk="hash")], RW3), dat(*ADD), AddAda, "reject", "reject"),  # lcValidator.hl:67-68,83 the continuing output must carry an inline datum
    ("rej-addada-no-datum-output", S(AddAda, ADD, [lo(5 * M, dk=None)], RW3), dat(*ADD), AddAda, "reject", "reject"),  # lcValidator.hl:83 a datum-less continuing output is not Inline
    ("rej-addada-ada-decreased", S(AddAda, (5 * M, 2), [lo(2 * M)], mint((RW_MPH, [(RW_NAME, -3)]))), dat(5 * M, 2), AddAda, "reject", "reject"),  # lcValidator.hl:80 the ada in the datum must grow by at least minAda
    ("acc-mint-honest", S(MintR, MNT, [lo(5 * M, lc=7)], LC5), dat(*MNT), MintR, "accept", "accept"),  # lcValidator.hl:105-109 ada unchanged, thread token locked, exactly 5 littercoin minted, owner signs, 0 < 5 < 5000000
    ("acc-mint-one-littercoin", S(MintR, MNT, [lo(5 * M, lc=3)], mint((LC_MPH, [(LC_NAME, 1)]))), dat(*MNT), MintR, "accept", "accept"),  # lcValidator.hl:109 the smallest mint, 1 littercoin
    ("acc-mint-upper-bound", S(MintR, MNT, [lo(5 * M, lc=2 + 4999999)], mint((LC_MPH, [(LC_NAME, 4999999)]))), dat(*MNT), MintR, "accept", "accept"),  # lcValidator.hl:109 lcDatumAmt = adaAmount - 1 is still strictly below the ada
    ("acc-mint-extra-signers", S(MintR, MNT, [lo(5 * M, lc=7)], LC5, signers=(K_OTHER, OWNER)), dat(*MNT), MintR, "accept", "accept"),  # lcValidator.hl:108 the owner among several signers
    ("rej-mint-not-signed", S(MintR, MNT, [lo(5 * M, lc=7)], LC5, signers=()), dat(*MNT), MintR, "reject", "reject"),  # lcValidator.hl:108 the owner did not sign
    ("rej-mint-other-signer", S(MintR, MNT, [lo(5 * M, lc=7)], LC5, signers=(K_OTHER,)), dat(*MNT), MintR, "reject", "reject"),  # lcValidator.hl:108 a stranger's signature
    ("rej-mint-ada-changed", S(MintR, MNT, [lo(6 * M, lc=7)], LC5), dat(*MNT), MintR, "reject", "reject"),  # lcValidator.hl:105 the datum's ada must not change
    ("rej-mint-amount-too-few", S(MintR, MNT, [lo(5 * M, lc=7)], mint((LC_MPH, [(LC_NAME, 4)]))), dat(*MNT), MintR, "reject", "reject"),  # lcValidator.hl:107 5 littercoin are due, 4 minted
    ("rej-mint-amount-too-many", S(MintR, MNT, [lo(5 * M, lc=7)], mint((LC_MPH, [(LC_NAME, 6)]))), dat(*MNT), MintR, "reject", "reject"),  # lcValidator.hl:107 6 minted for a datum increase of 5
    ("rej-mint-nothing-minted", S(MintR, MNT, [lo(5 * M, lc=7)]), dat(*MNT), MintR, "reject", "reject"),  # lcValidator.hl:107 nothing minted, 5 are due
    ("rej-mint-extra-mint-entry", S(MintR, MNT, [lo(5 * M, lc=7)], mint((LC_MPH, [(LC_NAME, 5)]), XTRA)), dat(*MNT), MintR, "reject", "reject"),  # lcValidator.hl:107 the minted value must be exactly the littercoin
    ("rej-mint-lc-not-increased", S(MintR, MNT, [lo(5 * M, lc=2)]), dat(*MNT), MintR, "reject", "reject"),  # lcValidator.hl:109 lcDatumAmt = 0 fails 0 < lcDatumAmt
    ("rej-mint-lc-decreased", S(MintR, MNT, [lo(5 * M, lc=1)], mint((LC_MPH, [(LC_NAME, -1)]))), dat(*MNT), MintR, "reject", "reject"),  # lcValidator.hl:109 a negative lcDatumAmt is not > 0
    ("rej-mint-lc-reaches-ada", S(MintR, MNT, [lo(5 * M, lc=2 + 5 * M)], mint((LC_MPH, [(LC_NAME, 5 * M)]))), dat(*MNT), MintR, "reject", "reject"),  # lcValidator.hl:109 lcDatumAmt must be strictly below the ada, 5000000 is not
    ("rej-mint-thread-token-missing", S(MintR, MNT, [lo(5 * M, lc=7, tt=0)], LC5), dat(*MNT), MintR, "reject", "reject"),  # lcValidator.hl:106 the locked value lacks the thread token
    ("rej-mint-wrong-asset-minted", S(MintR, MNT, [lo(5 * M, lc=7)], mint((OTHER_MPH, [(LC_NAME, 5)]))), dat(*MNT), MintR, "reject", "reject"),  # lcValidator.hl:34-39,107 the littercoin asset class is (lcMph, 'Littercoin')
    ("rej-mint-two-locked-outputs", S(MintR, MNT, [lo(5 * M, lc=7), lo(5 * M, lc=7)], LC5), dat(*MNT), MintR, "reject", "reject"),  # lcValidator.hl:90,113-115 txOutputs.length == 1
    ("rej-mint-datum-hash-output", S(MintR, MNT, [lo(5 * M, dk="hash")], LC5), dat(*MNT), MintR, "reject", "reject"),  # lcValidator.hl:91-92,111 a non-inline continuing datum
    ("acc-burn-honest", S(Burn(), BRN, BURN3(), LC_BURN3), dat(*BRN), Burn(), "accept", "accept"),  # lcValidator.hl:145-153 ratio 1000000, 3 burned so adaWithdraw 3000000 = ada removed, burn -3, two merchant outputs, thread token stays, owner signs
    ("acc-burn-ratio-rounds-down", S(Burn(), (10 * M + 1, 10), [lo(7 * M + 1, 7), M1(), M2()], LC_BURN3), dat(10 * M + 1, 10), Burn(), "accept", "accept"),  # lcValidator.hl:126-127 datum ada 10000001 gives ratio 1000000 (quotient), the withdraw is still 3000000
    ("acc-burn-other-outputs-interleaved", S(Burn(), BRN, [lo(7 * M, 7), USER, M1(), USER2, M2()], LC_BURN3), dat(*BRN), Burn(), "accept", "accept"),  # lcValidator.hl:130,150-151 merchant outputs are the first and second sent to the merchant key, others may sit between
    ("acc-burn-other-merchant-and-token", S(Burn(K_MERCH2, b"zzz"), BRN, [lo(7 * M, 7), M1(pkh=K_MERCH2, tn=b"zzz"), M2(pkh=K_MERCH2)], LC_BURN3), dat(*BRN), Burn(K_MERCH2, b"zzz"), "accept", "accept"),  # lcValidator.hl:12-19 Burn carries pkhBA and tnBA, so the merchant key and token name come from the redeemer (:129-135)
    ("acc-burn-negative-lc-datum-quotient", S(Burn(), (10 * M, -3), [lo(3333334, -1), M1(), M2(lov=6666666)], mint((LC_MPH, [(LC_NAME, 2)]))), dat(10 * M, -3), Burn(), "accept", "accept"),  # lcValidator.hl:126-127,147 Int / is quotientInteger: 10000000 / -3 = -3333333, lcDatumAmt -2, adaWithdraw 6666666 matches the ada removed
    ("rej-burn-negative-lc-datum-floored", S(Burn(), (10 * M, -3), [lo(3333332, -1), M1(), M2(lov=6666668)], mint((LC_MPH, [(LC_NAME, 2)]))), dat(10 * M, -3), Burn(), "reject", "reject"),  # lcValidator.hl:126-127,147 the same shape with the floored ratio -3333334 fails because Helios divides with quotientInteger
    ("rej-burn-not-signed", S(Burn(), BRN, BURN3(), LC_BURN3, signers=()), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:153 the owner did not sign
    ("rej-burn-withdraw-mismatch", S(Burn(), BRN, [lo(7 * M - 1, 7), M1(), M2()], LC_BURN3), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:147 ada removed 3000001 != adaWithdraw 3000000
    ("rej-burn-withdraw-below-min", S(Burn(), BRN, [lo(9 * M, 9), M1(), M2(lov=1 * M)], mint((LC_MPH, [(LC_NAME, -1)]))), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:146 adaWithdraw 1000000 < minAda
    ("rej-burn-remaining-ada-below-min", S(Burn(), BRN, [lo(1 * M, 1), M1(), M2(lov=9 * M)], mint((LC_MPH, [(LC_NAME, -9)]))), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:145 the datum ada after the burn, 1000000, is below minAda
    ("rej-burn-burn-too-little", S(Burn(), BRN, BURN3(), mint((LC_MPH, [(LC_NAME, -2)]))), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:148 -3 are due, only -2 burned
    ("rej-burn-burn-too-much", S(Burn(), BRN, BURN3(), mint((LC_MPH, [(LC_NAME, -4)]))), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:148 -4 burned for a datum decrease of 3
    ("rej-burn-mint-instead-of-burn", S(Burn(), BRN, BURN3(), mint((LC_MPH, [(LC_NAME, 3)]))), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:125,148 a positive mint is not the burn value
    ("rej-burn-extra-mint-entry", S(Burn(), BRN, BURN3(), mint((LC_MPH, [(LC_NAME, -3)]), XTRA)), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:148 the minted value must be exactly the burn
    ("rej-burn-one-merchant-output", S(Burn(), BRN, [lo(7 * M, 7), M1()], LC_BURN3), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:149 merchOutTxs.length >= 2 fails
    ("rej-burn-merchant-token-missing", S(Burn(), BRN, [lo(7 * M, 7), M1(tok=0), M2()], LC_BURN3), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:150 the first merchant output must be exactly minAda + the merchant token
    ("rej-burn-merchant-first-output-more-ada", S(Burn(), BRN, [lo(7 * M, 7), M1(lov=2 * M + 1), M2()], LC_BURN3), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:150 Value == is exact, 2000001 ada != minAda
    ("rej-burn-merchant-outputs-swapped", S(Burn(), BRN, [lo(7 * M, 7), M2(), M1()], LC_BURN3), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:150-151 the withdraw output must be the second merchant output, not the first
    ("rej-burn-withdraw-output-short", S(Burn(), BRN, [lo(7 * M, 7), M1(), M2(lov=3 * M - 1)], LC_BURN3), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:151 the second merchant output holds 2999999, not adaWithdraw
    ("rej-burn-withdraw-output-with-token", S(Burn(), BRN, [lo(7 * M, 7), M1(), M2(assets=[XTRA])], LC_BURN3), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:151 the second merchant output must be lovelace only
    ("rej-burn-merchant-token-wrong-policy", S(Burn(), BRN, [lo(7 * M, 7), M1(pol=OTHER_MPH), M2()], LC_BURN3), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:50-51,135 the merchant token is under the fixed merchant policy
    ("rej-burn-thread-token-not-returned", S(Burn(), BRN, [lo(7 * M, 7, tt=0), M1(), M2()], LC_BURN3), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:152 the locked value must keep the thread token
    ("rej-burn-merchant-outputs-at-wrong-key", S(Burn(), BRN, [lo(7 * M, 7), M1(pkh=K_OTHER), M2(pkh=K_OTHER)], LC_BURN3), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:129-130,149 outputs_sent_to the redeemer's key finds none
    ("rej-burn-zero-datum-lc", S(Burn(), (10 * M, 0), [lo(7 * M, 0), M1(), M2()]), dat(10 * M, 0), Burn(), "reject", "reject"),  # lcValidator.hl:126 datum.get_ratio divides by lcAmount = 0, an error
    ("rej-burn-two-locked-outputs", S(Burn(), BRN, [lo(7 * M, 7), lo(7 * M, 7), M1(), M2()], LC_BURN3), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:118,157-159 txOutputs.length == 1
    ("rej-burn-datum-hash-output", S(Burn(), BRN, [lo(7 * M, dk="hash"), M1(), M2()], LC_BURN3), dat(*BRN), Burn(), "reject", "reject"),  # lcValidator.hl:119-120,155 a non-inline continuing datum
    ("rej-minting-purpose", S(AddAda, ADD, [lo(5 * M)], RW3, purpose=MINT_P), None, AddAda, "reject", "reject"),  # lcValidator.hl:60 ctx.get_current_validator_hash fails outside a spending purpose
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
