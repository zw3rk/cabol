# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-211-pebble-linear-vesting):
#   unit: CU-211-pebble-linear-vesting
#   original: HarmonicLabs/pebble @ 9f1ee2edb7d8a9e12093146bf0757118ac957ae1 : examples/linear-vesting/src/index.pebble
#   fetched blob sha: 9cf4c3670a4a445aee8d3d1eb65fbf02bd8cc27c (origin: github)
#   source sha256: 8e1eee768bf3e6b310112175d29cb132aa22ec96dd376c0d776d40593e5cabf5
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none; beneficiary, start, end, total and claimed ride the datum (index.pebble:34-39).
# SOURCE COPY: repo artifact (v0.2.0 open-world dialect): vesting_state/5 datum and
# claim/1 redeemer as `:- data` types; raw finite lower bound via tx_validity;
# vested as three exclusive clauses (0 / total / total * elapsed div duration);
# spent input via own_out_ref/3 + tx_input/3; one own-credential input by
# count_all(out_script_hash); one own-address output (whole address) with the
# schedule intact and claimed + amount; nothing required when remaining <= 0.
# WIRE SHAPE (verified row-by-row against the fetched original index.pebble):
# ENCODER (original type definitions fixing tag/arity/field order): state Vesting + claim method (index.pebble:34-103)
#   datum: state Vesting = Constr 0 [B beneficiary, I start, I end, I total, I claimed] (index.pebble:34-39)
#   redeemer: method claim(amount) = Constr 0 [I amount] (index.pebble:42)
# WIRE-DATUM: Constr(tags=0;arity=5) @ index.pebble:34-39 | int @ index.pebble:34-39 | Constr(tags=0;arity=4) @ index.pebble:34-39
# WIRE-REDEEMER: Constr(tags=0;arity=1) @ index.pebble:42 | Constr:1:1 (row 35 redeemer tag 1, no such method) @ index.pebble:42
#   (row 36 feeds an int datum and row 37 a four-field datum; row 35 feeds an out-of-method redeemer tag as a negative control)
#   row 1: index.pebble:45-101 (claim 2,000,000 at the half, continuation with claimed advanced: ACCEPT)
#   row 2: index.pebble:61 (claim exactly the vested 5,000,000 at the half: ACCEPT)
#   row 3: index.pebble:61 (claim one lovelace over the vested: REJECT)
#   row 4: index.pebble:61 (claimed 3,000,000 already, claim the remaining vested 2,000,000: ACCEPT)
#   row 5: index.pebble:61 (claimed 3,000,000 already, claim 2,000,001: REJECT)
#   row 6: index.pebble:57-58,81 (after the end claim everything, no continuation needed: ACCEPT)
#   row 7: index.pebble:58 (exactly at end the clamp yields total: ACCEPT)
#   row 8: index.pebble:57-59 (one before end, claim the whole total: REJECT)
#   row 9: index.pebble:59,81-98 (one before end, claim 9,999,990 = floor, remainder continues: ACCEPT)
#   row 10: index.pebble:57 (at start, nothing vested, claim 1: REJECT)
#   row 11: index.pebble:57 (before start, claim 1: REJECT)
#   row 12: index.pebble:59 (one after start, vested 10, claim 10: ACCEPT)
#   row 13: index.pebble:59 (one after start, vested 10, claim 11: REJECT)
#   row 14: index.pebble:46 (claim 0: REJECT)
#   row 15: index.pebble:46 (claim -1: REJECT)
#   row 16: index.pebble:45 (beneficiary does not sign: REJECT)
#   row 17: index.pebble:52 (lower bound -inf: REJECT)
#   row 18: index.pebble:52 (open lower bound at the half, closure ignored: ACCEPT)
#   row 19: index.pebble:81-83 (remaining > 0 and no continuation output: REJECT)
#   row 20: index.pebble:83 (continuation one lovelace short of remaining: REJECT)
#   row 21: index.pebble:83 (continuation above remaining and carrying a token: ACCEPT)
#   row 22: index.pebble:94 (continuation beneficiary changed: REJECT)
#   row 23: index.pebble:95 (continuation start changed: REJECT)
#   row 24: index.pebble:96 (continuation end changed: REJECT)
#   row 25: index.pebble:97 (continuation total changed: REJECT)
#   row 26: index.pebble:98 (claimed advanced by amount - 1: REJECT)
#   row 27: index.pebble:98 (claimed advanced by amount + 1: REJECT)
#   row 28: index.pebble:85 (continuation with a datum hash: REJECT)
#   row 29: index.pebble:85 (continuation without a datum: REJECT)
#   row 30: index.pebble:101 (two outputs at the own address: REJECT)
#   row 31: index.pebble:82,101 (a second output at the script with another stake part is not counted: ACCEPT)
#   row 32: index.pebble:82 (continuation at the script with another stake part only: REJECT, whole address)
#   row 33: index.pebble:68-73 (two own-credential inputs, second with another stake part: REJECT, payment credential)
#   row 34: index.pebble:73 (a second input that is not at the script: ACCEPT)
#   row 35: index.pebble:42 (redeemer constructor tag 1, no such method: REJECT)
#   row 36: index.pebble:34-39 (int datum: REJECT)
#   row 37: index.pebble:34-39 (datum of four fields: REJECT)
#   row 38: index.pebble:43 (minting purpose: REJECT)
#   row 39: index.pebble:75,81 (claim above the locked lovelace but within vested: ACCEPT, remaining <= 0)
#   row 40: index.pebble:59 (total 10,000,001 at the half, vested floors to 5,000,000, claim 5,000,000: ACCEPT)
#   row 41: index.pebble:59 (total 10,000,001 at the half, claim 5,000,001: REJECT)
"""Battery CU-211-pebble-linear-vesting (FAITHFUL).

Oracle: pinned original index.pebble @ 9f1ee2ed (linear-vesting). claim needs
the beneficiary signature, amount > 0, a finite raw lower bound, amount <=
vested(t) - claimed with vested clamped to [0, total] and floored, exactly one
own-credential input, and (when remaining > 0) one whole-address continuation
with >= remaining lovelace and the same schedule with claimed + amount.
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-211-pebble-linear-vesting"
TAG = "cu211"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "index.pebble"

BENK = "be" * 28
OTHERK = "0e" * 28
STK1 = "51" * 28
STK2 = "52" * 28
S, E, T = 1_000_000, 2_000_000, 10_000_000
HALF = 1_500_000


def addr_s(h, stk):
    return "Constr 0 [Constr 1 [B #%s], Constr 0 [Constr 0 [Constr 0 [B #%s]]]]" % (h, stk)


def txo(a, lovelace, datum="Constr 0 []", extra=None):
    v = {("", ""): lovelace}
    v.update(extra or {})
    return "Constr 0 [%s, %s, %s, Constr 1 []]" % (a, value(v), datum)


OWNA = addr_s(SH, STK1)
OTHERA = addr_s(SH, STK2)


def dat(b=BENK, s=S, e=E, t=T, c=0):
    return "Constr 0 [B #%s, I %d, I %d, I %d, I %d]" % (b, s, e, t, c)


def inline(d):
    return "Constr 2 [%s]" % d


def red(amount):
    return "Constr 0 [I %d]" % amount


def own_in(locked, d):
    return txin(OWN, 0, txo(OWNA, locked, inline(d)))


def cont(lovelace, d, a=OWNA, datum=None, extra=None):
    return txo(a, lovelace, inline(d) if datum is None else datum, extra)


def c(amount, outs, t=HALF, locked=T, d=None, dnew=None, sigs=(BENK,), closed=True, lower=None,
      extra_ins=(), redeemer=None, purpose="spend", datum=None):
    d = d or dat()
    lo = lower if lower is not None else fin(t)
    ins = [own_in(locked, d)] + list(extra_ins)
    dd = d if datum is None else datum
    pur = spend(OWN, 0, dd) if purpose == "spend" else purpose
    return (ctxv(inputs=ins, outputs=outs, sigs=sigs, purpose=pur,
                 redeemer=redeemer or red(amount),
                 validity=rngv(lo=lo, lo_closed=closed)), dd, redeemer or red(amount))


def go(amount, t=HALF, locked=T, d=None, claimed=0, **kw):
    """A well-formed claim: continuation holds locked - amount with claimed advanced."""
    d = d or dat(c=claimed)
    outs = kw.pop("outs", None)
    if outs is None:
        rem = locked - amount
        nd = dat(d_b(d), d_s(d), d_e(d), d_t(d), claimed + amount)
        outs = [cont(rem, nd)] if rem > 0 else [txout(BEN, 1_000_000)]
    return c(amount, outs, t=t, locked=locked, d=d, **kw)


def _f(d, i):
    return d.split("[", 1)[1].rstrip("]").split(",")[i].strip()


def d_b(d): return _f(d, 0).split("#")[1]
def d_s(d): return int(_f(d, 1).split()[1])
def d_e(d): return int(_f(d, 2).split()[1])
def d_t(d): return int(_f(d, 3).split()[1])


NEWD = lambda amount, **kw: dat(c=amount, **kw)

rows = [
  ("claim 2,000,000 at the half", "Accept", "Accept", go(2_000_000), ORIG + ":45-101"),
  ("claim exactly the vested 5,000,000", "Accept", "Accept", go(5_000_000), ORIG + ":61"),
  ("claim one over the vested", "Reject", "Reject", go(5_000_001), ORIG + ":61"),
  ("claimed 3,000,000, claim the remaining vested 2,000,000", "Accept", "Accept",
   go(2_000_000, locked=7_000_000, claimed=3_000_000), ORIG + ":61"),
  ("claimed 3,000,000, claim 2,000,001", "Reject", "Reject",
   go(2_000_001, locked=7_000_000, claimed=3_000_000), ORIG + ":61"),
  ("after the end claim everything", "Accept", "Accept", go(T, t=2_500_000), ORIG + ":57-58,81"),
  ("exactly at end", "Accept", "Accept", go(T, t=E), ORIG + ":58"),
  ("one before end claim the whole total", "Reject", "Reject", go(T, t=E - 1), ORIG + ":57-59"),
  ("one before end claim the floored 9,999,990", "Accept", "Accept", go(9_999_990, t=E - 1), ORIG + ":59,81-98"),
  ("at start claim 1", "Reject", "Reject", go(1, t=S), ORIG + ":57"),
  ("before start claim 1", "Reject", "Reject", go(1, t=S - 1), ORIG + ":57"),
  ("one after start claim vested 10", "Accept", "Accept", go(10, t=S + 1), ORIG + ":59"),
  ("one after start claim 11", "Reject", "Reject", go(11, t=S + 1), ORIG + ":59"),
  ("claim 0", "Reject", "Reject", go(0), ORIG + ":46"),
  ("claim -1", "Reject", "Reject", go(-1), ORIG + ":46"),
  ("beneficiary does not sign", "Reject", "Reject", go(2_000_000, sigs=(OTHERK,)), ORIG + ":45"),
  ("lower bound -inf", "Reject", "Reject", go(2_000_000, lower=NEGINF), ORIG + ":52"),
  ("open lower bound at the half", "Accept", "Accept", go(2_000_000, closed=False), ORIG + ":52"),
  ("no continuation output", "Reject", "Reject", go(2_000_000, outs=[txout(BEN, 2_000_000)]), ORIG + ":81-83"),
  ("continuation one lovelace short", "Reject", "Reject",
   go(2_000_000, outs=[cont(7_999_999, dat(c=2_000_000))]), ORIG + ":83"),
  ("continuation above remaining with a token", "Accept", "Accept",
   go(2_000_000, outs=[cont(9_000_000, dat(c=2_000_000), extra={(CS, TN): 3})]), ORIG + ":83"),
  ("continuation beneficiary changed", "Reject", "Reject",
   go(2_000_000, outs=[cont(8_000_000, dat(b=OTHERK, c=2_000_000))]), ORIG + ":94"),
  ("continuation start changed", "Reject", "Reject",
   go(2_000_000, outs=[cont(8_000_000, dat(s=S + 1, c=2_000_000))]), ORIG + ":95"),
  ("continuation end changed", "Reject", "Reject",
   go(2_000_000, outs=[cont(8_000_000, dat(e=E + 1, c=2_000_000))]), ORIG + ":96"),
  ("continuation total changed", "Reject", "Reject",
   go(2_000_000, outs=[cont(8_000_000, dat(t=T + 1, c=2_000_000))]), ORIG + ":97"),
  ("claimed advanced by amount - 1", "Reject", "Reject",
   go(2_000_000, outs=[cont(8_000_000, dat(c=1_999_999))]), ORIG + ":98"),
  ("claimed advanced by amount + 1", "Reject", "Reject",
   go(2_000_000, outs=[cont(8_000_000, dat(c=2_000_001))]), ORIG + ":98"),
  ("continuation with a datum hash", "Reject", "Reject",
   go(2_000_000, outs=[cont(8_000_000, None, datum="Constr 1 [B #%s]" % DH)]), ORIG + ":85"),
  ("continuation without a datum", "Reject", "Reject",
   go(2_000_000, outs=[cont(8_000_000, None, datum="Constr 0 []")]), ORIG + ":85"),
  ("two outputs at the own address", "Reject", "Reject",
   go(2_000_000, outs=[cont(8_000_000, dat(c=2_000_000)), cont(1_000_000, dat(c=2_000_000))]), ORIG + ":101"),
  ("second output at the script with another stake part", "Accept", "Accept",
   go(2_000_000, outs=[cont(8_000_000, dat(c=2_000_000)), cont(1_000_000, dat(c=2_000_000), a=OTHERA)]), ORIG + ":82,101"),
  ("continuation at the script with another stake part only", "Reject", "Reject",
   go(2_000_000, outs=[cont(8_000_000, dat(c=2_000_000), a=OTHERA)]), ORIG + ":82"),
  ("two own-credential inputs, second with another stake part", "Reject", "Reject",
   go(2_000_000, extra_ins=[txin(OTHER, 3, txo(OTHERA, 5_000_000, inline(dat())))]), ORIG + ":68-73"),
  ("a second input that is not at the script", "Accept", "Accept",
   go(2_000_000, extra_ins=[txin(OTHER, 3, txout(BEN, 5_000_000))]), ORIG + ":73"),
  ("redeemer constructor tag 1", "Reject", "Reject",
   go(2_000_000, redeemer="Constr 1 [I 2000000]"), ORIG + ":42"),
  ("int datum", "Reject", "Reject", go(2_000_000, datum="I 5"), ORIG + ":34-39"),
  ("datum of four fields", "Reject", "Reject",
   go(2_000_000, datum="Constr 0 [B #%s, I %d, I %d, I %d]" % (BENK, S, E, T)), ORIG + ":34-39"),
  ("minting purpose", "Reject", "Reject", go(2_000_000, purpose="Constr 0 [B #%s]" % CS), ORIG + ":43"),
  ("claim above locked but within vested (remaining <= 0)", "Accept", "Accept",
   go(4_000_000, t=E, locked=3_000_000, outs=[txout(BEN, 1_000_000)]), ORIG + ":75,81"),
  ("total 10,000,001 at the half, claim floored 5,000,000", "Accept", "Accept",
   go(5_000_000, locked=10_000_001, d=dat(t=10_000_001)), ORIG + ":59"),
  ("total 10,000,001 at the half, claim 5,000,001", "Reject", "Reject",
   go(5_000_001, locked=10_000_001, d=dat(t=10_000_001)), ORIG + ":59"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
