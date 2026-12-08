# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-166-plinth-plutarch-comparison-certifying-vo
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/Certifying/Contracts/Certifying.hs
#   fetched blob sha: 0a2ce09e89edee5a0bb0728a01816b7372831043 (origin: github; bytes fetched at the pinned commit)
#   source sha256: c050651676a53d821358101c2b3dff1eb7caed2e514112b471d59d9d9741c026 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# Certifying.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (a certifying script carries no script datum: mkCertifyingValidator reads only the ScriptContext, Certifying.hs:83-90)
#   redeemer: Certifying.hs:83-90 KIND unread redeemer (Constr tag 0 arity 0; the validator never reads the redeemer)
# WIRE-DATUM: none @ Certifying.hs:83
# WIRE-REDEEMER: Constr(tags=0;arity=0)|int @ Certifying.hs:83
#   row 1: Certifying.hs:66
#   row 2: Certifying.hs:66
#   row 3: Certifying.hs:66
#   row 4: Certifying.hs:66
#   row 5: Certifying.hs:84-89
#   row 6: Certifying.hs:88
#   row 7: Certifying.hs:88-89
#   row 8: Certifying.hs:88-89
#   row 9: Certifying.hs:36-38
#   row 10: Certifying.hs:36-38
#   row 11: Certifying.hs:38
#   row 12: Certifying.hs:38
#   row 13: Certifying.hs:38
#   row 14: Certifying.hs:38
#   row 15: Certifying.hs:39
#   row 16: Certifying.hs:40
#   row 17: Certifying.hs:69-70
#   row 18: Certifying.hs:69-70
#   row 19: Certifying.hs:49-51
#   row 20: Certifying.hs:49-51
#   row 21: Certifying.hs:48
#   row 22: Certifying.hs:48
#   row 23: Certifying.hs:48
#   row 24: Certifying.hs:49-51
#   row 25: Certifying.hs:70
#   row 26: Certifying.hs:44
#   row 27: Certifying.hs:50
#   row 28: Certifying.hs:72-74
#   row 29: Certifying.hs:72-74
#   row 30: Certifying.hs:49-51
#   row 31: Certifying.hs:49-51
#   row 32: Certifying.hs:48
#   row 33: Certifying.hs:48
#   row 34: Certifying.hs:77
#   row 35: Certifying.hs:77
#   row 36: Certifying.hs:77
#   row 37: Certifying.hs:77
#   row 38: Certifying.hs:77
#   row 39: Certifying.hs:77
#   row 40: Certifying.hs:77
#   row 41: Certifying.hs:61
#   row 42: Certifying.hs:90
#   row 43: Certifying.hs:90
#   row 44: Certifying.hs:90
#   row 45: Certifying.hs:90
#   row 46: Certifying.hs:90
#   row 47: Certifying.hs:66
#   row 48: Certifying.hs:67
#   row 49: Certifying.hs:49-51
#   row 50: Certifying.hs:72-74
#   row 51: Certifying.hs:70
#   row 52: Certifying.hs:74
#   row 53: Certifying.hs:67
#   row 54: Certifying.hs:67
#   row 55: Certifying.hs:49-51,74
#   row 56: Certifying.hs:49
#!/usr/bin/env python3
"""Battery CU-166 Plinth/Plutarch certifying delegation (Wave 3d-3 open-world re-expression, FAITHFUL).

Oracle: pinned original Certifying.hs @ e2153266, mkCertifyingValidator
(Certifying.hs:83-90). The body runs only for a certifying ScriptInfo
(:88-89; every other purpose is perror, :90) and dispatches the carried
certificate by constructor index (pcertifyingValidator, :59-77): index 0
passes (:66); index 1 needs the validity range entirely after the
expiration (pisEntirelyAfter, :30-40: closed finite lower bound time >
threshold, open one time >= threshold, NegInf False, PosInf True); indexes
2 and 3 need pisDelegateToAbstain (:42-53) on field 1 (:70, :74); every
other index is False (:77). The expiration (expirationData, :84-85) is the
applied-validator parameter, fixed to 1000 in the tested instance through
the --params sidecar. The ScriptInfo index and the redeemer are never read.
Wave 3d-2: the deregistration arm reads the RAW validity interval
(Ctx.RawValidity), so the PosInf lower bound that the source accepts (:40) now
matches. Wave 3d-3: the certificate and delegatee are decoded as raw Data (UN_CONSTR_TAG
/ UN_CONSTR_FIELDS, positional field reads), exactly as the source reads them
(:44-51, :61-63, :70, :74), so the four arity rows the typed decode
rejected now match the source's accept and nothing is disclosed.
Dual-verdict rows: each row carries the ORIGINAL's verdict (derived from
the cited source lines; the original was not executed on this wire) and the
ARTIFACT's documented verdict; the harness asserts the artifact behaves as
documented at default and -O1.
denominators count honored rows only: acc=21/21 rej=35/35 disclosed=0 rows=56.
"""
import json as _json
import os
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
import sys
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-166-plinth-plutarch-comparison-certifying-vo"
TAG = "cu166"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

