# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-046-sundaeswap-yield-farming-v2-freezer):
#   unit: CU-046-sundaeswap-yield-farming-v2-freezer
#   original: SundaeSwap-finance/sundae-yield-v2 @ 2c17e3005eab4a81a70cc91946f0339e38959eb4 : contracts/freezer/validators/freezer.ak
#   fetched blob sha: 1d7ccd885961fbc78f1a3fa8fb94765bad0b00d5 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 572b7c3745ec6985740aca9e10334f2c9a033a2fb9f2f55806737a2d955be56d (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane w3f open-world re-expression): the freezer validator
# takes (datum: StakeDatum, _r: Void, ctx) (freezer.ak:21-25) and returns
# multisig.satisfied(datum.owner, extra_signatories, validity_range)
# (freezer.ak:27-31). The artifact is a spending validator over the same
# rule; the source function reads neither the script purpose nor the
# redeemer, so all six purposes run the same rule and any redeemer value
# is accepted where the datum and context check out.
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3f re-expression: output-
# reference input resolution, inline/hash/missing datum shapes, Signature /
# Before / After owner leaves, six purpose entries).
# WIRE SHAPE (verified row-by-row against the fetched original freezer.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum StakeDatum {owner: MultisigScript, data: Data} = Constr 0 [owner, data] @ freezer.ak:9-12;
#   owner MultisigScript = Constr 0 Signature(key_hash: ByteArray) | Constr 4 Before(time: Int) | Constr 5 After(time: Int)
#   | Constr 1 AllOf(scripts) | Constr 2 AnyOf(scripts) | Constr 3 AtLeast(required: Int, scripts) (children are MultisigScript
#   values nested to any depth; the artifact evaluates up to four nesting levels and rejects a deeper composite fail-closed) @ freezer.ak:9-12
# WIRE-DATUM: Constr(tags=0;arity=2) @ freezer.ak:9-12 | none @ freezer.ak:9-12
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ freezer.ak:24 | int @ freezer.ak:24
#   row 1: freezer.ak:27-31 (Signature owner, S1 signs: both ACCEPT)
#   row 2: freezer.ak:27-31 (Signature owner, nobody signs: both REJECT)
#   row 3: freezer.ak:27-31 (Signature owner, wrong key signs: both REJECT)
#   row 4: freezer.ak:24 (Signature owner, garbage redeemer unread: both ACCEPT)
#   row 5: freezer.ak:27-31 (Signature owner carried by hash, witnessed, S1 signs: both ACCEPT)
#   row 6: freezer.ak:27-31 (Signature owner carried by hash, unwitnessed: both REJECT)
#   row 7: freezer.ak:21-25 (no datum: both REJECT)
#   row 8: freezer.ak:27-31 (minting purpose is not a spending consumer: both REJECT)
#   row 9: freezer.ak:27-31 (rewarding purpose is not a spending consumer: both REJECT)
#   row 10: freezer.ak:27-31 (certifying purpose is not a spending consumer: both REJECT)
#   row 11: freezer.ak:27-31 (voting purpose is not a spending consumer: both REJECT)
#   row 12: freezer.ak:27-31 (proposing purpose is not a spending consumer: both REJECT)
#   row 13: freezer.ak:27-31 (AllOf[Sig S1] owner, S1 signs: both ACCEPT)
#   row 14: freezer.ak:27-31 (AllOf[Sig S1] owner, nobody signs: both REJECT)
#   row 15: freezer.ak:27-31 (Before owner, closed upper 2000: both ACCEPT)
#   row 16: freezer.ak:27-31 (Before owner, closed upper 2001: both REJECT)
#   row 17: freezer.ak:27-31 (Before owner, open upper 2000: both REJECT)
#   row 18: freezer.ak:27-31 (Before owner, +inf upper: both REJECT)
#   row 19: freezer.ak:27-31 (Before owner, -inf upper: both REJECT)
#   row 20: freezer.ak:27-31 (After owner, closed lower 1000: both ACCEPT)
#   row 21: freezer.ak:27-31 (After owner, closed lower 999: both REJECT)
#   row 22: freezer.ak:27-31 (After owner, open lower 1001, SX signs (signatories ignored): both ACCEPT)
#   row 23: freezer.ak:27-31 (After owner, +inf lower: both REJECT)
#   row 24: freezer.ak:27-31 (After owner, -inf lower: both REJECT)
#   row 25: freezer.ak:21-25 (spending purpose, unrelated key signs, Signature owner S1: both REJECT)
#   row 26: freezer.ak:27-31 (AllOf[] empty list: both ACCEPT, list.all of nothing is True)
#   row 27: freezer.ak:27-31 (AllOf[Sig S1, Sig SX], only S1 signs: both REJECT)
#   row 28: freezer.ak:27-31 (AnyOf[Sig S1, Sig SX], only SX signs: both ACCEPT)
#   row 29: freezer.ak:27-31 (AnyOf[Sig S1, Sig SX], nobody signs: both REJECT)
#   row 30: freezer.ak:27-31 (AnyOf[] empty list: both REJECT, list.any of nothing is False)
#   row 31: freezer.ak:27-31 (AtLeast 2 of [S1, SX, S3], S1 and S3 sign: both ACCEPT)
#   row 32: freezer.ak:27-31 (AtLeast 2 of [S1, SX, S3], only S1 signs: both REJECT)
#   row 33: freezer.ak:27-31 (AtLeast 0 of []: both ACCEPT, 0 <= count)
#   row 34: freezer.ak:27-31 (AtLeast 1 of [], nobody signs: both REJECT)
#   row 35: freezer.ak:27-31 (AllOf[AnyOf[Sig S1, Sig SX], Before 2000], SX signs, upper 2000: both ACCEPT)
#   row 36: freezer.ak:27-31 (AllOf[AnyOf[Sig S1, Sig SX], Before 2000], SX signs, upper 2001: both REJECT)
#   row 37: freezer.ak:27-31 (vesting tree AnyOf[AllOf[Before 2000, S1], AllOf[After 3000, SX]], S1 signs inside the Before window: both ACCEPT)
#   row 38: freezer.ak:27-31 (vesting tree, SX signs before the After bound: both REJECT)
#   row 39: freezer.ak:27-31 (vesting tree, SX signs after the After bound: both ACCEPT)
#   row 40: freezer.ak:27-31 (AllOf[AllOf[AllOf[Sig S1]]], S1 signs, three composite levels: both ACCEPT)
#   row 41: freezer.ak:27-31 (AllOf[AllOf[AllOf[Sig S1]]], nobody signs: both REJECT)
#   row 42: freezer.ak:27-31 (AllOf x4 around Sig S1, S1 signs: source ACCEPTS, artifact rejects, disclosed depth-bound fail-closed)
#   row 43: freezer.ak:27-31 (AllOf x4 around Sig S1, nobody signs: both REJECT)
#   row 44: freezer.ak:27-31 (AnyOf[AllOf[AnyOf[AtLeast 1 of [Sig S1]]]], S1 signs, four composite levels: source ACCEPTS, artifact rejects, disclosed depth-bound fail-closed)
#!/usr/bin/env python3
"""Battery CU-046-sundaeswap-yield-farming-v2-freezer (PARTIAL: depth-bounded).

Oracle: pinned contracts/freezer/validators/freezer.ak @ 2c17e300.
can_unlock(datum, _r, ctx) = multisig.satisfied(datum.owner,
extra_signatories, validity_range) (:27-31). The artifact resolves the
spent input by output reference, accepts inline, hash-witnessed, and
missing datum shapes (missing rejects, as the source decode does), and
renders the Signature leaf (:28), the Before leaf (:44-51), the After
leaf (:52-59) and the AllOf/AnyOf/AtLeast composites (multisig.ak:29-43)
for the spending purpose (the redeemer is unread; other purposes are not
served and reject). The composites evaluate the datum-carried tree to
three composite levels below the root; a deeper composite rejects
fail-closed (disclosed rows 42 and 44); no row differs otherwise.
44 rows, dflt/-O1 agree. Dual-verdict rows: (name, data, datum, redeemer,
orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-046-sundaeswap-yield-farming-v2-freezer"
TAG = "cu046"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

S1 = bytes.fromhex("11" * 28)
SX = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("aa" * 32)
RED = C.Constr(0, ())
MINT = C.minting_script_info(bytes([5]) * 28)
DATUM_HASH = bytes([0x77]) * 32


def rng(lo=None, lo_closed=True, hi=None, hi_closed=True):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


ALWAYS = rng()

SH = bytes([6]) * 28


def addr(sh=SH):
    return C.Constr(0, (C.Constr(1, (C.b(sh),)), C.nothing()))


def txout(a, lovelace, datum):
    return C.Constr(0, (a, C.ada_value(lovelace), datum, C.nothing()))


NODATUM = C.Constr(0, ())


def inline(d):
    return C.Constr(2, (d,))


def hashed(h=DATUM_HASH):
    return C.Constr(1, (C.b(h),))


def sig_datum(kh):
    return C.Constr(0, (C.Constr(0, (C.b(kh),)), C.i(0)))


def before_datum(t):
    return C.Constr(0, (C.Constr(4, (C.i(t),)), C.i(0)))


def after_datum(t):
    return C.Constr(0, (C.Constr(5, (C.i(t),)), C.i(0)))


def allof_datum(kh):
    inner = C.Constr(0, (C.b(kh),))
    return C.Constr(0, (C.Constr(1, (C.List((inner,)),)), C.i(0)))


def own_input(datum_out):
    return C.Constr(0, (C.tx_out_ref(TXID, 0), txout(addr(), 5_000_000, datum_out)))


def ctx(signers=(), validity=None, redeemer=RED, datum=None, purpose=None, datums=None, out_datum=None):
    out = out_datum if out_datum is not None else (inline(datum) if datum is not None else NODATUM)
    info = C.tx_info(inputs=[own_input(out)], outputs=[], signatories=list(signers),
                     validity=ALWAYS if validity is None else validity,
                     datums=datums)
    sd = datum
    si = (purpose if purpose is not None
          else C.spending_script_info(TXID, 0, sd))
    return C.script_context(info, redeemer, si)


def ctx_hash(signers, datum, with_witness=True):
    datums = C.Map(((C.b(DATUM_HASH), datum),)) if with_witness else None
    info = C.tx_info(inputs=[own_input(hashed())], outputs=[], signatories=list(signers),
                     validity=ALWAYS, datums=datums)
    return C.script_context(info, RED, C.spending_script_info(TXID, 0, datum))


rows = []


def R(cite, desc, name, data, dt, rd, v, art=None):
    rows.append((cite, desc, name, data, dt, rd, v, art if art is not None else v))


D_SIG = sig_datum(S1)
R("freezer.ak:27-31", "Signature owner, S1 signs: both ACCEPT",
  "sig owner signs", ctx([S1], datum=D_SIG), D_SIG, RED, "accept")
R("freezer.ak:27-31", "Signature owner, nobody signs: both REJECT",
  "sig nobody signs", ctx(datum=D_SIG), D_SIG, RED, "reject")
R("freezer.ak:27-31", "Signature owner, wrong key signs: both REJECT",
  "sig wrong key signs", ctx([SX], datum=D_SIG), D_SIG, RED, "reject")
R("freezer.ak:24", "Signature owner, garbage redeemer unread: both ACCEPT",
  "sig garbage redeemer", ctx([S1], datum=D_SIG, redeemer=C.i(5)), D_SIG, C.i(5), "accept")
R("freezer.ak:27-31", "Signature owner carried by hash, witnessed, S1 signs: both ACCEPT",
  "sig hash witnessed", ctx_hash([S1], D_SIG), D_SIG, RED, "accept")
R("freezer.ak:27-31", "Signature owner carried by hash, unwitnessed: both REJECT",
  "sig hash unwitnessed", ctx_hash([S1], D_SIG, with_witness=False), D_SIG, RED, "reject")
R("freezer.ak:21-25", "no datum: both REJECT",
  "no datum", ctx([S1], datum=None, out_datum=NODATUM), None, RED, "reject")
R("freezer.ak:27-31", "minting purpose is not a spending consumer: both REJECT",
  "minting sig", ctx([S1], datum=D_SIG, purpose=MINT), D_SIG, RED, "reject")
R("freezer.ak:27-31", "rewarding purpose is not a spending consumer: both REJECT",
  "rewarding sig", ctx([S1], datum=D_SIG, purpose=C.rewarding_script_info()), D_SIG, RED, "reject")
R("freezer.ak:27-31", "certifying purpose is not a spending consumer: both REJECT",
  "certifying sig", ctx([S1], datum=D_SIG, purpose=C.certifying_script_info()), D_SIG, RED, "reject")
R("freezer.ak:27-31", "voting purpose is not a spending consumer: both REJECT",
  "voting sig", ctx([S1], datum=D_SIG, purpose=C.voting_script_info()), D_SIG, RED, "reject")
R("freezer.ak:27-31", "proposing purpose is not a spending consumer: both REJECT",
  "proposing sig", ctx([S1], datum=D_SIG, purpose=C.proposing_script_info()), D_SIG, RED, "reject")
D_ALL = allof_datum(S1)
R("freezer.ak:27-31", "AllOf[Sig S1] owner, S1 signs: both ACCEPT",
  "composite owner signs", ctx([S1], datum=D_ALL), D_ALL, RED, "accept")
R("freezer.ak:27-31", "AllOf[Sig S1] owner, nobody signs: both REJECT",
  "composite owner no signer", ctx(datum=D_ALL), D_ALL, RED, "reject")
D_BEFORE = before_datum(2000)
R("freezer.ak:27-31", "Before owner, closed upper 2000: both ACCEPT",
  "before closed upper", ctx(validity=rng(None, True, 2000, True), datum=D_BEFORE), D_BEFORE, RED, "accept")
R("freezer.ak:27-31", "Before owner, closed upper 2001: both REJECT",
  "before closed upper late", ctx(validity=rng(None, True, 2001, True), datum=D_BEFORE), D_BEFORE, RED, "reject")
R("freezer.ak:27-31", "Before owner, open upper 2000: both REJECT",
  "before open upper", ctx(validity=rng(None, True, 2000, False), datum=D_BEFORE), D_BEFORE, RED, "reject")
R("freezer.ak:27-31", "Before owner, +inf upper: both REJECT",
  "before posinf upper", ctx(validity=rng(None, True, None, True), datum=D_BEFORE), D_BEFORE, RED, "reject")
R("freezer.ak:27-31", "Before owner, -inf upper: both REJECT",
  "before neginf upper", ctx(validity=C.Constr(0, (C.bound(C.Constr(0, ()), True), C.bound(C.Constr(0, ()), True))), datum=D_BEFORE), D_BEFORE, RED, "reject")
D_AFTER = after_datum(1000)
R("freezer.ak:27-31", "After owner, closed lower 1000: both ACCEPT",
  "after closed lower", ctx(validity=rng(1000, True, None), datum=D_AFTER), D_AFTER, RED, "accept")
R("freezer.ak:27-31", "After owner, closed lower 999: both REJECT",
  "after closed lower early", ctx(validity=rng(999, True, None), datum=D_AFTER), D_AFTER, RED, "reject")
R("freezer.ak:27-31", "After owner, open lower 1001, SX signs (signatories ignored): both ACCEPT",
  "after open lower signer ignored", ctx([SX], validity=rng(1001, False, None), datum=D_AFTER), D_AFTER, RED, "accept")
R("freezer.ak:27-31", "After owner, +inf lower: both REJECT",
  "after posinf lower", ctx(validity=C.Constr(0, (C.bound(C.Constr(2, ()), True), C.bound(C.Constr(2, ()), True))), datum=D_AFTER), D_AFTER, RED, "reject")
R("freezer.ak:27-31", "After owner, -inf lower: both REJECT",
  "after neginf lower", ctx(validity=rng(None, True, None), datum=D_AFTER), D_AFTER, RED, "reject")
R("freezer.ak:21-25", "spending purpose, unrelated key signs, Signature owner S1: both REJECT",
  "sig unrelated signer", ctx([SX], datum=D_SIG), D_SIG, RED, "reject")

S3 = bytes.fromhex("33" * 28)


def msig_sig(kh):
    return C.Constr(0, (C.b(kh),))


def msig_all(*cs):
    return C.Constr(1, (C.List(tuple(cs)),))


def msig_any(*cs):
    return C.Constr(2, (C.List(tuple(cs)),))


def msig_atleast(req, *cs):
    return C.Constr(3, (C.i(req), C.List(tuple(cs))))


def msig_before(t):
    return C.Constr(4, (C.i(t),))


def msig_after(t):
    return C.Constr(5, (C.i(t),))


def owner_datum(owner):
    return C.Constr(0, (owner, C.i(0)))


def Rt(desc, name, owner, signers=(), validity=None, v="accept", art=None):
    d = owner_datum(owner)
    R("freezer.ak:27-31", desc, name,
      ctx(list(signers), validity=validity, datum=d), d, RED, v, art)


Rt("AllOf[] empty list: both ACCEPT", "allof empty", msig_all(), v="accept")
Rt("AllOf[Sig S1, Sig SX], only S1 signs: both REJECT", "allof one missing",
   msig_all(msig_sig(S1), msig_sig(SX)), [S1], v="reject")
Rt("AnyOf[Sig S1, Sig SX], only SX signs: both ACCEPT", "anyof second signs",
   msig_any(msig_sig(S1), msig_sig(SX)), [SX], v="accept")
Rt("AnyOf[Sig S1, Sig SX], nobody signs: both REJECT", "anyof nobody",
   msig_any(msig_sig(S1), msig_sig(SX)), v="reject")
Rt("AnyOf[] empty list: both REJECT", "anyof empty", msig_any(), [S1], v="reject")
Rt("AtLeast 2 of [S1, SX, S3], S1 and S3 sign: both ACCEPT", "atleast met",
   msig_atleast(2, msig_sig(S1), msig_sig(SX), msig_sig(S3)), [S1, S3], v="accept")
Rt("AtLeast 2 of [S1, SX, S3], only S1 signs: both REJECT", "atleast short",
   msig_atleast(2, msig_sig(S1), msig_sig(SX), msig_sig(S3)), [S1], v="reject")
Rt("AtLeast 0 of []: both ACCEPT", "atleast zero", msig_atleast(0), v="accept")
Rt("AtLeast 1 of [], nobody signs: both REJECT", "atleast one of none",
   msig_atleast(1), v="reject")
T_NEST = msig_all(msig_any(msig_sig(S1), msig_sig(SX)), msig_before(2000))
Rt("AllOf[AnyOf[Sig S1, Sig SX], Before 2000], SX signs, upper 2000: both ACCEPT",
   "nested allof anyof before ok", T_NEST, [SX], rng(None, True, 2000, True), "accept")
Rt("AllOf[AnyOf[Sig S1, Sig SX], Before 2000], SX signs, upper 2001: both REJECT",
   "nested allof anyof before late", T_NEST, [SX], rng(None, True, 2001, True), "reject")
T_VEST = msig_any(msig_all(msig_before(2000), msig_sig(S1)),
                  msig_all(msig_after(3000), msig_sig(SX)))
Rt("vesting tree AnyOf[AllOf[Before 2000, S1], AllOf[After 3000, SX]], S1 signs inside the Before window: both ACCEPT",
   "vesting owner window", T_VEST, [S1], rng(1000, True, 1500, True), "accept")
Rt("vesting tree, SX signs before the After bound: both REJECT",
   "vesting clawback early", T_VEST, [SX], rng(1000, True, 1500, True), "reject")
Rt("vesting tree, SX signs after the After bound: both ACCEPT",
   "vesting clawback after", T_VEST, [SX], rng(3000, True, 4000, True), "accept")
T_DEEP3 = msig_all(msig_all(msig_all(msig_sig(S1))))
Rt("AllOf[AllOf[AllOf[Sig S1]]], S1 signs, three composite levels: both ACCEPT",
   "three composite levels", T_DEEP3, [S1], v="accept")
Rt("AllOf[AllOf[AllOf[Sig S1]]], nobody signs: both REJECT",
   "three composite levels nobody", T_DEEP3, v="reject")
T_DEEP4 = msig_all(T_DEEP3)
Rt("AllOf x4 around Sig S1, S1 signs: source ACCEPTS, artifact rejects, disclosed depth-bound fail-closed",
   "four composite levels disclosed", T_DEEP4, [S1], v="accept", art="reject")
Rt("AllOf x4 around Sig S1, nobody signs: both REJECT",
   "four composite levels nobody", T_DEEP4, v="reject")
T_DEEP4B = msig_any(msig_all(msig_any(msig_atleast(1, msig_sig(S1)))))
Rt("AnyOf[AllOf[AnyOf[AtLeast 1 of [Sig S1]]]], S1 signs, four composite levels: source ACCEPTS, artifact rejects, disclosed depth-bound fail-closed",
   "four composite levels mixed disclosed", T_DEEP4B, [S1], v="accept", art="reject")

cases = [(n, d, dt, rd, v, a) for (_c, _d, n, d, dt, rd, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
