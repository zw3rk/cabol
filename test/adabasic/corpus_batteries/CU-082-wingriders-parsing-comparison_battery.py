# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-082-wingriders-parsing-comparison
#   original: WingRiders/parsing-education @ 017b4c25a9ddf97cc21518fe96fd2b0b5b694a6f : aiken/validators/pool.ak
#   fetched blob sha: 0a211f1750488d8180491d684ed7d6f84942a18f (origin: github; bytes fetched at the pinned commit)
#   source sha256: a3e4fc3d8b311f7e2c9b32b34129bdbc9f762e7464425b4caddf3d327a5353dd (== SOURCE.md / .abas header)
# DEPLOYMENT: the source validator is parameterised over PoolConfig (lib/types.ak:6-15). The battery binds
# RewardPolicy = staking_rewards_policy_id (e1*28), EnforcedHash = enforced_script_output_datum_hash (d3*32) and
# Treasury = treasury_holder_script_hash (7a*28) through the --params sidecar, generated at runtime below.
# validity_policy_id reaches only the unused flt_shares quantity (utils.ak:28) and is not declared.
# LIBRARY: lib/utils.ak, lib/types.ak and lib/constants.ak at the same pinned commit (read for facts, cited by file).
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: pool.ak:27-28 KIND Option<PoolDatum>: Some(Constr 0 [request_hash, a_policy_id, a_asset_name, b_policy_id, b_asset_name]) (types.ak:23-36)
#   redeemer: pool.ak:29-30 KIND PoolRedeemer = Evolve Constr 0 [List<Int> request_indices] (types.ak:18-20)
#   request input datum (read from the request input, not fed as the datum): pool.ak:236 KIND RequestDatum = Constr 0 [beneficiary, owner_address, deadline, a_policy_id, a_asset_name, b_policy_id, b_asset_name, action] with RequestAction = Swap Constr 0 | AddLiquidity 1 | WithdrawLiquidity 2 | ExtractTreasury 3 | AddStakingRewards 4 (types.ak:57-89)
# WIRE-DATUM: Constr(tags=0;arity=5|4)|none @ pool.ak:27-28
# WIRE-REDEEMER: Constr(tags=0|1;arity=1|0) @ pool.ak:29-30
#   row 1: pool.ak:62-93
#   row 2: pool.ak:62-71
#   row 3: pool.ak:62-71
#   row 4: pool.ak:70-71
#   row 5: pool.ak:70-71
#   row 6: pool.ak:62-69
#   row 7: pool.ak:222-233
#   row 8: pool.ak:139-142
#   row 9: pool.ak:150-152
#   row 10: pool.ak:153-163
#   row 11: pool.ak:162
#   row 12: pool.ak:162
#   row 13: pool.ak:123-134
#   row 14: pool.ak:123-134
#   row 15: pool.ak:57-58
#   row 16: pool.ak:137
#   row 17: pool.ak:167
#   row 18: pool.ak:114-135
#   row 19: pool.ak:165-184
#   row 20: pool.ak:92
#   row 21: pool.ak:60
#   row 22: pool.ak:60
#   row 23: pool.ak:66
#   row 24: pool.ak:66
#   row 25: pool.ak:66
#   row 26: pool.ak:70-71
#   row 27: pool.ak:70-71
#   row 28: pool.ak:71
#   row 29: pool.ak:167
#   row 30: pool.ak:110-195
#   row 31: pool.ak:171
#   row 32: pool.ak:167
#   row 33: pool.ak:167
#   row 34: pool.ak:169
#   row 35: pool.ak:169
#   row 36: pool.ak:57-58
#   row 37: pool.ak:57-58
#   row 38: pool.ak:171
#   row 39: pool.ak:137
#   row 40: pool.ak:171
#   row 41: pool.ak:173
#   row 42: pool.ak:175
#   row 43: pool.ak:177
#   row 44: pool.ak:179
#   row 45: pool.ak:145
#   row 46: pool.ak:145
#   row 47: pool.ak:142
#   row 48: pool.ak:142
#   row 49: pool.ak:142
#   row 50: pool.ak:152
#   row 51: pool.ak:152
#   row 52: pool.ak:216
#   row 53: pool.ak:211
#   row 54: pool.ak:213
#   row 55: pool.ak:211
#   row 56: pool.ak:209-213
#   row 57: pool.ak:208-213
#   row 58: pool.ak:123
#   row 59: pool.ak:134
#   row 60: pool.ak:123
#   row 61: pool.ak:134
#   row 62: pool.ak:234
#   row 63: pool.ak:231
#   row 64: pool.ak:236
#   row 65: pool.ak:236
#   row 66: pool.ak:236
#   row 67: pool.ak:236
#   row 68: pool.ak:27
#   row 69: pool.ak:28
#   row 70: pool.ak:29
#   row 71: pool.ak:29-30
#   row 72: pool.ak:29-30
#   row 73: pool.ak:29-30
#   row 74: pool.ak:34-36
#!/usr/bin/env python3
"""Value battery CU-082 WingRiders parsing-comparison pool (adabasic).

Oracle: pinned original aiken/validators/pool.ak @ 017b4c25 (utils.ak,
types.ak and constants.ak read at the same pinned commit). The pool spend
validator settles 1+ request inputs named by redeemer indices
(Evolve { request_indices }, pool.ak:29-30, :62-69) against the outputs after
the first (:71), requiring per request the nine-conjunct gate (:165-184) with
the oil checks (utils.ak:36-63), no duplicated index (:60, :90) and at least
one request (:92). Every row verdict below is read off the source (cite per
row); none is read off the artifact. A hand-built TxInfo feeds the real
Plutus V3 ScriptContext encoding.
Dual-verdict rows: (name, data, datum, redeemer, orig, art); the harness
asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=19/19 rej=55/55 disclosed=0 rows=74.
"""
import hashlib
import json as _json
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-082-wingriders-parsing-comparison"
TAG = "cu082"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

