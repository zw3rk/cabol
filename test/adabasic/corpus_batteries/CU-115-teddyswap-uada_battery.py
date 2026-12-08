# PROVENANCE (Wave 3d-3 re-expression, mechanically checked against the sha-verified
# orig-cache ground truth):
#   unit: CU-115-teddyswap-uada
#   original: teddy-swap/uada-contracts @ b961f5e9b2516d8aff3956af0bdb610c6e33a5a8 : uada/onchain/uada.py
#   fetched blob sha: 1e45bde1e254db5c31fc34785308f51efe9fce0b (origin: github)
#   source sha256: 2045e5ea34cd48842308f7c4b1b4cd5a729a32d88f5ef0035a9ad2189ed8791a
#     (== SOURCE.md adabasic pin and fetch manifest row)
# DEPLOYMENT: parameter_auth_nft_policy_id (uada.py:120) is the validator PARAMETER
# ParameterAuthNftPolicyId, bound from the sidecar written next to the artifacts
# (0x44 * 28); it feeds only the auth NFT check (uada.py:187-189).
# ASSUMPTIONS (sibling modules, not in uada.py): util.py is the pinned checkout's
# uada/onchain/util.py (get_script_hash :21-33, UAdaStakingPosition :36-45,
# check_mint_exactly_n_with_name :137-145, token_present_in_output :158-167);
# resolve_datum_unsafe is OpShin's prelude (prelude.py:77-90), ceil_fraction is
# OpShin's std/fractions.py:110-111 with sign from std/math.py:10-11, and a list
# subscript wraps a negative index by the list length (compiler.py:655-667), all
# at OpShin 0.20.0 (the pinned pyproject.toml requires opshin ^0.20.0) and outside
# the pinned snapshot. Record attribute reads are positional with no tag or arity
# check (type_impls.py:596-611 in the OpShin snapshot pinned for CU-112, ConstantNthFieldFast
# under transform_ext_params_map). The source targets the V2 ledger API (tx_info.wdrl,
# StakingHash credentials); the corpus wire is Plutus V3, where the rewarding and
# withdrawal credential is the Credential itself. No row relies on a Fraction
# constructor tag other than 1.
# WIRE SHAPE (verified row-by-row against the fetched original uada.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: uada.py:119-124 KIND Union[UAdaStakingPosition Constr 1 [policy_id bytes, token_name bytes] (defined util.py:36-45), Nothing Constr 6 []] (:121)
#   redeemer: uada.py:5-34 KIND UAdaRedeemer = WithdrawUAdaStakingPosition Constr 1 [unique_nft_input_index int] (:5-9) | ContractInteractionRedeemer Constr 2 [parameter_auth_nft_ref_utxo_index int, treasury_payout_tx_out_index int] (:11-16) | Nothing Constr 6 [] (:34)
#   (UAdaFeeParams CONSTR_ID 5 (:18-31) is a reference-input datum, not a script datum or redeemer.)
# WIRE-DATUM: Constr(tags=1|6;arity=0|2)|none @ uada.py:119-124
# WIRE-REDEEMER: Constr(tags=1|2|6;arity=0|1|2) @ uada.py:5-34
#   row 1: uada.py:138-145
#   row 2: uada.py:70-80
#   row 3: uada.py:77-79
#   row 4: uada.py:77-79
#   row 5: uada.py:79
#   row 6: uada.py:147-162
#   row 7: uada.py:159-162
#   row 8: uada.py:155
#   row 9: uada.py:77-79
#   row 10: uada.py:160-162
#   row 11: uada.py:159-162
#   row 12: uada.py:159
#   row 13: uada.py:160-162
#   row 14: uada.py:160-162
#   row 15: uada.py:149
#   row 16: uada.py:121
#   row 17: uada.py:148-151
#   row 18: uada.py:148-151
#   row 19: uada.py:135
#   row 20: uada.py:163-213
#   row 21: uada.py:194-203
#   row 22: uada.py:179-181
#   row 23: uada.py:178-181
#   row 24: uada.py:179-181
#   row 25: uada.py:170
#   row 26: uada.py:179-181
#   row 27: uada.py:194-213
#   row 28: uada.py:179-181
#   row 29: uada.py:44-51
#   row 30: uada.py:49
#   row 31: uada.py:63-66
#   row 32: uada.py:63-66
#   row 33: uada.py:187-189
#   row 34: uada.py:187-189
#   row 35: uada.py:187-189
#   row 36: uada.py:187-189
#   row 37: uada.py:184-186
#   row 38: uada.py:184-189
#   row 39: uada.py:184-186
#   row 40: uada.py:190-193
#   row 41: uada.py:190-193
#   row 42: uada.py:190-193
#   row 43: uada.py:91-96
#   row 44: uada.py:93-96
#   row 45: uada.py:93-96
#   row 46: uada.py:114-116
#   row 47: uada.py:91-96
#   row 48: uada.py:114-116
#   row 49: uada.py:93
#   row 50: uada.py:91-92
#   row 51: uada.py:204-213
#   row 52: uada.py:194-203
#   row 53: uada.py:114-116
#   row 54: uada.py:110
#   row 55: uada.py:110-116
#   row 56: uada.py:114-116
#   row 57: uada.py:111
#   row 58: uada.py:112
#   row 59: uada.py:112
#   row 60: uada.py:113
#   row 61: uada.py:113
#   row 62: uada.py:113
#   row 63: uada.py:111-112
#   row 64: uada.py:111
#   row 65: uada.py:114-116
#   row 66: uada.py:163-165
#   row 67: uada.py:163-165
#   row 68: uada.py:214-215
#   row 69: uada.py:214-215
#   row 70: uada.py:159-162
#   row 71: uada.py:159-162
#   row 72: uada.py:159
#   row 73: uada.py:184-186
#   row 74: uada.py:184-189
#   row 75: uada.py:111-116
#   row 76: uada.py:111-112
#   row 77: uada.py:111
#   row 78: uada.py:214-215
#   row 79: uada.py:204-213
#   row 80: uada.py:194-203
#   row 81: uada.py:204-213
#   row 82: uada.py:19-31
#   row 83: uada.py:19-31
#   row 84: uada.py:160-162
#   row 85: uada.py:150
#   row 86: uada.py:159
"""Battery CU-115-teddyswap-uada (Wave 3d-3, FAITHFUL: 0 disclosed rows).

Oracle: pinned uada.py @ b961f5e9 read with its sibling util.py and the
OpShin prelude/std. One OpShin validator, three purposes: minting needs the
own ScriptCredential in the withdrawals (:138-145); spending a position needs
the withdrawal and the NFT of the datum in the input at the redeemer index
(:147-162); rewarding checks the mint of uADA against locked minus unlocked
lovelace, the auth NFT reference input, the fee parameters and the treasury
payout (:163-213). Every row verdict is read from those lines, never from
the artifact. Every other purpose reaches assert False (:214-215).
The artifact is a MULTI validator over raw Data reads (OPEN records and
positional Nth reads), so no row is a disclosed strictness difference.

Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
"""
import json as _json
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-115-teddyswap-uada"
TAG = "cu115"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
SIDECAR = os.path.join(ART, "cu115.params.json")
with open(SIDECAR, "w") as _f:
    _json.dump({"ParameterAuthNftPolicyId": "44" * 28}, _f)

