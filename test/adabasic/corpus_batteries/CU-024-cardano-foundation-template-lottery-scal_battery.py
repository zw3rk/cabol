# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-024-cardano-foundation-template-lottery-scal
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : lottery/fullstack/scalus/LotteryValidator.scala
#   fetched blob sha: cc4eb4a5d4fa0f1c3a82760e8b4dec37b9fbd6b2 (origin: github; == ledger original.blob_sha)
#   source sha256: 11e898905bd2c7233ab4eba78c5475d69934950e0c0edaa575ed8d4201771bd3 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# LotteryValidator.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: LotteryValidator.scala:15-21 KIND State { playerOneSecret, playerTwoSecret, revealDeadline, lotteryState } (Constr 0 arity 4); LotteryState Empty 0 / PlayerOneRevealed 1 / PlayerTwoRevealed 2 (:23-26)
#   redeemer: LotteryValidator.scala:29-33 KIND enum Action = RevealPlayerOne(preimage) | RevealPlayerTwo(preimage) | Lose(preimage, winnerOutputIdx) | Timeout(preimage) (tags 0..3)
# WIRE-DATUM: Constr(tags=0;arity=4)|Constr(tags=0;arity=3)|Constr(tags=0;arity=5)|Constr(tags=1;arity=4)|int|none @ LotteryValidator.scala:15-21
# WIRE-REDEEMER: Constr(tags=0;arity=1)|Constr(tags=1;arity=1)|Constr(tags=2;arity=2)|Constr(tags=3;arity=1)|Constr(tags=3;arity=2)|Constr(tags=4;arity=1)|int @ LotteryValidator.scala:29-33
#   row 1: LotteryValidator.scala:86-128
#   row 2: LotteryValidator.scala:91-92
#   row 3: LotteryValidator.scala:107-112
#   row 4: LotteryValidator.scala:88-89
#   row 5: LotteryValidator.scala:93-96
#   row 6: LotteryValidator.scala:93-96
#   row 7: LotteryValidator.scala:91-92
#   row 8: LotteryValidator.scala:100-103
#   row 9: LotteryValidator.scala:100-103
#   row 10: LotteryValidator.scala:113
#   row 11: LotteryValidator.scala:113
#   row 12: LotteryValidator.scala:108
#   row 13: LotteryValidator.scala:109-112
#   row 14: LotteryValidator.scala:109-112
#   row 15: LotteryValidator.scala:117-120
#   row 16: LotteryValidator.scala:121-124
#   row 17: LotteryValidator.scala:125-128
#   row 18: LotteryValidator.scala:130-172
#   row 19: LotteryValidator.scala:132-133
#   row 20: LotteryValidator.scala:157
#   row 21: LotteryValidator.scala:152
#   row 22: LotteryValidator.scala:153-156
#   row 23: LotteryValidator.scala:138-141
#   row 24: LotteryValidator.scala:174-175
#   row 25: LotteryValidator.scala:174-175
#   row 26: LotteryValidator.scala:188-189
#   row 27: LotteryValidator.scala:190-201
#   row 28: LotteryValidator.scala:196-199
#   row 29: LotteryValidator.scala:196-199
#   row 30: LotteryValidator.scala:196-199
#   row 31: LotteryValidator.scala:196-199
#   row 32: LotteryValidator.scala:196-199
#   row 33: LotteryValidator.scala:196-199
#   row 34: LotteryValidator.scala:200-201
#   row 35: LotteryValidator.scala:191-193
#   row 36: LotteryValidator.scala:203-219
#   row 37: LotteryValidator.scala:210-218
#   row 38: LotteryValidator.scala:213
#   row 39: LotteryValidator.scala:216-218
#   row 40: LotteryValidator.scala:210
#   row 41: LotteryValidator.scala:210
#   row 42: LotteryValidator.scala:214
#   row 43: LotteryValidator.scala:205-207
#   row 44: LotteryValidator.scala:221-237
#   row 45: LotteryValidator.scala:234-237
#   row 46: LotteryValidator.scala:227-230
#   row 47: LotteryValidator.scala:227-230
#   row 48: LotteryValidator.scala:227-230
#   row 49: LotteryValidator.scala:227-230
#   row 50: LotteryValidator.scala:234-237
#   row 51: LotteryValidator.scala:299-305
#   row 52: LotteryValidator.scala:223-225
#   row 53: LotteryValidator.scala:243-244
#   row 54: LotteryValidator.scala:245-257
#   row 55: LotteryValidator.scala:256-257
#   row 56: LotteryValidator.scala:252-255
#   row 57: LotteryValidator.scala:259-274
#   row 58: LotteryValidator.scala:268
#   row 59: LotteryValidator.scala:276-293
#   row 60: LotteryValidator.scala:290-293
#   row 61: LotteryValidator.scala:283-286
#   row 62: LotteryValidator.scala:15-21
#   row 63: LotteryValidator.scala:15-21
#   row 64: LotteryValidator.scala:29-33
#   row 65: LotteryValidator.scala:80
#   row 66: LotteryValidator.scala:15-21
#   row 67: LotteryValidator.scala:15-21
#   row 68: LotteryValidator.scala:29-33
#   row 69: LotteryValidator.scala:29-33
#   row 70: LotteryValidator.scala:68
#   row 71: LotteryValidator.scala:68
#   row 72: LotteryValidator.scala:68
#   row 73: LotteryValidator.scala:100-103
#   row 74: LotteryValidator.scala:23-26
#   row 75: LotteryValidator.scala:106-113
#   row 76: LotteryValidator.scala:81
#!/usr/bin/env python3
"""Battery CU-024 lottery-scalus (Wave 3a open-world re-expression).

Oracle: pinned original LotteryValidator.scala @ cbc86fc5: spend(datum,
redeemer, tx, ownRef) (:70-75) reads the own input (:76), requires the
script-info datum (datum.getOrFail, :80) and dispatches on
state.lotteryState (:81-295) then on the Action (:85-294). The
Validator trait's other handlers fail, so non-spending purposes
reject. Scalus library semantics pinned: isEntirelyAfter(t) accepts a
finite lower bound b iff t < b (closed) or t <= b (open) and nothing
else; isEntirelyBefore(t) accepts a finite upper bound b iff b < t
(closed) or b <= t (open) and nothing else (the same readings the
CU-006 / CU-008 notes recorded against the vendored Scalus snapshot);
the library sources are not part of the fetched bytes. The
derived Scalus decoders (FromDataMacros.scala:56-58, :187-195) read a case
class positionally ignoring its tag and trailing fields and pick an enum
case by tag alone ignoring trailing fields; the artifact decodes the raw
Data with UN_CONSTR_TAG/UN_CONSTR_FIELDS/UN_B_DATA/UN_I_DATA to match, so
the tag-1 datum, the five-field datum and the Timeout redeemer with a
trailing field all accept on both sides (Wave 3d-3). Rows avoid the other
derived-decoder corners (field types that are never read).

Instance: no deployment parameters. Dual-verdict rows carry the
ORIGINAL's verdict and the ARTIFACT's documented verdict; the harness
asserts the artifact behaves as documented at default and -O1.
"""
import hashlib
import os
import os as _os
import sys
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-024-cardano-foundation-template-lottery-scal"
TAG = "cu024"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

