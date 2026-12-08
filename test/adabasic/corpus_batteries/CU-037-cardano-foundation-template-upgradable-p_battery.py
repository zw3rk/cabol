# PROVENANCE (Wave 3d-3, open-world re-expression; mechanically checked):
#   unit: CU-037-cardano-foundation-template-upgradable-p
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : upgradable-proxy/onchain/aiken/validators/proxy.ak
#   fetched blob sha: fbf52b01a7ba9bd62160808d24aeba30ecd99490 (origin: github; == ledger original.blob_sha)
#   source sha256: 5e48a45e893c52eb60b3981f3cbc75f3089615aad415b17c6095a085e6b3771a (== SOURCE.md / .abas header)
# DEPLOYMENT (disclosed instantiation): the source validator is parameterised over
# utxo_ref: OutputReference (proxy.ak:37); the artifact applies the seed as the
# SeedTxId / SeedIdx pair from the --params sidecar generated at runtime (seed index
# 105: a three-digit decimal with an inner zero).
# WIRE SHAPE (verified row-by-row against the fetched original
# proxy.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: proxy.ak:27-30 KIND Constr 0 [script_pointer: bytes, script_owner: bytes] (ProxyDatum; the spent state UTxO's inline datum is the ScriptInfo datum on UPDATE rows, the spend handler reads none, :151)
#   redeemer: proxy.ak:22-35 KIND ProxyMintRedeemer MINT = Constr 0 | INIT = Constr 1 (:22-25), ProxySpendRedeemer SPEND = Constr 0 | UPDATE = Constr 1 (:32-35), all nullary
# WIRE-DATUM: Constr(tags=0;arity=2)|none @ proxy.ak:27-30
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0) @ proxy.ak:22-35
#   row 1: proxy.ak:67-100
#   row 2: proxy.ak:68-69
#   row 3: proxy.ak:97
#   row 4: proxy.ak:91-95
#   row 5: proxy.ak:92
#   row 6: proxy.ak:98
#   row 7: proxy.ak:98
#   row 8: proxy.ak:96
#   row 9: proxy.ak:74
#   row 10: proxy.ak:74-77
#   row 11: proxy.ak:83
#   row 12: proxy.ak:27-30
#   row 13: proxy.ak:91-97
#   row 14: proxy.ak:74-77
#   row 15: proxy.ak:86-88
#   row 16: proxy.ak:105-146
#   row 17: proxy.ak:140
#   row 18: proxy.ak:140
#   row 19: proxy.ak:141-144
#   row 20: proxy.ak:143
#   row 21: proxy.ak:143
#   row 22: proxy.ak:133
#   row 23: proxy.ak:124-129
#   row 24: proxy.ak:128
#   row 25: proxy.ak:128
#   row 26: proxy.ak:133-135
#   row 27: proxy.ak:133-135
#   row 28: proxy.ak:134
#   row 29: proxy.ak:135
#   row 30: proxy.ak:241-274
#   row 31: proxy.ak:267-268
#   row 32: proxy.ak:269-272
#   row 33: proxy.ak:271
#   row 34: proxy.ak:261
#   row 35: proxy.ak:166
#   row 36: proxy.ak:166
#   row 37: proxy.ak:194-236
#   row 38: proxy.ak:231-234
#   row 39: proxy.ak:231-234
#   row 40: proxy.ak:230
#   row 41: proxy.ak:230
#   row 42: proxy.ak:229
#   row 43: proxy.ak:195-212
#   row 44: proxy.ak:209
#   row 45: proxy.ak:209
#   row 46: proxy.ak:195-212
#   row 47: proxy.ak:195-216
#   row 48: proxy.ak:216
#   row 49: proxy.ak:217-220
#   row 50: proxy.ak:222
#   row 51: proxy.ak:222
#   row 52: proxy.ak:22-25
#   row 53: proxy.ak:32-35
#   row 54: proxy.ak:278-280
#!/usr/bin/env python3
"""Battery CU-037 upgradable proxy (Wave 3d-3 open-world re-expression).

Oracle: pinned proxy.ak @ cbc86fc5d. The state UTxO holds a unique state
token whose name is sha3_256(seed txid ++ decimal(seed index)); INIT
bootstraps it, MINT and SPEND delegate to the withdrawal of the script
pointed at by the state datum, UPDATE rotates the datum (the new owner must
co-sign). The spend handler's own datum is never read (:151).
The Aiken original was NOT executed on this wire: every <orig> verdict is
derived from the cited proxy.ak lines (the row inventory follows the CardaLog
sibling battery, each verdict re-derived from the source). Dual-verdict
rows: (name, data, datum, redeemer, orig, art).
"""
import hashlib
import json
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-037-cardano-foundation-template-upgradable-p"
TAG = "cu037"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