# ---- fixture builders (Plutus V3 wire shapes) ----
H = bytes.fromhex("11" * 28)        # own script hash: policy id, reward credential, payment credential
OTHER_H = bytes.fromhex("12" * 28)  # a foreign script hash
AUTH = bytes.fromhex("44" * 28)     # parameter_auth_nft_policy_id (sidecar)
OTHER_AUTH = bytes.fromhex("45" * 28)
NFT_POL = bytes.fromhex("55" * 28)  # the position NFT policy
NFT_TN = b"nft"
TREAS = bytes.fromhex("77" * 28)    # treasury key
USER = bytes.fromhex("88" * 28)
OWN_TX = bytes.fromhex("0a" * 32)
TX2 = bytes.fromhex("0b" * 32)
DHASH = bytes.fromhex("dd" * 32)
ADA = 1_000_000
STAKE = C.Constr(0, (C.Constr(0, (C.Constr(0, (C.b(bytes.fromhex("99" * 28)),)),)),))


def saddr(h, stake=None):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing() if stake is None else stake))


def kaddr(h, stake=None):
    return C.Constr(0, (C.Constr(0, (C.b(h),)), C.nothing() if stake is None else stake))


def val(lovelace, assets=()):
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def out(a, lovelace, assets=(), datum=None):
    return C.Constr(0, (a, val(lovelace, assets), C.Constr(0, ()) if datum is None else datum, C.nothing()))


def inp(txid, idx, o):
    return C.Constr(0, (C.tx_out_ref(txid, idx), o))


def inl(d):
    return C.Constr(2, (d,))


def dhash(h):
    return C.Constr(1, (C.b(h),))


def cred_script(h):
    return C.Constr(1, (C.b(h),))


def cred_key(h):
    return C.Constr(0, (C.b(h),))


def wdrl(*creds):
    return C.Map(tuple((c, C.i(0)) for c in creds))


def mint_of(*entries):
    inner = {}
    for pol, tok, qty in entries:
        inner.setdefault(pol, []).append((tok, qty))
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))) for p, toks in inner.items()))


def frac(n, d):
    return C.Constr(1, (C.i(n), C.i(d)))


NOTHING = C.Constr(6, ())
TDATUM = inl(C.i(7))      # treasury_out_datum: an inline datum
TADDR = kaddr(TREAS)


def fee_params(mint_min=500_000, mint_pct=NOTHING, wd_min=2_000_000, wd_pct=NOTHING,
               treasury=TADDR, tdatum=TDATUM):
    # UAdaFeeParams, CONSTR_ID 5, six fields (uada.py:18-31)
    return C.Constr(5, (C.i(mint_min), mint_pct, C.i(wd_min), wd_pct, treasury, tdatum))


def withdraw(idx):
    return C.Constr(1, (C.i(idx),))                      # WithdrawUAdaStakingPosition (:5-9)