P1 = bytes([0x11]) * 28
P2 = bytes([0x22]) * 28
P3 = bytes([0x33]) * 28
SH = bytes([0x55]) * 28
OTHER_SH = bytes([0x56]) * 28
AMT = 20_000_000
DL = 1700000000000
TXID = bytes.fromhex("aa" * 32)

PRE1 = b"alpha-preimage-00"       # 17 bytes
PRE1O = b"alpha-preimage-0"        # 16 bytes
PRE2 = b"beta-preimage"            # 13 bytes
PRE2O = b"beta-preimage!"          # 14 bytes
WRONG = b"not-a-preimage"


def sha(x):
    return hashlib.sha256(x).digest()


def addr(sh=SH):
    return C.Constr(0, (C.Constr(1, (C.b(sh),)), C.nothing()))


def txout(a, lovelace, datum):
    return C.Constr(0, (a, C.ada_value(lovelace), datum, C.nothing()))


NODATUM = C.Constr(0, ())
inline = lambda d: C.Constr(2, (d,))
hashed = C.Constr(1, (C.b(bytes([9]) * 32),))

EMPTY = C.Constr(0, ())
P1R = lambda n, k: C.Constr(1, (C.i(n), C.b(k)))
P2R = lambda n, k: C.Constr(2, (C.i(n), C.b(k)))


