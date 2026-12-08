# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-025-cardano-foundation-template-payment-spli):
#   unit: CU-025-cardano-foundation-template-payment-spli
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : payment-splitter/onchain/aiken/validators/payment-splitter.ak
#   fetched blob sha: 4f624d46df98f62f8a92479c20fc574fdb840769 (origin: github; bytes fetched at the pinned commit)
#   source sha256: e6d3807780956d4efc491cf6961a0b1d12ef475d5cea5a487dd0752102dcf7d2 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the source validator is parameterised over script_hashes: List<VerificationKeyHash>
# (payment-splitter.ak:23). The battery instantiates the pinned test's five payees (:226-233).
# `:- param(script_hashes, data)` is bound from this sidecar (SUB-PARAM-1; deployment configuration,
# never source literals).
# (CU-025-cardano-foundation-template-payment-spli.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: data parameter list read with un_list_data/list_elem,
# sum_all per-payee nets, count_all closed-set check; any payee count).
# WIRE SHAPE (verified row-by-row against the fetched original
# payment-splitter.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: payment-splitter.ak:15-17 KIND record Datum {owner: VerificationKeyHash} (Constr tag 0 arity 1), carried as Option<Datum> (payment-splitter.ak:25)
#   redeemer: payment-splitter.ak:19-21 KIND record Redeemer {message: ByteArray} (Constr tag 0 arity 1)
# WIRE-DATUM: Constr(tags=0;arity=1)|none @ payment-splitter.ak:15-17
# WIRE-REDEEMER: Constr(tags=0;arity=1) @ payment-splitter.ak:19-21
#   row 1: payment-splitter.ak:107-224
#   row 2: payment-splitter.ak:15-17
#   row 3: payment-splitter.ak:64-68
#   row 4: payment-splitter.ak:77-84
#   row 5: payment-splitter.ak:87-94
#   row 6: payment-splitter.ak:51-62
#   row 7: payment-splitter.ak:61
#   row 8: payment-splitter.ak:72-75
#   row 9: payment-splitter.ak:82-84
#   row 10: payment-splitter.ak:77-81
#   row 11: payment-splitter.ak:33
#   row 12: payment-splitter.ak:41
#   row 13: payment-splitter.ak:19-21
#   row 14: payment-splitter.ak:78-81
#   row 15: payment-splitter.ak:226-355
#   row 16: payment-splitter.ak:87-94
#   row 17: payment-splitter.ak:87-94
#   row 18: payment-splitter.ak:87-94
#   row 19: payment-splitter.ak:38-41
#   row 20: payment-splitter.ak:38-41
#   row 21: payment-splitter.ak:30-31
#   row 22: payment-splitter.ak:30-31
#   row 23: payment-splitter.ak:80-81
#   row 24: payment-splitter.ak:80-81
#   row 25: payment-splitter.ak:80-81
#   row 26: payment-splitter.ak:80-81
#   row 27: payment-splitter.ak:77-81
#   row 28: payment-splitter.ak:102-104
#   row 29: payment-splitter.ak:102-104
#   row 30: payment-splitter.ak:102-104
#   row 31: payment-splitter.ak:102-104
#   row 32: payment-splitter.ak:102-104
#!/usr/bin/env python3
"""Battery CU-025 Cardano Foundation payment splitter (Aiken), FAITHFUL (any payee count).

Oracle: pinned original payment-splitter.ak @ cbc86fc5, validator
split_payment (:23) spend (:24-100): the payees are the script_hashes
parameter wrapped as VerificationKey credentials (:30-31); every distinct
output payment credential must be a payee (closed set, :35-41); each
payee's net is its lovelace paid by the outputs (:51-62) minus, when the
payee owns inputs (input sum > 0, :64-77), the input sum less the
transaction fee (:78-81); every net must equal the first payee's net
(:87-94). The datum Option<Datum> (:25) and redeemer Redeemer (:26) and the
spent reference (:27) are never read; else fails every other purpose
(:102-104). The source verdicts are derived by hand from those lines; the
Aiken original was not executed on the wire (no aiken toolchain), the
oracle is source-derived. Rows 1 and 2 are the source's own test vectors
(:107-224 should_split_equally, :226-355 payment_splitter_should_fail).

Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
The artifact reads the payee list from the data parameter script_hashes
(--params sidecar); the instance is the source test's five payees.
Datum/redeemer rows feed only the declared shapes (Datum Constr 0 [owner],
Redeemer Constr 0 [message], datum-less): malformed unread data is not fed.
"""
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-025-cardano-foundation-template-payment-spli"
TAG = "cu025"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)

