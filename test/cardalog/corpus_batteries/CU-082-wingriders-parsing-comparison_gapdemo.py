# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-082-wingriders-parsing-comparison
#   original: WingRiders/parsing-education @ 017b4c25a9ddf97cc21518fe96fd2b0b5b694a6f : aiken/validators/pool.ak
#   fetched blob sha: 0a211f1750488d8180491d684ed7d6f84942a18f (origin: github; bytes fetched at the pinned commit)
#   source sha256: a3e4fc3d8b311f7e2c9b32b34129bdbc9f762e7464425b4caddf3d327a5353dd (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none carried (every source parameter - validity_policy_id,
# staking_rewards_policy_id, enforced_script_output_datum_hash and
# treasury_holder_script_hash over PoolConfig (types.ak:5-15) - feeds only
# gapped checks, so none relocates to a datum and no hash is fabricated).
# NO SOURCE COPY: the repo artifact already checks and compiles (default and
# -O1) to a reject-all validator (CLG-17(b): entry pool_evolve/1 carries no
# entry clauses, only the Evolve tag fact). There is nothing to rewrite
# with: no input/output scan, no request-datum resolution, no value algebra,
# no address/credential reads and no upper-bound validity read are attested
# on the locked surface.
# WIRE SHAPE (verified row-by-row against the fetched original pool.ak):
# ENCODER (original type definitions fixing tag/arity/field order @ types.ak:5-36):
#   datum: PoolDatum { request_hash, a_policy_id, a_asset_name, b_policy_id,
#     b_asset_name } = Constr 0 [hash, policy, name, policy, name]
#     (pool.ak:28; PoolDatum contract types.ak:22-36)
#   redeemer: PoolRedeemer Evolve { request_indices: List<Int> } =
#     Constr 0 [indices] (pool.ak:29-30; sole-constructor tag 0 types.ak:17-20)
#   validator core: accept iff the Evolve indices select request inputs
#   (pool.ak:62-69) paired with compensation outputs (pool.ak:70-71) whose
#   request datums resolve (pool.ak:113,222-238) and whose nine-conjunct
#   gate holds (pool.ak:165-184) with no duplicated index (pool.ak:60,89-90)
#   and at least one processed request (pool.ak:92); any other shape fails
#   (pool.ak:27-28,34-36)
# WIRE-DATUM: Constr(tags=0;arity=5) @ types.ak:22-36
# WIRE-REDEEMER: Constr(tags=0;arity=1) @ types.ak:17-20
#   row 1: pool.ak:30,62-71,165-184 (valid single-request evolve: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 2: pool.ak:60,88-93 (valid two-request evolve, no duplicates: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 3: pool.ak:60,89-90 (duplicated request index: both REJECT)
#   row 4: pool.ak:62-69 (out-of-range request index: both REJECT)
#   row 5: pool.ak:222-238 (request input without datum: both REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-082-wingriders-parsing-comparison (RECORDED GAP).

Oracle: pinned original aiken/validators/pool.ak @ 017b4c25 (fetched
a3e4fc3d... bytes, blob 0a211f17...). The pool.spend validator evolves a
pool with 1+ agent-bundled request inputs: Evolve { request_indices }
(pool.ak:30) selects request inputs (pool.ak:62-69) paired with
compensation outputs (pool.ak:70-71); each pair resolves its request datum
(pool.ak:113,222-238) and must pass the nine-conjunct gate
(pool.ak:165-184) with no duplicated index (pool.ak:60,89-90) and at least
one processed request (pool.ak:92). Rows 1-2 are source-conditional
accepts on the exported spending policy (a compensated,
deadline-respecting, hash-anchored request batch). The artifact rejects
both (CLG-17(b): no entry clauses, tag fact only). Rows 3-5 are matched
rejects (duplicated index, out-of-range index, missing request datum).

No rewrite with existing features exists (no input/output scan, no
request-datum resolution, no value algebra, no address/credential reads,
no upper-bound validity read). Dual-verdict rows (lane 99 r30 B6): (name,
data, datum, redeemer, orig, art).
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-082-wingriders-parsing-comparison"
TAG = "cu082"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
REQ_HASH = bytes([9]) * 28
A_POL = bytes([1]) * 28
B_POL = bytes([2]) * 28
A_NAME = b"tokenA"
B_NAME = b"tokenB"
BEN = bytes([4]) * 28
POOL_PKH = bytes([7]) * 28


def DATUM():
    # PoolDatum { request_hash, a_policy_id, a_asset_name, b_policy_id,
    # b_asset_name } (pool.ak:28; contract types.ak:22-36).
    return C.Constr(0, (C.b(REQ_HASH), C.b(A_POL), C.b(A_NAME),
                        C.b(B_POL), C.b(B_NAME)))


def EV(*indices):
    # Evolve { request_indices } (pool.ak:29-30; types.ak:17-20).
    return C.Constr(0, (C.List(tuple(C.i(n) for n in indices)),))


def BEN_ADDR_OUT():
    # Pubkey-beneficiary compensation: output address == beneficiary with
    # NoDatum, the pubkey arm of expected_out_datum_hash (pool.ak:139-146).
    return C.tx_out(BEN, 2_000_000)


def ctx(red, datum, inputs, outputs, validity=None):
    info = C.tx_info(inputs=inputs, outputs=outputs,
                     validity=validity or C.interval_half_open(1000),
                     tx_id=TXID)
    return C.script_context(info, red,
                            C.spending_script_info(TXID, 0, datum))


POOL_IN = C.tx_in(TXID, 0, POOL_PKH, 10_000_000)
REQ_IN = C.tx_in(TXID, 1, REQ_HASH, 5_000_000)
REQ_IN2 = C.tx_in(TXID, 2, REQ_HASH, 5_000_000)
POOL_OUT = C.tx_out(POOL_PKH, 8_000_000)

cases = [
    ("valid single-request evolve (source ACCEPT; artifact REJECT: the recorded gap)", ctx(EV(1), DATUM(), [POOL_IN, REQ_IN], [POOL_OUT, BEN_ADDR_OUT()]), DATUM(), EV(1), "accept", "reject"),  # pool.ak:30,62-71,165-184
    ("valid two-request evolve no duplicates (source ACCEPT; artifact REJECT: the recorded gap)", ctx(EV(1, 2), DATUM(), [POOL_IN, REQ_IN, REQ_IN2], [POOL_OUT, BEN_ADDR_OUT(), BEN_ADDR_OUT()]), DATUM(), EV(1, 2), "accept", "reject"),  # pool.ak:60,88-93
    ("duplicated request index (source REJECT; artifact REJECT)", ctx(EV(1, 1), DATUM(), [POOL_IN, REQ_IN], [POOL_OUT, BEN_ADDR_OUT()]), DATUM(), EV(1, 1), "reject", "reject"),  # pool.ak:60,89-90
    ("out-of-range request index (source REJECT; artifact REJECT)", ctx(EV(7), DATUM(), [POOL_IN, REQ_IN], [POOL_OUT, BEN_ADDR_OUT()]), DATUM(), EV(7), "reject", "reject"),  # pool.ak:62-69
    ("request input without datum (source REJECT; artifact REJECT)", ctx(EV(1), DATUM(), [POOL_IN, REQ_IN], [POOL_OUT, BEN_ADDR_OUT()]), DATUM(), EV(1), "reject", "reject"),  # pool.ak:222-238
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
