# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-082-wingriders-parsing-comparison):
#   unit: CU-082-wingriders-parsing-comparison
#   original: WingRiders/parsing-education @ 017b4c25a9ddf97cc21518fe96fd2b0b5b694a6f : aiken/validators/pool.ak
#   fetched blob sha: 0a211f1750488d8180491d684ed7d6f84942a18f (origin: github; bytes fetched at the pinned commit)
#   source sha256: a3e4fc3d8b311f7e2c9b32b34129bdbc9f762e7464425b4caddf3d327a5353dd (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3d-3 pass 3): the source validator is parameterised over
# PoolConfig (lib/types.ak:11-20). `:- param(staking_rewards_policy, bytes)`,
# `:- param(enforced_datum_hash, bytes)` and `:- param(treasury_holder, bytes)`
# are bound from this sidecar in declaration order (SUB-PARAM-1); the battery
# instantiates staking_rewards_policy_id = e1*28, enforced_script_output_datum_hash
# = d3*32 and treasury_holder_script_hash = 7a*28
# (CU-082-wingriders-parsing-comparison.params.json, sha256 bound by the checker).
# validity_policy_id (the share currency symbol) reaches only the unused
# flt_shares quantity (lib/utils.ak:137), so it is not declared.
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3 pass 3): PoolDatum and
# PoolRedeemer as `:- data` types, RequestDatum decoded strictly from the request
# input (inline or by witness hash), the index/zip shell as count_all folds over
# list_elem/3, the nine-conjunct gate and the oil checks as plain Horn clauses.
# WIRE SHAPE (verified row-by-row against the fetched original pool.ak):
# ENCODER (original type definitions fixing tag/arity/field order, lib/types.ak:23-41):
#   datum: PoolDatum { request_hash, a_policy_id, a_asset_name, b_policy_id,
#     b_asset_name } = Constr 0 [B, B, B, B, B] (pool.ak:28)
#   redeemer: PoolRedeemer Evolve { request_indices: List<Int> } = Constr 0 [List [I ..]] (pool.ak:29-30)
#   request input datum (read from the input, not fed as the datum): RequestDatum
#     = Constr 0 [beneficiary, owner, deadline, a_pol, a_name, b_pol, b_name, action]
#     with RequestAction = Swap Constr 0 | AddLiquidity 1 | WithdrawLiquidity 2 |
#     ExtractTreasury 3 | AddStakingRewards 4 (lib/types.ak:55-94, pool.ak:236)
#   (a four-field datum, an absent datum, a Constr 1 redeemer and an empty-field
#   redeemer ride the negative rows)
# WIRE-DATUM: Constr(tags=0;arity=5) @ pool.ak:27-28 | Constr:0:4 (row 69 four-field datum) @ pool.ak:28 | none (row 68 absent datum) @ pool.ak:27
# WIRE-REDEEMER: Constr(tags=0;arity=1) @ pool.ak:29-30 | Constr:1:1 (row 70 other constructor) @ pool.ak:29 | Constr:0:0 (row 73 no indices field) @ pool.ak:29-30
#   row 1: pool.ak:62-93,165-184 (A1 single request, key beneficiary, swap: both ACCEPT)
#   row 2: pool.ak:62-71,110-111 (A2 two requests, indices [1,2]: both ACCEPT)
#   row 3: pool.ak:62-71 zip by redeemer position (A3 indices reversed [2,1], compensations in redeemer order: both ACCEPT)
#   row 4: pool.ak:70-71 leftovers allowed (A4 surplus outputs after the compensations are free: both ACCEPT)
#   row 5: pool.ak:70-71 first output skipped (A5 first output (the pool) is never inspected: both ACCEPT)
#   row 6: pool.ak:62-69 only indexed inputs (A6 unreferenced extra input is ignored: both ACCEPT)
#   row 7: pool.ak:222-233 DatumHash arm (A7 request datum by hash through the witness set: both ACCEPT)
#   row 8: pool.ak:139-142,181 (A8 script beneficiary, enforced datum hash on the compensation: both ACCEPT)
#   row 9: pool.ak:150-152 (A9 ExtractTreasury to the treasury script: both ACCEPT)
#   row 10: pool.ak:153-163,201-220 (A10 AddStakingRewards, ADA pool, reward token returned: both ACCEPT)
#   row 11: pool.ak:162 other actions allowed (A11 AddLiquidity action passes: both ACCEPT)
#   row 12: pool.ak:162 other actions allowed (A12 WithdrawLiquidity action passes: both ACCEPT)
#   row 13: pool.ak+utils.ak:150-165 qty_ada_without_oil == 0 (A13 non-ADA pool, oil exact: input 4000000, compensation 2000000: both ACCEPT)
#   row 14: utils.ak:154-157 qty_ada_without_oil >= 0 | pool.ak:123,134 (A14 ADA pool, surplus lovelace on both sides: both ACCEPT)
#   row 15: pool.ak:57-58 raw Finite bounds (A15 open upper bound at deadline-1 (closure ignored): both ACCEPT)
#   row 16: pool.ak:137 payment credential only (A16 request input address with a stake part: both ACCEPT)
#   row 17: pool.ak:167 Address equality (A17 beneficiary with a stake part, compensation at the same address: both ACCEPT)
#   row 18: utils.ak:120-122 ignores other tokens (A18 unrelated tokens in request and compensation values: both ACCEPT)
#   row 19: pool.ak:165-184 owner unread (A19 owner address is not constrained (script owner): both ACCEPT)
#   row 20: pool.ak:92 (B1 empty request_indices: both REJECT)
#   row 21: pool.ak:60,90 (B2 duplicated index [1,1]: both REJECT)
#   row 22: pool.ak:60,90 utils.ak:227-241 (B3 non-adjacent duplicate [1,2,1]: both REJECT)
#   row 23: pool.ak:66 (B4 out-of-range index 5: both REJECT)
#   row 24: pool.ak:66 list.at (B5 negative index -1: both REJECT)
#   row 25: pool.ak:66,171 (B6 index 0 names the pool input itself: both REJECT)
#   row 26: pool.ak:70-71 zip fails short utils.ak:194 (B7 no compensation output at all (only the pool output): both REJECT)
#   row 27: pool.ak:70-71 zip fails short (B8 two requests, one compensation: both REJECT)
#   row 28: pool.ak:71 tail_list of empty (B9 no outputs at all: both REJECT)
#   row 29: pool.ak:167 pairing by redeemer position (B10 indices [2,1] but compensations in input order: both REJECT)
#   row 30: pool.ak:110-195 every request must pass (B11 second request invalid, first valid: both REJECT)
#   row 31: pool.ak:171 (B12 second request input at a foreign script: both REJECT)
#   row 32: pool.ak:167 (C1 compensation to another key: both REJECT)
#   row 33: pool.ak:167 Address equality (C2 compensation to the beneficiary key with another stake part: both REJECT)
#   row 34: pool.ak:169 strict < (C3 deadline equals the validity end: both REJECT)
#   row 35: pool.ak:169 (C4 deadline before the validity end: both REJECT)
#   row 36: pool.ak:57-58 utils.ak:250-253 (C5 no finite upper validity bound: both REJECT)
#   row 37: pool.ak:57-58 utils.ak:246-249 both bounds forced (C6 no finite lower validity bound: both REJECT)
#   row 38: pool.ak:171 (C7 request input at a foreign script hash: both REJECT)
#   row 39: pool.ak:137 utils.ak:173-176 expect Script (C8 request input at a key credential: both REJECT)
#   row 40: pool.ak:171 (C9 pool datum names another request hash: both REJECT)
#   row 41: pool.ak:173 (C10 request a_policy_id differs: both REJECT)
#   row 42: pool.ak:175 (C11 request a_asset_name differs: both REJECT)
#   row 43: pool.ak:177 (C12 request b_policy_id differs: both REJECT)
#   row 44: pool.ak:179 (C13 request b_asset_name differs: both REJECT)
#   row 45: pool.ak:145,181 (C14 key beneficiary, inline datum on the compensation: both REJECT)
#   row 46: pool.ak:145,181 (C15 key beneficiary, datum hash on the compensation: both REJECT)
#   row 47: pool.ak:142,181 (C16 script beneficiary, no datum on the compensation: both REJECT)
#   row 48: pool.ak:142,181 (C17 script beneficiary, another datum hash: both REJECT)
#   row 49: pool.ak:142,181 (C18 script beneficiary, inline datum on the compensation: both REJECT)
#   row 50: pool.ak:152 utils.ak:173-176 (C19 ExtractTreasury with a key beneficiary: both REJECT)
#   row 51: pool.ak:152 (C20 ExtractTreasury to a foreign script: both REJECT)
#   row 52: pool.ak:216 (C21 AddStakingRewards on a non-ADA pool: both REJECT)
#   row 53: pool.ak:211 (C22 AddStakingRewards, request lacks the reward token: both REJECT)
#   row 54: pool.ak:213 (C23 AddStakingRewards, compensation lacks the reward token: both REJECT)
#   row 55: pool.ak:211 == 1 (C24 AddStakingRewards, request carries two reward tokens: both REJECT)
#   row 56: pool.ak:209-213 (C25 AddStakingRewards, reward token of another pool id: both REJECT)
#   row 57: pool.ak:208-213 (C26 AddStakingRewards, reward token under another policy: both REJECT)
#   row 58: pool.ak:123 utils.ak:152-157 (D1 ADA pool, request input short of the 4000000 oil: both REJECT)
#   row 59: pool.ak:134 utils.ak:152-157 (D2 ADA pool, compensation short of the 2000000 oil: both REJECT)
#   row 60: pool.ak:123 utils.ak:158 (D3 non-ADA pool, request input above the exact oil: both REJECT)
#   row 61: pool.ak:134 utils.ak:158 (D4 non-ADA pool, compensation above the exact oil: both REJECT)
#   row 62: pool.ak:234 (E1 request input without a datum: both REJECT)
#   row 63: pool.ak:231 (E2 datum hash with no witness datum: both REJECT)
#   row 64: pool.ak:236 (E3 request datum with seven fields: both REJECT)
#   row 65: pool.ak:236 types.ak:62-73 (E4 request action tag 5: both REJECT)
#   row 66: pool.ak:236 types.ak:55-60 (E5 swap direction tag 2: both REJECT)
#   row 67: pool.ak:236 (E6 request deadline is bytes: both REJECT)
#   row 68: pool.ak:27 (F1 pool datum absent: both REJECT)
#   row 69: pool.ak:28 types.ak:28-41 (F2 pool datum with four fields: both REJECT)
#   row 70: pool.ak:29 types.ak:23-25 (F3 redeemer constructor 1: both REJECT)
#   row 71: pool.ak:29-30 (F4 redeemer payload is an integer: both REJECT)
#   row 72: pool.ak:29-30 List<Int> (F5 redeemer list holds a bytestring: both REJECT)
#   row 73: pool.ak:29-30 (F6 redeemer without the indices field: both REJECT)
#   row 74: pool.ak:34-36 else fail (F7 minting purpose: both REJECT)
"""Battery CU-082-wingriders-parsing-comparison (FAITHFUL).

Oracle: pinned original aiken/validators/pool.ak @ 017b4c25 (utils.ak,
types.ak and constants.ak read at the same pinned commit). The pool spend
validator settles 1+ request inputs named by redeemer indices
(Evolve { request_indices }, pool.ak:29-30, :62-69) against the outputs after
the first (:71), requiring per request the nine-conjunct gate (:165-184) with
the oil checks (utils.ak:144-171), no duplicated index (:60, :90) and at
least one request (:92). Every row verdict below is read off the source (cite
per row); none is read off the artifact. A hand-built TxInfo feeds the real
Plutus V3 ScriptContext encoding.
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-082-wingriders-parsing-comparison"
TAG = "cu082"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(HERE, UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "pool.ak"

# Deployment parameters (the sidecar): staking_rewards_policy_id,
# enforced_script_output_datum_hash, treasury_holder_script_hash.
REWARD = "e1" * 28
ENFORCED = "d3" * 32
TREASURY = "7a" * 28

RQ = "55" * 28          # request script hash held in the pool datum
POOLSH = "aa" * 28      # the pool script address
B1, B2, B3 = "b1" * 28, "b2" * 28, "b3" * 28
DEAD = 2000000
OIL_IN, OIL_OUT = 4000000, 2000000
DH1, DH2 = "d1" * 32, "d2" * 32
TX1, TX2, TX3 = "31" * 32, "32" * 32, "33" * 32
CS2 = "c2" * 28


def ad(h, script=False, stake=None):
    cred = ("Constr 1 [B #%s]" if script else "Constr 0 [B #%s]") % h
    return "Constr 0 [%s, %s]" % (cred, stake or "Constr 1 []")


STAKE = "Constr 0 [Constr 0 [Constr 0 [B #%s]]]" % ("e5" * 28)
NODATUM = "Constr 0 []"


def hashd(h):
    return "Constr 1 [B #%s]" % h


def inl(d):
    return "Constr 2 [%s]" % d


def out(addr, lovelace, extra=None, datum=NODATUM):
    v = {("", ""): lovelace}
    v.update(extra or {})
    return "Constr 0 [%s, %s, %s, Constr 1 []]" % (addr, value(v), datum)


def pooldatum(rh=RQ, apol="", aname="", bpol=CS, bname=TN):
    return "Constr 0 [B #%s, B #%s, B #%s, B #%s, B #%s]" % (rh, apol, aname, bpol, bname)


POOL = pooldatum()
SWAP = "Constr 0 [Constr 0 [], I 5]"
ADDL = "Constr 1 [I 1]"
WDRL = "Constr 2 [I 1, I 1]"
EXT = "Constr 3 []"
ASR = "Constr 4 []"


def req(benef=None, deadline=DEAD, apol="", aname="", bpol=CS, bname=TN, action=SWAP, owner=None):
    return "Constr 0 [%s, %s, I %d, B #%s, B #%s, B #%s, B #%s, %s]" % (
        benef or ad(B1), owner or ad(B1), deadline, apol, aname, bpol, bname, action)


def share_id(apol="", aname="", bpol=CS, bname=TN):
    """share_class_asset_name (utils.ak:263-278), computed here with hashlib."""
    import hashlib
    h = lambda b: hashlib.sha3_256(b).digest()
    ac = lambda p, n: h(bytes.fromhex(p)) + h(bytes.fromhex(n))
    return hashlib.sha3_256(ac(apol, aname) + ac(bpol, bname)).hexdigest()


POOLIN = txin(OWN, 0, out(ad(POOLSH, True), 50000000, {(CS, TN): 1000}, datum=inl(POOL)))
POOLOUT = out(ad(POOLSH, True), 50000000, {(CS, TN): 1000}, datum=inl(POOL))


def reqin(txid=TX1, idx=0, d=None, lov=OIL_IN, extra=None, addr=None, datum=None):
    """A request input at the request script carrying the request datum."""
    return txin(txid, idx, out(addr or ad(RQ, True), lov, extra, datum=datum if datum is not None else inl(d or req())))


def comp(benef=None, lov=OIL_OUT, extra=None, datum=NODATUM):
    return out(benef or ad(B1), lov, extra, datum)


def evolve(*idxs):
    return "Constr 0 [List [%s]]" % ", ".join("I %d" % i for i in idxs)


WIN = rngv(fin(1000), True, fin(DEAD - 1), True)


def c(inputs=None, outputs=None, red=None, validity=WIN, pool=POOL, purpose=None, datums=None):
    inputs = inputs if inputs is not None else [POOLIN, reqin()]
    outputs = outputs if outputs is not None else [POOLOUT, comp()]
    red = red if red is not None else evolve(1)
    return (ctxv(inputs=inputs, outputs=outputs, redeemer=red, validity=validity,
                 purpose=purpose or spend(OWN, 0, pool), datums=datums or "Map []"),
            pool, red)


SID = share_id()
RW = {(REWARD, SID): 1}
EXTRA = {(CS2, TN): 7}


def two(r1=None, r2=None):
    return [POOLIN, reqin(TX1, 0, d=r1 or req(benef=ad(B1))), reqin(TX2, 1, d=r2 or req(benef=ad(B2)))]


def tok_pool(apol=CS2, aname=""):
    return pooldatum(apol=apol, aname=aname)


NONADA_SID = share_id(apol=CS2)

rows = [
  # ---- accepts ----
  ("A1 single request, key beneficiary, swap", "accept", "accept", c(), ORIG + ":62-93,165-184"),
  ("A2 two requests, indices [1,2]", "accept", "accept",
   c(inputs=two(), outputs=[POOLOUT, comp(ad(B1)), comp(ad(B2))], red=evolve(1, 2)), ORIG + ":62-71,110-111"),
  ("A3 indices reversed [2,1], compensations in redeemer order", "accept", "accept",
   c(inputs=two(), outputs=[POOLOUT, comp(ad(B2)), comp(ad(B1))], red=evolve(2, 1)), ORIG + ":62-71 zip by redeemer position"),
  ("A4 surplus outputs after the compensations are free", "accept", "accept",
   c(outputs=[POOLOUT, comp(), comp(ad(B3), 1)]), ORIG + ":70-71 leftovers allowed"),
  ("A5 first output (the pool) is never inspected", "accept", "accept",
   c(outputs=[out(ad(B3), 1), comp()]), ORIG + ":70-71 first output skipped"),
  ("A6 unreferenced extra input is ignored", "accept", "accept",
   c(inputs=[POOLIN, reqin(), txin(TX3, 2, out(ad(B3), 5000000))]), ORIG + ":62-69 only indexed inputs"),
  ("A7 request datum by hash through the witness set", "accept", "accept",
   c(inputs=[POOLIN, reqin(datum=hashd(DH1))], datums="Map [(B #%s, %s)]" % (DH1, req())), ORIG + ":222-233 DatumHash arm"),
  ("A8 script beneficiary, enforced datum hash on the compensation", "accept", "accept",
   c(inputs=[POOLIN, reqin(d=req(benef=ad(B3, True)))], outputs=[POOLOUT, comp(ad(B3, True), datum=hashd(ENFORCED))]), ORIG + ":139-142,181"),
  ("A9 ExtractTreasury to the treasury script", "accept", "accept",
   c(inputs=[POOLIN, reqin(d=req(benef=ad(TREASURY, True), action=EXT))],
     outputs=[POOLOUT, comp(ad(TREASURY, True), datum=hashd(ENFORCED))]), ORIG + ":150-152"),
  ("A10 AddStakingRewards, ADA pool, reward token returned", "accept", "accept",
   c(inputs=[POOLIN, reqin(d=req(action=ASR), extra=RW)], outputs=[POOLOUT, comp(extra=RW)]), ORIG + ":153-163,201-220"),
  ("A11 AddLiquidity action passes", "accept", "accept",
   c(inputs=[POOLIN, reqin(d=req(action=ADDL))]), ORIG + ":162 other actions allowed"),
  ("A12 WithdrawLiquidity action passes", "accept", "accept",
   c(inputs=[POOLIN, reqin(d=req(action=WDRL))]), ORIG + ":162 other actions allowed"),
  ("A13 non-ADA pool, oil exact: input 4000000, compensation 2000000", "accept", "accept",
   c(pool=tok_pool(), inputs=[POOLIN, reqin(d=req(apol=CS2))]), ORIG + "+utils.ak:150-165 qty_ada_without_oil == 0"),
  ("A14 ADA pool, surplus lovelace on both sides", "accept", "accept",
   c(inputs=[POOLIN, reqin(lov=9000000)], outputs=[POOLOUT, comp(lov=5000000)]), "utils.ak:154-157 qty_ada_without_oil >= 0 | " + ORIG + ":123,134"),
  ("A15 open upper bound at deadline-1 (closure ignored)", "accept", "accept",
   c(validity=rngv(fin(1000), False, fin(DEAD - 1), False)), ORIG + ":57-58 raw Finite bounds"),
  ("A16 request input address with a stake part", "accept", "accept",
   c(inputs=[POOLIN, reqin(addr=ad(RQ, True, STAKE))]), ORIG + ":137 payment credential only"),
  ("A17 beneficiary with a stake part, compensation at the same address", "accept", "accept",
   c(inputs=[POOLIN, reqin(d=req(benef=ad(B1, False, STAKE)))], outputs=[POOLOUT, comp(ad(B1, False, STAKE))]), ORIG + ":167 Address equality"),
  ("A18 unrelated tokens in request and compensation values", "accept", "accept",
   c(inputs=[POOLIN, reqin(extra=EXTRA)], outputs=[POOLOUT, comp(extra=EXTRA)]), "utils.ak:120-122 ignores other tokens"),
  ("A19 owner address is not constrained (script owner)", "accept", "accept",
   c(inputs=[POOLIN, reqin(d=req(owner=ad(B3, True)))]), ORIG + ":165-184 owner unread"),
  # ---- rejects: the index / pairing shell ----
  ("B1 empty request_indices", "reject", "reject", c(red=evolve()), ORIG + ":92"),
  ("B2 duplicated index [1,1]", "reject", "reject",
   c(outputs=[POOLOUT, comp(), comp()], red=evolve(1, 1)), ORIG + ":60,90"),
  ("B3 non-adjacent duplicate [1,2,1]", "reject", "reject",
   c(inputs=two(), outputs=[POOLOUT, comp(ad(B1)), comp(ad(B2)), comp(ad(B1))], red=evolve(1, 2, 1)), ORIG + ":60,90 utils.ak:227-241"),
  ("B4 out-of-range index 5", "reject", "reject", c(red=evolve(5)), ORIG + ":66"),
  ("B5 negative index -1", "reject", "reject", c(red=evolve(-1)), ORIG + ":66 list.at"),
  ("B6 index 0 names the pool input itself", "reject", "reject", c(red=evolve(0)), ORIG + ":66,171"),
  ("B7 no compensation output at all (only the pool output)", "reject", "reject", c(outputs=[POOLOUT]), ORIG + ":70-71 zip fails short utils.ak:194"),
  ("B8 two requests, one compensation", "reject", "reject",
   c(inputs=two(), outputs=[POOLOUT, comp(ad(B1))], red=evolve(1, 2)), ORIG + ":70-71 zip fails short"),
  ("B9 no outputs at all", "reject", "reject", c(outputs=[]), ORIG + ":71 tail_list of empty"),
  ("B10 indices [2,1] but compensations in input order", "reject", "reject",
   c(inputs=two(), outputs=[POOLOUT, comp(ad(B1)), comp(ad(B2))], red=evolve(2, 1)), ORIG + ":167 pairing by redeemer position"),
  ("B11 second request invalid, first valid", "reject", "reject",
   c(inputs=two(), outputs=[POOLOUT, comp(ad(B1)), comp(ad(B3))], red=evolve(1, 2)), ORIG + ":110-195 every request must pass"),
  ("B12 second request input at a foreign script", "reject", "reject",
   c(inputs=[POOLIN, reqin(TX1, 0, d=req(benef=ad(B1))), reqin(TX2, 1, d=req(benef=ad(B2)), addr=ad("66" * 28, True))],
     outputs=[POOLOUT, comp(ad(B1)), comp(ad(B2))], red=evolve(1, 2)), ORIG + ":171"),
  # ---- rejects: the nine conjuncts ----
  ("C1 compensation to another key", "reject", "reject", c(outputs=[POOLOUT, comp(ad(B3))]), ORIG + ":167"),
  ("C2 compensation to the beneficiary key with another stake part", "reject", "reject",
   c(outputs=[POOLOUT, comp(ad(B1, False, STAKE))]), ORIG + ":167 Address equality"),
  ("C3 deadline equals the validity end", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(deadline=DEAD - 1))]), ORIG + ":169 strict <"),
  ("C4 deadline before the validity end", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(deadline=DEAD - 2))]), ORIG + ":169"),
  ("C5 no finite upper validity bound", "reject", "reject",
   c(validity=rngv(fin(1000), True)), ORIG + ":57-58 utils.ak:250-253"),
  ("C6 no finite lower validity bound", "reject", "reject",
   c(validity=rngv(NEGINF, True, fin(DEAD - 1), True)), ORIG + ":57-58 utils.ak:246-249 both bounds forced"),
  ("C7 request input at a foreign script hash", "reject", "reject",
   c(inputs=[POOLIN, reqin(addr=ad("66" * 28, True))]), ORIG + ":171"),
  ("C8 request input at a key credential", "reject", "reject",
   c(inputs=[POOLIN, reqin(addr=ad(B3))]), ORIG + ":137 utils.ak:173-176 expect Script"),
  ("C9 pool datum names another request hash", "reject", "reject",
   c(pool=pooldatum(rh="66" * 28)), ORIG + ":171"),
  ("C10 request a_policy_id differs", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(apol=CS2))]), ORIG + ":173"),
  ("C11 request a_asset_name differs", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(aname="aa"))]), ORIG + ":175"),
  ("C12 request b_policy_id differs", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(bpol=CS2))]), ORIG + ":177"),
  ("C13 request b_asset_name differs", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(bname="ee"))]), ORIG + ":179"),
  ("C14 key beneficiary, inline datum on the compensation", "reject", "reject",
   c(outputs=[POOLOUT, comp(datum=inl("I 1"))]), ORIG + ":145,181"),
  ("C15 key beneficiary, datum hash on the compensation", "reject", "reject",
   c(outputs=[POOLOUT, comp(datum=hashd(ENFORCED))]), ORIG + ":145,181"),
  ("C16 script beneficiary, no datum on the compensation", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(benef=ad(B3, True)))], outputs=[POOLOUT, comp(ad(B3, True))]), ORIG + ":142,181"),
  ("C17 script beneficiary, another datum hash", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(benef=ad(B3, True)))], outputs=[POOLOUT, comp(ad(B3, True), datum=hashd("d4" * 32))]), ORIG + ":142,181"),
  ("C18 script beneficiary, inline datum on the compensation", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(benef=ad(B3, True)))], outputs=[POOLOUT, comp(ad(B3, True), datum=inl("I 1"))]), ORIG + ":142,181"),
  ("C19 ExtractTreasury with a key beneficiary", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(action=EXT))]), ORIG + ":152 utils.ak:173-176"),
  ("C20 ExtractTreasury to a foreign script", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(benef=ad(B3, True), action=EXT))], outputs=[POOLOUT, comp(ad(B3, True), datum=hashd(ENFORCED))]), ORIG + ":152"),
  ("C21 AddStakingRewards on a non-ADA pool", "reject", "reject",
   c(pool=tok_pool(), inputs=[POOLIN, reqin(d=req(apol=CS2, action=ASR), extra={(REWARD, NONADA_SID): 1})],
     outputs=[POOLOUT, comp(extra={(REWARD, NONADA_SID): 1})]), ORIG + ":216"),
  ("C22 AddStakingRewards, request lacks the reward token", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(action=ASR))], outputs=[POOLOUT, comp(extra=RW)]), ORIG + ":211"),
  ("C23 AddStakingRewards, compensation lacks the reward token", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(action=ASR), extra=RW)]), ORIG + ":213"),
  ("C24 AddStakingRewards, request carries two reward tokens", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(action=ASR), extra={(REWARD, SID): 2})], outputs=[POOLOUT, comp(extra=RW)]), ORIG + ":211 == 1"),
  ("C25 AddStakingRewards, reward token of another pool id", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(action=ASR), extra={(REWARD, "ab" * 32): 1})], outputs=[POOLOUT, comp(extra={(REWARD, "ab" * 32): 1})]), ORIG + ":209-213"),
  ("C26 AddStakingRewards, reward token under another policy", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(action=ASR), extra={(CS2, SID): 1})], outputs=[POOLOUT, comp(extra={(CS2, SID): 1})]), ORIG + ":208-213"),
  # ---- rejects: oil ----
  ("D1 ADA pool, request input short of the 4000000 oil", "reject", "reject",
   c(inputs=[POOLIN, reqin(lov=OIL_IN - 1)]), ORIG + ":123 utils.ak:152-157"),
  ("D2 ADA pool, compensation short of the 2000000 oil", "reject", "reject",
   c(outputs=[POOLOUT, comp(lov=OIL_OUT - 1)]), ORIG + ":134 utils.ak:152-157"),
  ("D3 non-ADA pool, request input above the exact oil", "reject", "reject",
   c(pool=tok_pool(), inputs=[POOLIN, reqin(d=req(apol=CS2), lov=OIL_IN + 1)]), ORIG + ":123 utils.ak:158"),
  ("D4 non-ADA pool, compensation above the exact oil", "reject", "reject",
   c(pool=tok_pool(), inputs=[POOLIN, reqin(d=req(apol=CS2))], outputs=[POOLOUT, comp(lov=OIL_OUT + 1)]), ORIG + ":134 utils.ak:158"),
  # ---- rejects: request datum resolution ----
  ("E1 request input without a datum", "reject", "reject",
   c(inputs=[POOLIN, reqin(datum=NODATUM)]), ORIG + ":234"),
  ("E2 datum hash with no witness datum", "reject", "reject",
   c(inputs=[POOLIN, reqin(datum=hashd(DH1))]), ORIG + ":231"),
  ("E3 request datum with seven fields", "reject", "reject",
   c(inputs=[POOLIN, reqin(d="Constr 0 [%s, %s, I %d, B #, B #, B #%s, B #%s]" % (ad(B1), ad(B1), DEAD, CS, TN))]), ORIG + ":236"),
  ("E4 request action tag 5", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(action="Constr 5 []"))]), ORIG + ":236 types.ak:62-73"),
  ("E5 swap direction tag 2", "reject", "reject",
   c(inputs=[POOLIN, reqin(d=req(action="Constr 0 [Constr 2 [], I 5]"))]), ORIG + ":236 types.ak:55-60"),
  ("E6 request deadline is bytes", "reject", "reject",
   c(inputs=[POOLIN, reqin(d="Constr 0 [%s, %s, B #aa, B #, B #, B #%s, B #%s, %s]" % (ad(B1), ad(B1), CS, TN, SWAP))]), ORIG + ":236"),
  # ---- rejects: entry (datum, redeemer, purpose) ----
  ("F1 pool datum absent", "reject", "reject",
   c(pool=None, purpose=spend(OWN, 0, None)), ORIG + ":27"),
  ("F2 pool datum with four fields", "reject", "reject",
   c(pool="Constr 0 [B #%s, B #, B #, B #%s]" % (RQ, CS)), ORIG + ":28 types.ak:28-41"),
  ("F3 redeemer constructor 1", "reject", "reject", c(red="Constr 1 [List [I 1]]"), ORIG + ":29 types.ak:23-25"),
  ("F4 redeemer payload is an integer", "reject", "reject", c(red="Constr 0 [I 1]"), ORIG + ":29-30"),
  ("F5 redeemer list holds a bytestring", "reject", "reject", c(red="Constr 0 [List [B #aa]]"), ORIG + ":29-30 List<Int>"),
  ("F6 redeemer without the indices field", "reject", "reject", c(red="Constr 0 []"), ORIG + ":29-30"),
  ("F7 minting purpose", "reject", "reject",
   c(purpose="Constr 0 [B #%s]" % CS), ORIG + ":34-36 else fail"),
]


if __name__ == "__main__":
    br = [(n, o, a, fed, cmt) for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