def interact(ref_idx, pay_idx):
    return C.Constr(2, (C.i(ref_idx), C.i(pay_idx)))     # ContractInteractionRedeemer (:11-16)


def position(pol=NFT_POL, tn=NFT_TN):
    return C.Constr(1, (C.b(pol), C.b(tn)))              # UAdaStakingPosition (util.py:36-45)


NOTHING_D = C.Constr(6, ())
NFT = [(NFT_POL, NFT_TN, 1)]
SCRIPT_REWARDING = C.Constr(C.REWARDING_TAG, (cred_script(H),))


def sctx(inputs, wd=None, datum=None, red=None, ref=(OWN_TX, 0), outputs=()):
    info = C.tx_info(inputs=inputs, outputs=list(outputs),
                     withdrawals=wdrl(cred_script(H)) if wd is None else wd, tx_id=bytes.fromhex("ee" * 32))
    return C.script_context(info, withdraw(1) if red is None else red, C.spending_script_info(ref[0], ref[1], datum))


def own_in(idx=0, assets=()):
    return inp(OWN_TX, idx, out(saddr(H), 3 * ADA, assets, C.Constr(2, (position(),))))


def nft_in(txid=TX2, idx=0, assets=NFT, a=None):
    return inp(txid, idx, out(kaddr(USER) if a is None else a, 2 * ADA, assets))


def mctx(wd=None, red=None):
    info = C.tx_info(withdrawals=wdrl(cred_script(H)) if wd is None else wd, tx_id=bytes.fromhex("ee" * 32))
    return C.script_context(info, NOTHING_D if red is None else red, C.minting_script_info(H))


def params_ref(params=None, assets=((AUTH, b"", 1),), datum="inline", idx=0):
    d = fee_params() if params is None else params
    if datum == "inline":
        dd = inl(d)
    elif datum == "hash":
        dd = dhash(DHASH)
    else:
        dd = C.Constr(0, ())
    return inp(bytes.fromhex("0c" * 32), idx, out(kaddr(USER), 2 * ADA, assets, dd))


def rctx(inputs, outputs, mnt, refs, red, datums=None, wd=None):
    info = C.tx_info(inputs=inputs, reference_inputs=refs, outputs=outputs, mint=mnt, datums=datums,
                     withdrawals=wdrl(cred_script(H)) if wd is None else wd, tx_id=bytes.fromhex("ee" * 32))
    return C.script_context(info, red, SCRIPT_REWARDING)


def sin(idx, lovelace, txid=OWN_TX, a=None):
    return inp(txid, idx, out(saddr(H) if a is None else a, lovelace))


USER_IN = inp(bytes.fromhex("0d" * 32), 0, out(kaddr(USER), 50 * ADA))


def PAYOUT(lov, a=None, d=None):
    return out(TADDR if a is None else a, lov, (), TDATUM if d is None else d)


def SCRIPT_OUT(lov, a=None):
    return out(saddr(H) if a is None else a, lov)


MINT100 = mint_of((H, b"uADA", 100 * ADA))
BURN100 = mint_of((H, b"uADA", -100 * ADA))


def mint_ctx(params=None, payout=1 * ADA, pay_idx=1, red=None, mnt=None, refs=None, ref_idx=0,
             outputs=None, inputs=None, datums=None, wd=None):
    outs = outputs if outputs is not None else [SCRIPT_OUT(105 * ADA), PAYOUT(payout)]
    ins = inputs if inputs is not None else [sin(0, 5 * ADA), USER_IN]
    return rctx(ins, outs, MINT100 if mnt is None else mnt,
                [params_ref(params)] if refs is None else refs,
                interact(ref_idx, pay_idx) if red is None else red, datums, wd)


def burn_ctx(params=None, payout=2 * ADA, pay_idx=1):
    outs = [SCRIPT_OUT(5 * ADA), PAYOUT(payout)]
    ins = [sin(0, 105 * ADA), USER_IN]
    return rctx(ins, outs, BURN100, [params_ref(params)], interact(0, pay_idx))

U = "uada.py:"
P100 = fee_params(mint_pct=frac(1, 100))
SPIN = [own_in(0), nft_in()]



