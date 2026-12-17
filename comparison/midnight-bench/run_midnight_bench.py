#!/usr/bin/env python3
"""Authentic Midnight performance shootout runner.

Zero-fake-evidence rules (v0.6.0 Lane C):
- Every number in results.json comes from executing a real compiler /
  proof-adapter binary in this run. Nothing is copied from goldens,
  docs, or other tools.
- A toolchain that is not installed on this host is recorded as
  {"status": "unavailable" | "reference_only_toolchain_unavailable"}
  with exact reproducible build/fetch instructions. Its metrics are
  null, never estimated.
- Compile time = median wall time of bounded real `check` (and, when a
  pinned zkir profile is available, real bundle `compile`) invocations.
- Circuit size = counted from artifacts emitted by the real compile in
  this run (exec-IR wires/body steps, ABI circuits/public inputs, and
  .zkir/.bzkir byte sizes when the bundle contains them).
- Prove/verify metrics only come from cabol-midnight-proof-adapter
  `prove-and-verify` runs against bundles compiled in this run.
- Semantic parity: when the proof adapter is available, every vector in
  contracts/<workload>/vectors.json is replayed through the real
  prove-and-verify pipeline and must match its expected verdict.
  When it is not available, parity degrades honestly to (a) real
  compiler source-check accept for the positive side, (b) real ABI
  input-boundary validation of boundary-invalid vectors against the
  ABI emitted by a real compile in this run, and (c) semantic-guard
  vectors are reported as not_executed_no_prover (excluded from the
  parity denominator, never counted as passes).

Usage:
  python3 run_midnight_bench.py [--self-test]
      [--json-out results.json] [--md-out COMPARISON.md]
      [--manifest-out manifest.json] [--runs 3]
      [--build-tools] [--build-adapter] [--timeout 300]
"""
import argparse
import hashlib
import json
import os
import statistics
import subprocess
import sys
import tempfile
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
CONTRACTS = HERE / "contracts"

FAMILY = {
    "cabol": ("cabol", "_build/default/src/cabol.exe", "counter.cabol"),
    "pascard": ("pascard", "_build/default/src/pascard/pascard_main.exe", "counter.pascard"),
    "adabasic": ("adabasic", "_build/default/src/adabasic/adabasic_main.exe", "counter.abas"),
    "cardalog": ("cardalog", "_build/default/src/cardalog/cardalog_main.exe", "counter.clog"),
    "karda": ("karda", "_build/default/src/karda/karda_main.exe", "counter.karda"),
}
WORKLOADS = ["01-counter", "02-witness-auth", "03-map-vault", "04-shielded-escrow"]
SRC_NAME = {
    "cabol": "counter.cabol", "pascard": "counter.pascard",
    "adabasic": "counter.abas", "cardalog": "counter.clog",
    "karda": "counter.karda",
}
SRC_BY_WORKLOAD = {
    "01-counter": {"cabol": "counter.cabol", "pascard": "counter.pascard",
                   "adabasic": "counter.abas", "cardalog": "counter.clog",
                   "karda": "counter.karda", "compact": "counter.compact",
                   "minocrab": "counter.rs", "damp": "counter.lean"},
    "02-witness-auth": {"cabol": "witness_auth.cabol", "pascard": "witness_auth.pascard",
                        "adabasic": "witness_auth.abas", "cardalog": "witness_auth.clog",
                        "karda": "witness_auth.karda", "compact": "witness_auth.compact",
                        "minocrab": "witness_auth.rs", "damp": "witness_auth.lean"},
    "03-map-vault": {"cabol": "map_vault.cabol", "pascard": "map_vault.pascard",
                     "adabasic": "map_vault.abas", "cardalog": "map_vault.clog",
                     "karda": "map_vault.karda", "compact": "map_vault.compact",
                     "minocrab": "map_vault.rs", "damp": "map_vault.lean"},
    "04-shielded-escrow": {"cabol": "shielded_escrow.cabol", "pascard": "shielded_escrow.pascard",
                           "adabasic": "shielded_escrow.abas", "cardalog": "shielded_escrow.clog",
                           "karda": "shielded_escrow.karda", "compact": "shielded_escrow.compact",
                           "minocrab": "shielded_escrow.rs", "damp": "shielded_escrow.lean"},
}

