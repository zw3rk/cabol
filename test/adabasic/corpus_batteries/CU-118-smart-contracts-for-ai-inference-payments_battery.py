# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-118-smart-contracts-for-ai-inference-payments
#   original: unboundedmarket/Smart-Contracts-for-AI @ 85fd9d2bf2632e517fcfc701291a37e3a7c84bf0 : onchain/contract.py
#   fetched blob sha: 4f9b77aea9e09d2dfcf7b9a5b9fbac7105ad82f1 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b11f066ab10c8bf878d0d15db6726811d8a637b9a96a117386cdcf41b42e2017 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# contract.py; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: contract.py:43-52 KIND SubscriptionDatum(owner_pubkeyhash, model_owner_pubkeyhash, next_payment_date: FinitePOSIXTime, payment_intervall, payment_amount, payment_token: Token, is_paused: bool, pause_start_time: FinitePOSIXTime) (Constr tag 0 arity 8)
#   redeemer: contract.py:8-40 KIND UnlockPayment (Constr 0, input_index, output_index) / UpdateSubscription (Constr 1) / PauseResumeSubscription (Constr 2, pause: bool)
# WIRE-DATUM: Constr(tags=0;arity=8)|Constr(tags=0;arity=6)|int|none @ contract.py:43-52
# WIRE-REDEEMER: Constr(tags=0;arity=3)|Constr(tags=0;arity=2)|Constr(tags=0;arity=1)|Constr(tags=1;arity=0)|Constr(tags=1;arity=1)|Constr(tags=2;arity=2)|Constr(tags=2;arity=1)|Constr(tags=2;arity=0)|Constr(tags=3;arity=0)|int @ contract.py:8-40
#   row 1: contract.py:71-73
#   row 2: contract.py:71-73
#   row 3: contract.py:71-73
#   row 4: contract.py:71-73
#   row 5: contract.py:71-73
#   row 6: contract.py:68-73
#   row 7: contract.py:68-73
#   row 8: contract.py:68-73
#   row 9: contract.py:71
#   row 10: contract.py:59
#   row 11: contract.py:45
#   row 12: contract.py:82-116
#   row 13: contract.py:99-100
#   row 14: contract.py:100
#   row 15: contract.py:100
#   row 16: contract.py:99-100
#   row 17: contract.py:92
#   row 18: contract.py:92
#   row 19: contract.py:92
#   row 20: contract.py:92
#   row 21: contract.py:92
#   row 22: contract.py:92
#   row 23: contract.py:92
#   row 24: contract.py:92
#   row 25: contract.py:82-85
#   row 26: contract.py:82-85
#   row 27: contract.py:88
#   row 28: contract.py:78
#   row 29: contract.py:79
#   row 30: contract.py:78
#   row 31: contract.py:95-100
#   row 32: contract.py:79
#   row 33: contract.py:79
#   row 34: contract.py:55-56
#   row 35: contract.py:55-56
#   row 36: contract.py:55-56
#   row 37: contract.py:55-56
#   row 38: contract.py:100
#   row 39: contract.py:103-116
#   row 40: contract.py:116
#   row 41: contract.py:116
#   row 42: contract.py:116
#   row 43: contract.py:116
#   row 44: contract.py:9-17
#   row 45: contract.py:133-146
#   row 46: contract.py:145
#   row 47: contract.py:131
#   row 48: contract.py:144
#   row 49: contract.py:142
#   row 50: contract.py:138
#   row 51: contract.py:140
#   row 52: contract.py:135
#   row 53: contract.py:121-124
#   row 54: contract.py:175
#   row 55: contract.py:175
#   row 56: contract.py:128
#   row 57: contract.py:128
#   row 58: contract.py:127
#   row 59: contract.py:127
#   row 60: contract.py:127
#   row 61: contract.py:128
#   row 62: contract.py:169
#   row 63: contract.py:169-170
#   row 64: contract.py:131
#   row 65: contract.py:131
#   row 66: contract.py:131
#   row 67: contract.py:131
#   row 68: contract.py:131
#   row 69: contract.py:31-37
#   row 70: contract.py:149-166
#   row 71: contract.py:152-155
#   row 72: contract.py:131
#   row 73: contract.py:165
#   row 74: contract.py:164
#   row 75: contract.py:149
#   row 76: contract.py:121-124
#   row 77: contract.py:175
#   row 78: contract.py:152-155
#   row 79: contract.py:161
#   row 80: contract.py:169-170
#   row 81: contract.py:43-52
#   row 82: contract.py:52
#   row 83: contract.py:21-28
#   row 84: contract.py:9-18
#   row 85: contract.py:116
#   row 86: contract.py:116
#   row 87: contract.py:31-37
#   row 88: contract.py:169
#   row 89: contract.py:170
#   row 90: contract.py:169
#   row 91: contract.py:170
#   row 92: contract.py:178-179
#   row 93: contract.py:68
#   row 94: contract.py:66
#   row 95: contract.py:66
#!/usr/bin/env python3
"""Battery CU-118 smart contracts for AI inference payments (OpShin contract.py), open-world AdaBasic (FAITHFUL, Wave 3d-3: 0 disclosed rows).

Oracle: pinned original onchain/contract.py @ 85fd9d2b, validator(datum,
redeemer, context) (:58-179), a three-argument OpShin (Plutus V2 style)
validator; the rows feed Plutus V3 ScriptContexts and every verdict is a
source-derived oracle with a contract.py line cite (the original was not
executed on this wire). Spending only (:66). UpdateSubscription (:68-73):
the datum owner signs. UnlockPayment (:75-116): the model owner signs
(:82-85), not paused (:88), after_ext(valid_range, next_payment_date)
(:92, the onchain/utils.py strict helper: the finite lower bound is
strictly after the date, an open lower bound at the date counts), the
output at redeemer.output_index keeps more than the input at
redeemer.input_index minus payment_amount of the payment token (:94-100),
and resolve_datum_unsafe(own_output) succeeds (:116; the equality with the
computed datum is never asserted, a source-side no-op). PauseResume
(:118-175): the model owner signs, input 0 and output 0 are the pair
(:127-128), current_time is the lower-bound time (:131), the output datum
equals the pause/resume datum (:133-170), and the token amount is unchanged
(:172-175).

Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the harness
asserts the artifact behaves as documented at default and -O1.
Wave 3d-3: the artifact resolves a hash-witnessed output datum through
TX_DATUM_BY_HASH like resolve_datum_unsafe (tx_info.data) and dispatches the
redeemer by constructor tag with positional OPEN argument views, so the four
formerly disclosed rows (hash-witnessed continuation datum on unlock, pause
and resume; update redeemer with an extra field) now match: disclosed == 0.
Wave 3d-2: the artifact reads Ctx.RawValidity, so the open lower bound on
pause/resume and the PosInf lower bound on unlock now match the source, and
the update leg reads the datum owner through an OPEN one-field view, so a
six-field datum matches.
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
UNIT = "CU-118-smart-contracts-for-ai-inference-payments"
TAG = "cu118"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

OWNER = b"o" * 28
MODEL = b"m" * 28
OTHER = b"x" * 28
POL = bytes.fromhex("63" * 28)
NAME = b"abcd"
OTHER_POL = bytes.fromhex("64" * 28)
SCRIPT = bytes.fromhex("5c" * 28)
WALLET = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("54" * 32)
NEXT = 1000
INTERVAL = 100
AMOUNT = 500


def fin(t):
    return C.Constr(1, (C.i(t),))


def token(pol=POL, name=NAME):
    return C.Constr(0, (C.b(pol), C.b(name)))


def datum(owner=OWNER, model=MODEL, nxt=None, interval=INTERVAL, amount=AMOUNT,
          tok=None, paused=False, pstart=None):
    return C.Constr(0, (
        C.b(owner), C.b(model),
        fin(NEXT) if nxt is None else nxt,
        C.i(interval), C.i(amount),
        token() if tok is None else tok,
        C.boolean(paused),
        fin(0) if pstart is None else pstart))


D0 = datum()


def value(qty=0, pol=POL, name=NAME, lovelace=3_000_000, extra=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    entries = []
    if qty:
        entries.append((pol, name, qty))
    entries.extend(extra)
    for p, n, q in sorted(entries):
        pairs.append((C.b(p), C.Map(((C.b(n), C.i(q)),))))
    return C.Map(tuple(pairs))


def addr(script=True):
    cred = C.Constr(1, (C.b(SCRIPT),)) if script else C.Constr(0, (C.b(WALLET),))
    return C.Constr(0, (cred, C.nothing()))


NO_DATUM = C.Constr(0, ())


def inline(d):
    return C.Constr(2, (d,))


def hashed(h):
    return C.Constr(1, (C.b(h),))


def txout(val, od=NO_DATUM, script=True):
    return C.Constr(0, (addr(script), val, od, C.nothing()))


def txin(idx, val, script=True):
    return C.Constr(0, (C.tx_out_ref(TXID, idx), txout(val, NO_DATUM, script)))


def vrange(lo, closed=True, lo_ext=None, hi=None, hi_closed=True):
    lo_e = C.finite(lo) if lo_ext is None else lo_ext
    hi_e = C.pos_inf() if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, closed), C.bound(hi_e, hi_closed)))


UPDATE = C.Constr(1, ())


def unlock(i=0, o=0):
    return C.Constr(0, (C.i(i), C.i(o)))


PAUSE = C.Constr(2, (C.boolean(True),))
RESUME = C.Constr(2, (C.boolean(False),))
OWN1000 = txin(0, value(1000))


def sctx(red, sigs, ins=None, outs=(), dat=D0, validity=None, datums=None, purpose=None):
    info = C.tx_info(inputs=[OWN1000] if ins is None else ins, outputs=list(outs),
                     validity=vrange(NEXT + 1) if validity is None else validity,
                     signatories=list(sigs), tx_id=TXID,
                     datums=datums)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, red, si)


# Unlock outputs: honest keeps 600 > 1000 - 500.
def uout(qty, od=None, pol=POL):
    return txout(value(qty, pol=pol), inline(C.Constr(0, ())) if od is None else od)


# Pause / resume outputs: the expected continuation datum.
def pause_out(cur, qty=1000, **kw):
    kw.setdefault("paused", True)
    kw.setdefault("pstart", fin(cur))
    return txout(value(qty), inline(datum(**kw)))


PAUSED_D = datum(paused=True, pstart=fin(3000))


def resume_out(nxt, qty=1000, **kw):
    kw.setdefault("paused", False)
    kw.setdefault("pstart", fin(0))
    kw.setdefault("nxt", fin(nxt))
    return txout(value(qty), inline(datum(**kw)))


D_OWNER_INT = C.Constr(0, (C.i(7),) + D0.fields[1:])
D_SIX = C.Constr(0, D0.fields[:6])
D_BADSTAMP = datum(pstart=C.Constr(0, ()))
D_ADA = datum(tok=token(b"", b""), amount=500_000)


cases = [
    # --- UpdateSubscription (contract.py:68-73) ---
    ("update owner signs", sctx(UPDATE, [OWNER]), D0, UPDATE, "accept", "accept"),  # contract.py:71-73 the owner signature is the whole check
    ("update model owner signs only", sctx(UPDATE, [MODEL]), D0, UPDATE, "reject", "reject"),  # contract.py:71-73 owner signature missing
    ("update nobody signs", sctx(UPDATE, []), D0, UPDATE, "reject", "reject"),  # contract.py:71-73
    ("update unrelated signer", sctx(UPDATE, [OTHER]), D0, UPDATE, "reject", "reject"),  # contract.py:71-73
    ("update owner and model sign", sctx(UPDATE, [MODEL, OWNER]), D0, UPDATE, "accept", "accept"),  # contract.py:71-73 any signatory position
    ("update paused datum owner signs", sctx(UPDATE, [OWNER], dat=PAUSED_D), PAUSED_D, UPDATE, "accept", "accept"),  # contract.py:68-73 pause state is not read on update
    ("update no lower bound no outputs", sctx(UPDATE, [OWNER], validity=vrange(0, lo_ext=C.Constr(0, ()))), D0, UPDATE, "accept", "accept"),  # contract.py:68-73 validity and outputs are not read on update
    ("update no inputs", sctx(UPDATE, [OWNER], ins=[]), D0, UPDATE, "accept", "accept"),  # contract.py:68-73 inputs are not read on update
    ("update integer datum", sctx(UPDATE, [OWNER], dat=C.i(3)), C.i(3), UPDATE, "reject", "reject"),  # contract.py:71 datum.owner_pubkeyhash of a non-record fails
    ("update no datum", sctx(UPDATE, [OWNER], dat=None), None, UPDATE, "reject", "reject"),  # contract.py:59,71 the datum is a required read
    ("update datum owner field is an integer", sctx(UPDATE, [OWNER], dat=D_OWNER_INT), D_OWNER_INT, UPDATE, "reject", "reject"),  # contract.py:45,71 an integer is not a key hash in the signatories
    # --- UnlockPayment (contract.py:75-116) ---
    ("unlock honest input 1000 output 600", sctx(unlock(), [MODEL], outs=[uout(600)]), D0, unlock(), "accept", "accept"),  # contract.py:82-116 every leg holds
    ("unlock output 501 just above the floor", sctx(unlock(), [MODEL], outs=[uout(501)]), D0, unlock(), "accept", "accept"),  # contract.py:99-100 501 > 1000 - 500
    ("unlock output 500 at the floor", sctx(unlock(), [MODEL], outs=[uout(500)]), D0, unlock(), "reject", "reject"),  # contract.py:100 strict >
    ("unlock output 499 below the floor", sctx(unlock(), [MODEL], outs=[uout(499)]), D0, unlock(), "reject", "reject"),  # contract.py:100
    ("unlock output full 1000", sctx(unlock(), [MODEL], outs=[uout(1000)]), D0, unlock(), "accept", "accept"),  # contract.py:99-100 returning everything passes
    ("unlock lower bound at the due date closed", sctx(unlock(), [MODEL], outs=[uout(600)], validity=vrange(NEXT)), D0, unlock(), "reject", "reject"),  # contract.py:92 after_ext is strict for a closed bound at the date
    ("unlock lower bound at the due date open", sctx(unlock(), [MODEL], outs=[uout(600)], validity=vrange(NEXT, closed=False)), D0, unlock(), "accept", "accept"),  # contract.py:92 after_ext: an open lower bound at the date is after it
    ("unlock lower bound one before the date open", sctx(unlock(), [MODEL], outs=[uout(600)], validity=vrange(NEXT - 1, closed=False)), D0, unlock(), "reject", "reject"),  # contract.py:92 open bound below the date
    ("unlock lower bound one after the date closed", sctx(unlock(), [MODEL], outs=[uout(600)], validity=vrange(NEXT + 1)), D0, unlock(), "accept", "accept"),  # contract.py:92 strictly after
    ("unlock lower bound well before the date", sctx(unlock(), [MODEL], outs=[uout(600)], validity=vrange(5)), D0, unlock(), "reject", "reject"),  # contract.py:92 too early
    ("unlock finite upper bound ignored", sctx(unlock(), [MODEL], outs=[uout(600)], validity=vrange(NEXT + 1, hi=NEXT + 5000)), D0, unlock(), "accept", "accept"),  # contract.py:92 only the lower bound is compared
    ("unlock no lower bound", sctx(unlock(), [MODEL], outs=[uout(600)], validity=vrange(0, lo_ext=C.Constr(0, ()))), D0, unlock(), "reject", "reject"),  # contract.py:92 NegInf is never after the date
    ("unlock PosInf lower bound", sctx(unlock(), [MODEL], outs=[uout(600)], validity=C.Constr(0, (C.bound(C.pos_inf(), True), C.bound(C.pos_inf(), True)))), D0, unlock(), "accept", "accept"),  # contract.py:92 opshin compare_extended orders Finite before PosInf; the artifact's raw lower-bound AfterExt accepts a PosInf bound too
    ("unlock owner signs only", sctx(unlock(), [OWNER], outs=[uout(600)]), D0, unlock(), "reject", "reject"),  # contract.py:82-85 model owner signature missing
    ("unlock nobody signs", sctx(unlock(), [], outs=[uout(600)]), D0, unlock(), "reject", "reject"),  # contract.py:82-85
    ("unlock paused datum", sctx(unlock(), [MODEL], outs=[uout(600)], dat=PAUSED_D), PAUSED_D, unlock(), "reject", "reject"),  # contract.py:88 not while paused
    ("unlock input index out of range", sctx(unlock(5, 0), [MODEL], outs=[uout(600)]), D0, unlock(5, 0), "reject", "reject"),  # contract.py:78 inputs[5] fails
    ("unlock output index out of range", sctx(unlock(0, 3), [MODEL], outs=[uout(600)]), D0, unlock(0, 3), "reject", "reject"),  # contract.py:79 outputs[3] fails
    ("unlock second input selected by index", sctx(unlock(1, 0), [MODEL], ins=[txin(0, value(10)), txin(1, value(1000), script=False)], outs=[uout(600)]), D0, unlock(1, 0), "accept", "accept"),  # contract.py:78,95-97 inputs[input_index] is read, not the own input
    ("unlock first input small index 0 low output", sctx(unlock(0, 0), [MODEL], ins=[txin(0, value(10)), txin(1, value(1000), script=False)], outs=[uout(400)]), D0, unlock(0, 0), "accept", "accept"),  # contract.py:95-100 inputs[0] holds 10 so the floor is -490
    ("unlock second output selected by index", sctx(unlock(0, 1), [MODEL], outs=[uout(10), uout(600)]), D0, unlock(0, 1), "accept", "accept"),  # contract.py:79,98 outputs[output_index]
    ("unlock first output selected, second is large", sctx(unlock(0, 0), [MODEL], outs=[uout(10), uout(600)]), D0, unlock(0, 0), "reject", "reject"),  # contract.py:79,98-100 outputs[0] holds 10
    ("unlock no payment token anywhere", sctx(unlock(), [MODEL], ins=[txin(0, value())], outs=[uout(0)]), D0, unlock(), "accept", "accept"),  # contract.py:55-56,99-100 absent token counts 0 > 0 - 500
    ("unlock token under another policy only", sctx(unlock(), [MODEL], outs=[uout(900, pol=OTHER_POL)]), D0, unlock(), "reject", "reject"),  # contract.py:55-56 the amount is read per policy and name
    ("unlock other asset beside the token", sctx(unlock(), [MODEL], outs=[txout(value(600, extra=[(OTHER_POL, b"zz", 9)]), inline(C.Constr(0, ())))]), D0, unlock(), "accept", "accept"),  # contract.py:55-56 other assets do not matter
    ("unlock ada payment token floor met", sctx(unlock(), [MODEL], ins=[txin(0, value(lovelace=5_000_000))], outs=[txout(value(lovelace=4_600_000), inline(C.Constr(0, ())))], dat=D_ADA), D_ADA, unlock(), "accept", "accept"),  # contract.py:55-56,99-100 the empty policy and name read lovelace
    ("unlock ada payment token at the floor", sctx(unlock(), [MODEL], ins=[txin(0, value(lovelace=5_000_000))], outs=[txout(value(lovelace=4_500_000), inline(C.Constr(0, ())))], dat=D_ADA), D_ADA, unlock(), "reject", "reject"),  # contract.py:100 strict > on lovelace
    ("unlock output datum is any inline datum", sctx(unlock(), [MODEL], outs=[uout(600, od=inline(C.i(42)))]), D0, unlock(), "accept", "accept"),  # contract.py:103-116 the computed datum is never compared
    ("unlock output datum identical to input datum", sctx(unlock(), [MODEL], outs=[uout(600, od=inline(D0))]), D0, unlock(), "accept", "accept"),  # contract.py:116 the resolved datum is not asserted
    ("unlock output without a datum", sctx(unlock(), [MODEL], outs=[uout(600, od=NO_DATUM)]), D0, unlock(), "reject", "reject"),  # contract.py:116 resolve_datum_unsafe fails on NoOutputDatum
    ("unlock output datum hash without a witness", sctx(unlock(), [MODEL], outs=[uout(600, od=hashed(b"\x11" * 32))]), D0, unlock(), "reject", "reject"),  # contract.py:116 the hash is not in tx_info.data
    ("unlock output datum hash with a witness", sctx(unlock(), [MODEL], outs=[uout(600, od=hashed(b"\x11" * 32))], datums=C.Map(((C.b(b"\x11" * 32), C.Constr(0, ())),))), D0, unlock(), "accept", "accept"),  # contract.py:116 resolve_datum_unsafe reads the witness datum
    ("unlock redeemer with one index only", sctx(C.Constr(0, (C.i(0),)), [MODEL], outs=[uout(600)]), D0, C.Constr(0, (C.i(0),)), "reject", "reject"),  # contract.py:9-17,79 output_index is missing
    # --- PauseResumeSubscription, pause (contract.py:118-146) ---
    ("pause honest", sctx(PAUSE, [MODEL], outs=[pause_out(5000)], validity=vrange(5000)), D0, PAUSE, "accept", "accept"),  # contract.py:133-146,169-175 the stamp is the lower-bound time
    ("pause stamp one off", sctx(PAUSE, [MODEL], outs=[pause_out(4999)], validity=vrange(5000)), D0, PAUSE, "reject", "reject"),  # contract.py:145,169-170 the stamp must equal current_time
    ("pause stamp equals earlier lower bound", sctx(PAUSE, [MODEL], outs=[pause_out(5000)], validity=vrange(5001)), D0, PAUSE, "reject", "reject"),  # contract.py:131,145 lower bound differs from the stamp
    ("pause flag not flipped", sctx(PAUSE, [MODEL], outs=[pause_out(5000, paused=False)], validity=vrange(5000)), D0, PAUSE, "reject", "reject"),  # contract.py:144,169-170
    ("pause amount changed in output datum", sctx(PAUSE, [MODEL], outs=[pause_out(5000, amount=501)], validity=vrange(5000)), D0, PAUSE, "reject", "reject"),  # contract.py:142,169-170 field copy
    ("pause owner changed in output datum", sctx(PAUSE, [MODEL], outs=[pause_out(5000, owner=OTHER)], validity=vrange(5000)), D0, PAUSE, "reject", "reject"),  # contract.py:138,169-170
    ("pause next date changed in output datum", sctx(PAUSE, [MODEL], outs=[pause_out(5000, nxt=fin(NEXT + 1))], validity=vrange(5000)), D0, PAUSE, "reject", "reject"),  # contract.py:140,169-170
    ("pause already paused", sctx(PAUSE, [MODEL], outs=[pause_out(5000)], validity=vrange(5000), dat=PAUSED_D), PAUSED_D, PAUSE, "reject", "reject"),  # contract.py:135 already paused
    ("pause owner signs only", sctx(PAUSE, [OWNER], outs=[pause_out(5000)], validity=vrange(5000)), D0, PAUSE, "reject", "reject"),  # contract.py:121-124 model owner signature missing
    ("pause funds decreased", sctx(PAUSE, [MODEL], outs=[pause_out(5000, qty=999)], validity=vrange(5000)), D0, PAUSE, "reject", "reject"),  # contract.py:175 amounts must be equal
    ("pause funds increased", sctx(PAUSE, [MODEL], outs=[pause_out(5000, qty=1001)], validity=vrange(5000)), D0, PAUSE, "reject", "reject"),  # contract.py:175 equality, not a floor
    ("pause pair is output 0 not a later output", sctx(PAUSE, [MODEL], outs=[txout(value(1000), inline(C.Constr(0, ()))), pause_out(5000)], validity=vrange(5000)), D0, PAUSE, "reject", "reject"),  # contract.py:128,169 outputs[0] is read
    ("pause pair output 0 correct, later output unrelated", sctx(PAUSE, [MODEL], outs=[pause_out(5000), txout(value(), NO_DATUM, script=False)], validity=vrange(5000)), D0, PAUSE, "accept", "accept"),  # contract.py:128,169-175 only outputs[0] is read
    ("pause input 0 is the pair, later input ignored", sctx(PAUSE, [MODEL], ins=[OWN1000, txin(1, value(7), script=False)], outs=[pause_out(5000)], validity=vrange(5000)), D0, PAUSE, "accept", "accept"),  # contract.py:127,173 inputs[0] is read
    ("pause input 0 holds less than output 0", sctx(PAUSE, [MODEL], ins=[txin(1, value(7), script=False), OWN1000], outs=[pause_out(5000)], validity=vrange(5000)), D0, PAUSE, "reject", "reject"),  # contract.py:127,173-175 inputs[0] holds 7 against 1000
    ("pause no inputs", sctx(PAUSE, [MODEL], ins=[], outs=[pause_out(5000)], validity=vrange(5000)), D0, PAUSE, "reject", "reject"),  # contract.py:127 inputs[0] fails
    ("pause no outputs", sctx(PAUSE, [MODEL], outs=[], validity=vrange(5000)), D0, PAUSE, "reject", "reject"),  # contract.py:128 outputs[0] fails
    ("pause output without a datum", sctx(PAUSE, [MODEL], outs=[txout(value(1000), NO_DATUM)], validity=vrange(5000)), D0, PAUSE, "reject", "reject"),  # contract.py:169 resolve_datum_unsafe fails
    ("pause output datum hash with the right witness", sctx(PAUSE, [MODEL], outs=[txout(value(1000), hashed(b"\x22" * 32))], validity=vrange(5000), datums=C.Map(((C.b(b"\x22" * 32), datum(paused=True, pstart=fin(5000))),))), D0, PAUSE, "accept", "accept"),  # contract.py:169-170 the witness datum equals the expected datum
    ("pause no lower bound", sctx(PAUSE, [MODEL], outs=[pause_out(5000)], validity=vrange(0, lo_ext=C.Constr(0, ()))), D0, PAUSE, "reject", "reject"),  # contract.py:131 NegInf has no time
    ("pause PosInf lower bound", sctx(PAUSE, [MODEL], outs=[pause_out(5000)], validity=C.Constr(0, (C.bound(C.pos_inf(), True), C.bound(C.pos_inf(), True)))), D0, PAUSE, "reject", "reject"),  # contract.py:131 PosInf has no time
    ("pause finite upper bound ignored", sctx(PAUSE, [MODEL], outs=[pause_out(5000)], validity=vrange(5000, hi=9000)), D0, PAUSE, "accept", "accept"),  # contract.py:131 only the lower bound is read
    ("pause open lower bound stamp equals the raw bound", sctx(PAUSE, [MODEL], outs=[pause_out(5000)], validity=vrange(5000, closed=False)), D0, PAUSE, "accept", "accept"),  # contract.py:131,145 current_time is the raw bound time 5000; the artifact compares the raw lower endpoint
    ("pause open lower bound stamp equals the normalised bound", sctx(PAUSE, [MODEL], outs=[pause_out(5001)], validity=vrange(5000, closed=False)), D0, PAUSE, "reject", "reject"),  # contract.py:131,145 raw bound time 5000 differs from the stamp 5001; the artifact compares the raw lower endpoint
    ("pause redeemer without the bool", sctx(C.Constr(2, ()), [MODEL], outs=[pause_out(5000)], validity=vrange(5000)), D0, C.Constr(2, ()), "reject", "reject"),  # contract.py:31-37,133 redeemer.pause is missing
    # --- PauseResumeSubscription, resume (contract.py:147-166) ---
    ("resume honest", sctx(RESUME, [MODEL], outs=[resume_out(NEXT + 2000)], validity=vrange(5000), dat=PAUSED_D), PAUSED_D, RESUME, "accept", "accept"),  # contract.py:149-166 extended date = next + (5000 - 3000)
    ("resume extension one off", sctx(RESUME, [MODEL], outs=[resume_out(NEXT + 1999)], validity=vrange(5000), dat=PAUSED_D), PAUSED_D, RESUME, "reject", "reject"),  # contract.py:152-155,157-160
    ("resume lower bound one off", sctx(RESUME, [MODEL], outs=[resume_out(NEXT + 2000)], validity=vrange(5001), dat=PAUSED_D), PAUSED_D, RESUME, "reject", "reject"),  # contract.py:131,152-155 the duration follows current_time
    ("resume pause start not reset", sctx(RESUME, [MODEL], outs=[resume_out(NEXT + 2000, pstart=fin(3000))], validity=vrange(5000), dat=PAUSED_D), PAUSED_D, RESUME, "reject", "reject"),  # contract.py:165 reset to 0
    ("resume flag still paused", sctx(RESUME, [MODEL], outs=[resume_out(NEXT + 2000, paused=True)], validity=vrange(5000), dat=PAUSED_D), PAUSED_D, RESUME, "reject", "reject"),  # contract.py:164
    ("resume not paused", sctx(RESUME, [MODEL], outs=[resume_out(NEXT + 2000)], validity=vrange(5000)), D0, RESUME, "reject", "reject"),  # contract.py:149 not paused
    ("resume owner signs only", sctx(RESUME, [OWNER], outs=[resume_out(NEXT + 2000)], validity=vrange(5000), dat=PAUSED_D), PAUSED_D, RESUME, "reject", "reject"),  # contract.py:121-124
    ("resume funds decreased", sctx(RESUME, [MODEL], outs=[resume_out(NEXT + 2000, qty=999)], validity=vrange(5000), dat=PAUSED_D), PAUSED_D, RESUME, "reject", "reject"),  # contract.py:175
    ("resume lower bound before the pause start", sctx(RESUME, [MODEL], outs=[resume_out(NEXT - 1000)], validity=vrange(2000), dat=PAUSED_D), PAUSED_D, RESUME, "accept", "accept"),  # contract.py:152-155 a negative pause duration is plain arithmetic
    ("resume other field changed", sctx(RESUME, [MODEL], outs=[resume_out(NEXT + 2000, interval=INTERVAL + 1)], validity=vrange(5000), dat=PAUSED_D), PAUSED_D, RESUME, "reject", "reject"),  # contract.py:161,169-170
    ("resume output datum hash with the right witness", sctx(RESUME, [MODEL], outs=[txout(value(1000), hashed(b"\x33" * 32))], validity=vrange(5000), dat=PAUSED_D, datums=C.Map(((C.b(b"\x33" * 32), datum(nxt=fin(NEXT + 2000), paused=False, pstart=fin(0))),))), PAUSED_D, RESUME, "accept", "accept"),  # contract.py:169-170 the witness datum equals the expected datum
    # --- datum and redeemer shapes, purposes ---
    ("update datum with six fields", sctx(UPDATE, [OWNER], dat=D_SIX), D_SIX, UPDATE, "accept", "accept"),  # contract.py:43-52,71 the update leg reads only owner_pubkeyhash positionally; the artifact reads it through an OPEN one-field view
    ("update datum with a malformed pause stamp", sctx(UPDATE, [OWNER], dat=D_BADSTAMP), D_BADSTAMP, UPDATE, "accept", "accept"),  # contract.py:52,71 pause_start_time is never read on update
    ("update redeemer with an extra field", sctx(C.Constr(1, (C.i(0),)), [OWNER]), D0, C.Constr(1, (C.i(0),)), "accept", "accept"),  # contract.py:21-28,68 isinstance reads the redeemer tag only
    ("unlock redeemer with an extra field", sctx(C.Constr(0, (C.i(0), C.i(0), C.i(9))), [MODEL], outs=[uout(600)]), D0, C.Constr(0, (C.i(0), C.i(0), C.i(9))), "accept", "accept"),  # contract.py:9-18,78-79 the indices are read by position, trailing fields ignored
    ("unlock hash witness is any data", sctx(unlock(), [MODEL], outs=[uout(600, od=hashed(b"\x12" * 32))], datums=C.Map(((C.b(b"\x12" * 32), C.i(42)),))), D0, unlock(), "accept", "accept"),  # contract.py:116 the witness datum is resolved, never compared
    ("unlock hash witness under another hash only", sctx(unlock(), [MODEL], outs=[uout(600, od=hashed(b"\x11" * 32))], datums=C.Map(((C.b(b"\x13" * 32), C.Constr(0, ())),))), D0, unlock(), "reject", "reject"),  # contract.py:116 tx_info.data lookup of an absent hash fails
    ("pause redeemer with an extra field", sctx(C.Constr(2, (C.boolean(True), C.i(9))), [MODEL], outs=[pause_out(5000)], validity=vrange(5000)), D0, C.Constr(2, (C.boolean(True), C.i(9))), "accept", "accept"),  # contract.py:31-37,133 the pause flag is read by position
    ("pause output datum hash without a witness", sctx(PAUSE, [MODEL], outs=[txout(value(1000), hashed(b"\x22" * 32))], validity=vrange(5000)), D0, PAUSE, "reject", "reject"),  # contract.py:169 the hash is not in tx_info.data
    ("pause output datum hash with a wrong witness", sctx(PAUSE, [MODEL], outs=[txout(value(1000), hashed(b"\x22" * 32))], validity=vrange(5000), datums=C.Map(((C.b(b"\x22" * 32), datum(paused=True, pstart=fin(4999))),))), D0, PAUSE, "reject", "reject"),  # contract.py:170 the witness datum must equal the expected datum
    ("resume output datum hash without a witness", sctx(RESUME, [MODEL], outs=[txout(value(1000), hashed(b"\x33" * 32))], validity=vrange(5000), dat=PAUSED_D), PAUSED_D, RESUME, "reject", "reject"),  # contract.py:169 the hash is not in tx_info.data
    ("resume output datum hash with a wrong witness", sctx(RESUME, [MODEL], outs=[txout(value(1000), hashed(b"\x33" * 32))], validity=vrange(5000), dat=PAUSED_D, datums=C.Map(((C.b(b"\x33" * 32), datum(nxt=fin(NEXT + 1999), paused=False, pstart=fin(0))),))), PAUSED_D, RESUME, "reject", "reject"),  # contract.py:170 the witness datum must equal the expected datum
    ("redeemer tag 3", sctx(C.Constr(3, ()), [OWNER, MODEL]), D0, C.Constr(3, ()), "reject", "reject"),  # contract.py:178-179 invalid redeemer
    ("redeemer integer", sctx(C.i(1), [OWNER, MODEL]), D0, C.i(1), "reject", "reject"),  # contract.py:68,178-179 an integer is no Constr
    ("minting purpose", sctx(UPDATE, [OWNER], purpose=C.minting_script_info(POL)), None, UPDATE, "reject", "reject"),  # contract.py:66 spending only
    ("rewarding purpose", sctx(UPDATE, [OWNER], purpose=C.rewarding_script_info()), None, UPDATE, "reject", "reject"),  # contract.py:66 spending only
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
