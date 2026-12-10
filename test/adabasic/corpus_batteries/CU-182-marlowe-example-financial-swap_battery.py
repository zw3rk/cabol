# PROVENANCE (Wave 3f open-world re-expression, mechanically checked):
#   unit: CU-182-marlowe-example-financial-swap
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml
#   fetched blob sha: 369cd9f80530fc5e9a4da169f975fd7414052253 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# swap-of-ada-for-ada.yaml; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; the yaml
# fixes the When/Case contract tree, the Constr numbering is the model mirror):
#   datum: swap-of-ada-for-ada.yaml:35-88 KIND stage mirror Constr 0 [await Ada provider] | Constr 1 [await Other provider]
#   redeemer: swap-of-ada-for-ada.yaml:35-88 KIND input mirror Constr 0 [Ada deposit] | Constr 1 [Other deposit] | Constr 2 [close]
# WIRE-DATUM: Constr(tags=0|1;arity=1)|none @ swap-of-ada-for-ada.yaml:35-88
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0|2)|int|Constr(tags=8;arity=0) @ swap-of-ada-for-ada.yaml:35-88
#   row 1: swap-of-ada-for-ada.yaml:113-124
#   row 2: swap-of-ada-for-ada.yaml:140-151
#   row 3: swap-of-ada-for-ada.yaml:50-55
#   row 4: swap-of-ada-for-ada.yaml:88
#   row 5: swap-of-ada-for-ada.yaml:88
#   row 6: swap-of-ada-for-ada.yaml:86
#   row 7: swap-of-ada-for-ada.yaml:86
#   row 8: swap-of-ada-for-ada.yaml:53-55
#   row 9: swap-of-ada-for-ada.yaml:50-52
#   row 10: swap-of-ada-for-ada.yaml:21-25
#   row 11: swap-of-ada-for-ada.yaml:53-55
#   row 12: swap-of-ada-for-ada.yaml:50-55
#   row 13: swap-of-ada-for-ada.yaml:37-42
#   row 14: swap-of-ada-for-ada.yaml:86
#   row 15: swap-of-ada-for-ada.yaml:88
#   row 16: swap-of-ada-for-ada.yaml:35-88
#   row 17: swap-of-ada-for-ada.yaml:35
#   row 18: swap-of-ada-for-ada.yaml:32-35
#   row 19: swap-of-ada-for-ada.yaml:32-35
#!/usr/bin/env python3
"""Battery CU-182-marlowe-example-financial-swap (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original swap-of-ada-for-ada.yaml @ 99f432d8ef9d.
The Initialize source (yaml:35-88) is the on-chain Marlowe
financial swap: the Ada provider deposits 30000000 (yaml:37-42)
and the Other provider 25000000 (yaml:50-55), then the contract
cross-pays both principals (yaml:62-84). Each When closes on its
timeout (yaml:86-88). Role tokens are minted one per wallet
(yaml:21-25) and the scenario plays both deposits (yaml:113-124,
yaml:140-151). The artifact mirrors the sibling .cabol verdict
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
acc=6/6 rej=13/13 disclosed=0 rows=19.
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
UNIT = "CU-182-marlowe-example-financial-swap"
TAG = "cu182"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
import json as _json
ROLE = bytes([226]) * 28
TXID = bytes.fromhex("aa" * 32)
WTX = bytes.fromhex("bb" * 32)
_sidecar = os.path.join(ART, "cu182.params.json")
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
ADA = b"Ada provider"
OTHER = b"Other provider"
ADA_VAL = value(32_000_000, (ROLE, ((ADA, 1),)))
OTH_VAL = value(27_000_000, (ROLE, ((OTHER, 1),)))
ADA_VAL_NOTOK = value(32_000_000)
OTH_VAL_SHORT = value(20_000_000, (ROLE, ((OTHER, 1),)))
S0 = C.Constr(0, (C.i(0),))
S1 = C.Constr(1, (C.i(0),))
S0_MARK = C.Constr(0, (C.i(T1),))
DEPADA = C.Constr(0, (C.b(ADA), C.i(30000000)))
DEPOTH = C.Constr(1, (C.b(OTHER), C.i(25000000)))
DEPOTH_SHORT = C.Constr(1, (C.b(OTHER), C.i(24000000)))
DEPOTH_ADA = C.Constr(1, (C.b(ADA), C.i(25000000)))
CLS = C.Constr(2, ())
cases = [
    ("ada deposit funded in fence", ctx(OWN + [wallet_in(ADA_VAL, 0, SEED_A)], S0, DEPADA, iv(0, True, T1 - 1, True)), S0, DEPADA, "accept", "accept"),  # swap-of-ada-for-ada.yaml:113-124 Prepare Ada provider deposit succeeds
    ("other deposit funded in fence", ctx(OWN + [wallet_in(OTH_VAL, 1, SEED_B)], S1, DEPOTH, iv(0, True, T2 - 1, True)), S1, DEPOTH, "accept", "accept"),  # swap-of-ada-for-ada.yaml:140-151 Prepare Other provider deposit succeeds
    ("other deposit open upper bound", ctx(OWN + [wallet_in(OTH_VAL, 1, SEED_B)], S1, DEPOTH, iv(0, True, T2, False)), S1, DEPOTH, "accept", "accept"),  # swap-of-ada-for-ada.yaml:50-55 deposit applies strictly before the timeout
    ("close from ada stage via datum minTime", ctx(OWN, S0_MARK, CLS, iv(0, True, T1 + 500, True)), S0_MARK, CLS, "accept", "accept"),  # swap-of-ada-for-ada.yaml:88 timeout at or below the start reads the datum mark
    ("close from ada stage past T1", ctx(OWN, S0, CLS, iv(T1, True, T1 + 1000, True)), S0, CLS, "accept", "accept"),  # swap-of-ada-for-ada.yaml:88 first timeout continuation close
    ("close from other stage past T2", ctx(OWN, S1, CLS, iv(T2, True, T2 + 1000, True)), S1, CLS, "accept", "accept"),  # swap-of-ada-for-ada.yaml:86 second timeout continuation close
    ("other deposit past timeout", ctx(OWN + [wallet_in(OTH_VAL, 1, SEED_B)], S1, DEPOTH, iv(T2, True, T2 + 1000, True)), S1, DEPOTH, "reject", "reject"),  # swap-of-ada-for-ada.yaml:86 second When no longer open
    ("other deposit short amount", ctx(OWN + [wallet_in(OTH_VAL, 1, SEED_B)], S1, DEPOTH_SHORT, iv(0, True, T2 - 1, True)), S1, DEPOTH_SHORT, "reject", "reject"),  # swap-of-ada-for-ada.yaml:53-55 quantity must equal 25000000
    ("other deposit ada party", ctx(OWN + [wallet_in(OTH_VAL, 1, SEED_B)], S1, DEPOTH_ADA, iv(0, True, T2 - 1, True)), S1, DEPOTH_ADA, "reject", "reject"),  # swap-of-ada-for-ada.yaml:50-52 Other arm needs the Other party
    ("ada deposit no role token", ctx(OWN + [wallet_in(ADA_VAL_NOTOK, 0, SEED_A)], S0, DEPADA, iv(0, True, T1 - 1, True)), S0, DEPADA, "reject", "reject"),  # swap-of-ada-for-ada.yaml:21-25 custody is the spent role token
    ("other deposit underfunded", ctx(OWN + [wallet_in(OTH_VAL_SHORT, 1, SEED_B)], S1, DEPOTH, iv(0, True, T2 - 1, True)), S1, DEPOTH_SHORT, "reject", "reject"),  # swap-of-ada-for-ada.yaml:53-55 wallet must cover 25000000
    ("ada deposit at other stage", ctx(OWN + [wallet_in(ADA_VAL, 0, SEED_A)], S1, DEPADA, iv(0, True, T2 - 1, True)), S1, DEPADA, "reject", "reject"),  # swap-of-ada-for-ada.yaml:50-55 second When matches only the Other deposit
    ("other deposit at ada stage", ctx(OWN + [wallet_in(OTH_VAL, 1, SEED_B)], S0, DEPOTH, iv(0, True, T1 - 1, True)), S0, DEPOTH, "reject", "reject"),  # swap-of-ada-for-ada.yaml:37-42 first When matches only the Ada deposit
    ("close before timeout", ctx(OWN, S1, CLS, iv(0, True, 1000, True)), S1, CLS, "reject", "reject"),  # swap-of-ada-for-ada.yaml:86 close only via the timeout continuation
    ("close straddling timeout", ctx(OWN, S0, CLS, iv(T1 - 100, True, T1 + 100, True)), S0, CLS, "reject", "reject"),  # swap-of-ada-for-ada.yaml:88 ambiguous span closes nothing
    ("unknown input tag", ctx(OWN, S0, UNKNOWN8, iv(0, True, T1 - 1, True)), S0, UNKNOWN8, "reject", "reject"),  # swap-of-ada-for-ada.yaml:35-88 only two deposit cases exist
    ("integer redeemer", ctx(OWN, S0, INT_R, iv(0, True, T1 - 1, True)), S0, INT_R, "reject", "reject"),  # swap-of-ada-for-ada.yaml:35 the When dispatches on cases, not integers
    ("minting purpose", ctx(OWN, None, CLS, iv(0, True, T1 - 1, True), purpose=MINT), None, CLS, "reject", "reject"),  # swap-of-ada-for-ada.yaml:32-35 Initialize creates a spending script
    ("datum-less spend on deposit leg", ctx(OWN + [wallet_in(ADA_VAL, 0, SEED_A)], None, DEPADA, iv(0, True, T1 - 1, True)), None, DEPADA, "reject", "reject"),  # swap-of-ada-for-ada.yaml:32-35 the script input carries the contract state
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