EXPIRATION = 1000
_sidecar = os.path.join(ART, "cu166.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"Expiration": EXPIRATION}, _f)

KEYH = bytes.fromhex("11" * 28)
POOL = bytes.fromhex("22" * 28)
TXID = bytes.fromhex("54" * 32)
U = C.Constr(0, ())

CRED = C.Constr(0, (C.b(KEYH),))
SCRIPT_CRED = C.Constr(1, (C.b(KEYH),))
DREP_CRED = C.Constr(0, (CRED,))
DREP_ABSTAIN = C.Constr(1, ())
DREP_NOCONF = C.Constr(2, ())


def dvote(drep):
    return C.Constr(1, (drep,))


def dstake():
    return C.Constr(0, (C.b(POOL),))


def dstakevote(drep):
    return C.Constr(2, (C.b(POOL), drep))


def reg(deposit=None):
    return C.Constr(0, (CRED, C.nothing() if deposit is None else C.just(C.i(deposit))))


def unreg():
    return C.Constr(1, (CRED, C.nothing()))


def deleg(delegatee):
    return C.Constr(2, (CRED, delegatee))


def regdeleg(delegatee):
    return C.Constr(3, (CRED, delegatee, C.i(2_000_000)))


def lower(ext, closed, upper=None):
    hi = upper if upper is not None else C.bound(C.pos_inf(), True)
    return C.Constr(C.INTERVAL_TAG, (C.bound(ext, closed), hi))


def fin(t, closed=True, upper=None):
    return lower(C.finite(t), closed, upper)


NEGINF = C.Constr(C.NEG_INF_TAG, ())
AFTER = fin(1001)
ANY = fin(0)


def cctx(cert, validity=ANY, index=0, redeemer=U, listed=None, purpose=None):
    """Certifying context: ScriptInfo carries the cert; Tx.Certificates lists it (or `listed`)."""
    lst = [cert] if listed is None else list(listed)
    info = C.tx_info(certificates=lst, validity=validity, tx_id=TXID)
    si = purpose if purpose is not None else C.certifying_script_info(index, cert)
    return C.script_context(info, redeemer, si)


cases = [
    ("registration, no deposit", cctx(reg()), None, U, "accept", "accept"),  # Certifying.hs:66
    ("registration with a deposit", cctx(reg(500_000)), None, U, "accept", "accept"),  # Certifying.hs:66
    ("registration, script credential", cctx(C.Constr(0, (SCRIPT_CRED, C.nothing()))), None, U, "accept", "accept"),  # Certifying.hs:66
    ("registration with an unbounded-below range", cctx(reg(), validity=lower(NEGINF, False)), None, U, "accept", "accept"),  # Certifying.hs:66 the registration arm reads no range
    ("registration, integer redeemer", cctx(reg(), redeemer=C.i(9)), None, C.i(9), "accept", "accept"),  # Certifying.hs:84-89 the redeemer is never read
    ("registration, ScriptInfo index 7", cctx(reg(), index=7), None, U, "accept", "accept"),  # Certifying.hs:88 the ScriptInfo index is ignored
    ("registration only in the ScriptInfo, certificate list empty", cctx(reg(), listed=[]), None, U, "accept", "accept"),  # Certifying.hs:88-89 the certificate comes from the ScriptInfo
    ("ScriptInfo certificate other than the listed registration", cctx(deleg(dvote(DREP_NOCONF)), listed=[reg()]), None, U, "reject", "reject"),  # Certifying.hs:88-89 the ScriptInfo certificate decides, not the list
    ("deregistration, lower bound closed 1001", cctx(unreg(), validity=fin(1001)), None, U, "accept", "accept"),  # Certifying.hs:36-38 closed lower bound 1001 > 1000
    ("deregistration, lower bound closed 5000, finite upper", cctx(unreg(), validity=fin(5000, True, C.bound(C.finite(6000), False))), None, U, "accept", "accept"),  # Certifying.hs:36-38 closed lower bound 5000 > 1000
    ("deregistration, lower bound open 1000", cctx(unreg(), validity=fin(1000, False)), None, U, "accept", "accept"),  # Certifying.hs:38 an open lower bound passes time >= threshold
    ("deregistration, lower bound closed 1000", cctx(unreg(), validity=fin(1000)), None, U, "reject", "reject"),  # Certifying.hs:38 a closed lower bound needs time > threshold
    ("deregistration, lower bound closed 999", cctx(unreg(), validity=fin(999)), None, U, "reject", "reject"),  # Certifying.hs:38 999 is not after 1000
    ("deregistration, lower bound open 999", cctx(unreg(), validity=fin(999, False)), None, U, "reject", "reject"),  # Certifying.hs:38 999 >= 1000 is false
    ("deregistration, lower bound negative infinity", cctx(unreg(), validity=lower(NEGINF, False)), None, U, "reject", "reject"),  # Certifying.hs:39 a NegInf lower bound is False
    ("deregistration, lower bound positive infinity", cctx(unreg(), validity=lower(C.pos_inf(), True)), None, U, "accept", "accept"),  # Certifying.hs:40 a PosInf lower bound is True (ledger-unreachable; the artifact reads the raw bound)
    ("delegation to the abstain DRep", cctx(deleg(dvote(DREP_ABSTAIN))), None, U, "accept", "accept"),  # Certifying.hs:69-70,48-51
    ("delegation to abstain, unbounded-below range", cctx(deleg(dvote(DREP_ABSTAIN)), validity=lower(NEGINF, False)), None, U, "accept", "accept"),  # Certifying.hs:69-70 the delegation arm reads no range
    ("delegation to the no-confidence DRep", cctx(deleg(dvote(DREP_NOCONF))), None, U, "reject", "reject"),  # Certifying.hs:49-51 DRep index 2 is not 1
    ("delegation to a DRep credential", cctx(deleg(dvote(DREP_CRED))), None, U, "reject", "reject"),  # Certifying.hs:49-51 DRep index 0 is not 1
    ("delegation to a stake pool only", cctx(deleg(dstake())), None, U, "reject", "reject"),  # Certifying.hs:48,53 the delegatee index is not 1
    ("delegation to a pool and the abstain DRep", cctx(deleg(dstakevote(DREP_ABSTAIN))), None, U, "reject", "reject"),  # Certifying.hs:48,53 delegatee index 2 is not 1
    ("delegation with delegatee index 7", cctx(deleg(C.Constr(7, (C.b(POOL),)))), None, U, "reject", "reject"),  # Certifying.hs:48,53 an unknown delegatee index is False
    ("delegation with a vote delegatee of unknown DRep index 5", cctx(deleg(dvote(C.Constr(5, ())))), None, U, "reject", "reject"),  # Certifying.hs:49-51 DRep index 5 is not 1
    ("delegation certificate with one field only", cctx(C.Constr(2, (CRED,))), None, U, "reject", "reject"),  # Certifying.hs:70 phead of ptail of one field fails
    ("delegation with an integer delegatee", cctx(C.Constr(2, (CRED, C.i(1)))), None, U, "reject", "reject"),  # Certifying.hs:44 pasConstr of a non-constructor fails
    ("delegation with an integer DRep", cctx(deleg(dvote(C.i(1)))), None, U, "reject", "reject"),  # Certifying.hs:50 pasConstr of a non-constructor fails
    ("registration with delegation to abstain", cctx(regdeleg(dvote(DREP_ABSTAIN))), None, U, "accept", "accept"),  # Certifying.hs:72-74
    ("registration with delegation to abstain, unbounded-below range", cctx(regdeleg(dvote(DREP_ABSTAIN)), validity=lower(NEGINF, False)), None, U, "accept", "accept"),  # Certifying.hs:72-74 the arm reads no range
    ("registration with delegation to no-confidence", cctx(regdeleg(dvote(DREP_NOCONF))), None, U, "reject", "reject"),  # Certifying.hs:49-51,74
    ("registration with delegation to a DRep credential", cctx(regdeleg(dvote(DREP_CRED))), None, U, "reject", "reject"),  # Certifying.hs:49-51,74
    ("registration with delegation to a pool only", cctx(regdeleg(dstake())), None, U, "reject", "reject"),  # Certifying.hs:48,74
    ("registration with delegation to a pool and abstain", cctx(regdeleg(dstakevote(DREP_ABSTAIN))), None, U, "reject", "reject"),  # Certifying.hs:48,74
    ("certificate index 4 (DRep registration)", cctx(C.Constr(4, (CRED, C.i(500_000_000)))), None, U, "reject", "reject"),  # Certifying.hs:77 the default arm
    ("certificate index 5 (DRep update)", cctx(C.Constr(5, (CRED, C.nothing()))), None, U, "reject", "reject"),  # Certifying.hs:77 the default arm
    ("certificate index 6 (DRep deregistration)", cctx(C.Constr(6, (CRED, C.i(500_000_000)))), None, U, "reject", "reject"),  # Certifying.hs:77 the default arm
    ("certificate index 7 (pool registration)", cctx(C.Constr(7, (C.b(POOL), C.b(POOL)))), None, U, "reject", "reject"),  # Certifying.hs:77 the default arm
    ("certificate index 8 (pool retirement)", cctx(C.Constr(8, (C.b(POOL), C.i(300)))), None, U, "reject", "reject"),  # Certifying.hs:77 the default arm
    ("certificate index 9 (committee hot key)", cctx(C.Constr(9, (CRED, CRED))), None, U, "reject", "reject"),  # Certifying.hs:77 the default arm
    ("certificate index 10 (committee resignation)", cctx(C.Constr(10, (CRED,))), None, U, "reject", "reject"),  # Certifying.hs:77 the default arm
    ("certificate that is not a constructor", cctx(C.i(3)), None, U, "reject", "reject"),  # Certifying.hs:61 pasConstr of a non-constructor fails
    ("spending purpose twin", cctx(reg(), purpose=C.spending_script_info(TXID, 0, None)), None, U, "reject", "reject"),  # Certifying.hs:90 a spending ScriptInfo meets the perror arm
    ("minting purpose twin", cctx(reg(), purpose=C.minting_script_info(KEYH)), None, U, "reject", "reject"),  # Certifying.hs:90 a minting ScriptInfo meets the perror arm
    ("rewarding purpose twin", cctx(reg(), purpose=C.rewarding_script_info()), None, U, "reject", "reject"),  # Certifying.hs:90 a rewarding ScriptInfo meets the perror arm
    ("voting purpose twin", cctx(reg(), purpose=C.voting_script_info()), None, U, "reject", "reject"),  # Certifying.hs:90 a voting ScriptInfo meets the perror arm
    ("proposing purpose twin", cctx(reg(), purpose=C.proposing_script_info()), None, U, "reject", "reject"),  # Certifying.hs:90 a proposing ScriptInfo meets the perror arm
    ("registration with three fields", cctx(C.Constr(0, (CRED, C.nothing(), C.i(1)))), None, U, "accept", "accept"),  # Certifying.hs:66 the registration arm reads no field, so extra fields pass
    ("deregistration with no fields, after the expiration", cctx(C.Constr(1, ()), validity=AFTER), None, U, "accept", "accept"),  # Certifying.hs:67 the deregistration arm reads no field, so none is needed
    ("delegation to abstain, abstain DRep carrying a field", cctx(deleg(dvote(C.Constr(1, (C.i(0),))))), None, U, "accept", "accept"),  # Certifying.hs:49-51 only the DRep index is read, so a carried field is ignored
    ("registration with delegation, two fields only", cctx(C.Constr(3, (CRED, dvote(DREP_ABSTAIN)))), None, U, "accept", "accept"),  # Certifying.hs:72-74 the arm reads fields 0-1 only, so a missing deposit is never noticed
    ("delegation with three fields", cctx(C.Constr(2, (CRED, dvote(DREP_ABSTAIN), C.i(7)))), None, U, "accept", "accept"),  # Certifying.hs:70 only field 1 is read, trailing fields are ignored
    ("registration with delegation, one field only", cctx(C.Constr(3, (CRED,))), None, U, "reject", "reject"),  # Certifying.hs:74 phead of ptail of one field fails
    ("deregistration with a trailing field, after the expiration", cctx(C.Constr(1, (CRED, C.nothing(), C.i(5))), validity=AFTER), None, U, "accept", "accept"),  # Certifying.hs:67 the deregistration arm reads no field
    ("deregistration with no fields, not after the expiration", cctx(C.Constr(1, ()), validity=fin(999)), None, U, "reject", "reject"),  # Certifying.hs:67 pisEntirelyAfter decides: 999 is not after 1000
    ("registration with delegation, no-confidence DRep carrying a field", cctx(regdeleg(dvote(C.Constr(2, (C.i(0),))))), None, U, "reject", "reject"),  # Certifying.hs:49-51,74 DRep index 2 is not 1 whatever it carries
    ("delegation with an empty vote delegatee", cctx(deleg(C.Constr(1, ()))), None, U, "reject", "reject"),  # Certifying.hs:49 phead of an empty field list fails
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