def state(s1=sha(PRE1), s2=sha(PRE2), dl=DL, ls=EMPTY):
    return C.Constr(0, (C.b(s1), C.b(s2), C.i(dl), ls))


S_EMPTY = state()
S_P1 = state(ls=P1R(17, P1))                     # P1 revealed, pre2 len 13: lucky
S_P1U = state(s2=sha(PRE2O), ls=P1R(17, P1))     # unlucky with PRE2O (31 odd)
S_P2 = state(ls=P2R(13, P2))                     # P2 revealed, pre1 len 17: lucky
S_P2U = state(s1=sha(PRE1O), ls=P2R(13, P2))     # unlucky with PRE1O (29 odd)
N_P1 = state(ls=P1R(17, P1))
N_P1_P3 = state(ls=P1R(17, P3))
N_P1_LEN = state(ls=P1R(16, P1))
N_P2 = state(ls=P2R(13, P2))
N_P2_LEN = state(ls=P2R(12, P2))
N_EMPTY = state()
N_S1 = state(s1=sha(b"other"), ls=P1R(17, P1))
N_S2 = state(s2=sha(b"other"), ls=P1R(17, P1))
N_DL = state(dl=DL + 1, ls=P1R(17, P1))
D3 = C.Constr(0, tuple(S_EMPTY.fields[:3]))
D_INT = C.i(7)
D_TAG1 = C.Constr(1, S_P1.fields)
D_EXTRA = C.Constr(0, tuple(S_P1.fields) + (C.i(0),))

RP1 = lambda p: C.Constr(0, (C.b(p),))
RP2 = lambda p: C.Constr(1, (C.b(p),))
LOSE = lambda p, i: C.Constr(2, (C.b(p), C.i(i)))
TO = lambda p: C.Constr(3, (C.b(p),))
R4 = C.Constr(4, (C.b(PRE1),))
R_INT = C.i(5)
TO_EXTRA = C.Constr(3, (C.b(PRE1), C.i(0)))
MINT_PURPOSE = C.minting_script_info(bytes([5]) * 28)

PAY = lambda k, n=AMT: C.tx_out(k, n)
PAY_SCRIPT = C.Constr(0, (C.Constr(0, (C.Constr(1, (C.b(P1),)), C.nothing())), C.ada_value(AMT), NODATUM, C.nothing()))
CONT = lambda d, sh=SH, form="inline": txout(addr(sh), AMT, inline(d) if form == "inline" else (hashed if form == "hash" else NODATUM))

IV = lambda lo: C.interval_half_open(lo, lo + 1_000_000)
HO = lambda lo, hi: C.interval_half_open(lo, hi)
CLOSED_UP = lambda hi: C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(hi - 3_000_000), True), C.bound(C.finite(hi), True)))
OPEN_LO = lambda t: C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(t), False), C.bound(C.finite(t + 1_000_000), False)))
NEGINF = C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(DL + 1_000_000), False)))
POSINF_UP = C.interval_closed_from(DL - 5_000_000)
BEFORE = HO(DL - 2_000_000, DL - 1_000_000)


def ctx(red, signers, d, outs=(), validity=None, purpose=None, si=0):
    """Spend of the own lottery UTxO (TXID#0) holding AMT lovelace and datum `d`."""
    own = C.Constr(0, (C.tx_out_ref(TXID, 0), txout(addr(), AMT, inline(d) if d is not None else NODATUM)))
    info = C.tx_info(inputs=[own], outputs=list(outs), signatories=list(signers),
                     validity=validity if validity is not None else IV(5))
    sd = d if si == 0 else si
    sp = purpose if purpose is not None else C.spending_script_info(TXID, 0, sd)
    return C.script_context(info, red, sp)