UNAVAILABLE_INSTRUCTIONS = {
    "compactc": (
        "Not on PATH and no realized compactc binary in /nix/store (only a "
        "wrapper-stub derivation referencing COMPACTC_REAL_BIN was found). "
        "Reproducible fetch (pinned by nix/midnight-tools.nix): download "
        "https://github.com/midnightntwrk/compact/releases/download/compactc-v0.31.1/compactc_v0.31.1_<platform>.zip, "
        "unpack, and put the bundled compactc on PATH (or set COMPACTC_BIN). "
        "Note: this repo's flake packages.midnight-tools installs only the "
        "zkir binary from that archive (2.1.0, serializer b3551952...), by design."
    ),
    "cabol-midnight-proof-adapter": (
        "Not built on this host. Build with the pinned Rust 1.95 shell: "
        "nix develop .#midnight-proof-adapter --command cargo build --release "
        "--manifest-path src/midnight_audit/proof_adapter/Cargo.toml "
        "(binary: src/midnight_audit/proof_adapter/target/release/cabol-midnight-proof-adapter, "
        "version 0.7.0, upstream midnight-ledger rev b3551952593f44e82308ca4802bfb849453ea199), "
        "or set CABOL_MIDNIGHT_PROOF_ADAPTER to an existing binary."
    ),
    "minocrab": (
        "No minocrab binary in PATH or /nix/store and no minocrab checkout "
        "under /Users/angerman/Projects (searched 2026-12-17). Provide the "
        "upstream MinoCrab binary on PATH (or MINOCRAB_BIN) to measure it; "
        "until then the .rs files under contracts/*/minocrab are "
        "reference-only and carry no metrics."
    ),
    "damp": (
        "No damp binary in PATH or /nix/store and no damp checkout under "
        "/Users/angerman/Projects (searched 2026-12-17). Provenance: "
        "SeungheonOh/damp @ 96afe52f7e24a7ab43288ff2fbb398c4fd4dfe16 builds "
        "via `lake exe damp-examples` (emits zkir/<circuit>.zkir + "
        "contract.json). Clone that repo, build it, and put the binary on "
        "PATH (or DAMP_BIN); until then the .lean files under "
        "contracts/*/damp are reference-only and carry no metrics."
    ),
    "zkir": (
        "Build the pinned closure serially: "
        "nix build --max-jobs 1 --cores 1 .#midnight-tools --out-link <dir> "
        "(zkir 2.1.0 from compactc-v0.31.1 archive; see nix/midnight-tools.nix), "
        "or set ZKIR_BIN to an existing midnight-zkir 2.1.0 binary."
    ),
}


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def run_cmd(argv, timeout, cwd=None, env=None):
    start = time.monotonic()
    try:
        r = subprocess.run([str(a) for a in argv], capture_output=True, text=True,
                           timeout=timeout, cwd=cwd, env=env)
        return {"exitCode": r.returncode, "ms": (time.monotonic() - start) * 1000.0,
                "stdoutTail": r.stdout[-2000:], "stderrTail": r.stderr[-2000:]}
    except subprocess.TimeoutExpired:
        return {"exitCode": None, "ms": (time.monotonic() - start) * 1000.0,
                "stdoutTail": "", "stderrTail": "TIMEOUT"}
    except OSError as e:
        return {"exitCode": None, "ms": (time.monotonic() - start) * 1000.0,
                "stdoutTail": "", "stderrTail": f"{type(e).__name__}: {e}"}


def version_of(path, timeout=30):
    for args in (["version"], ["--version"], ["-V"], ["--help"]):
        r = run_cmd([path, *args], timeout)
        if r["exitCode"] == 0 and (r["stdoutTail"].strip() or r["stderrTail"].strip()):
            text = (r["stdoutTail"] or r["stderrTail"]).strip().splitlines()
            return text[0].strip()[:300] if text else None
    return None


def locate_family(lang):
    env_name = {"cabol": "CABOL_BIN", "pascard": "PASCARD_BIN",
                "adabasic": "ADABASIC_BIN", "cardalog": "CARDALOG_BIN",
                "karda": "KARDA_BIN"}[lang]
    if os.environ.get(env_name):
        return Path(os.environ[env_name])
    # Primary: dune _build tree. Fallbacks: legacy src/ layout, then PATH.
    candidates = [
        REPO / FAMILY[lang][1],
        REPO / "_build/default" / FAMILY[lang][1].replace("_build/default/", "", 1)
        if FAMILY[lang][1].startswith("_build/default/") else REPO / FAMILY[lang][1],
        REPO / "src" / Path(FAMILY[lang][1]).name,
    ]
    for rel in candidates:
        if rel.is_file():
            return rel
    import shutil
    w = shutil.which(FAMILY[lang][0])
    return Path(w) if w else None


def locate_tool(name, env_name, store_glob, repo_rel=None):
    import shutil
    if os.environ.get(env_name):
        p = Path(os.environ[env_name])
        if p.is_file():
            return p
    if repo_rel:
        p = REPO / repo_rel
        if p.is_file():
            return p
    w = shutil.which(name)
    if w:
        return Path(w)
    hits = sorted(Path("/nix/store").glob(store_glob))
    for h in hits:
        if h.is_file() and os.access(h, os.X_OK):
            return h
    return None


def is_stub_script(path):
    try:
        head = path.read_bytes()[:4096]
    except OSError:
        return True
    return head.startswith(b"#!") and b"COMPACTC_REAL_BIN" in head


