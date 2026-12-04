#!/usr/bin/env python3
"""Generate and check the locked campaign's Plutus V3 ABI pin."""

from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import re
import sys


PIN = Path(
    "lode/language-family/locked-surface-migration-2026-09-14/"
    "plutus-v3-abi-pin.json"
)
LAYOUT = Path("src/common/plutus_v3.ml")
EVIDENCE = Path(
    "lode/critical-review/ox-d04-live-chain-conformance-2026-09-02/README.md"
)
LEDGER_REVISION = "6176e413b2be9880c23cedbdaa899f9752693b22"
PLUTUS_REVISION = "e5bec6ae0caa8de4c2d33d518ce2cfd4bdc34cbf"


def extract_constants(source: str) -> dict[str, int]:
    modules: list[str] = []
    constants: dict[str, int] = {}
    for raw_line in source.splitlines():
        line = raw_line.strip()
        module_match = re.match(r"module\s+([A-Za-z][A-Za-z0-9_]*)\s*=\s*struct\b", line)
        if module_match:
            modules.append(module_match.group(1))
            continue
        if re.match(r"end\b", line):
            if modules:
                modules.pop()
            continue
        value_match = re.match(r"let\s+([a-z][A-Za-z0-9_]*)\s*=\s*(-?[0-9]+)\b", line)
        if value_match and modules:
            constants[".".join([*modules, value_match.group(1)])] = int(
                value_match.group(2)
            )
    return constants


PINNED_CONSTANTS = {
    "ScriptContext.constr_tag": 0,
    "ScriptContext.txinfo_idx": 0,
    "ScriptContext.redeemer_idx": 1,
    "ScriptContext.script_info_idx": 2,
    "TxInfo.constr_tag": 0,
    "TxInfo.inputs": 0,
    "TxInfo.reference_inputs": 1,
    "TxInfo.outputs": 2,
    "TxInfo.fee": 3,
    "TxInfo.mint": 4,
    "TxInfo.tx_certs": 5,
    "TxInfo.wdrl": 6,
    "TxInfo.valid_range": 7,
    "TxInfo.signatories": 8,
    "TxInfo.redeemers": 9,
    "TxInfo.datums": 10,
    "TxInfo.tx_id": 11,
    "TxInfo.votes": 12,
    "TxInfo.proposal_procedures": 13,
    "TxInfo.current_treasury_amount": 14,
    "TxInfo.treasury_donation": 15,
    "ScriptInfo.minting_tag": 0,
    "ScriptInfo.spending_tag": 1,
    "ScriptInfo.rewarding_tag": 2,
    "ScriptInfo.certifying_tag": 3,
    "ScriptInfo.voting_tag": 4,
    "ScriptInfo.proposing_tag": 5,
    "ScriptInfo.Minting.currency_symbol_idx": 0,
    "ScriptInfo.Spending.tx_out_ref_idx": 0,
    "ScriptInfo.Spending.maybe_datum_idx": 1,
    "ScriptInfo.Rewarding.credential_idx": 0,
    "ScriptInfo.Certifying.index_idx": 0,
    "ScriptInfo.Certifying.certificate_idx": 1,
    "ScriptInfo.Voting.voter_idx": 0,
    "ScriptInfo.Proposing.index_idx": 0,
    "ScriptInfo.Proposing.procedure_idx": 1,
    "Interval.constr_tag": 0,
    "Interval.lower_bound_idx": 0,
    "Interval.upper_bound_idx": 1,
    "Interval.Bound.constr_tag": 0,
    "Interval.Bound.extended_idx": 0,
    "Interval.Bound.closure_idx": 1,
    "Interval.Extended.neg_inf_tag": 0,
    "Interval.Extended.finite_tag": 1,
    "Interval.Extended.pos_inf_tag": 2,
    "Interval.Extended.finite_value_idx": 0,
    "Maybe.just_tag": 0,
    "Maybe.nothing_tag": 1,
    "Maybe.just_value_idx": 0,
}


def validate_constants(
    document: dict[str, object], implementation: dict[str, int]
) -> list[str]:
    errors: list[str] = []
    pinned = document.get("layout_constants")
    if not isinstance(pinned, dict):
        return ["pin has no layout_constants object"]
    for name, expected in pinned.items():
        actual = implementation.get(str(name))
        if actual != expected:
            errors.append(f"{name}: pinned {expected}, implementation {actual}")
    return errors


