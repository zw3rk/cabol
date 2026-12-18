#!/usr/bin/env python3
"""Wave 2 verification for repaired Invariant0 contracts.

For every repaired contract in test/blaster_safety/fixed/:
  * compile the fixed CABOL with the local cabol.exe;
  * build its Lean `safety_holds` module and check `#print axioms`
    depends only on {propext, Classical.choice, Quot.sound};
  * evaluate the exact defective counterexample ctx* from
    test/blaster_safety/receipts/<id>.json on real pluc and on
    cabol.exe Eval_reference -- both must REJECT;
  * evaluate a legitimate control transaction (the exploit ctx with
    only the defect repaired) on both evaluators -- both must ACCEPT.

Honesty boundary: each Lean `safety_holds` proves
`forall ctx, Canonical ctx -> AcceptsFixed ctx -> Safe ctx` where
`AcceptsFixed` is a specification-level mirror of the fixed CABOL
checks (named `acceptsScope` in every receipt), NOT a compiled-UPLC
CEK statement. The compiled-UPLC binding is the pluc/Eval_reference
replay here. Run inside nix develop after dune build -j 1 src/cabol.exe.
"""
import copy
import hashlib
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
from verify_blaster_safety import parse_cbor, data_to_cbor, data_to_pluc_text

SAFETY = ROOT / "test/blaster_safety"
FIXED = SAFETY / "fixed"
RECEIPTS = SAFETY / "fixed_receipts"
CABOL = ROOT / "_build/default/src/cabol.exe"
ALLOWED_AXIOMS = {"propext", "Classical.choice", "Quot.sound"}
ACCEPTS_SCOPE = (
    "specification-level mirror of the fixed CABOL checks "
    "(AcceptsFixed over ScriptContext decoders); NOT compiled-UPLC CEK. "
    "Compiled-contract binding is the pluc/Eval_reference replay in this script."
)


def run(cmd, cwd=None, timeout=300):
    return subprocess.run(cmd, cwd=cwd or ROOT, text=True, capture_output=True, timeout=timeout)


def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def txinfo(tree):
    return tree[2][0][2]


def inputs(tree):
    return txinfo(tree)[0][1]


def outputs(tree):
    return txinfo(tree)[2][1]


def datum_fields(out):
    return out[2][2][2][0][2]


def patch_sell(t):
    o = outputs(t)
    o.append(copy.deepcopy(o[0]))
    return t


def patch_tipjar(t):
    short = ("List", [("B", b"hello")])

    def rec(node):
        if isinstance(node, tuple) and len(node) == 2 and node[0] == "List":
            elems = node[1]
            if len(elems) > 5 and all(
                isinstance(e, tuple) and e[0] == "B" and len(e[1]) >= 50 for e in elems
            ):
                return short
            return ("List", [rec(e) for e in elems])
        if isinstance(node, tuple) and len(node) == 3 and node[0] == "Constr":
            return ("Constr", node[1], [rec(f) for f in node[2]])
        if isinstance(node, tuple) and len(node) == 2 and node[0] == "Map":
            return ("Map", [(rec(k), rec(v)) for k, v in node[1]])
        return node

    return rec(t)


def patch_bank00(t):
    for o in outputs(t):
        try:
            f = datum_fields(o)
            if f and f[0][0] == "I" and f[0][1] < 0:
                f[0] = ("I", 0)
        except Exception:
            pass
    red = t[2][1]
    if red[0] == "Constr" and len(red[2]) > 2 and red[2][2][0] == "I" and red[2][2][1] < 0:
        red[2][2] = ("I", 0)
    return t


def patch_bank01(t):
    in_owner = None
    for i in inputs(t):
        try:
            f = datum_fields(i[2][1])
        except Exception:
            continue
        if len(f) == 2 and f[0][0] == "I":
            in_owner = f[1]
            break
    for o in outputs(t):
        try:
            f = datum_fields(o)
        except Exception:
            continue
        if len(f) == 2 and f[0][0] == "I" and in_owner is not None:
            f[1] = copy.deepcopy(in_owner)
    return t


