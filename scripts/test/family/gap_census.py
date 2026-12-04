#!/usr/bin/env python3
"""Gap-class census over the corpus campaign's LIMITATIONS.md records.

Durable replacement for the ad-hoc 2026-10-02 census that produced
`lode/language-family/corpus-translation-2026-09-17/GAP-ANALYSIS-2026-10-02.md`.
Classes overlap (one bullet can match several); counts are a frequency
signal, not a partition. Re-run at any HEAD to re-census the corpus.

Usage:
  python3 scripts/test/family/gap_census.py [--corpus-root DIR] [--json OUT]

Output: per-class hit counts (total and per language) to stdout, optional
JSON to --json. Exit 0 always (this is a measurement, not a gate).
"""

import argparse
import collections
import json
import re
import sys
from pathlib import Path

LANGS = ["cabol", "pascard", "adabasic", "karda", "cardalog"]

# Gap classes from GAP-ANALYSIS-2026-10-02.md §1, ranked by corpus impact.
# Patterns are case-insensitive regexes matched against whole bullets.
GAP_CLASSES = [
    ("value-multi-asset", [
        r"\bmulti[- ]asset\b", r"\bvalue\b.{0,40}\b(read|fold|sum|compare|access|paid|spent|mint|of output|quantity)",
        r"\basset\b.{0,30}\b(quantity|amount|presence|membership|enumerat)", r"\blovelace\b.{0,30}\b(amount|quantity|paid|spent|balance)",
        r"\breserves?\b.{0,40}\b(compar|read|check)", r"\bfees?\b.{0,40}\b(compar|read|check)", r"\b(token|value) (census|balance)s?\b"]),
    ("script-parameterization", [
        r"\bparameter(ized|s)?\b.{0,60}\b(no carrier|cannot|placeholder|relocat|disclosed|defer)", r"\bplaceholder\b.{0,40}\b(parameter|policy.?id|fee|hash)",
        r"\bTO_BE_FILLED\b", r"\bcontract parameters?\b"]),
    ("credential-identity-equality", [
        r"\bcredential\b", r"\bscript hash\b", r"\bown script\b", r"\bown identity\b", r"\bself identity\b",
        r"\bmy script\b", r"\bidentity\b.{0,40}\b(cannot|no |unsayable|inexpressible|placeholder)", r"\baddress equality\b", r"\brole.?token identity\b"]),
    ("output-datum-continuation", [
        r"\bown.?output\b", r"\boutput datum\b", r"\bnext.?state\b", r"\bcontinuation\b", r"\bdatum\b.{0,40}\b(output|next|continuation)"]),
    ("state-threading", [
        r"\bstate (machine|threading|transition)s?\b", r"\bthread(ed|ing)\b.{0,30}\bstate\b", r"\bescrow ladder\b", r"\bvesting continuation\b", r"\border book\b"]),
    ("arithmetic-beyond-addsub", [
        r"\b(mul|mult|multiplication|division|divide|modulo|mod|floor|percent|percentage|rounding)\b.{0,40}\b(no |cannot|inexpressible|absent|unsupported|gap)",
        r"\barithmetic\b.{0,50}\b(beyond|only \+|only add|absent|no )", r"\boperators? beyond\b"]),
    ("redeemer-payload-binding", [
        r"\bredeemer\b.{0,60}\b(payload|field|bind|index|indices|amount|choice|fields)", r"\bmulti-field redeemers?\b", r"\btag-level (dispatch|only)\b"]),
    ("loops-recursion", [
        r"\b(loop|recursion|recursive|iterate|iteration)\b.{0,40}\b(no |cannot|inexpressible|absent|gap|unsupported)", r"\bno loop\b"]),
    ("withdrawals-rewarding", [
        r"\bwithdrawal|withdrawals\b", r"\breward(ing|s)\b", r"\bstaking\b.{0,40}\b(view|purpose|reward)"]),
    ("validity-upper-bound", [
        r"\bvalidity\b.{0,30}\b(upper|before|end|to\b)", r"\bvalid_before\b", r"\bupper bound\b.{0,30}\b(validity|time)", r"\btime.?range\b.{0,30}\bupper"]),
    ("crypto-beyond-sha-ed25519", [
        r"\b(sha3|keccak|blake2b|ripemd|verify_?ed25519|verify_?secp|verify_?ecdsa|verify_?schnorr|kleptographic|vrf|kes)\b.{0,50}\b(no |cannot|absent|inexpressible)",
        r"\bcrypto(graphic)? primitives?\b.{0,50}\b(beyond|no |absent)", r"\bbls12\b.{0,40}\b(no |cannot|absent)", r"\bhash(eq)?\b.{0,40}\b(beyond|no |absent)"]),
    ("list-traversal", [
        r"\blist\b.{0,40}\b(traversal|traverse|walk|scan|search|length|index)", r"\bnth\b", r"\blist\.at\b", r"\bfold over\b.{0,20}\blist\b"]),
    ("mint-field-views", [
        r"\bmint(ed)?\b.{0,40}\b(field|view|value|asset|quantity)", r"\bmint value\b", r"\bmint-field\b", r"\bminting context\b.{0,30}\b(view|field)"]),
    ("map-operations", [
        r"\bmap\b.{0,40}\b(operations?|fold|size|keys?|lookup|insert|member)", r"\bmap fold\b", r"\bdict(ionary)?\b.{0,40}\b(order|subscript|keyerror|iteration)"]),
    ("datum-schema-products", [
        r"\bDatumV1\b.{0,60}\b(not resolvable|named stand|provision)", r"\bdatum schema\b.{0,50}\b(product|provision|not resolvable|resolvable)",
        r"\bschema modules?\b.{0,40}\b(not resolvable|named stand|provision)", r"\bnot resolvable products?\b"]),
    ("role-token-multisig-auth", [
        r"\brole.?token\b.{0,50}\b(authoriz|membership|check|census)", r"\bm(of|/)-n\b", r"\bmultisig\b.{0,40}\b(threshold|authoriz)", r"\bn-of-m\b"]),
    ("strict-upper-infinite-fences", [
        r"\b(strict|one-tick|single-tick)\b.{0,40}\b(fence|bound|corner|tick)", r"\binfinite\b.{0,40}\b(bound|fence|validity)", r"\bfail-open\b.{0,40}\btick\b", r"\bnon-finite\b"]),
    ("reference-input-access", [
        r"\breference input", r"\breference-input\b", r"\binline datum\b.{0,40}\b(reference|input)"]),
    ("higher-order-callbacks", [
        r"\bhigher-order\b", r"\bcallbacks?\b.{0,40}\b(no |cannot|absent)", r"\binterpreter datum\b"]),
    ("positional-io-access", [
        r"\bpositional\b.{0,30}\b(input|output|access|index)", r"\bnth input\b", r"\binput index\b", r"\boutput index\b", r"\bi/o\b.{0,30}\b(access|positional)"]),
    ("bytestring-ops", [
        r"\bbytestring\b.{0,40}\b(operations?|slice|concat|substr|take|drop|index)", r"\bslicing\b.{0,30}\bbytes\b", r"\bbytes\b.{0,30}\b(concat|slice|substr)"]),
    ("non-spending-purposes", [
        r"\bnon-spending\b", r"\b(minting|certifying|rewarding|voting|proposing)\b.{0,50}\b(purpose|boundary|context|no |cannot|absent|inexpressible)",
        r"\bpurpose gap\b"]),
]

