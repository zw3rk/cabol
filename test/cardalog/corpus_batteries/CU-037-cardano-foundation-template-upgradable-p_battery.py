# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-037-cardano-foundation-template-upgradable-p):
#   unit: CU-037-cardano-foundation-template-upgradable-p
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : upgradable-proxy/onchain/aiken/validators/proxy.ak
#   fetched blob sha: fbf52b01a7ba9bd62160808d24aeba30ecd99490 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5e48a45e893c52eb60b3981f3cbc75f3089615aad415b17c6095a085e6b3771a (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the source validator is parameterised over utxo_ref: OutputReference (proxy.ak:37).
# The battery instantiates a seed outref (SEED_TX, index 105: a three-digit decimal with an inner zero).
# `:- param(utxo_ref, data)` is bound from this sidecar (SUB-PARAM-1; deployment configuration, never
# source literals).
# (CU-037-cardano-foundation-template-upgradable-p.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: minting+spending entry clauses, arithmetic
# decimal rendering of the seed index, sha3_256 state token name, tx_ref_input/tx_withdrawal folds,
# first-match output and reference-input selection, own-input value read).
# WIRE SHAPE (verified row-by-row against the fetched original proxy.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: record ProxyDatum {script_pointer, script_owner} = Constr 0 [bytes, bytes] (proxy.ak:27-30)
#   mint redeemer: MINT = Constr 0 [] | INIT = Constr 1 [] (proxy.ak:22-25)
#   spend redeemer: SPEND = Constr 0 [] | UPDATE = Constr 1 [] (proxy.ak:32-35)
# WIRE-DATUM: none @ proxy.ak:150-155
# WIRE-REDEEMER: Constr(tags=0..1;arity=0) @ proxy.ak:22-35 | Constr:2:0 (row 52 no such mint redeemer) @ proxy.ak:22-25 | Constr:2:0 (row 53 no such spend redeemer) @ proxy.ak:32-35
#   row 1: proxy.ak:67-100 (seed spent, one output at the script address holding the policy, one minted name = state token name, owner signs: both ACCEPT)
#   row 2: proxy.ak:68-69 (no input is the seed outref: both REJECT)
#   row 3: proxy.ak:97 (minted name differs from sha3_256(seed ++ index): both REJECT)
#   row 4: proxy.ak:91-95 (two names minted under the policy: both REJECT)
#   row 5: proxy.ak:92 (no minted name: both REJECT)
#   row 6: proxy.ak:98 (key_signed(owner) fails: both REJECT)
#   row 7: proxy.ak:98 (a non-owner signs: both REJECT)
#   row 8: proxy.ak:96 (outputs_to_script length 2: both REJECT)
#   row 9: proxy.ak:74 (address must equal from_script(policy), no staking part: both REJECT)
#   row 10: proxy.ak:74-77 (output holds no token of the policy: both REJECT)
#   row 11: proxy.ak:83 (expect InlineDatum: both REJECT)
#   row 12: proxy.ak:84 (ProxyDatum needs script_owner: both REJECT)
#   row 13: proxy.ak:91-97 (the minted quantity is never read: both ACCEPT)
#   row 14: proxy.ak:74-77 (policies(output.value) holds the policy: both ACCEPT)
#   row 15: proxy.ak:86-88 (only tokens under this policy are read: both ACCEPT)
#   row 16: proxy.ak:105-146 (reference state UTxO points at the withdrawn logic script: both ACCEPT)
#   row 17: proxy.ak:140 (an empty mint contains no state token: both ACCEPT)
#   row 18: proxy.ak:140 (the state token cannot be minted again: both REJECT)
#   row 19: proxy.ak:141-144 (no logic withdrawal: both REJECT)
#   row 20: proxy.ak:143 (the pointed script is not withdrawn from: both REJECT)
#   row 21: proxy.ak:143 (Script(pointer) is the key, a pubkey credential is not: both REJECT)
#   row 22: proxy.ak:133 (no pointer reference input: both REJECT)
#   row 23: proxy.ak:124-129 (reference input lacks the state token: both REJECT)
#   row 24: proxy.ak:128 (reference input address differs from from_script(policy): both REJECT)
#   row 25: proxy.ak:128 (staking part breaks the address match: both REJECT)
#   row 26: proxy.ak:133-135 (list.head of the filter, first has the logic pointer: both ACCEPT)
#   row 27: proxy.ak:133-135 (the first match points at another script; head only: both REJECT)
#   row 28: proxy.ak:134 (expect InlineDatum: both REJECT)
#   row 29: proxy.ak:135 (ProxyDatum has two fields: both REJECT)
#   row 30: proxy.ak:241-274 (non-state input, reference state UTxO points at the withdrawn logic: both ACCEPT)
#   row 31: proxy.ak:267-268 (state_token_still_locked is False for the state UTxO: both REJECT)
#   row 32: proxy.ak:269-272 (no logic withdrawal: both REJECT)
#   row 33: proxy.ak:271 (the pointed script is not withdrawn from: both REJECT)
#   row 34: proxy.ak:261 (no pointer reference input: both REJECT)
#   row 35: proxy.ak:166 (expect Script(policy_id): both REJECT)
#   row 36: proxy.ak:166 (only the script credential is read: both ACCEPT)
#   row 37: proxy.ak:194-236 (state token continued, datum rewritten, old owner signs: both ACCEPT)
#   row 38: proxy.ak:231-234 (the new owner must co-sign: both REJECT)
#   row 39: proxy.ak:231-234 (new owner co-signs: both ACCEPT)
#   row 40: proxy.ak:230 (key_signed(old owner) fails: both REJECT)
#   row 41: proxy.ak:230 (the old owner must sign: both REJECT)
#   row 42: proxy.ak:229 (UPDATE needs the state token in the input: both REJECT)
#   row 43: proxy.ak:195-212 (no output carries the state token: both REJECT)
#   row 44: proxy.ak:209 (the output must be at from_script(policy): both REJECT)
#   row 45: proxy.ak:209 (staking part breaks the address match: both REJECT)
#   row 46: proxy.ak:195-212 (list.find returns the first state output: both ACCEPT)
#   row 47: proxy.ak:195-216 (the first state output has a datum hash: both REJECT)
#   row 48: proxy.ak:216 (expect InlineDatum on the output: both REJECT)
#   row 49: proxy.ak:217-220 (new owner field missing: both REJECT)
#   row 50: proxy.ak:222 (expect InlineDatum on the input: both REJECT)
#   row 51: proxy.ak:222 (no input datum: both REJECT)
#   row 52: proxy.ak:22-25 (no such mint redeemer: both REJECT)
#   row 53: proxy.ak:32-35 (no such spend redeemer: both REJECT)
#   row 54: proxy.ak:278-280 (else fail: both REJECT)
"""Battery CU-037 upgradable proxy (FAITHFUL: INIT, MINT, SPEND and UPDATE legs exact).

Oracle: pinned proxy.ak @ cbc86fc5d. The state UTxO holds a unique state
token whose name is sha3_256(seed txid ++ decimal(seed index)); INIT
bootstraps it, MINT and SPEND delegate to the withdrawal of the script
pointed at by the state datum, UPDATE rotates the datum (new owner must
co-sign). The spend handler's datum is never read (:151).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import hashlib
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-037-cardano-foundation-template-upgradable-p"
TAG = "cu037"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-037-cardano-foundation-template-upgradable-p.params.json")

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
    red = C.Constr(1, ())
    return C.script_context(info, red, C.minting_script_info(P)), None, red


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
    r = C.Constr(red, ())
    return C.script_context(info, r, C.minting_script_info(P)), None, r


def spd(withdrawals=((SC(LOGIC), 0),), refs=None, own_state=False, own_pubkey=False, own_stake=False, red=0):
    rs = [state_ref()] if refs is None else list(refs)
    toks = [(P, b"asset", 3)] + ([(P, NAME, 1)] if own_state else [])
    own_out = txout(addr(OWNER if own_pubkey else P, own_stake, own_pubkey), 2_000_000, toks, NO_DATUM)
    info = C.tx_info(inputs=[txin(OWN_TX, 0, own_out)], reference_inputs=rs, withdrawals=wd(withdrawals), tx_id=TXID)
    r = C.Constr(red, ())
    return C.script_context(info, r, C.spending_script_info(OWN_TX, 0, None)), None, r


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
    r = C.Constr(1, ())
    return C.script_context(info, r, C.spending_script_info(OWN_TX, 0, None)), None, r


def row(name, ctx, datum, redeemer, verdict):
    v = "accept" if verdict == "A" else "reject"
    return (name, ctx, datum, redeemer, v, v)


REWARD_CTX = C.script_context(C.tx_info(tx_id=TXID), C.Constr(0, ()), C.rewarding_script_info())

cases = [
    row('init mints the state token to the proxy output', *init(), 'A'),
    row('init seed not spent', *init(seed_in=False), 'R'),
    row('init wrong token name', *init(name=b'other'), 'R'),
    row('init two token names', *init(extra_mint=True), 'R'),
    row('init nothing minted', *init(no_mint=True), 'R'),
    row('init owner does not sign', *init(signers=()), 'R'),
    row('init stranger signs', *init(signers=(STRANGER,)), 'R'),
    row('init two outputs at the script', *init(two_outs=True), 'R'),
    row('init output with a staking part', *init(out_stake=True), 'R'),
    row('init output lacks the policy', *init(out_token=False), 'R'),
    row('init output carries a datum hash', *init(datum_kind='hash'), 'R'),
    row('init output datum with one field', *init(datum_kind='short'), 'R'),
    row('init mints quantity five', *init(qty=5), 'A'),
    row('init output holds another token of the policy', *init(out_name=b'dom'), 'A'),
    row('init with an unrelated extra output and other-policy mint', *init(noise=True), 'A'),
    row('mint domain token with logic withdrawal', *mnt(), 'A'),
    row('mint nothing', *mnt(no_mint=True), 'A'),
    row('mint the state token', *mnt(mint_name=NAME), 'R'),
    row('mint without withdrawal', *mnt(withdrawals=()), 'R'),
    row('mint withdrawal from another script', *mnt(withdrawals=((SC(OTHER), 0),)), 'R'),
    row('mint withdrawal from a pubkey with the logic bytes', *mnt(withdrawals=((PK(LOGIC), 0),)), 'R'),
    row('mint without reference input', *mnt(refs=()), 'R'),
    row('mint reference input without the state token', *mnt(ref_token=False), 'R'),
    row('mint reference input at another script', *mnt(ref_sh=OTHER), 'R'),
    row('mint reference input with a staking part', *mnt(ref_stake=True), 'R'),
    row('mint reads the first matching reference input', *mnt(two_refs='first_ok'), 'A'),
    row('mint ignores a later valid reference input', *mnt(two_refs='first_bad'), 'R'),
    row('mint reference datum is a hash', *mnt(ref_datum='hash'), 'R'),
    row('mint reference datum with one field', *mnt(ref_datum='short'), 'R'),
    row('spend regular utxo with logic withdrawal', *spd(), 'A'),
    row('spend the state utxo', *spd(own_state=True), 'R'),
    row('spend without withdrawal', *spd(withdrawals=()), 'R'),
    row('spend withdrawal from another script', *spd(withdrawals=((SC(OTHER), 0),)), 'R'),
    row('spend without reference input', *spd(refs=()), 'R'),
    row('spend own input at a pubkey address', *spd(own_pubkey=True), 'R'),
    row('spend own input with a staking part', *spd(own_stake=True), 'A'),
    row('update state utxo by the owner', *upd(), 'A'),
    row('update rotating the owner, old signs only', *upd(new_owner=NEWOWNER), 'R'),
    row('update rotating the owner, both sign', *upd(new_owner=NEWOWNER, signers=(OWNER, NEWOWNER)), 'A'),
    row('update unsigned', *upd(signers=()), 'R'),
    row('update signed only by the new owner', *upd(new_owner=NEWOWNER, signers=(NEWOWNER,)), 'R'),
    row('update a regular utxo', *upd(own_state=False), 'R'),
    row('update without a state output', *upd(no_out=True), 'R'),
    row('update state token to a pubkey address', *upd(out_pubkey=True), 'R'),
    row('update state output with a staking part', *upd(out_stake=True), 'R'),
    row('update takes the first state output', *upd(two_outs='first_ok'), 'A'),
    row('update ignores a later valid state output', *upd(two_outs='first_bad'), 'R'),
    row('update output datum is a hash', *upd(out_datum='hash'), 'R'),
    row('update output datum with one field', *upd(out_datum='short'), 'R'),
    row('update input datum is a hash', *upd(in_datum='hash'), 'R'),
    row('update input datum absent', *upd(in_datum='none'), 'R'),
    row('mint redeemer tag 2', *mnt(red=2), 'R'),
    row('spend redeemer tag 2', *spd(red=2), 'R'),
    ('rewarding purpose', REWARD_CTX, None, C.Constr(0, ()), "reject", "reject"),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
