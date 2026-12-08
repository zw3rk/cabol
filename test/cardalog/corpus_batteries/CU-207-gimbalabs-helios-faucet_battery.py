# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-207-gimbalabs-helios-faucet):
#   unit: CU-207-gimbalabs-helios-faucet
#   original: gimbalabs/ppbl-2024-helios-examples @ 59037411336a80e8e48555a0b6173aa5ff55dddd : contracts/faucet.hl
#   fetched blob sha: 07b2cbf8241b915e33f630b7ac444c6ff18101e4 (origin: github)
#   source sha256: aff230e8edcdca094744dcdb3a711fd90267a29961bf7b58121178419d4f2c03
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: ACCESS_TOKEN_SYMBOL and FAUCET_TOKEN_SYMBOL are empty-bytes
# placeholder consts (faucet.hl:15-16); the artifact carries them as
# `:- param(faucet_symbol, bytes)` / `:- param(access_symbol, bytes)` bound from
# the sidecar (SUB-PARAM-1): faucet policy f1*28, access policy a1*28. The
# oracle verdicts are faucet.hl evaluated with those two constants set to the
# same instance (CU-207-gimbalabs-helios-faucet.params.json, sha256 bound by the checker).
# SOURCE COPY: repo artifact (v0.2.0 open-world dialect): bare-list datum read
# positionally; Withdraw redeemer as a `:- data` constructor; exactly-one script
# output via count_all(out_script_hash); first sender output (lowest index) via
# a zero-earlier-count; asset deltas via out_asset/4; spent input via
# own_out_ref/3 + tx_input/3; inline continuation datum equal to the spent datum.
# WIRE SHAPE (verified row-by-row against the fetched original faucet.hl):
# ENCODER (original type definitions fixing tag/arity/field order): struct Datum / enum Redeemer (faucet.hl:3-13)
#   datum: struct Datum {withdrawalAmount: Int, faucetTokenName: ByteArray} =
#     bare Data list [I amount, B name] (faucet.hl:3-6; Helios lowers a multi-field struct to a list)
#   redeemer: enum Redeemer {Withdraw {senderPkh, accessTokenName}} = Constr 0 [B pkh, B name] (faucet.hl:8-13)
# WIRE-DATUM: list:2 @ faucet.hl:3-6 | none @ faucet.hl:18
# WIRE-REDEEMER: Constr(tags=0;arity=2) @ faucet.hl:8-13 | Constr(tags=1;arity=2) @ faucet.hl:59
#   (row 18 feeds redeemer tag 1: the else arm rejects; row 22 feeds an absent datum)
#   row 1: faucet.hl:38-51 (withdraw, exact amounts: ACCEPT)
#   row 2: faucet.hl:21,38 (outputs in the other order: ACCEPT, no ordering rule on the continuation)
#   row 3: faucet.hl:37-39 (extra output to the sender after the first and an unrelated output: ACCEPT, length >= 1)
#   row 4: faucet.hl:42-43 (head is the FIRST output to the sender; tokens only on the second: REJECT)
#   row 5: faucet.hl:42-43 (tokens on the first sender output, second sender output also holds some: ACCEPT)
#   row 6: faucet.hl:38 (two outputs locked by the validator: REJECT)
#   row 7: faucet.hl:38 (no continuation output: REJECT)
#   row 8: faucet.hl:39 (no output to the redeemer sender: REJECT)
#   row 9: faucet.hl:44 (continuation keeps 1 more than allowed, delta 99: REJECT)
#   row 10: faucet.hl:44 (continuation keeps 1 fewer, delta 101: REJECT)
#   row 11: faucet.hl:45 (recipient gets 99: REJECT)
#   row 12: faucet.hl:45 (recipient gets 101: REJECT)
#   row 13: faucet.hl:46 (no access token: REJECT)
#   row 14: faucet.hl:46 (two access tokens: REJECT)
#   row 15: faucet.hl:32-36,46 (access token of the redeemer name absent, other name present: REJECT)
#   row 16: faucet.hl:47-51 (continuation datum with another amount: REJECT)
#   row 17: faucet.hl:47-51 (continuation datum with another token name: REJECT)
#   row 18: faucet.hl:59 (redeemer constructor tag 1: REJECT)
#   row 19: faucet.hl:47-53 (continuation with a datum hash, not inline: REJECT)
#   row 20: faucet.hl:47-53 (continuation without a datum: REJECT)
#   row 21: faucet.hl:40-46 (zero withdrawal amount, nothing moves, one access token: ACCEPT)
#   row 22: faucet.hl:18 (spent input without a datum: REJECT)
#   row 23: faucet.hl:1 (minting purpose: REJECT)
#   row 24: faucet.hl:22 (own input is the second of two inputs: ACCEPT)
#   row 25: faucet.hl:21 (continuation at a pubkey address, script output absent: REJECT)
#   row 26: faucet.hl:41,44 (own input holds no stock, a sibling holds it; only the current input counts: REJECT)
#   row 27: faucet.hl:18 (spending datum of one field: REJECT)
#   row 28: faucet.hl:42-46 (recipient also receives a foreign token: ACCEPT)
"""Battery CU-207-gimbalabs-helios-faucet (FAITHFUL).

Oracle: pinned original faucet.hl @ 59037411. A Withdraw spend needs exactly
one validator-locked output and >= 1 output to senderPkh; the first sender
output must hold exactly withdrawalAmount faucet tokens and one access token,
the faucet stock must drop by withdrawalAmount, and the continuation must
carry the spent datum inline (:38-53). Every verdict is derived from the
source text and cited per row.
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-207-gimbalabs-helios-faucet"
TAG = "cu207"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")
ORIG = "faucet.hl"

FS = "f1" * 28          # faucet token policy
AS = "a1" * 28          # access token policy
FN = "666175636574"     # "faucet"
AN = "616363657373"     # "access"
AN2 = "6f74686572"      # "other"
SENDER = "5e" * 28
OTHERPK = "6f" * 28


def dat(amount=100, name=FN):
    return "List [I %d, B #%s]" % (amount, name)


DATUM = dat()
RED = "Constr 0 [B #%s, B #%s]" % (SENDER, AN)


def inp(stock=1000, datum=DATUM, sh=SH):
    return txin(OWN, 0, txout(sh, 2_000_000, {(FS, FN): stock}, script=True, datum="Constr 2 [%s]" % datum))


def cont(stock=900, datum="Constr 2 [%s]" % DATUM, sh=SH, script=True, h=None):
    return txout(h or sh, 2_000_000, {(FS, FN): stock}, script=script, datum=datum)


def pay(faucet=100, access=1, acc_name=AN, to=SENDER, extra=None):
    ex = {}
    if faucet:
        ex[(FS, FN)] = faucet
    if access:
        ex[(AS, acc_name)] = access
    ex.update(extra or {})
    return txout(to, 2_000_000, ex)


NORM = txin(OTHER, 0, txout(BEN, 5_000_000))


def c(outs, ins=None, red=RED, datum=DATUM, purpose="spend"):
    ins = ins or [inp()]
    if purpose == "spend":
        pur = spend(OWN, 0, datum)
    elif purpose == "nodatum":
        pur = spend(OWN, 0, None)
    else:
        pur = purpose
    return (ctxv(inputs=ins, outputs=outs, purpose=pur, redeemer=red),
            None if purpose == "nodatum" else datum, red)


rows = [
  ("withdraw exact", "Accept", "Accept", c([cont(), pay()]), ORIG + ":38-51"),
  ("outputs in the other order", "Accept", "Accept", c([pay(), cont()]), ORIG + ":21,38"),
  ("extra sender output after the first + unrelated output", "Accept", "Accept",
   c([cont(), pay(), pay(0, 0), txout(BEN, 2_000_000)]), ORIG + ":37-39"),
  ("tokens only on the second sender output (head is first)", "Reject", "Reject",
   c([cont(), pay(0, 0), pay()]), ORIG + ":42-43"),
  ("first sender output right, second also holds tokens", "Accept", "Accept",
   c([cont(), pay(), pay(7, 3)]), ORIG + ":42-43"),
  ("two validator-locked outputs", "Reject", "Reject", c([cont(), cont(), pay()]), ORIG + ":38"),
  ("no continuation output", "Reject", "Reject", c([pay()]), ORIG + ":38"),
  ("no output to the redeemer sender", "Reject", "Reject", c([cont(), pay(to=OTHERPK)]), ORIG + ":39"),
  ("continuation keeps 901 (delta 99)", "Reject", "Reject", c([cont(901), pay()]), ORIG + ":44"),
  ("continuation keeps 899 (delta 101)", "Reject", "Reject", c([cont(899), pay()]), ORIG + ":44"),
  ("recipient gets 99", "Reject", "Reject", c([cont(), pay(99)]), ORIG + ":45"),
  ("recipient gets 101", "Reject", "Reject", c([cont(), pay(101)]), ORIG + ":45"),
  ("no access token", "Reject", "Reject", c([cont(), pay(access=0)]), ORIG + ":46"),
  ("two access tokens", "Reject", "Reject", c([cont(), pay(access=2)]), ORIG + ":46"),
  ("access token of another name only", "Reject", "Reject", c([cont(), pay(acc_name=AN2)]), ORIG + ":32-36,46"),
  ("continuation datum with another amount", "Reject", "Reject",
   c([cont(datum="Constr 2 [%s]" % dat(101)), pay()]), ORIG + ":47-51"),
  ("continuation datum with another token name", "Reject", "Reject",
   c([cont(datum="Constr 2 [%s]" % dat(100, AN2)), pay()]), ORIG + ":47-51"),
  ("redeemer constructor tag 1", "Reject", "Reject",
   c([cont(), pay()], red="Constr 1 [B #%s, B #%s]" % (SENDER, AN)), ORIG + ":59"),
  ("continuation with a datum hash", "Reject", "Reject",
   c([cont(datum="Constr 1 [B #%s]" % DH), pay()]), ORIG + ":47-53"),
  ("continuation without a datum", "Reject", "Reject",
   c([cont(datum="Constr 0 []"), pay()]), ORIG + ":47-53"),
  ("zero withdrawal amount", "Accept", "Accept",
   c([cont(1000, datum="Constr 2 [%s]" % dat(0)), pay(0, 1)], ins=[inp(1000, dat(0))], datum=dat(0)), ORIG + ":40-46"),
  ("spent input without a datum", "Reject", "Reject", c([cont(), pay()], purpose="nodatum"), ORIG + ":18"),
  ("minting purpose", "Reject", "Reject",
   c([cont(), pay()], purpose="Constr 0 [B #%s]" % CS), ORIG + ":1"),
  ("own input second of two", "Accept", "Accept", c([cont(), pay()], ins=[NORM, inp()]), ORIG + ":22"),
  ("continuation at a pubkey address", "Reject", "Reject", c([cont(script=False, h=BEN), pay()]), ORIG + ":21"),
  ("sibling input carries the stock, own input empty", "Reject", "Reject",
   c([cont(900), pay()], ins=[inp(0), txin(OTHER, 1, txout(SH, 2_000_000, {(FS, FN): 1000}, script=True))]), ORIG + ":22,41,44"),
  ("spending datum with one field", "Reject", "Reject",
   c([cont(), pay()], ins=[inp(datum="List [I 100]")], datum="List [I 100]"), ORIG + ":3-6,18"),
  ("recipient also receives a foreign token", "Accept", "Accept",
   c([cont(), pay(extra={(OWN, "01"): 5})]), ORIG + ":42-46"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