# The source test's payee set (payment-splitter.ak:226-233 / 335-342 script_hashes).
P1 = bytes.fromhex("92e2ae51fb03dcc55c471506fe35bdedad9c266b0d09c2b8bc7cb445")
P2 = bytes.fromhex("3cea9e9f66482d00cdacd2087d27173d534b76ce7e3cc86e8a07f434")
P3 = bytes.fromhex("01f3855a5b36569e6ce1bdd8286f2b8b4e764b0e1a90a3e3d8357490")
P4 = bytes.fromhex("ce63d3ad78867ac366cabe17e3f15f76d05e0f99827986f92413c4d8")
P5 = bytes.fromhex("06cae4f91a7e73521cfb42a0dcfe0d90feff52ffa096467995bfb503")
POOL = bytes.fromhex("29ab97f98df7b26c5bfea0c68a727194eca3a14fe41bbe640bce1b8c")  # the test's non-payee funding input
EXT = bytes([0xee]) * 28
SCR = bytes([0x5c]) * 28
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-025-cardano-foundation-template-payment-spli.params.json")
TXID = bytes.fromhex("dd" * 32)
INID = bytes.fromhex("ab" * 32)
FEE = 846025  # the source test's fee (:116)

def key_addr(h):
    return C.ledger_address(h)

def script_addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))

def value_of(v):
    return v if hasattr(v, "pairs") else C.ada_value(v)

def multi(lovelace, policy, token, qty):
    return C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),))),
                  (C.b(policy), C.Map(((C.b(token), C.i(qty)),)))))

def txout(addr, v):
    return C.Constr(0, (addr, value_of(v), C.Constr(0, ()), C.nothing()))

def txin(idx, addr, v):
    return C.Constr(0, (C.tx_out_ref(INID, idx), txout(addr, v)))

SPENT = bytes.fromhex("9ba4830b0cc39293e4666a99fcea97df262a7a89813e580b3b609771e5578a8e")  # the test's spent reference (:109-112), absent from the inputs

def ctx(ins, outs, datum, redeemer, fee=FEE, purpose=None, refs=()):
    info = C.tx_info(inputs=[txin(n, a, v) for n, (a, v) in enumerate(ins)],
                     reference_inputs=[txin(50 + n, a, v) for n, (a, v) in enumerate(refs)],
                     outputs=[txout(a, v) for a, v in outs], fee=fee,
                     signatories=[bytes([0x52]) * 28])
    si = purpose if purpose is not None else C.spending_script_info(SPENT, 0, datum)
    return C.script_context(info, redeemer, si)

K = key_addr
S = script_addr(SCR)
D1 = C.Constr(0, (C.b(P1),))            # Datum {owner} (:15-17)
R1 = C.Constr(0, (C.b(b"Payday"),))     # Redeemer {message} (:19-21)

# The source test's transaction (:113-200): P1 funds 41961442 and receives
# 3000000 plus 41115417 change, the pool input holds 15000000, P2..P5 get 3000000.
INS = [(K(P1), 41961442), (K(POOL), 15000000)]
SHARE = 3000000
CHG = 41115417
OUTS = [(K(P1), SHARE), (K(P1), CHG), (K(P2), SHARE), (K(P3), SHARE), (K(P4), SHARE), (K(P5), SHARE)]

def swap(outs, old, new):
    return [(a, new) if a == old[0] and v == old[1] else (a, v) for a, v in outs]