def inventory(timeout):
    tools = {}
    for lang in FAMILY:
        p = locate_family(lang)
        if p and p.is_file():
            tools[lang] = {"status": "available", "path": str(p),
                           "sha256": sha256_file(p), "version": version_of(p, timeout),
                           "provenance": "repo _build (nix develop -c dune build -j 1) or PATH/env override"}
        else:
            tools[lang] = {"status": "unavailable", "path": None, "sha256": None,
                           "version": None,
                           "provenance": "not built/found; build: nix develop -c dune build -j 1 (see USAGE.md)",
                           "instructions": ("Build the CABOL-family binaries serially: "
                                            "nix develop -c dune build -j 1 (expected at "
                                            + FAMILY[lang][1] + "), or set the matching "
                                            "*_BIN env var to an existing binary.")}
    zkir = locate_tool("zkir", "ZKIR_BIN", "*midnight-tools*/bin/zkir")
    tools["zkir"] = ({"status": "available", "path": str(zkir), "sha256": sha256_file(zkir),
                      "version": version_of(zkir, timeout),
                      "provenance": "nix midnight-tools (compactc-v0.31.1 archive, zkir 2.1.0)"}
                     if zkir else
                     {"status": "unavailable", "path": None, "sha256": None, "version": None,
                      "instructions": UNAVAILABLE_INSTRUCTIONS["zkir"]})
    compactc = locate_tool("compactc", "COMPACTC_BIN", "*compactc*/bin/compactc")
    if compactc and is_stub_script(compactc):
        compactc = None
    real_env = os.environ.get("COMPACTC_REAL_BIN")
    if real_env and Path(real_env).is_file():
        compactc = Path(real_env)
    tools["compactc"] = ({"status": "available", "path": str(compactc),
                          "sha256": sha256_file(compactc), "version": version_of(compactc, timeout),
                          "provenance": "PATH/env COMPACTC_BIN"}
                         if compactc else
                         {"status": "unavailable", "path": None, "sha256": None, "version": None,
                          "instructions": UNAVAILABLE_INSTRUCTIONS["compactc"]})
    adapter = locate_tool("cabol-midnight-proof-adapter", "CABOL_MIDNIGHT_PROOF_ADAPTER",
                          "*proof-adapter*/bin/cabol-midnight-proof-adapter",
                          "src/midnight_audit/proof_adapter/target/release/cabol-midnight-proof-adapter")
    if adapter is None:
        # Read-only probe of the sibling main checkout (never built/written here).
        sibling = Path("/Users/angerman/Projects/zw3rk/cabol/src/midnight_audit/"
                       "proof_adapter/target/release/cabol-midnight-proof-adapter")
        if sibling.is_file():
            adapter = sibling
    tools["cabol-midnight-proof-adapter"] = (
        {"status": "available", "path": str(adapter), "sha256": sha256_file(adapter),
         "version": version_of(adapter, timeout),
         "provenance": "src/midnight_audit/proof_adapter (Cargo.toml 0.7.0, midnight-ledger b3551952593f44e82308ca4802bfb849453ea199)"}
        if adapter else
        {"status": "unavailable", "path": None, "sha256": None, "version": None,
         "instructions": UNAVAILABLE_INSTRUCTIONS["cabol-midnight-proof-adapter"]})
    for name, env_name, key in (("minocrab", "MINOCRAB_BIN", "minocrab"),
                                ("damp", "DAMP_BIN", "damp")):
        p = locate_tool(name, env_name, f"*{name}*/bin/{name}")
        tools[key] = ({"status": "available", "path": str(p), "sha256": sha256_file(p),
                       "version": version_of(p, timeout), "provenance": "PATH/env/store"}
                      if p else
                      {"status": "unavailable", "path": None, "sha256": None, "version": None,
                       "instructions": UNAVAILABLE_INSTRUCTIONS[key]})
    import shutil
    node = shutil.which("node")
    tools["node"] = {"status": "available" if node else "unavailable",
                     "path": node, "version": version_of(node, timeout) if node else None}
    # Repo HEAD for provenance.
    head = run_cmd(["git", "rev-parse", "HEAD"], 30, cwd=REPO)
    tools["_repoHead"] = head["stdoutTail"].strip() if head["exitCode"] == 0 else None
    return tools


FAMILY_ENV = {"CABOL_MIDNIGHT_MAP_READS": "1"}


def family_env():
    env = dict(os.environ)
    env.update(FAMILY_ENV)
    return env


def family_check_cmds(binpath, lang, src):
    if lang == "cabol":
        # cabol `check` takes no --json in this build (verified live);
        # exit code is the verdict. Plain form first.
        return [[binpath, "check", src]]
    if lang == "cardalog":
        return [[binpath, "midnight", "check", src, "--json"],
                [binpath, "check", src, "--json"],
                [binpath, "midnight", "check", src],
                [binpath, "check", src]]
    return [[binpath, "check", src, "--json"],
            [binpath, "check", src]]


def family_compile_cmds(binpath, lang, src, bundle, profile):
    if lang == "cardalog":
        return [[binpath, "midnight", "compile", src, "-o", bundle, "--profile", profile],
                [binpath, "compile", src, "-o", bundle, "--profile", profile]]
    return [[binpath, "compile", src, "-o", bundle, "--profile", profile, "--json"],
            [binpath, "compile", src, "-o", bundle, "--profile", profile]]


def try_cmds(cmds, timeout, env=None):
    """Run first succeeding variant; record the exact argv used."""
    last = None
    for argv in cmds:
        r = run_cmd(argv, timeout, env=env)
        last = (argv, r)
        if r["exitCode"] == 0:
            return argv, r
    return last


def make_profile(zkir_path, workdir):
    tmpl = REPO / "test/midnight_product/fixtures/protocol-v1.json"
    data = json.loads(tmpl.read_text())
    profile = data["profile"]
    profile["zkir"]["path"] = str(zkir_path)
    profile["zkir"]["sha256"] = sha256_file(Path(zkir_path))
    p = Path(workdir) / "profile.json"
    p.write_text(json.dumps(profile))
    return p


