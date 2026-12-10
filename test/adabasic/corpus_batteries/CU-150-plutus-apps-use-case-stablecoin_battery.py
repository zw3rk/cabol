# PROVENANCE (Wave 3f open-world re-expression; mechanically checked):
#   unit: CU-150-plutus-apps-use-case-stablecoin
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Stablecoin.hs
#   fetched blob sha: a60f231d2de4d796b12d4a5120f58147703a4e05 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3569f4eb7b4d023dba310f7cf44bd61fca82522f274b9d87ce0d89f89481273c (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# Stablecoin.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Stablecoin.hs:431-444 KIND Constr 0 BankState (reserves, stablecoins, reservecoins, mph)
#   redeemer: Stablecoin.hs:262-267 KIND Constr 0 Input (action, signedMessage); action MintStablecoin amount | MintReservecoin amount (Stablecoin.hs:245-250); signed message triple (Oracle.hs:111-117)
# WIRE-DATUM: Constr(tags=0;arity=4)|none @ Stablecoin.hs:431-444
# WIRE-REDEEMER: Constr(tags=0;arity=2) @ Stablecoin.hs:262-267
#   row 1: Stablecoin.hs:431-444
#   row 2: Stablecoin.hs:262-267
#   row 3: Stablecoin.hs:370-404
#   row 4: Stablecoin.hs:370-404
#   row 5: Stablecoin.hs:370-404
#   row 6: Stablecoin.hs:370-404
#   row 7: Stablecoin.hs:370-404
#   row 8: Stablecoin.hs:310-321
#   row 9: Stablecoin.hs:329-330
#   row 10: Stablecoin.hs:329-330
#   row 11: Stablecoin.hs:324-325
#   row 12: Stablecoin.hs:294-298
#   row 13: Stablecoin.hs:332-352
#   row 14: Stablecoin.hs:332-352
#   row 15: Stablecoin.hs:132-139
#   row 16: Stablecoin.hs:132-139
#   row 17: Stablecoin.hs:132-139
#   row 18: Stablecoin.hs:262-267
#   row 19: Stablecoin.hs:269-302
#   row 20: Stablecoin.hs:269-302
#!/usr/bin/env python3
"""Battery CU-150 stablecoin state machine (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original
plutus-use-cases/src/Plutus/Contracts/Stablecoin.hs @ dbafa0ff with the
oracle SignedMessage/Observation shapes (Oracle.hs:97-117) and the fee
and reserve laws (Stablecoin.hs:353-369). The spending validator
mkStablecoinStateMachine (Stablecoin.hs:269-302) checks the oracle
signature (Stablecoin.hs:310-327), the datum carry (Stablecoin.hs:329-330),
the observation time fence (Stablecoin.hs:324-325), the transition
(Stablecoin.hs:370-404), the continuation restatement with its
base-currency value (Stablecoin.hs:132-139) and the new-state guard
(Stablecoin.hs:332-352). Every spending row matches (orig == art).
denominators count honored rows only: acc=7/7 rej=13/13 disclosed=0 rows=20.
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-150-plutus-apps-use-case-stablecoin"
TAG = "cu150"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

SK = Ed25519PrivateKey.generate()
PK = SK.public_key().public_bytes_raw()
MSGHASH = bytes.fromhex("AB" * 32)
SIG = SK.sign(MSGHASH)
MPH = bytes([0x6D]) * 28
BASEPOL = bytes([0x62]) * 28
BASENAME = b"base"
SCNAME = b"sc"
RCNAME = b"rc"
SCRIPT = bytes([0xDD]) * 28
TXID = bytes.fromhex("11" * 32)


def obs_datum(rn, rd, t=0):
    return C.Constr(0, (C.Constr(0, (C.i(rn), C.i(rd))), C.i(t)))


def bank_datum(res, sc, rc):
    return C.Constr(0, (C.i(res), C.i(sc), C.i(rc), C.b(MPH)))


def redeemer(tag, amt, obs, sig=SIG, mh=MSGHASH):
    return C.Constr(0, (C.Constr(tag, (C.i(amt),)),
                        C.Constr(0, (C.b(sig), C.b(mh), obs))))


def value(lovelace, *assets):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in assets:
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(pairs))


def script_address():
    return C.Constr(0, (C.Constr(1, (C.b(SCRIPT),)), C.nothing()))


def own_in():
    return C.Constr(0, (C.tx_out_ref(TXID, 0),
                        C.Constr(0, (script_address(), value(2_000_000),
                                      C.Constr(0, ()), C.nothing()))))


def cont_out(res, sc, rc, base):
    if base == 0:
        v = value(2_000_000)
    else:
        v = value(2_000_000, (BASEPOL, ((BASENAME, base),)))
    return C.Constr(0, (script_address(), v,
                        C.Constr(2, (bank_datum(res, sc, rc),)), C.nothing()))


def mint_of(pol, name, qty):
    return C.Map(((C.b(pol), C.Map(((C.b(name), C.i(qty)),))),))


def sctx(obs, rdmr, out, mint, datum_obj, datums=None):
    info = C.tx_info(inputs=[own_in()], outputs=[out] if out is not None else [],
                     mint=mint,
                     datums=C.Map(((C.b(MSGHASH), obs),)) if datums is None else datums)
    return C.script_context(info, rdmr, C.spending_script_info(TXID, 0, datum_obj))


OBS21 = obs_datum(2, 1)
OBS11 = obs_datum(1, 1)
R2110 = redeemer(0, 10, OBS21)
OLD110 = bank_datum(1000, 100, 10)

cases = [
    ("acc-stable-mint", sctx(OBS21, R2110, cont_out(1020, 110, 10, 1020), mint_of(MPH, SCNAME, 10), OLD110), OLD110, R2110, "accept", "accept"),  # Stablecoin.hs:431-444 the bank datum decodes and the transition balances (Stablecoin.hs:370-404)
    ("acc-reserve-mint", sctx(OBS21, redeemer(1, 5, OBS21), cont_out(1404, 100, 15, 1404), mint_of(MPH, RCNAME, 5), OLD110), OLD110, redeemer(1, 5, OBS21), "accept", "accept"),  # Stablecoin.hs:262-267 the reserve arm prices off equity (Stablecoin.hs:386-398)
    ("acc-stable-fraction", sctx(OBS11, redeemer(0, 1, OBS11), cont_out(1001, 4, 10, 1001), mint_of(MPH, SCNAME, 1), bank_datum(1000, 3, 10)), bank_datum(1000, 3, 10), redeemer(0, 1, OBS11), "accept", "accept"),  # Stablecoin.hs:370-404 the fractional delta rounds to one
    ("acc-stable-halfeven-down", sctx(OBS11, redeemer(0, 50, OBS11), cont_out(1050, 150, 10, 1050), mint_of(MPH, SCNAME, 50), bank_datum(1000, 100, 10)), bank_datum(1000, 100, 10), redeemer(0, 50, OBS11), "accept", "accept"),  # Stablecoin.hs:370-404 half-to-even rounds 50.5 down
    ("acc-stable-halfeven-up", sctx(OBS11, redeemer(0, 51, OBS11), cont_out(1052, 151, 10, 1052), mint_of(MPH, SCNAME, 51), bank_datum(1000, 100, 10)), bank_datum(1000, 100, 10), redeemer(0, 51, OBS11), "accept", "accept"),  # Stablecoin.hs:370-404 the 51.51 delta rounds to fifty-two
    ("acc-reserve-zero-rc", sctx(OBS21, redeemer(1, 5, OBS21), cont_out(1005, 100, 5, 1005), mint_of(MPH, RCNAME, 5), bank_datum(1000, 100, 0)), bank_datum(1000, 100, 0), redeemer(1, 5, OBS21), "accept", "accept"),  # Stablecoin.hs:370-404 the empty reserve leg prices off the default price
    ("acc-stable-redeem", sctx(OBS21, redeemer(0, -1, OBS21), cont_out(998, 99, 10, 998), mint_of(MPH, SCNAME, -1), OLD110), OLD110, redeemer(0, -1, OBS21), "accept", "accept"),  # Stablecoin.hs:370-404 the negative delta rounds to minus two
    ("rej-bad-sig", sctx(OBS21, redeemer(0, 10, OBS21, sig=bytes(64)), cont_out(1020, 110, 10, 1020), mint_of(MPH, SCNAME, 10), OLD110), OLD110, redeemer(0, 10, OBS21, sig=bytes(64)), "reject", "reject"),  # Stablecoin.hs:310-321 the signature does not verify (Oracle.hs:159-167)
    ("rej-datum-not-carried", sctx(OBS21, R2110, cont_out(1020, 110, 10, 1020), mint_of(MPH, SCNAME, 10), OLD110, datums=C.empty_map()), OLD110, R2110, "reject", "reject"),  # Stablecoin.hs:329-330 the oracle datum is not carried
    ("rej-payload-mismatch", sctx(obs_datum(9, 9), R2110, cont_out(1020, 110, 10, 1020), mint_of(MPH, SCNAME, 10), OLD110, datums=C.Map(((C.b(MSGHASH), obs_datum(9, 9)),))), OLD110, R2110, "reject", "reject"),  # Stablecoin.hs:329-330 the carried datum differs from the signed payload
    ("rej-fence", sctx(obs_datum(2, 1, 5), redeemer(0, 10, obs_datum(2, 1, 5)), cont_out(1020, 110, 10, 1020), mint_of(MPH, SCNAME, 10), OLD110, C.Map(((C.b(MSGHASH), obs_datum(2, 1, 5)),))), OLD110, redeemer(0, 10, obs_datum(2, 1, 5)), "reject", "reject"),  # Stablecoin.hs:324-325 the validity range starts before the observation time
    ("rej-mint-mismatch", sctx(OBS21, R2110, cont_out(1020, 110, 10, 1020), mint_of(MPH, SCNAME, 9), OLD110), OLD110, R2110, "reject", "reject"),  # Stablecoin.hs:294-298 the mint does not match the transition amount
    ("rej-negative-reserves", sctx(OBS21, redeemer(0, -600, OBS21), cont_out(-188, -500, 10, 0), mint_of(MPH, SCNAME, -600), OLD110), OLD110, redeemer(0, -600, OBS21), "reject", "reject"),  # Stablecoin.hs:332-352 the new state breaks the reserve floor
    ("rej-band-low", sctx(OBS21, redeemer(0, 1, OBS21), cont_out(102, 101, 10, 102), mint_of(MPH, SCNAME, 1), bank_datum(100, 100, 10)), bank_datum(100, 100, 10), redeemer(0, 1, OBS21), "reject", "reject"),  # Stablecoin.hs:332-352 the new reserves break the minimum band
    ("rej-continuation-missing", sctx(OBS21, R2110, None, mint_of(MPH, SCNAME, 10), OLD110), OLD110, R2110, "reject", "reject"),  # Stablecoin.hs:132-139 no output restates the new bank state
    ("rej-continuation-wrong-datum", sctx(OBS21, R2110, cont_out(1021, 110, 10, 1020), mint_of(MPH, SCNAME, 10), OLD110), OLD110, R2110, "reject", "reject"),  # Stablecoin.hs:132-139 the restated reserves differ from the transition
    ("rej-base-short", sctx(OBS21, R2110, cont_out(1020, 110, 10, 1019), mint_of(MPH, SCNAME, 10), OLD110), OLD110, R2110, "reject", "reject"),  # Stablecoin.hs:132-139 the continuation pays less base currency than the reserves
    ("rej-garbage-action", sctx(OBS21, C.Constr(0, (C.Constr(5, ()), C.Constr(0, (C.b(SIG), C.b(MSGHASH), OBS21)))), cont_out(1020, 110, 10, 1020), mint_of(MPH, SCNAME, 10), OLD110), OLD110, C.Constr(0, (C.Constr(5, ()), C.Constr(0, (C.b(SIG), C.b(MSGHASH), OBS21)))), "reject", "reject"),  # Stablecoin.hs:262-267 the action matches no transition arm
    ("rej-rewarding-purpose", C.script_context(C.tx_info(inputs=[own_in()], mint=mint_of(MPH, SCNAME, 10)), R2110, C.rewarding_script_info()), OLD110, R2110, "reject", "reject"),  # Stablecoin.hs:269-302 the state machine is a spending validator
    ("rej-minting-purpose", C.script_context(C.tx_info(inputs=[own_in()], mint=mint_of(MPH, SCNAME, 10)), R2110, C.minting_script_info(MPH)), OLD110, R2110, "reject", "reject"),  # Stablecoin.hs:269-302 the state machine is a spending validator
]

if __name__ == "__main__":
    # Script parameters ride in the approved --params JSON sidecar.
    import json as _json
    _sidecar = os.path.join(ART, "cu150.params.json")
    with open(_sidecar, "w") as _f:
        _json.dump({"OraclePK": PK.hex(), "FeeNum": 1, "FeeDen": 100, "MinNum": 1, "MinDen": 1, "MaxNum": 500, "MaxDen": 1, "DefPrice": 1, "BasePol": BASEPOL.hex(), "BaseName": BASENAME.hex(), "SCName": SCNAME.hex(), "RCName": RCNAME.hex()}, _f)
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
