# PROVENANCE (Wave 3f open-world re-expression, mechanically checked):
#   unit: CU-175-marlowe-example-guaranteed-coupon-bond
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/coupon-bond-guaranteed.yaml
#   fetched blob sha: 84b5df6a13de29f2a04283171acb2a46eee9409b (origin: github; bytes fetched at the pinned commit)
#   source sha256: 4ee19fab42b15681e85e2164d5d3d13c66bb9f9891ec1732403edc86eb3b05d7 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# coupon-bond-guaranteed.yaml; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; the yaml
# fixes the When/Case contract tree, the Constr numbering is the model mirror):
#   datum: coupon-bond-guaranteed.yaml:30-176 KIND stage mirror Constr 0 [await guarantor] | Constr 1 [await lender] | Constr 2 [await coupon one] | Constr 3 [await coupon two] | Constr 4 [await final]
#   redeemer: coupon-bond-guaranteed.yaml:30-176 KIND input mirror Constr 0 [guarantee] | Constr 1 [advance] | Constr 2 [coupon one] | Constr 3 [coupon two] | Constr 4 [final] | Constr 5 [close]
# WIRE-DATUM: Constr(tags=0|1|2|3|4;arity=1)|none @ coupon-bond-guaranteed.yaml:30-176
# WIRE-REDEEMER: Constr(tags=0|1|2|3|4|5;arity=0|2)|int|Constr(tags=8;arity=0) @ coupon-bond-guaranteed.yaml:30-176
#   row 1: coupon-bond-guaranteed.yaml:202-212
#   row 2: coupon-bond-guaranteed.yaml:225-235
#   row 3: coupon-bond-guaranteed.yaml:256-266
#   row 4: coupon-bond-guaranteed.yaml:279-289
#   row 5: coupon-bond-guaranteed.yaml:302-312
#   row 6: coupon-bond-guaranteed.yaml:176
#   row 7: coupon-bond-guaranteed.yaml:158
#   row 8: coupon-bond-guaranteed.yaml:156
#   row 9: coupon-bond-guaranteed.yaml:154
#   row 10: coupon-bond-guaranteed.yaml:152
#   row 11: coupon-bond-guaranteed.yaml:176
#   row 12: coupon-bond-guaranteed.yaml:55-59
#   row 13: coupon-bond-guaranteed.yaml:17-21
#   row 14: coupon-bond-guaranteed.yaml:38-47
#   row 15: coupon-bond-guaranteed.yaml:124-131
#   row 16: coupon-bond-guaranteed.yaml:78-82
#   row 17: coupon-bond-guaranteed.yaml:152
#   row 18: coupon-bond-guaranteed.yaml:176
#   row 19: coupon-bond-guaranteed.yaml:30-176
#   row 20: coupon-bond-guaranteed.yaml:30
#   row 21: coupon-bond-guaranteed.yaml:27-30
#   row 22: coupon-bond-guaranteed.yaml:27-30
#!/usr/bin/env python3
"""Battery CU-175-marlowe-example-guaranteed-coupon-bond (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original coupon-bond-guaranteed.yaml @
99f432d8ef9d. The Initialize source (yaml:30-176) is the on-chain
guaranteed coupon bond: the guarantor posts 62000000 (yaml:38-52),
the lender advances 50000000 (yaml:55-59), the borrower pays two
4000000 coupons (yaml:78-82, yaml:101-105) and a final 54000000
(yaml:124-131), each forwarded to the guarantor; timeouts gate each
When (yaml:152-176). Role tokens are minted one per wallet
(yaml:17-21) and the scenario plays all five deposits
(yaml:202-212, yaml:225-235, yaml:256-266, yaml:279-289,
yaml:302-312). The artifact mirrors the sibling .cabol verdict
structure: stage datum x input dispatch with party, quantity,
role-token custody, funding and timing-fence checks.

Dual-verdict rows: each row carries the ORIGINAL's verdict and the
ARTIFACT's verdict; the harness asserts the artifact behaves as
documented at default and -O1. Orig verdicts are the source
contract's input-application decision (the Initialize-embedded
Marlowe contract applied to the fed input in the fed state and
validity, per the cited lines); full-transaction output custody
(continuation value, role-payout delivery) is the recorded model
boundary and is not fed. denominators count honored rows only:
acc=10/10 rej=12/12 disclosed=0 rows=22.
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
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-175-marlowe-example-guaranteed-coupon-bond"
TAG = "cu175"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
import json as _json
ROLE = bytes([213]) * 28
TXID = bytes.fromhex("aa" * 32)
WTX = bytes.fromhex("bb" * 32)
_sidecar = os.path.join(ART, "cu175.params.json")
with open(_sidecar, "w") as f:
    _json.dump({"RoleCurrency": ROLE.hex()}, f)


def script_address():
    return C.Constr(0, (C.Constr(1, (C.b(bytes([0x01]) * 28),)), C.nothing()))


def wallet_address(seed):
    return C.Constr(0, (C.Constr(0, (C.b(seed),)), C.nothing()))


def value(lovelace, *assets):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in assets:
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(pairs))


def out(address, val, datum=None):
    return C.Constr(0, (address, val, datum if datum is not None else C.nothing(), C.nothing()))


OWN_VAL = value(2_000_000)
OWN_IN = C.Constr(0, (C.tx_out_ref(TXID, 0), out(script_address(), OWN_VAL)))
OWN = [OWN_IN]
SEED_A = bytes([0x11]) * 28
SEED_B = bytes([0x22]) * 28
SEED_C = bytes([0x33]) * 28
SEED_D = bytes([0x44]) * 28
STRANGER = bytes([0x99]) * 28


def wallet_in(val, idx, seed):
    return C.Constr(0, (C.tx_out_ref(WTX, idx), out(wallet_address(seed), val)))


def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))


def ctx(inputs, datum, redeemer, validity, signers=(), purpose=None):
    info = C.tx_info(inputs=list(inputs), signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([0x05]) * 28)
UNKNOWN8 = C.Constr(8, ())
UNKNOWN9 = C.Constr(9, ())
INT_R = C.i(0)
T1 = 1929587625000
T2 = 1961123625000
T3 = 1992659625000
T4 = 2024195625000
T5 = 2055731625000
GUAR = b"GuarantorRoleToken"
LEND = b"LenderRoleToken"
BORR = b"BorrowerRoleToken"
GUAR_VAL = value(64_000_000, (ROLE, ((GUAR, 1),)))
LEND_VAL = value(52_000_000, (ROLE, ((LEND, 1),)))
BORR_VAL = value(56_000_000, (ROLE, ((BORR, 1),)))
GUAR_VAL_NOTOK = value(64_000_000)
GUAR_VAL_SHORT = value(50_000_000, (ROLE, ((GUAR, 1),)))
S0 = C.Constr(0, (C.i(0),))
S1 = C.Constr(1, (C.i(0),))
S2 = C.Constr(2, (C.i(0),))
S3 = C.Constr(3, (C.i(0),))
S4 = C.Constr(4, (C.i(0),))
S4_MARK = C.Constr(4, (C.i(T5),))
GUARANTEE = C.Constr(0, (C.b(GUAR), C.i(62000000)))
ADVANCE = C.Constr(1, (C.b(LEND), C.i(50000000)))
COUPON1 = C.Constr(2, (C.b(BORR), C.i(4000000)))
COUPON2 = C.Constr(3, (C.b(BORR), C.i(4000000)))
FINAL = C.Constr(4, (C.b(BORR), C.i(54000000)))
FINAL_SHORT = C.Constr(4, (C.b(BORR), C.i(50000000)))
ADVANCE_SHORT = C.Constr(1, (C.b(LEND), C.i(49000000)))
CLS = C.Constr(5, ())
cases = [
    ("guarantee funded in fence", ctx(OWN + [wallet_in(GUAR_VAL, 0, SEED_A)], S0, GUARANTEE, iv(0, True, T1 - 1, True)), S0, GUARANTEE, "accept", "accept"),  # coupon-bond-guaranteed.yaml:202-212 Prepare guarantor deposit succeeds
    ("advance funded in fence", ctx(OWN + [wallet_in(LEND_VAL, 1, SEED_B)], S1, ADVANCE, iv(0, True, T2 - 1, True)), S1, ADVANCE, "accept", "accept"),  # coupon-bond-guaranteed.yaml:225-235 Prepare lender advance succeeds
    ("first coupon funded in fence", ctx(OWN + [wallet_in(BORR_VAL, 2, SEED_C)], S2, COUPON1, iv(0, True, T3 - 1, True)), S2, COUPON1, "accept", "accept"),  # coupon-bond-guaranteed.yaml:256-266 Prepare first coupon succeeds
    ("second coupon funded in fence", ctx(OWN + [wallet_in(BORR_VAL, 2, SEED_C)], S3, COUPON2, iv(0, True, T4 - 1, True)), S3, COUPON2, "accept", "accept"),  # coupon-bond-guaranteed.yaml:279-289 Prepare second coupon succeeds
    ("final payment funded in fence", ctx(OWN + [wallet_in(BORR_VAL, 2, SEED_C)], S4, FINAL, iv(0, True, T5 - 1, True)), S4, FINAL, "accept", "accept"),  # coupon-bond-guaranteed.yaml:302-312 Prepare final payment succeeds
    ("close from guarantor stage past T1", ctx(OWN, S0, CLS, iv(T1, True, T1 + 1000, True)), S0, CLS, "accept", "accept"),  # coupon-bond-guaranteed.yaml:176 guarantor timeout continuation close
    ("close from lender stage past T2", ctx(OWN, S1, CLS, iv(T2, True, T2 + 1000, True)), S1, CLS, "accept", "accept"),  # coupon-bond-guaranteed.yaml:158 lender timeout continuation close
    ("close from coupon-one stage past T3", ctx(OWN, S2, CLS, iv(T3, True, T3 + 1000, True)), S2, CLS, "accept", "accept"),  # coupon-bond-guaranteed.yaml:156 coupon timeout continuation close
    ("close from coupon-two stage past T4", ctx(OWN, S3, CLS, iv(T4, True, T4 + 1000, True)), S3, CLS, "accept", "accept"),  # coupon-bond-guaranteed.yaml:154 coupon timeout continuation close
    ("close from final stage via datum minTime", ctx(OWN, S4_MARK, CLS, iv(0, True, T5 + 500, True)), S4_MARK, CLS, "accept", "accept"),  # coupon-bond-guaranteed.yaml:152 final timeout reads the datum mark
    ("guarantee past timeout", ctx(OWN + [wallet_in(GUAR_VAL, 0, SEED_A)], S0, GUARANTEE, iv(T1, True, T1 + 1000, True)), S0, GUARANTEE, "reject", "reject"),  # coupon-bond-guaranteed.yaml:176 guarantor When no longer open
    ("advance short amount", ctx(OWN + [wallet_in(LEND_VAL, 1, SEED_B)], S1, ADVANCE_SHORT, iv(0, True, T2 - 1, True)), S1, ADVANCE_SHORT, "reject", "reject"),  # coupon-bond-guaranteed.yaml:55-59 quantity must equal 50000000
    ("guarantee no role token", ctx(OWN + [wallet_in(GUAR_VAL_NOTOK, 0, SEED_A)], S0, GUARANTEE, iv(0, True, T1 - 1, True)), S0, GUARANTEE, "reject", "reject"),  # coupon-bond-guaranteed.yaml:17-21 custody is the spent role token
    ("guarantee underfunded", ctx(OWN + [wallet_in(GUAR_VAL_SHORT, 0, SEED_A)], S0, GUARANTEE, iv(0, True, T1 - 1, True)), S0, GUARANTEE, "reject", "reject"),  # coupon-bond-guaranteed.yaml:38-47 wallet must cover 62000000
    ("final short amount", ctx(OWN + [wallet_in(BORR_VAL, 2, SEED_C)], S4, FINAL_SHORT, iv(0, True, T5 - 1, True)), S4, FINAL_SHORT, "reject", "reject"),  # coupon-bond-guaranteed.yaml:124-131 quantity must equal 54000000
    ("coupon at final stage", ctx(OWN + [wallet_in(BORR_VAL, 2, SEED_C)], S4, COUPON1, iv(0, True, T5 - 1, True)), S4, COUPON1, "reject", "reject"),  # coupon-bond-guaranteed.yaml:78-82 coupons belong to their own Whens
    ("close before timeout", ctx(OWN, S4, CLS, iv(0, True, 1000, True)), S4, CLS, "reject", "reject"),  # coupon-bond-guaranteed.yaml:152 close only via the timeout continuation
    ("guarantee leg straddling timeout", ctx(OWN + [wallet_in(GUAR_VAL, 0, SEED_A)], S0, GUARANTEE, iv(T1 - 100, True, T1 + 100, True)), S0, GUARANTEE, "reject", "reject"),  # coupon-bond-guaranteed.yaml:176 ambiguous span applies no input
    ("unknown input tag", ctx(OWN, S0, UNKNOWN8, iv(0, True, T1 - 1, True)), S0, UNKNOWN8, "reject", "reject"),  # coupon-bond-guaranteed.yaml:30-176 only the listed inputs exist
    ("integer redeemer", ctx(OWN, S0, INT_R, iv(0, True, T1 - 1, True)), S0, INT_R, "reject", "reject"),  # coupon-bond-guaranteed.yaml:30 the When dispatches on cases, not integers
    ("minting purpose", ctx(OWN, None, CLS, iv(0, True, T1 - 1, True), purpose=MINT), None, CLS, "reject", "reject"),  # coupon-bond-guaranteed.yaml:27-30 Initialize creates a spending script
    ("datum-less spend on guarantee leg", ctx(OWN + [wallet_in(GUAR_VAL, 0, SEED_A)], None, GUARANTEE, iv(0, True, T1 - 1, True)), None, GUARANTEE, "reject", "reject"),  # coupon-bond-guaranteed.yaml:27-30 the script input carries the contract state
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
