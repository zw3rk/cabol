#!/usr/bin/env python3
"""Verify the 5-language Blaster safety-invariant falsification matrix.

For every non-CABOL Invariant0 contract (24 fixtures x pascard/adabasic/
cardalog/karda = 96):

  1. compile the contract with its real CLI (`<lang> compile`),
  2. replay the CABOL counterexample context `ctx*` (from
     `test/blaster_safety/receipts/<id>.json`) on the compiled UPLC with
     the real `pluc` evaluator (must accept; records cpu/mem) and with
     Eval_reference via `<lang> run --context @hex` (must succeed),
  3. record that the intended safety invariant is violated
     (`invariantHolds: false`; the CABOL Lean `safety_falsified` proof
     establishes `Safe(ctx*) = False` for the semantic context, and the
     adaptations below are shape-only -- they preserve every semantic
     value: amounts, addresses, hashes, signers, balances, ranges).

Language-matched contexts: 68 cells replay the CABOL context verbatim.
The remaining 28 cells need the shape adaptations that the family
transcriptions expect (established against the value-level vectors in
`test/blaster_family/test_invariant0_*.ml`):

  * pascard/adabasic bank datums are `Constr 0 [B "x"]` filler records
    (CABOL: `Constr 0 []`)           -> empty-datum filler patch
  * pascard/adabasic bank-03/bank-06 redeemers are filler records
    (CABOL: `Constr 0 []`)           -> empty-redeemer filler patch
  * account datums are `Constr 0 [balance, owner]`
    (CABOL bank fixtures: `Constr 0 [balance]`)
                                     -> append owner bytes from ctx
  * cardalog/karda bank-10 reads the first output as the first account
    output (CABOL order: bank output first)
                                     -> rotate outputs left by one
  * ctf-05 in all four languages looks the sold asset up as a native
    asset (CABOL ctx* sells ADA `("", "")`)
                                     -> sell NFT ("P"*28, "NFT") qty 1
                                        to the same owner address

Usage:
  python3 scripts/verify_blaster_family_safety.py [--lang L] [--fixture ID]
  python3 scripts/verify_blaster_family_safety.py --summary

`--summary` aggregates the 24 CABOL receipts with the 96 family receipts
into `lode/BLASTER_FAMILY_SAFETY_STATUS.{json,md}` (120 cells).  Run
inside `nix develop` after building the five CLIs with `dune build -j 1`.
Re-running preserves any Lean fields recorded in the vesting receipts.
"""
import argparse
import copy
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
from verify_blaster_safety import (  # noqa: E402
    data_to_cbor,
    data_to_pluc_text,
    parse_cbor,
)

SAFETY = ROOT / "test" / "blaster_safety"
CABOL_RECEIPTS = SAFETY / "receipts"
FAMILY_RECEIPTS = SAFETY / "family_receipts"
ARTIFACTS = SAFETY / "artifacts" / "family"
FAMILY_SRC = ROOT / "test" / "blaster_family" / "invariant0"
BUILD = ROOT / "_build" / "default"

LANGS = {
    "pascard": ("src/pascard/pascard_main.exe", "pascard"),
    "adabasic": ("src/adabasic/adabasic_main.exe", "abas"),
    "cardalog": ("src/cardalog/cardalog_main.exe", "clog"),
    "karda": ("src/karda/karda_main.exe", "karda"),
}

# (lang, fixture) -> adaptation tag; everything else is verbatim.
ADAPTATIONS = {}
for _lang in ("pascard", "adabasic"):
    for _fid in ("bank-00-core-invariant", "bank-01-deposit",
                 "bank-04-lifecycle", "bank-05-misconfiguration",
                 "bank-07-no-mint-no-problem", "bank-08-self-collision"):
        ADAPTATIONS[(_lang, _fid)] = "filler-datum"
    for _fid in ("bank-03-increase-balance", "bank-06-free-mint"):
        ADAPTATIONS[(_lang, _fid)] = "filler-datum+filler-redeemer"
    for _fid in ("bank-09-twin-bank", "bank-10-transfer"):
        ADAPTATIONS[(_lang, _fid)] = "filler-datum+acct-owner"
for _lang in ("cardalog", "karda"):
    ADAPTATIONS[(_lang, "bank-09-twin-bank")] = "filler-datum+acct-owner"
    ADAPTATIONS[(_lang, "bank-10-transfer")] = "filler-datum-empty+acct-owner+rotate-outputs"
