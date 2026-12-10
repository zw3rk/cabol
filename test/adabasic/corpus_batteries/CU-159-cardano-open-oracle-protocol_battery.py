# PROVENANCE (Wave 3f open-world re-expression; mechanically checked):
#   unit: CU-159-cardano-open-oracle-protocol
#   original: mlabs-haskell/cardano-open-oracle-protocol @ 5f8f97e1b8ba35f60e0dae44d0bd79560c96aacf : coop-plutus/src/Coop/Plutus.hs
#   fetched blob sha: 9930fbad65536005a1ceffee0b29707495f5c86a (origin: github; bytes fetched at the pinned commit)
#   source sha256: 48299956a86a7e0ca8df5723c032f6edf5ee794582f88a35761c41e15f4aa344 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# Plutus.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the minting policy reads datums off inputs, outputs and reference inputs, never the script datum, Plutus.hs:46-53)
#   redeemer: Plutus.hs:51-53 KIND Constr 0 Burn | Constr 1 Mint (declared in Types.hs:64-66, dispatched Plutus.hs:51-53)
# WIRE-DATUM: none @ Plutus.hs:46-53
# WIRE-REDEEMER: Constr(tags=0|1;arity=0) @ Plutus.hs:51-53
#   row 1: Plutus.hs:51-53
#   row 2: Plutus.hs:66-97
#   row 3: Plutus.hs:66-97
#   row 4: Plutus.hs:66-97
#   row 5: Plutus.hs:66-97
#   row 6: Plutus.hs:66-97
#   row 7: Plutus.hs:66-97
#   row 8: Plutus.hs:66-97
#   row 9: Plutus.hs:66-97
#   row 10: Plutus.hs:66-97
#   row 11: Plutus.hs:66-97
#   row 12: Plutus.hs:66-97
#   row 13: Plutus.hs:105-139
#   row 14: Plutus.hs:311-331
#   row 15: Plutus.hs:311-331
#   row 16: Plutus.hs:339-368
#   row 17: Plutus.hs:233-263
#   row 18: Plutus.hs:148-206
#   row 19: Plutus.hs:105-139
#   row 20: Plutus.hs:148-206
#   row 21: Plutus.hs:148-206
#   row 22: Plutus.hs:105-139
#   row 23: Plutus.hs:46-53
#   row 24: Plutus.hs:46-53
#!/usr/bin/env python3
"""Battery CU-159 open-oracle minting policy (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original coop-plutus/src/Coop/Plutus.hs @ 5f8f97e1. The
minting policy mkFsMp (Plutus.hs:46-53) dispatches on FsMpBurn
(Plutus.hs:66-97) and FsMpMint (Plutus.hs:105-139) with the helpers in
Aux.hs (datum resolution, signature, fence, mint equality). Every
minting row matches (orig == art).
denominators count honored rows only: acc=6/6 rej=18/18 disclosed=0 rows=24.
"""
import hashlib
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
UNIT = "CU-159-cardano-open-oracle-protocol"
TAG = "cu159"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

OWNSYM = bytes([0x6F]) * 28
AUTHCS = bytes([0x61]) * 28
CERTCS = bytes([0x62]) * 28
FSVH = bytes([0x63]) * 28
SUBM = bytes([0x53]) * 28
FSTN = b"fstoken1"
CERTID = b"certAID"
CERTID2 = b"certBID"
T_AUT = bytes.fromhex("A0" * 32)
T_CRT = bytes.fromhex("C0" * 32)
T_OUT = bytes.fromhex("D0" * 32)
DHASH = bytes.fromhex("EE" * 32)
WTN = b"w" * 32
BURN = C.Constr(0, ())
MINT = C.Constr(1, ())

NEG = C.Constr(0, ())
POS = C.Constr(2, ())


def FIN(lo):
    return C.Constr(1, (C.i(lo),))


def boolean(v):
    return C.Constr(1, ()) if v else C.Constr(0, ())


def fs_datum(fsid=FSTN, gc=NEG, subm=SUBM):
    return C.Constr(0, (C.Constr(0, ()), C.b(fsid), gc, C.b(subm)))


