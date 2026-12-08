# PROVENANCE (Wave 3a, mechanically checked):
#   unit: CU-017-cardano-foundation-template-escrow-aiken
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : escrow/onchain/aiken/validators/escrow.ak
#   fetched blob sha: 89cbddf53ed625f429030f26a9bec7b08ed90719 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b18ccbecf0ab1c419b5cbfcf471159d7f2b831c0cfa183ceeb8b55632314de36 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# escrow.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: escrow.ak:19-27 KIND EscrowDatum: Initiation Constr 0 [initiator, initiator_assets] | ActiveEscrow Constr 1 [initiator, initiator_assets, recipient, recipient_assets]
#   redeemer: escrow.ak:29-33 KIND EscrowRedeemer: RecipientDeposit Constr 0 [recipient, recipient_assets] | CancelTrade Constr 1 | CompleteTrade Constr 2
# WIRE-DATUM: Constr(tags=0;arity=2)|Constr(tags=1;arity=4)|none @ escrow.ak:19-27
# WIRE-REDEEMER: Constr(tags=0;arity=2)|Constr(tags=1;arity=0)|Constr(tags=2;arity=0)|Constr(tags=3;arity=0)|int @ escrow.ak:29-33
#   row 1: escrow.ak:50-86
#   row 2: escrow.ak:77-85
#   row 3: escrow.ak:46-49
#   row 4: escrow.ak:67-70
#   row 5: escrow.ak:37
#   row 6: escrow.ak:51
#   row 7: escrow.ak:51
#   row 8: escrow.ak:65
#   row 9: escrow.ak:64
#   row 10: escrow.ak:67-70
#   row 11: escrow.ak:72-75
#   row 12: escrow.ak:80-85
#   row 13: escrow.ak:80-85
#   row 14: escrow.ak:57-62
#   row 15: escrow.ak:55-56
#   row 16: escrow.ak:51
#   row 17: escrow.ak:51
#   row 18: escrow.ak:51
#   row 19: escrow.ak:54
#   row 20: escrow.ak:54
#   row 21: escrow.ak:53
#   row 22: escrow.ak:43
#   row 23: escrow.ak:101-104
#   row 24: escrow.ak:103
#   row 25: escrow.ak:103
#   row 26: escrow.ak:96
#   row 27: escrow.ak:102
#   row 28: escrow.ak:96
#   row 29: escrow.ak:98
#   row 30: escrow.ak:19-22
#   row 31: escrow.ak:99
#   row 32: escrow.ak:126-131
#   row 33: escrow.ak:126-131
#   row 34: escrow.ak:126-131
#   row 35: escrow.ak:112
#   row 36: escrow.ak:126-131
#   row 37: escrow.ak:114-118
#   row 38: escrow.ak:119-123
#   row 39: escrow.ak:125
#   row 40: escrow.ak:148-161
#   row 41: escrow.ak:150-153
#   row 42: escrow.ak:156-160
#   row 43: escrow.ak:156-160
#   row 44: escrow.ak:150-153
#   row 45: escrow.ak:142-147
#   row 46: escrow.ak:139
#   row 47: escrow.ak:29-33
#   row 48: escrow.ak:29-33
#   row 49: escrow.ak:166-168
#   row 50: escrow.ak:166-168
#   row 51: escrow.ak:166-168
#   row 52: escrow.ak:166-168
#   row 53: escrow.ak:166-168
#   row 54: escrow.ak:68-74
#   row 55: escrow.ak:68-74
#!/usr/bin/env python3
"""Battery CU-017 escrow (Aiken), PARTIAL (Wave 3a open-world re-expression).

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
source bytes) are verified against the pinned dependencies
(sidan-lab/vodka 0.1.23, aiken-lang/stdlib v3.1.0, per aiken.toml):
inputs_at/outputs_at filter by full Address equality
(vodka_inputs.ak:33-44, vodka_outputs.ak:19-30), get_all_value_to
fold-merges the values of the outputs at one full Address
(vodka_value.ak:22-34), value_geq compares every asset of the smaller
value quantity-wise (vodka_value.ak:144-149), from_asset_list builds
the dict bundle (assets.ak:87-106; policy order unchecked, inner token
lists strictly ascending and non-zero; merge sums at assets.ak:606-621),
address_pub_key is Some only for a VerificationKey payment credential
(vodka_address.ak:40-45), and key_signed/one_of_keys_signed/all_key_signed
are membership/any/all (vodka_extra_signatories.ak:13-15, :27-32, :44-46).
Two bundle-shape corners are probed: a non-bytes-keyed entry is rejected
on both sides (row 54: Aiken's typed cast rejects, the artifact's
Data-to-ByteString conversion fails closed), while a zero-quantity entry
is rejected by from_asset_list's non-zero predicate but vacuous in the
artifact's quantity-wise comparison (row 55, disclosed fail-open,
escrow.ak:68-74).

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
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-017-cardano-foundation-template-escrow-aiken"
TAG = "cu017"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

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
    ("deposit: int-keyed bundle entry in datum and redeemer", ctx(DIN, [(AS, V_OUT, INLINE(active(rb=RB_INT))), CHG], [], D0, DEP_INT), D0, DEP_INT, "reject", "reject"),  # escrow.ak:68-74 Aiken's typed cast rejects non-bytes keys; the artifact's Data-to-ByteString conversion fails closed
    ("deposit: zero-quantity entry in datum and redeemer bundles", ctx(DIN, [(AS, V_OUT, INLINE(active(rb=RB_ZERO))), CHG], [], D0, DEP_ZERO), D0, DEP_ZERO, "reject", "accept"),  # escrow.ak:68-74 from_asset_list rejects zero quantities; the artifact's quantity-wise comparison is vacuous on them
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
