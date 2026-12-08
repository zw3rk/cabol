# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-083-withdraw-zero-stake-validator):
#   unit: CU-083-withdraw-zero-stake-validator
#   original: Anastasia-Labs/aiken-design-patterns @ dab059406035ed30a9464211822b1e5520d21cfc : lib/aiken-design-patterns/stake-validator.ak
#   fetched blob sha: fdc4a1e0a829da86988922143fe231966520454b (origin: github; bytes fetched at the pinned commit)
#   source sha256: 964a8ce3a73e457fc600700a835ca71cbb02d2292e9f62a5354987a70f352b1a (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite): the library function takes
# withdraw_script_hash: ScriptHash (stake-validator.ak:70). The battery
# instantiates a spending validator over validate_withdraw_minimal with
# WITHDRAW_HASH = 0x83*28; `:- param(withdraw_script_hash, bytes)` is bound
# from the sidecar (SUB-PARAM-1; deployment configuration, never a source
# literal) (CU-083-withdraw-zero-stake-validator.params.json, sha256 bound by
# the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3 sweep pass 2:
# tx_withdrawal positional lookup, Script credential decode).
# WIRE SHAPE (verified row-by-row against the fetched original stake-validator.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: the helper takes no datum; the consumer's spent datum is unread @ stake-validator.ak:69-77;
#   redeemer: withdrawal_index: Int @ stake-validator.ak:72 (the consumer's spend
#   redeemer, a bare integer; one malformed row feeds a constructor instead)
# WIRE-DATUM: Constr(tags=0;arity=0) @ stake-validator.ak:69-77 | none @ stake-validator.ak:69-77
# WIRE-REDEEMER: int @ stake-validator.ak:72 | Constr(tags=0;arity=0) (malformed non-integer index) @ stake-validator.ak:72
#   row 1: stake-validator.ak:74-76 (the only withdrawal is Script(hash) at index 0, zero amount: both ACCEPT)
#   row 2: stake-validator.ak:74-76 (a non-zero withdrawal amount does not matter: both ACCEPT)
#   row 3: stake-validator.ak:74 (the index selects the second withdrawal: both ACCEPT)
#   row 4: stake-validator.ak:74 (further withdrawals after the selected one: both ACCEPT)
#   row 5: stake-validator.ak:69-77 (the spent datum is not read: both ACCEPT)
#   row 6: stake-validator.ak:76 (the index selects another script's withdrawal even though ours is present: both REJECT)
#   row 7: stake-validator.ak:74 (the index is beyond the withdrawals: both REJECT)
#   row 8: stake-validator.ak:74 (a negative index selects nothing: both REJECT)
#   row 9: stake-validator.ak:74 (no withdrawals at all: both REJECT)
#   row 10: stake-validator.ak:76 (a key credential with the same hash is not Script(hash): both REJECT)
#   row 11: stake-validator.ak:72 (the redeemer is a constructor, not an integer index: both REJECT)
#   row 12: stake-validator.ak:27-33 (a minting purpose is not a spending consumer: both REJECT)
#   row 13: stake-validator.ak:27-33 (the staking script's own rewarding purpose is not the spending consumer: both REJECT)
#!/usr/bin/env python3
"""Battery CU-083 stake-validator (PARTIAL: validate_withdraw_minimal exact).

Oracle: pinned lib/aiken-design-patterns/stake-validator.ak @ dab05940,
validate_withdraw_minimal(withdraw_script_hash, withdrawals,
withdrawal_index) (:69-77): withdrawals[withdrawal_index] must exist and
carry the credential Script(withdraw_script_hash). The other two exports
(validate_withdraw :27-39, validate_withdraw_with_amount :44-64) read the
positional redeemers list and a callback and are not instantiated.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-083-withdraw-zero-stake-validator"
TAG = "cu083"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

H = bytes.fromhex("83" * 28)
OTHER = bytes.fromhex("84" * 28)
TXID = bytes.fromhex("ab" * 32)
R0 = C.Constr(0, ())


def script(h):
    return C.Constr(1, (C.b(h),))


def key(h):
    return C.Constr(0, (C.b(h),))


def withdrawals(*entries):
    return C.Map(tuple((cred, C.i(amt)) for cred, amt in entries))


def ctx(wds, red, datum=None):
    info = C.tx_info(withdrawals=wds, tx_id=bytes.fromhex("ee" * 32))
    return C.script_context(info, red, C.spending_script_info(TXID, 0, datum))


rows = []


def R(cite, desc, name, data, dt, rd, v):
    rows.append((cite, desc, name, data, dt, rd, v))


I = C.i
R("stake-validator.ak:74-76", "the only withdrawal is Script(hash) at index 0, zero amount: both ACCEPT",
  "single withdrawal", ctx(withdrawals((script(H), 0)), I(0)), None, I(0), "accept")
R("stake-validator.ak:74-76", "a non-zero withdrawal amount does not matter: both ACCEPT",
  "amount ignored", ctx(withdrawals((script(H), 7_000_000)), I(0)), None, I(0), "accept")
R("stake-validator.ak:74", "the index selects the second withdrawal: both ACCEPT",
  "second withdrawal", ctx(withdrawals((script(OTHER), 0), (script(H), 0)), I(1)), None, I(1), "accept")
R("stake-validator.ak:74", "further withdrawals after the selected one: both ACCEPT",
  "trailing withdrawals", ctx(withdrawals((script(H), 0), (script(OTHER), 5), (key(OTHER), 1)), I(0)), None, I(0), "accept")
R("stake-validator.ak:69-77", "the spent datum is not read: both ACCEPT",
  "datum ignored", ctx(withdrawals((script(H), 0)), I(0), datum=R0), R0, I(0), "accept")
R("stake-validator.ak:76", "the index selects another script's withdrawal even though ours is present: both REJECT",
  "index selects other", ctx(withdrawals((script(OTHER), 0), (script(H), 0)), I(0)), None, I(0), "reject")
R("stake-validator.ak:74", "the index is beyond the withdrawals: both REJECT",
  "index out of range", ctx(withdrawals((script(H), 0)), I(5)), None, I(5), "reject")
R("stake-validator.ak:74", "a negative index selects nothing: both REJECT",
  "negative index", ctx(withdrawals((script(H), 0)), I(-1)), None, I(-1), "reject")
R("stake-validator.ak:74", "no withdrawals at all: both REJECT",
  "no withdrawals", ctx(C.Map(()), I(0)), None, I(0), "reject")
R("stake-validator.ak:76", "a key credential with the same hash is not Script(hash): both REJECT",
  "key credential", ctx(withdrawals((key(H), 0)), I(0)), None, I(0), "reject")
R("stake-validator.ak:72", "the redeemer is a constructor, not an integer index: both REJECT",
  "redeemer not int", ctx(withdrawals((script(H), 0)), R0), None, R0, "reject")
R("stake-validator.ak:27-33", "a minting purpose is not a spending consumer: both REJECT",
  "minting purpose", C.script_context(C.tx_info(withdrawals=withdrawals((script(H), 0)), tx_id=TXID), I(0), C.minting_script_info(H)), None, I(0), "reject")
R("stake-validator.ak:27-33", "the staking script's own rewarding purpose is not the spending consumer: both REJECT",
  "rewarding purpose", C.script_context(C.tx_info(withdrawals=withdrawals((script(H), 0)), tx_id=TXID), I(0), C.rewarding_script_info(H)), None, I(0), "reject")

cases = [(n, d, dt, rd, v, v) for (_c, _d, n, d, dt, rd, v) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