def cert_datum(cid=CERTID, lo=-100, lo_c=True, hi=100, hi_c=True):
    loC = C.Constr(0, (FIN(lo), boolean(lo_c)))
    hiE = POS if hi is None else FIN(hi)
    hiC = C.Constr(0, (hiE, boolean(hi_c)))
    return C.Constr(0, (C.b(cid), C.Constr(0, (loC, hiC)), C.Constr(0, ())))


def value(lovelace, *assets):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in assets:
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(pairs))


def script_address(h=FSVH):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def pkh_address(h=SUBM):
    return C.Constr(0, (C.Constr(0, (C.b(h),)), C.nothing()))


def txin(val, tx, idx, datum):
    return C.Constr(0, (C.tx_out_ref(tx, idx),
                        C.Constr(0, (pkh_address(), val, datum, C.nothing()))))


def ref_in(val, tx, idx, datum):
    return txin(val, tx, idx, datum)


def inline(d):
    return C.Constr(2, (d,))


def hashed(h=DHASH):
    return C.Constr(1, (C.b(h),))


def fs_out(val, datum):
    return C.Constr(0, (script_address(), val, datum, C.nothing()))


FS1 = fs_datum()
FS_FIN = fs_datum(gc=FIN(-100))
FS_POSF = fs_datum(gc=FIN(100))
FS_POSI = fs_datum(gc=POS)
CERT1 = cert_datum(hi=None)

BURN_IN = [txin(value(1_000_000, (OWNSYM, ((FSTN, 3),))), T_OUT, 0, inline(FS1))]
BURN_IN2 = [txin(value(1_000_000, (OWNSYM, ((FSTN, 2),))), T_OUT, 0, inline(FS1)),
            txin(value(1_000_000, (OWNSYM, ((FSTN, 1),))), T_OUT, 1, inline(FS1))]
BURN_MINT = C.Map(((C.b(OWNSYM), C.Map(((C.b(FSTN), C.i(-3)),))),))


def bctx(inputs, mint, signers=None, datums=None, ref_inputs=None):
    info = C.tx_info(inputs=inputs, mint=mint,
                     signatories=signers if signers is not None else [SUBM],
                     datums=C.empty_map() if datums is None else datums,
                     reference_inputs=[] if ref_inputs is None else ref_inputs)
    return C.script_context(info, BURN, C.minting_script_info(OWNSYM))


AUTH_IDX = 0
FS_TN = hashlib.blake2b(bytes([AUTH_IDX]) + T_AUT, digest_size=32).digest()
AUTH_IN = [txin(value(1_000_000, (AUTHCS, ((CERTID, 1),))), T_AUT, AUTH_IDX, inline(C.Constr(0, ())))]
CERT_REF = [ref_in(value(500_000, (CERTCS, ((CERTID, 1),))), T_CRT, 1, inline(CERT1))]
FS_OUTV = value(2_000_000, (OWNSYM, ((FS_TN, 1),)))
MINT_OUT = [fs_out(FS_OUTV, inline(FS1))]
MINT_MINT = C.Map(((C.b(AUTHCS), C.Map(((C.b(CERTID), C.i(-1)),))),
                    (C.b(OWNSYM), C.Map(((C.b(FS_TN), C.i(1)),)))))


def mint_of(*entries):
    pairs = {}
    for pol, name, qty in entries:
        pairs.setdefault(pol, []).append((C.b(name), C.i(qty)))
    return C.Map(tuple((C.b(p), C.Map(tuple(v))) for p, v in pairs.items()))


def mctx(inputs, outputs, mint, ref_inputs=None, datums=None):
    info = C.tx_info(inputs=inputs, outputs=outputs, mint=mint,
                     reference_inputs=[] if ref_inputs is None else ref_inputs,
                     datums=C.empty_map() if datums is None else datums)
    return C.script_context(info, MINT, C.minting_script_info(OWNSYM))


