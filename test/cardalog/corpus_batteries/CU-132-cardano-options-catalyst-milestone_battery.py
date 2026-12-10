# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-132-cardano-options-catalyst-milestone):
#   unit: CU-132-cardano-options-catalyst-milestone
#   original: geniusyield/cardano-options-catalyst-m2 @ 5becc49909e32187a59f883ccde5e55d1fd388a5 : aiken/options/validators/option.ak
#   fetched blob sha: ec6e42f2f72ecd505fd813fc9f15f5fdaa4a7d2a (origin: github; bytes fetched at the pinned commit)
#   source sha256: fd2a8709ea08b739f701849fb6f2481b5747d279778ec2f82d596f98688db25b (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane w3f open-world re-expression): the source has two
# validator blocks with different compile-time parameters, option_spend(nft_policy_id,
# fee_config_nft) (option.ak:131) and option_mint(nft_policy_id, spend_hash)
# (option.ak:351). The artifact is one two-purpose program whose params are
# the union, `:- param(nft_policy_id, bytes)`, `:- param(fee_config_nft, data)`
# (an AssetClass, option.ak:131) and `:- param(spend_hash, bytes)`, bound from
# the sidecar CU-132-cardano-options-catalyst-milestone.params.json
# (SUB-PARAM-1; deployment configuration, sha256 bound by the checker). The
# sidecar instantiates the fee-enabled configuration (a non-ADA fee-config NFT);
# every other purpose is `else fail` (option.ak:330, 426).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3f re-expression).
# WIRE SHAPE (verified row-by-row against the fetched original option.ak; the
# data declarations live in lib/geniusyield/options/types.ak of the same
# commit and are consumed by the destructuring and `when` sites cited here):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum OptionDatum = Constr 0 with 9 fields (ref, token, start, end, cancel_cutoff, deposit, payment, price, seller_key) @ option.ak:140-150
#   redeemer OptionRedeemer = Execute{amount} Constr 0 [Int] | Retrieve Constr 1 | CancelEarly Constr 2 @ option.ak:164-168
#   mint redeemer OutputReference = Constr 0 [transaction_id, output_index] @ option.ak:352
# WIRE-DATUM: Constr(tags=0;arity=9) @ option.ak:140-150 | none @ option.ak:138
# WIRE-REDEEMER: Constr(tags=0;arity=1) @ option.ak:168 | Constr(tags=1;arity=0) @ option.ak:269 | Constr(tags=2;arity=0) @ option.ak:301 | Constr(tags=0;arity=2) @ option.ak:352 | Constr:3:0 (row 43 no fourth OptionRedeemer case) @ option.ak:164-168
#   row 1: option.ak:168-264 (Execute, all conditions: both ACCEPT)
#   row 2: option.ak:173-177 (Execute, validity lower bound before start: both REJECT)
#   row 3: option.ak:173-177 (Execute, validity upper bound after end: both REJECT)
#   row 4: option.ak:63-68 (Execute, upper bound +inf: both REJECT)
#   row 5: option.ak:54-60 (Execute, lower bound -inf: both REJECT)
#   row 6: option.ak:180-181 (Execute, burnt amount differs: both REJECT)
#   row 7: option.ak:184 (Execute, NFT not in the deposit output: both REJECT)
#   row 8: option.ak:187-194 (Execute, deposit datum changed: both REJECT)
#   row 9: option.ak:187-194 (Execute, deposit datum by hash: both REJECT)
#   row 10: option.ak:70-76 (Execute, two outputs at the own address: both REJECT)
#   row 11: option.ak:70-76 (Execute, no output at the own address: both REJECT)
#   row 12: option.ak:197-212 (Execute, deposit taken above amount: both REJECT)
#   row 13: option.ak:201-212 (Execute, lovelace taken from a non-ADA pair: both REJECT)
#   row 14: option.ak:201-212 (Execute, lovelace gained: both ACCEPT)
#   row 15: option.ak:215-222 (Execute, payment below price: both REJECT)
#   row 16: option.ak:236-250 (Execute, fee underpaid: both REJECT)
#   row 17: option.ak:236-250 (Execute, fee overpaid: both ACCEPT)
#   row 18: option.ak:230-232 (Execute, fee-config reference input missing: both REJECT)
#   row 19: option.ak:83-97 (Execute, first reference input lacks the fee NFT, the second has it: both ACCEPT)
#   row 20: option.ak:91-92 (Execute, fee-config datum by hash: both REJECT)
#   row 21: option.ak:86-96 (Execute, two fee-config inputs, first one wins and needs a fee: both REJECT)
#   row 22: option.ak:86-96 (Execute, two fee-config inputs, first one wins and is free: both ACCEPT)
#   row 23: option.ak:233-234 (Execute, fee numerator 0 needs no fee: both ACCEPT)
#   row 24: option.ak:206-212 (Execute, ADA deposit, lovelace taken within amount: both ACCEPT)
#   row 25: option.ak:206-212 (Execute, ADA deposit, lovelace taken above amount: both REJECT)
#   row 26: option.ak:180-181 (Execute, amount zero: both ACCEPT)
#   row 27: option.ak:180-222 (Execute, negative amount with matching mint and deposit growth: both ACCEPT)
#   row 28: option.ak:269-296 (Retrieve, all conditions: both ACCEPT)
#   row 29: option.ak:270-271 (Retrieve, NFT not burnt: both REJECT)
#   row 30: option.ak:273 (Retrieve, seller does not sign: both REJECT)
#   row 31: option.ak:276 (Retrieve, before end: both REJECT)
#   row 32: option.ak:279-288 (Retrieve, only a script-credential output with the seller hash: both REJECT)
#   row 33: option.ak:54-60 (Retrieve, lower bound -inf: both REJECT)
#   row 34: option.ak:279-288 (Retrieve, the seller output is the second output: both ACCEPT)
#   row 35: option.ak:301-326 (CancelEarly, all conditions: both ACCEPT)
#   row 36: option.ak:305 (CancelEarly, upper bound at the cutoff: both REJECT)
#   row 37: option.ak:314-315 (CancelEarly, unsold tokens short-burnt: both REJECT)
#   row 38: option.ak:317-318 (CancelEarly, NFT not burnt: both REJECT)
#   row 39: option.ak:302 (CancelEarly, seller does not sign: both REJECT)
#   row 40: option.ak:308-313 (CancelEarly, ADA deposit burns lovelace minus the minimum: both ACCEPT)
#   row 41: option.ak:138 (spend: datum absent: both REJECT)
#   row 42: option.ak:159-160 (spend: own input not found: both REJECT)
#   row 43: option.ak:164-168 (spend: unknown redeemer tag: both REJECT)
#   row 44: option.ak:330 (rewarding purpose is else fail: both REJECT)
#   row 45: option.ak:361-362 (mint: burn is always allowed: both ACCEPT)
#   row 46: option.ak:361-362 (mint: nothing minted under the policy is allowed: both ACCEPT)
#   row 47: option.ak:364-422 (mint: all conditions: both ACCEPT)
#   row 48: option.ak:381-382 (mint: referenced UTxO not consumed: both REJECT)
#   row 49: option.ak:70-76 (mint: two deposit outputs: both REJECT)
#   row 50: option.ak:70-76 (mint: no deposit output: both REJECT)
#   row 51: option.ak:393 (mint: deposit datum ref differs: both REJECT)
#   row 52: option.ak:393 (mint: deposit datum token differs: both REJECT)
#   row 53: option.ak:405 (mint: NFT missing from the deposit: both REJECT)
#   row 54: option.ak:407-411 (mint: deposit below the minted amount: both REJECT)
#   row 55: option.ak:390-396 (mint: deposit datum by hash: both REJECT)
#   row 56: option.ak:365-369 (mint: deposit address carries a staking credential: both REJECT)
#   row 57: option.ak:365-369 (mint: deposit at a key address: both REJECT)
#   row 58: option.ak:399-411 (mint: ADA deposit after the 3 ADA minimum: both ACCEPT)
#   row 59: option.ak:399-411 (mint: ADA deposit one short: both REJECT)
#!/usr/bin/env python3
"""Battery CU-132-cardano-options-catalyst-milestone.

Oracle: pinned aiken/options/validators/option.ak @ 5becc499 (option_spend:
Execute / Retrieve / CancelEarly; option_mint). Dual-verdict rows:
(name, data, datum, redeemer, orig, art).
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
UNIT = "CU-132-cardano-options-catalyst-milestone"
TAG = "cu132"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

NFTP = bytes.fromhex("ab" * 28)     # sidecar nft_policy_id
FEEP = bytes.fromhex("fe" * 28)     # sidecar fee_config_nft policy
FEEN = b"fee"
SPEND_H = bytes.fromhex("cd" * 28)  # sidecar spend_hash
OPTP = bytes.fromhex("44" * 28)     # option-token policy (own mint policy)
DEPP = bytes.fromhex("42" * 28)
DEPN = b"dep"
PAYP = bytes.fromhex("43" * 28)
PAYN = b"pay"
S1 = bytes.fromhex("11" * 28)
SX = bytes.fromhex("99" * 28)
FEE_ADDR_H = bytes.fromhex("f1" * 28)
REFTX = bytes.fromhex("31" * 32)
REFIDX = 2
OTHER_TX = bytes.fromhex("32" * 32)
OWN_TX = bytes.fromhex("35" * 32)
DATUM_HASH = bytes([0x77]) * 32
NAME = hashlib.sha256(bytes([REFIDX]) + REFTX).digest()   # expected_token_name
OPTN = NAME


def sc_addr(h, stake=None):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing() if stake is None else C.just(stake)))


def pk_addr(h):
    return C.Constr(0, (C.Constr(0, (C.b(h),)), C.nothing()))


OWN_ADDR = sc_addr(SPEND_H)
FEE_ADDR = pk_addr(FEE_ADDR_H)


def value(lovelace, toks=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    by = {}
    for p, n, q in toks:
        by.setdefault(p, []).append((n, q))
    for p in sorted(by):
        pairs.append((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in sorted(by[p])))))
    return C.Map(tuple(pairs))


def rng(lo=None, lo_closed=True, hi=None, hi_closed=True):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


def ac(p, n):
    return C.Constr(0, (C.b(p), C.b(n)))


def oref(tx=REFTX, idx=REFIDX):
    return C.Constr(0, (C.b(tx), C.i(idx)))


def odatum(end=5000, cutoff=3000, deposit=(DEPP, DEPN), payment=(PAYP, PAYN), price=(2, 1),
           token=None, ref=None, seller=S1):
    return C.Constr(0, (
        oref() if ref is None else ref,
        ac(OPTP, OPTN) if token is None else token,
        C.i(1000), C.i(end), C.i(cutoff),
        ac(*deposit), ac(*payment),
        C.Constr(0, (C.i(price[0]), C.i(price[1]))),
        C.b(seller)))


D0 = odatum()
D_ADA = odatum(deposit=(b"", b""))


def inline(d):
    return C.Constr(2, (d,))


def hashed():
    return C.Constr(1, (C.b(DATUM_HASH),))


NODATUM = C.Constr(0, ())


def txout(addr, val, datum=NODATUM):
    return C.Constr(0, (addr, val, datum, C.nothing()))


def tin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def mint_map(entries):
    by = {}
    for p, n, q in entries:
        by.setdefault(p, []).append((n, q))
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in by[p]))) for p in by))


def fee_cfg(num=1, den=10, addr=FEE_ADDR):
    return C.Constr(0, (C.List(()), C.i(0), addr, C.i(num), C.i(den)))


def fee_ref(cfg=None, hashed_datum=False, with_nft=True, txid=OTHER_TX, idx=0):
    toks = ((FEEP, FEEN, 1),) if with_nft else ()
    d = hashed() if hashed_datum else inline(fee_cfg() if cfg is None else cfg)
    return tin(txid, idx, txout(pk_addr(S1), value(2_000_000, toks), d))


EXEC = C.Constr(0, (C.i(10),))
RETR = C.Constr(1, ())
CANC = C.Constr(2, ())
OWN_IN_VAL = value(10_000_000, ((DEPP, DEPN, 100), (NFTP, NAME, 1)))


def spend(red=EXEC, datum=None, own_val=None, outs=None, refs=None, mint=None, validity=None,
          signers=(S1,), own_ref=(OWN_TX, 0), in_ref=(OWN_TX, 0), info_datum=True, purpose=None):
    datum = D0 if datum is None else datum
    own_val = OWN_IN_VAL if own_val is None else own_val
    own_in = tin(in_ref[0], in_ref[1], txout(OWN_ADDR, own_val, inline(datum)))
    info = C.tx_info(inputs=[own_in], reference_inputs=[fee_ref()] if refs is None else refs,
                     outputs=[] if outs is None else outs, mint=mint,
                     validity=rng(1000, True, 5000, True) if validity is None else validity,
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(own_ref[0], own_ref[1], datum if info_datum else None)
    return C.script_context(info, red, si), (datum if info_datum else None), red


def dep_out(lovelace=10_000_000, dep=90, pay=20, nft=1, datum=None, addr=None):
    toks = []
    if dep:
        toks.append((DEPP, DEPN, dep))
    if pay:
        toks.append((PAYP, PAYN, pay))
    if nft:
        toks.append((NFTP, NAME, nft))
    return txout(OWN_ADDR if addr is None else addr, value(lovelace, tuple(toks)),
                 inline(D0) if datum is None else datum)


def fee_out(q=2):
    return txout(FEE_ADDR, value(2_000_000, ((PAYP, PAYN, q),) if q else ()))


BURN10 = mint_map([(OPTP, OPTN, -10)])
EX_OUTS = [dep_out(), fee_out()]


def exec_(**kw):
    kw.setdefault("outs", EX_OUTS)
    kw.setdefault("mint", BURN10)
    return spend(EXEC, **kw)


rows = []


def R(cite, desc, name, triple, orig, art=None):
    data, dt, rd = triple
    rows.append((cite, desc, name, data, dt, rd, orig, art if art is not None else orig))


R("", "", "execute ok", exec_(), "accept")
R("", "", "execute early", exec_(validity=rng(999, True, 5000, True)), "reject")
R("", "", "execute late", exec_(validity=rng(1000, True, 5001, True)), "reject")
R("", "", "execute upper posinf", exec_(validity=rng(1000, True, None, True)), "reject")
R("", "", "execute lower neginf", exec_(validity=rng(None, True, 5000, True)), "reject")
R("", "", "execute wrong burn", exec_(mint=mint_map([(OPTP, OPTN, -9)])), "reject")
R("", "", "execute nft missing", exec_(outs=[dep_out(nft=0), fee_out()]), "reject")
R("", "", "execute datum changed", exec_(outs=[dep_out(datum=inline(odatum(end=6000))), fee_out()]), "reject")
R("", "", "execute datum hash", exec_(outs=[dep_out(datum=hashed()), fee_out()]), "reject")
R("", "", "execute two deposit outputs", exec_(outs=[dep_out(), dep_out(), fee_out()]), "reject")
R("", "", "execute no deposit output", exec_(outs=[fee_out()]), "reject")
R("", "", "execute taken above amount", exec_(outs=[dep_out(dep=85), fee_out()]), "reject")
R("", "", "execute lovelace taken", exec_(outs=[dep_out(lovelace=9_000_000), fee_out()]), "reject")
R("", "", "execute lovelace gained", exec_(outs=[dep_out(lovelace=11_000_000), fee_out()]), "accept")
R("", "", "execute payment low", exec_(outs=[dep_out(pay=19), fee_out()]), "reject")
R("", "", "execute fee underpaid", exec_(outs=[dep_out(), fee_out(1)]), "reject")
R("", "", "execute fee overpaid", exec_(outs=[dep_out(), fee_out(3)]), "accept")
R("", "", "execute no fee ref", exec_(refs=[]), "reject")
R("", "", "execute fee second ref", exec_(refs=[fee_ref(with_nft=False, txid=OTHER_TX, idx=5), fee_ref()]), "accept")
R("", "", "execute fee datum hash", exec_(refs=[fee_ref(hashed_datum=True)]), "reject")
R("", "", "execute fee first wins paid", exec_(refs=[fee_ref(), fee_ref(cfg=fee_cfg(0, 1), idx=6)],
                                                  outs=[dep_out()]), "reject")
R("", "", "execute fee first wins free", exec_(refs=[fee_ref(cfg=fee_cfg(0, 1)), fee_ref(idx=6)],
                                                 outs=[dep_out()]), "accept")
R("", "", "execute fee numerator zero", exec_(refs=[fee_ref(cfg=fee_cfg(0, 1))], outs=[dep_out()]), "accept")
R("", "", "execute ada deposit within amount",
  exec_(datum=D_ADA, own_val=value(10_000_000, ((NFTP, NAME, 1),)),
        outs=[txout(OWN_ADDR, value(9_999_990, ((PAYP, PAYN, 20), (NFTP, NAME, 1))), inline(D_ADA)), fee_out()]),
  "accept")
R("", "", "execute ada deposit above amount",
  exec_(datum=D_ADA, own_val=value(10_000_000, ((NFTP, NAME, 1),)),
        outs=[txout(OWN_ADDR, value(9_999_989, ((PAYP, PAYN, 20), (NFTP, NAME, 1))), inline(D_ADA)), fee_out()]),
  "reject")
R("", "", "execute amount zero",
  spend(C.Constr(0, (C.i(0),)), outs=[dep_out(dep=100, pay=0), fee_out(0)], mint=None), "accept")
R("", "", "execute negative amount",
  spend(C.Constr(0, (C.i(-5),)), outs=[dep_out(dep=105, pay=0), fee_out(0)],
        mint=mint_map([(OPTP, OPTN, 5)])), "accept")
# Retrieve
BURN_NFT = mint_map([(NFTP, NAME, -1)])
SELLER_OUT = txout(pk_addr(S1), value(2_000_000))
R("", "", "retrieve ok", spend(RETR, outs=[SELLER_OUT], mint=BURN_NFT, validity=rng(5000, True, None)), "accept")
R("", "", "retrieve nft not burnt", spend(RETR, outs=[SELLER_OUT], validity=rng(5000, True, None)), "reject")
R("", "", "retrieve unsigned", spend(RETR, outs=[SELLER_OUT], mint=BURN_NFT, validity=rng(5000, True, None), signers=()), "reject")
R("", "", "retrieve early", spend(RETR, outs=[SELLER_OUT], mint=BURN_NFT, validity=rng(4999, True, None)), "reject")
R("", "", "retrieve script credential output",
  spend(RETR, outs=[txout(sc_addr(S1), value(2_000_000))], mint=BURN_NFT, validity=rng(5000, True, None)), "reject")
R("", "", "retrieve lower neginf", spend(RETR, outs=[SELLER_OUT], mint=BURN_NFT, validity=rng(None, True, None)), "reject")
R("", "", "retrieve seller output second",
  spend(RETR, outs=[txout(pk_addr(SX), value(2_000_000)), SELLER_OUT], mint=BURN_NFT, validity=rng(5000, True, None)), "accept")
# CancelEarly
CANCEL_MINT = mint_map([(OPTP, OPTN, -100), (NFTP, NAME, -1)])
R("", "", "cancel ok", spend(CANC, mint=CANCEL_MINT, validity=rng(1000, True, 2999, True)), "accept")
R("", "", "cancel at cutoff", spend(CANC, mint=CANCEL_MINT, validity=rng(1000, True, 3000, True)), "reject")
R("", "", "cancel short burn",
  spend(CANC, mint=mint_map([(OPTP, OPTN, -99), (NFTP, NAME, -1)]), validity=rng(1000, True, 2999, True)), "reject")
R("", "", "cancel nft not burnt", spend(CANC, mint=mint_map([(OPTP, OPTN, -100)]), validity=rng(1000, True, 2999, True)), "reject")
R("", "", "cancel unsigned", spend(CANC, mint=CANCEL_MINT, validity=rng(1000, True, 2999, True), signers=()), "reject")
R("", "", "cancel ada deposit",
  spend(CANC, datum=D_ADA, own_val=value(10_000_000, ((NFTP, NAME, 1),)),
        mint=mint_map([(OPTP, OPTN, -7_000_000), (NFTP, NAME, -1)]), validity=rng(1000, True, 2999, True)), "accept")
# other spend shapes
R("", "", "no spent datum", exec_(info_datum=False), "reject")
R("", "", "own input missing", exec_(in_ref=(OWN_TX, 1)), "reject")
R("", "", "unknown redeemer", spend(C.Constr(3, ()), outs=EX_OUTS, mint=BURN10), "reject")
R("", "", "rewarding purpose", exec_(purpose=C.rewarding_script_info()), "reject")


# ---- minting ----
def mrow(minted=10, ref_input=True, outs=None, mint_extra=(), purpose=None):
    mint = mint_map([(OPTP, OPTN, minted)] + list(mint_extra))
    inputs = [tin(REFTX if ref_input else OTHER_TX, REFIDX, txout(pk_addr(S1), value(5_000_000)))]
    info = C.tx_info(inputs=inputs, outputs=[] if outs is None else outs, mint=mint, signatories=[])
    si = purpose if purpose is not None else C.minting_script_info(OPTP)
    red = oref()
    return C.script_context(info, red, si), None, red


def mdep(dep=10, datum=None, addr=None, nft=1, lovelace=3_000_000, deposit=(DEPP, DEPN)):
    toks = []
    if dep:
        toks.append((DEPP, DEPN, dep))
    if nft:
        toks.append((NFTP, NAME, nft))
    d = odatum(deposit=deposit) if datum is None else datum
    return txout(sc_addr(SPEND_H) if addr is None else addr, value(lovelace, tuple(toks)), inline(d))


R("", "", "mint burn", mrow(minted=-5, ref_input=False), "accept")
R("", "", "mint nothing", mrow(minted=0, ref_input=False), "accept")
R("", "", "mint ok", mrow(outs=[mdep()]), "accept")
R("", "", "mint ref not consumed", mrow(ref_input=False, outs=[mdep()]), "reject")
R("", "", "mint two deposits", mrow(outs=[mdep(), mdep()]), "reject")
R("", "", "mint no deposit", mrow(outs=[]), "reject")
R("", "", "mint datum ref differs", mrow(outs=[mdep(datum=odatum(ref=oref(OTHER_TX, 0)))]), "reject")
R("", "", "mint datum token differs", mrow(outs=[mdep(datum=odatum(token=ac(OPTP, b"other")))]), "reject")
R("", "", "mint nft missing", mrow(outs=[mdep(nft=0)]), "reject")
R("", "", "mint deposit short", mrow(outs=[mdep(dep=9)]), "reject")
R("", "", "mint datum hash",
  mrow(outs=[txout(sc_addr(SPEND_H), value(3_000_000, ((DEPP, DEPN, 10), (NFTP, NAME, 1))), hashed())]), "reject")
R("", "", "mint staking credential address",
  mrow(outs=[mdep(addr=sc_addr(SPEND_H, C.Constr(0, (C.Constr(0, (C.Constr(0, (C.b(S1),)),)),))))]), "reject")
R("", "", "mint key address", mrow(outs=[mdep(addr=pk_addr(SPEND_H))]), "reject")
R("", "", "mint ada deposit ok",
  mrow(outs=[mdep(dep=0, lovelace=3_000_010, deposit=(b"", b""))]), "accept")
R("", "", "mint ada deposit short",
  mrow(outs=[mdep(dep=0, lovelace=3_000_009, deposit=(b"", b""))]), "reject")

# header-row numbering: Execute rows 1-27, Retrieve 28-34, Cancel 35-40,
# spend shapes 41-44, mint rows 45-59 (matches the header).
cases = [(n, d, dt, rd, v, a) for (_c, _d, n, d, dt, rd, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
