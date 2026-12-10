# PROVENANCE (Wave 3f open-world re-expression; mechanically checked):
#   unit: CU-165-plinth-plutarch-comparison-sundaeswap-nf
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/Settings/Contracts/Settings.hs
#   fetched blob sha: d4e74e2f8e41bae2b4956cc9b1a9e6d13800f127 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b99020a6d45abd1c1330602d1822e06848607a8218dcfe4cc59db288d26a2e34 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# Settings.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the PMintingScript arm binds only the policy and never reads a datum, Settings.hs:419-421)
#   redeemer: none (the minting entry never reads the redeemer, Settings.hs:419-421)
# WIRE-DATUM: none @ Settings.hs:419-421
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ Settings.hs:419-421
#   row 1: Settings.hs:329-358
#   row 2: Settings.hs:360-380
#   row 3: Settings.hs:329-358
#   row 4: Settings.hs:329-358
#   row 5: Settings.hs:329-358
#   row 6: Settings.hs:329-358
#   row 7: Settings.hs:329-358
#   row 8: Settings.hs:389-396
#   row 9: Settings.hs:360-380
#   row 10: Settings.hs:360-380
#   row 11: Settings.hs:360-380
#   row 12: Settings.hs:412-418
#   row 13: Settings.hs:408-422
#!/usr/bin/env python3
"""Battery CU-165 SundaeSwap settings NFT (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original src/Settings/Contracts/Settings.hs @ e2153266.
The minting entry psettingsMintValidator (Settings.hs:382-402) accepts
iff exactly one settings token is minted at +1 under the own policy
(pmintsExactlyOneToken, Settings.hs:329-358), the boot UTxO is consumed
(spendsBootUtxo, Settings.hs:389-396) and some output pays to the
settings script carrying an inline datum (pfindSettingsOutput,
Settings.hs:360-380). The spending entry psettingsValidator
(Settings.hs:294-323) and every other purpose reject here.
denominators count honored rows only: acc=2/2 rej=11/11 disclosed=0 rows=13.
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
UNIT = "CU-165-plinth-plutarch-comparison-sundaeswap-nf"
TAG = "cu165"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

SUB = bytes([0x5E]) * 28
OTHER = bytes([0x0E]) * 28
SCRIPT = SUB
BOOT_TX = bytes.fromhex("B0" * 32)
BOOT_IDX = 3
NAME_SETTINGS = b"settings"
NAME_OTHER = b"other"
UNIT_RDMR = C.Constr(0, ())


def script_address(h=SCRIPT):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def out(val, datum):
    return C.Constr(0, (script_address(), val, datum, C.nothing()))


def txin(val, tx=BOOT_TX, idx=BOOT_IDX):
    return C.Constr(0, (C.tx_out_ref(tx, idx), out(val, C.Constr(0, ()))))


def settings_out(datum=None):
    inline = C.Constr(2, (C.i(1),)) if datum is None else datum
    return out(value(2_000_000), inline)


def value(lovelace, *assets):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in assets:
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks))))
    return C.Map(tuple(pairs))


def mint_of(*entries):
    pairs = {}
    for pol, name, qty in entries:
        pairs.setdefault(pol, []).append((C.b(name), C.i(qty)))
    return C.Map(tuple((C.b(p), C.Map(tuple(v))) for p, v in pairs.items()))


MINT_OK = mint_of((SUB, NAME_SETTINGS, 1))
BOOT_IN = [txin(value(1_000_000))]
OK_OUTS = [settings_out()]

HASH_DATUM_OUT = out(value(2_000_000),
                     C.Constr(1, (C.b(bytes(28)),)))
NO_DATUM_OUT = out(value(2_000_000), C.Constr(0, ()))


def mctx(inputs, outputs, mint, redeemer=UNIT_RDMR):
    info = C.tx_info(inputs=inputs, outputs=outputs, mint=mint)
    return C.script_context(info, redeemer, C.minting_script_info(SUB))


cases = [
    ("acc-mint-valid", mctx(BOOT_IN, OK_OUTS, MINT_OK), None, UNIT_RDMR, "accept", "accept"),  # Settings.hs:382-402 the one settings token is minted, the boot is spent and the settings output carries an inline datum
    ("acc-mint-extra-output", mctx(BOOT_IN, OK_OUTS + [NO_DATUM_OUT], MINT_OK), None, UNIT_RDMR, "accept", "accept"),  # Settings.hs:360-380 pfindSettingsOutput scans past foreign outputs
    ("rej-mint-qty-two", mctx(BOOT_IN, OK_OUTS, mint_of((SUB, NAME_SETTINGS, 2))), None, UNIT_RDMR, "reject", "reject"),  # Settings.hs:329-358 the token quantity must be exactly one
    ("rej-mint-wrong-name", mctx(BOOT_IN, OK_OUTS, mint_of((SUB, NAME_OTHER, 1))), None, UNIT_RDMR, "reject", "reject"),  # Settings.hs:329-358 the token name must be the settings name
    ("rej-mint-extra-policy", mctx(BOOT_IN, OK_OUTS, mint_of((SUB, NAME_SETTINGS, 1), (OTHER, NAME_OTHER, 1))), None, UNIT_RDMR, "reject", "reject"),  # Settings.hs:329-358 the mint map must hold exactly one entry
    ("rej-mint-burn", mctx(BOOT_IN, OK_OUTS, mint_of((SUB, NAME_SETTINGS, -1))), None, UNIT_RDMR, "reject", "reject"),  # Settings.hs:329-358 a burn is not a mint of one
    ("rej-mint-empty", mctx(BOOT_IN, OK_OUTS, C.empty_map()), None, UNIT_RDMR, "reject", "reject"),  # Settings.hs:329-358 an empty mint holds no settings token
    ("rej-boot-missing", mctx([txin(value(1_000_000), tx=bytes.fromhex("AA" * 32), idx=0)], OK_OUTS, MINT_OK), None, UNIT_RDMR, "reject", "reject"),  # Settings.hs:389-396 the boot UTxO is not consumed
    ("rej-no-settings-output", mctx(BOOT_IN, [NO_DATUM_OUT], MINT_OK), None, UNIT_RDMR, "reject", "reject"),  # Settings.hs:360-380 no output pays to the settings script
    ("rej-settings-output-datum-hash", mctx(BOOT_IN, [HASH_DATUM_OUT], MINT_OK), None, UNIT_RDMR, "reject", "reject"),  # Settings.hs:370-375 a hashed datum is not an inline datum
    ("rej-settings-output-no-datum", mctx(BOOT_IN, [NO_DATUM_OUT], MINT_OK), None, UNIT_RDMR, "reject", "reject"),  # Settings.hs:370-375 a datum-less output carries no datum
    ("rej-spending-no-datum", C.script_context(C.tx_info(inputs=BOOT_IN, outputs=OK_OUTS, mint=MINT_OK), UNIT_RDMR, C.spending_script_info(BOOT_TX, BOOT_IDX, None)), None, UNIT_RDMR, "reject", "reject"),  # Settings.hs:412-418 a spending invocation without a datum fails
    ("rej-rewarding-purpose", C.script_context(C.tx_info(inputs=BOOT_IN, outputs=OK_OUTS, mint=MINT_OK), UNIT_RDMR, C.rewarding_script_info()), None, UNIT_RDMR, "reject", "reject"),  # Settings.hs:408-422 only the spending and minting arms are dispatched
]

if __name__ == "__main__":
    # Script parameters ride in the approved --params JSON sidecar.
    import json as _json
    _sidecar = os.path.join(ART, "cu165.params.json")
    with open(_sidecar, "w") as _f:
        _json.dump({"BootTxId": BOOT_TX.hex(), "BootIdx": BOOT_IDX}, _f)
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