P = bytes.fromhex("70" * 28)
OTHER = bytes.fromhex("71" * 28)
LOGIC = bytes.fromhex("1e" * 28)
LOGIC2 = bytes.fromhex("2e" * 28)
OWNER = bytes.fromhex("0a" * 28)
NEWOWNER = bytes.fromhex("0b" * 28)
STRANGER = bytes.fromhex("0d" * 28)
STAKE_H = bytes.fromhex("55" * 28)
SEED_TX = bytes.fromhex("aa" * 32)
SEED_IDX = 105
TXID = bytes.fromhex("77" * 32)
OWN_TX = bytes.fromhex("11" * 32)
NAME = hashlib.sha3_256(SEED_TX + b"105").digest()
NO_DATUM = C.Constr(0, ())

# Deployment sidecar: the seed utxo_ref of validator proxy(utxo_ref) (:37).
os.makedirs(ART, exist_ok=True)
SIDECAR = os.path.join(ART, "cu037.params.json")
with open(SIDECAR, "w") as _f:
    json.dump({"SeedTxId": SEED_TX.hex(), "SeedIdx": SEED_IDX}, _f)


def addr(sh=P, stake=False, pubkey=False):
    st = C.just(C.Constr(0, (C.Constr(0, (C.b(STAKE_H),)),))) if stake else C.nothing()
    cred = C.Constr(0, (C.b(sh),)) if pubkey else C.Constr(1, (C.b(sh),))
    return C.Constr(0, (cred, st))


def value(lovelace, assets=()):
    by = {}
    for pol, tok, q in assets:
        by.setdefault(pol, []).append((tok, q))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in by.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def inline(d):
    return C.Constr(2, (d,))


def pdatum(ptr=LOGIC, owner=OWNER):
    return C.Constr(0, (C.b(ptr), C.b(owner)))


PDAT = pdatum()
SHORT = C.Constr(0, (C.b(LOGIC),))


def dat(kind, d):
    return {"inline": inline(d), "hash": C.Constr(1, (C.b(bytes(32)),)), "none": NO_DATUM, "short": inline(SHORT)}[kind]


def txout(a, lov, assets=(), datum=NO_DATUM):
    return C.Constr(0, (a, value(lov, assets), datum, C.nothing()))


def txin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def SC(h):
    return C.Constr(1, (C.b(h),))


def PK(h):
    return C.Constr(0, (C.b(h),))


def mint_map(entries):
    by = {}
    for pol, tok, q in entries:
        by.setdefault(pol, []).append((tok, q))
    return C.Map(tuple((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))) for pol, toks in by.items()))


def wd(ws):
    return C.Map(tuple((c, C.i(a)) for c, a in ws))