def build_document(layout_bytes: bytes, evidence_bytes: bytes) -> dict[str, object]:
    return {
        "schema": "cabol.plutus-v3-abi-pin.v1",
        "revisions": {
            "data_representation": {
                "source": "IntersectMBO/plutus",
                "commit": PLUTUS_REVISION,
                "plutus_ledger_api_version": "1.69.0.0",
                "source_files": {
                    "plutus-ledger-api/src/PlutusLedgerApi/V3/Contexts.hs": "206fe185a66c79df8f095b350b4d23796220001a254ab687a9893ce21b301af4",
                    "plutus-ledger-api/src/PlutusLedgerApi/V3/Tx.hs": "e312e1cb5ab8e2b4bd48402235f2daf6e999d6c205a9a5c823f65fe954239313",
                    "plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs": "9e3da7bcb27794ea9ae0da12b3922b0ef0c31b3614298f4c812a20b4aab69b35",
                    "plutus-tx/src/PlutusTx/IsData/Instances.hs": "e29532877143a547b9614fc72ba18824f8abd1869cde22bfd4de250426c9e254",
                },
            },
            "ledger_to_context_derivation": {
                "source": "IntersectMBO/cardano-ledger",
                "commit": LEDGER_REVISION,
                "entry": "Conway toPlutusV3Args",
            },
        },
        "local_authority": {
            "layout": LAYOUT.as_posix(),
            "layout_sha256": hashlib.sha256(layout_bytes).hexdigest(),
            "official_derivation_evidence": EVIDENCE.as_posix(),
            "official_derivation_evidence_sha256": hashlib.sha256(
                evidence_bytes
            ).hexdigest(),
        },
        "layout_constants": PINNED_CONSTANTS,
        "fc01_boundary": {
            "argument": "one raw Plutus Data value",
            "script_context": "Constr 0 [TxInfo, Redeemer, ScriptInfo]",
            "tx_info": {
                "shape": "Constr 0 with exactly 16 fields",
                "validity_field": 7,
                "signatories_field": 8,
                "unused_fields": "opaque Data; position and outer presence still checked",
            },
            "redeemer": "opaque Data",
            "spending_script_info": "Constr 1 [TxOutRef, Maybe Datum]",
            "purpose_evidence": "the checked ScriptInfo constructor tag; no second purpose value",
            "tx_out_ref": {
                "shape": "Constr 0 [TxId, Integer]",
                "tx_id": "direct byte string of exactly 32 bytes",
                "index": "arbitrary-precision integer; the locked boundary declares no added host range",
            },
            "spending_datum": {
                "shape": "Maybe Datum",
                "just": "Constr 0 [Datum]",
                "nothing": "Constr 1 []",
                "meaning": "actual datum of the consumed output, whether inline or hash-resolved; never a datum hash",
            },
            "vesting_datum": "Constr 0 [28-byte PaymentKeyHash, arbitrary-precision Integer deadline]",
            "signatories": "Plutus list; validate every element as a 28-byte PaymentKeyHash before membership",
            "validity": {
                "shape": "Interval = Constr 0 [LowerBound, UpperBound]; Bound = Constr 0 [Extended, Bool]",
                "exact_arities": {
                    "Interval": 2,
                    "LowerBound": 2,
                    "UpperBound": 2,
                },
                "extended": {
                    "negative_infinity": "Constr 0 []",
                    "finite": "Constr 1 [Integer]",
                    "positive_infinity": "Constr 2 []",
                },
                "closure": {
                    "open": "False = Constr 0 []",
                    "closed": "True = Constr 1 []",
                },
                "validation": "validate both bounds, every constructor tag and exact arity, and both Closure values before projection",
                "finite_closed_lower": "t",
                "finite_open_lower": "t + 1 millisecond using arbitrary-precision arithmetic",
                "infinite_or_malformed_lower": "reject when the effective lower bound is required",
            },
            "success": "actual UPLC Unit constant",
            "failure": "terminal validator rejection unless the native frontend explicitly models logical failure or optional branching",
        },
        "known_stage1_mismatches": [
            "src/kernel/spending.ml and .mli name the Spending datum maybe_datum_hash",
            "src/common/ledger_v3.ml models TxOut with two fields although V3 TxOut has four",
            "host paths that narrow Plutus integers to OCaml int cannot implement this boundary",
            "current signer membership can return before it validates elements after a match",
            "current validity projection does not validate both complete interval bounds",
        ],
    }


def _encoded(document: dict[str, object]) -> bytes:
    return (json.dumps(document, indent=2, sort_keys=True) + "\n").encode("utf-8")


def expected_document(repo: Path) -> dict[str, object]:
    return build_document((repo / LAYOUT).read_bytes(), (repo / EVIDENCE).read_bytes())


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=Path.cwd())
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args(argv)
    repo = args.repo.resolve()
    document = expected_document(repo)
    target = repo / PIN
    if args.write:
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(_encoded(document))
        print(f"wrote Plutus V3 ABI pin at cardano-ledger {LEDGER_REVISION}")
        return 0
    if not target.is_file():
        print(f"missing Plutus V3 ABI pin: {PIN}", file=sys.stderr)
        return 1
    if target.read_bytes() != _encoded(document):
        print("Plutus V3 ABI pin drifted; regenerate it", file=sys.stderr)
        return 1
    implementation = extract_constants((repo / LAYOUT).read_text(encoding="utf-8"))
    errors = validate_constants(document, implementation)
    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1
    print(f"Plutus V3 ABI pin matches cardano-ledger {LEDGER_REVISION}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