BULLET_RE = re.compile(r"^(?:-\s+|\d+\.\s+)")


def bullets_by_language(limitations_path):
    """Yield (language, bullet_text) for every list bullet in a LIMITATIONS.md."""
    lang = None
    for line in limitations_path.read_text(encoding="utf-8", errors="replace").splitlines():
        stripped = line.strip()
        m = re.match(r"^##\s+(\S+)", line)
        if m:
            name = m.group(1).lower()
            # Sub-headings (e.g. "## Expressibility gaps") keep the current
            # language; only a real language section switches it.
            if name in LANGS:
                lang = name
            continue
        if lang and BULLET_RE.match(stripped):
            yield lang, stripped


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    default_root = Path(__file__).resolve().parents[3] / "examples" / "corpus-idiomatic" / "cardano-2026-08-29"
    ap.add_argument("--corpus-root", type=Path, default=default_root)
    ap.add_argument("--json", type=Path, default=None, help="optional JSON output path")
    args = ap.parse_args()

    total_bullets = 0
    per_class = collections.OrderedDict((name, collections.Counter()) for name, _ in GAP_CLASSES)
    per_lang_bullets = collections.Counter()
    units = sorted(args.corpus_root.glob("CU-*/LIMITATIONS.md"))
    if not units:
        print(f"no LIMITATIONS.md under {args.corpus_root}", file=sys.stderr)
        sys.exit(2)
    for unit in units:
        for lang, bullet in bullets_by_language(unit):
            total_bullets += 1
            per_lang_bullets[lang] += 1
            for name, patterns in GAP_CLASSES:
                if any(re.search(p, bullet, re.IGNORECASE) for p in patterns):
                    per_class[name][lang] += 1
                    per_class[name]["TOTAL"] += 1

    w = max(len(name) for name in per_class)
    print(f"units: {len(units)}  bullets: {total_bullets}  (per language: {dict(per_lang_bullets)})")
    print(f"{'class'.ljust(w)}  total  " + "  ".join(l[:4] for l in LANGS))
    for name, counts in per_class.items():
        print(f"{name.ljust(w)}  {counts['TOTAL']:>5}  " + "  ".join(f"{counts[l]:>4}" for l in LANGS))

    if args.json:
        payload = {
            "units": len(units),
            "total_bullets": total_bullets,
            "bullets_per_language": dict(per_lang_bullets),
            "classes": {name: dict(counts) for name, counts in per_class.items()},
        }
        args.json.parent.mkdir(parents=True, exist_ok=True)
        args.json.write_text(json.dumps(payload, indent=2) + "\n")


if __name__ == "__main__":
    main()