def init(seed_in=True, name=NAME, extra_mint=False, no_mint=False, signers=(OWNER,), two_outs=False,
         out_stake=False, out_token=True, datum_kind="inline", qty=1, out_name=None, noise=False):
    inputs = [txin(SEED_TX, SEED_IDX, txout(addr(OWNER, pubkey=True), 5_000_000))] if seed_in else \
        [txin(SEED_TX, SEED_IDX + 1, txout(addr(OWNER, pubkey=True), 5_000_000))]
    toks = [(P, out_name if out_name is not None else NAME, 1)] if out_token else []
    out = txout(addr(P, out_stake), 2_000_000, toks, dat(datum_kind, pdatum()))
    outs = [out] + ([txout(addr(P), 1_000_000, toks, inline(pdatum()))] if two_outs else [])
    if noise:
        outs.append(txout(addr(STRANGER, pubkey=True), 1_000_000))
    mints = [] if no_mint else [(P, name, qty)]
    if extra_mint:
        mints.append((P, b"x", 1))
    if noise:
        mints.append((OTHER, b"y", 1))
    info = C.tx_info(inputs=inputs, outputs=outs, mint=mint_map(mints), signatories=list(signers), tx_id=TXID)
    return C.script_context(info, C.Constr(1, ()), C.minting_script_info(P))


def state_ref(token=True, sh=P, stake=False, ptr=LOGIC, kind="inline", idx=0):
    toks = [(P, NAME, 1)] if token else []
    return txin(OWN_TX, 50 + idx, txout(addr(sh, stake), 2_000_000, toks, dat(kind, pdatum(ptr))))


def default_refs(ref_token, ref_sh, ref_stake, ref_datum, two_refs):
    first = state_ref(ref_token, ref_sh, ref_stake, LOGIC, ref_datum)
    if two_refs == "first_ok":
        return [first, state_ref(True, P, False, OTHER, "inline", 1)]
    if two_refs == "first_bad":
        return [state_ref(True, P, False, OTHER, "inline", 0), state_ref(True, P, False, LOGIC, "inline", 1)]
    return [first]


def mnt(withdrawals=((SC(LOGIC), 0),), refs=None, ref_token=True, ref_sh=P, ref_stake=False, two_refs=None,
        ref_datum="inline", no_mint=False, mint_name=b"dom", red=0):
    rs = default_refs(ref_token, ref_sh, ref_stake, ref_datum, two_refs) if refs is None else list(refs)
    mints = [] if no_mint else [(P, mint_name, 1)]
    info = C.tx_info(inputs=[txin(OWN_TX, 0, txout(addr(OWNER, pubkey=True), 5_000_000))], reference_inputs=rs,
                     mint=mint_map(mints), withdrawals=wd(withdrawals), tx_id=TXID)
    return C.script_context(info, C.Constr(red, ()), C.minting_script_info(P))


def spd(withdrawals=((SC(LOGIC), 0),), refs=None, own_state=False, own_pubkey=False, own_stake=False, red=0):
    rs = [state_ref()] if refs is None else list(refs)
    toks = [(P, b"asset", 3)] + ([(P, NAME, 1)] if own_state else [])
    own_out = txout(addr(OWNER if own_pubkey else P, own_stake, own_pubkey), 2_000_000, toks, NO_DATUM)
    info = C.tx_info(inputs=[txin(OWN_TX, 0, own_out)], reference_inputs=rs, withdrawals=wd(withdrawals), tx_id=TXID)
    return C.script_context(info, C.Constr(red, ()), C.spending_script_info(OWN_TX, 0, None))


def upd(signers=(OWNER,), new_owner=OWNER, own_state=True, no_out=False, out_pubkey=False, out_stake=False,
        two_outs=None, out_datum="inline", in_datum="inline"):
    toks = [(P, NAME, 1)] if own_state else [(P, b"asset", 3)]
    own = txin(OWN_TX, 0, txout(addr(P), 2_000_000, toks, dat(in_datum, pdatum())))
    good = txout(addr(OWNER if out_pubkey else P, out_stake, out_pubkey), 2_000_000, [(P, NAME, 1)],
                 dat(out_datum, pdatum(LOGIC2, new_owner)))
    outs = [] if no_out else [good]
    if two_outs == "first_ok":
        outs = [good, txout(addr(P), 1_000_000, [(P, NAME, 1)], dat("hash", pdatum()))]
    if two_outs == "first_bad":
        outs = [txout(addr(P), 1_000_000, [(P, NAME, 1)], dat("hash", pdatum())), good]
    info = C.tx_info(inputs=[own], outputs=outs, signatories=list(signers), tx_id=TXID)
    # The ScriptInfo datum of an inline-datum UTxO is that datum.
    si_datum = pdatum() if in_datum == "inline" else None
    return C.script_context(info, C.Constr(1, ()), C.spending_script_info(OWN_TX, 0, si_datum))


