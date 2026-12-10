# PROVENANCE (lane w3f-clog-kp, mechanically checked against the sha-verified orig-cache ground truth r29 entry CU-044-minswap-dex-v2):
#   unit: CU-044-minswap-dex-v2
#   original: minswap/minswap-dex-v2 @ c3293ad435792ba502f5a2b1691c6736e5f167e6 : validators/pool_validator.ak
#   fetched blob sha: 6aa9c351a09dc212d1a316d36bbbef670c5ab665 (origin: github; bytes fetched at the pinned commit)
#   source sha256: f6a2d12ff5ce1e6f785b5197e349cab86993164224e264b5a440dc6f0bb382b4 (== ledger pin)
# DEPLOYMENT: the authen policy id parameter is not bound by this artifact
# (the rendered Batching arm never reads it); no params sidecar is needed.
# SOURCE COPY: v0.2.0 open-world artifact rendering the Batching arm of
# validate_pool (pool_validator.ak:34-38). UpdatePoolParameters,
# WithdrawFeeSharing and the validate_pool_batching validator are not
# rendered (disclosed rows).
# WIRE SHAPE (verified against the pinned original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PoolDatum destructured at pool_validator.ak:36 (the
#   pool_batching_stake_credential field); the full field order is the sibling
#   types module imported at :21, declared here as Constr 0 [psc, assetA, assetB,
#   totalLiquidity, reserveA, reserveB, feeA, feeB, feeSharingOpt, allowDynamicFee]
#   with psc Inline Constr 0 [credential] | Pointer Constr 1 [int, int, int].
#   redeemer: PoolRedeemer Batching Constr 0 | UpdatePoolParameters Constr 1
#   [action] | WithdrawFeeSharing Constr 2, dispatched @ pool_validator.ak:34-137.
# WIRE-DATUM: Constr:0:10 | Constr:0:1 | none @ pool_validator.ak:36-38
# WIRE-REDEEMER: Constr:0:0 | Constr:1:1 | Constr:2:0 | Constr:3:0 @ pool_validator.ak:34-137
#   row 1: pool_validator.ak:34-38 (batching with the datum stake credential (pubkey) present in withdrawals: both ACCEPT)
#   row 2: pool_validator.ak:34-38 (batching with the datum stake credential (script) present in withdrawals: both ACCEPT)
#   row 3: pool_validator.ak:34-38 (batching with the stake credential second in the withdrawals map: both ACCEPT)
#   row 4: pool_validator.ak:34-38 (batching with a zero-amount withdrawal by the stake credential: both ACCEPT)
#   row 5: pool_validator.ak:34-38 (batching with extra unrelated withdrawals alongside the stake credential: both ACCEPT)
#   row 6: pool_validator.ak:34-38 (batching with no withdrawals: both REJECT)
#   row 7: pool_validator.ak:34-38 (batching withdrawing only another credential: both REJECT)
#   row 8: pool_validator.ak:34-38 (batching with a script credential of the same hash as the pubkey datum credential: both REJECT)
#   row 9: pool_validator.ak:34-38 (batching with a Pointer stake credential in the datum (no inline credential to match): both REJECT)
#   row 10: pool_validator.ak:39-93 (update pool fee with global setting oracle, authorized signer, unchanged pool value and in-range new fees: original ACCEPTS, artifact rejects (arm not rendered), disclosed)
#   row 11: pool_validator.ak:39-93 (update dynamic fee with global setting oracle and authorized signer: original ACCEPTS, artifact rejects (arm not rendered), disclosed)
#   row 12: pool_validator.ak:39-93 (update stake credential with global setting oracle and authorized signer: original ACCEPTS, artifact rejects (arm not rendered), disclosed)
#   row 13: pool_validator.ak:52-68 (update pool fee without the global setting reference input: both REJECT)
#   row 14: pool_validator.ak:69-72 (update pool fee signed by a non-authorizer: both REJECT)
#   row 15: pool_validator.ak:84 (update pool fee minting a token: both REJECT)
#   row 16: pool_validator.ak:219-334 (update pool fee with an extra token in the pool output value: both REJECT)
#   row 17: pool_validator.ak:52-68 (update dynamic fee without the global setting reference input: both REJECT)
#   row 18: pool_validator.ak:52-68 (update stake credential without the global setting reference input: both REJECT)
#   row 19: pool_validator.ak:95-137 (withdraw fee sharing with oracle, authorized taker and the fee-shared pool value: original ACCEPTS, artifact rejects (arm not rendered), disclosed)
#   row 20: pool_validator.ak:95-137 (withdraw fee sharing without the global setting reference input: both REJECT)
#   row 21: pool_validator.ak:111-115 (withdraw fee sharing signed by a non-authorizer: both REJECT)
#   row 22: pool_validator.ak:28-32 (spending with no datum: both REJECT)
#   row 23: pool_validator.ak:28-32 (minting purpose has no clause: both REJECT)
#   row 24: pool_validator.ak:28-32 (rewarding purpose (the second validator's WithdrawFrom face is not this script): both REJECT)
#   row 25: pool_validator.ak:58-62 (spending with an unknown redeemer constructor: both REJECT)
#   row 26: pool_validator.ak:34-38 (batching with a malformed pool datum (short): both REJECT)
#!/usr/bin/env python3
"""Battery CU-044-minswap-dex-v2 (PARTIAL).

Oracle: the pinned pool_validator.ak @ c3293ad4, validate_pool
(:22-138). Rendered: the Batching arm (:34-38) only. The
UpdatePoolParameters (:39-93) and WithdrawFeeSharing (:95-137) arms
(wrich sibling global-setting/authorization/update semantics) are
disclosed rows; the second validator validate_pool_batching
(:141-391) is a separate script, not rendered.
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
UNIT = "CU-044-minswap-dex-v2"
TAG = "cu044"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

SH = bytes([0x06]) * 28
AUTHEN = bytes([0x61]) * 28
BCS = bytes([0x62]) * 28
BTN = b"TOKENB"
RECIP = bytes([0x0E]) * 28
OTHER = bytes([0x77]) * 28
MSP = b"MSP"
MSGS = b"MSGS"


def txid(b):
    return bytes([b]) * 32


def pk(h):
    return C.Constr(0, (C.b(h),))


def sc(h):
    return C.Constr(1, (C.b(h),))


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
    d = C.Constr(0, ()) if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (addr, v, d, C.nothing()))


def txin(refb, out, refidx=0):
    return C.Constr(0, (C.tx_out_ref(txid(refb), refidx), out))


def asset(cs, tn):
    return C.Constr(0, (C.b(cs), C.b(tn)))


def psc_pk(h=OTHER):
    return C.Constr(0, (pk(h),))


def psc_sc(h):
    return C.Constr(0, (sc(h),))


def pdatum(psc=None, fa=5, dyn=False, fso=None):
    return C.Constr(0, (psc_pk() if psc is None else psc, asset(b"", b""), asset(BCS, BTN),
                        C.i(10_000_000), C.i(1_000_000), C.i(500_000), C.i(fa), C.i(5),
                        C.nothing() if fso is None else C.just(C.i(fso)),
                        C.boolean(dyn)))


def pool_val(lov=1_000_000, b=500_000, extra=()):
    return val(lov, [(BCS, BTN, b), (AUTHEN, MSP, 1)] + list(extra))


def pool_in(datum=None):
    return txin(0x20, txout(saddr(), pool_val(), pdatum() if datum is None else datum))


def wallet_in(refb=0x30, h=OTHER):
    return txin(refb, txout(paddr(h), val(5_000_000), None))


def pam_sig(h):
    return C.Constr(0, (C.b(h),))


def gs_datum():
    return C.Constr(0, (C.List((pam_sig(RECIP),)), pam_sig(RECIP), pam_sig(RECIP),
                        pam_sig(RECIP), pam_sig(RECIP), pam_sig(OTHER)))


def gs_ref_in():
    return txin(0x40, txout(saddr(AUTHEN), val(2_000_000, [(AUTHEN, MSGS, 1)]), gs_datum()))


def ctx(inputs, outputs, redeemer, datum, withdrawals=(), mint=(), signers=(), refs=(),
        purpose=None):
    wd = C.Map(tuple((c, C.i(a)) for c, a in withdrawals))
    info = C.tx_info(inputs=list(inputs), reference_inputs=list(refs), outputs=list(outputs),
                     mint=mintmap(mint), withdrawals=wd, signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(txid(0x20), 0, datum)
    return C.script_context(info, redeemer, si)


BATCH = C.Constr(0, ())
UPD_FEE = C.Constr(1, (C.Constr(0, ()),))
UPD_DYN = C.Constr(1, (C.Constr(1, ()),))
UPD_STK = C.Constr(1, (C.Constr(2, ()),))
WFS = C.Constr(2, ())
D0 = pdatum()

rows = []


def R(cite, desc, name, data, dt, rd, v, art=None):
    rows.append((cite, desc, name, data, dt, rd, v, art if art is not None else v))


S = "pool_validator.ak"
# ---- Batching arm (:34-38) ---------------------------------------------------
R(S + ":34-38", "batching with the datum stake credential (pubkey) present in withdrawals: both ACCEPT",
  "batching pk present", ctx([pool_in()], [], BATCH, D0, withdrawals=[(pk(OTHER), 1_000_000)]), D0, BATCH, "accept")
DSC = pdatum(psc=psc_sc(RECIP))
R(S + ":34-38", "batching with the datum stake credential (script) present in withdrawals: both ACCEPT",
  "batching sc present", ctx([pool_in(DSC)], [], BATCH, DSC, withdrawals=[(sc(RECIP), 5)]), DSC, BATCH, "accept")
R(S + ":34-38", "batching with the stake credential second in the withdrawals map: both ACCEPT",
  "batching second entry", ctx([pool_in()], [], BATCH, D0, withdrawals=[(pk(RECIP), 1), (pk(OTHER), 1)]), D0, BATCH, "accept")
R(S + ":34-38", "batching with a zero-amount withdrawal by the stake credential: both ACCEPT",
  "batching zero amount", ctx([pool_in()], [], BATCH, D0, withdrawals=[(pk(OTHER), 0)]), D0, BATCH, "accept")
R(S + ":34-38", "batching with extra unrelated withdrawals alongside the stake credential: both ACCEPT",
  "batching extra entries", ctx([pool_in()], [], BATCH, D0, withdrawals=[(pk(RECIP), 3), (pk(OTHER), 1), (sc(RECIP), 2)]), D0, BATCH, "accept")
R(S + ":34-38", "batching with no withdrawals: both REJECT",
  "batching empty withdrawals", ctx([pool_in()], [], BATCH, D0), D0, BATCH, "reject")
R(S + ":34-38", "batching withdrawing only another credential: both REJECT",
  "batching wrong credential", ctx([pool_in()], [], BATCH, D0, withdrawals=[(pk(RECIP), 1)]), D0, BATCH, "reject")
R(S + ":34-38", "batching with a script credential of the same hash as the pubkey datum credential: both REJECT",
  "batching kind mismatch", ctx([pool_in()], [], BATCH, D0, withdrawals=[(sc(OTHER), 1)]), D0, BATCH, "reject")
DPTR = pdatum(psc=C.Constr(1, (C.i(1), C.i(2), C.i(3))))
R(S + ":34-38", "batching with a Pointer stake credential in the datum (no inline credential to match): both REJECT",
  "batching pointer psc", ctx([pool_in(DPTR)], [], BATCH, DPTR, withdrawals=[(pk(OTHER), 1)]), DPTR, BATCH, "reject")

# ---- UpdatePoolParameters (:39-93), disclosed arm ----------------------------
def upd_ctx(rd, out_datum=None, out_val=None, signers=(RECIP,), mint=(), refs=None, outs=None):
    ins = [pool_in(), wallet_in()]
    o = [txout(saddr(), pool_val() if out_val is None else out_val,
               D0 if out_datum is None else out_datum)] if outs is None else outs
    return ctx(ins, o, rd, D0, mint=mint, signers=signers, refs=[gs_ref_in()] if refs is None else refs)


R(S + ":39-93", "update pool fee with global setting oracle, authorized signer, unchanged pool value and in-range new fees: original ACCEPTS, artifact rejects (arm not rendered), disclosed",
  "update fee valid", upd_ctx(UPD_FEE, out_datum=pdatum(fa=10)), D0, UPD_FEE, "accept", "reject")
R(S + ":39-93", "update dynamic fee with global setting oracle and authorized signer: original ACCEPTS, artifact rejects (arm not rendered), disclosed",
  "update dyn valid", upd_ctx(UPD_DYN, out_datum=pdatum(dyn=True)), D0, UPD_DYN, "accept", "reject")
R(S + ":39-93", "update stake credential with global setting oracle and authorized signer: original ACCEPTS, artifact rejects (arm not rendered), disclosed",
  "update stk valid", upd_ctx(UPD_STK), D0, UPD_STK, "accept", "reject")
R(S + ":52-68", "update pool fee without the global setting reference input: both REJECT",
  "update fee no oracle", upd_ctx(UPD_FEE, refs=[]), D0, UPD_FEE, "reject")
R(S + ":69-72", "update pool fee signed by a non-authorizer: both REJECT",
  "update fee wrong signer", upd_ctx(UPD_FEE, signers=(OTHER,)), D0, UPD_FEE, "reject")
R(S + ":84", "update pool fee minting a token: both REJECT",
  "update fee mint", upd_ctx(UPD_FEE, mint=((AUTHEN, MSP, 1),)), D0, UPD_FEE, "reject")
R(S + ":219-334", "update pool fee with an extra token in the pool output value: both REJECT",
  "update fee value changed",
  upd_ctx(UPD_FEE, out_val=pool_val(extra=[(bytes([0x19]) * 28, b"junk", 1)])), D0, UPD_FEE, "reject")
R(S + ":52-68", "update dynamic fee without the global setting reference input: both REJECT",
  "update dyn no oracle", upd_ctx(UPD_DYN, refs=[]), D0, UPD_DYN, "reject")
R(S + ":52-68", "update stake credential without the global setting reference input: both REJECT",
  "update stk no oracle", upd_ctx(UPD_STK, refs=[]), D0, UPD_STK, "reject")

# ---- WithdrawFeeSharing (:95-137), disclosed arm -----------------------------
def wfs_ctx(signers=(RECIP,), refs=None):
    ins = [pool_in(), wallet_in()]
    o = [txout(saddr(), pool_val(lov=5_500_000), D0)]
    return ctx(ins, o, WFS, D0, signers=signers, refs=[gs_ref_in()] if refs is None else refs)


R(S + ":95-137", "withdraw fee sharing with oracle, authorized taker and the fee-shared pool value: original ACCEPTS, artifact rejects (arm not rendered), disclosed",
  "wfs valid", wfs_ctx(), D0, WFS, "accept", "reject")
R(S + ":95-137", "withdraw fee sharing without the global setting reference input: both REJECT",
  "wfs no oracle", wfs_ctx(refs=[]), D0, WFS, "reject")
R(S + ":111-115", "withdraw fee sharing signed by a non-authorizer: both REJECT",
  "wfs wrong signer", wfs_ctx(signers=(OTHER,)), D0, WFS, "reject")

# ---- shapes and purposes -------------------------------------------------------
R(S + ":28-32", "spending with no datum: both REJECT",
  "no datum", ctx([pool_in()], [], BATCH, None, withdrawals=[(pk(OTHER), 1)],
                  purpose=C.spending_script_info(txid(0x20), 0, None)), None, BATCH, "reject")
R(S + ":28-32", "minting purpose has no clause: both REJECT",
  "minting purpose",
  ctx([pool_in()], [], BATCH, D0, withdrawals=[(pk(OTHER), 1)], purpose=C.minting_script_info(SH)),
  None, BATCH, "reject")
R(S + ":28-32", "rewarding purpose (the second validator's WithdrawFrom face is not this script): both REJECT",
  "rewarding purpose",
  ctx([pool_in()], [], BATCH, D0, withdrawals=[(pk(OTHER), 1)], purpose=C.rewarding_script_info(OTHER)),
  None, BATCH, "reject")
R(S + ":58-62", "spending with an unknown redeemer constructor: both REJECT",
  "unknown redeemer", ctx([pool_in()], [], C.Constr(3, ()), D0, withdrawals=[(pk(OTHER), 1)]),
  D0, C.Constr(3, ()), "reject")
R(S + ":34-38", "batching with a malformed pool datum (short): both REJECT",
  "short datum", ctx([pool_in()], [], BATCH, C.Constr(0, (psc_pk(),)), withdrawals=[(pk(OTHER), 1)]),
  C.Constr(0, (psc_pk(),)), BATCH, "reject")

cases = [(n, d, dt, rd_, v, a) for (_c, _d, n, d, dt, rd_, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
