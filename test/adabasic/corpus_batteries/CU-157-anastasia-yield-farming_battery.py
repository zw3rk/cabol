# PROVENANCE (Wave 3d-2 open-world re-expression, mechanically checked):
#   unit: CU-157-anastasia-yield-farming
#   original: Anastasia-Labs/yieldfarming @ ec10ce6bbf1c20338c6b786555319aa51fb042e4 : src/YieldFarming.hs
#   fetched blob sha: ca087937519933ed4296a67b3ad57e9405d4a41a (origin: github; bytes fetched at the pinned commit)
#   source sha256: e088f24e9b0371e74405c21b303eb328b3789bc03225364014e77397c998db08 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# YieldFarming.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: YieldFarming.hs:49-56 KIND YieldFarmingDatum{owner: Address, lpCS: CurrencySymbol, lpTN: TokenName} Constr 0 (owner is the full ledger Address = Constr 0 [Credential, Maybe StakingCredential])
#   redeemer: YieldFarming.hs:80-91 KIND YieldFarmRedeemer = Terminate Constr 0 [] | HarvestRewards{ownIndex} Constr 1 [Integer] | AddRewards{ownIndex, authIndex} Constr 2 [Integer, Integer]
# WIRE-DATUM: Constr(tags=0;arity=3)|Constr(tags=0;arity=4)|none @ YieldFarming.hs:49-56
# WIRE-REDEEMER: Constr(tags=0;arity=0)|Constr(tags=1;arity=1)|Constr(tags=2;arity=2) @ YieldFarming.hs:80-91
#   row 1: YieldFarming.hs:80-91
#   row 2: YieldFarming.hs:129-134
#   row 3: YieldFarming.hs:136-154
#   row 4: YieldFarming.hs:136-154
#   row 5: YieldFarming.hs:156-175
#   row 6: YieldFarming.hs:179
#   row 7: YieldFarming.hs:144-145
#   row 8: YieldFarming.hs:144-145
#   row 9: YieldFarming.hs:149-154
#   row 10: YieldFarming.hs:149-154
#   row 11: YieldFarming.hs:132
#   row 12: YieldFarming.hs:144-145
#   row 13: YieldFarming.hs:153
#   row 14: YieldFarming.hs:153
#   row 15: YieldFarming.hs:149-154
#   row 16: YieldFarming.hs:153
#   row 17: YieldFarming.hs:151
#   row 18: YieldFarming.hs:152
#   row 19: YieldFarming.hs:145
#   row 20: YieldFarming.hs:145
#   row 21: YieldFarming.hs:153
#   row 22: YieldFarming.hs:153
#   row 23: YieldFarming.hs:146-147
#   row 24: YieldFarming.hs:133
#   row 25: YieldFarming.hs:133-134
#   row 26: YieldFarming.hs:49-56
#   row 27: YieldFarming.hs:49-56
#   row 28: YieldFarming.hs:134
#   row 29: YieldFarming.hs:134
#   row 30: YieldFarming.hs:171-175
#   row 31: YieldFarming.hs:171-175
#   row 32: YieldFarming.hs:173
#   row 33: YieldFarming.hs:173
#   row 34: YieldFarming.hs:173
#   row 35: YieldFarming.hs:173
#   row 36: YieldFarming.hs:173
#   row 37: YieldFarming.hs:173
#   row 38: YieldFarming.hs:172
#   row 39: YieldFarming.hs:172
#   row 40: YieldFarming.hs:172
#   row 41: YieldFarming.hs:172
#   row 42: YieldFarming.hs:172
#   row 43: YieldFarming.hs:172
#   row 44: YieldFarming.hs:171
#   row 45: YieldFarming.hs:164-175
#   row 46: YieldFarming.hs:171
#   row 47: YieldFarming.hs:169
#   row 48: YieldFarming.hs:169
#   row 49: YieldFarming.hs:172
#   row 50: YieldFarming.hs:172
#   row 51: YieldFarming.hs:172
#   row 52: YieldFarming.hs:172
#   row 53: YieldFarming.hs:172
#   row 54: YieldFarming.hs:172
#   row 55: YieldFarming.hs:172
#   row 56: YieldFarming.hs:37-47
#   row 57: YieldFarming.hs:166
#   row 58: YieldFarming.hs:166
#   row 59: YieldFarming.hs:166-175
#!/usr/bin/env python3
"""Battery CU-157 Anastasia yield farming (Wave 3d-2 open-world re-expression).

Oracle: pinned original src/YieldFarming.hs @ ec10ce6 (fetched e088f24e...
bytes). Terminate accepts when the owner's pubkey credential signed
(:129-134, a script-credential owner is perror). HarvestRewards needs the
same signature AND the output at index ownIndex to carry the own input's
whole Address and whole OutputDatum (:136-154). AddRewards (:156-175): the
input at ownIndex is the spending input, the input at authIndex holds
exactly one (batcherCS, batcherTN) token, and the output at ownIndex has
the same datum and address, a Value strictly greater than the input Value
and at most five (policy, token) entries. The Plutarch Value `#<`
(Plutarch.Api.V1.Value @ d3df05ce, the flake-locked rev) is pcheckBinRel
with strict `<` over the union of keys, missing entries as 0: every asset
of the input must strictly grow, lovelace included.

Instance: batcherCS/batcherTN come from the --params sidecar generated
here at runtime. The datum is on the ORIGINAL wire shape (owner = full
ledger Address). Terminate and Harvest read the spent input's datum
(inline, or the witness named by a datum hash), which is where the ledger
takes the ScriptInfo datum from. AddRewards never reads it (:156-175), so
a datum-less AddRewards spend accepts. Stated, not row-tested: the artifact
decodes the redeemer arms and the credential arms by exact arity (the
source reads fields positionally).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import json
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(REPO, "_build/install/default/bin/adabasic")
UNIT = "CU-157-anastasia-yield-farming"
TAG = "cu157"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(W, "_build", "adabasic-corpus", UNIT)

OWNER = bytes.fromhex("5a" * 28)
STRANGER = bytes.fromhex("5b" * 28)
LPCS = bytes.fromhex("5c" * 28)
LPTN = b"LP"
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("ab" * 32)
SH = bytes.fromhex("77" * 28)
OTHER_SH = bytes.fromhex("78" * 28)
STAKE = bytes.fromhex("5d" * 28)
BCS = bytes.fromhex("61" * 28)
BTN = b"BATCH"
POL = bytes.fromhex("62" * 28)
POL2 = bytes.fromhex("63" * 28)
OTHER_POL = bytes.fromhex("64" * 28)

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu157.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"BatcherCS": BCS.hex(), "BatcherTN": BTN.hex()}, _f)


def addr(h=None, pkh=None, stake=None):
    cred = C.Constr(1, (C.b(h),)) if h is not None else C.Constr(0, (C.b(pkh),))
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(1, (C.b(stake),)),)))
    return C.Constr(0, (cred, st))


def farm_script_addr(h, stake=None):
    return addr(h=h, stake=stake)


def value(lovelace, toks=()):
    """Ledger Value: ada plus (policy, name, qty) tokens, sorted by policy then name."""
    by_pol = {}
    for p, n, q in toks:
        by_pol.setdefault(p, {})[n] = q
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for p in sorted(by_pol):
        pairs.append((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in sorted(by_pol[p].items())))))
    return C.Map(tuple(pairs))


def farm_out(a, lovelace, datum=None, wrapper=None, toks=()):
    if wrapper is not None:
        od = wrapper
    elif datum is None:
        od = C.Constr(0, ())
    else:
        od = C.Constr(2, (datum,))
    return C.Constr(0, (a, value(lovelace, toks), od, C.nothing()))


DAT = C.Constr(0, (addr(pkh=OWNER), C.b(LPCS), C.b(LPTN)))
DAT_TN = C.Constr(0, (addr(pkh=OWNER), C.b(LPCS), C.b(b"XX")))
DAT_SCRIPT_OWNER = C.Constr(0, (addr(h=SH), C.b(LPCS), C.b(LPTN)))
DAT_STAKED_OWNER = C.Constr(0, (addr(pkh=OWNER, stake=STAKE), C.b(LPCS), C.b(LPTN)))
DAT_X = C.Constr(0, (addr(pkh=OWNER), C.b(LPCS), C.b(LPTN), C.i(9)))
DAT_MISTYPED = C.Constr(0, (addr(pkh=OWNER), C.i(7), C.i(8)))
TERMINATE = C.Constr(0, ())
HARVEST = C.Constr(1, (C.i(0),))
HARVEST1 = C.Constr(1, (C.i(1),))
HARVEST9 = C.Constr(1, (C.i(9),))
HARVEST_NEG = C.Constr(1, (C.i(-1),))
ADD = C.Constr(2, (C.i(0), C.i(1)))
ADD_00 = C.Constr(2, (C.i(0), C.i(0)))
ADD_OWN1 = C.Constr(2, (C.i(1), C.i(1)))
ADD_REORDER = C.Constr(2, (C.i(1), C.i(0)))
ADD_AUTH9 = C.Constr(2, (C.i(0), C.i(9)))
ADD_AUTH_NEG = C.Constr(2, (C.i(0), C.i(-1)))
MINT = C.minting_script_info(bytes([5]) * 28)
HASH_BYTES = bytes([0xEE]) * 32
HASHED = C.Constr(1, (C.b(HASH_BYTES),))
NODATUM = C.Constr(0, ())
# The hash row's ScriptInfo datum is DAT. A real spend puts that datum in
# the witness map under the output's datum hash; the artifact resolves the
# owner from there (the source reads the already-resolved ScriptInfo datum).
HASH_WITNESS = C.Map(((C.b(HASH_BYTES), DAT),))


def hctx(signers, outputs, own_addr=None, redeemer=HARVEST, datum=DAT, purpose=None, in_datum_wrapper=None, datums=None):
    """Spend of a farm UTXO at the script address SH (inline datum)."""
    own_in = C.Constr(0, (C.tx_out_ref(TXID, 0),
                          farm_out(own_addr or farm_script_addr(SH), 5_000_000, datum, wrapper=in_datum_wrapper)))
    info = C.tx_info(inputs=[own_in], outputs=outputs, signatories=list(signers), datums=datums)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


def ctx(signers, redeemer, datum_obj=DAT, purpose=None):
    return hctx(signers, [], redeemer=redeemer, datum=datum_obj, purpose=purpose)


def actx(inputs, outputs, redeemer=ADD, datum=DAT, purpose=None, signers=(OWNER,)):
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs), signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


def batch_in(qty, policy=BCS, name=BTN):
    toks = ((policy, name, qty),) if qty else ()
    return C.Constr(0, (C.tx_out_ref(TXID2, 0),
                        C.Constr(0, (addr(pkh=STRANGER), value(2_000_000, toks), NODATUM, C.nothing()))))


def own_in_tok(qty):
    return C.Constr(0, (C.tx_out_ref(TXID, 0),
                        farm_out(farm_script_addr(SH), 5_000_000, DAT, toks=((POL, b"LP", qty),))))


def grown(lovelace, datum=DAT, wrapper=None, addr_=None, extra=()):
    return farm_out(addr_ or farm_script_addr(SH), lovelace, datum, wrapper=wrapper, toks=extra)


OWN_IN = C.Constr(0, (C.tx_out_ref(TXID, 0), farm_out(farm_script_addr(SH), 5_000_000, DAT)))
BATCH_IN = batch_in(1)
PLAIN_IN = batch_in(0)
P2_DATUM = C.Constr(0, (C.i(1),))
CONT = farm_out(farm_script_addr(SH), 5_000_000, DAT)
CHANGE = farm_out(C.ledger_address(OWNER), 1_000_000)
TOKS4 = tuple((POL, b"T%d" % k, 1) for k in range(4))
TOKS5 = tuple((POL, b"T%d" % k, 1) for k in range(5))
TOKS5_2POL = ((POL, b"T0", 1), (POL, b"T1", 1), (POL, b"T2", 1), (POL2, b"T0", 1), (POL2, b"T1", 1))

cases = [
    ("terminate owner signs", ctx([OWNER], TERMINATE), DAT, TERMINATE, "accept", "accept"),  # YieldFarming.hs:80-91,129-134 Terminate arm of YieldFarmRedeemer
    ("terminate stranger signs", ctx([STRANGER], TERMINATE), DAT, TERMINATE, "reject", "reject"),  # YieldFarming.hs:129-134
    ("harvest owner signs, no continuation output", ctx([OWNER], HARVEST), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:136-154
    ("harvest stranger signs", ctx([STRANGER], HARVEST), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:136-154
    ("add-rewards degenerate (no outputs, no auth input)", ctx([OWNER], ADD), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:156-175
    ("minting purpose", ctx([OWNER], TERMINATE, purpose=MINT), DAT, TERMINATE, "reject", "reject"),  # YieldFarming.hs:179
    ("harvest P1 pubkey output to OWNER with inline farm datum, no continuation", hctx([OWNER], [farm_out(C.ledger_address(OWNER), 2_000_000, DAT)]), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:144-145,153
    ("harvest P2 pubkey output to OWNER with inline Constr 0 [I 1], no continuation", hctx([OWNER], [farm_out(C.ledger_address(OWNER), 2_000_000, P2_DATUM)]), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:144-145,153
    ("harvest P3 continuation at script address with identical inline datum", hctx([OWNER], [CONT]), DAT, HARVEST, "accept", "accept"),  # YieldFarming.hs:149-154
    ("harvest P4 P3 plus undatumed change to OWNER", hctx([OWNER], [CONT, CHANGE]), DAT, HARVEST, "accept", "accept"),  # YieldFarming.hs:149-154
    ("terminate script-credential owner", hctx([OWNER, SH], [], redeemer=TERMINATE, datum=DAT_SCRIPT_OWNER), DAT_SCRIPT_OWNER, TERMINATE, "reject", "reject"),  # YieldFarming.hs:132
    ("harvest ownIndex 1 selects the change output", hctx([OWNER], [CONT, CHANGE], redeemer=HARVEST1), DAT, HARVEST1, "reject", "reject"),  # YieldFarming.hs:144-145
    ("harvest continuation datum differs", hctx([OWNER], [farm_out(farm_script_addr(SH), 5_000_000, DAT_TN)]), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:153
    ("harvest continuation address adds a staking credential", hctx([OWNER], [farm_out(farm_script_addr(SH, STAKE), 5_000_000, DAT)]), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:153
    ("harvest ownIndex 1 selects the continuation after a change output", hctx([OWNER], [CHANGE, CONT], redeemer=HARVEST1), DAT, HARVEST1, "accept", "accept"),  # YieldFarming.hs:149-154
    ("harvest input and continuation share a staking credential", hctx([OWNER], [farm_out(farm_script_addr(SH, STAKE), 5_000_000, DAT)], own_addr=farm_script_addr(SH, STAKE)), DAT, HARVEST, "accept", "accept"),  # YieldFarming.hs:153
    ("harvest stranger signs with a valid continuation", hctx([STRANGER], [CONT]), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:151
    ("harvest script-credential owner with a valid continuation", hctx([OWNER, SH], [farm_out(farm_script_addr(SH), 5_000_000, DAT_SCRIPT_OWNER)], datum=DAT_SCRIPT_OWNER), DAT_SCRIPT_OWNER, HARVEST, "reject", "reject"),  # YieldFarming.hs:152
    ("harvest ownIndex -1", hctx([OWNER], [CONT], redeemer=HARVEST_NEG), DAT, HARVEST_NEG, "reject", "reject"),  # YieldFarming.hs:145
    ("harvest ownIndex past the outputs", hctx([OWNER], [CONT], redeemer=HARVEST9), DAT, HARVEST9, "reject", "reject"),  # YieldFarming.hs:145
    ("harvest continuation hash datum on input and output", hctx([OWNER], [farm_out(farm_script_addr(SH), 5_000_000, wrapper=HASHED)], in_datum_wrapper=HASHED, datums=HASH_WITNESS), DAT, HARVEST, "accept", "accept"),  # YieldFarming.hs:153
    ("harvest continuation with no datum while input has inline", hctx([OWNER], [farm_out(farm_script_addr(SH), 5_000_000)]), DAT, HARVEST, "reject", "reject"),  # YieldFarming.hs:153
    ("harvest datum-less spend", hctx([OWNER], [CONT], datum=None), None, HARVEST, "reject", "reject"),  # YieldFarming.hs:146-147
    ("terminate datum-less spend", ctx([OWNER], TERMINATE, datum_obj=None), None, TERMINATE, "reject", "reject"),  # YieldFarming.hs:133
    ("terminate owner address carries a staking credential", hctx([OWNER], [], redeemer=TERMINATE, datum=DAT_STAKED_OWNER), DAT_STAKED_OWNER, TERMINATE, "accept", "accept"),  # YieldFarming.hs:133-134
    ("terminate datum with a trailing field", hctx([OWNER], [], redeemer=TERMINATE, datum=DAT_X), DAT_X, TERMINATE, "accept", "accept"),  # YieldFarming.hs:49-56,133-134 datum decode ignores trailing fields
    ("terminate mistyped lpCS and lpTN are never read", hctx([OWNER], [], redeemer=TERMINATE, datum=DAT_MISTYPED), DAT_MISTYPED, TERMINATE, "accept", "accept"),  # YieldFarming.hs:49-56,146-147 lpCS/lpTN are never read
    ("terminate owner not among several signers", ctx([STRANGER, SH], TERMINATE), DAT, TERMINATE, "reject", "reject"),  # YieldFarming.hs:134
    ("terminate owner among several signers", ctx([STRANGER, OWNER], TERMINATE), DAT, TERMINATE, "accept", "accept"),  # YieldFarming.hs:134
    ("add-rewards accept: batcher token, same datum and address, ada grows", actx([OWN_IN, BATCH_IN], [grown(6_000_000)]), DAT, ADD, "accept", "accept"),  # YieldFarming.hs:171-175
    ("add-rewards unsigned accept (no signature gate)", actx([OWN_IN, BATCH_IN], [grown(6_000_000)], signers=[]), DAT, ADD, "accept", "accept"),  # YieldFarming.hs:171-175
    ("add-rewards authIndex input has no batcher token", actx([OWN_IN, PLAIN_IN], [grown(6_000_000)]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:173
    ("add-rewards batcher token quantity 2", actx([OWN_IN, batch_in(2)], [grown(6_000_000)]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:173
    ("add-rewards authIndex out of range", actx([OWN_IN, BATCH_IN], [grown(6_000_000)], redeemer=ADD_AUTH9), DAT, ADD_AUTH9, "reject", "reject"),  # YieldFarming.hs:173
    ("add-rewards authIndex -1", actx([OWN_IN, BATCH_IN], [grown(6_000_000)], redeemer=ADD_AUTH_NEG), DAT, ADD_AUTH_NEG, "reject", "reject"),  # YieldFarming.hs:173
    ("add-rewards foreign token of the same name", actx([OWN_IN, batch_in(1, policy=OTHER_POL)], [grown(6_000_000)]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:173
    ("add-rewards same policy other token name", actx([OWN_IN, batch_in(1, name=b'ZZ')], [grown(6_000_000)]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:173
    ("add-rewards ada equal (not strictly greater)", actx([OWN_IN, BATCH_IN], [grown(5_000_000)]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:172
    ("add-rewards ada decreases", actx([OWN_IN, BATCH_IN], [grown(4_000_000)]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:172
    ("add-rewards output datum differs", actx([OWN_IN, BATCH_IN], [grown(6_000_000, datum=DAT_TN)]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:172
    ("add-rewards output without datum", actx([OWN_IN, BATCH_IN], [grown(6_000_000, datum=NODATUM)]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:172
    ("add-rewards output address differs", actx([OWN_IN, BATCH_IN], [grown(6_000_000, addr_=farm_script_addr(OTHER_SH))]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:172
    ("add-rewards output address staking part differs", actx([OWN_IN, BATCH_IN], [grown(6_000_000, addr_=farm_script_addr(SH, STAKE))]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:172
    ("add-rewards ownIndex selects a foreign input", actx([OWN_IN, BATCH_IN], [grown(6_000_000), grown(6_000_000)], redeemer=ADD_OWN1), DAT, ADD_OWN1, "reject", "reject"),  # YieldFarming.hs:171
    ("add-rewards reordered inputs, own at index 1", actx([BATCH_IN, OWN_IN], [CHANGE, grown(6_000_000)], redeemer=ADD_REORDER), DAT, ADD_REORDER, "accept", "accept"),  # YieldFarming.hs:164-175
    ("add-rewards reordered inputs, ownIndex still 0", actx([BATCH_IN, OWN_IN], [grown(6_000_000)], redeemer=ADD_00), DAT, ADD_00, "reject", "reject"),  # YieldFarming.hs:171
    ("add-rewards ownIndex points past the outputs", actx([OWN_IN, BATCH_IN], [], redeemer=ADD), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:169
    ("add-rewards output at ownIndex is the change, growth sits at index 1", actx([OWN_IN, BATCH_IN], [CHANGE, grown(6_000_000)]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:169
    ("add-rewards accept: output also carries a new token", actx([OWN_IN, BATCH_IN], [grown(6_000_000, extra=((POL, b'LP', 1),))]), DAT, ADD, "accept", "accept"),  # YieldFarming.hs:172
    ("add-rewards token-bearing input, token and ada both grow", actx([own_in_tok(1), BATCH_IN], [grown(6_000_000, extra=((POL, b'LP', 2),))]), DAT, ADD, "accept", "accept"),  # YieldFarming.hs:172
    ("add-rewards token-bearing input, ada grows but token equal", actx([own_in_tok(1), BATCH_IN], [grown(6_000_000, extra=((POL, b'LP', 1),))]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:172 strict # < over every key
    ("add-rewards token-bearing input, token grows but ada equal", actx([own_in_tok(1), BATCH_IN], [grown(5_000_000, extra=((POL, b'LP', 2),))]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:172 strict # < over every key
    ("add-rewards token-bearing input, token dropped", actx([own_in_tok(1), BATCH_IN], [grown(6_000_000)]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:172
    ("add-rewards five entries (ada plus four tokens)", actx([OWN_IN, BATCH_IN], [grown(6_000_000, extra=TOKS4)]), DAT, ADD, "accept", "accept"),  # YieldFarming.hs:172 countOfUniqueTokens <= 5
    ("add-rewards six entries (ada plus five tokens)", actx([OWN_IN, BATCH_IN], [grown(6_000_000, extra=TOKS5)]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:172 countOfUniqueTokens <= 5
    ("add-rewards six entries over two policies", actx([OWN_IN, BATCH_IN], [grown(6_000_000, extra=TOKS5_2POL)]), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:37-47,172
    ("add-rewards minting purpose", actx([OWN_IN, BATCH_IN], [grown(6_000_000)], purpose=MINT), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:166
    ("add-rewards rewarding purpose", actx([OWN_IN, BATCH_IN], [grown(6_000_000)], purpose=C.rewarding_script_info()), DAT, ADD, "reject", "reject"),  # YieldFarming.hs:166
    ("add-rewards datum-less spend (AddRewards never reads the datum)", actx([OWN_IN, BATCH_IN], [grown(6_000_000)], datum=None), None, ADD, "accept", "accept"),  # YieldFarming.hs:166-175 the AddRewards arm never reads its datum argument
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