def patch_bank03(t):
    ins = inputs(t)
    bank_in = copy.deepcopy(ins[0])
    resolved = bank_in[2][1]
    cred = resolved[2][0][2][0]
    cred[2][0] = ("B", bytes.fromhex("abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef53"))
    resolved[2][2] = ("Constr", 0, [("Constr", 0, [])])
    bank_in[2][0][2][1] = ("I", 9)
    ins.append(bank_in)
    return t


def patch_bank06(t):
    pairs = txinfo(t)[4][1]
    for idx, (pol, tokens) in enumerate(pairs):
        new = []
        for k, v in tokens[1]:
            if k == ("B", b"A") and v == ("I", 2):
                v = ("I", 1)
            new.append((k, v))
        pairs[idx] = (pol, ("Map", new))
    return t


def patch_vesting(t):
    endpoint_wrap = txinfo(t)[7][2][0][2][0]
    if endpoint_wrap[2] and endpoint_wrap[2][0][0] == "I" and endpoint_wrap[2][0][1] < 100:
        endpoint_wrap[2][0] = ("I", 100)
    return t


FIXTURES = [
    ("ctf-01-sell-nft", "ctf-01-sell-nft_fixed.cabol",
     "CabolBlasterSafety.Fixed.Ctf01SellNftFixed", patch_sell,
     "Every accepted sale transaction pays the seller a distinct output for this UTxO (no shared-payment double satisfaction)."),
    ("ctf-04-tipjar", "ctf-04-tipjar_fixed.cabol",
     "CabolBlasterSafety.Fixed.Ctf04TipjarFixed", patch_tipjar,
     "Every accepted tipjar update keeps the message bounded (no unbounded message defect)."),
    ("bank-00-core-invariant", "bank-00-core-invariant_fixed.cabol",
     "CabolBlasterSafety.Fixed.Bank00CoreInvariantFixed", patch_bank00,
     "Every accepted withdraw/update preserves non-negative account balance (no overdraw)"),
    ("bank-01-deposit", "bank-01-deposit_fixed.cabol",
     "CabolBlasterSafety.Fixed.Bank01DepositFixed", patch_bank01,
     "Every accepted deposit preserves the original account owner (no owner takeover)"),
    ("bank-03-increase-balance", "bank-03-increase-balance_fixed.cabol",
     "CabolBlasterSafety.Fixed.Bank03IncreaseBalanceFixed", patch_bank03,
     "Every accepted balance increase is backed by an actual deposit of funds (no unbacked balance increase)"),
    ("bank-06-free-mint", "bank-06-free-mint_fixed.cabol",
     "CabolBlasterSafety.Fixed.Bank06FreeMintFixed", patch_bank06,
     "Every accepted mint creates at most the authorized account tokens (no extra free account token mint)"),
    ("ctf-02-vesting", "ctf-02-vesting_fixed.cabol",
     "CabolBlasterSafety.Fixed.Ctf02VestingFixed", patch_vesting,
     "Every accepted unlock transaction has validRange.start >= lockTime (funds cannot be unlocked early)."),
]


def evaluate(uplc, src, tree, scratch, tag):
    hex_file = scratch / f"{tag}.hex"
    hex_file.write_text(data_to_cbor(tree).hex() + "\n")
    verdicts = {}
    cpu = mem = None
    r = run(["pluc", str(uplc), "--arg", "(con data " + data_to_pluc_text(tree) + ")",
             "--costs-stdout"], timeout=180)
    o = r.stdout + r.stderr
    if r.returncode == 0 and "(con unit ())" in o:
        verdicts["pluc"] = "accept"
        m = re.search(r"cpu: (\d+)", o)
        m2 = re.search(r"mem: (\d+)", o)
        cpu = int(m.group(1)) if m else None
        mem = int(m2.group(1)) if m2 else None
    elif r.returncode != 0 and "Evaluation error: Encountered error term" in o:
        verdicts["pluc"] = "reject"
    else:
        verdicts["pluc"] = f"unknown rc={r.returncode}: {o[-300:]}"
    r2 = run([str(CABOL), "eval", str(src), "--context", "@" + str(hex_file)], timeout=300)
    o2 = (r2.stdout + r2.stderr).strip()
    if r2.returncode == 0 and o2 == "run: Success(unit)":
        verdicts["Eval_reference"] = "accept"
    elif r2.returncode != 0 and o2 == 'run: Failure("error term")':
        verdicts["Eval_reference"] = "reject"
    else:
        verdicts["Eval_reference"] = f"unknown rc={r2.returncode}: {o2[-300:]}"
    return verdicts, cpu, mem