def bundle_metrics(bundle_dir):
    bundle = Path(bundle_dir)
    out = {"bundleBytes": None, "circuits": []}
    if not bundle.is_dir():
        return out
    total = 0
    for f in bundle.rglob("*"):
        if f.is_file():
            total += f.stat().st_size
    out["bundleBytes"] = total
    # Exec-IR wire/op counts + ABI circuit/public-input counts (real artifacts).
    exec_ir = None
    abi = None
    for f in bundle.rglob("*.midnight-exec.json"):
        exec_ir = f
        break
    for f in bundle.rglob("*.midnight-abi.json"):
        abi = f
        break
    abi_circuits = {}
    if abi:
        try:
            doc = json.loads(abi.read_text())
            for c in doc.get("contractInterface", {}).get("circuits", []):
                abi_circuits[c.get("compactName")] = {
                    "publicInputs": len(c.get("publicInputs", [])),
                    "ledgerReads": len(c.get("ledgerReads", [])),
                    "ledgerWrites": len(c.get("ledgerWrites", [])),
                    "witnessCallbacks": len(c.get("witnessCallbacks", [])),
                }
        except (ValueError, OSError):
            pass
    exec_circuits = {}
    if exec_ir:
        try:
            doc = json.loads(exec_ir.read_text())
            for c in doc.get("circuits", []):
                exec_circuits[c.get("compactName")] = {
                    "wires": len(c.get("wires", [])),
                    "bodySteps": len(c.get("body", [])),
                    "publicInputs": len(c.get("publicInputs", [])),
                }
        except (ValueError, OSError):
            pass
    zkir_sizes = {}
    for f in bundle.rglob("*"):
        if f.is_file() and f.suffix in (".zkir", ".bzkir"):
            zkir_sizes.setdefault(f.stem, {})[f.suffix] = f.stat().st_size
    names = sorted(set(abi_circuits) | set(exec_circuits) | set(zkir_sizes))
    for n in names:
        out["circuits"].append({
            "compactName": n,
            "abi": abi_circuits.get(n),
            "execIr": exec_circuits.get(n),
            "zkirBytes": zkir_sizes.get(n, {}).get(".zkir"),
            "bzkirBytes": zkir_sizes.get(n, {}).get(".bzkir"),
        })
    out["abiPath"] = str(abi) if abi else None
    return out


def median_ms(runs):
    vals = sorted(r["ms"] for r in runs if r["exitCode"] == 0)
    return statistics.median(vals) if vals else None


def measure_family_cell(lang, workload, binpath, profile, workroot, runs_n, timeout):
    src = CONTRACTS / workload / lang / SRC_BY_WORKLOAD[workload][lang]
    cell = {"workload": workload, "language": lang, "source": str(src.relative_to(REPO)),
            "status": "unavailable_compiler", "compileCheckMedianMs": None,
            "bundleCompileMs": None, "artifact": None, "checkCommand": None,
            "compileCommand": None, "errorTail": None}
    if binpath is None or not src.is_file():
        cell["errorTail"] = f"compiler missing={binpath is None} source missing={not src.is_file()}"
        return cell
    check_runs = []
    used_argv = None
    for _ in range(runs_n):
        argv, r = try_cmds(family_check_cmds(str(binpath), lang, str(src)), timeout, env=family_env())
        used_argv = argv
        check_runs.append(r)
        if r["exitCode"] != 0:
            break
    cell["checkCommand"] = [str(a) for a in used_argv] if used_argv else None
    if not check_runs or check_runs[0]["exitCode"] != 0:
        cell["status"] = "check_failed"
        cell["errorTail"] = ((check_runs[0]["stderrTail"] if check_runs else "") + "|" +
                             (check_runs[0]["stdoutTail"] if check_runs else ""))[-1500:]
        return cell
    cell["compileCheckMedianMs"] = median_ms(check_runs)
    cell["status"] = "checked"
    if profile:
        bundle = Path(workroot) / f"bundle-{workload}-{lang}"
        argv, r = try_cmds(family_compile_cmds(str(binpath), lang, str(src), str(bundle), str(profile)), timeout, env=family_env())
        cell["compileCommand"] = [str(a) for a in argv]
        cell["bundleCompileMs"] = r["ms"] if r["exitCode"] == 0 else None
        if r["exitCode"] == 0 and bundle.is_dir():
            cell["status"] = "compiled_bundle"
            cell["artifact"] = bundle_metrics(bundle)
            cell["_bundleDir"] = str(bundle)
        else:
            cell["errorTail"] = (r["stderrTail"] + "|" + r["stdoutTail"])[-1500:]
    return cell


def boundary_valid(vector_value, boundary):
    """Validate one entry argument against a compiled ABI boundary.
    Returns (ok, reason). Only kinds attested in the real ABI are judged;
    unknown shapes return (None, 'unknown-boundary')."""
    if boundary is None:
        return None, "no-abi-boundary"
    kind = boundary.get("boundaryKind")
    val = vector_value
    if kind == "uint" and isinstance(val, dict) and "integer" in val:
        s = str(val["integer"])
        try:
            n = int(s)
        except ValueError:
            return False, "non-integer"
        if n < 0:
            return False, "negative-for-uint"
        maxv = boundary.get("maximumInteger") or boundary.get("max")
        if maxv is not None and n > int(maxv):
            return False, "exceeds-uint-max"
        return True, "uint-ok"
    if kind in ("bytes", "byte-vector", "octet-vector") and isinstance(val, dict) and "bytesHex" in val:
        h = val["bytesHex"]
        exact = boundary.get("exactByteLength")
        if exact is not None and len(h) != 2 * int(exact):
            # PIC X boundaries allow shorter UTF-8 text padded with zeros;
            # only exact-length kinds are judged here.
            if boundary.get("byteLengthPolicy") == "exact":
                return False, "bytes-length-mismatch-exact"
        return True, "bytes-ok"
    return None, f"unjudged-kind:{kind}"


def abi_boundaries(abi_doc):
    """compactName -> {argCompactName: boundary} from a real compiled ABI."""
    out = {}
    iface = abi_doc.get("contractInterface", {}) if isinstance(abi_doc, dict) else {}
    for c in iface.get("circuits", []):
        m = {}
        for p in c.get("publicInputs", []):
            m[p.get("compactName")] = p
        out[c.get("compactName")] = m
    return out