REWARD_CTX = C.script_context(C.tx_info(tx_id=TXID), C.Constr(0, ()), C.rewarding_script_info())

cases = [
    ("init mints the state token to the proxy output", init(), None, C.Constr(1, ()), "accept", "accept"),  # proxy.ak:67-100 seed spent, one output at the script address holding the policy, one minted name = state token name, owner signs
    ("init seed not spent", init(seed_in=False), None, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:68-69 no input is the seed outref
    ("init wrong token name", init(name=b'other'), None, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:97 minted name differs from sha3_256(seed ++ index)
    ("init two token names", init(extra_mint=True), None, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:91-95 two names minted under the policy
    ("init nothing minted", init(no_mint=True), None, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:92 no minted name
    ("init owner does not sign", init(signers=()), None, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:98 key_signed(owner) fails
    ("init stranger signs", init(signers=(STRANGER,)), None, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:98 a non-owner signs
    ("init two outputs at the script", init(two_outs=True), None, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:96 outputs_to_script length 2
    ("init output with a staking part", init(out_stake=True), None, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:74 address must equal from_script(policy), no staking part
    ("init output lacks the policy", init(out_token=False), None, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:74-77 output holds no token of the policy
    ("init output carries a datum hash", init(datum_kind='hash'), None, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:83 expect InlineDatum
    ("init output datum with one field", init(datum_kind='short'), None, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:27-30 ProxyDatum is a two-field record, the one-field datum fails expect (:84)
    ("init mints quantity five", init(qty=5), None, C.Constr(1, ()), "accept", "accept"),  # proxy.ak:91-97 the minted quantity is never read
    ("init output holds another token of the policy", init(out_name=b'dom'), None, C.Constr(1, ()), "accept", "accept"),  # proxy.ak:74-77 policies(output.value) holds the policy
    ("init with an unrelated extra output and other-policy mint", init(noise=True), None, C.Constr(1, ()), "accept", "accept"),  # proxy.ak:86-88 only tokens under this policy are read
    ("mint domain token with logic withdrawal", mnt(), None, C.Constr(0, ()), "accept", "accept"),  # proxy.ak:105-146 reference state UTxO points at the withdrawn logic script
    ("mint nothing", mnt(no_mint=True), None, C.Constr(0, ()), "accept", "accept"),  # proxy.ak:140 an empty mint contains no state token
    ("mint the state token", mnt(mint_name=NAME), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:140 the state token cannot be minted again
    ("mint without withdrawal", mnt(withdrawals=()), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:141-144 no logic withdrawal
    ("mint withdrawal from another script", mnt(withdrawals=((SC(OTHER), 0),)), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:143 the pointed script is not withdrawn from
    ("mint withdrawal from a pubkey with the logic bytes", mnt(withdrawals=((PK(LOGIC), 0),)), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:143 Script(pointer) is the key, a pubkey credential is not
    ("mint without reference input", mnt(refs=()), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:133 no pointer reference input
    ("mint reference input without the state token", mnt(ref_token=False), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:124-129 reference input lacks the state token
    ("mint reference input at another script", mnt(ref_sh=OTHER), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:128 reference input address differs from from_script(policy)
    ("mint reference input with a staking part", mnt(ref_stake=True), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:128 staking part breaks the address match
    ("mint reads the first matching reference input", mnt(two_refs='first_ok'), None, C.Constr(0, ()), "accept", "accept"),  # proxy.ak:133-135 list.head of the filter, first has the logic pointer
    ("mint ignores a later valid reference input", mnt(two_refs='first_bad'), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:133-135 the first match points at another script; head only
    ("mint reference datum is a hash", mnt(ref_datum='hash'), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:134 expect InlineDatum
    ("mint reference datum with one field", mnt(ref_datum='short'), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:135 ProxyDatum has two fields
    ("spend regular utxo with logic withdrawal", spd(), None, C.Constr(0, ()), "accept", "accept"),  # proxy.ak:241-274 non-state input, reference state UTxO points at the withdrawn logic
    ("spend the state utxo", spd(own_state=True), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:267-268 state_token_still_locked is False for the state UTxO
    ("spend without withdrawal", spd(withdrawals=()), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:269-272 no logic withdrawal
    ("spend withdrawal from another script", spd(withdrawals=((SC(OTHER), 0),)), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:271 the pointed script is not withdrawn from
    ("spend without reference input", spd(refs=()), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:261 no pointer reference input
    ("spend own input at a pubkey address", spd(own_pubkey=True), None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:166 expect Script(policy_id)
    ("spend own input with a staking part", spd(own_stake=True), None, C.Constr(0, ()), "accept", "accept"),  # proxy.ak:166 only the script credential is read
    ("update state utxo by the owner", upd(), PDAT, C.Constr(1, ()), "accept", "accept"),  # proxy.ak:194-236 state token continued, datum rewritten, old owner signs
    ("update rotating the owner, old signs only", upd(new_owner=NEWOWNER), PDAT, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:231-234 the new owner must co-sign
    ("update rotating the owner, both sign", upd(new_owner=NEWOWNER, signers=(OWNER, NEWOWNER)), PDAT, C.Constr(1, ()), "accept", "accept"),  # proxy.ak:231-234 new owner co-signs
    ("update unsigned", upd(signers=()), PDAT, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:230 key_signed(old owner) fails
    ("update signed only by the new owner", upd(new_owner=NEWOWNER, signers=(NEWOWNER,)), PDAT, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:230 the old owner must sign
    ("update a regular utxo", upd(own_state=False), PDAT, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:229 UPDATE needs the state token in the input
    ("update without a state output", upd(no_out=True), PDAT, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:195-212 no output carries the state token
    ("update state token to a pubkey address", upd(out_pubkey=True), PDAT, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:209 the output must be at from_script(policy)
    ("update state output with a staking part", upd(out_stake=True), PDAT, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:209 staking part breaks the address match
    ("update takes the first state output", upd(two_outs='first_ok'), PDAT, C.Constr(1, ()), "accept", "accept"),  # proxy.ak:195-212 list.find returns the first state output
    ("update ignores a later valid state output", upd(two_outs='first_bad'), PDAT, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:195-216 the first state output has a datum hash
    ("update output datum is a hash", upd(out_datum='hash'), PDAT, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:216 expect InlineDatum on the output
    ("update output datum with one field", upd(out_datum='short'), PDAT, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:217-220 new owner field missing
    ("update input datum is a hash", upd(in_datum='hash'), None, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:222 expect InlineDatum on the input
    ("update input datum absent", upd(in_datum='none'), None, C.Constr(1, ()), "reject", "reject"),  # proxy.ak:222 no input datum
    ("mint redeemer tag 2", mnt(red=2), None, C.Constr(2, ()), "reject", "reject"),  # proxy.ak:22-25 no such mint redeemer
    ("spend redeemer tag 2", spd(red=2), None, C.Constr(2, ()), "reject", "reject"),  # proxy.ak:32-35 no such spend redeemer
    ("rewarding purpose", REWARD_CTX, None, C.Constr(0, ()), "reject", "reject"),  # proxy.ak:278-280 else fail
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", SIDECAR])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
