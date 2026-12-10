# PROVENANCE (lane w3f-clog-kp, mechanically checked against the sha-verified orig-cache ground truth r29 entry CU-128-muesliswap-pool-contracts):
#   unit: CU-128-muesliswap-pool-contracts
#   original: MuesliSwapTeam/muesliswap-cardano-pool-contracts @ 19f5418d385f698b5caa758b5dc9804d52e89aed : dex/src/MuesliSwapPools/ConstantProductPool/OnChain.hs
#   fetched blob sha: 7e75df13a033fdd57de10e5fadb4e6e9d9f5d83b (origin: github; bytes fetched at the pinned commit)
#   source sha256: 7879dad21ac9261398fd5c932ed511f07db67eb07037310023e5ad1aadcfcbe7 (== ledger pin)
# DEPLOYMENT: the five PoolParams symbols (OnChain.hs:97-103) are deployment
# parameters bound from the sidecar (CU-128-muesliswap-pool-contracts.params.json,
# sha256 bound by the checker); the batcher license symbol is bound only by the
# unrendered ApplyPool leg and is not needed by the artifact.
# SOURCE COPY: v0.2.0 open-world artifact rendering the DirectSwap leg
# (validateDirectSwap, OnChain.hs:147-238). ApplyPool (:254-390) and hash-carried
# output datums are not rendered (disclosed rows).
# WIRE SHAPE (verified against the pinned original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PoolDatum = Constr 0 [coinA, coinB, totalLiquidity, swapFee], each coin
#   Constr 0 [currencySymbol, tokenName] @ OnChain.hs:154-159 (fields destructured
#   there; the type itself is imported at :42-48 of the pinned file).
#   redeemer: PoolRedeemer ApplyPool Constr 0 [batcherAddress, licenseIndex] |
#   DirectSwap Constr 1 [licenseIndex], dispatched @ OnChain.hs:112-119.
# WIRE-DATUM: Constr:0:4 | none @ OnChain.hs:154-159
# WIRE-REDEEMER: Constr:1:1 | Constr:0:2 | Constr:2:1 @ OnChain.hs:112-119
#   row 1: OnChain.hs:229-238 (direct swap A-to-B at the minimal B reserve meeting the fee bound, datum unchanged, license unexpired: both ACCEPT)
#   row 2: OnChain.hs:207-224 (direct swap leaving more B than the minimum: both ACCEPT)
#   row 3: OnChain.hs:207-224 (direct swap with unchanged reserves (inA = inB = 0): both ACCEPT)
#   row 4: OnChain.hs:207-224 (direct swap B-to-A at a reserve meeting the bound: both ACCEPT)
#   row 5: OnChain.hs:229-238 (direct swap with the output datum fee changed (the PoolDatum Eq ignores the fee): both ACCEPT)
#   row 6: OnChain.hs:232 (direct swap with license deadline equal to the open upper bound: both ACCEPT)
#   row 7: OnChain.hs:207-224 (direct swap with reserve B one below the bound: both REJECT)
#   row 8: OnChain.hs:207-212 (direct swap draining reserve B to zero: both REJECT)
#   row 9: OnChain.hs:236 (direct swap with output total liquidity changed: both REJECT)
#   row 10: OnChain.hs:236 (direct swap with output coin B changed: both REJECT)
#   row 11: OnChain.hs:236 (direct swap with output coin A changed: both REJECT)
#   row 12: OnChain.hs:186-194 (direct swap with no pool output at the own address: both REJECT)
#   row 13: OnChain.hs:186-194 (direct swap with two pool outputs at the own address: both REJECT)
#   row 14: OnChain.hs:186-194 (direct swap pool output at a different script address: both REJECT)
#   row 15: OnChain.hs:232 (direct swap factory coin missing on the output: both REJECT)
#   row 16: OnChain.hs:232 (direct swap factory coin quantity 2 on the output: both REJECT)
#   row 17: OnChain.hs:232 (direct swap factory coin missing on the input: both REJECT)
#   row 18: OnChain.hs:232 (direct swap LP quantity changed on the output: both REJECT)
#   row 19: OnChain.hs:232 (direct swap LP coin removed from the output: both REJECT)
#   row 20: OnChain.hs:229-231 (direct swap pool output with an extra junk token (pool-value shape): both REJECT)
#   row 21: OnChain.hs:186-194 (direct swap pool NFT quantity 2 on the output: both REJECT)
#   row 22: OnChain.hs:186-194 (direct swap with a second NFT token on the output: both REJECT)
#   row 23: OnChain.hs:234 (direct swap minting LP tokens: both REJECT)
#   row 24: OnChain.hs:234 (direct swap with a zero-quantity mint entry (mint map not mempty): both REJECT)
#   row 25: OnChain.hs:232 (direct swap with the license deadline inside the validity range (expired): both REJECT)
#   row 26: OnChain.hs:232 (direct swap with license deadline equal to the closed upper bound: both REJECT)
#   row 27: OnChain.hs:232 (direct swap with unbounded upper validity: both REJECT)
#   row 28: OnChain.hs:232 (direct swap license input carrying two license tokens: both REJECT)
#   row 29: OnChain.hs:232 (direct swap license input under the wrong policy: both REJECT)
#   row 30: OnChain.hs:199-200 (direct swap license index beyond the inputs: both REJECT)
#   row 31: OnChain.hs:199-200 (direct swap license index negative: both REJECT)
#   row 32: OnChain.hs:237-238 (direct swap with an unrelated inline-datum input: both ACCEPT)
#   row 33: OnChain.hs:237-238 (direct swap with a batcher order input (MuesliSwap_AMM datum): both REJECT)
#   row 34: OnChain.hs:237-238 (direct swap with an other-version order datum input: both ACCEPT)
#   row 35: OnChain.hs:237-238 (direct swap with a datum-hash input (batcher test reads inline datums only): both ACCEPT)
#   row 36: OnChain.hs:105-123 (spending with no datum: both REJECT)
#   row 37: OnChain.hs:105-123 (minting purpose has no spending clause: both REJECT)
#   row 38: OnChain.hs:113-123 (direct swap with an unknown redeemer constructor: both REJECT)
#   row 39: OnChain.hs:190 (direct swap pool output datum carried by hash and resolved in the datums map: original ACCEPTS, artifact rejects (inline-only), disclosed)
#   row 40: OnChain.hs:254-390 (apply pool with no user orders and the pool unchanged, batcher signed and licensed: original ACCEPTS, artifact rejects (leg not rendered), disclosed)
#!/usr/bin/env python3
"""Battery CU-128-muesliswap-pool-contracts (PARTIAL).

Oracle: the pinned OnChain.hs @ 19f5418d, mkPoolValidator (:105-123)
and validateDirectSwap (:147-238); PoolDatum/PoolRedeemer shapes and
the sibling helper semantics (assertPoolValue entry count, poolNFTOf,
licenseDeadline bsToInteger, hasNoInputFromBatcher) as cited per row
from the same pin's imports. ApplyPool and hash-carried output datums
are disclosed rows (not rendered).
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
UNIT = "CU-128-muesliswap-pool-contracts"
TAG = "cu128"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

SH = bytes([0x06]) * 28
NFTSYM = bytes([0x71]) * 28
LIQSYM = bytes([0x72]) * 28
FCS = bytes([0x73]) * 28
FTN = b"factory"
LICSYM = bytes([0x75]) * 28
BLICSYM = bytes([0x74]) * 28
BCS = bytes([0x62]) * 28
BTN = b"TOKENB"
NFTNAME = b"pool1"
OTHER = bytes([0x77]) * 28
RECIP = bytes([0x0E]) * 28
FEE = 30
DL = 3_000_000
DATUMHASH = bytes([0xAB]) * 32


def txid(b):
    return bytes([b]) * 32


def sc(h):
    return C.Constr(1, (C.b(h),))


def pk(h):
    return C.Constr(0, (C.b(h),))


def saddr(h=SH):
    return C.Constr(0, (sc(h), C.nothing()))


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


def coin(cs, tn):
    return C.Constr(0, (C.b(cs), C.b(tn)))


def pdatum(total=10_000_000, fee=FEE, ca=None, cb=None):
    return C.Constr(0, (coin(b"", b"") if ca is None else ca,
                        coin(BCS, BTN) if cb is None else cb, C.i(total), C.i(fee)))


def pool_val(a_lov, b_qty, lp=777, nft_qty=1, factory_qty=1, extra=(), nft_name=NFTNAME):
    toks = [(BCS, BTN, b_qty), (NFTSYM, nft_name, nft_qty), (FCS, FTN, factory_qty)]
    if lp is not None:
        toks.append((LIQSYM, NFTNAME, lp))
    toks += list(extra)
    return val(a_lov, toks)


def pool_in(refb=0x20, a=1_000_000, b=500_000, datum=None, **kw):
    return txin(refb, txout(saddr(), pool_val(a, b, **kw), pdatum() if datum is None else datum))


def pool_out(a=1_100_000, b=None, datum=None, addr=None, **kw):
    if b is None:
        b = min_b(a)
    return txout(saddr() if addr is None else addr, pool_val(a, b, **kw),
                 pdatum() if datum is None else datum)


def min_b(a_out, a_in=1_000_000, b_in=500_000, fee=FEE):
    # smallest BOut with ((AOut*10000-(AOut-AIn clamped)*fee)*(BOut*10000)) >= 1e8*AIn*BIn
    lhs_a = a_out * 10000 - max(0, a_out - a_in) * fee
    rhs = 100_000_000 * a_in * b_in
    need = -(-rhs // lhs_a)          # ceil for LHS_B
    return -(-need // 10000)


def min_a(b_out, a_in=500_000, b_in=1_000_000, fee=FEE):
    lhs_b = b_out * 10000 - max(0, b_out - b_in) * fee
    rhs = 100_000_000 * a_in * b_in
    need = -(-rhs // lhs_b)
    return -(-need // 10000)


def dbytes(n):
    return n.to_bytes((n.bit_length() + 7) // 8 or 1, "big")


def lic_in(refb=0x21, deadline=DL, sym=LICSYM, name=None, addrh=OTHER, extra=()):
    nm = dbytes(deadline) if name is None else name
    toks = [(sym, nm, 1)] + list(extra)
    return txin(refb, txout(paddr(addrh), val(2_000_000, toks), None))


def rng(lo, hi, lo_closed=True, hi_closed=True):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


VALID = rng(0, 2_000_000)


def direct_ctx(rd=None, outs=None, validity=VALID, mint=(), cins=None, datum="present",
               lic_idx=1, own_datum=None):
    ins = [pool_in(datum=own_datum), lic_in()] if cins is None else cins
    o = [pool_out(), txout(paddr(OTHER), val(1_000_000), None)] if outs is None else outs
    info = C.tx_info(inputs=list(ins), outputs=list(o), validity=validity, mint=mintmap(mint))
    d = pdatum() if datum == "present" else datum
    si = C.spending_script_info(txid(0x20), 0, d)
    r = C.Constr(1, (C.i(lic_idx),)) if rd is None else rd
    return C.script_context(info, r, si), d, r


def R(cite, desc, name, data, dt, rd, v, art=None):
    rows.append((cite, desc, name, data, dt, rd, v, art if art is not None else v))


rows = []
S = "OnChain.hs"
PD = pdatum()
B0 = min_b(1_100_000)

d, _, rd = direct_ctx()
R(S + ":229-238", "direct swap A-to-B at the minimal B reserve meeting the fee bound, datum unchanged, license unexpired: both ACCEPT",
  "direct A->B minimal", d, PD, rd, "accept")
d, _, _ = direct_ctx(outs=[pool_out(b=B0 + 1000), txout(paddr(OTHER), val(1), None)])
R(S + ":207-224", "direct swap leaving more B than the minimum: both ACCEPT",
  "direct more B", d, PD, rd, "accept")
d, _, _ = direct_ctx(outs=[pool_out(a=1_000_000, b=500_000), txout(paddr(OTHER), val(1), None)])
R(S + ":207-224", "direct swap with unchanged reserves (inA = inB = 0): both ACCEPT",
  "direct unchanged", d, PD, rd, "accept")
d, _, _ = direct_ctx(cins=[pool_in(a=500_000, b=1_000_000), lic_in()],
                     outs=[pool_out(a=min_a(1_100_000), b=1_100_000),
                           txout(paddr(OTHER), val(1), None)])
R(S + ":207-224", "direct swap B-to-A at a reserve meeting the bound: both ACCEPT",
  "direct B->A", d, PD, rd, "accept")
d, _, _ = direct_ctx(outs=[pool_out(datum=pdatum(fee=99)), txout(paddr(OTHER), val(1), None)])
R(S + ":229-238", "direct swap with the output datum fee changed (the PoolDatum Eq ignores the fee): both ACCEPT",
  "direct fee changed", d, PD, rd, "accept")
d, _, _ = direct_ctx(validity=rng(0, DL, True, False))
R(S + ":232", "direct swap with license deadline equal to the open upper bound: both ACCEPT",
  "license deadline open upper", d, PD, rd, "accept")
d, _, _ = direct_ctx(outs=[pool_out(b=B0 - 1), txout(paddr(OTHER), val(1), None)])
R(S + ":207-224", "direct swap with reserve B one below the bound: both REJECT",
  "direct B one short", d, PD, rd, "reject")
d, _, _ = direct_ctx(outs=[pool_out(b=0), txout(paddr(OTHER), val(1), None)])
R(S + ":207-212", "direct swap draining reserve B to zero: both REJECT",
  "direct B zero", d, PD, rd, "reject")
d, _, _ = direct_ctx(outs=[pool_out(datum=pdatum(total=10_000_001)), txout(paddr(OTHER), val(1), None)])
R(S + ":236", "direct swap with output total liquidity changed: both REJECT",
  "direct datum total changed", d, PD, rd, "reject")
d, _, _ = direct_ctx(outs=[pool_out(datum=pdatum(cb=coin(BCS, b"OTHERB"))), txout(paddr(OTHER), val(1), None)])
R(S + ":236", "direct swap with output coin B changed: both REJECT",
  "direct datum coinB changed", d, PD, rd, "reject")
d, _, _ = direct_ctx(outs=[pool_out(datum=pdatum(ca=coin(bytes([0x63]) * 28, b"X"))), txout(paddr(OTHER), val(1), None)])
R(S + ":236", "direct swap with output coin A changed: both REJECT",
  "direct datum coinA changed", d, PD, rd, "reject")
d, _, _ = direct_ctx(outs=[txout(paddr(OTHER), val(1), None)])
R(S + ":186-194", "direct swap with no pool output at the own address: both REJECT",
  "direct no pool output", d, PD, rd, "reject")
d, _, _ = direct_ctx(outs=[pool_out(), pool_out(), txout(paddr(OTHER), val(1), None)])
R(S + ":186-194", "direct swap with two pool outputs at the own address: both REJECT",
  "direct two pool outputs", d, PD, rd, "reject")
d, _, _ = direct_ctx(outs=[pool_out(addr=saddr(bytes([0x07]) * 28)), txout(paddr(OTHER), val(1), None)])
R(S + ":186-194", "direct swap pool output at a different script address: both REJECT",
  "direct pool out other addr", d, PD, rd, "reject")
d, _, _ = direct_ctx(outs=[pool_out(factory_qty=0), txout(paddr(OTHER), val(1), None)])
R(S + ":232", "direct swap factory coin missing on the output: both REJECT",
  "direct factory out missing", d, PD, rd, "reject")
d, _, _ = direct_ctx(outs=[pool_out(factory_qty=2), txout(paddr(OTHER), val(1), None)])
R(S + ":232", "direct swap factory coin quantity 2 on the output: both REJECT",
  "direct factory out two", d, PD, rd, "reject")
d, _, _ = direct_ctx(cins=[pool_in(factory_qty=0), lic_in()])
R(S + ":232", "direct swap factory coin missing on the input: both REJECT",
  "direct factory in missing", d, PD, rd, "reject")
d, _, _ = direct_ctx(outs=[pool_out(lp=778), txout(paddr(OTHER), val(1), None)])
R(S + ":232", "direct swap LP quantity changed on the output: both REJECT",
  "direct lp changed", d, PD, rd, "reject")
d, _, _ = direct_ctx(outs=[pool_out(lp=None), txout(paddr(OTHER), val(1), None)])
R(S + ":232", "direct swap LP coin removed from the output: both REJECT",
  "direct lp removed", d, PD, rd, "reject")
d, _, _ = direct_ctx(outs=[pool_out(extra=[(bytes([0x19]) * 28, b"junk", 5)]), txout(paddr(OTHER), val(1), None)])
R(S + ":229-231", "direct swap pool output with an extra junk token (pool-value shape): both REJECT",
  "direct extra token", d, PD, rd, "reject")
d, _, _ = direct_ctx(outs=[pool_out(nft_qty=2), txout(paddr(OTHER), val(1), None)])
R(S + ":186-194", "direct swap pool NFT quantity 2 on the output: both REJECT",
  "direct nft qty two", d, PD, rd, "reject")
d, _, _ = direct_ctx(outs=[pool_out(extra=[(NFTSYM, b"pool2", 1)]), txout(paddr(OTHER), val(1), None)])
R(S + ":186-194", "direct swap with a second NFT token on the output: both REJECT",
  "direct second nft", d, PD, rd, "reject")
d, _, _ = direct_ctx(mint=((LIQSYM, NFTNAME, 1),))
R(S + ":234", "direct swap minting LP tokens: both REJECT",
  "direct mint nonempty", d, PD, rd, "reject")
d, _, _ = direct_ctx(mint=((LIQSYM, NFTNAME, 0),))
R(S + ":234", "direct swap with a zero-quantity mint entry (mint map not mempty): both REJECT",
  "direct mint zero entry", d, PD, rd, "reject")
d, _, _ = direct_ctx(cins=[pool_in(), lic_in(deadline=1_500_000)])
R(S + ":232", "direct swap with the license deadline inside the validity range (expired): both REJECT",
  "license expired", d, PD, rd, "reject")
d, _, _ = direct_ctx(validity=rng(0, DL))
R(S + ":232", "direct swap with license deadline equal to the closed upper bound: both REJECT",
  "license deadline closed upper", d, PD, rd, "reject")
d, _, _ = direct_ctx(validity=rng(0, None))
R(S + ":232", "direct swap with unbounded upper validity: both REJECT",
  "unbounded upper", d, PD, rd, "reject")
d, _, _ = direct_ctx(cins=[pool_in(), lic_in(extra=[(LICSYM, b"second", 1)])])
R(S + ":232", "direct swap license input carrying two license tokens: both REJECT",
  "license two tokens", d, PD, rd, "reject")
d, _, _ = direct_ctx(cins=[pool_in(), lic_in(sym=bytes([0x19]) * 28)])
R(S + ":232", "direct swap license input under the wrong policy: both REJECT",
  "license wrong policy", d, PD, rd, "reject")
d, _, _ = direct_ctx(lic_idx=9)
R(S + ":199-200", "direct swap license index beyond the inputs: both REJECT",
  "license index oob", d, PD, C.Constr(1, (C.i(9),)), "reject")
d, _, _ = direct_ctx(lic_idx=-1)
R(S + ":199-200", "direct swap license index negative: both REJECT",
  "license index negative", d, PD, C.Constr(1, (C.i(-1),)), "reject")
d, _, _ = direct_ctx(cins=[pool_in(), lic_in(),
                           txin(0x22, txout(paddr(OTHER), val(1_000_000), C.Constr(0, (C.b(b"hello"),))))])
R(S + ":237-238", "direct swap with an unrelated inline-datum input: both ACCEPT",
  "unrelated datum input", d, PD, rd, "accept")
batcher_datum = C.Constr(0, (C.b(b"MuesliSwap_AMM"),))
d, _, _ = direct_ctx(cins=[pool_in(), lic_in(),
                           txin(0x22, txout(paddr(OTHER), val(1_000_000), batcher_datum))])
R(S + ":237-238", "direct swap with a batcher order input (MuesliSwap_AMM datum): both REJECT",
  "batcher input present", d, PD, rd, "reject")
d, _, _ = direct_ctx(cins=[pool_in(), lic_in(),
                           txin(0x22, txout(paddr(OTHER), val(1_000_000), C.Constr(0, (C.b(b"MuesliSwap_V1"),))))])
R(S + ":237-238", "direct swap with an other-version order datum input: both ACCEPT",
  "other order version", d, PD, rd, "accept")
d, _, _ = direct_ctx(cins=[pool_in(), lic_in(),
                           txin(0x22, txout(paddr(OTHER), val(1_000_000), ("hash", DATUMHASH)))])
R(S + ":237-238", "direct swap with a datum-hash input (batcher test reads inline datums only): both ACCEPT",
  "hash datum input", d, PD, rd, "accept")
# purposes and shapes
d, _, _ = direct_ctx(datum=None)
R(S + ":105-123", "spending with no datum: both REJECT",
  "no datum", d, None, rd, "reject")
info = C.tx_info(inputs=[pool_in(), lic_in()], outputs=[pool_out()], validity=VALID)
d = C.script_context(info, rd, C.minting_script_info(SH))
R(S + ":105-123", "minting purpose has no spending clause: both REJECT",
  "minting purpose", d, None, rd, "reject")
d, _, _ = direct_ctx(rd=C.Constr(2, (C.i(1),)))
R(S + ":113-123", "direct swap with an unknown redeemer constructor: both REJECT",
  "unknown redeemer", d, PD, C.Constr(2, (C.i(1),)), "reject")
# disclosed: pool output datum by hash, resolved through the datums map
hash_out = pool_out(datum=("hash", DATUMHASH))
info = C.tx_info(inputs=[pool_in(), lic_in()], outputs=[hash_out, txout(paddr(OTHER), val(1), None)],
                 validity=VALID, datums=C.Map(((C.b(DATUMHASH), PD),)))
d = C.script_context(info, rd, C.spending_script_info(txid(0x20), 0, PD))
R(S + ":190", "direct swap pool output datum carried by hash and resolved in the datums map: original ACCEPTS, artifact rejects (inline-only), disclosed",
  "output datum by hash", d, PD, rd, "accept", "reject")
# disclosed: ApplyPool with no orders, unchanged pool
batcher_addr = paddr(RECIP)
info = C.tx_info(
    inputs=[pool_in(), lic_in(sym=BLICSYM, addrh=RECIP)],
    outputs=[pool_out(a=1_000_000, b=500_000)],
    validity=VALID, signatories=[RECIP])
apply_rd = C.Constr(0, (batcher_addr, C.i(1)))
d = C.script_context(info, apply_rd, C.spending_script_info(txid(0x20), 0, PD))
R(S + ":254-390", "apply pool with no user orders and the pool unchanged, batcher signed and licensed: original ACCEPTS, artifact rejects (leg not rendered), disclosed",
  "apply pool no orders", d, PD, apply_rd, "accept", "reject")

cases = [(n, d, dt, rd_, v, a) for (_c, _d, n, d, dt, rd_, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
