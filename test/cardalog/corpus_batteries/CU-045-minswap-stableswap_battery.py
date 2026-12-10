# PROVENANCE (lane w3f-clog-kp, mechanically checked against the sha-verified orig-cache ground truth r29 entry CU-045-minswap-stableswap):
#   unit: CU-045-minswap-stableswap
#   original: minswap/minswap-stableswap @ 0f093d57f158572437f7fb02b967672508867a19 : validators/pool_validator.ak
#   fetched blob sha: 02a02f405ed55d30a4c25666eb0f32b79869850d (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3ca2f971829a569cf4a938fb8ea999433083ba910cbfd957d1c1979a127715dc (== ledger pin)
# DEPLOYMENT: PoolParams is the validator parameter (pool_validator.ak:19),
# bound whole from the sidecar (CU-045-minswap-stableswap.params.json, sha256
# bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact rendering WithdrawAdminFee
# (:259-352) and UpdateAmpOrStakeCredential (:355-452). ApplyPool (:63-258)
# is not rendered (disclosed); dict.size(redeemers)==1 (:310) is unchecked
# (disclosed fail-open row).
# WIRE SHAPE (verified against the pinned original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PoolDatum destructured at pool_validator.ak:120-123 (balances,
#   total_liquidity, amp, order_hash) as Constr 0 [list<int>, int, int, bytes];
#   params: PoolParams destructured at :74-86 (nft_asset, lp_asset, assets, ...)
#   as Constr 0 [nft, lp, licenseSymbol, admin, maxDeadline, assets, multiples,
#   fee, adminFee, feeDenominator] per the sibling types module imported at :16.
#   redeemer: PoolRedeemer ApplyPool Constr 0 [input_indexes, license_idx] |
#   WithdrawAdminFee Constr 1 [admin_index, fee_to_index] |
#   UpdateAmpOrStakeCredential Constr 2 [admin_index] @ pool_validator.ak:29-56.
# WIRE-DATUM: Constr:0:4 | none @ pool_validator.ak:120-123
# WIRE-REDEEMER: Constr:0:2 | Constr:1:2 | Constr:2:1 | Constr:3:1 @ pool_validator.ak:29-56
#   row 1: pool_validator.ak:259-352 (withdraw admin fee exact: output balances equal datum balances, fee output holds the accumulated fees, admin token present, no mint: both ACCEPT)
#   row 2: pool_validator.ak:286-289 (withdraw admin fee with the pool output datum resolved by hash through the datums map: both ACCEPT)
#   row 3: pool_validator.ak:275 (withdraw admin fee with two pool outputs: both REJECT)
#   row 4: pool_validator.ak:275 (withdraw admin fee with no pool output: both REJECT)
#   row 5: pool_validator.ak:310-313 (withdraw admin fee with the pool NFT missing on the input: both REJECT)
#   row 6: pool_validator.ak:310-313 (withdraw admin fee with pool NFT quantity 2 on the output: both REJECT)
#   row 7: pool_validator.ak:314-315 (withdraw admin fee pool output with an extra token (check_pool_value entry count): both REJECT)
#   row 8: pool_validator.ak:316-317 (withdraw admin fee with the output datum amp changed: both REJECT)
#   row 9: pool_validator.ak:318-320 (withdraw admin fee with output balances below the datum balances: both REJECT)
#   row 10: pool_validator.ak:332-340 (withdraw admin fee paying one lovelace less than the accumulated fee: both REJECT)
#   row 11: pool_validator.ak:326 (withdraw admin fee with fee_to index out of range: both REJECT)
#   row 12: pool_validator.ak:343-345 (withdraw admin fee with no admin token on the admin input: both REJECT)
#   row 13: pool_validator.ak:347-351 (withdraw admin fee minting a token: both REJECT)
#   row 14: pool_validator.ak:355-452 (update amp with balances, total liquidity and order hash unchanged, pool value balances unchanged, admin token present: both ACCEPT)
#   row 15: pool_validator.ak:371-378 (update amp with a changed stake credential part on the pool output (payment credential same): both ACCEPT)
#   row 16: pool_validator.ak:386-389 (update amp with the pool output datum resolved by hash: both ACCEPT)
#   row 17: pool_validator.ak:410-414 (update amp with output datum balances changed: both REJECT)
#   row 18: pool_validator.ak:410-414 (update amp with output datum total liquidity changed: both REJECT)
#   row 19: pool_validator.ak:410-414 (update amp with output datum order hash changed: both REJECT)
#   row 20: pool_validator.ak:443-444 (update amp with the pool value balances changed: both REJECT)
#   row 21: pool_validator.ak:416-421 (update amp with the pool NFT missing on the output: both REJECT)
#   row 22: pool_validator.ak:446-448 (update amp with no admin token on the admin input: both REJECT)
#   row 23: pool_validator.ak:449-451 (update amp minting a token: both REJECT)
#   row 24: pool_validator.ak:371-378 (update amp with no output at the pool payment credential: both REJECT)
#   row 25: pool_validator.ak:371-378 (update amp with two outputs at the pool payment credential: both REJECT)
#   row 26: pool_validator.ak:310 (withdraw admin fee valid but a second script redeemer is present (dict.size(redeemers)==1 unchecked): original REJECTS, artifact accepts, disclosed)
#   row 27: pool_validator.ak:33 (apply pool with empty input indexes: both REJECT)
#   row 28: pool_validator.ak:63-258 (apply pool with an out-of-range input index: both REJECT)
#   row 29: pool_validator.ak:27-28 (spending with no datum: both REJECT)
#   row 30: pool_validator.ak:27-28 (minting purpose has no clause: both REJECT)
#   row 31: pool_validator.ak:29-56 (spending with an unknown redeemer constructor: both REJECT)
#!/usr/bin/env python3
"""Battery CU-045-minswap-stableswap (PARTIAL).

Oracle: the pinned pool_validator.ak @ 0f093d57, validate_pool
(:19-56) with validate_withdraw_admin_fee (:259-352) and
validate_update_amp_or_update_stake_credential (:355-452) rendered;
ApplyPool (:63-258) rejected fail-closed (disclosed). The
dict.size(redeemers)==1 conjuncts (:310, :412) are not checkable
(disclosed fail-open row).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts", "cost"))
import contexts as C
import battery_lib_cardalog as B

EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-045-minswap-stableswap"
TAG = "cu045"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

SH = bytes([0x06]) * 28
NFTSYM = bytes([0x71]) * 28
LPSYM = bytes([0x72]) * 28
ADMSYM = bytes([0x74]) * 28
BCS = bytes([0x62]) * 28
CS2 = bytes([0x63]) * 28
OTHER = bytes([0x77]) * 28
OH = bytes([0x5A]) * 28
BAL = [1_000_000, 500_000, 300_000]
DATUMHASH = bytes([0xAB]) * 32


def txid(b):
    return bytes([b]) * 32


def sc(h):
    return C.Constr(1, (C.b(h),))


def pk(h):
    return C.Constr(0, (C.b(h),))


def saddr(h=SH, stake=None):
    return C.Constr(0, (sc(h), C.nothing() if stake is None else stake))


def paddr(h):
    return C.Constr(0, (pk(h), C.nothing()))


def val(lov, toks=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lov)),)))]
    grouped = {}
    for pol, name, q in toks:
        grouped.setdefault(pol, []).append((C.b(name), C.i(q)))
    for pol, items in grouped.items():
        pairs.append((C.b(pol), C.Map(tuple(items))))
    return C.Map(tuple(pairs))


def mintmap(toks=()):
    grouped = {}
    for pol, name, q in toks:
        grouped.setdefault(pol, []).append((C.b(name), C.i(q)))
    return C.Map(tuple((C.b(pol), C.Map(tuple(items))) for pol, items in grouped.items()))


def txout(addr, v, datum):
    if datum is None:
        d = C.Constr(0, ())
    elif isinstance(datum, tuple):
        d = C.Constr(1, (C.b(datum[1]),))
    else:
        d = C.Constr(2, (datum,))
    return C.Constr(0, (addr, v, d, C.nothing()))


def txin(refb, out, refidx=0):
    return C.Constr(0, (C.tx_out_ref(txid(refb), refidx), out))


def pdatum(bal=None, tl=10_000_000, amp=100, oh=OH):
    bs = BAL if bal is None else bal
    return C.Constr(0, (C.List(tuple(C.i(x) for x in bs)), C.i(tl), C.i(amp), C.b(oh)))


def pool_val(a=1_100_000, b=550_000, c=300_000, lp=777, nft=1, extra=()):
    toks = [(BCS, b"TOKENB", b), (CS2, b"TOKENC", c), (NFTSYM, b"poolnft", nft), (LPSYM, b"poolnft", lp)]
    return val(a, toks + list(extra))


def pool_in(datum=None, **kw):
    return txin(0x20, txout(saddr(), pool_val(**kw), pdatum() if datum is None else datum))


def admin_in(refb=0x22):
    return txin(refb, txout(paddr(OTHER), val(2_000_000, [(ADMSYM, b"admin", 1)]), None))


def fee_out(lov=100_000, b=50_000, c=None):
    toks = [(BCS, b"TOKENB", b)]
    if c is not None:
        toks.append((CS2, b"TOKENC", c))
    return txout(paddr(OTHER), val(lov, toks), None)


def wfee_ctx(rd=None, outs=None, cins=None, mint=(), datums=None, datum="present"):
    ins = [pool_in(), admin_in()] if cins is None else cins
    o = [txout(saddr(), pool_val(a=1_000_000, b=500_000), pdatum()), fee_out()] if outs is None else outs
    info = C.tx_info(inputs=list(ins), outputs=list(o), mint=mintmap(mint),
                     datums=C.Map(tuple((C.b(h), d) for h, d in datums)) if datums else None)
    d = pdatum() if datum == "present" else datum
    si = C.spending_script_info(txid(0x20), 0, d)
    r = C.Constr(1, (C.i(1), C.i(1))) if rd is None else rd
    return C.script_context(info, r, si), d, r


def upd_ctx(rd=None, outs=None, cins=None, mint=(), datums=None):
    ins = [pool_in(), admin_in()] if cins is None else cins
    o = [txout(saddr(), pool_val(), pdatum(amp=200))] if outs is None else outs
    info = C.tx_info(inputs=list(ins), outputs=list(o), mint=mintmap(mint),
                     datums=C.Map(tuple((C.b(h), d) for h, d in datums)) if datums else None)
    si = C.spending_script_info(txid(0x20), 0, pdatum())
    r = C.Constr(2, (C.i(1),)) if rd is None else rd
    return C.script_context(info, r, si), pdatum(), r


rows = []


def R(cite, desc, name, data, dt, rd, v, art=None):
    rows.append((cite, desc, name, data, dt, rd, v, art if art is not None else v))


S = "pool_validator.ak"
PD = pdatum()
d, _, rd = wfee_ctx()
R(S + ":259-352", "withdraw admin fee exact: output balances equal datum balances, fee output holds the accumulated fees, admin token present, no mint: both ACCEPT",
  "wfee valid", d, PD, rd, "accept")
hash_out = txout(saddr(), pool_val(a=1_000_000, b=500_000), ("hash", DATUMHASH))
d, _, _ = wfee_ctx(outs=[hash_out, fee_out()], datums=[(DATUMHASH, PD)])
R(S + ":286-289", "withdraw admin fee with the pool output datum resolved by hash through the datums map: both ACCEPT",
  "wfee datum by hash", d, PD, rd, "accept")
d, _, _ = wfee_ctx(outs=[txout(saddr(), pool_val(a=1_000_000, b=500_000), pdatum()),
                         txout(saddr(), pool_val(a=1_000_000, b=500_000), pdatum()), fee_out()])
R(S + ":275", "withdraw admin fee with two pool outputs: both REJECT",
  "wfee two pool outputs", d, PD, rd, "reject")
d, _, _ = wfee_ctx(outs=[fee_out()])
R(S + ":275", "withdraw admin fee with no pool output: both REJECT",
  "wfee no pool output", d, PD, rd, "reject")
d, _, _ = wfee_ctx(cins=[pool_in(nft=0), admin_in()])
R(S + ":310-313", "withdraw admin fee with the pool NFT missing on the input: both REJECT",
  "wfee nft missing in", d, PD, rd, "reject")
d, _, _ = wfee_ctx(outs=[txout(saddr(), pool_val(a=1_000_000, b=500_000, nft=2), pdatum()), fee_out()])
R(S + ":310-313", "withdraw admin fee with pool NFT quantity 2 on the output: both REJECT",
  "wfee nft two out", d, PD, rd, "reject")
d, _, _ = wfee_ctx(outs=[txout(saddr(), pool_val(a=1_000_000, b=500_000, extra=[(bytes([0x19]) * 28, b"junk", 1)]), pdatum()), fee_out()])
R(S + ":314-315", "withdraw admin fee pool output with an extra token (check_pool_value entry count): both REJECT",
  "wfee extra token", d, PD, rd, "reject")
d, _, _ = wfee_ctx(outs=[txout(saddr(), pool_val(a=1_000_000, b=500_000), pdatum(amp=101)), fee_out()])
R(S + ":316-317", "withdraw admin fee with the output datum amp changed: both REJECT",
  "wfee datum changed", d, PD, rd, "reject")
d, _, _ = wfee_ctx(outs=[txout(saddr(), pool_val(a=999_999, b=500_000), pdatum()), fee_out(lov=100_001)])
R(S + ":318-320", "withdraw admin fee with output balances below the datum balances: both REJECT",
  "wfee balances short", d, PD, rd, "reject")
d, _, _ = wfee_ctx(outs=[txout(saddr(), pool_val(a=1_000_000, b=500_000), pdatum()), fee_out(lov=99_999)])
R(S + ":332-340", "withdraw admin fee paying one lovelace less than the accumulated fee: both REJECT",
  "wfee fee short", d, PD, rd, "reject")
d, _, _ = wfee_ctx(rd=C.Constr(1, (C.i(1), C.i(9))))
R(S + ":326", "withdraw admin fee with fee_to index out of range: both REJECT",
  "wfee fee idx oob", d, PD, C.Constr(1, (C.i(1), C.i(9))), "reject")
d, _, _ = wfee_ctx(cins=[pool_in(), txin(0x22, txout(paddr(OTHER), val(2_000_000), None))])
R(S + ":343-345", "withdraw admin fee with no admin token on the admin input: both REJECT",
  "wfee admin missing", d, PD, rd, "reject")
d, _, _ = wfee_ctx(mint=((ADMSYM, b"admin", 1),))
R(S + ":347-351", "withdraw admin fee minting a token: both REJECT",
  "wfee mint", d, PD, rd, "reject")
d, _, rd2 = upd_ctx()
R(S + ":355-452", "update amp with balances, total liquidity and order hash unchanged, pool value balances unchanged, admin token present: both ACCEPT",
  "upd amp valid", d, PD, rd2, "accept")
stake_out = txout(saddr(stake=C.just(pk(OTHER))), pool_val(), pdatum(amp=300))
d, _, _ = upd_ctx(outs=[stake_out])
R(S + ":371-378", "update amp with a changed stake credential part on the pool output (payment credential same): both ACCEPT",
  "upd stake changed", d, PD, rd2, "accept")
hash_out2 = txout(saddr(), pool_val(), ("hash", DATUMHASH))
d, _, _ = upd_ctx(outs=[hash_out2], datums=[(DATUMHASH, pdatum(amp=250))])
R(S + ":386-389", "update amp with the pool output datum resolved by hash: both ACCEPT",
  "upd datum by hash", d, PD, rd2, "accept")
d, _, _ = upd_ctx(outs=[txout(saddr(), pool_val(), pdatum(bal=[999_999, 500_000, 300_000], amp=200))])
R(S + ":410-414", "update amp with output datum balances changed: both REJECT",
  "upd balances changed", d, PD, rd2, "reject")
d, _, _ = upd_ctx(outs=[txout(saddr(), pool_val(), pdatum(tl=9_999_999, amp=200))])
R(S + ":410-414", "update amp with output datum total liquidity changed: both REJECT",
  "upd tl changed", d, PD, rd2, "reject")
d, _, _ = upd_ctx(outs=[txout(saddr(), pool_val(), pdatum(amp=200, oh=bytes([0x5B]) * 28))])
R(S + ":410-414", "update amp with output datum order hash changed: both REJECT",
  "upd oh changed", d, PD, rd2, "reject")
d, _, _ = upd_ctx(outs=[txout(saddr(), pool_val(a=1_100_001), pdatum(amp=200))])
R(S + ":443-444", "update amp with the pool value balances changed: both REJECT",
  "upd value changed", d, PD, rd2, "reject")
d, _, _ = upd_ctx(outs=[txout(saddr(), pool_val(nft=0), pdatum(amp=200))])
R(S + ":416-421", "update amp with the pool NFT missing on the output: both REJECT",
  "upd nft missing out", d, PD, rd2, "reject")
d, _, _ = upd_ctx(cins=[pool_in(), txin(0x22, txout(paddr(OTHER), val(2_000_000), None))])
R(S + ":446-448", "update amp with no admin token on the admin input: both REJECT",
  "upd admin missing", d, PD, rd2, "reject")
d, _, _ = upd_ctx(mint=((ADMSYM, b"admin", 1),))
R(S + ":449-451", "update amp minting a token: both REJECT",
  "upd mint", d, PD, rd2, "reject")
d, _, _ = upd_ctx(outs=[txout(paddr(OTHER), pool_val(), pdatum(amp=200))])
R(S + ":371-378", "update amp with no output at the pool payment credential: both REJECT",
  "upd no pool output", d, PD, rd2, "reject")
d, _, _ = upd_ctx(outs=[txout(saddr(), pool_val(), pdatum(amp=200)),
                        txout(saddr(stake=C.just(pk(OTHER))), pool_val(), pdatum(amp=200))])
R(S + ":371-378", "update amp with two outputs at the pool payment credential: both REJECT",
  "upd two pool outputs", d, PD, rd2, "reject")
# disclosed: second script redeemer present (dict.size(redeemers) == 1 unchecked)
info = C.tx_info(inputs=[pool_in(), admin_in()],
                 outputs=[txout(saddr(), pool_val(a=1_000_000, b=500_000), pdatum()), fee_out()],
                 redeemers=C.Map(((C.Constr(1, (C.tx_out_ref(txid(0x20), 0), C.just(PD))), C.i(0)),
                                  (C.minting_script_info(SH), C.i(0)))))
d = C.script_context(info, rd, C.spending_script_info(txid(0x20), 0, PD))
R(S + ":310", "withdraw admin fee valid but a second script redeemer is present (dict.size(redeemers)==1 unchecked): original REJECTS, artifact accepts, disclosed",
  "wfee extra redeemer", d, PD, rd, "reject", "accept")
# ApplyPool specimens (leg not rendered)
d, _, _ = wfee_ctx(rd=C.Constr(0, (C.List(()), C.i(1))))
R(S + ":33", "apply pool with empty input indexes: both REJECT",
  "apply empty indexes", d, PD, C.Constr(0, (C.List(()), C.i(1))), "reject")
d, _, _ = wfee_ctx(rd=C.Constr(0, (C.List((C.i(9),)), C.i(1))))
R(S + ":63-258", "apply pool with an out-of-range input index: both REJECT",
  "apply idx oob", d, PD, C.Constr(0, (C.List((C.i(9),)), C.i(1))), "reject")
# shapes
d, _, _ = wfee_ctx(datum=None)
R(S + ":27-28", "spending with no datum: both REJECT",
  "no datum", d, None, rd, "reject")
info = C.tx_info(inputs=[pool_in(), admin_in()], outputs=[txout(saddr(), pool_val(a=1_000_000, b=500_000), pdatum()), fee_out()])
d = C.script_context(info, rd, C.minting_script_info(SH))
R(S + ":27-28", "minting purpose has no clause: both REJECT",
  "minting purpose", d, None, rd, "reject")
d, _, _ = wfee_ctx(rd=C.Constr(3, (C.i(1),)))
R(S + ":29-56", "spending with an unknown redeemer constructor: both REJECT",
  "unknown redeemer", d, PD, C.Constr(3, (C.i(1),)), "reject")

cases = [(n, d, dt, rd_, v, a) for (_c, _d, n, d, dt, rd_, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