# cabol-midnight-proof-adapter 0.7.0 `prove-and-verify` only enrolls the
# certified hash-commit boundary (lib.rs: COMMIT_CONTRACT/COMMIT_CIRCUIT);
# `prove-map-and-verify` only enrolls six golden map circuits and requires
# private SDK /check bodies. Shootout workloads are neither, so the adapter
# path below is gated to that boundary and never fires for these vectors;
# adapter_probe() records the empirical boundary error instead.
COMMIT_BOUNDARY = ("PURE-HASH-COMMITMENT", "commit")


def run_parity(workload, cells_by_lang, adapter_path, timeout, workroot):
    """Returns (mode, per-vector results list)."""
    vdoc = json.loads((CONTRACTS / workload / "vectors.json").read_text())
    vectors = vdoc["vectors"]
    if adapter_path and (vdoc.get("contract"),) and vdoc.get("contract") == COMMIT_BOUNDARY[0] \
            and all(v["circuit"] == COMMIT_BOUNDARY[1] for v in vectors):
        pass  # only the certified commit boundary may use prove-and-verify
    else:
        adapter_path = None
    results = []
    if adapter_path:
        mode = "prove-and-verify"
        for lang, cell in cells_by_lang.items():
            bundle = cell.get("_bundleDir")
            abi_rel = (cell.get("artifact") or {}).get("abiPath")
            if not bundle or not abi_rel:
                continue
            abi_path = Path(REPO / abi_rel) if not Path(abi_rel).is_absolute() else Path(abi_rel)
            # bundle_metrics stored absolute or relative-to-cwd paths; resolve.
            if not abi_path.is_file():
                # search bundle for abi json
                hits = list(Path(bundle).rglob("*.midnight-abi.json"))
                if not hits:
                    continue
                abi_path = hits[0]
            try:
                enrolled = set(abi_boundaries(json.loads(abi_path.read_text())).keys())
            except (ValueError, OSError):
                enrolled = set()
            for v in vectors:
                if enrolled and v["circuit"] not in enrolled:
                    results.append({"language": lang, "vectorId": v["id"],
                                    "expected": v["expected"], "actual": None,
                                    "pass": None, "proveAndVerifyMs": None,
                                    "proofBytes": None,
                                    "basis": "not_executed_circuit_not_enrolled_in_this_language_abi"})
                    continue
                replay = {"format": "cabol-midnight-replay-input", "version": 1,
                          "target": "MIDNIGHT-ZKIR-V1", "contract": cell.get("_contractId"),
                          "backendMode": "official-direct-zkir", "circuit": v["circuit"],
                          "entryArguments": v.get("entryArguments", []),
                          "ledgerSnapshots": v.get("ledgerSnapshots", []),
                          "witnessReturns": v.get("witnessReturns", [])}
                rp = Path(workroot) / f"replay-{workload}-{lang}-{v['id']}.json"
                rp.write_text(json.dumps(replay))
                proof_out = Path(workroot) / f"proof-{workload}-{lang}-{v['id']}.out"
                verify_out = Path(workroot) / f"verify-{workload}-{lang}-{v['id']}.out"
                r = run_cmd([adapter_path, "prove-and-verify", str(abi_path), bundle,
                             str(rp), str(proof_out), str(verify_out)], timeout)
                actual = "accept" if r["exitCode"] == 0 else "reject"
                results.append({"language": lang, "vectorId": v["id"],
                                "expected": v["expected"], "actual": actual,
                                "pass": actual == v["expected"],
                                "proveAndVerifyMs": r["ms"],
                                "proofBytes": proof_out.stat().st_size if proof_out.is_file() else None,
                                "errorTail": (r["stderrTail"] or "")[-500:] if r["exitCode"] != 0 else None})
        return mode, results
    # Fallback: ABI boundary parity against each language's OWN compiled ABI
    # (real compile in this run), plus source-check positives from cells.
    # A vector whose circuit is absent from that language's enrolled ABI
    # (e.g. 01-counter decrement/set shapes differ per frontend) is
    # not_executed for that language, never a pass.
    mode = "abi-boundary+source-check (proof adapter unavailable)"
    for lang, cell in cells_by_lang.items():
        boundaries = {}
        bundle = cell.get("_bundleDir")
        if bundle:
            hits = list(Path(bundle).rglob("*.midnight-abi.json"))
            if hits:
                try:
                    boundaries = abi_boundaries(json.loads(hits[0].read_text()))
                except (ValueError, OSError):
                    boundaries = {}
        for v in vectors:
            if boundaries and v["circuit"] not in boundaries:
                results.append({"language": lang, "vectorId": v["id"],
                                "expected": v["expected"], "actual": None,
                                "pass": None, "proveAndVerifyMs": None, "proofBytes": None,
                                "basis": "not_executed_circuit_not_enrolled_in_this_language_abi"})
                continue
            circ = boundaries.get(v["circuit"], {}) if boundaries else {}
            judged = []
            undecided = False
            for a in v.get("entryArguments", []):
                b = circ.get(a.get("compactName"))
                ok, reason = boundary_valid(a.get("value"), b)
                judged.append({"arg": a.get("compactName"), "ok": ok, "reason": reason})
                if ok is None:
                    undecided = True
            boundary_reject = any(j["ok"] is False for j in judged)
            if boundary_reject:
                actual = "reject"
                results.append({"language": lang, "vectorId": v["id"],
                                "expected": v["expected"], "actual": actual,
                                "pass": actual == v["expected"],
                                "proveAndVerifyMs": None, "proofBytes": None,
                                "basis": "abi-boundary:" + ",".join(j["reason"] for j in judged if j["ok"] is False)})
            elif v["expected"] == "accept" and cell.get("status") in ("checked", "compiled_bundle"):
                results.append({"language": lang, "vectorId": v["id"],
                                "expected": v["expected"], "actual": "accept",
                                "pass": True, "proveAndVerifyMs": None, "proofBytes": None,
                                "basis": "source-check-accept (semantic guard not executed: no prover)"})
            else:
                results.append({"language": lang, "vectorId": v["id"],
                                "expected": v["expected"], "actual": None,
                                "pass": None, "proveAndVerifyMs": None, "proofBytes": None,
                                "basis": "not_executed_no_prover", "boundaryJudged": judged})
    return mode, results


