# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-017-cardano-foundation-template-escrow-aiken):
#   unit: CU-017-cardano-foundation-template-escrow-aiken
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : escrow/onchain/aiken/validators/escrow.ak
#   fetched blob sha: 89cbddf53ed625f429030f26a9bec7b08ed90719 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b18ccbecf0ab1c419b5cbfcf471159d7f2b831c0cfa183ceeb8b55632314de36 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator parameters).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: own_out_ref/3 + tx_input/3
# own-input binding, strict decode_data casts of the Address and MValue datum and
# redeemer, map_entry folds for the from_asset_list / value_geq / merge /
# get_all_value_to algebra).
# WIRE SHAPE (verified row-by-row against the fetched original escrow.ak;
# one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: escrow.ak:19-27 EscrowDatum: Initiation Constr 0 [initiator, initiator_assets] | ActiveEscrow Constr 1 [initiator, initiator_assets, recipient, recipient_assets]
#   redeemer: escrow.ak:29-33 EscrowRedeemer: RecipientDeposit Constr 0 [recipient, recipient_assets] | CancelTrade Constr 1 | CompleteTrade Constr 2
# WIRE-DATUM: Constr(tags=0;arity=2)|Constr(tags=1;arity=4)|none @ escrow.ak:19-27
# WIRE-REDEEMER: Constr(tags=0;arity=2)|Constr(tags=1;arity=0)|Constr(tags=2;arity=0)|Constr(tags=3;arity=0)|int @ escrow.ak:29-33
#   row 1: escrow.ak:50-86 (deposit: Initiation -> ActiveEscrow, value covered: both ACCEPT)
#   row 2: escrow.ak:77-85 (deposit: output ada 6M (extra ada rides along): both ACCEPT)
#   row 3: escrow.ak:46-52 (deposit: signed by an outsider, no signature check in the leg: both ACCEPT)
#   row 4: escrow.ak:67-70 (deposit: output initiator bundle reordered: both ACCEPT)
#   row 5: escrow.ak:37 (deposit: spending datum absent: both ACCEPT)
#   row 6: escrow.ak:51 (deposit with an extra foreign input: both ACCEPT)
#   row 7: escrow.ak:51 (deposit with an extra output to a third party: both ACCEPT)
#   row 8: escrow.ak:65 (deposit: output datum recipient differs from the redeemer: both REJECT)
#   row 9: escrow.ak:64 (deposit: output datum initiator changed: both REJECT)
#   row 10: escrow.ak:67-70 (deposit: output initiator bundle 9 instead of 10: both REJECT)
#   row 11: escrow.ak:72-75 (deposit: output recipient bundle differs from the redeemer: both REJECT)
#   row 12: escrow.ak:80-85 (deposit: output ada 4M below input plus deposit: both REJECT)
#   row 13: escrow.ak:80-85 (deposit: output lacks the recipient token: both REJECT)
#   row 14: escrow.ak:57-62 (deposit: output datum is Initiation: both REJECT)
#   row 15: escrow.ak:55-56 (deposit: input datum is ActiveEscrow: both REJECT)
#   row 16: escrow.ak:51 (deposit: two outputs at the escrow address: both REJECT)
#   row 17: escrow.ak:51 (deposit: no output at the escrow address: both REJECT)
#   row 18: escrow.ak:51 (deposit: two inputs at the escrow address: both REJECT)
#   row 19: escrow.ak:54 (deposit: output carries a datum hash: both REJECT)
#   row 20: escrow.ak:54 (deposit: output without a datum: both REJECT)
#   row 21: escrow.ak:53 (deposit: input without an inline datum: both REJECT)
#   row 22: escrow.ak:43 (deposit: own input missing from the inputs: both REJECT)
#   row 23: escrow.ak:101-104 (cancel Initiation: initiator signs: both ACCEPT)
#   row 24: escrow.ak:103 (cancel Initiation: outsider signs: both REJECT)
#   row 25: escrow.ak:103 (cancel Initiation: nobody signs: both REJECT)
#   row 26: escrow.ak:96 (cancel Initiation: an output stays at the escrow address: both REJECT)
#   row 27: escrow.ak:102 (cancel Initiation: initiator is a script address: both REJECT)
#   row 28: escrow.ak:96 (cancel Initiation: two escrow inputs: both REJECT)
#   row 29: escrow.ak:98 (cancel Initiation: input datum is a hash: both REJECT)
#   row 30: escrow.ak:19-22 (cancel Initiation: initiator address with a stake credential: both ACCEPT)
#   row 31: escrow.ak:99 (cancel Initiation: initiator address with a malformed stake field: both REJECT)
#   row 32: escrow.ak:126-131 (cancel Active: initiator signs, both repaid: both ACCEPT)
#   row 33: escrow.ak:126-131 (cancel Active: recipient signs, both repaid: both ACCEPT)
#   row 34: escrow.ak:126-131 (cancel Active: both sign: both ACCEPT)
#   row 35: escrow.ak:112 (cancel Active: initiator repaid across two outputs: both ACCEPT)
#   row 36: escrow.ak:126-131 (cancel Active: outsider signs: both REJECT)
#   row 37: escrow.ak:114-118 (cancel Active: initiator not repaid its token: both REJECT)
#   row 38: escrow.ak:119-123 (cancel Active: recipient short of ada: both REJECT)
#   row 39: escrow.ak:125 (cancel Active: recipient is a script address: both REJECT)
#   row 40: escrow.ak:148-161 (complete: both sign, bundles crossed: both ACCEPT)
#   row 41: escrow.ak:150-153 (complete: crossed with surplus ada: both ACCEPT)
#   row 42: escrow.ak:156-160 (complete: only the initiator signs: both REJECT)
#   row 43: escrow.ak:156-160 (complete: only the recipient signs: both REJECT)
#   row 44: escrow.ak:150-153 (complete: bundles not crossed: both REJECT)
#   row 45: escrow.ak:142-147 (complete: input datum is Initiation: both REJECT)
#   row 46: escrow.ak:139 (complete: an output stays at the escrow address: both REJECT)
#   row 47: escrow.ak:29-33 (redeemer constructor 3: both REJECT)
#   row 48: escrow.ak:29-33 (redeemer integer: both REJECT)
#   row 49: escrow.ak:166-168 (deposit under minting purpose: both REJECT)
#   row 50: escrow.ak:166-168 (deposit under rewarding purpose: both REJECT)
#   row 51: escrow.ak:166-168 (deposit under certifying purpose: both REJECT)
#   row 52: escrow.ak:166-168 (deposit under voting purpose: both REJECT)
#   row 53: escrow.ak:166-168 (deposit under proposing purpose: both REJECT)
#   row 54: escrow.ak:68-74 (deposit: int-keyed bundle entry in datum and redeemer: both REJECT)
#   row 55: escrow.ak:68-74 (deposit: zero-quantity entry in datum and redeemer bundles: both REJECT)
#   row 56: escrow.ak:80-85 (deposit: output ada one lovelace short: both REJECT)
#   row 57: escrow.ak:80-85 (deposit: output drops the initiator token: both REJECT)
#   row 58: escrow.ak:51 (deposit: two identical outputs at the escrow address: both REJECT)
#   row 59: escrow.ak:51 (deposit: extra output at the script with another stake part: both ACCEPT)
#   row 60: escrow.ak:51 (deposit: continuing output at the script with another stake part: both REJECT)
#   row 61: escrow.ak:72-75 (deposit: unsorted tokens in output datum and redeemer: both REJECT)
#   row 62: escrow.ak:72-75 (deposit: repeated token name in output datum and redeemer: both REJECT)
#   row 63: escrow.ak:72-75 (deposit: repeated policy keeps the leftmost entry: both ACCEPT)
#   row 64: escrow.ak:72-75 (deposit: repeated policy differs only in the shadowed entry: both ACCEPT)
#   row 65: escrow.ak:101-104 (cancel Initiation: unread zero-quantity bundle: both ACCEPT)
#   row 66: escrow.ak:96 (cancel Initiation: second input at another script address: both ACCEPT)
#   row 67: escrow.ak:43 (cancel Initiation: own input listed after a foreign input: both ACCEPT)
#   row 68: escrow.ak:114-123 (cancel Active: surplus repayment: both ACCEPT)
#   row 69: escrow.ak:114-118 (cancel Active: initiator token one short: both REJECT)
#   row 70: escrow.ak:117 (cancel Active: unsorted initiator bundle: both REJECT)
#   row 71: escrow.ak:148-151 (complete: initiator paid across two outputs: both ACCEPT)
#   row 72: escrow.ak:139 (complete: two inputs at the escrow address: both REJECT)
#   row 73: escrow.ak:152-153 (complete: recipient one token short: both REJECT)
#   row 74: escrow.ak:151 (complete: unsorted recipient bundle: both REJECT)
#   row 75: escrow.ak:67-70 (deposit: initiator bundle with a 33-byte token name sorting before tokA: both ACCEPT)
#   row 76: escrow.ak:99 (cancel Initiation: unread initiator bundle with an integer key: both REJECT)
#   row 77: escrow.ak:99 (cancel Initiation: unread initiator bundle with a non-integer quantity: both REJECT)
#   row 78: escrow.ak:19-22 (cancel Initiation: initiator address with a stake pointer: both ACCEPT)
#   row 79: escrow.ak:99 (cancel Initiation: initiator stake credential with an unknown tag: both REJECT)
#   row 80: escrow.ak:67-70 (deposit: single-entry initiator bundle with a 33-byte token name: both ACCEPT)
#   row 81: escrow.ak:67-70 (deposit: initiator bundle tokA then a 33-byte name, descending: both REJECT)
#   row 82: escrow.ak:67-70 (deposit: two 33-byte names sharing a 32-byte prefix, ascending: both ACCEPT)
#   row 83: escrow.ak:67-70 (deposit: two 33-byte names sharing a 32-byte prefix, descending: both REJECT)
#!/usr/bin/env python3
"""Battery CU-017 escrow (Aiken), CardaLog open-world re-expression (FAITHFUL; token names of any length).

Oracle: pinned original escrow.ak @ cbc86fc5: validator escrow spend
(:36-164) ignores its spending datum, finds the own input by its
output reference (:43-44), and dispatches on the redeemer. RecipientDeposit
(:50-87) needs exactly one input and one output at the own full address,
an inline Initiation input datum and an inline ActiveEscrow output datum
keeping both parties and bundles, and an output value covering the input
value plus the recipient bundle. CancelTrade (:95-134) and CompleteTrade
(:138-162) need one input and no output at the own address and an inline
datum, the signature and repayment legs per datum variant. The else
handler (:166-168) rejects every other purpose.

Library semantics the verdicts rely on (cocktail vodka_* and
aiken/cardano helpers are imported at :1-8 and are not part of the pinned
source bytes) are taken from the pinned dependencies (sidan-lab/vodka
0.1.23, aiken-lang/stdlib v3.1.0, per aiken.toml), as read by the
Wave 3a AdaBasic lane: inputs_at/outputs_at filter by full Address
equality, get_all_value_to fold-merges the values of the outputs at one
full Address, value_geq compares every asset of the second value
quantity-wise, from_asset_list builds the dict bundle (policy order
unchecked, a repeated policy keeps its leftmost entry, inner token lists
strictly ascending and non-zero), address_pub_key is Some only for a
VerificationKey payment credential, and key_signed/one_of_keys_signed/
all_key_signed are membership/any/all.

Dual-verdict rows: each row carries the ORIGINAL's verdict (derived by
hand from the cited source lines) and the ARTIFACT's documented verdict;
the harness asserts the artifact behaves as documented at default and
-O1.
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
UNIT = "CU-017-cardano-foundation-template-escrow-aiken"
TAG = "cu017"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

KI = bytes([0x11]) * 28    # initiator key
KR = bytes([0x22]) * 28    # recipient key
KE = bytes([0xee]) * 28    # outsider key
SCR = bytes([0x5c]) * 28   # escrow script
PI = bytes([0x33]) * 28    # initiator token policy
PR = bytes([0x44]) * 28    # recipient token policy
TXID = bytes.fromhex("dd" * 32)
INID = bytes.fromhex("ab" * 32)

def key_addr(h):
    return C.ledger_address(h)

def script_addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))

AI, AR, AE, AS = key_addr(KI), key_addr(KR), key_addr(KE), script_addr(SCR)
AX = script_addr(bytes([0x7d]) * 28)   # a second script address
ASTK = C.Constr(0, (C.Constr(0, (C.b(KI),)), C.just(C.Constr(0, (C.Constr(0, (C.b(bytes([0x55]) * 28),)),)))))  # key address + inline stake key
ABAD = C.Constr(0, (C.Constr(0, (C.b(KI),)), C.i(7)))   # stake field is not a Maybe

def bundle(*assets):
    # assets: (policy, token, qty) in order; one policy entry per policy.
    pols = []
    for p, t, q in assets:
        for e in pols:
            if e[0] == p:
                e[1].append((t, q)); break
        else:
            pols.append((p, [(t, q)]))
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(t), C.i(q)) for t, q in ts))) for p, ts in pols))

IB = bundle((b"", b"", 2_000_000), (PI, b"tokA", 10))          # initiator bundle
RB = bundle((b"", b"", 3_000_000), (PR, b"tokB", 5))           # recipient bundle
IB_REV = bundle((PI, b"tokA", 10), (b"", b"", 2_000_000))      # same bundle, reordered
IB9 = bundle((b"", b"", 2_000_000), (PI, b"tokA", 9))
RB4 = bundle((b"", b"", 3_000_000), (PR, b"tokB", 4))

def initiation(addr=AI, ib=IB):
    return C.Constr(0, (addr, ib))

def active(ia=AI, ib=IB, ra=AR, rb=RB):
    return C.Constr(1, (ia, ib, ra, rb))

NO_DATUM = C.Constr(0, ())
INLINE = lambda d: C.Constr(2, (d,))
HASHED = C.Constr(1, (C.b(bytes([3]) * 32),))

def txout(addr, value, datum=NO_DATUM):
    return C.Constr(0, (addr, value, datum, C.nothing()))

def txin(idx, addr, value, datum=NO_DATUM):
    return C.Constr(0, (C.tx_out_ref(INID, idx), txout(addr, value, datum)))

def ctx(ins, outs, signers, datum, redeemer, own=0, purpose=None):
    info = C.tx_info(inputs=[txin(n, a, v, d) for n, (a, v, d) in enumerate(ins)],
                     outputs=[txout(a, v, d) for a, v, d in outs], fee=200000,
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(INID, own, datum)
    return C.script_context(info, redeemer, si)


AS_STK = C.Constr(0, (C.Constr(1, (C.b(SCR),)), C.just(C.Constr(0, (C.Constr(0, (C.b(bytes([0x55]) * 28),)),)))))  # the escrow script credential with a stake key: another full address
BUNDLE_UNSORTED = bundle((b"", b"", 3_000_000), (PR, b"tokB", 5), (PR, b"tokA", 1))     # tokens not ascending
BUNDLE_DUPTOK = bundle((b"", b"", 3_000_000), (PR, b"tokB", 5), (PR, b"tokB", 5))       # repeated token name
def dup_policy(last):
    # policy PR listed twice: from_asset_list keeps the leftmost entry
    return C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(3_000_000)),))), (C.b(PR), C.Map(((C.b(b"tokB"), C.i(5)),))), (C.b(PR), C.Map(((C.b(b"tokB"), C.i(last)),)))))
LONG = bytes([0x41]) * 33   # a 33-byte token name (beyond the ledger 32-byte bound)
LONG2 = bytes([0x41]) * 32 + bytes([0x42])  # shares the 32-byte prefix with LONG, sorts after it
def long_bundle(*names):
    return C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))), (C.b(PI), C.Map(tuple((C.b(n), C.i(1)) for n in names)))))
IB_LONG = long_bundle(LONG, b"tokA")             # ascending: 0x41.. < tokA
IB_LONG_DESC = long_bundle(b"tokA", LONG)        # descending
IB_LONG_PAIR = long_bundle(LONG, LONG2)          # ascending, equal 32-byte prefix
IB_LONG_PAIR_DESC = long_bundle(LONG2, LONG)     # descending
IB_LONG1 = C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))), (C.b(PI), C.Map(((C.b(LONG), C.i(10)),)))))  # single-entry 33-byte token name

DEP = C.Constr(0, (AR, RB))                  # RecipientDeposit
RB_INT = C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(3_000_000)),))), (C.i(9), C.Map(((C.i(8), C.i(1)),))), (C.b(PR), C.Map(((C.b(b"tokB"), C.i(5)),)))))  # recipient bundle with a non-bytes-keyed entry
DEP_INT = C.Constr(0, (AR, RB_INT))
RB_ZERO = C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(3_000_000)),))), (C.b(PR), C.Map(((C.b(b"tokB"), C.i(5)), (C.b(b"tokZ"), C.i(0)))))))  # recipient bundle with a zero-quantity entry
DEP_ZERO = C.Constr(0, (AR, RB_ZERO))
CANCEL = C.Constr(1, ())
COMPLETE = C.Constr(2, ())
MINT = C.minting_script_info(bytes([5]) * 28)

# Deposit: the escrow input holds the initiator bundle, the output holds
# initiator + recipient bundles with the ActiveEscrow datum.
V_IN = bundle((b"", b"", 2_000_000), (PI, b"tokA", 10))
V_OUT = bundle((b"", b"", 5_000_000), (PI, b"tokA", 10), (PR, b"tokB", 5))
V_OUT_HI = bundle((b"", b"", 6_000_000), (PI, b"tokA", 10), (PR, b"tokB", 5))
V_OUT_LOW = bundle((b"", b"", 4_000_000), (PI, b"tokA", 10), (PR, b"tokB", 5))
V_OUT_NOB = bundle((b"", b"", 5_000_000), (PI, b"tokA", 10))
FUND = (AR, bundle((b"", b"", 10_000_000), (PR, b"tokB", 5)), NO_DATUM)
CHG = (AR, bundle((b"", b"", 4_000_000)), NO_DATUM)
D0 = initiation()
ESC_IN = (AS, V_IN, INLINE(D0))
ESC_OUT = (AS, V_OUT, INLINE(active()))
DIN = [ESC_IN, FUND]
DOUT = [ESC_OUT, CHG]
# Cancel/Complete: the active escrow input holds both bundles.
V_ACT = bundle((b"", b"", 5_000_000), (PI, b"tokA", 10), (PR, b"tokB", 5))
DA = active()
ACT_IN = (AS, V_ACT, INLINE(DA))
INI_PAID = (AI, bundle((b"", b"", 2_000_000), (PI, b"tokA", 10)), NO_DATUM)
RCP_PAID = (AR, bundle((b"", b"", 3_000_000), (PR, b"tokB", 5)), NO_DATUM)
INI_GETS = (AI, bundle((b"", b"", 3_000_000), (PR, b"tokB", 5)), NO_DATUM)    # complete: recipient bundle
RCP_GETS = (AR, bundle((b"", b"", 2_000_000), (PI, b"tokA", 10)), NO_DATUM)   # complete: initiator bundle
INI_LOW = (AI, bundle((b"", b"", 2_000_000)), NO_DATUM)
RCP_LOW = (AR, bundle((b"", b"", 2_000_000), (PR, b"tokB", 5)), NO_DATUM)

cases = [
    ("deposit: Initiation -> ActiveEscrow, value covered", ctx(DIN, DOUT, [], D0, DEP), D0, DEP, "accept", "accept"),  # escrow.ak:50-86 deposit legs, no signature
    ("deposit: output ada 6M (extra ada rides along)", ctx(DIN, [(AS, V_OUT_HI, INLINE(active())), CHG], [], D0, DEP), D0, DEP, "accept", "accept"),  # escrow.ak:77-85 value_geq allows extra
    ("deposit: signed by an outsider", ctx(DIN, DOUT, [KE], D0, DEP), D0, DEP, "accept", "accept"),  # escrow.ak:46-49 anyone can call deposit
    ("deposit: output initiator bundle reordered", ctx(DIN, [(AS, V_OUT, INLINE(active(ib=IB_REV))), CHG], [], D0, DEP), D0, DEP, "accept", "accept"),  # escrow.ak:67-70 from_asset_list equality
    ("deposit: spending datum absent", ctx(DIN, DOUT, [], None, DEP), None, DEP, "accept", "accept"),  # escrow.ak:37 spending datum ignored
    ("deposit with an extra foreign input", ctx(DIN + [(AE, bundle((b"", b"", 1_000_000)), NO_DATUM)], DOUT, [], D0, DEP), D0, DEP, "accept", "accept"),  # escrow.ak:51 only own-address inputs counted
    ("deposit with an extra output to a third party", ctx(DIN, DOUT + [(AE, bundle((b"", b"", 1_000_000)), NO_DATUM)], [], D0, DEP), D0, DEP, "accept", "accept"),  # escrow.ak:51 only own-address outputs counted
    ("deposit: output datum recipient differs from the redeemer", ctx(DIN, [(AS, V_OUT, INLINE(active(ra=AE))), CHG], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:65 recipient must match
    ("deposit: output datum initiator changed", ctx(DIN, [(AS, V_OUT, INLINE(active(ia=AE))), CHG], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:64 initiator must match
    ("deposit: output initiator bundle 9 instead of 10", ctx(DIN, [(AS, V_OUT, INLINE(active(ib=IB9))), CHG], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:67-70 initiator bundle must match
    ("deposit: output recipient bundle differs from the redeemer", ctx(DIN, [(AS, V_OUT, INLINE(active(rb=RB4))), CHG], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:72-75 recipient bundle must match
    ("deposit: output ada 4M below input plus deposit", ctx(DIN, [(AS, V_OUT_LOW, INLINE(active())), CHG], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:80-85 value_geq
    ("deposit: output lacks the recipient token", ctx(DIN, [(AS, V_OUT_NOB, INLINE(active())), CHG], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:80-85 recipient bundle must be present
    ("deposit: output datum is Initiation", ctx(DIN, [(AS, V_OUT, INLINE(D0)), CHG], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:57-62 expect ActiveEscrow
    ("deposit: input datum is ActiveEscrow", ctx([(AS, V_IN, INLINE(DA)), FUND], DOUT, [], DA, DEP), DA, DEP, "reject", "reject"),  # escrow.ak:55-56 expect Initiation
    ("deposit: two outputs at the escrow address", ctx(DIN, DOUT + [(AS, bundle((b"", b"", 1_000_000)), INLINE(active()))], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:51 exactly one output
    ("deposit: no output at the escrow address", ctx(DIN, [CHG], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:51 exactly one output
    ("deposit: two inputs at the escrow address", ctx(DIN + [ESC_IN], DOUT, [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:51 exactly one input
    ("deposit: output carries a datum hash", ctx(DIN, [(AS, V_OUT, HASHED), CHG], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:54 expect InlineDatum
    ("deposit: output without a datum", ctx(DIN, [(AS, V_OUT, NO_DATUM), CHG], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:54 expect InlineDatum
    ("deposit: input without an inline datum", ctx([(AS, V_IN, NO_DATUM), FUND], DOUT, [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:53 expect InlineDatum
    ("deposit: own input missing from the inputs", ctx(DIN, DOUT, [], D0, DEP, own=9), D0, DEP, "reject", "reject"),  # escrow.ak:43 expect Some(own_input)
    ("cancel Initiation: initiator signs", ctx([ESC_IN], [CHG], [KI], D0, CANCEL), D0, CANCEL, "accept", "accept"),  # escrow.ak:101-104 initiator signature alone
    ("cancel Initiation: outsider signs", ctx([ESC_IN], [CHG], [KE], D0, CANCEL), D0, CANCEL, "reject", "reject"),  # escrow.ak:103 key_signed
    ("cancel Initiation: nobody signs", ctx([ESC_IN], [CHG], [], D0, CANCEL), D0, CANCEL, "reject", "reject"),  # escrow.ak:103 key_signed
    ("cancel Initiation: an output stays at the escrow address", ctx([ESC_IN], [CHG, ESC_OUT], [KI], D0, CANCEL), D0, CANCEL, "reject", "reject"),  # escrow.ak:96 no output at own address
    ("cancel Initiation: initiator is a script address", ctx([(AS, V_IN, INLINE(initiation(addr=AS)))], [CHG], [KI], D0, CANCEL), D0, CANCEL, "reject", "reject"),  # escrow.ak:102 address_pub_key is None
    ("cancel Initiation: two escrow inputs", ctx([ESC_IN, ESC_IN], [CHG], [KI], D0, CANCEL), D0, CANCEL, "reject", "reject"),  # escrow.ak:96 exactly one input
    ("cancel Initiation: input datum is a hash", ctx([(AS, V_IN, HASHED)], [CHG], [KI], D0, CANCEL), D0, CANCEL, "reject", "reject"),  # escrow.ak:98 expect InlineDatum
    ("cancel Initiation: initiator address with a stake credential", ctx([(AS, V_IN, INLINE(initiation(addr=ASTK)))], [CHG], [KI], D0, CANCEL), D0, CANCEL, "accept", "accept"),  # escrow.ak:19-22 Address with Some(stake) decodes, key still signs
    ("cancel Initiation: initiator address with a malformed stake field", ctx([(AS, V_IN, INLINE(initiation(addr=ABAD)))], [CHG], [KI], D0, CANCEL), D0, CANCEL, "reject", "reject"),  # escrow.ak:99 expect input_datum: EscrowDatum decodes Address
    ("cancel Active: initiator signs, both repaid", ctx([ACT_IN], [INI_PAID, RCP_PAID], [KI], DA, CANCEL), DA, CANCEL, "accept", "accept"),  # escrow.ak:126-131 either party signs
    ("cancel Active: recipient signs, both repaid", ctx([ACT_IN], [INI_PAID, RCP_PAID], [KR], DA, CANCEL), DA, CANCEL, "accept", "accept"),  # escrow.ak:126-131 either party signs
    ("cancel Active: both sign", ctx([ACT_IN], [INI_PAID, RCP_PAID], [KI, KR], DA, CANCEL), DA, CANCEL, "accept", "accept"),  # escrow.ak:126-131 one_of_keys_signed
    ("cancel Active: initiator repaid across two outputs", ctx([ACT_IN], [(AI, bundle((b"", b"", 1_000_000)), NO_DATUM), (AI, bundle((b"", b"", 1_000_000), (PI, b"tokA", 10)), NO_DATUM), RCP_PAID], [KI], DA, CANCEL), DA, CANCEL, "accept", "accept"),  # escrow.ak:112 get_all_value_to merges outputs
    ("cancel Active: outsider signs", ctx([ACT_IN], [INI_PAID, RCP_PAID], [KE], DA, CANCEL), DA, CANCEL, "reject", "reject"),  # escrow.ak:126-131 one_of_keys_signed
    ("cancel Active: initiator not repaid its token", ctx([ACT_IN], [INI_LOW, RCP_PAID], [KI], DA, CANCEL), DA, CANCEL, "reject", "reject"),  # escrow.ak:114-118 initiator bundle repaid
    ("cancel Active: recipient short of ada", ctx([ACT_IN], [INI_PAID, RCP_LOW], [KI], DA, CANCEL), DA, CANCEL, "reject", "reject"),  # escrow.ak:119-123 recipient bundle repaid
    ("cancel Active: recipient is a script address", ctx([(AS, V_ACT, INLINE(active(ra=AX)))], [INI_PAID, (AX, bundle((b"", b"", 3_000_000), (PR, b"tokB", 5)), NO_DATUM)], [KI, KR], DA, CANCEL), DA, CANCEL, "reject", "reject"),  # escrow.ak:125 address_pub_key is None
    ("complete: both sign, bundles crossed", ctx([ACT_IN], [INI_GETS, RCP_GETS], [KI, KR], DA, COMPLETE), DA, COMPLETE, "accept", "accept"),  # escrow.ak:148-161 crossed swap, both sign
    ("complete: crossed with surplus ada", ctx([ACT_IN], [(AI, bundle((b"", b"", 4_000_000), (PR, b"tokB", 5)), NO_DATUM), RCP_GETS], [KR, KI], DA, COMPLETE), DA, COMPLETE, "accept", "accept"),  # escrow.ak:150-153 value_geq
    ("complete: only the initiator signs", ctx([ACT_IN], [INI_GETS, RCP_GETS], [KI], DA, COMPLETE), DA, COMPLETE, "reject", "reject"),  # escrow.ak:156-160 all_key_signed
    ("complete: only the recipient signs", ctx([ACT_IN], [INI_GETS, RCP_GETS], [KR], DA, COMPLETE), DA, COMPLETE, "reject", "reject"),  # escrow.ak:156-160 all_key_signed
    ("complete: bundles not crossed", ctx([ACT_IN], [INI_PAID, RCP_PAID], [KI, KR], DA, COMPLETE), DA, COMPLETE, "reject", "reject"),  # escrow.ak:150-153 each party receives the other's bundle
    ("complete: input datum is Initiation", ctx([ESC_IN], [INI_GETS, RCP_GETS], [KI, KR], D0, COMPLETE), D0, COMPLETE, "reject", "reject"),  # escrow.ak:142-147 expect ActiveEscrow
    ("complete: an output stays at the escrow address", ctx([ACT_IN], [INI_GETS, RCP_GETS, ESC_OUT], [KI, KR], DA, COMPLETE), DA, COMPLETE, "reject", "reject"),  # escrow.ak:139 no output at own address
    ("redeemer constructor 3", ctx(DIN, DOUT, [], D0, C.Constr(3, ())), D0, C.Constr(3, ()), "reject", "reject"),  # escrow.ak:29-33 no such redeemer
    ("redeemer integer", ctx(DIN, DOUT, [], D0, C.i(0)), D0, C.i(0), "reject", "reject"),  # escrow.ak:29-33 redeemer must decode
    ("deposit under minting purpose", ctx(DIN, DOUT, [], D0, DEP, purpose=MINT), None, DEP, "reject", "reject"),  # escrow.ak:166-168 else fail
    ("deposit under rewarding purpose", ctx(DIN, DOUT, [], D0, DEP, purpose=C.rewarding_script_info()), None, DEP, "reject", "reject"),  # escrow.ak:166-168 else fail
    ("deposit under certifying purpose", ctx(DIN, DOUT, [], D0, DEP, purpose=C.certifying_script_info()), None, DEP, "reject", "reject"),  # escrow.ak:166-168 else fail
    ("deposit under voting purpose", ctx(DIN, DOUT, [], D0, DEP, purpose=C.voting_script_info()), None, DEP, "reject", "reject"),  # escrow.ak:166-168 else fail
    ("deposit under proposing purpose", ctx(DIN, DOUT, [], D0, DEP, purpose=C.proposing_script_info()), None, DEP, "reject", "reject"),  # escrow.ak:166-168 else fail
    ("deposit: int-keyed bundle entry in datum and redeemer", ctx(DIN, [(AS, V_OUT, INLINE(active(rb=RB_INT))), CHG], [], D0, DEP_INT), D0, DEP_INT, "reject", "reject"),  # escrow.ak:68-74 Aiken's typed cast rejects non-bytes keys
    ("deposit: zero-quantity entry in datum and redeemer bundles", ctx(DIN, [(AS, V_OUT, INLINE(active(rb=RB_ZERO))), CHG], [], D0, DEP_ZERO), D0, DEP_ZERO, "reject", "reject"),  # escrow.ak:68-74 from_asset_list rejects zero quantities
    ("deposit: output ada one lovelace short", ctx(DIN, [(AS, bundle((b"", b"", 4_999_999), (PI, b"tokA", 10), (PR, b"tokB", 5)), INLINE(active())), CHG], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:80-85 value_geq off by one
    ("deposit: output drops the initiator token", ctx(DIN, [(AS, bundle((b"", b"", 5_000_000), (PR, b"tokB", 5)), INLINE(active())), CHG], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:80-85 output covers the input value
    ("deposit: two identical outputs at the escrow address", ctx(DIN, DOUT + [ESC_OUT], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:51 every output counts
    ("deposit: extra output at the script with another stake part", ctx(DIN, DOUT + [(AS_STK, bundle((b"", b"", 1_000_000)), NO_DATUM)], [], D0, DEP), D0, DEP, "accept", "accept"),  # escrow.ak:51 outputs_at filters by the full address
    ("deposit: continuing output at the script with another stake part", ctx(DIN, [(AS_STK, V_OUT, INLINE(active())), CHG], [], D0, DEP), D0, DEP, "reject", "reject"),  # escrow.ak:51 no output at the full own address
    ("deposit: unsorted tokens in output datum and redeemer", ctx(DIN, [(AS, V_OUT, INLINE(active(rb=BUNDLE_UNSORTED))), CHG], [], D0, C.Constr(0, (AR, BUNDLE_UNSORTED))), D0, C.Constr(0, (AR, BUNDLE_UNSORTED)), "reject", "reject"),  # escrow.ak:72-75 from_asset_list needs ascending token names
    ("deposit: repeated token name in output datum and redeemer", ctx(DIN, [(AS, V_OUT, INLINE(active(rb=BUNDLE_DUPTOK))), CHG], [], D0, C.Constr(0, (AR, BUNDLE_DUPTOK))), D0, C.Constr(0, (AR, BUNDLE_DUPTOK)), "reject", "reject"),  # escrow.ak:72-75 strictly ascending token names
    ("deposit: repeated policy keeps the leftmost entry", ctx(DIN, [(AS, V_OUT, INLINE(active(rb=dup_policy(7)))), CHG], [], D0, C.Constr(0, (AR, dup_policy(7)))), D0, C.Constr(0, (AR, dup_policy(7))), "accept", "accept"),  # escrow.ak:72-75 from_asset_list leftmost policy wins, value_geq needs 5
    ("deposit: repeated policy differs only in the shadowed entry", ctx(DIN, [(AS, V_OUT, INLINE(active(rb=dup_policy(7)))), CHG], [], D0, C.Constr(0, (AR, dup_policy(9)))), D0, C.Constr(0, (AR, dup_policy(9))), "accept", "accept"),  # escrow.ak:72-75 the dicts are equal
    ("cancel Initiation: unread zero-quantity bundle", ctx([(AS, V_IN, INLINE(initiation(ib=RB_ZERO)))], [CHG], [KI], D0, CANCEL), D0, CANCEL, "accept", "accept"),  # escrow.ak:101-104 initiator_assets is never read
    ("cancel Initiation: second input at another script address", ctx([(AX, V_IN, INLINE(D0)), ESC_IN], [CHG], [KI], D0, CANCEL, own=1), D0, CANCEL, "accept", "accept"),  # escrow.ak:96 inputs_at the own full address
    ("cancel Initiation: own input listed after a foreign input", ctx([(AE, bundle((b"", b"", 1_000_000)), NO_DATUM), ESC_IN], [CHG], [KI], D0, CANCEL, own=1), D0, CANCEL, "accept", "accept"),  # escrow.ak:43 find_input by the output reference
    ("cancel Active: surplus repayment", ctx([ACT_IN], [(AI, bundle((b"", b"", 2_500_000), (PI, b"tokA", 11)), NO_DATUM), (AR, bundle((b"", b"", 3_500_000), (PR, b"tokB", 6)), NO_DATUM)], [KI], DA, CANCEL), DA, CANCEL, "accept", "accept"),  # escrow.ak:114-123 value_geq allows surplus
    ("cancel Active: initiator token one short", ctx([ACT_IN], [(AI, bundle((b"", b"", 2_000_000), (PI, b"tokA", 9)), NO_DATUM), RCP_PAID], [KI], DA, CANCEL), DA, CANCEL, "reject", "reject"),  # escrow.ak:114-118 off by one
    ("cancel Active: unsorted initiator bundle", ctx([(AS, V_ACT, INLINE(active(ib=bundle((b"", b"", 2_000_000), (PI, b"tokB", 1), (PI, b"tokA", 1)))))], [INI_PAID, RCP_PAID], [KI], DA, CANCEL), DA, CANCEL, "reject", "reject"),  # escrow.ak:117 from_asset_list needs ascending token names
    ("complete: initiator paid across two outputs", ctx([ACT_IN], [(AI, bundle((b"", b"", 1_000_000)), NO_DATUM), (AI, bundle((b"", b"", 2_000_000), (PR, b"tokB", 5)), NO_DATUM), RCP_GETS], [KI, KR], DA, COMPLETE), DA, COMPLETE, "accept", "accept"),  # escrow.ak:148-151 get_all_value_to merges outputs
    ("complete: two inputs at the escrow address", ctx([ACT_IN, ACT_IN], [INI_GETS, RCP_GETS], [KI, KR], DA, COMPLETE), DA, COMPLETE, "reject", "reject"),  # escrow.ak:139 exactly one input
    ("complete: recipient one token short", ctx([ACT_IN], [INI_GETS, (AR, bundle((b"", b"", 2_000_000), (PI, b"tokA", 9)), NO_DATUM)], [KI, KR], DA, COMPLETE), DA, COMPLETE, "reject", "reject"),  # escrow.ak:152-153 off by one
    ("complete: unsorted recipient bundle", ctx([(AS, V_ACT, INLINE(active(rb=bundle((b"", b"", 3_000_000), (PR, b"tokB", 5), (PR, b"tokA", 1)))))], [INI_GETS, RCP_GETS], [KI, KR], DA, COMPLETE), DA, COMPLETE, "reject", "reject"),  # escrow.ak:151 from_asset_list needs ascending token names
    ("deposit: initiator bundle with a 33-byte token name", ctx([(AS, V_IN, INLINE(initiation(ib=IB_LONG))), FUND], [(AS, V_OUT, INLINE(active(ib=IB_LONG))), CHG], [], initiation(ib=IB_LONG), DEP), initiation(ib=IB_LONG), DEP, "accept", "accept"),  # escrow.ak:67-70 ascending lists of any name length are valid
    ("deposit: single-entry initiator bundle with a 33-byte token name", ctx([(AS, V_IN, INLINE(initiation(ib=IB_LONG1))), FUND], [(AS, V_OUT, INLINE(active(ib=IB_LONG1))), CHG], [], initiation(ib=IB_LONG1), DEP), initiation(ib=IB_LONG1), DEP, "accept", "accept"),  # escrow.ak:67-70 single-entry long names are valid dict keys
    ("deposit: initiator bundle tokA then a 33-byte name, descending", ctx([(AS, V_IN, INLINE(initiation(ib=IB_LONG_DESC))), FUND], [(AS, V_OUT, INLINE(active(ib=IB_LONG_DESC))), CHG], [], initiation(ib=IB_LONG_DESC), DEP), initiation(ib=IB_LONG_DESC), DEP, "reject", "reject"),  # escrow.ak:67-70 from_asset_list needs ascending token names
    ("deposit: two 33-byte names sharing a 32-byte prefix, ascending", ctx([(AS, V_IN, INLINE(initiation(ib=IB_LONG_PAIR))), FUND], [(AS, V_OUT, INLINE(active(ib=IB_LONG_PAIR))), CHG], [], initiation(ib=IB_LONG_PAIR), DEP), initiation(ib=IB_LONG_PAIR), DEP, "accept", "accept"),  # escrow.ak:67-70 lexicographic order past 32 bytes
    ("deposit: two 33-byte names sharing a 32-byte prefix, descending", ctx([(AS, V_IN, INLINE(initiation(ib=IB_LONG_PAIR_DESC))), FUND], [(AS, V_OUT, INLINE(active(ib=IB_LONG_PAIR_DESC))), CHG], [], initiation(ib=IB_LONG_PAIR_DESC), DEP), initiation(ib=IB_LONG_PAIR_DESC), DEP, "reject", "reject"),  # escrow.ak:67-70 lexicographic order past 32 bytes
    ("cancel Initiation: unread initiator bundle with an integer key", ctx([(AS, V_IN, INLINE(initiation(ib=C.Map(((C.i(9), C.Map(((C.b(b"t"), C.i(1)),))),)))))], [CHG], [KI], D0, CANCEL), D0, CANCEL, "reject", "reject"),  # escrow.ak:99 expect input_datum: EscrowDatum casts every field
    ("cancel Initiation: unread initiator bundle with a non-integer quantity", ctx([(AS, V_IN, INLINE(initiation(ib=C.Map(((C.b(PI), C.Map(((C.b(b"t"), C.b(b"x")),))),)))))], [CHG], [KI], D0, CANCEL), D0, CANCEL, "reject", "reject"),  # escrow.ak:99 expect input_datum: EscrowDatum casts every field
    ("cancel Initiation: initiator address with a stake pointer", ctx([(AS, V_IN, INLINE(initiation(addr=C.Constr(0, (C.Constr(0, (C.b(KI),)), C.just(C.Constr(1, (C.i(1), C.i(2), C.i(3)))))))))], [CHG], [KI], D0, CANCEL), D0, CANCEL, "accept", "accept"),  # escrow.ak:19-22 Address with a stake pointer decodes
    ("cancel Initiation: initiator stake credential with an unknown tag", ctx([(AS, V_IN, INLINE(initiation(addr=C.Constr(0, (C.Constr(0, (C.b(KI),)), C.just(C.Constr(2, ())))))))], [CHG], [KI], D0, CANCEL), D0, CANCEL, "reject", "reject"),  # escrow.ak:99 expect input_datum: EscrowDatum casts the stake credential
]


if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
