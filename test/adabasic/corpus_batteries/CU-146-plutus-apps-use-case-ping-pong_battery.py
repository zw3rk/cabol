# PROVENANCE (Wave 3a open-world re-expression, mechanically checked):
#   unit: CU-146-plutus-apps-use-case-ping-pong
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/PingPong.hs
#   fetched blob sha: 70db6d0c78c82a21f3dce561d80e891a4d20145a (origin: github; == ledger original.blob_sha)
#   source sha256: 8e4dc21900f0a9330cec32e487582032ef195f7f1868d379ccd6c07972176f6f (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# PingPong.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: PingPong.hs:53-53 KIND PingPongState = Pinged Constr 0 [] | Ponged Constr 1 [] | Stopped Constr 2 []
#   redeemer: PingPong.hs:62-62 KIND Input = Ping Constr 0 [] | Pong Constr 1 [] | Stop Constr 2 []
# WIRE-DATUM: Constr(tags=0|1|2|3;arity=0)|Constr(tags=0;arity=1)|int|none @ PingPong.hs:53-53
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0)|Constr(tags=2;arity=1) @ PingPong.hs:62-62
#   row 1: PingPong.hs:89-94, OnChain.hs:130-131
#   row 2: PingPong.hs:89-94, OnChain.hs:130-131
#   row 3: PingPong.hs:102-104
#   row 4: PingPong.hs:89-94, OnChain.hs:132-139
#   row 5: PingPong.hs:94, OnChain.hs:140
#   row 6: PingPong.hs:91, OnChain.hs:130-131
#   row 7: PingPong.hs:94, OnChain.hs:140
#   row 8: PingPong.hs:93, OnChain.hs:132-139
#   row 9: PingPong.hs:91, OnChain.hs:130-131
#   row 10: PingPong.hs:94, OnChain.hs:140
#   row 11: PingPong.hs:94, OnChain.hs:140
#   row 12: PingPong.hs:53
#   row 13: PingPong.hs:53
#   row 14: PingPong.hs:53
#   row 15: PingPong.hs:53
#   row 16: PingPong.hs:102-104
#   row 17: PingPong.hs:102-104
#   row 18: PingPong.hs:62
#   row 19: PingPong.hs:92, OnChain.hs:132-139
#   row 20: PingPong.hs:93, OnChain.hs:132-139
#   row 21: PingPong.hs:92, OnChain.hs:132-139
#   row 22: PingPong.hs:92, OnChain.hs:139
#   row 23: PingPong.hs:92, OnChain.hs:134-139
#   row 24: PingPong.hs:92, OnChain.hs:134-139
#   row 25: PingPong.hs:92, OnChain.hs:134-139
#   row 26: PingPong.hs:92, OnChain.hs:134-139
#   row 27: PingPong.hs:92, OnChain.hs:134-139
#   row 28: PingPong.hs:92, OnChain.hs:134-139
#   row 29: PingPong.hs:92, OnChain.hs:134-139
#   row 30: PingPong.hs:92, OnChain.hs:134-139
#   row 31: PingPong.hs:92, OnChain.hs:134-139
#   row 32: PingPong.hs:92, OnChain.hs:134-139
#   row 33: PingPong.hs:92
#   row 34: PingPong.hs:92, OnChain.hs:139
#   row 35: PingPong.hs:92, OnChain.hs:134-139
#   row 36: PingPong.hs:92, OnChain.hs:134-139
#   row 37: PingPong.hs:92, OnChain.hs:134-139
#   row 38: PingPong.hs:92, OnChain.hs:134-139
#   row 39: PingPong.hs:92, OnChain.hs:134-139
#!/usr/bin/env python3
"""Battery CU-146 ping-pong state machine (Wave 3a open-world re-expression).

Oracle: PingPong.hs @ dbafa0ff transition (:89-94) run by the library
validator SM.mkValidator (plutus-contract StateMachine/OnChain.hs :114-141,
fetched at the same commit): Stop is final with an empty value, so S3/S4
are vacuous and Stop accepts from every decoded state (:130-131); a turn
needs mustPayToTheScriptWithInlineDatum newData value (:132-139), which
Ledger.Tx.Constraints.OnChain.V2 checkTxConstraint MustPayToAddress
evaluates as: value paid to the OWN INPUT's address (all outputs at that
exact address summed, Value leq) covers the own input value, AND some
output (any address) carries inline datum == new state; any other
(state, input) pair is S6 and rejects.

The artifact (open-world AdaBasic) states the same legs, including the
per-asset Value leq (every (policy, token) of the own input must be covered
by the sum over the outputs at the own address). Datum and redeemer dispatch
on UN_CONSTR_TAG of the raw Data (the CU-234 idiom): the source's TH-derived
decode tests only the constructor index (PingPong.hs:53, :62), so Constr 0
[B] decodes to Pinged and Constr 2 [B] decodes to Stop on both sides.
Non-Constr Data fails the unConstrData builtin and a missing datum fails
Ctx.Datum, both fail-closed like the source's strict decode. Disclosed
differences: none (0 rows).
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
UNIT = "CU-146-plutus-apps-use-case-ping-pong"
TAG = "cu146"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
TXID = bytes.fromhex("cc" * 32)
K_A = bytes([0xA1]) * 28
PINGED = C.Constr(0, ())
PONGED = C.Constr(1, ())
STOPPED = C.Constr(2, ())
PING = C.Constr(0, ())
PONG = C.Constr(1, ())
STOP = C.Constr(2, ())
STOPX = C.Constr(2, (C.b(bytes([9])),))
D0X = C.Constr(0, (C.b(bytes([3])),))
DI7 = C.i(7)
DB = C.b(bytes([4]))
MINT = C.minting_script_info(bytes([5]) * 28)

SCRIPT_HASH = bytes([0x5C]) * 28
OTHER_HASH = bytes([0x5D]) * 28
POL = bytes([0x77]) * 28
TOK = b"PP"
SADDR = C.Constr(0, (C.Constr(1, (C.b(SCRIPT_HASH),)), C.nothing()))
SADDR_STAKED = C.Constr(0, (C.Constr(1, (C.b(SCRIPT_HASH),)),
                            C.just(C.Constr(0, (C.Constr(0, (C.b(bytes([0x11]) * 28),)),)))))
OADDR = C.Constr(0, (C.Constr(1, (C.b(OTHER_HASH),)), C.nothing()))
NODATUM = C.Constr(0, ())


def value(lovelace, native=0):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    if native:
        pairs.append((C.b(POL), C.Map(((C.b(TOK), C.i(native)),))))
    return C.Map(tuple(pairs))


def out(addr, lovelace, datum=None, native=0, hashed=False):
    if hashed:
        od = C.Constr(1, (C.b(bytes([0xEE]) * 32),))
    elif datum is None:
        od = NODATUM
    else:
        od = C.Constr(2, (datum,))
    return C.Constr(0, (addr, value(lovelace, native), od, C.nothing()))


def own_input(lovelace=5_000_000, native=0, addr=SADDR, datum=PINGED):
    return C.Constr(0, (C.tx_out_ref(TXID, 0), out(addr, lovelace, datum, native)))


def ctx(signers, datum, redeemer, purpose=None, outputs=(), own=None):
    info = C.tx_info(inputs=[own if own is not None else own_input()],
                     outputs=list(outputs),
                     signatories=list(signers),
                     validity=C.interval_half_open(500, 1_000_500))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


def cont(datum, lovelace=5_000_000):
    return out(SADDR, lovelace, datum)


cases = [
    ("Stop + Pinged, key signs", ctx([K_A], PINGED, STOP), PINGED, STOP, "accept", "accept"),  # PingPong.hs:89-94 (_, Stop); OnChain.hs:130-131 S3/S4 vacuous
    ("Stop + Pinged unsigned", ctx([], PINGED, STOP), PINGED, STOP, "accept", "accept"),  # PingPong.hs:89-94 no signer gate; OnChain.hs:130-131 S3/S4 vacuous
    ("Stop + Pinged minting", ctx([K_A], PINGED, STOP, purpose=MINT), PINGED, STOP, "reject", "reject"),  # PingPong.hs:102-104 spending only
    ("Pong + Pinged, no continuing output", ctx([K_A], PINGED, PONG), PINGED, PONG, "reject", "reject"),  # PingPong.hs:89-94 turn needs S5 output; OnChain.hs:132-139 none fed
    ("Ping + Pinged", ctx([K_A], PINGED, PING), PINGED, PING, "reject", "reject"),  # PingPong.hs:94 no (Pinged, Ping) transition; OnChain.hs:140 S6
    ("Stop + Ponged", ctx([K_A], PONGED, STOP), PONGED, STOP, "accept", "accept"),  # PingPong.hs:91 (_, Stop) accepts from any state; OnChain.hs:130-131
    ("Pong + Ponged", ctx([K_A], PONGED, PONG), PONGED, PONG, "reject", "reject"),  # PingPong.hs:94 no (Ponged, Pong) transition; OnChain.hs:140 S6
    ("Ping + Ponged, no continuing output", ctx([K_A], PONGED, PING), PONGED, PING, "reject", "reject"),  # PingPong.hs:93 turn needs S5 output; OnChain.hs:132-139 none fed
    ("Stop + Stopped", ctx([K_A], STOPPED, STOP), STOPPED, STOP, "accept", "accept"),  # PingPong.hs:91 (_, Stop) accepts from any state; OnChain.hs:130-131
    ("Ping + Stopped", ctx([K_A], STOPPED, PING), STOPPED, PING, "reject", "reject"),  # PingPong.hs:94 S6; OnChain.hs:140
    ("Pong + Stopped", ctx([K_A], STOPPED, PONG), STOPPED, PONG, "reject", "reject"),  # PingPong.hs:94 S6; OnChain.hs:140
    ("Stop datum-less", ctx([K_A], None, STOP), None, STOP, "reject", "reject"),  # PingPong.hs:53 typed decode needs datum
    ("Stop datum=I 7", ctx([K_A], DI7, STOP), DI7, STOP, "reject", "reject"),  # PingPong.hs:53 strict decode rejects non-Constr
    ("Stop datum=tag-3", ctx([K_A], C.Constr(3, ()), STOP), C.Constr(3, ()), STOP, "reject", "reject"),  # PingPong.hs:53 strict decode rejects tag 3
    ("Stop datum=C0[B]", ctx([K_A], D0X, STOP), D0X, STOP, "accept", "accept"),  # PingPong.hs:53 index-only nullary decode accepts Constr 0 [B] as Pinged; artifact dispatches on UN_CONSTR_TAG (tag 0)
    ("Stop + Pinged rewarding", ctx([K_A], PINGED, STOP, purpose=C.rewarding_script_info()), PINGED, STOP, "reject", "reject"),  # PingPong.hs:102-104 spending only
    ("Stop + Pinged certifying", ctx([K_A], PINGED, STOP, purpose=C.certifying_script_info()), PINGED, STOP, "reject", "reject"),  # PingPong.hs:102-104 spending only
    ("Stop + Pinged red=C2[B]", ctx([K_A], PINGED, STOPX), PINGED, STOPX, "accept", "accept"),  # PingPong.hs:62 index-only nullary decode accepts Constr 2 [B] as Stop; artifact dispatches on UN_CONSTR_TAG (tag 2)
    ("Pong + Pinged continuing Ponged output", ctx([K_A], PINGED, PONG, outputs=[cont(PONGED)]), PINGED, PONG, "accept", "accept"),  # PingPong.hs:92 turn accepts with S5 output at own address; OnChain.hs:132-139
    ("Ping + Ponged continuing Pinged output", ctx([K_A], PONGED, PING, outputs=[cont(PINGED)], own=own_input(datum=PONGED)), PONGED, PING, "accept", "accept"),  # PingPong.hs:93 turn accepts with S5 output at own address; OnChain.hs:132-139
    ("Pong + Pinged output carries 6 ada", ctx([K_A], PINGED, PONG, outputs=[cont(PONGED, 6_000_000)]), PINGED, PONG, "accept", "accept"),  # PingPong.hs:92 Value leq: paid 6 ada covers locked 5 ada; OnChain.hs:132-139
    ("Pong + Pinged output carries 4 ada", ctx([K_A], PINGED, PONG, outputs=[cont(PONGED, 4_000_000)]), PINGED, PONG, "reject", "reject"),  # PingPong.hs:92 paid 4 ada below locked 5 ada fails S5; OnChain.hs:139
    ("Pong + Pinged continuing output keeps Pinged datum", ctx([K_A], PINGED, PONG, outputs=[cont(PINGED)]), PINGED, PONG, "reject", "reject"),  # PingPong.hs:92 new state must be Ponged; OnChain.hs:134-139 S5
    ("Pong + Pinged continuing output hash datum", ctx([K_A], PINGED, PONG, outputs=[out(SADDR, 5_000_000, hashed=True)]), PINGED, PONG, "reject", "reject"),  # PingPong.hs:92 inline datum required (mustPayToTheScriptWithInlineDatum); OnChain.hs:134-139
    ("Pong + Pinged value and datum on separate outputs", ctx([K_A], PINGED, PONG, outputs=[out(SADDR, 5_000_000), out(OADDR, 2_000_000, PONGED)]), PINGED, PONG, "accept", "accept"),  # PingPong.hs:92 checkOutput scans any output for the datum; value is summed at own address; OnChain.hs:134-139
    ("Pong + Pinged value split over two own-address outputs", ctx([K_A], PINGED, PONG, outputs=[out(SADDR, 3_000_000, PONGED), out(SADDR, 2_000_000)]), PINGED, PONG, "accept", "accept"),  # PingPong.hs:92 valuePaidTo sums all outputs at the address; OnChain.hs:134-139
    ("Pong + Pinged value at another script address", ctx([K_A], PINGED, PONG, outputs=[out(OADDR, 5_000_000, PONGED)]), PINGED, PONG, "reject", "reject"),  # PingPong.hs:92 value must be paid to the own input address; OnChain.hs:134-139
    ("Pong + Pinged output address differs in staking part", ctx([K_A], PINGED, PONG, outputs=[out(SADDR_STAKED, 5_000_000, PONGED)]), PINGED, PONG, "reject", "reject"),  # PingPong.hs:92 outputsAt compares the whole Address; OnChain.hs:134-139
    ("Pong + Pinged output datum also on a garbage-datum output", ctx([K_A], PINGED, PONG, outputs=[out(OADDR, 1_000_000, DI7), cont(PONGED)]), PINGED, PONG, "accept", "accept"),  # PingPong.hs:92 source skips an output whose inline datum differs from the new state; OnChain.hs:134-139
    ("Pong + Pinged other output datum has a field", ctx([K_A], PINGED, PONG, outputs=[out(OADDR, 1_000_000, D0X), cont(PONGED)]), PINGED, PONG, "accept", "accept"),  # PingPong.hs:92 Constr 0 [B] is not equal to Ponged, so that output is skipped; OnChain.hs:134-139
    ("Pong + Pinged other output datum tag 9", ctx([K_A], PINGED, PONG, outputs=[out(OADDR, 1_000_000, C.Constr(9, ())), cont(PONGED)]), PINGED, PONG, "accept", "accept"),  # PingPong.hs:92 an out-of-range tag is not equal to Ponged, so that output is skipped; OnChain.hs:134-139
    ("Pong + Pinged field-carrying output datum only", ctx([K_A], PINGED, PONG, outputs=[out(SADDR, 5_000_000, C.Constr(1, (C.b(bytes([1])),)))]), PINGED, PONG, "reject", "reject"),  # PingPong.hs:92 Constr 1 [B] is not equal to Ponged (Data equality); OnChain.hs:134-139
    ("Pong + Pinged token-bearing input, token preserved", ctx([K_A], PINGED, PONG, outputs=[out(SADDR, 5_000_000, PONGED, native=1)], own=own_input(native=1)), PINGED, PONG, "accept", "accept"),  # PingPong.hs:92 Value leq holds when the token is preserved; OnChain.hs:134-139
    ("Pong + Pinged token-bearing input, token dropped", ctx([K_A], PINGED, PONG, outputs=[out(SADDR, 5_000_000, PONGED)], own=own_input(native=1)), PINGED, PONG, "reject", "reject"),  # PingPong.hs:92 Value leq fails when the token is dropped; OnChain.hs:139
    ("Pong + Pinged unrelated own address input", ctx([K_A], PINGED, PONG, outputs=[out(OADDR, 5_000_000, PONGED)], own=own_input(addr=OADDR)), PINGED, PONG, "accept", "accept"),  # PingPong.hs:92 the machine address is the own input address, not a fixed hash; OnChain.hs:134-139
    ("Pong + Pinged token-bearing input, token partly paid", ctx([K_A], PINGED, PONG, outputs=[out(SADDR, 5_000_000, PONGED, native=1)], own=own_input(native=2)), PINGED, PONG, "reject", "reject"),  # PingPong.hs:92 Value leq fails when one of two tokens is paid; OnChain.hs:139
    ("Pong + Pinged token-bearing input, token surplus paid", ctx([K_A], PINGED, PONG, outputs=[out(SADDR, 5_000_000, PONGED, native=3)], own=own_input(native=1)), PINGED, PONG, "accept", "accept"),  # PingPong.hs:92 Value leq holds when more tokens are paid than locked; OnChain.hs:134-139
    ("Pong + Pinged token split over two own-address outputs", ctx([K_A], PINGED, PONG, outputs=[out(SADDR, 3_000_000, PONGED), out(SADDR, 2_000_000, native=1)], own=own_input(native=1)), PINGED, PONG, "accept", "accept"),  # PingPong.hs:92 valuePaidTo sums ada and tokens over all outputs at the address; OnChain.hs:134-139
    ("Pong + Pinged token paid to another address", ctx([K_A], PINGED, PONG, outputs=[out(SADDR, 5_000_000, PONGED), out(OADDR, 2_000_000, native=1)], own=own_input(native=1)), PINGED, PONG, "reject", "reject"),  # PingPong.hs:92 the token must be paid to the own input address; OnChain.hs:139
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
