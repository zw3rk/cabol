# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-162-plinth-plutarch-comparison-guardrail-pro
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/Constitution/Contracts/ConstitutionSorted.hs
#   fetched blob sha: df507da29ef4b8b6e6d370e617e40400681f8954 (origin: github; bytes fetched at the pinned commit)
#   source sha256: ab554403149833dee4d37843488dbdaff4865f5e6d817bde5b43057faeb4bcdc (== SOURCE.md / .abas header)
# DEPLOYMENT: the source validator is applied to the guardrail configuration as a PData parameter
# (ConstitutionSorted.hs:272-275); PARAMETER Config is bound from the --params sidecar (Plutus Data
# CBOR hex, written next to the compiled artifact by this battery). The battery instantiates a strictly
# ascending configuration of eleven entries over ids 1, 2, 3, 4, 5, 8, 10, 11, 12, 13, 14 covering
# ParamInteger, ParamRational, ParamList (to three nesting levels) and ParamAny, with the wire shapes of
# Constitution/Types/ConstitutionConfig.hs (sha256 77615f26ce3caac216592a0f54da79853190cac465f17b99a324c74d5422f5b4;
# a library file outside the pinned source, read as the original's own type definitions).
# WIRE SHAPE (verified row-by-row against the fetched original ConstitutionSorted.hs; one cite per row):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (a proposing script has no datum; mkConstitutionValidator takes the configuration and the context only, ConstitutionSorted.hs:272-276)
#   redeemer: none (the validator takes the applied configuration and the context and never reads a redeemer, ConstitutionSorted.hs:272-276; any shape is admitted on both sides)
# WIRE-DATUM: none @ ConstitutionSorted.hs:272-276
# WIRE-REDEEMER: Constr(tags=0;arity=0)|int @ ConstitutionSorted.hs:272-276
#   row 1: ConstitutionSorted.hs:228
#   row 2: ConstitutionSorted.hs:213-221
#   row 3: ConstitutionSorted.hs:56
#   row 4: ConstitutionSorted.hs:57
#   row 5: ConstitutionSorted.hs:56
#   row 6: ConstitutionSorted.hs:57
#   row 7: ConstitutionSorted.hs:161
#   row 8: ConstitutionSorted.hs:58
#   row 9: ConstitutionSorted.hs:58
#   row 10: ConstitutionSorted.hs:58
#   row 11: ConstitutionSorted.hs:110-112
#   row 12: ConstitutionSorted.hs:110-112
#   row 13: ConstitutionSorted.hs:111
#   row 14: ConstitutionSorted.hs:110
#   row 15: ConstitutionSorted.hs:111
#   row 16: ConstitutionSorted.hs:110
#   row 17: ConstitutionSorted.hs:163-165
#   row 18: ConstitutionSorted.hs:110
#   row 19: ConstitutionSorted.hs:164-165
#   row 20: ConstitutionSorted.hs:163
#   row 21: ConstitutionSorted.hs:167-186
#   row 22: ConstitutionSorted.hs:56
#   row 23: ConstitutionSorted.hs:181
#   row 24: ConstitutionSorted.hs:184
#   row 25: ConstitutionSorted.hs:168
#   row 26: ConstitutionSorted.hs:174-179
#   row 27: ConstitutionSorted.hs:57
#   row 28: ConstitutionSorted.hs:58
#   row 29: ConstitutionSorted.hs:184
#   row 30: ConstitutionSorted.hs:187
#   row 31: ConstitutionSorted.hs:187
#   row 32: ConstitutionSorted.hs:87
#   row 33: ConstitutionSorted.hs:65
#   row 34: ConstitutionSorted.hs:184
#   row 35: ConstitutionSorted.hs:184
#   row 36: ConstitutionSorted.hs:112
#   row 37: ConstitutionSorted.hs:112
#   row 38: ConstitutionSorted.hs:112
#   row 39: ConstitutionSorted.hs:167-186
#   row 40: ConstitutionSorted.hs:56
#   row 41: ConstitutionSorted.hs:213-228
#   row 42: ConstitutionSorted.hs:58
#   row 43: ConstitutionSorted.hs:56
#   row 44: ConstitutionSorted.hs:222-224
#   row 45: ConstitutionSorted.hs:225
#   row 46: ConstitutionSorted.hs:222-225
#   row 47: ConstitutionSorted.hs:231
#   row 48: ConstitutionSorted.hs:231
#   row 49: ConstitutionSorted.hs:225
#   row 50: ConstitutionSorted.hs:225
#   row 51: ConstitutionSorted.hs:256
#   row 52: ConstitutionSorted.hs:211
#   row 53: ConstitutionSorted.hs:260
#   row 54: ConstitutionSorted.hs:256
#   row 55: ConstitutionSorted.hs:263
#   row 56: ConstitutionSorted.hs:263
#   row 57: ConstitutionSorted.hs:263
#   row 58: ConstitutionSorted.hs:265
#   row 59: ConstitutionSorted.hs:265
#   row 60: ConstitutionSorted.hs:265
#   row 61: ConstitutionSorted.hs:265
#   row 62: ConstitutionSorted.hs:265
#   row 63: ConstitutionSorted.hs:272-276
#   row 64: ConstitutionSorted.hs:246-250
#   row 65: ConstitutionSorted.hs:246-250
#   row 66: ConstitutionSorted.hs:266
#   row 67: ConstitutionSorted.hs:266
#   row 68: ConstitutionSorted.hs:266
#   row 69: ConstitutionSorted.hs:266
#   row 70: ConstitutionSorted.hs:266
#!/usr/bin/env python3
"""Battery CU-162 Plutarch constitution guardrail (Wave 3d-3 open-world re-expression).

Oracle: pinned ConstitutionSorted.hs @ e215326611. A PROPOSING script accepts a
TreasuryWithdrawals action outright and a ParameterChange action only when its
changed parameters merge-join the configuration (strictly ascending ids, each
value passing its ParamValue predicate); every other action and every other
purpose rejects. The action is read from the ScriptInfo's ProposalProcedure
(:246-250), never from the transaction's proposal list. Disclosed
differences: none (0 rows).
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
UNIT = "CU-162-plinth-plutarch-comparison-guardrail-pro"
TAG = "cu162"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(W, "_build", "adabasic-corpus", UNIT)

TXID = bytes.fromhex("cd" * 32)
RED = C.Constr(0, ())
I, BS = C.i, C.b


def L(xs):
    return C.List(tuple(xs))


def M(ps):
    return C.Map(tuple(ps))


nothing = C.nothing()
CRED = C.pubkey_credential(bytes(28))


# ---- configuration wire shapes (ConstitutionConfig.hs:24-48, 101-164)
def pk(k):
    return C.Constr(k, ())


MIN, MAX, NEQ = pk(0), pk(1), pk(2)


def ientry(key, exps):
    return C.Constr(0, (key, L([I(e) for e in exps])))


def pint(entries):
    return C.Constr(0, (L(entries),))


def rentry(key, pairs):
    return C.Constr(0, (key, L([C.Constr(0, (I(n), I(d))) for n, d in pairs])))


def prat(entries):
    return C.Constr(1, (L(entries),))


def plist(pvs):
    return C.Constr(2, (L(pvs),))


PANY = C.Constr(3, ())


def centry(pid, pv):
    return C.Constr(0, (I(pid), pv))


CONFIG = L([
    centry(1, pint([ientry(MIN, [10]), ientry(MAX, [100])])),
    centry(2, pint([ientry(NEQ, [7, 8])])),
    centry(3, prat([rentry(MIN, [(1, 10)]), rentry(MAX, [(1, 2)])])),
    centry(4, plist([pint([ientry(MIN, [0])]), PANY])),
    centry(5, plist([plist([pint([ientry(MAX, [10])])]), pint([ientry(NEQ, [5])])])),
    centry(8, PANY),
    centry(10, pint([])),
    centry(11, pint([ientry(MIN, [])])),
    centry(12, plist([])),
    centry(13, prat([rentry(NEQ, [(1, 3), (2, 6)])])),
    centry(14, plist([plist([plist([pint([ientry(MIN, [1])])])])])),
])


def _head(major, n):
    if n < 24:
        return bytes([(major << 5) | n])
    if n < 256:
        return bytes([(major << 5) | 24, n])
    if n < 65536:
        return bytes([(major << 5) | 25]) + n.to_bytes(2, "big")
    return bytes([(major << 5) | 26]) + n.to_bytes(4, "big")


def cbor(d):
    """Plutus Data CBOR (CIP-0042 constr tags, indefinite non-empty lists)."""
    if isinstance(d, C.Integer):
        return _head(0, d.value) if d.value >= 0 else _head(1, -1 - d.value)
    if isinstance(d, C.Bytes):
        return _head(2, len(d.value)) + d.value
    if isinstance(d, C.List):
        return (b"\x9f" + b"".join(cbor(x) for x in d.items) + b"\xff") if d.items else b"\x80"
    if isinstance(d, C.Map):
        return _head(5, len(d.pairs)) + b"".join(cbor(a) + cbor(b) for a, b in d.pairs)
    lst = (b"\x9f" + b"".join(cbor(x) for x in d.fields) + b"\xff") if d.fields else b"\x80"
    assert 0 <= d.tag <= 6
    return _head(6, 121 + d.tag) + lst


def sidecar_text():
    return json.dumps({"params": [{"data": cbor(CONFIG).hex(), "name": "config"}]}, sort_keys=True)


# ---- governance actions and contexts
def action(tag, fields):
    return C.Constr(tag, tuple(fields))


def pc_raw(changed):
    return action(0, [nothing, changed, nothing])


def tw(pairs):
    return action(2, [M(pairs), nothing])


def procedure(act):
    return C.proposal_procedure(1_000_000, bytes(28), act)


def ctx_of(act, redeemer=RED, info=None, tx_proposals=None):
    proc = procedure(act)
    acts = tx_proposals if tx_proposals is not None else [act]
    ti = C.tx_info(proposals=[procedure(a) for a in acts], tx_id=TXID)
    return C.script_context(ti, redeemer, info or C.proposing_script_info(0, proc))


def pc(changed, prev=False, guard=False, redeemer=RED, tx_bad=False, tx_good=False):
    act = action(0, [C.just(C.Constr(0, (BS(TXID), I(0)))) if prev else nothing,
                     M([(I(k), v) for k, v in changed]),
                     C.just(BS(bytes(28))) if guard else nothing])
    tx = None
    if tx_bad:
        tx = [pc_raw(M([(I(1), I(5))]))]
    if tx_good:
        tx = [pc_raw(M([(I(1), I(50))]))]
    return ctx_of(act, redeemer, tx_proposals=tx)


def info_ctx(info):
    return ctx_of(pc_raw(M([])), info=info)


cases = [
    ("empty changed parameters", pc([]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:228 ParameterChange with an empty changed map, cparams exhausted: both ACCEPT
    ("id 1 in range", pc([(1, I(50))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:213-221 id 1 value 50 within [10, 100], then both lists end: both ACCEPT
    ("id 1 at inclusive minimum", pc([(1, I(10))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:56 MinValue 10 <= 10: both ACCEPT
    ("id 1 at inclusive maximum", pc([(1, I(100))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:57 MaxValue 100 >= 100: both ACCEPT
    ("id 1 below minimum", pc([(1, I(9))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:56 MinValue 10 <= 9 false: both REJECT
    ("id 1 above maximum", pc([(1, I(101))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:57 MaxValue 100 >= 101 false: both REJECT
    ("id 1 not an integer", pc([(1, BS(b'\xaa'))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:161 pasInt on bytes traps: both REJECT
    ("id 2 differs from both excluded values", pc([(2, I(9))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:58, ConstitutionSorted.hs:61-63 NotEqual 7 and 8 both hold: both ACCEPT
    ("id 2 equals first excluded value", pc([(2, I(7))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:58 NotEqual 7 fails: both REJECT
    ("id 2 equals second excluded value", pc([(2, I(8))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:58, ConstitutionSorted.hs:61-63 the second expected value is checked too: both REJECT
    ("id 3 rational inside bounds", pc([(3, L([I(1), I(5)]))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:110-112 1/5 within [1/10, 1/2] by cross-multiplication: both ACCEPT
    ("id 3 rational unnormalised", pc([(3, L([I(2), I(10)]))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:110-112 2/10 compared without normalisation: both ACCEPT
    ("id 3 rational at upper bound", pc([(3, L([I(1), I(2)]))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:111 MaxValue 1/2 >= 1/2: both ACCEPT
    ("id 3 rational at lower bound", pc([(3, L([I(1), I(10)]))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:110 MinValue 1/10 <= 1/10: both ACCEPT
    ("id 3 rational above maximum", pc([(3, L([I(3), I(5)]))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:111 MaxValue 1/2 >= 3/5 false: both REJECT
    ("id 3 rational below minimum", pc([(3, L([I(1), I(20)]))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:110 MinValue 1/10 <= 1/20 false: both REJECT
    ("id 3 rational extra list element ignored", pc([(3, L([I(1), I(5), I(99)]))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:163-165 only head and head of tail are read: both ACCEPT
    ("id 3 rational negative operands, no sign handling", pc([(3, L([I(-1), I(-5)]))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:110 cross-multiplication -5 <= -10 false: both REJECT
    ("id 3 rational one element", pc([(3, L([I(1)]))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:164-165 head of tail of a one-element list traps: both REJECT
    ("id 3 value is an integer, not a list", pc([(3, I(1))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:163 pasList on an integer traps: both REJECT
    ("id 4 list of two valid elements", pc([(4, L([I(3), BS(b'\xaa')]))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:167-186 Min 0 holds, ParamAny takes anything: both ACCEPT
    ("id 4 first element below minimum", pc([(4, L([I(-1), I(2)]))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:56, ConstitutionSorted.hs:174-179 elementwise validation fails on the first element: both REJECT
    ("id 4 actuals exhausted mid-pair", pc([(4, L([I(3)]))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:181 pv remains, actuals empty: both REJECT
    ("id 4 extra actual element", pc([(4, L([I(3), I(4), I(5)]))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:184 pvs exhausted, actuals non-empty: both REJECT
    ("id 4 value is not a list", pc([(4, I(3))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:168 pasList on an integer traps: both REJECT
    ("id 5 nested lists valid", pc([(5, L([L([I(7)]), I(6)]))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:174-179 inner Max 10 >= 7, NotEqual 5 holds for 6: both ACCEPT
    ("id 5 inner element above maximum", pc([(5, L([L([I(11)]), I(6)]))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:57 inner MaxValue 10 >= 11 false: both REJECT
    ("id 5 second element equals excluded value", pc([(5, L([L([I(7)]), I(5)]))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:58 NotEqual 5 fails: both REJECT
    ("id 5 inner length mismatch", pc([(5, L([L([I(7), I(8)]), I(6)]))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:184 inner pvs exhausted, inner actuals non-empty: both REJECT
    ("id 8 ParamAny integer", pc([(8, I(123456))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:187 ParamAny holds for any value: both ACCEPT
    ("id 8 ParamAny bytes", pc([(8, BS(b'abc'))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:187 ParamAny holds for any value: both ACCEPT
    ("id 10 no predicates", pc([(10, I(42))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:87 empty predicate list is vacuously true: both ACCEPT
    ("id 11 empty expected list", pc([(11, I(0))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:65 empty expected list is vacuously true: both ACCEPT
    ("id 12 empty list both sides", pc([(12, L([]))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:184 pvs empty and actuals empty: pnull actuals: both ACCEPT
    ("id 12 empty pvs, non-empty actuals", pc([(12, L([I(1)]))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:184 pvs empty, actuals non-empty: both REJECT
    ("id 13 rational NotEqual both pairs differ", pc([(13, L([I(1), I(2)]))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:112, ConstitutionSorted.hs:120-121 1/2 differs from 1/3 and from 2/6: both ACCEPT
    ("id 13 rational equals first pair", pc([(13, L([I(1), I(3)]))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:112 1*3 == 1*3: both REJECT
    ("id 13 rational equals second pair unnormalised", pc([(13, L([I(3), I(9)]))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:112, ConstitutionSorted.hs:114-118 2*9 == 3*6 on the second pair: both REJECT
    ("id 14 three nested list levels valid", pc([(14, L([L([L([I(5)])])]))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:167-186 Min 1 <= 5 through three ParamList levels: both ACCEPT
    ("id 14 three nested list levels invalid", pc([(14, L([L([L([I(0)])])]))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:56 Min 1 <= 0 false at the innermost level: both REJECT
    ("ids 1, 3 and 8 all valid", pc([(1, I(50)), (3, L([I(1), I(5)])), (8, I(0))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:213-228 merge-join advances both sides on each equal id: both ACCEPT
    ("ids 1, 2 with the second invalid", pc([(1, I(50)), (2, I(7))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:58, ConstitutionSorted.hs:218-221 the conjunction fails on the second changed parameter: both REJECT
    ("ids 1, 2 with the first invalid", pc([(1, I(5)), (2, I(9))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:56, ConstitutionSorted.hs:215-218 the first changed parameter already fails: both REJECT
    ("only the last config id changed", pc([(14, L([L([L([I(5)])])]))]), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:222-224 thirteen unchanged config entries are skipped: both ACCEPT
    ("id 0 below the first config id", pc([(0, I(1))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:225 changed id below the config id is unsanctioned: both REJECT
    ("id 6 between config ids 5 and 8", pc([(6, I(1))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:222-225 skip entry 5, then 6 < 8 fails: both REJECT
    ("id 99 beyond the last config id", pc([(99, I(1))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:231 config exhausted with a changed parameter left: both REJECT
    ("valid id 1 then unknown id 99", pc([(1, I(50)), (99, I(1))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:231 config exhausted after id 1 with id 99 left: both REJECT
    ("changed ids descending", pc([(3, L([I(1), I(5)])), (1, I(50))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:225 after id 3 the pointer is past id 1, which fails: both REJECT
    ("duplicate changed id", pc([(1, I(50)), (1, I(60))]), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:225 after id 1 matched, the second id 1 sits below the next config id: both REJECT
    ("ParameterChange with previous action id and guardrail script", pc([(1, I(50))], prev=True, guard=True), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:256 fields 0 and 2 are never read: both ACCEPT
    ("ParameterChange key is not an integer", ctx_of(pc_raw(M([(BS(b'\x01'), I(5))]))), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:211 pfromData on a bytes key traps: both REJECT
    ("ParameterChange field 1 is not a map", ctx_of(pc_raw(L([]))), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:260 pasMap on a list traps: both REJECT
    ("ParameterChange with one field", ctx_of(action(0, [nothing])), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:256 phead of ptail of a one-field list traps: both REJECT
    ("treasury withdrawals", ctx_of(tw([(CRED, I(5))])), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:263 TreasuryWithdrawals is accepted outright: both ACCEPT
    ("treasury withdrawals, empty map", ctx_of(tw([])), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:263 TreasuryWithdrawals is accepted outright: both ACCEPT
    ("treasury withdrawals with no fields", ctx_of(action(2, [])), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:263 only the constructor index is read: both ACCEPT
    ("info action", ctx_of(action(6, [])), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:265 InfoAction index 6 is not 0 or 2: both REJECT
    ("hard fork initiation", ctx_of(action(1, [nothing, I(0)])), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:265 index 1 is not 0 or 2: both REJECT
    ("no confidence", ctx_of(action(3, [nothing])), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:265 index 3 is not 0 or 2: both REJECT
    ("new constitution", ctx_of(action(5, [nothing, I(0)])), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:265 index 5 is not 0 or 2: both REJECT
    ("unknown action index 9", ctx_of(action(9, [])), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:265 any other index is perror: both REJECT
    ("redeemer ignored, integer redeemer", pc([(1, I(50))], redeemer=I(99)), None, I(99), "accept", "accept"),  # ConstitutionSorted.hs:272-276 the redeemer is never read: both ACCEPT
    ("script info proposal wins over tx proposals, valid script info", pc([(1, I(50))], tx_bad=True), None, RED, "accept", "accept"),  # ConstitutionSorted.hs:246-250 the action comes from the ScriptInfo, not txInfo proposals: both ACCEPT
    ("script info proposal wins over tx proposals, invalid script info", pc([(1, I(5))], tx_good=True), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:246-250 an invalid ScriptInfo action rejects despite a valid tx proposal: both REJECT
    ("spending purpose", info_ctx(C.spending_script_info(TXID, 0, None)), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:266 non-proposing ScriptInfo is perror: both REJECT
    ("minting purpose", info_ctx(C.minting_script_info(bytes(28))), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:266 non-proposing ScriptInfo is perror: both REJECT
    ("rewarding purpose", info_ctx(C.rewarding_script_info()), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:266 non-proposing ScriptInfo is perror: both REJECT
    ("certifying purpose", info_ctx(C.certifying_script_info()), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:266 non-proposing ScriptInfo is perror: both REJECT
    ("voting purpose", info_ctx(C.voting_script_info()), None, RED, "reject", "reject"),  # ConstitutionSorted.hs:266 non-proposing ScriptInfo is perror: both REJECT
]


os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu162.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"Config": cbor(CONFIG).hex()}, _f)

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