def lean_axioms(module):
    mod_path = SAFETY / (module.replace(".", "/") + ".lean")
    text = mod_path.read_text()
    for bad in ("sorry", "native_decide", "Lean.ofReduceBool", "sorryAx"):
        if bad in text:
            raise AssertionError(f"{module}: forbidden token {bad!r} in {mod_path}")
    mod_path.touch()
    r = run([str(ROOT / "scripts/run_lake_timeout.sh"), "300", "--", "lake", "build", module],
            cwd=SAFETY, timeout=400)
    out = r.stdout + r.stderr
    if r.returncode != 0:
        raise RuntimeError(f"lake build failed for {module}:\n{out[-3000:]}")
    m = re.search(r"safety_holds' depends on axioms: \[([^\]]*)\]", out)
    if not m:
        raise AssertionError(f"{module}: no #print axioms safety_holds output:\n{out[-2000:]}")
    axioms = [a.strip() for a in m.group(1).split(",") if a.strip()]
    bad = set(axioms) - ALLOWED_AXIOMS
    if bad:
        raise AssertionError(f"{module}: disallowed axioms {bad} (all: {axioms})")
    return axioms


def main():
    pluc = shutil.which("pluc")
    if not CABOL.is_file() or not pluc:
        raise SystemExit("Build cabol.exe and run inside nix develop (pluc required).")
    only = sys.argv[1:]
    fixtures = [f for f in FIXTURES if not only or f[0] in only]
    receipts = []
    with tempfile.TemporaryDirectory(prefix="cabol-fixed-safety-") as td:
        scratch = Path(td)
        for fid, fname, module, patch, invariant in fixtures:
            src = FIXED / fname
            uplc = scratch / (fid + "_fixed.uplc")
            r = run([str(CABOL), "compile", str(src), "-o", str(uplc)])
            if r.returncode:
                raise RuntimeError(f"{fid}: cabol compile failed:\n{(r.stdout + r.stderr)[-2000:]}")
            axioms = lean_axioms(module)
            base = json.loads((SAFETY / "receipts" / f"{fid}.json").read_text())
            tree, _ = parse_cbor(bytes.fromhex(base["counterexamplePlutusDataHex"]), 0)
            ev, _, _ = evaluate(uplc, src, tree, scratch, fid + "-exploit")
            if ev != {"pluc": "reject", "Eval_reference": "reject"}:
                raise AssertionError(f"{fid}: exploit ctx* must reject on both evaluators, got {ev}")
            ctl = patch(copy.deepcopy(tree))
            cv, cpu, mem = evaluate(uplc, src, ctl, scratch, fid + "-control")
            if cv != {"pluc": "accept", "Eval_reference": "accept"}:
                raise AssertionError(f"{fid}: control must accept on both evaluators, got {cv}")
            receipt = {
                "id": fid,
                "status": "repaired-valid",
                "safetyInvariant": invariant,
                "source": f"test/blaster_safety/fixed/{fname}",
                "sourceSha256": digest(src),
                "cabolHash": digest(src),
                "uplcSha256": digest(uplc),
                "uplcHash": digest(uplc),
                "compilerSha256": digest(CABOL),
                "driverSha256": digest(Path(__file__)),
                "plucSha256": digest(pluc),
                "leanModule": module,
                "leanTheorem": "safety_holds",
                "leanStatement": "forall ctx, Canonical ctx -> AcceptsFixed ctx -> Safe ctx",
                "acceptsScope": ACCEPTS_SCOPE,
                "axioms": axioms,
                "exploit": {
                    "context": "test/blaster_safety/receipts/" + fid + ".json counterexamplePlutusDataHex",
                    "pluc": ev["pluc"],
                    "Eval_reference": ev["Eval_reference"],
                },
                "control": {
                    "description": "exploit ctx* with only the defect repaired (see driver patch)",
                    "pluc": cv["pluc"],
                    "Eval_reference": cv["Eval_reference"],
                    "plucCpu": cpu,
                    "plucMem": mem,
                    "contextCborSha256": hashlib.sha256(data_to_cbor(ctl)).hexdigest(),
                },
                "universalSafetyProved": True,
                "limits": ACCEPTS_SCOPE,
            }
            RECEIPTS.mkdir(parents=True, exist_ok=True)
            (RECEIPTS / f"{fid}.json").write_text(json.dumps(receipt, indent=2) + "\n")
            receipts.append(receipt)
            print(f"PASS {fid}: Lean safety_holds axioms={axioms} exploit=reject/reject "
                  f"control=accept/accept plucCpu={cpu} plucMem={mem}", flush=True)
    if not only:
        summary = {
            "scope": "Repaired Invariant0 contracts: universal Lean safety_holds (specification-level AcceptsFixed mirror) + pluc/Eval_reference exploit rejection and control acceptance",
            "universallyVerified": len(receipts),
            "runtimeChecked": len(receipts),
            "fixtures": receipts,
        }
        (ROOT / "lode/BLASTER_FIXED_SAFETY_STATUS.json").write_text(json.dumps(summary, indent=2) + "\n")
        lines = [
            "# Repaired-contract safety status",
            "",
            f"Universal `Valid` proofs (specification-level `AcceptsFixed` mirror, standard axioms only): **{len(receipts)}**. "
            "Runtime-checked repairs (pluc + Eval_reference exploit reject / control accept): "
            f"**{len(receipts)}**.",
            "",
            "| id | Lean `safety_holds` axioms | accepts scope | exploit pluc/Eval_ref | control pluc CPU/mem |",
            "|---|---|---|---|---|",
        ]
        for r in receipts:
            lines.append(
                f"| {r['id']} | {', '.join(r['axioms'])} | specification-level mirror | "
                f"reject/reject | accept {r['control']['plucCpu']}/{r['control']['plucMem']} |"
            )
        lines += [
            "",
            "Honesty boundary: each Lean theorem proves `forall ctx, Canonical ctx -> AcceptsFixed ctx -> Safe ctx` "
            "where `AcceptsFixed` mirrors the fixed CABOL checks over `ScriptContext` decoders. It is **not** a "
            "compiled-UPLC CEK universal proof; the compiled-contract binding is the `pluc`/`Eval_reference` replay "
            "in `scripts/verify_blaster_fixed_safety.py` (exploit ctx* rejects, legitimate control accepts, on both "
            "evaluators). Per-fixture theorem name, accepts scope, and verbatim `#print axioms` output are recorded "
            "in `test/blaster_safety/fixed_receipts/<id>.json`.",
            "",
            "Regenerate with `python3 scripts/verify_blaster_fixed_safety.py` inside `nix develop`, after "
            "`dune build -j 1 src/cabol.exe`. Note: `scripts/check_blaster_fixed_vesting.py` rewrites these status "
            "files with its vesting-only subset when run standalone; rerun this script afterwards for the full status.",
            "",
        ]
        (ROOT / "lode/BLASTER_FIXED_SAFETY_STATUS.md").write_text("\n".join(lines))
        print(f"Wrote status for {len(receipts)} contracts", flush=True)


if __name__ == "__main__":
    main()
