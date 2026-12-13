# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-028-cardano-foundation-template-price-bet-sc):
#   unit: CU-028-cardano-foundation-template-price-bet-sc
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : pricebet/fullstack/scalus/PricebetValidator.scala
#   fetched blob sha: fd50ae26d565171ae56af23bfd56fb81b8effea0 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 30ea79f62f3baf4f9c50fecb5bafbd25c87756a5ca72b50aa630ac467546c329 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: `:- param(oracle_script_hash, script_hash)` carries the
# PricebetConfig.oracleScriptHash validator parameter (PricebetValidator.scala:14-17,
# :56) from the sidecar CU-028-cardano-foundation-template-price-bet-sc.params.json
# (SUB-PARAM-1; deployment configuration, never a source literal; sha256 bound
# by the checker). The source applies it as the Data parameter Constr 0 [B hash].
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: spent input via
# own_out_ref/tx_input, counted continuation output, reference-input oracle,
# validity_starts_after).
# WIRE SHAPE (verified row-by-row against the fetched original PricebetValidator.scala):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PricebetValidator.scala:30-36 KIND PricebetState { owner: PubKeyHash, player: Option[PubKeyHash], deadline: PosixTime, exchangeRate: Rational } (Constr tag 0 arity 4)
#   redeemer: PricebetValidator.scala:39-42 KIND enum Action = Join | Win(oracleOut: BigInt) | Timeout (tags 0/1/2)
# WIRE-DATUM: Constr(tags=0;arity=3|4)|none @ PricebetValidator.scala:30-36
# WIRE-REDEEMER: Constr(tags=0;arity=0)|Constr(tags=1;arity=1)|Constr(tags=2;arity=0)|Constr(tags=3;arity=0)|int @ PricebetValidator.scala:39-42
#   row 1: PricebetValidator.scala:60-99 (Join)
#   row 2: PricebetValidator.scala:95-99 (RationalEq compares by value)
#   row 3: PricebetValidator.scala:66 (full address equality)
#   row 4: PricebetValidator.scala:65-70 (only own-address outputs count)
#   row 5: PricebetValidator.scala:90 (isSignedBy list membership)
#   row 6: PricebetValidator.scala:62 (player must be empty)
#   row 7: PricebetValidator.scala:67-70 (exactly one continuation)
#   row 8: PricebetValidator.scala:67-70 (exactly one continuation)
#   row 9: PricebetValidator.scala:66 (address must match including stake)
#   row 10: PricebetValidator.scala:76-79 (exact double)
#   row 11: PricebetValidator.scala:76-79 (exact double)
#   row 12: PricebetValidator.scala:82-85 (inline datum required)
#   row 13: PricebetValidator.scala:82-85 (inline datum required)
#   row 14: PricebetValidator.scala:88 (player must be set)
#   row 15: PricebetValidator.scala:90 (isSignedBy(player))
#   row 16: PricebetValidator.scala:93 (owner unchanged)
#   row 17: PricebetValidator.scala:94 (deadline unchanged)
#   row 18: PricebetValidator.scala:95-99 (rate unchanged)
#   row 19: PricebetValidator.scala:54 (datum.getOrFail)
#   row 20: PricebetValidator.scala:30-36 (datum.to[PricebetState])
#   row 21: PricebetValidator.scala:57 (findOwnInputOrFail)
#   row 22: PricebetValidator.scala:101-145 (Win)
#   row 23: PricebetValidator.scala:110 (referenceInputs.at(index))
#   row 24: PricebetValidator.scala:140-145 (cross multiplication)
#   row 25: PricebetValidator.scala:122-126 (quantityOf(oracleScriptHash, ORACLE))
#   row 26: PricebetValidator.scala:108 (not entirely after the deadline)
#   row 27: PricebetValidator.scala:105 (isSignedBy list membership)
#   row 28: PricebetValidator.scala:108 (Deadline passed)
#   row 29: PricebetValidator.scala:103 (No player joined yet)
#   row 30: PricebetValidator.scala:105 (Must be signed by player)
#   row 31: PricebetValidator.scala:110 (referenceInputs.at fails)
#   row 32: PricebetValidator.scala:112 (PubKeyCredential fails)
#   row 33: PricebetValidator.scala:114 (hash == oracleScriptHash)
#   row 34: PricebetValidator.scala:122-126 (beacon required)
#   row 35: PricebetValidator.scala:124 (quantityOf === 1)
#   row 36: PricebetValidator.scala:124 (beacon name ORACLE)
#   row 37: PricebetValidator.scala:123-124 (beacon under the oracle policy)
#   row 38: PricebetValidator.scala:128-131 (Oracle must have inline datum)
#   row 39: PricebetValidator.scala:129 (d.to[OracleState])
#   row 40: PricebetValidator.scala:135-138 (isEntirelyAfter(timestamp) is strict)
#   row 41: PricebetValidator.scala:135-138 (validity must lie after the timestamp)
#   row 42: PricebetValidator.scala:141-145 (strictly greater)
#   row 43: PricebetValidator.scala:141-145 (strictly greater)
#   row 44: PricebetValidator.scala:140-145 (cross multiplication)
#   row 45: PricebetValidator.scala:54 (datum.getOrFail)
#   row 46: PricebetValidator.scala:147-152 (Timeout)
#   row 47: PricebetValidator.scala:149-152 (Timeout regardless of the player)
#   row 48: PricebetValidator.scala:149 (exists list membership)
#   row 49: PricebetValidator.scala:152 (isEntirelyAfter is strict)
#   row 50: PricebetValidator.scala:152 (infinite lower)
#   row 51: PricebetValidator.scala:149 (Must be signed by owner)
#   row 52: PricebetValidator.scala:149 (Must be signed by owner)
#   row 53: PricebetValidator.scala:54 (datum.getOrFail)
#   row 54: PricebetValidator.scala:39-42 (no such Action constructor)
#   row 55: PricebetValidator.scala:55 (redeemer.to[Action])
#   row 56: PricebetValidator.scala:45 (only spend is overridden)
#   row 57: PricebetValidator.scala:45 (only spend is overridden)
#   row 58: PricebetValidator.scala:45 (only spend is overridden)
#   row 59: PricebetValidator.scala:45 (only spend is overridden)
#   row 60: PricebetValidator.scala:57 (timeout: spent ref absent from the inputs)
#   row 61: PricebetValidator.scala:57 (win: spent ref absent from the inputs)
#   row 62: PricebetValidator.scala:110 (win: negative reference index)
"""Battery CU-028 price-bet-scalus (open-world CardaLog artifact).

Oracle: pinned original PricebetValidator.scala @ cbc86fc5. The source is
one spending entry (DataParameterizedValidator.spend, :47-154): datum from
the ScriptInfo (:54, getOrFail), oracle script hash from the validator
parameter PricebetConfig (:14-17, :56), actions Join (:60-99), Win(oracleOut)
(:101-145) and Timeout (:147-152).

OracleState (timestamp, exchangeRate) is declared outside the pinned file
(:129 names pricebet.OracleState); rows feed it as Constr 0 [I timestamp,
Constr 0 [I num, I den]]. Rational is Constr 0 [num, den]; rates compare by
cross-multiplication (:96-99, :142-145) and rows keep denominators
positive. Boundary rows use closed finite validity bounds so
isEntirelyAfter is the plain raw comparison (:108, :136, :152).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-028-cardano-foundation-template-price-bet-sc"
TAG = "cu028"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
SH = bytes([5]) * 28           # the bet script hash
ORACLE_H = bytes([7]) * 28     # PricebetConfig.oracleScriptHash (the instance parameter)
OTHER_H = bytes([8]) * 28
OWNER = bytes([1]) * 28
PLAYER = bytes([2]) * 28
P4 = bytes([4]) * 28
DL = 1753939940
LO = 1753900000                 # a validity start before the deadline
BEACON = b"ORACLE"

# ---- ledger shapes --------------------------------------------------
NOTHING = C.Constr(1, ())
def stake_of(stake):
    return NOTHING if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
def key_addr(k, stake=None): return C.Constr(0, (C.Constr(0, (C.b(k),)), stake_of(stake)))
def script_addr(h, stake=None): return C.Constr(0, (C.Constr(1, (C.b(h),)), stake_of(stake)))
def value(lov, toks=()):
    # Canonical TxOut value encoding: sorted keys, no zero quantities,
    # no empty policy maps. Ada is the (b"", b"") entry.
    entries = {}
    if lov:
        entries[b""] = [(b"", lov)]
    for p, n, q in toks:
        if q:
            entries.setdefault(p, []).append((n, q))
    return C.Map(tuple(
        (C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in sorted(entries[p]))))
        for p in sorted(entries)))
NO_DATUM = C.Constr(0, ())
def hash_datum(h=b"h" * 32): return C.Constr(1, (C.b(h),))
def inline(d): return C.Constr(2, (d,))
def out(addr, val, datum=NO_DATUM): return C.Constr(0, (addr, val, datum, NOTHING))
def txin(o, idx=0, txid=TXID): return C.Constr(0, (C.tx_out_ref(txid, idx), o))
def rate(n, d): return C.Constr(0, (C.i(n), C.i(d)))
def some(k): return C.Constr(0, (C.b(k),))
NONE = C.Constr(1, ())
def state(owner=OWNER, player=None, deadline=DL, r=(3, 2)):
    return C.Constr(0, (C.b(owner), NONE if player is None else some(player), C.i(deadline), rate(*r)))
def ostate(ts=LO - 1, r=(2, 1)): return C.Constr(0, (C.i(ts), rate(*r)))
def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))

JOIN = C.Constr(0, ())
def WIN(i): return C.Constr(1, (C.i(i),))
TIMEOUT = C.Constr(2, ())
D_VACANT = state()
D_JOINED = state(player=PLAYER)
BEFORE = iv(LO, True, LO + 1000, True)
AFTER = iv(DL + 1, True, DL + 1000, True)
def SPENT(lov=5_000_000, datum=D_VACANT, addr=None, idx=0):
    return txin(out(script_addr(SH) if addr is None else addr, value(lov), inline(datum)), idx=idx)
def ORACLE_IN(ts=LO - 1, r=(2, 1), addr=None, val=None, datum=None, idx=7):
    return txin(out(script_addr(ORACLE_H) if addr is None else addr,
                    value(2_000_000, ((ORACLE_H, BEACON, 1),)) if val is None else val,
                    inline(ostate(ts, r)) if datum is None else datum), idx=idx)

def ctx(inputs, outputs, signers, validity, redeemer, datum, refs=(), purpose=None):
    info = C.tx_info(inputs=list(inputs), reference_inputs=list(refs), outputs=list(outputs),
                     signatories=list(signers), validity=validity, tx_id=bytes([9]) * 32)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)

def join_ctx(new, lov=10_000_000, signers=(PLAYER,), validity=BEFORE, inputs=None, outs=None, out_addr=None, out_datum=None, redeemer=JOIN, ds=D_VACANT):
    o = out(script_addr(SH) if out_addr is None else out_addr, value(lov), inline(new) if out_datum is None else out_datum)
    return ctx([SPENT()] if inputs is None else inputs, [o] if outs is None else outs, signers, validity, redeemer, ds)

def win_ctx(idx=0, refs=None, signers=(PLAYER,), validity=BEFORE, datum=D_JOINED, inputs=None):
    return ctx([SPENT(datum=datum)] if inputs is None else inputs, [], signers, validity, WIN(idx), datum,
               refs=[ORACLE_IN()] if refs is None else refs)

def to_ctx(signers=(OWNER,), validity=AFTER, datum=D_VACANT):
    return ctx([SPENT(datum=datum)], [], signers, validity, TIMEOUT, datum)

N_JOIN = state(player=PLAYER)
cases = [
    ("join: doubled pot, player named and signed", join_ctx(N_JOIN), D_VACANT, JOIN, "accept", "accept"),  # PricebetValidator.scala:60-99 Join
    ("join: rate written as 6/4 (same value as 3/2)", join_ctx(state(player=PLAYER, r=(6, 4))), D_VACANT, JOIN, "accept", "accept"),  # PricebetValidator.scala:95-99 RationalEq compares by value
    ("join: spent address has a stake credential, output keeps it", join_ctx(N_JOIN, inputs=[SPENT(addr=script_addr(SH, stake=P4))], out_addr=script_addr(SH, stake=P4)), D_VACANT, JOIN, "accept", "accept"),  # PricebetValidator.scala:66 full address equality
    ("join: extra change output elsewhere", join_ctx(N_JOIN, outs=[out(script_addr(SH), value(10_000_000), inline(N_JOIN)), out(key_addr(PLAYER), value(3_000_000))]), D_VACANT, JOIN, "accept", "accept"),  # PricebetValidator.scala:65-70 only own-address outputs count
    ("join: signers [P4,player]", join_ctx(N_JOIN, signers=(P4, PLAYER)), D_VACANT, JOIN, "accept", "accept"),  # PricebetValidator.scala:90 isSignedBy list membership
    ("join: player already joined", join_ctx(N_JOIN, inputs=[SPENT(datum=D_JOINED)], ds=D_JOINED), D_JOINED, JOIN, "reject", "reject"),  # PricebetValidator.scala:62 player must be empty
    ("join: no continuation output", join_ctx(N_JOIN, outs=[out(key_addr(PLAYER), value(10_000_000))]), D_VACANT, JOIN, "reject", "reject"),  # PricebetValidator.scala:67-70 exactly one continuation
    ("join: two continuation outputs", join_ctx(N_JOIN, outs=[out(script_addr(SH), value(10_000_000), inline(N_JOIN)), out(script_addr(SH), value(1_000_000), inline(N_JOIN))]), D_VACANT, JOIN, "reject", "reject"),  # PricebetValidator.scala:67-70 exactly one continuation
    ("join: continuation at another stake credential", join_ctx(N_JOIN, out_addr=script_addr(SH, stake=P4)), D_VACANT, JOIN, "reject", "reject"),  # PricebetValidator.scala:66 address must match including stake
    ("join: pot not doubled (9 ADA out)", join_ctx(N_JOIN, lov=9_000_000), D_VACANT, JOIN, "reject", "reject"),  # PricebetValidator.scala:76-79 exact double
    ("join: pot more than doubled (11 ADA out)", join_ctx(N_JOIN, lov=11_000_000), D_VACANT, JOIN, "reject", "reject"),  # PricebetValidator.scala:76-79 exact double
    ("join: continuation has no datum", join_ctx(N_JOIN, out_datum=NO_DATUM), D_VACANT, JOIN, "reject", "reject"),  # PricebetValidator.scala:82-85 inline datum required
    ("join: continuation carries a datum hash", join_ctx(N_JOIN, out_datum=hash_datum()), D_VACANT, JOIN, "reject", "reject"),  # PricebetValidator.scala:82-85 inline datum required
    ("join: new state names no player", join_ctx(state()), D_VACANT, JOIN, "reject", "reject"),  # PricebetValidator.scala:88 player must be set
    ("join: named player did not sign", join_ctx(N_JOIN, signers=(P4,)), D_VACANT, JOIN, "reject", "reject"),  # PricebetValidator.scala:90 isSignedBy(player)
    ("join: owner changed", join_ctx(state(owner=P4, player=PLAYER)), D_VACANT, JOIN, "reject", "reject"),  # PricebetValidator.scala:93 owner unchanged
    ("join: deadline changed", join_ctx(state(player=PLAYER, deadline=DL + 5)), D_VACANT, JOIN, "reject", "reject"),  # PricebetValidator.scala:94 deadline unchanged
    ("join: rate changed to 7/2", join_ctx(state(player=PLAYER, r=(7, 2))), D_VACANT, JOIN, "reject", "reject"),  # PricebetValidator.scala:95-99 rate unchanged
    ("join: datum-less spend", join_ctx(N_JOIN, ds=None), None, JOIN, "reject", "reject"),  # PricebetValidator.scala:54 datum.getOrFail
    ("join: ScriptInfo datum has 3 fields", join_ctx(N_JOIN, ds=C.Constr(0, (C.b(OWNER), NONE, C.i(DL)))), C.Constr(0, (C.b(OWNER), NONE, C.i(DL))), JOIN, "reject", "reject"),  # PricebetValidator.scala:30-36 datum.to[PricebetState]
    ("join: spent ref absent from the inputs", join_ctx(N_JOIN, inputs=[SPENT(idx=1)]), D_VACANT, JOIN, "reject", "reject"),  # PricebetValidator.scala:57 findOwnInputOrFail
    ("win: oracle at index 0 above the bet rate, before the deadline", win_ctx(), D_JOINED, WIN(0), "accept", "accept"),  # PricebetValidator.scala:101-145 Win
    ("win: oracle at index 1 behind another reference input", win_ctx(idx=1, refs=[txin(out(key_addr(P4), value(1_000_000)), idx=3), ORACLE_IN()]), D_JOINED, WIN(1), "accept", "accept"),  # PricebetValidator.scala:110 referenceInputs.at(index)
    ("win: oracle rate 4/2 against bet rate 3/2", win_ctx(refs=[ORACLE_IN(r=(4, 2))]), D_JOINED, WIN(0), "accept", "accept"),  # PricebetValidator.scala:140-145 cross multiplication
    ("win: oracle value holds the beacon among other tokens", win_ctx(refs=[ORACLE_IN(val=value(2_000_000, ((OTHER_H, b"x", 3), (ORACLE_H, BEACON, 1), (ORACLE_H, b"zz", 2))))]), D_JOINED, WIN(0), "accept", "accept"),  # PricebetValidator.scala:122-126 quantityOf(oracleScriptHash, ORACLE)
    ("win: validity starts exactly at the deadline", win_ctx(validity=iv(DL, True, DL + 1000, True)), D_JOINED, WIN(0), "accept", "accept"),  # PricebetValidator.scala:108 not entirely after the deadline
    ("win: signers [P4,player]", win_ctx(signers=(P4, PLAYER)), D_JOINED, WIN(0), "accept", "accept"),  # PricebetValidator.scala:105 isSignedBy list membership
    ("win: validity starts after the deadline", win_ctx(validity=iv(DL + 1, True, DL + 1000, True), refs=[ORACLE_IN(ts=DL)]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:108 Deadline passed
    ("win: no player joined", win_ctx(datum=D_VACANT), D_VACANT, WIN(0), "reject", "reject"),  # PricebetValidator.scala:103 No player joined yet
    ("win: player did not sign", win_ctx(signers=(OWNER,)), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:105 Must be signed by player
    ("win: reference index out of range", win_ctx(idx=5), D_JOINED, WIN(5), "reject", "reject"),  # PricebetValidator.scala:110 referenceInputs.at fails
    ("win: oracle input at a key address", win_ctx(refs=[ORACLE_IN(addr=key_addr(ORACLE_H))]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:112 PubKeyCredential fails
    ("win: oracle input at another script", win_ctx(refs=[ORACLE_IN(addr=script_addr(OTHER_H))]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:114 hash == oracleScriptHash
    ("win: oracle value has no beacon", win_ctx(refs=[ORACLE_IN(val=value(2_000_000))]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:122-126 beacon required
    ("win: beacon quantity 2", win_ctx(refs=[ORACLE_IN(val=value(2_000_000, ((ORACLE_H, BEACON, 2),)))]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:124 quantityOf === 1
    ("win: beacon under another token name", win_ctx(refs=[ORACLE_IN(val=value(2_000_000, ((ORACLE_H, b"FORGED", 1),)))]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:124 beacon name ORACLE
    ("win: beacon under another policy", win_ctx(refs=[ORACLE_IN(val=value(2_000_000, ((OTHER_H, BEACON, 1),)))]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:123-124 beacon under the oracle policy
    ("win: oracle datum not inline", win_ctx(refs=[ORACLE_IN(datum=NO_DATUM)]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:128-131 Oracle must have inline datum
    ("win: oracle datum has 1 field", win_ctx(refs=[ORACLE_IN(datum=inline(C.Constr(0, (C.i(LO - 1),))))]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:129 d.to[OracleState]
    ("win: oracle timestamp equals the validity start", win_ctx(refs=[ORACLE_IN(ts=LO)]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:135-138 isEntirelyAfter(timestamp) is strict
    ("win: oracle timestamp after the validity start", win_ctx(refs=[ORACLE_IN(ts=LO + 5)]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:135-138 validity must lie after the timestamp
    ("win: oracle rate equals the bet rate", win_ctx(refs=[ORACLE_IN(r=(3, 2))]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:141-145 strictly greater
    ("win: oracle rate below the bet rate", win_ctx(refs=[ORACLE_IN(r=(1, 1))]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:141-145 strictly greater
    ("win: oracle rate 6/4 equals the bet rate 3/2", win_ctx(refs=[ORACLE_IN(r=(6, 4))]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:140-145 cross multiplication
    ("win: datum-less spend", ctx([SPENT(datum=D_JOINED)], [], (PLAYER,), BEFORE, WIN(0), None, refs=[ORACLE_IN()]), None, WIN(0), "reject", "reject"),  # PricebetValidator.scala:54 datum.getOrFail
    ("timeout: owner signs after the deadline", to_ctx(), D_VACANT, TIMEOUT, "accept", "accept"),  # PricebetValidator.scala:147-152 Timeout
    ("timeout: joined bet, owner signs after the deadline", to_ctx(datum=D_JOINED), D_JOINED, TIMEOUT, "accept", "accept"),  # PricebetValidator.scala:149-152 Timeout regardless of the player
    ("timeout: signers [P4,owner]", to_ctx(signers=(P4, OWNER)), D_VACANT, TIMEOUT, "accept", "accept"),  # PricebetValidator.scala:149 exists list membership
    ("timeout: validity starts at the deadline", to_ctx(validity=iv(DL, True, DL + 1000, True)), D_VACANT, TIMEOUT, "reject", "reject"),  # PricebetValidator.scala:152 isEntirelyAfter is strict
    ("timeout: validity lower bound -inf", to_ctx(validity=C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(DL + 1000), True)))), D_VACANT, TIMEOUT, "reject", "reject"),  # PricebetValidator.scala:152 infinite lower
    ("timeout: owner did not sign (player did)", to_ctx(signers=(PLAYER,), datum=D_JOINED), D_JOINED, TIMEOUT, "reject", "reject"),  # PricebetValidator.scala:149 Must be signed by owner
    ("timeout: no signers", to_ctx(signers=()), D_VACANT, TIMEOUT, "reject", "reject"),  # PricebetValidator.scala:149 Must be signed by owner
    ("timeout: datum-less spend", ctx([SPENT()], [], (OWNER,), AFTER, TIMEOUT, None), None, TIMEOUT, "reject", "reject"),  # PricebetValidator.scala:54 datum.getOrFail
    ("redeemer Constr 3 []", ctx([SPENT()], [], (OWNER,), AFTER, C.Constr(3, ()), D_VACANT), D_VACANT, C.Constr(3, ()), "reject", "reject"),  # PricebetValidator.scala:39-42 no such Action constructor
    ("redeemer integer", ctx([SPENT()], [], (OWNER,), AFTER, C.i(2), D_VACANT), D_VACANT, C.i(2), "reject", "reject"),  # PricebetValidator.scala:55 redeemer.to[Action]
    ("minting purpose", ctx([SPENT()], [], (OWNER,), AFTER, TIMEOUT, None, purpose=C.minting_script_info(SH)), None, TIMEOUT, "reject", "reject"),  # PricebetValidator.scala:45 only spend is overridden
    ("rewarding purpose", ctx([SPENT()], [], (OWNER,), AFTER, TIMEOUT, None, purpose=C.rewarding_script_info()), None, TIMEOUT, "reject", "reject"),  # PricebetValidator.scala:45 only spend is overridden
    ("certifying purpose", ctx([SPENT()], [], (OWNER,), AFTER, TIMEOUT, None, purpose=C.certifying_script_info()), None, TIMEOUT, "reject", "reject"),  # PricebetValidator.scala:45 only spend is overridden
    ("proposing purpose", ctx([SPENT()], [], (OWNER,), AFTER, TIMEOUT, None, purpose=C.proposing_script_info()), None, TIMEOUT, "reject", "reject"),  # PricebetValidator.scala:45 only spend is overridden
    ("timeout: spent ref absent from the inputs", ctx([SPENT(idx=1)], [], (OWNER,), AFTER, TIMEOUT, D_VACANT), D_VACANT, TIMEOUT, "reject", "reject"),  # PricebetValidator.scala:57 findOwnInputOrFail runs for every action
    ("win: spent ref absent from the inputs", ctx([SPENT(datum=D_JOINED, idx=1)], [], (PLAYER,), BEFORE, WIN(0), D_JOINED, refs=[ORACLE_IN()]), D_JOINED, WIN(0), "reject", "reject"),  # PricebetValidator.scala:57 findOwnInputOrFail runs for every action
    ("win: negative reference index", win_ctx(idx=-1), D_JOINED, WIN(-1), "reject", "reject"),  # PricebetValidator.scala:110 referenceInputs.at(-1) fails
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
