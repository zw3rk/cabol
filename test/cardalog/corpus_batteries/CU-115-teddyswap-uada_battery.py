# PROVENANCE (lane w3d3 pass 3, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-115-teddyswap-uada):
#   unit: CU-115-teddyswap-uada
#   original: teddy-swap/uada-contracts @ b961f5e9b2516d8aff3956af0bdb610c6e33a5a8 : uada/onchain/uada.py
#   fetched blob sha: 1e45bde1e254db5c31fc34785308f51efe9fce0b (origin: github)
#   source sha256: 2045e5ea34cd48842308f7c4b1b4cd5a729a32d88f5ef0035a9ad2189ed8791a
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: parameter_auth_nft_policy_id (uada.py:120) is a contract parameter
# bound as a `:- param` bytes value from the sidecar CU-115-teddyswap-uada.params.json
# (0x44 * 28); it feeds only the auth NFT check (uada.py:187-189).
# SOURCE COPY: repo artifact (v0.2.0 open-world dialect): three entry clauses
# (minting, spending, rewarding), positional datum/redeemer/fee-parameter reads
# through un_constr_tag/un_constr_fields/list_elem as OpShin reads fields, Python
# list indexing for the redeemer indices, floor-division ceil_fraction, and
# sum_all/count_all folds over every input and output (no deduplication).
# ASSUMPTIONS (sibling modules, not in uada.py): util.py is the pinned checkout's
# uada/onchain/util.py (get_script_hash :21-33, UAdaStakingPosition :36-45,
# check_mint_exactly_n_with_name :137-145, token_present_in_output :158-167);
# resolve_datum_unsafe is OpShin's prelude (prelude.py:77-90), ceil_fraction is
# OpShin's std/fractions.py:110-111 with sign from std/math.py:10-11, and a list
# subscript wraps a negative index by the list length (compiler.py:655-667), all
# at OpShin 0.20.0 (the pinned pyproject.toml requires opshin ^0.20.0) and outside
# the pinned snapshot. The source targets the V2 ledger API (tx_info.wdrl,
# StakingHash credentials); the corpus wire is Plutus V3, where the rewarding and
# withdrawal credential is the Credential itself. No row relies on a Fraction
# constructor tag other than 1.
# WIRE SHAPE (verified row-by-row against the fetched original uada.py):
# ENCODER (original type definitions fixing tag/arity/field order): uada.py:5-34
#   WithdrawUAdaStakingPosition CONSTR_ID 1 [unique_nft_input_index int] (:5-9);
#   ContractInteractionRedeemer CONSTR_ID 2 [parameter_auth_nft_ref_utxo_index int,
#   treasury_payout_tx_out_index int] (:11-16); UAdaRedeemer = Union[Withdraw, Nothing,
#   ContractInteraction] (:34), Nothing is constructor 6; datum Union[UAdaStakingPosition,
#   Nothing] (:121), UAdaStakingPosition CONSTR_ID 1 [policy_id bytes, token_name bytes]
#   (util.py:36-45); the minting and rewarding purposes carry no datum (:119-124).
#   UAdaFeeParams CONSTR_ID 5 (:18-31) is a reference-input datum, not a script datum.
# WIRE-DATUM: Constr(tags=1;arity=2) @ uada.py:121 | none @ uada.py:121 | Constr(tags=6;arity=0) @ uada.py:121
#   (the datum Union[UAdaStakingPosition, Nothing]; none: the minting and rewarding rows
#   and the datum-less spend row; Constr 6: a Nothing datum on a spend row)
# WIRE-REDEEMER: Constr(tags=1;arity=1) @ uada.py:34 | Constr(tags=2;arity=2) @ uada.py:34 | Constr(tags=6;arity=0) @ uada.py:34
#   row 1: uada.py:138-145 (Mint: the own ScriptCredential is a withdrawals key (:142, :70-80): ACCEPT)
#   row 2: uada.py:70-80 (Mint: the withdrawals map is empty (:78-80): REJECT)
#   row 3: uada.py:77-79 (Mint: the own hash only as a PubKeyCredential key, not StakingHash(ScriptCredential) (:77-79): REJECT)
#   row 4: uada.py:77-79 (Mint: only another script's credential withdraws (:79): REJECT)
#   row 5: uada.py:79 (Mint: the own credential among several withdrawal keys (:79): ACCEPT)
#   row 6: uada.py:147-162 (Spend: withdrawal present and the NFT is held by the input at redeemer index 1 (:155-162): ACCEPT)
#   row 7: uada.py:159-162 (Spend: index 0 is the spent input itself, which holds the NFT (:159-162): ACCEPT)
#   row 8: uada.py:155 (Spend: the withdrawals map is empty (:155, :78-80): REJECT)
#   row 9: uada.py:77-79 (Spend: the own hash withdraws only as a PubKeyCredential (:77-79): REJECT)
#   row 10: uada.py:160-162 (Spend: the indexed input lists the NFT at quantity 0 (util.py:164-167, > 0): REJECT)
#   row 11: uada.py:159-162 (Spend: the NFT sits in input 1 but the redeemer index names input 0 (:159-162): REJECT)
#   row 12: uada.py:159 (Spend: the redeemer index 7 is beyond the input list (:159): REJECT)
#   row 13: uada.py:160-162 (Spend: the indexed input holds the NFT policy under another token name (util.py:164-167): REJECT)
#   row 14: uada.py:160-162 (Spend: the indexed input holds the token name under another policy (util.py:164-167): REJECT)
#   row 15: uada.py:149 (Spend: the datum is Nothing (constructor 6), not a UAdaStakingPosition (:149): REJECT)
#   row 16: uada.py:121 (Spend: the spent input carries no datum, so the datum is Nothing (:121, :149): REJECT)
#   row 17: uada.py:148-151 (Spend: a ContractInteractionRedeemer is not a WithdrawUAdaStakingPosition, falling to assert False (:150, :214-215): REJECT)
#   row 18: uada.py:148-151 (Spend: a Nothing redeemer (constructor 6) is not a WithdrawUAdaStakingPosition (:150, :214-215): REJECT)
#   row 19: uada.py:135 (Spend: the own reference is absent from the inputs, so get_script_hash fails first (:135, util.py:26): REJECT)
#   row 20: uada.py:163-213 (Reward: net mint of 100 ada, uADA minted exactly, 1 percent fee paid to the treasury (:172-213): ACCEPT)
#   row 21: uada.py:194-203 (Reward: net burn of 100 ada charges the withdrawal fee, the mint fee is ignored (:194-203): ACCEPT)
#   row 22: uada.py:179-181 (Reward: the minted uADA differs from locked minus unlocked (:178-181, util.py:144): REJECT)
#   row 23: uada.py:178-181 (Reward: a net burn of 100 ada with a positive mint of 100 ada (:178-181): REJECT)
#   row 24: uada.py:179-181 (Reward: a second token name under the own policy (util.py:145, len == 1): REJECT)
#   row 25: uada.py:170 (Reward: the minted name is uADB not uADA (:170, util.py:144 key lookup): REJECT)
#   row 26: uada.py:179-181 (Reward: locked equals unlocked and no own-policy mint entry exists, so the subscript fails (util.py:144): REJECT)
#   row 27: uada.py:194-213 (Reward: locked equals unlocked with a zero uADA entry, mint fee 500000 is below the threshold (:110, :204-213): ACCEPT)
#   row 28: uada.py:179-181 (Reward: uADA is minted under another policy only (util.py:144 key lookup): REJECT)
#   row 29: uada.py:44-51 (Reward: two identical-valued own-script inputs both count as unlocked, 10 ada (:46-51): ACCEPT)
#   row 30: uada.py:49 (Reward: an output at a PubKeyCredential with the own hash is not at the ScriptCredential (:49, :65): ACCEPT)
#   row 31: uada.py:63-66 (Reward: an output at another script credential is not locked in this script (:64-66): ACCEPT)
#   row 32: uada.py:63-66 (Reward: a locked output at the own script credential with a staking part still counts (:64-66): ACCEPT)
#   row 33: uada.py:187-189 (Reward: the reference input holds no auth NFT (:187-189): REJECT)
#   row 34: uada.py:187-189 (Reward: the reference input holds an NFT of another policy (:187-189): REJECT)
#   row 35: uada.py:187-189 (Reward: the auth NFT is listed at quantity 0 (util.py:164-167, > 0): REJECT)
#   row 36: uada.py:187-189 (Reward: the auth policy is held under a non-empty token name, the check names the empty one (:188): REJECT)
#   row 37: uada.py:184-186 (Reward: the redeemer index 1 selects the second reference input, which carries the NFT (:184-186): ACCEPT)
#   row 38: uada.py:184-189 (Reward: index 0 selects the reference input without the NFT although input 1 has it (:184-189): REJECT)
#   row 39: uada.py:184-186 (Reward: reference input index 4 is beyond the list (:184-186): REJECT)
#   row 40: uada.py:190-193 (Reward: the fee parameters come by datum hash from the witness map (prelude.py:83-84): ACCEPT)
#   row 41: uada.py:190-193 (Reward: the datum hash has no witness (prelude.py:84, dict subscript): REJECT)
#   row 42: uada.py:190-193 (Reward: the reference input carries no datum (prelude.py:87-89): REJECT)
#   row 43: uada.py:91-96 (Reward: fee = ceil(100000000 / 3) = 33333334, paid in full (:93-96): ACCEPT)
#   row 44: uada.py:93-96 (Reward: 33333333 paid is below ceil(100000000 / 3) (:93-96, :114-116): REJECT)
#   row 45: uada.py:93-96 (Reward: fee = 3 * 100000000 / 2 = 150000000 exactly (:93-96): ACCEPT)
#   row 46: uada.py:114-116 (Reward: 149999999 paid against the exact fee 150000000 (:114-116): REJECT)
#   row 47: uada.py:91-96 (Reward: ceil is 100, below the min fee 2000000, so the min fee is charged (:94-96): ACCEPT)
#   row 48: uada.py:114-116 (Reward: the min fee 2000000 is owed although the fraction is smaller (:91-96, :114-116): REJECT)
#   row 49: uada.py:93 (Reward: a zero denominator makes ceil_fraction divide by zero (:93, std fractions.py:111): REJECT)
#   row 50: uada.py:91-92 (Reward: Nothing percent charges the min fee exactly, 3000000 paid (:91-92, :204-213): ACCEPT)
#   row 51: uada.py:204-213 (Reward: a net mint charges the mint fee 3000000, not the withdrawal fee 1000000 (:204-213): REJECT)
#   row 52: uada.py:194-203 (Reward: a net burn charges withdrawal fee ceil(1/50 * 100000000) = 2000000, not the mint fee (:194-203): ACCEPT)
#   row 53: uada.py:114-116 (Reward: 1999999 paid against the withdrawal fee 2000000 (:114-116): REJECT)
#   row 54: uada.py:110 (Reward: min fee 999999 is below 1000000, so no payout is needed and the payout index is never read (:110): ACCEPT)
#   row 55: uada.py:110-116 (Reward: min fee 1000000 reaches the threshold and the payout is checked (:110-116): ACCEPT)
#   row 56: uada.py:114-116 (Reward: 999999 paid against the fee 1000000 (:114-116): REJECT)
#   row 57: uada.py:111 (Reward: a fee of 1000000 with a payout index 9 beyond the outputs (:111): REJECT)
#   row 58: uada.py:112 (Reward: the payout output is not at the treasury address (:112): REJECT)
#   row 59: uada.py:112 (Reward: the payout address differs from the treasury address in its staking part (:112, full Address equality): REJECT)
#   row 60: uada.py:113 (Reward: the payout output datum differs from treasury_out_datum (:113): REJECT)
#   row 61: uada.py:113 (Reward: the payout output has no datum while treasury_out_datum is inline (:113): REJECT)
#   row 62: uada.py:113 (Reward: treasury_out_datum is a datum hash and the payout carries that same hash (:113): ACCEPT)
#   row 63: uada.py:111-112 (Reward: a treasury output exists at index 0 but the redeemer index names the script output (:111-112): REJECT)
#   row 64: uada.py:111 (Reward: the indexed payout is the first of two treasury outputs, the second is ignored (:111): ACCEPT)
#   row 65: uada.py:114-116 (Reward: the payout holds more than the fee (:114-116, >=): ACCEPT)
#   row 66: uada.py:163-165 (Reward: a WithdrawUAdaStakingPosition redeemer is not a ContractInteractionRedeemer (:163-165, :214-215): REJECT)
#   row 67: uada.py:163-165 (Reward: a Nothing redeemer is not a ContractInteractionRedeemer (:163-165, :214-215): REJECT)
#   row 68: uada.py:214-215 (A certifying purpose reaches assert False (:135, util.py:32, :214-215): REJECT)
#   row 69: uada.py:214-215 (A voting purpose reaches assert False (:135, util.py:32, :214-215): REJECT)
#   row 70: uada.py:159-162 (Spend: redeemer index -1 wraps to the last input, which holds the NFT (:159, compiler.py:661-663): ACCEPT)
#   row 71: uada.py:159-162 (Spend: redeemer index -2 wraps to input 0, which holds no NFT (:159-162): REJECT)
#   row 72: uada.py:159 (Spend: redeemer index -3 is before the first of two inputs (:159): REJECT)
#   row 73: uada.py:184-186 (Reward: reference index -1 wraps to the last reference input, which carries the NFT (:184-186): ACCEPT)
#   row 74: uada.py:184-189 (Reward: reference index -2 wraps to the first reference input, which has no NFT (:184-189): REJECT)
#   row 75: uada.py:111-116 (Reward: payout index -1 wraps to the last output, the treasury payout (:111-116): ACCEPT)
#   row 76: uada.py:111-112 (Reward: payout index -2 wraps to the script output, not the treasury (:111-112): REJECT)
#   row 77: uada.py:111 (Reward: payout index -3 is before the first of two outputs (:111): REJECT)
"""Battery CU-115-teddyswap-uada (FAITHFUL on the pinned source).

Oracle: pinned uada.py @ b961f5e9 read with its sibling util.py and the
OpShin prelude/std. One OpShin validator, three purposes: minting needs the
own ScriptCredential in the withdrawals (:138-145); spending a position needs
the withdrawal and the NFT of the datum in the input at the redeemer index
(:147-162); rewarding checks the mint of uADA against locked minus unlocked
lovelace, the auth NFT reference input, the fee parameters and the treasury
payout (:163-213). Every row verdict is read from those lines, never from
the artifact.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-115-teddyswap-uada"
TAG = "cu115"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(HERE, UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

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


R = []


def row(name, cite, desc, data, datum, red, verdict):
    R.append((name, cite, desc, data, datum, red, verdict))


U = "uada.py:"
P100 = fee_params(mint_pct=frac(1, 100))     # mint fee ceil(volume / 100); 1000000 at volume 100 ada
# ---------------- minting (:138-145) ----------------
row("mint withdrawal present", U + "138-145", "Mint: the own ScriptCredential is a withdrawals key (:142, :70-80): ACCEPT",
    mctx(), None, NOTHING_D, "accept")
row("mint withdrawal absent", U + "70-80", "Mint: the withdrawals map is empty (:78-80): REJECT",
    mctx(wd=C.Map(())), None, NOTHING_D, "reject")
row("mint withdrawal key is a pubkey credential", U + "77-79", "Mint: the own hash only as a PubKeyCredential key, not StakingHash(ScriptCredential) (:77-79): REJECT",
    mctx(wd=wdrl(cred_key(H))), None, NOTHING_D, "reject")
row("mint withdrawal for another script", U + "77-79", "Mint: only another script's credential withdraws (:79): REJECT",
    mctx(wd=wdrl(cred_script(OTHER_H))), None, NOTHING_D, "reject")
row("mint own among several withdrawals", U + "79", "Mint: the own credential among several withdrawal keys (:79): ACCEPT",
    mctx(wd=wdrl(cred_script(OTHER_H), cred_key(H), cred_script(H))), None, NOTHING_D, "accept")
# ---------------- spending (:147-162) ----------------
SPIN = [own_in(0), nft_in()]
row("spend ok nft at input 1", U + "147-162", "Spend: withdrawal present and the NFT is held by the input at redeemer index 1 (:155-162): ACCEPT",
    sctx(SPIN, datum=position(), red=withdraw(1)), position(), withdraw(1), "accept")
row("spend ok nft at own input 0", U + "159-162", "Spend: index 0 is the spent input itself, which holds the NFT (:159-162): ACCEPT",
    sctx([own_in(0, NFT), nft_in(assets=())], datum=position(), red=withdraw(0)),
    position(), withdraw(0), "accept")
row("spend no withdrawal", U + "155", "Spend: the withdrawals map is empty (:155, :78-80): REJECT",
    sctx(SPIN, wd=C.Map(()), datum=position(), red=withdraw(1)), position(), withdraw(1), "reject")
row("spend withdrawal pubkey credential", U + "77-79", "Spend: the own hash withdraws only as a PubKeyCredential (:77-79): REJECT",
    sctx(SPIN, wd=wdrl(cred_key(H)), datum=position(), red=withdraw(1)), position(), withdraw(1), "reject")
row("spend nft quantity zero", U + "160-162", "Spend: the indexed input lists the NFT at quantity 0 (util.py:164-167, > 0): REJECT",
    sctx([own_in(0), nft_in(assets=[(NFT_POL, NFT_TN, 0)])], datum=position(), red=withdraw(1)), position(), withdraw(1), "reject")
row("spend nft in another input", U + "159-162", "Spend: the NFT sits in input 1 but the redeemer index names input 0 (:159-162): REJECT",
    sctx(SPIN, datum=position(), red=withdraw(0)), position(), withdraw(0), "reject")
row("spend index out of range", U + "159", "Spend: the redeemer index 7 is beyond the input list (:159): REJECT",
    sctx(SPIN, datum=position(), red=withdraw(7)), position(), withdraw(7), "reject")
row("spend nft other token name", U + "160-162", "Spend: the indexed input holds the NFT policy under another token name (util.py:164-167): REJECT",
    sctx([own_in(0), nft_in(assets=[(NFT_POL, b"other", 1)])], datum=position(), red=withdraw(1)), position(), withdraw(1), "reject")
row("spend nft other policy", U + "160-162", "Spend: the indexed input holds the token name under another policy (util.py:164-167): REJECT",
    sctx([own_in(0), nft_in(assets=[(OTHER_H, NFT_TN, 1)])], datum=position(), red=withdraw(1)), position(), withdraw(1), "reject")
row("spend datum is Nothing", U + "149", "Spend: the datum is Nothing (constructor 6), not a UAdaStakingPosition (:149): REJECT",
    sctx(SPIN, datum=NOTHING_D, red=withdraw(1)), NOTHING_D, withdraw(1), "reject")
row("spend no datum", U + "121", "Spend: the spent input carries no datum, so the datum is Nothing (:121, :149): REJECT",
    sctx(SPIN, datum=None, red=withdraw(1)), None, withdraw(1), "reject")
row("spend redeemer contract interaction", U + "148-151", "Spend: a ContractInteractionRedeemer is not a WithdrawUAdaStakingPosition, falling to assert False (:150, :214-215): REJECT",
    sctx(SPIN, datum=position(), red=interact(1, 0)), position(), interact(1, 0), "reject")
row("spend redeemer nothing", U + "148-151", "Spend: a Nothing redeemer (constructor 6) is not a WithdrawUAdaStakingPosition (:150, :214-215): REJECT",
    sctx(SPIN, datum=position(), red=NOTHING_D), position(), NOTHING_D, "reject")
row("spend own ref not among inputs", U + "135", "Spend: the own reference is absent from the inputs, so get_script_hash fails first (:135, util.py:26): REJECT",
    sctx(SPIN, datum=position(), red=withdraw(1), ref=(OWN_TX, 9)), position(), withdraw(1), "reject")
# ---------------- rewarding (:163-213) ----------------
row("reward mint ok", U + "163-213", "Reward: net mint of 100 ada, uADA minted exactly, 1 percent fee paid to the treasury (:172-213): ACCEPT",
    mint_ctx(params=P100), None, interact(0, 1), "accept")
row("reward burn ok", U + "194-203", "Reward: net burn of 100 ada charges the withdrawal fee, the mint fee is ignored (:194-203): ACCEPT",
    burn_ctx(params=fee_params(mint_min=9 * ADA)), None, interact(0, 1), "accept")
row("reward mint quantity mismatch", U + "179-181", "Reward: the minted uADA differs from locked minus unlocked (:178-181, util.py:144): REJECT",
    mint_ctx(mnt=mint_of((H, b"uADA", 99 * ADA)), params=P100), None, interact(0, 1), "reject")
row("reward burn sign mismatch", U + "178-181", "Reward: a net burn of 100 ada with a positive mint of 100 ada (:178-181): REJECT",
    rctx([sin(0, 105 * ADA), USER_IN], [SCRIPT_OUT(5 * ADA), PAYOUT(2 * ADA)], MINT100, [params_ref()], interact(0, 1)),
    None, interact(0, 1), "reject")
row("reward extra token under own policy", U + "179-181", "Reward: a second token name under the own policy (util.py:145, len == 1): REJECT",
    mint_ctx(mnt=mint_of((H, b"uADA", 100 * ADA), (H, b"extra", 1)), params=P100), None, interact(0, 1), "reject")
row("reward wrong token name", U + "170", "Reward: the minted name is uADB not uADA (:170, util.py:144 key lookup): REJECT",
    mint_ctx(mnt=mint_of((H, b"uADB", 100 * ADA)), params=P100), None, interact(0, 1), "reject")
row("reward no mint entry zero diff", U + "179-181", "Reward: locked equals unlocked and no own-policy mint entry exists, so the subscript fails (util.py:144): REJECT",
    rctx([sin(0, 5 * ADA), USER_IN], [SCRIPT_OUT(5 * ADA)], C.empty_map(), [params_ref()], interact(0, 5)),
    None, interact(0, 5), "reject")
row("reward zero mint zero diff", U + "194-213", "Reward: locked equals unlocked with a zero uADA entry, mint fee 500000 is below the threshold (:110, :204-213): ACCEPT",
    rctx([sin(0, 5 * ADA), USER_IN], [SCRIPT_OUT(5 * ADA)], mint_of((H, b"uADA", 0)), [params_ref()], interact(0, 5)),
    None, interact(0, 5), "accept")
row("reward other policy mint only", U + "179-181", "Reward: uADA is minted under another policy only (util.py:144 key lookup): REJECT",
    mint_ctx(mnt=mint_of((OTHER_H, b"uADA", 100 * ADA)), params=P100), None, interact(0, 1), "reject")
row("reward two script inputs counted", U + "44-51", "Reward: two identical-valued own-script inputs both count as unlocked, 10 ada (:46-51): ACCEPT",
    mint_ctx(inputs=[sin(0, 5 * ADA), sin(1, 5 * ADA, txid=TX2), USER_IN], outputs=[SCRIPT_OUT(110 * ADA), PAYOUT(1 * ADA)],
             params=P100), None, interact(0, 1), "accept")
row("reward key address same hash not counted", U + "49", "Reward: an output at a PubKeyCredential with the own hash is not at the ScriptCredential (:49, :65): ACCEPT",
    mint_ctx(outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA), out(kaddr(H), 50 * ADA)], params=P100),
    None, interact(0, 1), "accept")
row("reward foreign script output not counted", U + "63-66", "Reward: an output at another script credential is not locked in this script (:64-66): ACCEPT",
    mint_ctx(outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA), out(saddr(OTHER_H), 40 * ADA)], params=P100),
    None, interact(0, 1), "accept")
row("reward staked script output counted", U + "63-66", "Reward: a locked output at the own script credential with a staking part still counts (:64-66): ACCEPT",
    mint_ctx(outputs=[SCRIPT_OUT(105 * ADA, a=saddr(H, STAKE)), PAYOUT(1 * ADA)], params=P100),
    None, interact(0, 1), "accept")
row("reward auth nft missing", U + "187-189", "Reward: the reference input holds no auth NFT (:187-189): REJECT",
    mint_ctx(refs=[params_ref(P100, assets=())]), None, interact(0, 1), "reject")
row("reward auth nft other policy", U + "187-189", "Reward: the reference input holds an NFT of another policy (:187-189): REJECT",
    mint_ctx(refs=[params_ref(P100, assets=((OTHER_AUTH, b"", 1),))]), None, interact(0, 1), "reject")
row("reward auth nft quantity zero", U + "187-189", "Reward: the auth NFT is listed at quantity 0 (util.py:164-167, > 0): REJECT",
    mint_ctx(refs=[params_ref(P100, assets=((AUTH, b"", 0),))]), None, interact(0, 1), "reject")
row("reward auth nft wrong token name", U + "187-189", "Reward: the auth policy is held under a non-empty token name, the check names the empty one (:188): REJECT",
    mint_ctx(refs=[params_ref(P100, assets=((AUTH, b"x", 1),))]), None, interact(0, 1), "reject")
row("reward ref index selects nft input", U + "184-186", "Reward: the redeemer index 1 selects the second reference input, which carries the NFT (:184-186): ACCEPT",
    mint_ctx(refs=[params_ref(None, assets=(), idx=0), params_ref(P100, idx=1)], ref_idx=1), None, interact(1, 1), "accept")
row("reward ref index selects bare input", U + "184-189", "Reward: index 0 selects the reference input without the NFT although input 1 has it (:184-189): REJECT",
    mint_ctx(refs=[params_ref(None, assets=(), idx=0), params_ref(P100, idx=1)], ref_idx=0), None, interact(0, 1), "reject")
row("reward ref index out of range", U + "184-186", "Reward: reference input index 4 is beyond the list (:184-186): REJECT",
    mint_ctx(params=P100, ref_idx=4), None, interact(4, 1), "reject")
row("reward fee params hash resolved", U + "190-193", "Reward: the fee parameters come by datum hash from the witness map (prelude.py:83-84): ACCEPT",
    mint_ctx(refs=[params_ref(datum="hash")], datums=C.Map(((C.b(DHASH), P100),))), None, interact(0, 1), "accept")
row("reward fee params hash unresolved", U + "190-193", "Reward: the datum hash has no witness (prelude.py:84, dict subscript): REJECT",
    mint_ctx(refs=[params_ref(datum="hash")]), None, interact(0, 1), "reject")
row("reward fee params no datum", U + "190-193", "Reward: the reference input carries no datum (prelude.py:87-89): REJECT",
    mint_ctx(refs=[params_ref(datum="none")]), None, interact(0, 1), "reject")
row("reward fraction ceil 1/3", U + "91-96", "Reward: fee = ceil(100000000 / 3) = 33333334, paid in full (:93-96): ACCEPT",
    mint_ctx(params=fee_params(mint_pct=frac(1, 3)), payout=33_333_334), None, interact(0, 1), "accept")
row("reward fraction floor 1/3 short", U + "93-96", "Reward: 33333333 paid is below ceil(100000000 / 3) (:93-96, :114-116): REJECT",
    mint_ctx(params=fee_params(mint_pct=frac(1, 3)), payout=33_333_333), None, interact(0, 1), "reject")
row("reward fraction exact 3/2", U + "93-96", "Reward: fee = 3 * 100000000 / 2 = 150000000 exactly (:93-96): ACCEPT",
    mint_ctx(params=fee_params(mint_pct=frac(3, 2)), payout=150 * ADA), None, interact(0, 1), "accept")
row("reward fraction exact 3/2 short", U + "114-116", "Reward: 149999999 paid against the exact fee 150000000 (:114-116): REJECT",
    mint_ctx(params=fee_params(mint_pct=frac(3, 2)), payout=150 * ADA - 1), None, interact(0, 1), "reject")
row("reward fraction below min fee", U + "91-96", "Reward: ceil is 100, below the min fee 2000000, so the min fee is charged (:94-96): ACCEPT",
    mint_ctx(params=fee_params(mint_min=2 * ADA, mint_pct=frac(1, 1_000_000)), payout=2 * ADA), None, interact(0, 1), "accept")
row("reward fraction below min fee short", U + "114-116", "Reward: the min fee 2000000 is owed although the fraction is smaller (:91-96, :114-116): REJECT",
    mint_ctx(params=fee_params(mint_min=2 * ADA, mint_pct=frac(1, 1_000_000)), payout=2 * ADA - 1), None, interact(0, 1), "reject")
row("reward fraction zero denominator", U + "93", "Reward: a zero denominator makes ceil_fraction divide by zero (:93, std fractions.py:111): REJECT",
    mint_ctx(params=fee_params(mint_pct=frac(1, 0)), payout=1 * ADA), None, interact(0, 1), "reject")
row("reward nothing percent min fee", U + "91-92", "Reward: Nothing percent charges the min fee exactly, 3000000 paid (:91-92, :204-213): ACCEPT",
    mint_ctx(params=fee_params(mint_min=3 * ADA), payout=3 * ADA), None, interact(0, 1), "accept")
row("reward mint fee not withdrawal fee", U + "204-213", "Reward: a net mint charges the mint fee 3000000, not the withdrawal fee 1000000 (:204-213): REJECT",
    mint_ctx(params=fee_params(mint_min=3 * ADA, wd_min=1 * ADA), payout=1 * ADA), None, interact(0, 1), "reject")
row("reward burn fraction withdrawal fee", U + "194-203", "Reward: a net burn charges withdrawal fee ceil(1/50 * 100000000) = 2000000, not the mint fee (:194-203): ACCEPT",
    burn_ctx(params=fee_params(mint_min=9 * ADA, mint_pct=frac(1, 2), wd_pct=frac(1, 50)), payout=2 * ADA), None, interact(0, 1), "accept")
row("reward burn fraction short", U + "114-116", "Reward: 1999999 paid against the withdrawal fee 2000000 (:114-116): REJECT",
    burn_ctx(params=fee_params(mint_min=9 * ADA, wd_pct=frac(1, 50)), payout=2 * ADA - 1), None, interact(0, 1), "reject")
row("reward fee below threshold no payout", U + "110", "Reward: min fee 999999 is below 1000000, so no payout is needed and the payout index is never read (:110): ACCEPT",
    mint_ctx(params=fee_params(mint_min=999_999), outputs=[SCRIPT_OUT(105 * ADA)], pay_idx=9), None, interact(0, 9), "accept")
row("reward fee at threshold needs payout", U + "110-116", "Reward: min fee 1000000 reaches the threshold and the payout is checked (:110-116): ACCEPT",
    mint_ctx(params=fee_params(mint_min=1 * ADA), payout=1 * ADA), None, interact(0, 1), "accept")
row("reward fee at threshold payout short", U + "114-116", "Reward: 999999 paid against the fee 1000000 (:114-116): REJECT",
    mint_ctx(params=fee_params(mint_min=1 * ADA), payout=1 * ADA - 1), None, interact(0, 1), "reject")
row("reward payout index out of range", U + "111", "Reward: a fee of 1000000 with a payout index 9 beyond the outputs (:111): REJECT",
    mint_ctx(params=fee_params(mint_min=1 * ADA), pay_idx=9), None, interact(0, 9), "reject")
row("reward payout wrong address", U + "112", "Reward: the payout output is not at the treasury address (:112): REJECT",
    mint_ctx(params=fee_params(mint_min=1 * ADA), outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA, a=kaddr(USER))]), None, interact(0, 1), "reject")
row("reward payout treasury stake part differs", U + "112", "Reward: the payout address differs from the treasury address in its staking part (:112, full Address equality): REJECT",
    mint_ctx(params=fee_params(mint_min=1 * ADA), outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA, a=kaddr(TREAS, STAKE))]), None, interact(0, 1), "reject")
row("reward payout wrong datum", U + "113", "Reward: the payout output datum differs from treasury_out_datum (:113): REJECT",
    mint_ctx(params=fee_params(mint_min=1 * ADA), outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA, d=inl(C.i(8)))]), None, interact(0, 1), "reject")
row("reward payout no datum", U + "113", "Reward: the payout output has no datum while treasury_out_datum is inline (:113): REJECT",
    mint_ctx(params=fee_params(mint_min=1 * ADA), outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA, d=C.Constr(0, ()))]), None, interact(0, 1), "reject")
row("reward payout datum hash form", U + "113", "Reward: treasury_out_datum is a datum hash and the payout carries that same hash (:113): ACCEPT",
    mint_ctx(params=fee_params(mint_min=1 * ADA, tdatum=dhash(DHASH)), outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA, d=dhash(DHASH))]), None, interact(0, 1), "accept")
row("reward payout index picks wrong output", U + "111-112", "Reward: a treasury output exists at index 0 but the redeemer index names the script output (:111-112): REJECT",
    mint_ctx(params=fee_params(mint_min=1 * ADA), outputs=[PAYOUT(1 * ADA), SCRIPT_OUT(105 * ADA)], pay_idx=1), None, interact(0, 1), "reject")
row("reward payout first of two", U + "111", "Reward: the indexed payout is the first of two treasury outputs, the second is ignored (:111): ACCEPT",
    mint_ctx(params=fee_params(mint_min=1 * ADA), outputs=[SCRIPT_OUT(105 * ADA), PAYOUT(1 * ADA), PAYOUT(5 * ADA)], pay_idx=1), None, interact(0, 1), "accept")
row("reward payout surplus ok", U + "114-116", "Reward: the payout holds more than the fee (:114-116, >=): ACCEPT",
    mint_ctx(params=fee_params(mint_min=1 * ADA), payout=7 * ADA), None, interact(0, 1), "accept")
row("reward redeemer withdraw", U + "163-165", "Reward: a WithdrawUAdaStakingPosition redeemer is not a ContractInteractionRedeemer (:163-165, :214-215): REJECT",
    mint_ctx(params=P100, red=withdraw(1)), None, withdraw(1), "reject")
row("reward redeemer nothing", U + "163-165", "Reward: a Nothing redeemer is not a ContractInteractionRedeemer (:163-165, :214-215): REJECT",
    mint_ctx(params=P100, red=NOTHING_D), None, NOTHING_D, "reject")
# ---------------- other purposes ----------------
row("certifying purpose", U + "214-215", "A certifying purpose reaches assert False (:135, util.py:32, :214-215): REJECT",
    C.script_context(C.tx_info(tx_id=OWN_TX), NOTHING_D, C.certifying_script_info(0)), None, NOTHING_D, "reject")
row("voting purpose", U + "214-215", "A voting purpose reaches assert False (:135, util.py:32, :214-215): REJECT",
    C.script_context(C.tx_info(tx_id=OWN_TX), NOTHING_D, C.voting_script_info()), None, NOTHING_D, "reject")
# ---------------- Python negative indices (OpShin 0.20.0 compiler.py:655-667) ----------------
row("spend negative index -1 last input", U + "159-162", "Spend: redeemer index -1 wraps to the last input, which holds the NFT (:159, compiler.py:661-663): ACCEPT",
    sctx(SPIN, datum=position(), red=withdraw(-1)), position(), withdraw(-1), "accept")
row("spend negative index -2 first input", U + "159-162", "Spend: redeemer index -2 wraps to input 0, which holds no NFT (:159-162): REJECT",
    sctx(SPIN, datum=position(), red=withdraw(-2)), position(), withdraw(-2), "reject")
row("spend negative index before the start", U + "159", "Spend: redeemer index -3 is before the first of two inputs (:159): REJECT",
    sctx(SPIN, datum=position(), red=withdraw(-3)), position(), withdraw(-3), "reject")
row("reward ref index -1 last input", U + "184-186", "Reward: reference index -1 wraps to the last reference input, which carries the NFT (:184-186): ACCEPT",
    mint_ctx(refs=[params_ref(None, assets=(), idx=0), params_ref(P100, idx=1)], ref_idx=-1), None, interact(-1, 1), "accept")
row("reward ref index -2 first input", U + "184-189", "Reward: reference index -2 wraps to the first reference input, which has no NFT (:184-189): REJECT",
    mint_ctx(refs=[params_ref(None, assets=(), idx=0), params_ref(P100, idx=1)], ref_idx=-2), None, interact(-2, 1), "reject")
row("reward payout index -1 last output", U + "111-116", "Reward: payout index -1 wraps to the last output, the treasury payout (:111-116): ACCEPT",
    mint_ctx(params=P100, pay_idx=-1), None, interact(0, -1), "accept")
row("reward payout index -2 script output", U + "111-112", "Reward: payout index -2 wraps to the script output, not the treasury (:111-112): REJECT",
    mint_ctx(params=P100, pay_idx=-2), None, interact(0, -2), "reject")
row("reward payout index before the start", U + "111", "Reward: payout index -3 is before the first of two outputs (:111): REJECT",
    mint_ctx(params=P100, pay_idx=-3), None, interact(0, -3), "reject")


cases = [(n, d, dt, rd, v, v) for (n, _c, _d, d, dt, rd, v) in R]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