NOTK = bytes([9]) * 28
MINT = C.minting_script_info(bytes([5]) * 28)
SH = SHARE

cases = [
    ("test vector: P1 funds, 3M each to five payees", ctx(INS, OUTS, D1, R1), D1, R1, "accept", "accept"),  # payment-splitter.ak:107-224 should_split_equally
    ("datum-less spend of the same transaction", ctx(INS, OUTS, None, R1), None, R1, "accept", "accept"),  # payment-splitter.ak:15-17 datum Option<Datum> unread (:25)
    ("pool input at a script credential", ctx([(K(P1), 41961442), (S, 15000000)], OUTS, D1, R1), D1, R1, "accept", "accept"),  # payment-splitter.ak:64-68 only payee inputs are counted
    ("payer is P3, change to P3", ctx([(K(P3), 41961442), (K(POOL), 15000000)], [(K(P3), SH), (K(P3), CHG), (K(P1), SH), (K(P2), SH), (K(P4), SH), (K(P5), SH)], D1, R1), D1, R1, "accept", "accept"),  # payment-splitter.ak:77-84 the funding payee is whichever owns an input
    ("outputs in reverse order", ctx(INS, list(reversed(OUTS)), D1, R1), D1, R1, "accept", "accept"),  # payment-splitter.ak:87-94 order-insensitive
    ("P2 paid by two outputs 1.5M+1.5M", ctx(INS, [o for o in OUTS if o != (K(P2), SH)] + [(K(P2), 1500000), (K(P2), 1500000)], D1, R1), D1, R1, "accept", "accept"),  # payment-splitter.ak:51-62 per-payee output sum
    ("P2 output carries a native token", ctx(INS, swap(OUTS, (K(P2), SH), multi(SH, NOTK, b"tk", 5)), D1, R1), D1, R1, "accept", "accept"),  # payment-splitter.ak:61 lovelace_of only
    ("payer input carries a native token", ctx([(K(P1), multi(41961442, NOTK, b"tk", 5)), (K(POOL), 15000000)], OUTS, D1, R1), D1, R1, "accept", "accept"),  # payment-splitter.ak:72-75 lovelace_of only
    ("no payee input, 3M each", ctx([(K(POOL), 15000000)], [(K(P1), SH), (K(P2), SH), (K(P3), SH), (K(P4), SH), (K(P5), SH)], D1, R1), D1, R1, "accept", "accept"),  # payment-splitter.ak:82-84 no fee-payer correction
    ("P1 and P2 both fund, fee 1M", ctx([(K(P1), 20000000), (K(P2), 20000000), (K(POOL), 14000000)], [(K(P1), 22000000), (K(P2), 22000000), (K(P3), SH), (K(P4), SH), (K(P5), SH)], D1, R1, fee=1000000), D1, R1, "accept", "accept"),  # payment-splitter.ak:77-81 each owning payee is corrected
    ("payee reference input ignored", ctx(INS, OUTS, D1, R1, refs=[(K(P2), 5000000)]), D1, R1, "accept", "accept"),  # payment-splitter.ak:33 only inputs are read
    ("no outputs at all", ctx([(K(POOL), 15000000)], [], D1, R1), D1, R1, "accept", "accept"),  # payment-splitter.ak:41 empty closed set, :87-94 all nets zero
    ("redeemer with an empty message", ctx(INS, OUTS, D1, C.Constr(0, (C.b(b""),))), D1, C.Constr(0, (C.b(b""),)), "accept", "accept"),  # payment-splitter.ak:19-21 redeemer unread
    ("fee 0 with the matching change", ctx([(K(P1), 41961442), (K(POOL), 15000000)], swap(OUTS, (K(P1), CHG), 41961442), D1, R1, fee=0), D1, R1, "accept", "accept"),  # payment-splitter.ak:78-81 net uses the fee field
    ("test vector: only P1 and P2 paid 8M", ctx([(K(P1), 41961442), (K(POOL), 16000000)], [(K(P1), 8000000), (K(P1), CHG), (K(P2), 8000000)], D1, R1), D1, R1, "reject", "reject"),  # payment-splitter.ak:226-355 payment_splitter_should_fail
    ("P2 receives 4M, others 3M", ctx(INS, swap(OUTS, (K(P2), SH), 4000000), D1, R1), D1, R1, "reject", "reject"),  # payment-splitter.ak:87-94 unequal split
    ("P5 unpaid", ctx(INS, [o for o in OUTS if o != (K(P5), SH)], D1, R1), D1, R1, "reject", "reject"),  # payment-splitter.ak:87-94 net 0 against 3M
    ("first payee P1 receives 4M, others 3M", ctx(INS, swap(OUTS, (K(P1), SH), 4000000), D1, R1), D1, R1, "reject", "reject"),  # payment-splitter.ak:87-94 every net equals the first payee's
    ("extra output to a non-payee key", ctx(INS, OUTS + [(K(EXT), 1000000)], D1, R1), D1, R1, "reject", "reject"),  # payment-splitter.ak:38-41 closed set
    ("change output back to the pool key", ctx(INS, OUTS + [(K(POOL), 15000000)], D1, R1), D1, R1, "reject", "reject"),  # payment-splitter.ak:38-41 closed set
    ("extra output at P2's hash as a script credential", ctx(INS, OUTS + [(script_addr(P2), 1000000)], D1, R1), D1, R1, "reject", "reject"),  # payment-splitter.ak:30-31 payees are VerificationKey credentials
    ("P2's share paid to a script credential of P2's hash", ctx(INS, [o for o in OUTS if o != (K(P2), SH)] + [(script_addr(P2), SH)], D1, R1), D1, R1, "reject", "reject"),  # payment-splitter.ak:30-31 script credential is no payee
    ("fee field 900000 does not balance", ctx(INS, OUTS, D1, R1, fee=900000), D1, R1, "reject", "reject"),  # payment-splitter.ak:80-81 net reads the fee field
    ("payer change output missing", ctx(INS, [o for o in OUTS if o != (K(P1), CHG)], D1, R1), D1, R1, "reject", "reject"),  # payment-splitter.ak:80-81 negative net for the funding payee
    ("payer change short by 1", ctx(INS, swap(OUTS, (K(P1), CHG), CHG - 1), D1, R1), D1, R1, "reject", "reject"),  # payment-splitter.ak:80-81 net 1 below the others
    ("payer change over by 1", ctx(INS, swap(OUTS, (K(P1), CHG), CHG + 1), D1, R1), D1, R1, "reject", "reject"),  # payment-splitter.ak:80-81 net 1 above the others
    ("two payees fund, P2 output 1 short", ctx([(K(P1), 20000000), (K(P2), 20000000), (K(POOL), 14000000)], [(K(P1), 22000000), (K(P2), 21999999), (K(P3), SH), (K(P4), SH), (K(P5), SH)], D1, R1, fee=1000000), D1, R1, "reject", "reject"),  # payment-splitter.ak:77-81 each owning payee is corrected
    ("base split under minting purpose", ctx(INS, OUTS, D1, R1, purpose=MINT), None, R1, "reject", "reject"),  # payment-splitter.ak:102-104 else fails
    ("base split under rewarding purpose", ctx(INS, OUTS, D1, R1, purpose=C.rewarding_script_info()), None, R1, "reject", "reject"),  # payment-splitter.ak:102-104 else fails
    ("base split under certifying purpose", ctx(INS, OUTS, D1, R1, purpose=C.certifying_script_info()), None, R1, "reject", "reject"),  # payment-splitter.ak:102-104 else fails
    ("base split under voting purpose", ctx(INS, OUTS, D1, R1, purpose=C.voting_script_info()), None, R1, "reject", "reject"),  # payment-splitter.ak:102-104 else fails
    ("base split under proposing purpose", ctx(INS, OUTS, D1, R1, purpose=C.proposing_script_info()), None, R1, "reject", "reject"),  # payment-splitter.ak:102-104 else fails
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