cases = [
    ("mint withdrawal present", mctx(), None, NOTHING_D, "accept", "accept"),  # uada.py:138-145 Mint: the own ScriptCredential is a withdrawals key (:142, :70-80): ACCEPT
    ("mint withdrawal absent", mctx(wd=C.Map(())), None, NOTHING_D, "reject", "reject"),  # uada.py:70-80 Mint: the withdrawals map is empty (:78-80): REJECT
    ("mint withdrawal key is a pubkey credential", mctx(wd=wdrl(cred_key(H))), None, NOTHING_D, "reject", "reject"),  # uada.py:77-79 Mint: the own hash only as a PubKeyCredential key, not StakingHash(ScriptCredential) (:77-79): REJECT
    ("mint withdrawal for another script", mctx(wd=wdrl(cred_script(OTHER_H))), None, NOTHING_D, "reject", "reject"),  # uada.py:77-79 Mint: only another script's credential withdraws (:79): REJECT
    ("mint own among several withdrawals", mctx(wd=wdrl(cred_script(OTHER_H), cred_key(H), cred_script(H))), None, NOTHING_D, "accept", "accept"),  # uada.py:79 Mint: the own credential among several withdrawal keys (:79): ACCEPT
    ("spend ok nft at input 1", sctx(SPIN, datum=position(), red=withdraw(1)), position(), withdraw(1), "accept", "accept"),  # uada.py:147-162 Spend: withdrawal present and the NFT is held by the input at redeemer index 1 (:155-162): ACCEPT
    ("spend ok nft at own input 0", sctx([own_in(0, NFT), nft_in(assets=())], datum=position(), red=withdraw(0)), position(), withdraw(0), "accept", "accept"),  # uada.py:159-162 Spend: index 0 is the spent input itself, which holds the NFT (:159-162): ACCEPT
    ("spend no withdrawal", sctx(SPIN, wd=C.Map(()), datum=position(), red=withdraw(1)), position(), withdraw(1), "reject", "reject"),  # uada.py:155 Spend: the withdrawals map is empty (:155, :78-80): REJECT
    ("spend withdrawal pubkey credential", sctx(SPIN, wd=wdrl(cred_key(H)), datum=position(), red=withdraw(1)), position(), withdraw(1), "reject", "reject"),  # uada.py:77-79 Spend: the own hash withdraws only as a PubKeyCredential (:77-79): REJECT
    ("spend nft quantity zero", sctx([own_in(0), nft_in(assets=[(NFT_POL, NFT_TN, 0)])], datum=position(), red=withdraw(1)), position(), withdraw(1), "reject", "reject"),  # uada.py:160-162 Spend: the indexed input lists the NFT at quantity 0 (util.py:164-167, > 0): REJECT
    ("spend nft in another input", sctx(SPIN, datum=position(), red=withdraw(0)), position(), withdraw(0), "reject", "reject"),  # uada.py:159-162 Spend: the NFT sits in input 1 but the redeemer index names input 0 (:159-162): REJECT
    ("spend index out of range", sctx(SPIN, datum=position(), red=withdraw(7)), position(), withdraw(7), "reject", "reject"),  # uada.py:159 Spend: the redeemer index 7 is beyond the input list (:159): REJECT
    ("spend nft other token name", sctx([own_in(0), nft_in(assets=[(NFT_POL, b"other", 1)])], datum=position(), red=withdraw(1)), position(), withdraw(1), "reject", "reject"),  # uada.py:160-162 Spend: the indexed input holds the NFT policy under another token name (util.py:164-167): REJECT
    ("spend nft other policy", sctx([own_in(0), nft_in(assets=[(OTHER_H, NFT_TN, 1)])], datum=position(), red=withdraw(1)), position(), withdraw(1), "reject", "reject"),  # uada.py:160-162 Spend: the indexed input holds the token name under another policy (util.py:164-167): REJECT
    ("spend datum is Nothing", sctx(SPIN, datum=NOTHING_D, red=withdraw(1)), NOTHING_D, withdraw(1), "reject", "reject"),  # uada.py:149 Spend: the datum is Nothing (constructor 6), not a UAdaStakingPosition (:149): REJECT
    ("spend no datum", sctx(SPIN, datum=None, red=withdraw(1)), None, withdraw(1), "reject", "reject"),  # uada.py:121 Spend: the spent input carries no datum, so the datum is Nothing (:121, :149): REJECT
    ("spend redeemer contract interaction", sctx(SPIN, datum=position(), red=interact(1, 0)), position(), interact(1, 0), "reject", "reject"),  # uada.py:148-151 Spend: a ContractInteractionRedeemer is not a WithdrawUAdaStakingPosition, falling to assert False (:150, :214-215): REJECT
    ("spend redeemer nothing", sctx(SPIN, datum=position(), red=NOTHING_D), position(), NOTHING_D, "reject", "reject"),  # uada.py:148-151 Spend: a Nothing redeemer (constructor 6) is not a WithdrawUAdaStakingPosition (:150, :214-215): REJECT
    ("spend own ref not among inputs", sctx(SPIN, datum=position(), red=withdraw(1), ref=(OWN_TX, 9)), position(), withdraw(1), "reject", "reject"),  # uada.py:135 Spend: the own reference is absent from the inputs, so get_script_hash fails first (:135, util.py:26): REJECT
    ("reward mint ok", mint_ctx(params=P100), None, interact(0, 1), "accept", "accept"),  # uada.py:163-213 Reward: net mint of 100 ada, uADA minted exactly, 1 percent fee paid to the treasury (:172-213): ACCEPT
    ("reward burn ok", burn_ctx(params=fee_params(mint_min=9 * ADA)), None, interact(0, 1), "accept", "accept"),  # uada.py:194-203 Reward: net burn of 100 ada charges the withdrawal fee, the mint fee is ignored (:194-203): ACCEPT
    ("reward mint quantity mismatch", mint_ctx(mnt=mint_of((H, b"uADA", 99 * ADA)), params=P100), None, interact(0, 1), "reject", "reject"),  # uada.py:179-181 Reward: the minted uADA differs from locked minus unlocked (:178-181, util.py:144): REJECT
    ("reward burn sign mismatch", rctx([sin(0, 105 * ADA), USER_IN], [SCRIPT_OUT(5 * ADA), PAYOUT(2 * ADA)], MINT100, [params_ref()], interact(0, 1)), None, interact(0, 1), "reject", "reject"),  # uada.py:178-181 Reward: a net burn of 100 ada with a positive mint of 100 ada (:178-181): REJECT
    ("reward extra token under own policy", mint_ctx(mnt=mint_of((H, b"uADA", 100 * ADA), (H, b"extra", 1)), params=P100), None, interact(0, 1), "reject", "reject"),  # uada.py:179-181 Reward: a second token name under the own policy (util.py:145, len == 1): REJECT
    ("reward wrong token name", mint_ctx(mnt=mint_of((H, b"uADB", 100 * ADA)), params=P100), None, interact(0, 1), "reject", "reject"),  # uada.py:170 Reward: the minted name is uADB not uADA (:170, util.py:144 key lookup): REJECT
    ("reward no mint entry zero diff", rctx([sin(0, 5 * ADA), USER_IN], [SCRIPT_OUT(5 * ADA)], C.empty_map(), [params_ref()], interact(0, 5)), None, interact(0, 5), "reject", "reject"),  # uada.py:179-181 Reward: locked equals unlocked and no own-policy mint entry exists, so the subscript fails (util.py:144): REJECT
    ("reward zero mint zero diff", rctx([sin(0, 5 * ADA), USER_IN], [SCRIPT_OUT(5 * ADA)], mint_of((H, b"uADA", 0)), [params_ref()], interact(0, 5)), None, interact(0, 5), "accept", "accept"),  # uada.py:194-213 Reward: locked equals unlocked with a zero uADA entry, mint fee 500000 is below the threshold (:110, :204-213): ACCEPT
    ("reward other policy mint only", mint_ctx(mnt=mint_of((OTHER_H, b"uADA", 100 * ADA)), params=P100), None, interact(0, 1), "reject", "reject"),  # uada.py:179-181 Reward: uADA is minted under another policy only (util.py:144 key lookup): REJECT
    ("reward two script inputs counted", mint_ctx(inputs=[sin(0, 5 * ADA), sin(1, 5 * ADA, txid=TX2), USER_IN], outputs=[SCRIPT_OUT(110 * ADA), PAYOUT(1 * ADA)], params=P100), None, interact(0, 1), "accept", "accept"),  # uada.py:44-51 Reward: two identical-valued own-script inputs both count as unlocked, 10 ada (:46-51): ACCEPT
    ("reward key address same hash not counted", mint_ctx(outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA), out(kaddr(H), 50 * ADA)], params=P100), None, interact(0, 1), "accept", "accept"),  # uada.py:49 Reward: an output at a PubKeyCredential with the own hash is not at the ScriptCredential (:49, :65): ACCEPT
    ("reward foreign script output not counted", mint_ctx(outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA), out(saddr(OTHER_H), 40 * ADA)], params=P100), None, interact(0, 1), "accept", "accept"),  # uada.py:63-66 Reward: an output at another script credential is not locked in this script (:64-66): ACCEPT
    ("reward staked script output counted", mint_ctx(outputs=[SCRIPT_OUT(105 * ADA, a=saddr(H, STAKE)), PAYOUT(1 * ADA)], params=P100), None, interact(0, 1), "accept", "accept"),  # uada.py:63-66 Reward: a locked output at the own script credential with a staking part still counts (:64-66): ACCEPT
    ("reward auth nft missing", mint_ctx(refs=[params_ref(P100, assets=())]), None, interact(0, 1), "reject", "reject"),  # uada.py:187-189 Reward: the reference input holds no auth NFT (:187-189): REJECT
    ("reward auth nft other policy", mint_ctx(refs=[params_ref(P100, assets=((OTHER_AUTH, b"", 1),))]), None, interact(0, 1), "reject", "reject"),  # uada.py:187-189 Reward: the reference input holds an NFT of another policy (:187-189): REJECT
    ("reward auth nft quantity zero", mint_ctx(refs=[params_ref(P100, assets=((AUTH, b"", 0),))]), None, interact(0, 1), "reject", "reject"),  # uada.py:187-189 Reward: the auth NFT is listed at quantity 0 (util.py:164-167, > 0): REJECT
    ("reward auth nft wrong token name", mint_ctx(refs=[params_ref(P100, assets=((AUTH, b"x", 1),))]), None, interact(0, 1), "reject", "reject"),  # uada.py:187-189 Reward: the auth policy is held under a non-empty token name, the check names the empty one (:188): REJECT
    ("reward ref index selects nft input", mint_ctx(refs=[params_ref(None, assets=(), idx=0), params_ref(P100, idx=1)], ref_idx=1), None, interact(1, 1), "accept", "accept"),  # uada.py:184-186 Reward: the redeemer index 1 selects the second reference input, which carries the NFT (:184-186): ACCEPT
    ("reward ref index selects bare input", mint_ctx(refs=[params_ref(None, assets=(), idx=0), params_ref(P100, idx=1)], ref_idx=0), None, interact(0, 1), "reject", "reject"),  # uada.py:184-189 Reward: index 0 selects the reference input without the NFT although input 1 has it (:184-189): REJECT
    ("reward ref index out of range", mint_ctx(params=P100, ref_idx=4), None, interact(4, 1), "reject", "reject"),  # uada.py:184-186 Reward: reference input index 4 is beyond the list (:184-186): REJECT
    ("reward fee params hash resolved", mint_ctx(refs=[params_ref(datum="hash")], datums=C.Map(((C.b(DHASH), P100),))), None, interact(0, 1), "accept", "accept"),  # uada.py:190-193 Reward: the fee parameters come by datum hash from the witness map (prelude.py:83-84): ACCEPT
    ("reward fee params hash unresolved", mint_ctx(refs=[params_ref(datum="hash")]), None, interact(0, 1), "reject", "reject"),  # uada.py:190-193 Reward: the datum hash has no witness (prelude.py:84, dict subscript): REJECT
    ("reward fee params no datum", mint_ctx(refs=[params_ref(datum="none")]), None, interact(0, 1), "reject", "reject"),  # uada.py:190-193 Reward: the reference input carries no datum (prelude.py:87-89): REJECT
    ("reward fraction ceil 1/3", mint_ctx(params=fee_params(mint_pct=frac(1, 3)), payout=33_333_334), None, interact(0, 1), "accept", "accept"),  # uada.py:91-96 Reward: fee = ceil(100000000 / 3) = 33333334, paid in full (:93-96): ACCEPT
    ("reward fraction floor 1/3 short", mint_ctx(params=fee_params(mint_pct=frac(1, 3)), payout=33_333_333), None, interact(0, 1), "reject", "reject"),  # uada.py:93-96 Reward: 33333333 paid is below ceil(100000000 / 3) (:93-96, :114-116): REJECT
    ("reward fraction exact 3/2", mint_ctx(params=fee_params(mint_pct=frac(3, 2)), payout=150 * ADA), None, interact(0, 1), "accept", "accept"),  # uada.py:93-96 Reward: fee = 3 * 100000000 / 2 = 150000000 exactly (:93-96): ACCEPT
    ("reward fraction exact 3/2 short", mint_ctx(params=fee_params(mint_pct=frac(3, 2)), payout=150 * ADA - 1), None, interact(0, 1), "reject", "reject"),  # uada.py:114-116 Reward: 149999999 paid against the exact fee 150000000 (:114-116): REJECT
    ("reward fraction below min fee", mint_ctx(params=fee_params(mint_min=2 * ADA, mint_pct=frac(1, 1_000_000)), payout=2 * ADA), None, interact(0, 1), "accept", "accept"),  # uada.py:91-96 Reward: ceil is 100, below the min fee 2000000, so the min fee is charged (:94-96): ACCEPT
    ("reward fraction below min fee short", mint_ctx(params=fee_params(mint_min=2 * ADA, mint_pct=frac(1, 1_000_000)), payout=2 * ADA - 1), None, interact(0, 1), "reject", "reject"),  # uada.py:114-116 Reward: the min fee 2000000 is owed although the fraction is smaller (:91-96, :114-116): REJECT
    ("reward fraction zero denominator", mint_ctx(params=fee_params(mint_pct=frac(1, 0)), payout=1 * ADA), None, interact(0, 1), "reject", "reject"),  # uada.py:93 Reward: a zero denominator makes ceil_fraction divide by zero (:93, std fractions.py:111): REJECT
    ("reward nothing percent min fee", mint_ctx(params=fee_params(mint_min=3 * ADA), payout=3 * ADA), None, interact(0, 1), "accept", "accept"),  # uada.py:91-92 Reward: Nothing percent charges the min fee exactly, 3000000 paid (:91-92, :204-213): ACCEPT
    ("reward mint fee not withdrawal fee", mint_ctx(params=fee_params(mint_min=3 * ADA, wd_min=1 * ADA), payout=1 * ADA), None, interact(0, 1), "reject", "reject"),  # uada.py:204-213 Reward: a net mint charges the mint fee 3000000, not the withdrawal fee 1000000 (:204-213): REJECT
    ("reward burn fraction withdrawal fee", burn_ctx(params=fee_params(mint_min=9 * ADA, mint_pct=frac(1, 2), wd_pct=frac(1, 50)), payout=2 * ADA), None, interact(0, 1), "accept", "accept"),  # uada.py:194-203 Reward: a net burn charges withdrawal fee ceil(1/50 * 100000000) = 2000000, not the mint fee (:194-203): ACCEPT
    ("reward burn fraction short", burn_ctx(params=fee_params(mint_min=9 * ADA, wd_pct=frac(1, 50)), payout=2 * ADA - 1), None, interact(0, 1), "reject", "reject"),  # uada.py:114-116 Reward: 1999999 paid against the withdrawal fee 2000000 (:114-116): REJECT
    ("reward fee below threshold no payout", mint_ctx(params=fee_params(mint_min=999_999), outputs=[SCRIPT_OUT(105 * ADA)], pay_idx=9), None, interact(0, 9), "accept", "accept"),  # uada.py:110 Reward: min fee 999999 is below 1000000, so no payout is needed and the payout index is never read (:110): ACCEPT
    ("reward fee at threshold needs payout", mint_ctx(params=fee_params(mint_min=1 * ADA), payout=1 * ADA), None, interact(0, 1), "accept", "accept"),  # uada.py:110-116 Reward: min fee 1000000 reaches the threshold and the payout is checked (:110-116): ACCEPT
    ("reward fee at threshold payout short", mint_ctx(params=fee_params(mint_min=1 * ADA), payout=1 * ADA - 1), None, interact(0, 1), "reject", "reject"),  # uada.py:114-116 Reward: 999999 paid against the fee 1000000 (:114-116): REJECT
    ("reward payout index out of range", mint_ctx(params=fee_params(mint_min=1 * ADA), pay_idx=9), None, interact(0, 9), "reject", "reject"),  # uada.py:111 Reward: a fee of 1000000 with a payout index 9 beyond the outputs (:111): REJECT
    ("reward payout wrong address", mint_ctx(params=fee_params(mint_min=1 * ADA), outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA, a=kaddr(USER))]), None, interact(0, 1), "reject", "reject"),  # uada.py:112 Reward: the payout output is not at the treasury address (:112): REJECT
    ("reward payout treasury stake part differs", mint_ctx(params=fee_params(mint_min=1 * ADA), outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA, a=kaddr(TREAS, STAKE))]), None, interact(0, 1), "reject", "reject"),  # uada.py:112 Reward: the payout address differs from the treasury address in its staking part (:112, full Address equality): REJECT
    ("reward payout wrong datum", mint_ctx(params=fee_params(mint_min=1 * ADA), outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA, d=inl(C.i(8)))]), None, interact(0, 1), "reject", "reject"),  # uada.py:113 Reward: the payout output datum differs from treasury_out_datum (:113): REJECT
    ("reward payout no datum", mint_ctx(params=fee_params(mint_min=1 * ADA), outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA, d=C.Constr(0, ()))]), None, interact(0, 1), "reject", "reject"),  # uada.py:113 Reward: the payout output has no datum while treasury_out_datum is inline (:113): REJECT
    ("reward payout datum hash form", mint_ctx(params=fee_params(mint_min=1 * ADA, tdatum=dhash(DHASH)), outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA, d=dhash(DHASH))]), None, interact(0, 1), "accept", "accept"),  # uada.py:113 Reward: treasury_out_datum is a datum hash and the payout carries that same hash (:113): ACCEPT
    ("reward payout index picks wrong output", mint_ctx(params=fee_params(mint_min=1 * ADA), outputs=[PAYOUT(1 * ADA), SCRIPT_OUT(105 * ADA)], pay_idx=1), None, interact(0, 1), "reject", "reject"),  # uada.py:111-112 Reward: a treasury output exists at index 0 but the redeemer index names the script output (:111-112): REJECT
    ("reward payout first of two", mint_ctx(params=fee_params(mint_min=1 * ADA), outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA), PAYOUT(5 * ADA)], pay_idx=1), None, interact(0, 1), "accept", "accept"),  # uada.py:111 Reward: the indexed payout is the first of two treasury outputs, the second is ignored (:111): ACCEPT
    ("reward payout surplus ok", mint_ctx(params=fee_params(mint_min=1 * ADA), payout=7 * ADA), None, interact(0, 1), "accept", "accept"),  # uada.py:114-116 Reward: the payout holds more than the fee (:114-116, >=): ACCEPT
    ("reward redeemer withdraw", mint_ctx(params=P100, red=withdraw(1)), None, withdraw(1), "reject", "reject"),  # uada.py:163-165 Reward: a WithdrawUAdaStakingPosition redeemer is not a ContractInteractionRedeemer (:163-165, :214-215): REJECT
    ("reward redeemer nothing", mint_ctx(params=P100, red=NOTHING_D), None, NOTHING_D, "reject", "reject"),  # uada.py:163-165 Reward: a Nothing redeemer is not a ContractInteractionRedeemer (:163-165, :214-215): REJECT
    ("certifying purpose", C.script_context(C.tx_info(tx_id=OWN_TX), NOTHING_D, C.certifying_script_info(0)), None, NOTHING_D, "reject", "reject"),  # uada.py:214-215 A certifying purpose reaches assert False (:135, util.py:32, :214-215): REJECT
    ("voting purpose", C.script_context(C.tx_info(tx_id=OWN_TX), NOTHING_D, C.voting_script_info()), None, NOTHING_D, "reject", "reject"),  # uada.py:214-215 A voting purpose reaches assert False (:135, util.py:32, :214-215): REJECT
    ("spend negative index -1 last input", sctx(SPIN, datum=position(), red=withdraw(-1)), position(), withdraw(-1), "accept", "accept"),  # uada.py:159-162 Spend: redeemer index -1 wraps to the last input, which holds the NFT (:159, compiler.py:661-663): ACCEPT
    ("spend negative index -2 first input", sctx(SPIN, datum=position(), red=withdraw(-2)), position(), withdraw(-2), "reject", "reject"),  # uada.py:159-162 Spend: redeemer index -2 wraps to input 0, which holds no NFT (:159-162): REJECT
    ("spend negative index before the start", sctx(SPIN, datum=position(), red=withdraw(-3)), position(), withdraw(-3), "reject", "reject"),  # uada.py:159 Spend: redeemer index -3 is before the first of two inputs (:159): REJECT
    ("reward ref index -1 last input", mint_ctx(refs=[params_ref(None, assets=(), idx=0), params_ref(P100, idx=1)], ref_idx=-1), None, interact(-1, 1), "accept", "accept"),  # uada.py:184-186 Reward: reference index -1 wraps to the last reference input, which carries the NFT (:184-186): ACCEPT
    ("reward ref index -2 first input", mint_ctx(refs=[params_ref(None, assets=(), idx=0), params_ref(P100, idx=1)], ref_idx=-2), None, interact(-2, 1), "reject", "reject"),  # uada.py:184-189 Reward: reference index -2 wraps to the first reference input, which has no NFT (:184-189): REJECT
    ("reward payout index -1 last output", mint_ctx(params=P100, pay_idx=-1), None, interact(0, -1), "accept", "accept"),  # uada.py:111-116 Reward: payout index -1 wraps to the last output, the treasury payout (:111-116): ACCEPT
    ("reward payout index -2 script output", mint_ctx(params=P100, pay_idx=-2), None, interact(0, -2), "reject", "reject"),  # uada.py:111-112 Reward: payout index -2 wraps to the script output, not the treasury (:111-112): REJECT
    ("reward payout index before the start", mint_ctx(params=P100, pay_idx=-3), None, interact(0, -3), "reject", "reject"),  # uada.py:111 Reward: payout index -3 is before the first of two outputs (:111): REJECT
    ("proposing purpose", C.script_context(C.tx_info(tx_id=OWN_TX), NOTHING_D, C.proposing_script_info()), None, NOTHING_D, "reject", "reject"),  # uada.py:214-215 A proposing purpose reaches assert False (:135, util.py:32, :214-215): REJECT
    ("reward mint branch ignores malformed withdrawal fields", mint_ctx(params=C.Constr(5, (C.i(500_000), NOTHING, C.b(b'x'), C.i(3), TADDR, TDATUM))), None, interact(0, 1), "accept", "accept"),  # uada.py:204-213 Reward: a net mint reads fields 0, 1, 4, 5 only, the malformed withdrawal fee fields 2 and 3 are never read (:204-213): ACCEPT
    ("reward burn branch ignores malformed mint fields", burn_ctx(params=C.Constr(5, (C.b(b'x'), C.i(3), C.i(2 * ADA), NOTHING, TADDR, TDATUM)), payout=2 * ADA), None, interact(0, 1), "accept", "accept"),  # uada.py:194-203 Reward: a net burn reads fields 2, 3, 4, 5 only, the malformed mint fee fields 0 and 1 are never read (:194-203): ACCEPT
    ("reward mint fee field is not an integer", mint_ctx(params=C.Constr(5, (C.b(b'x'), NOTHING, C.i(2 * ADA), NOTHING, TADDR, TDATUM))), None, interact(0, 1), "reject", "reject"),  # uada.py:204-213 Reward: a net mint reads mint_fee_min as an int, bytes there is an error (:204-213, :26): REJECT
    ("reward fee params with a trailing field", mint_ctx(params=C.Constr(5, (C.i(500_000), NOTHING, C.i(2 * ADA), NOTHING, TADDR, TDATUM, C.i(9)))), None, interact(0, 1), "accept", "accept"),  # uada.py:19-31 Reward: fee parameters are read by position, a seventh field is never read (:19-31, :204-213): ACCEPT
    ("reward fee params missing the treasury datum", mint_ctx(params=C.Constr(5, (C.i(500_000), NOTHING, C.i(2 * ADA), NOTHING, TADDR))), None, interact(0, 1), "reject", "reject"),  # uada.py:19-31 Reward: the treasury_out_datum field (index 5) is read when the arguments are built, a five-field parameter datum is an error (:195-213): REJECT
    ("spend token name is not bytes", sctx(SPIN, datum=C.Constr(1, (C.b(NFT_POL), C.i(7))), red=withdraw(1)), C.Constr(1, (C.b(NFT_POL), C.i(7))), withdraw(1), "reject", "reject"),  # uada.py:160-162 Spend: token_name is read as bytes in token_present_in_output, an integer there is an error (util.py:164-167): REJECT
    ("spend redeemer with a trailing field", sctx(SPIN, datum=position(), red=C.Constr(1, (C.i(1), C.i(9)))), position(), C.Constr(1, (C.i(1), C.i(9))), "accept", "accept"),  # uada.py:150 Spend: the redeemer is tested by constructor tag only and read by position, a second field is never read (:150, :159): ACCEPT
    ("spend redeemer index is not an integer", sctx(SPIN, datum=position(), red=C.Constr(1, (C.b(b'x'),))), position(), C.Constr(1, (C.b(b'x'),)), "reject", "reject"),  # uada.py:159 Spend: unique_nft_input_index is read as an int, bytes there is an error (:159, :9): REJECT
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