# Deployment parameters (the sidecar).
REWARD = bytes.fromhex("e1" * 28)
ENFORCED = bytes.fromhex("d3" * 32)
TREASURY = bytes.fromhex("7a" * 28)

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu082.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"RewardPolicy": REWARD.hex(), "EnforcedHash": ENFORCED.hex(),
                "Treasury": TREASURY.hex()}, _f)

RQ = bytes.fromhex("55" * 28)       # request script hash held in the pool datum
POOLSH = bytes.fromhex("aa" * 28)   # the pool script address
B1, B2, B3 = bytes.fromhex("b1" * 28), bytes.fromhex("b2" * 28), bytes.fromhex("b3" * 28)
FOREIGN = bytes.fromhex("66" * 28)
DEAD = 2000000
OIL_IN, OIL_OUT = 4000000, 2000000
DH1 = bytes.fromhex("d1" * 32)
TX1, TX2, TX3 = bytes.fromhex("31" * 32), bytes.fromhex("32" * 32), bytes.fromhex("33" * 32)
OWN = bytes.fromhex("0a" * 32)
TXID = bytes.fromhex("ee" * 32)
CS = bytes.fromhex("c1" * 28)       # token B policy
CS2 = bytes.fromhex("c2" * 28)
TN = bytes.fromhex("a1" * 4)        # token B asset name


def ad(h, script=False, stake=None):
    return C.Constr(0, (C.Constr(1 if script else 0, (C.b(h),)), C.nothing() if stake is None else stake))


STAKE = C.just(C.Constr(0, (C.Constr(0, (C.b(bytes.fromhex("e5" * 28)),)),)))
NODATUM = C.Constr(0, ())


def hashd(h):
    return C.Constr(1, (C.b(h),))


def inl(d):
    return C.Constr(2, (d,))


def value(ada, extra=None):
    inner = {}
    for (pol, tok), qty in (extra or {}).items():
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(ada)),)))]
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def out(addr, lovelace, extra=None, datum=NODATUM):
    return C.Constr(0, (addr, value(lovelace, extra), datum, C.nothing()))