cases = [
    # --- Empty + RevealPlayerOne (LotteryValidator.scala:84-128) ------
    ("empty reveal1 valid continuation", ctx(RP1(PRE1), [P1], S_EMPTY, [CONT(N_P1)]), S_EMPTY, RP1(PRE1), "accept", "accept"),  # LotteryValidator.scala:86-128 RevealPlayerOne happy path
    ("empty reveal1 signers [P3,P1] plus wallet output", ctx(RP1(PRE1), [P3, P1], S_EMPTY, [PAY(P3, 1), CONT(N_P1)]), S_EMPTY, RP1(PRE1), "accept", "accept"),  # LotteryValidator.scala:91-92 filter by own address
    ("empty reveal1 new-state pkh P3 signs", ctx(RP1(PRE1), [P3], S_EMPTY, [CONT(N_P1_P3)]), S_EMPTY, RP1(PRE1), "accept", "accept"),  # LotteryValidator.scala:107-112 pkh from the new state
    ("empty reveal1 wrong preimage", ctx(RP1(WRONG), [P1], S_EMPTY, [CONT(N_P1)]), S_EMPTY, RP1(WRONG), "reject", "reject"),  # LotteryValidator.scala:88-89 sha2_256 mismatch
    ("empty reveal1 no continuation", ctx(RP1(PRE1), [P1], S_EMPTY, []), S_EMPTY, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:93-96 exactly one continuation
    ("empty reveal1 two continuations", ctx(RP1(PRE1), [P1], S_EMPTY, [CONT(N_P1), CONT(N_P1)]), S_EMPTY, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:93-96 exactly one continuation
    ("empty reveal1 output at another script", ctx(RP1(PRE1), [P1], S_EMPTY, [CONT(N_P1, sh=OTHER_SH)]), S_EMPTY, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:91-92 address filter
    ("empty reveal1 continuation datum hash", ctx(RP1(PRE1), [P1], S_EMPTY, [CONT(N_P1, form="hash")]), S_EMPTY, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:100-103 inline datum required
    ("empty reveal1 continuation no datum", ctx(RP1(PRE1), [P1], S_EMPTY, [CONT(N_P1, form="none")]), S_EMPTY, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:100-103 inline datum required
    ("empty reveal1 new state Empty", ctx(RP1(PRE1), [P1], S_EMPTY, [CONT(N_EMPTY)]), S_EMPTY, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:113 invalid state transition
    ("empty reveal1 new state PlayerTwoRevealed", ctx(RP1(PRE1), [P1], S_EMPTY, [CONT(N_P2)]), S_EMPTY, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:113 invalid state transition
    ("empty reveal1 length mismatch", ctx(RP1(PRE1), [P1], S_EMPTY, [CONT(N_P1_LEN)]), S_EMPTY, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:108 length mismatch
    ("empty reveal1 pkh not signing", ctx(RP1(PRE1), [P3], S_EMPTY, [CONT(N_P1)]), S_EMPTY, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:109-112 must be signed
    ("empty reveal1 unsigned", ctx(RP1(PRE1), [], S_EMPTY, [CONT(N_P1)]), S_EMPTY, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:109-112 must be signed
    ("empty reveal1 secret one changed", ctx(RP1(PRE1), [P1], S_EMPTY, [CONT(N_S1)]), S_EMPTY, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:117-120 secret one unchanged
    ("empty reveal1 secret two changed", ctx(RP1(PRE1), [P1], S_EMPTY, [CONT(N_S2)]), S_EMPTY, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:121-124 secret two unchanged
    ("empty reveal1 deadline changed", ctx(RP1(PRE1), [P1], S_EMPTY, [CONT(N_DL)]), S_EMPTY, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:125-128 deadline unchanged
    # --- Empty + RevealPlayerTwo (LotteryValidator.scala:130-172) -----
    ("empty reveal2 valid continuation", ctx(RP2(PRE2), [P2], S_EMPTY, [CONT(N_P2)]), S_EMPTY, RP2(PRE2), "accept", "accept"),  # LotteryValidator.scala:130-172 RevealPlayerTwo happy path
    ("empty reveal2 wrong preimage", ctx(RP2(WRONG), [P2], S_EMPTY, [CONT(N_P2)]), S_EMPTY, RP2(WRONG), "reject", "reject"),  # LotteryValidator.scala:132-133 sha2_256 mismatch
    ("empty reveal2 new state PlayerOneRevealed", ctx(RP2(PRE2), [P2], S_EMPTY, [CONT(N_P1)]), S_EMPTY, RP2(PRE2), "reject", "reject"),  # LotteryValidator.scala:157 invalid state transition
    ("empty reveal2 length mismatch", ctx(RP2(PRE2), [P2], S_EMPTY, [CONT(N_P2_LEN)]), S_EMPTY, RP2(PRE2), "reject", "reject"),  # LotteryValidator.scala:152 length mismatch
    ("empty reveal2 pkh not signing", ctx(RP2(PRE2), [P1], S_EMPTY, [CONT(N_P2)]), S_EMPTY, RP2(PRE2), "reject", "reject"),  # LotteryValidator.scala:153-156 must be signed
    ("empty reveal2 no continuation", ctx(RP2(PRE2), [P2], S_EMPTY, []), S_EMPTY, RP2(PRE2), "reject", "reject"),  # LotteryValidator.scala:138-141 exactly one continuation
    ("empty lose too early", ctx(LOSE(PRE2, 0), [P2], S_EMPTY, [PAY(P1)]), S_EMPTY, LOSE(PRE2, 0), "reject", "reject"),  # LotteryValidator.scala:174-175 need to reveal first
    ("empty timeout too early", ctx(TO(PRE1), [P1], S_EMPTY, [PAY(P1)], validity=IV(DL + 1)), S_EMPTY, TO(PRE1), "reject", "reject"),  # LotteryValidator.scala:174-175 need to reveal first
    # --- PlayerOneRevealed (LotteryValidator.scala:186-238) -----------
    ("p1rev reveal1 again", ctx(RP1(PRE1), [P1], S_P1, [CONT(N_P1)]), S_P1, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:188-189 already revealed
    ("p1rev reveal2 lucky before deadline", ctx(RP2(PRE2), [P2], S_P1, [], validity=BEFORE), S_P1, RP2(PRE2), "accept", "accept"),  # LotteryValidator.scala:190-201 even length sum
    ("p1rev reveal2 upper open at deadline", ctx(RP2(PRE2), [P2], S_P1, [], validity=HO(DL - 1_000_000, DL)), S_P1, RP2(PRE2), "accept", "accept"),  # LotteryValidator.scala:196-199 isEntirelyBefore open bound <= time
    ("p1rev reveal2 upper closed below deadline", ctx(RP2(PRE2), [P2], S_P1, [], validity=CLOSED_UP(DL - 1)), S_P1, RP2(PRE2), "accept", "accept"),  # LotteryValidator.scala:196-199 isEntirelyBefore closed bound < time
    ("p1rev reveal2 upper closed at deadline", ctx(RP2(PRE2), [P2], S_P1, [], validity=CLOSED_UP(DL)), S_P1, RP2(PRE2), "reject", "reject"),  # LotteryValidator.scala:196-199 isEntirelyBefore closed bound strict
    ("p1rev reveal2 upper open past deadline", ctx(RP2(PRE2), [P2], S_P1, [], validity=HO(DL - 1_000_000, DL + 1)), S_P1, RP2(PRE2), "reject", "reject"),  # LotteryValidator.scala:196-199 reveal too late
    ("p1rev reveal2 after deadline", ctx(RP2(PRE2), [P2], S_P1, [], validity=IV(DL)), S_P1, RP2(PRE2), "reject", "reject"),  # LotteryValidator.scala:196-199 reveal too late
    ("p1rev reveal2 infinite upper bound", ctx(RP2(PRE2), [P2], S_P1, [], validity=POSINF_UP), S_P1, RP2(PRE2), "reject", "reject"),  # LotteryValidator.scala:196-199 non-finite bound fails
    ("p1rev reveal2 unlucky odd sum", ctx(RP2(PRE2O), [P2], S_P1U, [], validity=BEFORE), S_P1U, RP2(PRE2O), "reject", "reject"),  # LotteryValidator.scala:200-201 totalLength % 2 == 0
    ("p1rev reveal2 wrong preimage", ctx(RP2(WRONG), [P2], S_P1, [], validity=BEFORE), S_P1, RP2(WRONG), "reject", "reject"),  # LotteryValidator.scala:191-193 sha2_256 mismatch
    ("p1rev lose pays P1 the pot", ctx(LOSE(PRE2, 0), [P2], S_P1, [PAY(P1)]), S_P1, LOSE(PRE2, 0), "accept", "accept"),  # LotteryValidator.scala:203-219 Lose happy path
    ("p1rev lose index 1 pays more than the pot", ctx(LOSE(PRE2, 1), [P2], S_P1, [PAY(P3, 1), PAY(P1, AMT + 1)]), S_P1, LOSE(PRE2, 1), "accept", "accept"),  # LotteryValidator.scala:210-218 only the indexed output counts
    ("p1rev lose index 0 pays P3 while P1 paid at 1", ctx(LOSE(PRE2, 0), [P2], S_P1, [PAY(P3), PAY(P1)]), S_P1, LOSE(PRE2, 0), "reject", "reject"),  # LotteryValidator.scala:213 wrong winner
    ("p1rev lose underpays", ctx(LOSE(PRE2, 0), [P2], S_P1, [PAY(P1, AMT - 1)]), S_P1, LOSE(PRE2, 0), "reject", "reject"),  # LotteryValidator.scala:216-218 insufficient payout
    ("p1rev lose index out of range", ctx(LOSE(PRE2, 1), [P2], S_P1, [PAY(P1)]), S_P1, LOSE(PRE2, 1), "reject", "reject"),  # LotteryValidator.scala:210 outputs.at(idx)
    ("p1rev lose negative index", ctx(LOSE(PRE2, -1), [P2], S_P1, [PAY(P1)]), S_P1, LOSE(PRE2, -1), "reject", "reject"),  # LotteryValidator.scala:210 outputs.at(idx)
    ("p1rev lose pays a script credential with P1's hash", ctx(LOSE(PRE2, 0), [P2], S_P1, [PAY_SCRIPT]), S_P1, LOSE(PRE2, 0), "reject", "reject"),  # LotteryValidator.scala:214 winner must be pubkey
    ("p1rev lose wrong preimage", ctx(LOSE(WRONG, 0), [P2], S_P1, [PAY(P1)]), S_P1, LOSE(WRONG, 0), "reject", "reject"),  # LotteryValidator.scala:205-207 sha2_256 mismatch
    ("p1rev timeout after deadline pays P1", ctx(TO(PRE1), [P1], S_P1, [PAY(P1)], validity=IV(DL + 1)), S_P1, TO(PRE1), "accept", "accept"),  # LotteryValidator.scala:221-237 Timeout happy path
    ("p1rev timeout any signer pays P1 among others", ctx(TO(PRE1), [], S_P1, [PAY(P3), PAY(P1)], validity=IV(DL + 1)), S_P1, TO(PRE1), "accept", "accept"),  # LotteryValidator.scala:234-237 anyone may submit, paysAtLeast
    ("p1rev timeout open lower bound at deadline", ctx(TO(PRE1), [P1], S_P1, [PAY(P1)], validity=OPEN_LO(DL)), S_P1, TO(PRE1), "accept", "accept"),  # LotteryValidator.scala:227-230 isEntirelyAfter open bound <= time
    ("p1rev timeout lower bound = deadline", ctx(TO(PRE1), [P1], S_P1, [PAY(P1)], validity=IV(DL)), S_P1, TO(PRE1), "reject", "reject"),  # LotteryValidator.scala:227-230 isEntirelyAfter closed bound strict
    ("p1rev timeout lower bound before deadline", ctx(TO(PRE1), [P1], S_P1, [PAY(P1)], validity=IV(DL - 1)), S_P1, TO(PRE1), "reject", "reject"),  # LotteryValidator.scala:227-230 deadline not reached
    ("p1rev timeout lower bound NegInf", ctx(TO(PRE1), [P1], S_P1, [PAY(P1)], validity=NEGINF), S_P1, TO(PRE1), "reject", "reject"),  # LotteryValidator.scala:227-230 non-finite bound fails
    ("p1rev timeout pays a stranger", ctx(TO(PRE1), [P1], S_P1, [PAY(P3)], validity=IV(DL + 1)), S_P1, TO(PRE1), "reject", "reject"),  # LotteryValidator.scala:234-237 pot pinned to the revealer
    ("p1rev timeout pays P1 less than the pot", ctx(TO(PRE1), [P1], S_P1, [PAY(P1, AMT - 1)], validity=IV(DL + 1)), S_P1, TO(PRE1), "reject", "reject"),  # LotteryValidator.scala:299-305 paysAtLeast
    ("p1rev timeout wrong preimage", ctx(TO(WRONG), [P1], S_P1, [PAY(P1)], validity=IV(DL + 1)), S_P1, TO(WRONG), "reject", "reject"),  # LotteryValidator.scala:223-225 sha2_256 mismatch
    # --- PlayerTwoRevealed (LotteryValidator.scala:241-294) -----------
    ("p2rev reveal2 again", ctx(RP2(PRE2), [P2], S_P2, [CONT(N_P2)]), S_P2, RP2(PRE2), "reject", "reject"),  # LotteryValidator.scala:243-244 already revealed
    ("p2rev reveal1 lucky before deadline", ctx(RP1(PRE1), [P1], S_P2, [], validity=BEFORE), S_P2, RP1(PRE1), "accept", "accept"),  # LotteryValidator.scala:245-257 even length sum
    ("p2rev reveal1 unlucky odd sum", ctx(RP1(PRE1O), [P1], S_P2U, [], validity=BEFORE), S_P2U, RP1(PRE1O), "reject", "reject"),  # LotteryValidator.scala:256-257 totalLength % 2 == 0
    ("p2rev reveal1 after deadline", ctx(RP1(PRE1), [P1], S_P2, [], validity=IV(DL)), S_P2, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:252-255 reveal too late
    ("p2rev lose pays P2 the pot", ctx(LOSE(PRE1, 0), [P1], S_P2, [PAY(P2)]), S_P2, LOSE(PRE1, 0), "accept", "accept"),  # LotteryValidator.scala:259-274 Lose happy path
    ("p2rev lose pays P1 instead", ctx(LOSE(PRE1, 0), [P1], S_P2, [PAY(P1)]), S_P2, LOSE(PRE1, 0), "reject", "reject"),  # LotteryValidator.scala:268 wrong winner
    ("p2rev timeout after deadline pays P2", ctx(TO(PRE2), [P2], S_P2, [PAY(P2)], validity=IV(DL + 1)), S_P2, TO(PRE2), "accept", "accept"),  # LotteryValidator.scala:276-293 Timeout happy path
    ("p2rev timeout pays P1 instead", ctx(TO(PRE2), [P2], S_P2, [PAY(P1)], validity=IV(DL + 1)), S_P2, TO(PRE2), "reject", "reject"),  # LotteryValidator.scala:290-293 pot pinned to the revealer
    ("p2rev timeout before deadline", ctx(TO(PRE2), [P2], S_P2, [PAY(P2)], validity=IV(DL)), S_P2, TO(PRE2), "reject", "reject"),  # LotteryValidator.scala:283-286 deadline not reached
    # --- malformed inputs / purposes ----------------------------------
    ("p1rev timeout datum with constructor tag 1 (derived decoder ignores the tag)", ctx(TO(PRE1), [P1], D_TAG1, [PAY(P1)], validity=IV(DL + 1)), D_TAG1, TO(PRE1), "accept", "accept"),  # LotteryValidator.scala:15-21 derived FromData ignores the datum tag; artifact decodes tag 0 only
    ("p1rev timeout datum with a trailing fifth field (derived decoder ignores it)", ctx(TO(PRE1), [P1], D_EXTRA, [PAY(P1)], validity=IV(DL + 1)), D_EXTRA, TO(PRE1), "accept", "accept"),  # LotteryValidator.scala:15-21 derived FromData ignores trailing fields; State is declared OPEN (Wave 3d-2)
    ("p1rev timeout redeemer with a trailing field (derived decoder ignores it)", ctx(TO_EXTRA, [P1], S_P1, [PAY(P1)], validity=IV(DL + 1)), S_P1, TO_EXTRA, "accept", "accept"),  # LotteryValidator.scala:29-33 derived FromData ignores trailing fields; artifact decodes arity 1 exactly
    ("datum-less spend", ctx(RP1(PRE1), [P1], None, [CONT(N_P1)], si=None), None, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:80 datum.getOrFail
    ("datum integer", ctx(RP1(PRE1), [P1], D_INT, [CONT(N_P1)]), D_INT, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:15-21 to[State] on a non-Constr
    ("datum without lotteryState field", ctx(RP1(PRE1), [P1], D3, [CONT(N_P1)]), D3, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:15-21 lotteryState is read first
    ("redeemer Constr 4", ctx(R4, [P1], S_EMPTY, [CONT(N_P1)]), S_EMPTY, R4, "reject", "reject"),  # LotteryValidator.scala:29-33 no such action
    ("redeemer integer", ctx(R_INT, [P1], S_EMPTY, [CONT(N_P1)]), S_EMPTY, R_INT, "reject", "reject"),  # LotteryValidator.scala:29-33 to[Action] on a non-Constr
    ("accept shape under minting purpose", ctx(TO(PRE1), [P1], S_P1, [PAY(P1)], validity=IV(DL + 1), purpose=MINT_PURPOSE), S_P1, TO(PRE1), "reject", "reject"),  # LotteryValidator.scala:68 Validator default handlers fail
    ("accept shape under rewarding purpose", ctx(TO(PRE1), [P1], S_P1, [PAY(P1)], validity=IV(DL + 1), purpose=C.rewarding_script_info()), S_P1, TO(PRE1), "reject", "reject"),  # LotteryValidator.scala:68 Validator default handlers fail
    ("accept shape under certifying purpose", ctx(TO(PRE1), [P1], S_P1, [PAY(P1)], validity=IV(DL + 1), purpose=C.certifying_script_info()), S_P1, TO(PRE1), "reject", "reject"),  # LotteryValidator.scala:68 Validator default handlers fail
    ("empty reveal1 continuation datum with constructor tag 1 (derived decoder ignores the tag)", ctx(RP1(PRE1), [P1], S_EMPTY, [CONT(C.Constr(1, N_P1.fields))]), S_EMPTY, RP1(PRE1), "accept", "accept"),  # LotteryValidator.scala:100-103 datum.to[State] reads fields positionally, tag unread
    ("empty reveal1 continuation PlayerOneRevealed with a trailing field (enum case reads positionally)", ctx(RP1(PRE1), [P1], S_EMPTY, [CONT(state(ls=C.Constr(1, (C.i(17), C.b(P1), C.i(0)))))]), S_EMPTY, RP1(PRE1), "accept", "accept"),  # LotteryValidator.scala:23-26 enum case args read by position
    ("empty reveal1 continuation lottery state tag 3", ctx(RP1(PRE1), [P1], S_EMPTY, [CONT(state(ls=C.Constr(3, ())))]), S_EMPTY, RP1(PRE1), "reject", "reject"),  # LotteryValidator.scala:106-113 no such LotteryState tag
    ("p1rev timeout datum with lottery state tag 3", ctx(TO(PRE1), [P1], state(ls=C.Constr(3, ())), [PAY(P1)], validity=IV(DL + 1)), state(ls=C.Constr(3, ())), TO(PRE1), "reject", "reject"),  # LotteryValidator.scala:81 to[State] rejects an unknown LotteryState tag
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
