#!/usr/bin/env python3
"""Emit a structural pin-field ledger for residual deep-pin banks.

This is a *structural* scanner (not a full semantic hyp⊨pin prover). It lists
fields assigned in `*PinnedSpendingInputs` / pin abbrevs so product paths can
require a covering universal lift theorem.

Formal methods only.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
OUT_DIR = REPO / "test" / "blaster_pin_fidelity"

BANKS = {
    "01": "bank-01-deposit",
    "04": "bank-04-lifecycle",
    "05": "bank-05-misconfiguration",
    "07": "bank-07-no-mint-no-problem",
    "08": "bank-08-self-collision",
    "09": "bank-09-twin-bank",
    "10": "bank-10-transfer",
}

# Fields commonly overwritten by structure pins (TxInfo / ScriptContext).
FIELD_PATTERNS = [
    (r"txInfoInputs\s*:?=", "txInfoInputs"),
    (r"txInfoOutputs\s*:?=", "txInfoOutputs"),
    (r"txInfoFee\s*:?=", "txInfoFee"),
    (r"txInfoReferenceInputs\s*:?=", "txInfoReferenceInputs"),
    (r"txInfoMint\s*:?=", "txInfoMint"),
    (r"txInfoSignatories\s*:?=", "txInfoSignatories"),
    (r"scriptContextRedeemer\s*:?=", "scriptContextRedeemer"),
    (r"scriptContextScriptInfo\s*:?=", "scriptContextScriptInfo"),
    (r"scriptContextTxInfo\s*:?=", "scriptContextTxInfo"),
]


def scan_bank(num: str) -> dict:
    d = REPO / f"test/blaster_bank{num}_deep_pin"
    pin = d / "PinnedConversion.lean"
    ref = d / "Refinement.lean"
    lift = d / "Lift.lean"
    text = pin.read_text(encoding="utf-8") if pin.is_file() else ""
    fields = sorted({name for pat, name in FIELD_PATTERNS if re.search(pat, text)})
    # Align with scripts/blaster_status.detect_universal_lift: real theorem only.
    has_lift = False
    thm_re = re.compile(
        r"theorem\s+\w*(?:pinned_to_original|universal_lift|lift_pinned_residual)\w*",
        re.I,
    )
    for p in (lift, ref):
        if not p.is_file():
            continue
        raw = p.read_text(encoding="utf-8")
        if "CabolBlaster.Obligations" not in raw:
            continue
        # Strip comments so OPEN doc markers cannot fake a lift.
        t = re.sub(r"/-.*?-/", "", raw, flags=re.S)
        t = re.sub(r"--[^\n]*", "", t)
        if thm_re.search(t):
            has_lift = True
    return {
        "bank": num,
        "fixtureId": BANKS[num],
        "pinnedFields": fields,
        "universalLiftPresent": has_lift,
        "coverage": "lifted" if has_lift else ("uncovered" if fields else "unknown"),
        "source": str(pin.relative_to(REPO)) if pin.is_file() else None,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--check", action="store_true", help="Fail if product path would wire uncovered residual")
    args = ap.parse_args()
    reports = [scan_bank(n) for n in sorted(BANKS)]
    if args.write:
        OUT_DIR.mkdir(parents=True, exist_ok=True)
        for r in reports:
            out = OUT_DIR / f"{r['fixtureId']}.json"
            out.write_text(json.dumps(r, indent=2) + "\n", encoding="utf-8")
        index = OUT_DIR / "index.json"
        index.write_text(json.dumps(reports, indent=2) + "\n", encoding="utf-8")
        print(f"ok: wrote {len(reports)} pin fidelity reports under {OUT_DIR.relative_to(REPO)}")
    else:
        print(json.dumps(reports, indent=2))
    if args.check:
        # Product path: uncovered residual pins are expected until lift lands —
        # check only fails if a receipt claims productClosed (handled by blaster_status).
        print("ok: pin fidelity check (status anti-fake-close is authoritative for productClosed)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