def txin(tx, idx, o):
    return C.Constr(0, (C.tx_out_ref(tx, idx), o))


def pooldatum(rh=RQ, apol=b"", aname=b"", bpol=CS, bname=TN):
    return C.Constr(0, (C.b(rh), C.b(apol), C.b(aname), C.b(bpol), C.b(bname)))


POOL = pooldatum()
SWAP = C.Constr(0, (C.Constr(0, ()), C.i(5)))
ADDL = C.Constr(1, (C.i(1),))
WDRL = C.Constr(2, (C.i(1), C.i(1)))
EXT = C.Constr(3, ())
ASR = C.Constr(4, ())


def req(benef=None, deadline=DEAD, apol=b"", aname=b"", bpol=CS, bname=TN, action=SWAP, owner=None):
    return C.Constr(0, (benef or ad(B1), owner or ad(B1), C.i(deadline), C.b(apol), C.b(aname),
                        C.b(bpol), C.b(bname), action))


def share_id(apol=b"", aname=b"", bpol=CS, bname=TN):
    """share_class_asset_name (utils.ak:155-171), computed here with hashlib."""
    h = lambda x: hashlib.sha3_256(x).digest()
    ac = lambda p, n: h(p) + h(n)
    return hashlib.sha3_256(ac(apol, aname) + ac(bpol, bname)).digest()


POOLIN = txin(OWN, 0, out(ad(POOLSH, True), 50000000, {(CS, TN): 1000}, datum=inl(POOL)))
POOLOUT = out(ad(POOLSH, True), 50000000, {(CS, TN): 1000}, datum=inl(POOL))


def reqin(txid=TX1, idx=0, d=None, lov=OIL_IN, extra=None, addr=None, datum=None):
    """A request input at the request script carrying the request datum."""
    return txin(txid, idx, out(addr or ad(RQ, True), lov, extra, datum=datum if datum is not None else inl(d or req())))


def comp(benef=None, lov=OIL_OUT, extra=None, datum=NODATUM):
    return out(benef or ad(B1), lov, extra, datum)


def evolve(*idxs):
    return C.Constr(0, (C.List(tuple(C.i(i) for i in idxs)),))


WIN = C.Constr(0, (C.bound(C.finite(1000), True), C.bound(C.finite(DEAD - 1), True)))
NEGINF = C.Constr(0, ())


def rng(lo, lo_closed, hi=None, hi_closed=True):
    return C.Constr(0, (C.bound(lo, lo_closed), C.bound(C.finite(hi) if hi is not None else C.pos_inf(), hi_closed)))


def ctx(inputs=None, outputs=None, red=None, validity=WIN, pool=POOL, info=None, datums=None):
    inputs = inputs if inputs is not None else [POOLIN, reqin()]
    outputs = outputs if outputs is not None else [POOLOUT, comp()]
    red = red if red is not None else R1
    tx = C.tx_info(inputs=inputs, outputs=outputs, validity=validity, tx_id=TXID,
                   datums=datums)
    si = C.spending_script_info(OWN, 0, pool) if info is None else info
    return C.script_context(tx, red, si)


R0, R1, R12, R21, R5, RM1, R0I, R121 = evolve(), evolve(1), evolve(1, 2), evolve(2, 1), evolve(5), evolve(-1), evolve(0), evolve(1, 1)
R1211 = evolve(1, 2, 1)
SID = share_id()
RW = {(REWARD, SID): 1}
EXTRA = {(CS2, TN): 7}


def two(r1=None, r2=None):
    return [POOLIN, reqin(TX1, 0, d=r1 or req(benef=ad(B1))), reqin(TX2, 1, d=r2 or req(benef=ad(B2)))]


def tok_pool(apol=CS2, aname=b""):
    return pooldatum(apol=apol, aname=aname)


NONADA_SID = share_id(apol=CS2)
ASSETS = lambda *kv: {k: v for k, v in kv}


