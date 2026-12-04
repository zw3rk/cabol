# PROVENANCE (lane 99 r33, mechanically checked):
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
#   row 1: PingPong.hs:89-94, OnChain.hs:114-141
#   row 2: PingPong.hs:89-94, OnChain.hs:114-141
#   row 3: PingPong.hs:102-104
#   row 4: PingPong.hs:89-94, OnChain.hs:114-141
#   row 5: PingPong.hs:89-94, OnChain.hs:140-140
#   row 6: PingPong.hs:89-94, OnChain.hs:130-131
#   row 7: PingPong.hs:89-94, OnChain.hs:140-140
#   row 8: PingPong.hs:89-94, OnChain.hs:114-141
#   row 9: PingPong.hs:89-94, OnChain.hs:130-131
#   row 10: PingPong.hs:89-94, OnChain.hs:140-140
#   row 11: PingPong.hs:89-94, OnChain.hs:140-140
#   row 12: PingPong.hs:53-55
#   row 13: PingPong.hs:53-55
#   row 14: PingPong.hs:53-55
#   row 15: PingPong.hs:53-55
#   row 16: PingPong.hs:102-104
#   row 17: PingPong.hs:102-104
#   row 18: PingPong.hs:62-62
#   row 19: PingPong.hs:89-94
#   row 20: PingPong.hs:89-94
#!/usr/bin/env python3
"""Battery CU-146 ping-pong state machine (r33 B3 PARTIAL rewrite, ADDENDUM 16).

Oracle: PingPong.hs @ dbafa0ff transition (:89-94) over the runner
OnChain.hs @ dbafa0ff mkValidator (:114-141). Stop from any state
accepts (S3 newValue=mempty isZero, S4 mempty constraints); turns
need the S5 continuing output with inline datum + preserved value;
anything else (S6, bad datum/redeemer, non-spending purpose) rejects.

The artifact renders the Pinged-datum slice (tag-0 nullary DIM through
the mined USES module) with tag dispatch on the three input tags; Stop
accepts, turns reject (S5 output checks inexpressible: stricter,
disclosed), Ponged/Stopped datums fail the DIM (stricter, disclosed).
The source decodes nullary datums and redeemers index-only
(mkUntypedValidator, PingPong.hs:111; TH unsafeReconstructCase tests
the constructor index only): Constr 0 [B] still decodes to Pinged and
Constr 2 [B] still decodes to Stop, so the redeemer row matches on both
sides while the field-carrying datum row is the third stricter-datum
difference (disclosed).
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


def script_output(new_datum):
    addr = C.Constr(0, (C.Constr(1, (C.b(SCRIPT_HASH),)), C.nothing()))
    return C.Constr(0, (addr, C.ada_value(5_000_000), C.Constr(2, (new_datum,)), C.nothing()))


def ctx(signers, datum, redeemer, purpose=None, outputs=()):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, K_A, 5_000_000)],
                     outputs=list(outputs),
                     signatories=list(signers),
                     validity=C.interval_half_open(500, 1_000_500))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("Stop + Pinged, key signs", ctx([K_A], PINGED, STOP), PINGED, STOP, "accept", "accept"),  # PingPong.hs:89-94 (_, Stop); OnChain.hs:130-131 S3/S4 vacuous
    ("Stop + Pinged unsigned", ctx([], PINGED, STOP), PINGED, STOP, "accept", "accept"),  # PingPong.hs:89-94 no signer gate; OnChain.hs:130-131 S3/S4 vacuous
    ("Stop + Pinged minting", ctx([K_A], PINGED, STOP, purpose=MINT), PINGED, STOP, "reject", "reject"),  # PingPong.hs:102-104 spending only
    ("Pong + Pinged", ctx([K_A], PINGED, PONG), PINGED, PONG, "reject", "reject"),  # PingPong.hs:89-94 turn needs S5 output; OnChain.hs:114-141 no continuing output fed
    ("Ping + Pinged", ctx([K_A], PINGED, PING), PINGED, PING, "reject", "reject"),  # PingPong.hs:89-94 S6 no such transition; OnChain.hs:140-140
    ("Stop + Ponged", ctx([K_A], PONGED, STOP), PONGED, STOP, "accept", "reject"),  # PingPong.hs:89-94 (_, Stop) accepts; DIM tag-0 only (stricter, disclosed); OnChain.hs:130-131
    ("Pong + Ponged", ctx([K_A], PONGED, PONG), PONGED, PONG, "reject", "reject"),  # PingPong.hs:89-94 S6; OnChain.hs:140-140
    ("Ping + Ponged", ctx([K_A], PONGED, PING), PONGED, PING, "reject", "reject"),  # PingPong.hs:89-94 turn needs S5; OnChain.hs:114-141 no continuing output fed
    ("Stop + Stopped", ctx([K_A], STOPPED, STOP), STOPPED, STOP, "accept", "reject"),  # PingPong.hs:89-94 (_, Stop) accepts; DIM tag-0 only (stricter, disclosed); OnChain.hs:130-131
    ("Ping + Stopped", ctx([K_A], STOPPED, PING), STOPPED, PING, "reject", "reject"),  # PingPong.hs:89-94 S6; OnChain.hs:140-140
    ("Pong + Stopped", ctx([K_A], STOPPED, PONG), STOPPED, PONG, "reject", "reject"),  # PingPong.hs:89-94 S6; OnChain.hs:140-140
    ("Stop datum-less", ctx([K_A], None, STOP), None, STOP, "reject", "reject"),  # PingPong.hs:53-55 typed decode needs datum
    ("Stop datum=I 7", ctx([K_A], DI7, STOP), DI7, STOP, "reject", "reject"),  # PingPong.hs:53-55 strict decode rejects non-Constr
    ("Stop datum=tag-3", ctx([K_A], C.Constr(3, ()), STOP), C.Constr(3, ()), STOP, "reject", "reject"),  # PingPong.hs:53-55 strict decode rejects tag 3
    ("Stop datum=C0[B]", ctx([K_A], D0X, STOP), D0X, STOP, "accept", "reject"),  # PingPong.hs:53-55 index-only nullary decode accepts Constr 0 [B] as Pinged; DIM tag-0 nullary only (stricter, disclosed)
    ("Stop + Pinged rewarding", ctx([K_A], PINGED, STOP, purpose=C.rewarding_script_info()), PINGED, STOP, "reject", "reject"),  # PingPong.hs:102-104 spending only
    ("Stop + Pinged certifying", ctx([K_A], PINGED, STOP, purpose=C.certifying_script_info()), PINGED, STOP, "reject", "reject"),  # PingPong.hs:102-104 spending only
    ("Stop + Pinged red=C2[B]", ctx([K_A], PINGED, STOPX), PINGED, STOPX, "accept", "accept"),  # PingPong.hs:62-62 index-only nullary decode accepts Constr 2 [B] as Stop; SELECT matches tag 2
    ("Pong + Pinged continuing Ponged output", ctx([K_A], PINGED, PONG, outputs=[script_output(PONGED)]), PINGED, PONG, "accept", "reject"),  # PingPong.hs:89-94 turn accepts with S5 continuing output (OnChain.hs:114-141); S5 output checks inexpressible here (stricter, disclosed)
    ("Ping + Ponged continuing Pinged output", ctx([K_A], PONGED, PING, outputs=[script_output(PINGED)]), PONGED, PING, "accept", "reject"),  # PingPong.hs:89-94 turn accepts with S5 continuing output (OnChain.hs:114-141); S5 output checks inexpressible here (stricter, disclosed)
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