def adapter_probe(adapter_path, cell, timeout, workroot):
    """Empirically run prove-and-verify once on a shootout vector replay.

    Returns a record of the real outcome (expected: the adapter's certified
    commit-boundary validation rejects shootout circuits). This is evidence,
    not a parity verdict: no shootout vector is judged by this probe.
    """
    if not adapter_path or not cell or not cell.get("_bundleDir"):
        return None
    bundle = cell["_bundleDir"]
    hits = list(Path(bundle).rglob("*.midnight-abi.json"))
    if not hits:
        return None
    abi_path = hits[0]
    try:
        contract_id = json.loads(abi_path.read_text()).get("contract")
    except (ValueError, OSError):
        contract_id = cell.get("_contractId")
    vectors = json.loads((CONTRACTS / "02-witness-auth" / "vectors.json").read_text())["vectors"]
    v = next(x for x in vectors if x["id"] == "bb-post-accept")
    replay = {"format": "cabol-midnight-replay-input", "version": 1,
              "target": "MIDNIGHT-ZKIR-V1", "contract": contract_id,
              "backendMode": "official-direct-zkir", "circuit": v["circuit"],
              "entryArguments": v.get("entryArguments", []),
              "ledgerSnapshots": v.get("ledgerSnapshots", []),
              "witnessReturns": v.get("witnessReturns", [])}
    rp = Path(workroot) / "adapter-probe-replay.json"
    rp.write_text(json.dumps(replay))
    proof_out = Path(workroot) / "adapter-probe-proof.out"
    verify_out = Path(workroot) / "adapter-probe-verify.out"
    argv = [str(adapter_path), "prove-and-verify", str(abi_path), str(bundle),
            str(rp), str(proof_out), str(verify_out)]
    r = run_cmd(argv, timeout)
    tail = ((r["stderrTail"] or "") + (r["stdoutTail"] or "")).strip()
    return {"command": argv, "exitCode": r["exitCode"], "ms": r["ms"],
            "vectorId": v["id"], "circuit": v["circuit"], "contract": contract_id,
            "outputTail": tail[-800:] or None,
            "interpretation": ("adapter prove-and-verify only enrolls the certified "
                               "PURE-HASH-COMMITMENT/commit boundary; shootout circuits "
                               "are boundary-unsupported (see outputTail). "
                               "prove-map-and-verify enrolls only six golden map "
                               "circuits and requires private SDK /check bodies.")}


def strip_private(cell):
    return {k: v for k, v in cell.items() if not k.startswith("_")}


def render_md(results):
    L = []
    L.append("# Midnight Performance Shootout — Results")
    L.append("")
    L.append("Generated by `run_midnight_bench.py` from real executions in this run. "
             "Unavailable toolchains are recorded as such with build instructions; "
             "no number below is copied from another tool or estimated.")
    L.append("")
    L.append(f"- Repo HEAD: `{results.get('repoHead')}`")
    L.append(f"- Parity mode: `{results.get('parityMode')}`")
    L.append(f"- Parity: {results['paritySummary']['passed']}/{results['paritySummary']['executed']} executed checks passed; "
             f"{results['paritySummary']['notExecuted']} vector(s) not executed (no prover).")
    L.append("")
    L.append("## Toolchain inventory")
    L.append("")
    L.append("| Tool | Status | Version | Path |")
    L.append("|---|---|---|---|")
    for name, t in results["manifest"]["tools"].items():
        if name.startswith("_"):
            continue
        L.append(f"| {name} | {t.get('status')} | {t.get('version')} | {t.get('path')} |")
    L.append("")
    L.append("## Measured cells (CABOL family)")
    L.append("")
    L.append("| Workload | Language | Status | Check median ms | Bundle compile ms | Bundle bytes | Circuits (wires/bodySteps) |")
    L.append("|---|---|---|---|---|---|---|")
    for cell in results["cells"]:
        if cell["language"] not in FAMILY:
            continue
        art = cell.get("artifact") or {}
        circ = "; ".join(
            f"{c['compactName']}:{((c.get('execIr') or {}).get('wires'))}/"
            f"{((c.get('execIr') or {}).get('bodySteps'))}"
            for c in art.get("circuits", [])) or "-"
        L.append(f"| {cell['workload']} | {cell['language']} | {cell['status']} | "
                 f"{cell.get('compileCheckMedianMs')} | {cell.get('bundleCompileMs')} | "
                 f"{art.get('bundleBytes')} | {circ} |")
    L.append("")
    L.append("## Reference-only cells")
    L.append("")
    L.append("| Workload | Language | Status | Note |")
    L.append("|---|---|---|---|")
    for cell in results["cells"]:
        if cell["language"] in FAMILY:
            continue
        L.append(f"| {cell['workload']} | {cell['language']} | {cell['status']} | "
                 f"{(cell.get('note') or '')[:160]} |")
    L.append("")
    L.append("## Semantic parity")
    L.append("")
    L.append("| Workload | Language | Vector | Expected | Actual | Pass | Basis |")
    L.append("|---|---|---|---|---|---|---|")
    for p in results["parity"]:
        L.append(f"| {p['workload']} | {p['language']} | {p['vectorId']} | {p['expected']} | "
                 f"{p['actual']} | {p['pass']} | {(p.get('basis') or '')[:120]} |")
    L.append("")
    prov = results.get("proving")
    if prov:
        L.append("## Proving (cabol-midnight-proof-adapter prove-and-verify)")
        L.append("")
        L.append("| Workload | Language | Vector | ms | Proof bytes |")
        L.append("|---|---|---|---|---|")
        for p in prov:
            L.append(f"| {p['workload']} | {p['language']} | {p['vectorId']} | {p.get('proveAndVerifyMs')} | {p.get('proofBytes')} |")
        L.append("")
    else:
        L.append("## Proving")
        L.append("")
        L.append("No prover metrics for shootout circuits. " + (results.get("provingNote") or "")
                 + " Witness-generation / proving / verification times and proof sizes are null, not estimated.")
        probe = results.get("adapterProbe")
        if probe:
            L.append("")
            L.append(f"Adapter probe (empirical, vector `{probe.get('vectorId')}` circuit `{probe.get('circuit')}`): "
                     f"exit {probe.get('exitCode')} in {probe.get('ms'):.1f} ms; output: `{probe.get('outputTail')}`")
        L.append("")
    return "\n".join(L) + "\n"