cases = [
    ("acc-burn-inline", bctx(BURN_IN, BURN_MINT), None, BURN, "accept", "accept"),  # Plutus.hs:51-53 the burn arm sees the negated spent sum in the mint (Plutus.hs:66-97)
    ("acc-burn-hash", bctx([txin(value(1_000_000, (OWNSYM, ((FSTN, 3),))), T_OUT, 0, hashed())], BURN_MINT, datums=C.Map(((C.b(DHASH), FS1),))), None, BURN, "accept", "accept"),  # Plutus.hs:66-97 pdatumFromTxOut resolves the hash-carried datum (Aux.hs:230-243)
    ("acc-burn-finite-fence", bctx([txin(value(1_000_000, (OWNSYM, ((FSTN, 3),))), T_OUT, 0, inline(FS_FIN))], BURN_MINT), None, BURN, "accept", "accept"),  # Plutus.hs:66-97 the range starts after the finite gcAfter bound (Aux.hs:257-268)
    ("acc-burn-two-inputs", bctx(BURN_IN2, BURN_MINT), None, BURN, "accept", "accept"),  # Plutus.hs:66-97 the spent sums accumulate over both inputs holding the own symbol
    ("acc-mint-valid", mctx(AUTH_IN, MINT_OUT, MINT_MINT, CERT_REF), None, MINT, "accept", "accept"),  # Plutus.hs:105-139 the auth input is validated and spent, the fs output carries the derived token
    ("acc-mint-hash-cert", mctx(AUTH_IN, MINT_OUT, MINT_MINT, [ref_in(value(500_000, (CERTCS, ((CERTID, 1),))), T_CRT, 1, hashed())], datums=C.Map(((C.b(DHASH), CERT1),))), None, MINT, "accept", "accept"),  # Plutus.hs:311-331 the cert datum resolves through the hash (Aux.hs:230-243)
    ("rej-burn-unsigned", bctx(BURN_IN, BURN_MINT, signers=[bytes(28)]), None, BURN, "reject", "reject"),  # Plutus.hs:66-97 the submitter does not sign (Aux.hs:295-305)
    ("rej-burn-fence-fail", bctx([txin(value(1_000_000, (OWNSYM, ((FSTN, 3),))), T_OUT, 0, inline(FS_POSF))], BURN_MINT), None, BURN, "reject", "reject"),  # Plutus.hs:66-97 the range does not start after the gcAfter bound (Aux.hs:257-268)
    ("rej-burn-posinf", bctx([txin(value(1_000_000, (OWNSYM, ((FSTN, 3),))), T_OUT, 0, inline(FS_POSI))], BURN_MINT), None, BURN, "reject", "reject"),  # Plutus.hs:66-97 a positive-infinite fence never contains the range
    ("rej-burn-no-mint", bctx(BURN_IN, C.empty_map()), None, BURN, "reject", "reject"),  # Plutus.hs:66-97 the empty mint carries no negated spent sum (Aux.hs:246-256)
    ("rej-burn-wrong-qty", bctx(BURN_IN, C.Map(((C.b(OWNSYM), C.Map(((C.b(FSTN), C.i(-2)),))),))), None, BURN, "reject", "reject"),  # Plutus.hs:66-97 the mint must equal the negated spent sum (Aux.hs:246-256)
    ("rej-burn-missing-datum", bctx([txin(value(1_000_000, (OWNSYM, ((FSTN, 3),))), T_OUT, 0, C.Constr(0, ()))], BURN_MINT), None, BURN, "reject", "reject"),  # Plutus.hs:66-97 an input holding the own symbol carries no datum (Aux.hs:230-243)
    ("rej-burn-datum-not-carried", bctx([txin(value(1_000_000, (OWNSYM, ((FSTN, 3),))), T_OUT, 0, hashed())], BURN_MINT), None, BURN, "reject", "reject"),  # Plutus.hs:66-97 the hash-carried datum is absent (Aux.hs:230-243)
    ("rej-burn-no-own-input", bctx([txin(value(1_000_000), T_OUT, 0, inline(FS1))], C.empty_map()), None, BURN, "reject", "reject"),  # Plutus.hs:66-97 no input holds the own symbol
    ("rej-mint-no-cert", mctx(AUTH_IN, MINT_OUT, MINT_MINT, [ref_in(value(500_000), T_CRT, 1, inline(CERT1))]), None, MINT, "reject", "reject"),  # Plutus.hs:311-331 the reference input lacks the cert currency (Aux.hs:70-77)
    ("rej-mint-expired-cert", mctx(AUTH_IN, MINT_OUT, MINT_MINT, [ref_in(value(500_000, (CERTCS, ((CERTID, 1),))), T_CRT, 1, inline(cert_datum(lo=100, hi=200)))]), None, MINT, "reject", "reject"),  # Plutus.hs:339-368 the cert validity does not contain the range (Aux.hs:173-200)
    ("rej-mint-auth-unburned", mctx(AUTH_IN, MINT_OUT, mint_of((OWNSYM, FS_TN, 1)), CERT_REF), None, MINT, "reject", "reject"),  # Plutus.hs:233-263 the spent auth token is not burned (Aux.hs:246-256)
    ("rej-mint-output-elsewhere", mctx(AUTH_IN, [C.Constr(0, (pkh_address(), FS_OUTV, inline(FS1), C.nothing()))], MINT_MINT, CERT_REF), None, MINT, "reject", "reject"),  # Plutus.hs:148-206 the fs output does not pay to the FsV address
    ("rej-mint-unconsumed-auth", mctx(AUTH_IN + [txin(value(1_000_000, (AUTHCS, ((CERTID2, 1),))), T_AUT, 2, inline(C.Constr(0, ())))], MINT_OUT, mint_of((AUTHCS, CERTID, -1), (AUTHCS, CERTID2, -1), (OWNSYM, FS_TN, 1)), [ref_in(value(500_000, (CERTCS, ((CERTID2, 1),))), T_CRT, 2, inline(cert_datum(cid=CERTID2, hi=None)))] + CERT_REF), None, MINT, "reject", "reject"),  # Plutus.hs:105-139 an authenticated input is never consumed
    ("rej-mint-wrong-fstn", mctx(AUTH_IN, [fs_out(value(2_000_000, (OWNSYM, ((WTN, 1),))), inline(FS1))], mint_of((AUTHCS, CERTID, -1), (OWNSYM, WTN, 1)), CERT_REF), None, MINT, "reject", "reject"),  # Plutus.hs:148-206 the output token is not the auth-derived name (Plutus.hs:208-220)
    ("rej-mint-double-output", mctx(AUTH_IN, MINT_OUT + MINT_OUT, C.Map(((C.b(AUTHCS), C.Map(((C.b(CERTID), C.i(-1)),))), (C.b(OWNSYM), C.Map(((C.b(FS_TN), C.i(2)),))))), CERT_REF), None, MINT, "reject", "reject"),  # Plutus.hs:148-206 one auth input cannot back two outputs
    ("rej-mint-fs-unminted", mctx(AUTH_IN, MINT_OUT, mint_of((AUTHCS, CERTID, -1)), CERT_REF), None, MINT, "reject", "reject"),  # Plutus.hs:105-139 the validated fs token is not minted (Aux.hs:246-256)
    ("rej-spending-purpose", C.script_context(C.tx_info(inputs=BURN_IN, mint=BURN_MINT), BURN, C.spending_script_info(T_OUT, 0, None)), None, BURN, "reject", "reject"),  # Plutus.hs:46-53 mkFsMp is a minting policy
    ("rej-rewarding-purpose", C.script_context(C.tx_info(inputs=BURN_IN, mint=BURN_MINT), BURN, C.rewarding_script_info()), None, BURN, "reject", "reject"),  # Plutus.hs:46-53 mkFsMp is a minting policy
]

if __name__ == "__main__":
    # Script parameters ride in the approved --params JSON sidecar.
    import json as _json
    _sidecar = os.path.join(ART, "cu159.params.json")
    with open(_sidecar, "w") as _f:
        _json.dump({"AuthCs": AUTHCS.hex(), "CertCs": CERTCS.hex(), "FsVHash": FSVH.hex()}, _f)
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