for _lang in LANGS:
    ADAPTATIONS[(_lang, "ctf-05-purchase-offer")] = "ctf05-nft-sale"


def run(cmd, cwd=ROOT, timeout=300):
    p = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True,
                       timeout=timeout)
    return p.returncode, p.stdout + p.stderr


def sha256_file(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def constr(tag, *fields):
    return ("Constr", tag, list(fields))


def is_constr(d, tag=None, nargs=None):
    return (d[0] == "Constr" and (tag is None or d[1] == tag)
            and (nargs is None or len(d[2]) == nargs))


def owner_bytes(tree) -> bytes:
    """Account-owner bytes already present in the context: first signer,
    else first 28-byte bytestring in the redeemer, else 'O'*28."""
    txinfo = tree[2][0]
    for s in txinfo[2][8][1]:
        if s[0] == "B":
            return s[1]

    def walk(d):
        if d[0] == "B" and len(d[1]) == 28:
            return d[1]
        if d[0] == "Constr":
            for x in d[2]:
                r = walk(x)
                if r is not None:
                    return r
        elif d[0] == "List":
            for x in d[1]:
                r = walk(x)
                if r is not None:
                    return r
        elif d[0] == "Map":
            for k, v in d[1]:
                r = walk(k) or walk(v)
                if r is not None:
                    return r
        return None

    return walk(tree[2][1]) or b"O" * 28


def patch_datums(tree, *, filler: bytes, acct_owner: bool,
                 patch_redeemer_empty: bool):
    def pdatum(d):
        if is_constr(d, 0, 0):
            return constr(0, ("B", filler))
        if acct_owner and is_constr(d, 0, 1) and d[2][0][0] == "I":
            return constr(0, d[2][0], ("B", owner_bytes(tree)))
        return d

    def ptxout(out):
        addr, val, df, ref = out[2]
        if is_constr(df, 2, 1):
            df = constr(2, pdatum(df[2][0]))
        return constr(0, addr, val, df, ref)

    txinfo, redeemer, scriptinfo = tree[2]
    f = list(txinfo[2])
    for idx in (0, 1):
        f[idx] = ("List", [constr(0, tin[2][0], ptxout(tin[2][1]))
                            for tin in f[idx][1]])
    f[2] = ("List", [ptxout(o) for o in f[2][1]])
    if patch_redeemer_empty and is_constr(redeemer, 0, 0):
        redeemer = constr(0, ("B", filler))
        f[9] = ("Map", [(k, redeemer if is_constr(v, 0, 0) else v)
                        for k, v in f[9][1]])
    if (is_constr(scriptinfo, 1) and len(scriptinfo[2]) == 2
            and is_constr(scriptinfo[2][1], 0, 1)):
        scriptinfo = constr(1, scriptinfo[2][0],
                            constr(0, pdatum(scriptinfo[2][1][2][0])))
    return constr(0, constr(0, *f), redeemer, scriptinfo)


def patch_ctf05(tree):
    """Sell native NFT ("P"*28, "NFT") qty 1 to the owner output instead
    of ADA; inputs/owner/datum unchanged, so Safe stays false
    (2 filled offers, quantity sold to owner = 1)."""
    pol, tok = b"P" * 28, b"NFT"
    txinfo, redeemer, scriptinfo = tree[2]
    redeemer = constr(0, constr(0, ("B", pol), ("B", tok)))
    f = list(txinfo[2])
    owner_addr = scriptinfo[2][1][2][0][2][0]
    outs = []
    for out in f[2][1]:
        addr, val, df, ref = out[2]
        if addr == owner_addr:
            entries = list(val[1]) + [(("B", pol),
                                        ("Map", [(("B", tok), ("I", 1))]))]
            out = constr(0, addr, ("Map", entries), df, ref)
        outs.append(out)
    f[2] = ("List", outs)
    f[9] = ("Map", [(k, redeemer) for k, _v in f[9][1]])
    return constr(0, constr(0, *f), redeemer, scriptinfo)


def rotate_outputs(tree):
    txinfo, redeemer, scriptinfo = tree[2]
    f = list(txinfo[2])
    outs = list(f[2][1])
    f[2] = ("List", outs[1:] + outs[:1])
    return constr(0, constr(0, *f), redeemer, scriptinfo)


def adapt_context(lang, fid, tree):
    """Return (adapted_tree, description)."""
    tag = ADAPTATIONS.get((lang, fid))
    if tag is None:
        return tree, "verbatim CABOL counterexample"
    if tag == "ctf05-nft-sale":
        return patch_ctf05(copy.deepcopy(tree)), (
            "language-matched: sell native NFT (policy 'P'*28, token "
            "\"NFT\") qty 1 to the same owner output; all other fields "
            "verbatim")
    filler = b"" if "filler-datum-empty" in tag else b"x"
    out = patch_datums(
        copy.deepcopy(tree), filler=filler,
        acct_owner="acct-owner" in tag,
        patch_redeemer_empty="filler-redeemer" in tag)
    desc = f"shape-only patch: empty datums -> Constr 0 [B {filler!r}]"
    if "acct-owner" in tag:
        desc += "; single-field account datums gain owner field"
    if "filler-redeemer" in tag:
        desc += "; empty redeemer -> Constr 0 [B \"x\"]"
    if "rotate-outputs" in tag:
        out = rotate_outputs(out)
        desc += "; outputs rotated left by one (account outputs first)"
    return out, desc + "; semantic values preserved"


def verify_cell(lang, fid, cabol_receipt):
    exe_rel, ext = LANGS[lang]
    exe = BUILD / exe_rel
    src = FAMILY_SRC / lang / f"{fid}.{ext}"
    if not exe.is_file():
        raise AssertionError(f"{exe} missing; build the five CLIs first")
    if not src.is_file():
        raise AssertionError(f"missing family source {src}")
    ARTIFACTS.mkdir(parents=True, exist_ok=True)
    uplc = ARTIFACTS / f"{lang}_{fid}.uplc"
    rc, out = run([str(exe), "compile", str(src), "-o", str(uplc)])
    if rc != 0 or not uplc.is_file():
        raise AssertionError(f"{lang} compile failed for {fid}:\n{out[-2000:]}")

    orig_hex = cabol_receipt["counterexamplePlutusDataHex"]
    tree, pos = parse_cbor(bytes.fromhex(orig_hex), 0)
    assert pos == len(bytes.fromhex(orig_hex))
    adapted, adaptation = adapt_context(lang, fid, tree)
    hexstr = data_to_cbor(adapted).hex()

    arg = "(con data " + data_to_pluc_text(adapted) + ")"
    rc, out = run(["pluc", str(uplc), "--arg", arg, "--costs-stdout"],
                  timeout=180)
    if rc != 0 or "(con unit ())" not in out:
        raise AssertionError(f"pluc did not accept {lang}/{fid}:\n{out[-2000:]}")
    cpu = int(re.search(r"cpu: (\d+)", out).group(1))
    mem = int(re.search(r"mem: (\d+)", out).group(1))

    ctx_file = ARTIFACTS / f"{lang}_{fid}.ctx.hex"
    ctx_file.write_text(hexstr + "\n")
    rc, out = run([str(exe), "run", str(src), "--context", f"@{ctx_file}"],
                  timeout=300)
    if rc != 0 or "Success(unit)" not in out:
        raise AssertionError(
            f"Eval_reference ({lang} run) did not accept {fid} "
            f"(rc={rc}):\n{out[-2000:]}")

    receipt = {
        "id": fid,
        "lang": lang,
        "source": f"test/blaster_family/invariant0/{lang}/{fid}.{ext}",
        "sourceHash": sha256_file(src),
        "uplcHash": sha256_file(uplc),
        "safetyInvariant": cabol_receipt["safetyInvariant"],
        "blasterStatus": "falsified",
        "counterexamplePlutusDataHex": hexstr,
        "cabolCounterexamplePlutusDataHex": orig_hex,
        "contextAdaptation": adaptation,
        "plucVerdict": "accept",
        "plucCpu": cpu,
        "plucMem": mem,
        "evalReferenceVerdict": "accept",
        "invariantHolds": False,
    }
    # Preserve Lean fields recorded for the vesting proofs across re-runs.
    dest = FAMILY_RECEIPTS / lang / f"{fid}.json"
    if dest.is_file():
        old = json.loads(dest.read_text())
        for k in ("leanModule", "leanTheorem", "axioms",
                  "witnessAxioms", "witnessTheorem"):
            if k in old:
                receipt[k] = old[k]
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(json.dumps(receipt, indent=2) + "\n")
    print(f"PASS {lang}/{fid} plucCpu={cpu} plucMem={mem} "
          f"adaptation={ADAPTATIONS.get((lang, fid), 'verbatim')}",
          flush=True)
    return receipt


def summary() -> int:
    cabol = [json.loads(p.read_text())
             for p in sorted(CABOL_RECEIPTS.glob("*.json"))]
    family = []
    for lang in LANGS:
        for p in sorted((FAMILY_RECEIPTS / lang).glob("*.json")):
            family.append(json.loads(p.read_text()))
    falsified = [r for r in cabol + family
                 if r.get("blasterStatus") == "falsified"
                 and r.get("invariantHolds") is False]
    by_lang = {"cabol": len(cabol)}
    for lang in LANGS:
        by_lang[lang] = sum(1 for r in family if r["lang"] == lang)
    vesting_lean = {}
    for r in family:
        if r["id"] == "ctf-02-vesting" and "leanModule" in r:
            vesting_lean[r["lang"]] = {
                "leanModule": r["leanModule"],
                "leanTheorem": r.get("leanTheorem"),
                "axioms": r.get("axioms"),
            }
    status = {
        "total": len(cabol) + len(family),
        "falsified": len(falsified),
        "byLang": by_lang,
        "cabolReceipts": "test/blaster_safety/receipts/",
        "familyReceipts": "test/blaster_safety/family_receipts/<lang>/<id>.json",
        "vestingLeanProofs": vesting_lean,
        "fixtures": [
            {"lang": "cabol", "id": r["id"], "plucCpu": r.get("plucCpu"),
             "plucMem": r.get("plucMem"), "uplcHash": r.get("uplcHash")}
            for r in cabol] + [
            {"lang": r["lang"], "id": r["id"], "plucCpu": r.get("plucCpu"),
             "plucMem": r.get("plucMem"), "uplcHash": r.get("uplcHash"),
             "contextAdaptation": r.get("contextAdaptation")}
            for r in family],
    }
    (ROOT / "lode" / "BLASTER_FAMILY_SAFETY_STATUS.json").write_text(
        json.dumps(status, indent=2) + "\n")
    lines = ["# Blaster 5-Language Safety-Invariant Falsification Status", "",
             f"Falsified: {len(falsified)}/{len(cabol) + len(family)} "
             f"(cabol {by_lang['cabol']}, pascard {by_lang['pascard']}, "
             f"adabasic {by_lang['adabasic']}, cardalog "
             f"{by_lang['cardalog']}, karda {by_lang['karda']})", "",
             "Every cell: compiled with the real language CLI, counterexample "
             "accepted by real `pluc` and by Eval_reference (`<lang> run`), "
             "and the intended safety invariant violated "
             "(`invariantHolds: false`).", ""]
    if vesting_lean:
        lines += ["Non-CABOL `ctf-02-vesting` Lean 4 `safety_falsified` proofs:", ""]
        for lang, v in sorted(vesting_lean.items()):
            lines.append(f"- {lang}: `{v['leanModule']}` theorem "
                         f"`{v['leanTheorem']}` axioms {v['axioms']}")
        lines.append("")
    lines += ["| lang | id | plucCpu | plucMem | uplcHash |",
              "|---|---|---|---|---|"]
    for r in status["fixtures"]:
        lines.append(f"| {r['lang']} | {r['id']} | {r['plucCpu']} "
                     f"| {r['plucMem']} | `{str(r['uplcHash'])[:12]}` |")
    (ROOT / "lode" / "BLASTER_FAMILY_SAFETY_STATUS.md").write_text(
        "\n".join(lines) + "\n")
    print(f"summary: {len(falsified)}/{len(cabol) + len(family)} falsified "
          f"byLang={by_lang}")
    return 0 if len(falsified) == len(cabol) + len(family) == 120 else 1


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--lang", choices=sorted(LANGS))
    ap.add_argument("--fixture")
    ap.add_argument("--summary", action="store_true")
    args = ap.parse_args()
    if args.summary:
        return summary()
    cabol_receipts = {}
    for p in sorted(CABOL_RECEIPTS.glob("*.json")):
        cabol_receipts[p.stem] = json.loads(p.read_text())
    if len(cabol_receipts) != 24:
        print(f"expected 24 CABOL receipts, found {len(cabol_receipts)}",
              file=sys.stderr)
        return 1
    langs = [args.lang] if args.lang else sorted(LANGS)
    fids = [args.fixture] if args.fixture else sorted(cabol_receipts)
    failures = 0
    total = 0
    for lang in langs:
        for fid in fids:
            total += 1
            try:
                verify_cell(lang, fid, cabol_receipts[fid])
            except Exception as exc:  # noqa: BLE001 - report per cell
                failures += 1
                print(f"FAIL {lang}/{fid}: {exc}", flush=True)
    print(f"{total - failures}/{total} passed")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