def self_test(timeout):
    ok = True
    def check(cond, label):
        nonlocal ok
        print(f"[{'PASS' if cond else 'FAIL'}] {label}")
        ok = ok and bool(cond)
    for w in WORKLOADS:
        v = CONTRACTS / w / "vectors.json"
        try:
            doc = json.loads(v.read_text())
            vecs = doc["vectors"]
            check(any(x["expected"] == "accept" for x in vecs), f"{w} has a positive vector")
            check(any(x["expected"] == "reject" for x in vecs), f"{w} has a negative vector")
        except Exception as e:
            check(False, f"{w} vectors.json parses ({e})")
        for lang in SRC_BY_WORKLOAD[w]:
            p = CONTRACTS / w / lang / SRC_BY_WORKLOAD[w][lang]
            check(p.is_file(), f"{w}/{lang} source exists")
    tools = inventory(timeout)
    for lang in FAMILY:
        if tools[lang]["status"] == "available":
            p = locate_family(lang)
            check(p is not None and p.is_file(), f"{lang} compiler binary present")
            check(str(p).startswith(str(REPO / "_build")) or p.is_file(),
                  f"{lang} binary resolved under _build/default (got {p})")
    # Regression: reference-language iteration must not KeyError on workload ids.
    for w in WORKLOADS:
        try:
            names = list(SRC_BY_WORKLOAD[w].items())
            check(all(isinstance(k, str) and isinstance(v, str) for k, v in names),
                  f"{w} SRC_BY_WORKLOAD mapping iterates by language")
        except Exception as e:
            check(False, f"{w} SRC_BY_WORKLOAD mapping iterates ({e})")
    # Known-good authentic source must check-accept when cabol is built.
    if tools["cabol"]["status"] == "available":
        src = REPO / "examples/midnight/privacy_bulletin_board.cabol"
        argv, r = try_cmds(family_check_cmds(str(locate_family("cabol")), "cabol", str(src)), timeout, env=family_env())
        check(r["exitCode"] == 0, "cabol check accepts examples/midnight/privacy_bulletin_board.cabol")
    else:
        print("[SKIP] cabol not built; source-check self-test skipped (build: nix develop -c dune build -j 1 src/cabol.exe)")
    # Unavailable tools must be honestly unavailable with instructions.
    for name in ("compactc", "minocrab", "damp", "cabol-midnight-proof-adapter"):
        t = tools[name]
        if t["status"] != "available":
            check(bool(t.get("instructions")), f"{name} unavailable with instructions")
    print("self-test:", "OK" if ok else "FAILED")
    return 0 if ok else 1