A_R = lambda **k: reqin(d=req(**k))
RWI = {(REWARD, NONADA_SID): 1}
RW2 = {(REWARD, SID): 2}
RWX = {(REWARD, bytes.fromhex("ab" * 32)): 1}
RWP = {(CS2, SID): 1}
TOK = tok_pool()
BADREQ = lambda d: [POOLIN, reqin(d=d)]
D4 = bytes.fromhex("d4" * 32)
AB = bytes.fromhex("aa")
SCRIPT_B3 = ad(B3, True)
TWO = two()

cases = [
    # ---- accepts ----
    ("A1 single request, key beneficiary, swap", ctx(), POOL, R1, "accept", "accept"),  # pool.ak:62-93 the nine conjuncts of :165-184 all hold
    ("A2 two requests, indices [1,2]", ctx(inputs=TWO, outputs=[POOLOUT, comp(ad(B1)), comp(ad(B2))], red=R12), POOL, R12, "accept", "accept"),  # pool.ak:62-71 two requests zip with the outputs after the first
    ("A3 indices reversed [2,1], compensations in redeemer order", ctx(inputs=TWO, outputs=[POOLOUT, comp(ad(B2)), comp(ad(B1))], red=R21), POOL, R21, "accept", "accept"),  # pool.ak:62-71 zip by redeemer position
    ("A4 surplus outputs after the compensations are free", ctx(outputs=[POOLOUT, comp(), comp(ad(B3), 1)]), POOL, R1, "accept", "accept"),  # pool.ak:70-71 zip allows leftovers (utils.ak:88)
    ("A5 first output (the pool) is never inspected", ctx(outputs=[out(ad(B3), 1), comp()]), POOL, R1, "accept", "accept"),  # pool.ak:70-71 tail_list skips the first output
    ("A6 unreferenced extra input is ignored", ctx(inputs=[POOLIN, reqin(), txin(TX3, 2, out(ad(B3), 5000000))]), POOL, R1, "accept", "accept"),  # pool.ak:62-69 only indexed inputs are read
    ("A7 request datum by hash through the witness set", ctx(inputs=[POOLIN, reqin(datum=hashd(DH1))], datums=C.Map(((C.b(DH1), req()),))), POOL, R1, "accept", "accept"),  # pool.ak:222-233 DatumHash arm resolves through the witness datums
    ("A8 script beneficiary, enforced datum hash on the compensation", ctx(inputs=[POOLIN, A_R(benef=SCRIPT_B3)], outputs=[POOLOUT, comp(SCRIPT_B3, datum=hashd(ENFORCED))]), POOL, R1, "accept", "accept"),  # pool.ak:139-142 script beneficiary expects DatumHash(enforced)
    ("A9 ExtractTreasury to the treasury script", ctx(inputs=[POOLIN, A_R(benef=ad(TREASURY, True), action=EXT)], outputs=[POOLOUT, comp(ad(TREASURY, True), datum=hashd(ENFORCED))]), POOL, R1, "accept", "accept"),  # pool.ak:150-152 treasury script hash matches
    ("A10 AddStakingRewards, ADA pool, reward token returned", ctx(inputs=[POOLIN, reqin(d=req(action=ASR), extra=RW)], outputs=[POOLOUT, comp(extra=RW)]), POOL, R1, "accept", "accept"),  # pool.ak:153-163 authorized (:201-220)
    ("A11 AddLiquidity action passes", ctx(inputs=[POOLIN, A_R(action=ADDL)]), POOL, R1, "accept", "accept"),  # pool.ak:162 other actions are allowed
    ("A12 WithdrawLiquidity action passes", ctx(inputs=[POOLIN, A_R(action=WDRL)]), POOL, R1, "accept", "accept"),  # pool.ak:162 other actions are allowed
    ("A13 non-ADA pool, oil exact: input 4000000, compensation 2000000", ctx(pool=TOK, inputs=[POOLIN, A_R(apol=CS2)]), TOK, R1, "accept", "accept"),  # pool.ak:123-134 qty_ada_without_oil == 0 (utils.ak:50)
    ("A14 ADA pool, surplus lovelace on both sides", ctx(inputs=[POOLIN, reqin(lov=9000000)], outputs=[POOLOUT, comp(lov=5000000)]), POOL, R1, "accept", "accept"),  # pool.ak:123-134 qty_ada_without_oil >= 0 (utils.ak:48)
    ("A15 open upper bound at deadline-1 (closure ignored)", ctx(validity=C.Constr(0, (C.bound(C.finite(1000), False), C.bound(C.finite(DEAD - 1), False)))), POOL, R1, "accept", "accept"),  # pool.ak:57-58 raw Finite bounds, closure flags unread
    ("A16 request input address with a stake part", ctx(inputs=[POOLIN, reqin(addr=ad(RQ, True, STAKE))]), POOL, R1, "accept", "accept"),  # pool.ak:137 payment credential only
    ("A17 beneficiary with a stake part, compensation at the same address", ctx(inputs=[POOLIN, A_R(benef=ad(B1, False, STAKE))], outputs=[POOLOUT, comp(ad(B1, False, STAKE))]), POOL, R1, "accept", "accept"),  # pool.ak:167 whole Address equality
    ("A18 unrelated tokens in request and compensation values", ctx(inputs=[POOLIN, reqin(extra=EXTRA)], outputs=[POOLOUT, comp(extra=EXTRA)]), POOL, R1, "accept", "accept"),  # pool.ak:114-135 flat_assets_from_value ignores other tokens (utils.ak:14)
    ("A19 owner address is not constrained (script owner)", ctx(inputs=[POOLIN, A_R(owner=SCRIPT_B3)]), POOL, R1, "accept", "accept"),  # pool.ak:165-184 owner_address is unread
    # ---- rejects: the index / pairing shell ----
    ("B1 empty request_indices", ctx(red=R0), POOL, R0, "reject", "reject"),  # pool.ak:92 at least one processed request
    ("B2 duplicated index [1,1]", ctx(outputs=[POOLOUT, comp(), comp()], red=R121), POOL, R121, "reject", "reject"),  # pool.ak:60 contains_duplicate (utils.ak:119-133)
    ("B3 non-adjacent duplicate [1,2,1]", ctx(inputs=TWO, outputs=[POOLOUT, comp(ad(B1)), comp(ad(B2)), comp(ad(B1))], red=R1211), POOL, R1211, "reject", "reject"),  # pool.ak:60 contains_duplicate sees every earlier index
    ("B4 out-of-range index 5", ctx(red=R5), POOL, R5, "reject", "reject"),  # pool.ak:66 expect Some(input) = list.at
    ("B5 negative index -1", ctx(red=RM1), POOL, RM1, "reject", "reject"),  # pool.ak:66 list.at of a negative index is None
    ("B6 index 0 names the pool input itself", ctx(red=R0I), POOL, R0I, "reject", "reject"),  # pool.ak:66 the pool input is not at the request script (:171)
    ("B7 no compensation output at all (only the pool output)", ctx(outputs=[POOLOUT]), POOL, R1, "reject", "reject"),  # pool.ak:70-71 zip fails short (utils.ak:86)
    ("B8 two requests, one compensation", ctx(inputs=TWO, outputs=[POOLOUT, comp(ad(B1))], red=R12), POOL, R12, "reject", "reject"),  # pool.ak:70-71 zip fails short (utils.ak:86)
    ("B9 no outputs at all", ctx(outputs=[]), POOL, R1, "reject", "reject"),  # pool.ak:71 tail_list of the empty list
    ("B10 indices [2,1] but compensations in input order", ctx(inputs=TWO, outputs=[POOLOUT, comp(ad(B1)), comp(ad(B2))], red=R21), POOL, R21, "reject", "reject"),  # pool.ak:167 pairing by redeemer position
    ("B11 second request invalid, first valid", ctx(inputs=TWO, outputs=[POOLOUT, comp(ad(B1)), comp(ad(B3))], red=R12), POOL, R12, "reject", "reject"),  # pool.ak:110-195 every request must pass
    ("B12 second request input at a foreign script", ctx(inputs=[POOLIN, reqin(TX1, 0, d=req(benef=ad(B1))), reqin(TX2, 1, d=req(benef=ad(B2)), addr=ad(FOREIGN, True))], outputs=[POOLOUT, comp(ad(B1)), comp(ad(B2))], red=R12), POOL, R12, "reject", "reject"),  # pool.ak:171 foreign request script
    # ---- rejects: the nine conjuncts ----
    ("C1 compensation to another key", ctx(outputs=[POOLOUT, comp(ad(B3))]), POOL, R1, "reject", "reject"),  # pool.ak:167 output address must be the beneficiary
    ("C2 compensation to the beneficiary key with another stake part", ctx(outputs=[POOLOUT, comp(ad(B1, False, STAKE))]), POOL, R1, "reject", "reject"),  # pool.ak:167 whole Address equality
    ("C3 deadline equals the validity end", ctx(inputs=[POOLIN, A_R(deadline=DEAD - 1)]), POOL, R1, "reject", "reject"),  # pool.ak:169 strict <
    ("C4 deadline before the validity end", ctx(inputs=[POOLIN, A_R(deadline=DEAD - 2)]), POOL, R1, "reject", "reject"),  # pool.ak:169 deadline in the past
    ("C5 no finite upper validity bound", ctx(validity=rng(C.finite(1000), True)), POOL, R1, "reject", "reject"),  # pool.ak:57-58 finite_tx_validity_range_timestamps fails (utils.ak:143-146)
    ("C6 no finite lower validity bound", ctx(validity=rng(NEGINF, True, DEAD - 1, True)), POOL, R1, "reject", "reject"),  # pool.ak:57-58 both bounds forced (utils.ak:138-141)
    ("C7 request input at a foreign script hash", ctx(inputs=[POOLIN, reqin(addr=ad(FOREIGN, True))]), POOL, R1, "reject", "reject"),  # pool.ak:171 actual_validator_hash == request_hash
    ("C8 request input at a key credential", ctx(inputs=[POOLIN, reqin(addr=ad(B3))]), POOL, R1, "reject", "reject"),  # pool.ak:137 expect Script(hash) (utils.ak:66)
    ("C9 pool datum names another request hash", ctx(pool=pooldatum(rh=FOREIGN)), pooldatum(rh=FOREIGN), R1, "reject", "reject"),  # pool.ak:171 request_hash differs
    ("C10 request a_policy_id differs", ctx(inputs=[POOLIN, A_R(apol=CS2)]), POOL, R1, "reject", "reject"),  # pool.ak:173 request A policy
    ("C11 request a_asset_name differs", ctx(inputs=[POOLIN, A_R(aname=b"aa")]), POOL, R1, "reject", "reject"),  # pool.ak:175 request A asset name
    ("C12 request b_policy_id differs", ctx(inputs=[POOLIN, A_R(bpol=CS2)]), POOL, R1, "reject", "reject"),  # pool.ak:177 request B policy
    ("C13 request b_asset_name differs", ctx(inputs=[POOLIN, A_R(bname=b"ee")]), POOL, R1, "reject", "reject"),  # pool.ak:179 request B asset name
    ("C14 key beneficiary, inline datum on the compensation", ctx(outputs=[POOLOUT, comp(datum=inl(C.i(1)))]), POOL, R1, "reject", "reject"),  # pool.ak:145 key beneficiary expects NoDatum (:181)
    ("C15 key beneficiary, datum hash on the compensation", ctx(outputs=[POOLOUT, comp(datum=hashd(ENFORCED))]), POOL, R1, "reject", "reject"),  # pool.ak:145 key beneficiary expects NoDatum (:181)
    ("C16 script beneficiary, no datum on the compensation", ctx(inputs=[POOLIN, A_R(benef=SCRIPT_B3)], outputs=[POOLOUT, comp(SCRIPT_B3)]), POOL, R1, "reject", "reject"),  # pool.ak:142 script beneficiary expects the enforced datum hash (:181)
    ("C17 script beneficiary, another datum hash", ctx(inputs=[POOLIN, A_R(benef=SCRIPT_B3)], outputs=[POOLOUT, comp(SCRIPT_B3, datum=hashd(D4))]), POOL, R1, "reject", "reject"),  # pool.ak:142 script beneficiary expects the enforced datum hash (:181)
    ("C18 script beneficiary, inline datum on the compensation", ctx(inputs=[POOLIN, A_R(benef=SCRIPT_B3)], outputs=[POOLOUT, comp(SCRIPT_B3, datum=inl(C.i(1)))]), POOL, R1, "reject", "reject"),  # pool.ak:142 script beneficiary expects the enforced datum hash (:181)
    ("C19 ExtractTreasury with a key beneficiary", ctx(inputs=[POOLIN, A_R(action=EXT)]), POOL, R1, "reject", "reject"),  # pool.ak:152 script_hash_from_address fails on a key credential (utils.ak:66)
    ("C20 ExtractTreasury to a foreign script", ctx(inputs=[POOLIN, A_R(benef=SCRIPT_B3, action=EXT)], outputs=[POOLOUT, comp(SCRIPT_B3, datum=hashd(ENFORCED))]), POOL, R1, "reject", "reject"),  # pool.ak:152 beneficiary is not the treasury script
    ("C21 AddStakingRewards on a non-ADA pool", ctx(pool=TOK, inputs=[POOLIN, reqin(d=req(apol=CS2, action=ASR), extra=RWI)], outputs=[POOLOUT, comp(extra=RWI)]), TOK, R1, "reject", "reject"),  # pool.ak:216 ada_policy_id == a_policy_id
    ("C22 AddStakingRewards, request lacks the reward token", ctx(inputs=[POOLIN, A_R(action=ASR)], outputs=[POOLOUT, comp(extra=RW)]), POOL, R1, "reject", "reject"),  # pool.ak:210-211 has_reward_token
    ("C23 AddStakingRewards, compensation lacks the reward token", ctx(inputs=[POOLIN, reqin(d=req(action=ASR), extra=RW)]), POOL, R1, "reject", "reject"),  # pool.ak:212-213 did_return_reward_token
    ("C24 AddStakingRewards, request carries two reward tokens", ctx(inputs=[POOLIN, reqin(d=req(action=ASR), extra=RW2)], outputs=[POOLOUT, comp(extra=RW)]), POOL, R1, "reject", "reject"),  # pool.ak:211 quantity == 1
    ("C25 AddStakingRewards, reward token of another pool id", ctx(inputs=[POOLIN, reqin(d=req(action=ASR), extra=RWX)], outputs=[POOLOUT, comp(extra=RWX)]), POOL, R1, "reject", "reject"),  # pool.ak:209-213 the token name is the pool share class
    ("C26 AddStakingRewards, reward token under another policy", ctx(inputs=[POOLIN, reqin(d=req(action=ASR), extra=RWP)], outputs=[POOLOUT, comp(extra=RWP)]), POOL, R1, "reject", "reject"),  # pool.ak:208-213 the policy is staking_rewards_policy_id
    # ---- rejects: oil ----
    ("D1 ADA pool, request input short of the 4000000 oil", ctx(inputs=[POOLIN, reqin(lov=OIL_IN - 1)]), POOL, R1, "reject", "reject"),  # pool.ak:123 request_oil_ada + agent_fee_ada (utils.ak:48)
    ("D2 ADA pool, compensation short of the 2000000 oil", ctx(outputs=[POOLOUT, comp(lov=OIL_OUT - 1)]), POOL, R1, "reject", "reject"),  # pool.ak:134 request_oil_ada (utils.ak:48)
    ("D3 non-ADA pool, request input above the exact oil", ctx(pool=TOK, inputs=[POOLIN, reqin(d=req(apol=CS2), lov=OIL_IN + 1)]), TOK, R1, "reject", "reject"),  # pool.ak:123 non-ADA oil must be exact (utils.ak:50)
    ("D4 non-ADA pool, compensation above the exact oil", ctx(pool=TOK, inputs=[POOLIN, A_R(apol=CS2)], outputs=[POOLOUT, comp(lov=OIL_OUT + 1)]), TOK, R1, "reject", "reject"),  # pool.ak:134 non-ADA oil must be exact (utils.ak:50)
    # ---- rejects: request datum resolution ----
    ("E1 request input without a datum", ctx(inputs=[POOLIN, reqin(datum=NODATUM)]), POOL, R1, "reject", "reject"),  # pool.ak:234 NoDatum -> fail
    ("E2 datum hash with no witness datum", ctx(inputs=[POOLIN, reqin(datum=hashd(DH1))]), POOL, R1, "reject", "reject"),  # pool.ak:231 expect Some(d) = dict.get(datums, hash)
    ("E3 request datum with seven fields", ctx(inputs=BADREQ(C.Constr(0, (ad(B1), ad(B1), C.i(DEAD), C.b(b""), C.b(b""), C.b(CS), C.b(TN))))), POOL, R1, "reject", "reject"),  # pool.ak:236 expect RequestDatum is a strict cast
    ("E4 request action tag 5", ctx(inputs=[POOLIN, A_R(action=C.Constr(5, ()))]), POOL, R1, "reject", "reject"),  # pool.ak:236 RequestAction has tags 0..4 (types.ak:57-68)
    ("E5 swap direction tag 2", ctx(inputs=[POOLIN, A_R(action=C.Constr(0, (C.Constr(2, ()), C.i(5))))]), POOL, R1, "reject", "reject"),  # pool.ak:236 SwapDirection has tags 0..1 (types.ak:50-55)
    ("E6 request deadline is bytes", ctx(inputs=BADREQ(C.Constr(0, (ad(B1), ad(B1), C.b(AB), C.b(b""), C.b(b""), C.b(CS), C.b(TN), SWAP)))), POOL, R1, "reject", "reject"),  # pool.ak:236 deadline is an Int
    # ---- rejects: entry (datum, redeemer, purpose) ----
    ("F1 pool datum absent", ctx(pool=None), None, R1, "reject", "reject"),  # pool.ak:27 expect Some(datum_some) = datum
    ("F2 pool datum with four fields", ctx(pool=C.Constr(0, (C.b(RQ), C.b(b""), C.b(b""), C.b(CS)))), C.Constr(0, (C.b(RQ), C.b(b""), C.b(b""), C.b(CS))), R1, "reject", "reject"),  # pool.ak:28 expect PoolDatum is a strict cast (types.ak:23-36)
    ("F3 redeemer constructor 1", ctx(red=C.Constr(1, (C.List((C.i(1),)),))), POOL, C.Constr(1, (C.List((C.i(1),)),)), "reject", "reject"),  # pool.ak:29 PoolRedeemer has the single constructor Evolve (types.ak:18-20)
    ("F4 redeemer payload is an integer", ctx(red=C.Constr(0, (C.i(1),))), POOL, C.Constr(0, (C.i(1),)), "reject", "reject"),  # pool.ak:29-30 request_indices is a List<Int>
    ("F5 redeemer list holds a bytestring", ctx(red=C.Constr(0, (C.List((C.b(AB),)),))), POOL, C.Constr(0, (C.List((C.b(AB),)),)), "reject", "reject"),  # pool.ak:29-30 List<Int> elements are integers
    ("F6 redeemer without the indices field", ctx(red=C.Constr(0, ())), POOL, C.Constr(0, ()), "reject", "reject"),  # pool.ak:29-30 Evolve carries request_indices
    ("F7 minting purpose", ctx(info=C.minting_script_info(CS)), None, R1, "reject", "reject"),  # pool.ak:34-36 else(_) fail
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
