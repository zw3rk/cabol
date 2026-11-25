# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-146-plutus-apps-use-case-ping-pong
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/PingPong.hs
#   fetched blob sha: 70db6d0c78c82a21f3dce561d80e891a4d20145a (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8e4dc21900f0a9330cec32e487582032ef195f7f1868d379ccd6c07972176f6f (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters; states ride the spent datum).
# SOURCE COPY: batch copy rewrite-CU-146-plutus-apps-use-case-ping-pong/CU-146-....clog
# (repo artifact minus the clauseless-carrier Ping/Pong clauses/selectors/decls,
# plus a same-verdict clause-absence note; Stop clauses byte-identical) plus
# authored ping_pong_state_v1.clog carrying the three nullary states
# (ping_pong_state_pinged = 0, ponged = 1, stopped = 2) per PingPongState
# (PingPong.hs:53: Pinged | Ponged | Stopped, declaration order). The repo copy
# refuses check (CLOG-E3013); the batch copy checks and compiles default and
# -O1 with identical verdicts.
# WIRE SHAPE (verified row-by-row against the fetched original PingPong.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PingPongState = Pinged = Constr 0 [] | Ponged = Constr 1 [] | Stopped = Constr 2 [] (PingPong.hs:53-60, state-machine states)
#   redeemer: Input = Ping = Constr 0 [] | Pong = Constr 1 [] | Stop = Constr 2 [] (PingPong.hs:62-64)
#   validator core: (_, Stop) -> Just (PingPong.hs:91); (Pinged, Pong) -> Just (:92); (Ponged, Ping) -> Just (:93); else Nothing (:94); Ping/Pong legs carry the S5 continuation-output preservation (OnChain.hs:134-139)
# WIRE-DATUM: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) | Constr(tags=2;arity=0) @ PingPong.hs:53-60
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) | Constr(tags=2;arity=0) @ PingPong.hs:62-64
#   row 1: PingPong.hs:90-91 (Stop from Pinged: both ACCEPT)
#   row 2: PingPong.hs:90-91 (Stop from Ponged: both ACCEPT)
#   row 3: PingPong.hs:90-91 (Stop from Stopped: source ACCEPTS wildcard; artifact third Stop clause ACCEPTS)
#   row 4: PingPong.hs:93 (Ping from Ponged with preserved-value continuation: source ACCEPTS; artifact REJECTS: disclosed)
#   row 5: PingPong.hs:94 (Ping from Pinged: no transition: both REJECT)
#   row 6: PingPong.hs:89-94 (minting purpose: no transition: both REJECT)
#!/usr/bin/env python3
"""Battery CU-146-plutus-apps-use-case-ping-pong (PARTIAL).

Oracle: pinned original plutus-use-cases/src/Plutus/Contracts/PingPong.hs
@ dbafa0f (fetched 8e4dc219... bytes). Stop accepts from any state
(PingPong.hs:90-91, final branch needs no continuation). Ping/Pong accept
with the S5 continuation-output preservation (OnChain.hs:134-139), dropped
by the artifact (no entry clause after the r29 restructure).

Rows 1-3 are honored accepts (the third Stop clause is table-faithful
to the source wildcard). Row 4 is the DISCLOSED narrowing: a Ping the
transition function accepts given a well-formed continuation at the
machine address.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-146-plutus-apps-use-case-ping-pong"
TAG = "cu146"
BATCH = "/Users/angerman/Projects/zw3rk/cabol/.controller/l94-count/r29/batches/7/rewrite-" + UNIT
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
PINGED = C.Constr(0, ())
PONGED = C.Constr(1, ())
STOPPED = C.Constr(2, ())
PING = C.Constr(0, ())
PONG = C.Constr(1, ())
STOP = C.Constr(2, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(datum_obj, redeemer, outputs=(), purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, bytes(28), 2_000_000)],
                     outputs=list(outputs))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


CONT = [C.tx_out(bytes.fromhex("cc" * 28), 2_000_000)]

cases = [
    ("stop from pinged (source ACCEPT)", ctx(PINGED, STOP), PINGED, STOP, "accept", "accept"),  # PingPong.hs:90-91
    ("stop from ponged (source ACCEPT)", ctx(PONGED, STOP), PONGED, STOP, "accept", "accept"),  # PingPong.hs:90-91
    ("stop from stopped (source ACCEPT wildcard)", ctx(STOPPED, STOP), STOPPED, STOP, "accept", "accept"),  # PingPong.hs:90-91
    ("ping from ponged w/ continuation (source ACCEPT; artifact REJECT: disclosed)", ctx(PONGED, PING, outputs=CONT), PONGED, PING, "accept", "reject"),  # PingPong.hs:93
    ("ping from pinged (source REJECT no-transition)", ctx(PINGED, PING), PINGED, PING, "reject", "reject"),  # PingPong.hs:94
    ("minting purpose stop (source REJECT)", ctx(PINGED, STOP, purpose=MINT), PINGED, STOP, "reject", "reject"),  # PingPong.hs:89-94
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