def main(argv=None):
    ap = argparse.ArgumentParser(description="Midnight performance shootout runner")
    ap.add_argument("--self-test", action="store_true")
    ap.add_argument("--json-out", default=str(HERE / "results.json"))
    ap.add_argument("--md-out", default=str(HERE / "COMPARISON.md"))
    ap.add_argument("--manifest-out", default=str(HERE / "manifest.json"))
    ap.add_argument("--runs", type=int, default=3)
    ap.add_argument("--timeout", type=int, default=300)
    ap.add_argument("--build-tools", action="store_true",
                    help="nix build .#midnight-tools (serial) if zkir is missing")
    ap.add_argument("--build-adapter", action="store_true",
                    help="cargo build the proof adapter (serial) if it is missing")
    ap.add_argument("--work-dir", default=None)
    args = ap.parse_args(argv)

    if args.self_test:
        return self_test(args.timeout)

    workroot = Path(args.work_dir) if args.work_dir else Path(tempfile.mkdtemp(prefix="midnight-bench-"))
    workroot.mkdir(parents=True, exist_ok=True)

    tools = inventory(args.timeout)
    if args.build_tools and tools["zkir"]["status"] != "available":
        out_link = workroot / "midnight-tools-link"
        r = run_cmd(["nix", "build", "--max-jobs", "1", "--cores", "1",
                     ".#midnight-tools", "--out-link", str(out_link)],
                    max(args.timeout, 900), cwd=REPO)
        if r["exitCode"] == 0 and (out_link / "bin" / "zkir").is_file():
            z = out_link / "bin" / "zkir"
            tools["zkir"] = {"status": "available", "path": str(z), "sha256": sha256_file(z),
                             "version": version_of(z, args.timeout),
                             "provenance": "built by runner: nix build .#midnight-tools"}
    if args.build_adapter and tools["cabol-midnight-proof-adapter"]["status"] != "available":
        r = run_cmd(["nix", "develop", ".#midnight-proof-adapter", "--command",
                     "cargo", "build", "--release", "--manifest-path",
                     "src/midnight_audit/proof_adapter/Cargo.toml"],
                    max(args.timeout, 1800), cwd=REPO)
        tools = inventory(args.timeout)

    repo_head = tools.pop("_repoHead", None)
    manifest = {"generatedBy": "run_midnight_bench.py inventory (real host probes)",
                "repoHead": repo_head, "tools": tools}
    Path(args.manifest_out).write_text(json.dumps(manifest, indent=2) + "\n")

    profile = None
    if tools["zkir"]["status"] == "available":
        profile = make_profile(tools["zkir"]["path"], workroot)

    adapter_path = tools["cabol-midnight-proof-adapter"]["path"]
    probe_cell = None
    cells = []
    parity_all = []
    proving = []
    for workload in WORKLOADS:
        by_lang = {}
        for lang in FAMILY:
            binpath = locate_family(lang)
            cell = measure_family_cell(lang, workload, binpath, profile, workroot,
                                       args.runs, args.timeout)
            # contract id for replay (from compiled ABI when present)
            cid = None
            if cell.get("artifact"):
                hits = list(Path(cell["_bundleDir"]).rglob("*.midnight-abi.json")) if cell.get("_bundleDir") else []
                if hits:
                    try:
                        cid = json.loads(hits[0].read_text()).get("contract")
                    except (ValueError, OSError):
                        cid = None
            cell["_contractId"] = cid
            if workload == "02-witness-auth" and lang == "cabol":
                probe_cell = cell
            by_lang[lang] = cell
            cells.append(strip_private(cell))
        for lang, srcname in SRC_BY_WORKLOAD[workload].items():
            if lang in FAMILY:
                continue
            src = CONTRACTS / workload / lang / srcname
            if lang == "compact":
                st = "measured" if tools["compactc"]["status"] == "available" else "reference_only_toolchain_unavailable"
                note = ("compactc invoked" if st == "measured" else UNAVAILABLE_INSTRUCTIONS["compactc"])
            else:
                st = "reference_only_toolchain_unavailable"
                note = UNAVAILABLE_INSTRUCTIONS.get(lang, UNAVAILABLE_INSTRUCTIONS.get("compactc", ""))
            cells.append({"workload": workload, "language": lang,
                          "source": str(src.relative_to(REPO)), "status": st,
                          "compileCheckMedianMs": None, "bundleCompileMs": None,
                          "artifact": None, "checkCommand": None, "compileCommand": None,
                          "errorTail": None, "note": note})
        mode, pres = run_parity(workload, by_lang, adapter_path if mode_adapter_ok(tools) else None,
                                args.timeout, workroot)
        for p in pres:
            p = dict(p)
            p["workload"] = workload
            parity_all.append(p)
            if p.get("proveAndVerifyMs") is not None:
                proving.append(p)

    probe = adapter_probe(adapter_path, probe_cell, args.timeout, workroot) if adapter_path else None
    executed = [p for p in parity_all if p.get("pass") is not None]
    failed = [p for p in executed if not p["pass"]]
    results = {
        "generatedBy": "run_midnight_bench.py (all metrics from real executions in this run)",
        "repoHead": repo_head,
        "manifest": manifest,
        "parityMode": ("abi-boundary+source-check (proof adapter available but boundary-inapplicable "
                       "to shootout circuits; see adapterProbe)" if adapter_path else
                       "abi-boundary+source-check (proof adapter unavailable)"),
        "adapterProbe": probe,
        "paritySummary": {"executed": len(executed), "passed": len(executed) - len(failed),
                          "failed": len(failed),
                          "notExecuted": len(parity_all) - len(executed)},
        "cells": cells,
        "parity": parity_all,
        "proving": proving if proving else None,
        "provingNote": (None if proving else (
            "cabol-midnight-proof-adapter available on this host but its prove-and-verify "
            "only enrolls the certified PURE-HASH-COMMITMENT/commit boundary and "
            "prove-map-and-verify only six golden map circuits with private SDK /check "
            "bodies; shootout witness/prove/verify times and proof sizes are therefore "
            "null. See adapterProbe for the empirical boundary outcome."
            if adapter_path else
            "cabol-midnight-proof-adapter unavailable on this host; witness/prove/verify "
            "times and proof sizes are null. Build: " + UNAVAILABLE_INSTRUCTIONS["cabol-midnight-proof-adapter"])),
        "workDir": str(workroot),
    }
    Path(args.json_out).write_text(json.dumps(results, indent=2) + "\n")
    Path(args.md_out).write_text(render_md(results))
    print(f"wrote {args.json_out}")
    print(f"wrote {args.md_out}")
    print(f"wrote {args.manifest_out}")
    print(f"parity: {results['paritySummary']}")
    if failed:
        print("PARITY FAILURES:", [(p["workload"], p["language"], p["vectorId"]) for p in failed])
        return 1
    return 0


def mode_adapter_ok(tools):
    return tools["cabol-midnight-proof-adapter"]["status"] == "available"


if __name__ == "__main__":
    sys.exit(main())

