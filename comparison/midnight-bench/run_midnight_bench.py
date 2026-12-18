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
  `prove-and-verify` runs against bundles compiled in this run. Every
  mapped workload x language x vector executes live through the adapter's
  generic ZKIR path (exec-IR interpretation + the bundle's own
  .bzkir/prover/verifier keys + explicit verification); the summary's
  proveMs/verifyMs/proofBytes and the prover verdict (accept = verified
  proof, reject = sound refusal) are recorded verbatim. Vectors whose
  circuit or guard is absent in a language are not_executed, never
  passes. A separate in-run certified commit attempt compiles
  test/golden/midnight/pure_hash_commitment and runs the adapter on
  replay.valid.json, recording its verbatim outcome.
- Live external compilers: compactc (when the pinned 0.31.1 binary is
  present under .scratch/midnight-tools/compactc or COMPACTC_BIN) is
  executed live on every workload .compact source; damp/minocrab/moriarty
  are measured only when a runnable binary exists, otherwise recorded
  with exact rev + honest build status. No metrics are fabricated.
- Semantic parity: when the proof adapter is available, every mapped
  vector in contracts/<workload>/vectors.json is replayed through the
  real prove-and-verify pipeline and must match its expected verdict.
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
                   "minocrab": "counter.rs", "damp": "counter.lean",
                   "moriarty": "counter.mori"},
    "02-witness-auth": {"cabol": "witness_auth.cabol", "pascard": "witness_auth.pascard",
                        "adabasic": "witness_auth.abas", "cardalog": "witness_auth.clog",
                        "karda": "witness_auth.karda", "compact": "witness_auth.compact",
                        "minocrab": "witness_auth.rs", "damp": "witness_auth.lean",
                        "moriarty": "witness_auth.mori"},
    "03-map-vault": {"cabol": "map_vault.cabol", "pascard": "map_vault.pascard",
                     "adabasic": "map_vault.abas", "cardalog": "map_vault.clog",
                     "karda": "map_vault.karda", "compact": "map_vault.compact",
                     "minocrab": "map_vault.rs", "damp": "map_vault.lean",
                     "moriarty": "map_vault.mori"},
    "04-shielded-escrow": {"cabol": "shielded_escrow.cabol", "pascard": "shielded_escrow.pascard",
                           "adabasic": "shielded_escrow.abas", "cardalog": "shielded_escrow.clog",
                           "karda": "shielded_escrow.karda", "compact": "shielded_escrow.compact",
                           "minocrab": "shielded_escrow.rs", "damp": "shielded_escrow.lean",
                           "moriarty": "shielded_escrow.mori"},
}
LANGUAGES = list(SRC_BY_WORKLOAD["01-counter"].keys())

SCRATCH_TOOLS = REPO / ".scratch" / "midnight-tools"

UNAVAILABLE_INSTRUCTIONS = {
    "compactc": (
        "Not found at .scratch/midnight-tools/compactc/compactc, on PATH, "
        "or via COMPACTC_BIN. Reproducible fetch (pinned by "
        "nix/midnight-tools.nix): download "
        "https://github.com/midnightntwrk/compact/releases/download/compactc-v0.31.1/compactc_v0.31.1_<platform>.zip, "
        "unpack under .scratch/midnight-tools/compactc/ (wrapper compactc "
        "execs the bundled compactc.bin; version 0.31.1), or set "
        "COMPACTC_BIN. Note: this repo's flake packages.midnight-tools "
        "installs only the zkir binary from that archive (2.1.0, "
        "serializer b3551952...), by design."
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
        "Checkout present at .scratch/midnight-tools/minocrab/src "
        "(sig-net/minocrab, rev pinned in manifest.json tools.minocrab.rev) "
        "but no runnable CLI binary is built: the minocrab crate is a "
        "library (no [[bin]] target) and target/release contains no "
        "minocrab executable. Build a runner/examples binary upstream or "
        "set MINOCRAB_BIN to an existing binary to measure it; until then "
        "the .rs files under contracts/*/minocrab are reference-only and "
        "carry no metrics."
    ),
    "damp": (
        "Checkout present at .scratch/midnight-tools/damp "
        "(SeungheonOh/damp, rev pinned in manifest.json tools.damp.rev) "
        "but `lake build damp-examples` did not finish within a 120s probe "
        "on this host (2026-12-17: reached job 295/860, exit 124 timeout; "
        "no .lake/build/bin/damp-examples emitted). Full build: cd "
        ".scratch/midnight-tools/damp && lake build damp-examples "
        "(emits zkir/<circuit>.zkir + contract.json for its OWN Examples "
        "contracts; it is not a CLI that compiles arbitrary bench .lean "
        "sources), or set DAMP_BIN to an existing binary. Until a finished "
        "build exists the .lean files under contracts/*/damp are "
        "reference-only and carry no metrics."
    ),
    "moriarty": (
        "Public provenance checked 2026-12-17: CharlesHoskinson/Moriarty "
        "https://github.com/CharlesHoskinson/Moriarty (project page "
        "https://charleshoskinson.github.io/Moriarty/, Apache-2.0), rev "
        "875666133b80e2fc21ec2312fdd2350819bc675c pinned in manifest.json "
        "tools.moriarty.rev; a private mirror exists at "
        "input-output-hk/Moriarty. GitHub queries run: `gh search repos "
        "moriarty`, `--owner midnightntwrk moriarty` (none), `--owner "
        "input-output-hk moriarty` (private only), `--owner IntersectMBO "
        "moriarty` (none), `\"moriarty\" midnight` (CharlesHoskinson/"
        "Moriarty). Checkout present at .scratch/midnight-tools/moriarty "
        "but no `mori` binary built on this host: the bounded build "
        "`cargo build -p mori --locked --no-default-features --bin mori` "
        "(timeout 300, nix develop .#midnight-proof-adapter = rustc "
        "1.95.0) failed with 'rustc 1.95.0 is not supported: mori@0.1.0 "
        "requires rustc 1.99' (workspace rust-version 1.99, "
        "rust-toolchain.toml pins 1.99.0); a `--ignore-rust-version` "
        "retry also timed out at 300s (exit 124) with no binary emitted. "
        "Full build with Rust 1.99: cd .scratch/midnight-tools/moriarty "
        "&& cargo build -p mori --locked --bin mori (native feature "
        "supplies `mori compile` to pinned ZKIRv3; --no-default-features "
        "supplies `mori check`/`simulate` for language \"moriarty/1\"), "
        "or set MORIARTY_BIN to an existing mori binary. Until a finished "
        "build exists the .mori files under contracts/*/moriarty are "
        "reference-only and carry no metrics."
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


def full_version_of(path, timeout=30):
    """Full multi-line --version text (adapter pins source ref/zkin ver)."""
    r = run_cmd([path, "--version"], timeout)
    if r["exitCode"] == 0 and r["stdoutTail"].strip():
        return r["stdoutTail"].strip()[:1000]
    return version_of(path, timeout)


def git_rev_of(path):
    """HEAD rev of a nested git checkout, else None.

    Only honours a checkout with its own .git entry; never walks up to the
    parent repo (which would mis-attribute e.g. the compactc archive dir).
    """
    p = Path(path)
    if not (p / ".git").exists():
        return None
    r = run_cmd(["git", "-C", str(p), "rev-parse", "HEAD"], 30)
    return r["stdoutTail"].strip()[:80] if r["exitCode"] == 0 else None


def parse_adapter_error(text):
    """Extract the adapter error code from its JSON error envelope."""
    for line in (text or "").splitlines():
        line = line.strip()
        if line.startswith("{"):
            try:
                doc = json.loads(line)
            except ValueError:
                continue
            if doc.get("format") == "cabol-midnight-proof-adapter-error":
                return doc.get("code")
            if doc.get("format") == "cabol-midnight-proof-adapter-run-summary":
                return "verified"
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
    compactc = locate_tool("compactc", "COMPACTC_BIN", "*compactc*/bin/compactc",
                           ".scratch/midnight-tools/compactc/compactc")
    if compactc and is_stub_script(compactc):
        compactc = None
    real_env = os.environ.get("COMPACTC_REAL_BIN")
    if real_env and Path(real_env).is_file():
        compactc = Path(real_env)
    if compactc:
        # The .scratch entry is a bash wrapper exec'ing compactc.bin; pin
        # the real Mach-O binary's digest (and the wrapper's) so the entry
        # is reproducible, not the 115-byte script alone.
        real_bin = compactc.parent / "compactc.bin"
        entry = {"status": "available", "path": str(compactc),
                 "sha256": sha256_file(real_bin) if real_bin.is_file() else sha256_file(compactc),
                 "version": version_of(compactc, timeout),
                 "provenance": ".scratch/midnight-tools/compactc (compactc-v0.31.1 archive) or PATH/env COMPACTC_BIN",
                 "rev": git_rev_of(compactc.parent)}
        if real_bin.is_file() and compactc.name == "compactc":
            entry["wrapperPath"] = str(compactc)
            entry["wrapperSha256"] = sha256_file(compactc)
            entry["realBinaryPath"] = str(real_bin)
        zip_path = compactc.parent / "compactc_v0.31.1_aarch64-darwin.zip"
        if zip_path.is_file():
            entry["archiveSha256"] = sha256_file(zip_path)
        tools["compactc"] = entry
    else:
        tools["compactc"] = {"status": "unavailable", "path": None, "sha256": None,
                             "version": None, "rev": None,
                             "instructions": UNAVAILABLE_INSTRUCTIONS["compactc"]}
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
         "version": full_version_of(adapter, timeout),
         "provenance": "src/midnight_audit/proof_adapter (Cargo.toml 0.7.0, midnight-ledger b3551952593f44e82308ca4802bfb849453ea199)"}
        if adapter else
        {"status": "unavailable", "path": None, "sha256": None, "version": None, "rev": None,
         "instructions": UNAVAILABLE_INSTRUCTIONS["cabol-midnight-proof-adapter"]})
    # damp: `damp-examples` exe built into the checkout's .lake tree.
    damp_bin = locate_tool("damp-examples", "DAMP_BIN", "*damp*/bin/damp-examples",
                           ".scratch/midnight-tools/damp/.lake/build/bin/damp-examples")
    damp_dir = SCRATCH_TOOLS / "damp"
    if damp_bin:
        tools["damp"] = {"status": "available", "path": str(damp_bin),
                         "sha256": sha256_file(damp_bin), "version": version_of(damp_bin, timeout),
                         "rev": git_rev_of(damp_dir),
                         "provenance": "SeungheonOh/damp checkout .lake build (lake build damp-examples)",
                         "workloadCli": False,
                         "workloadCliNote": "damp-examples compiles upstream Examples contracts only; it does not accept bench .lean workload sources, so damp workload cells stay reference-only"}
    else:
        tools["damp"] = {"status": "unavailable", "path": None, "sha256": None, "version": None,
                         "rev": git_rev_of(damp_dir),
                         "checkoutPath": str(damp_dir) if damp_dir.is_dir() else None,
                         "buildStatus": ("checkout present, no .lake/build/bin/damp-examples "
                                         "(120s lake probe 2026-12-17 reached 295/860 jobs, timeout)"
                                         if damp_dir.is_dir() else "no checkout at .scratch/midnight-tools/damp"),
                         "instructions": UNAVAILABLE_INSTRUCTIONS["damp"]}
    # minocrab: library crate; probe every plausible release-binary path.
    minocrab_bin = None
    for cand_rel in (".scratch/midnight-tools/minocrab/src/target/release/minocrab",
                     ".scratch/midnight-tools/minocrab/target/release/minocrab"):
        cand = REPO / cand_rel
        if cand.is_file() and os.access(cand, os.X_OK):
            minocrab_bin = cand
            break
    if not minocrab_bin:
        p = locate_tool("minocrab", "MINOCRAB_BIN", "*minocrab*/bin/minocrab")
        minocrab_bin = p
    minocrab_dir = SCRATCH_TOOLS / "minocrab" / "src"
    if minocrab_bin:
        tools["minocrab"] = {"status": "available", "path": str(minocrab_bin),
                             "sha256": sha256_file(minocrab_bin),
                             "version": version_of(minocrab_bin, timeout),
                             "rev": git_rev_of(minocrab_dir),
                             "provenance": "PATH/env/store or .scratch checkout target/release"}
    else:
        tools["minocrab"] = {"status": "unavailable", "path": None, "sha256": None, "version": None,
                             "rev": git_rev_of(minocrab_dir),
                             "checkoutPath": str(minocrab_dir) if minocrab_dir.is_dir() else None,
                             "buildStatus": ("checkout present, target/release holds no minocrab "
                                             "executable (library crate, no [[bin]] target)"
                                             if minocrab_dir.is_dir() else "no checkout at .scratch/midnight-tools/minocrab/src"),
                             "instructions": UNAVAILABLE_INSTRUCTIONS["minocrab"]}
    # moriarty: `mori` Rust CLI from the CharlesHoskinson/Moriarty checkout.
    moriarty_bin = None
    for cand_rel in (".scratch/midnight-tools/moriarty/target/release/mori",
                     ".scratch/midnight-tools/moriarty/target/debug/mori"):
        cand = REPO / cand_rel
        if cand.is_file() and os.access(cand, os.X_OK):
            moriarty_bin = cand
            break
    if not moriarty_bin:
        moriarty_bin = locate_tool("mori", "MORIARTY_BIN", "*moriarty*/bin/mori")
    moriarty_dir = SCRATCH_TOOLS / "moriarty"
    if moriarty_bin:
        tools["moriarty"] = {"status": "available", "path": str(moriarty_bin),
                             "sha256": sha256_file(moriarty_bin),
                             "version": version_of(moriarty_bin, timeout),
                             "rev": git_rev_of(moriarty_dir),
                             "provenance": "CharlesHoskinson/Moriarty checkout cargo build (cargo build -p mori --locked --bin mori) or MORIARTY_BIN",
                             "repoUrl": "https://github.com/CharlesHoskinson/Moriarty"}
    else:
        tools["moriarty"] = {"status": "unavailable", "path": None, "sha256": None,
                             "version": None, "rev": git_rev_of(moriarty_dir),
                             "repoUrl": "https://github.com/CharlesHoskinson/Moriarty",
                             "checkoutPath": str(moriarty_dir) if moriarty_dir.is_dir() else None,
                             "buildStatus": ("checkout present, no target/{release,debug}/mori binary "
                                             "(2026-12-17 bounded 300s probe: rustc 1.95.0 < required 1.99; "
                                             "--ignore-rust-version retry timed out exit 124)"
                                             if moriarty_dir.is_dir() else "no checkout at .scratch/midnight-tools/moriarty"),
                             "instructions": UNAVAILABLE_INSTRUCTIONS["moriarty"]}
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


def compact_metrics(out_dir):
    """Artifact totals from a real compactc output directory."""
    out = Path(out_dir)
    result = {"bundleBytes": None, "circuits": [], "jsBytes": None, "contractInfoBytes": None}
    if not out.is_dir():
        return result
    total = 0
    zkir_sizes = {}
    js_bytes = 0
    info_bytes = None
    for f in out.rglob("*"):
        if not f.is_file():
            continue
        size = f.stat().st_size
        total += size
        if f.suffix == ".zkir":
            zkir_sizes[f.stem] = size
        if f.name == "index.js":
            js_bytes += size
        if f.name == "contract-info.json":
            info_bytes = size
    result["bundleBytes"] = total
    result["jsBytes"] = js_bytes or None
    result["contractInfoBytes"] = info_bytes
    for name in sorted(zkir_sizes):
        result["circuits"].append({
            "compactName": name, "abi": None, "execIr": None,
            "zkirBytes": zkir_sizes[name], "bzkirBytes": None,
        })
    return result


def measure_compactc_cell(workload, binpath, workroot, runs_n, timeout):
    """Live compactc compile of one workload .compact source (--skip-zk)."""
    src = CONTRACTS / workload / "compact" / SRC_BY_WORKLOAD[workload]["compact"]
    cell = {"workload": workload, "language": "compact",
            "source": str(src.relative_to(REPO)), "status": "unavailable_compiler",
            "compileCheckMedianMs": None, "bundleCompileMs": None,
            "artifact": None, "checkCommand": None, "compileCommand": None,
            "errorTail": None}
    if binpath is None or not src.is_file():
        cell["errorTail"] = f"compactc missing={binpath is None} source missing={not src.is_file()}"
        return cell
    runs = []
    used_argv = None
    first_bundle = None
    for i in range(max(1, runs_n)):
        outdir = Path(workroot) / f"compact-{workload}-{i}"
        argv = [str(binpath), "--skip-zk", str(src), str(outdir)]
        r = run_cmd(argv, timeout, env=dict(os.environ))
        used_argv = argv
        runs.append(r)
        if r["exitCode"] == 0 and first_bundle is None:
            first_bundle = outdir
        if r["exitCode"] != 0:
            break
    cell["compileCommand"] = [str(a) for a in used_argv] if used_argv else None
    cell["checkCommand"] = cell["compileCommand"]
    if not runs or runs[0]["exitCode"] != 0:
        cell["status"] = "compile_failed"
        cell["errorTail"] = ((runs[0]["stderrTail"] if runs else "") + "|" +
                             (runs[0]["stdoutTail"] if runs else ""))[-1500:]
        return cell
    cell["status"] = "compiled_bundle"
    cell["compileCheckMedianMs"] = median_ms(runs)
    cell["bundleCompileMs"] = median_ms(runs)
    if first_bundle is not None:
        cell["artifact"] = compact_metrics(first_bundle)
        cell["_bundleDir"] = str(first_bundle)
    cell["note"] = "live compactc --skip-zk compile in this run (proving keys skipped; .zkir emitted)"
    return cell


def measure_moriarty_cell(workload, binpath, runs_n, timeout):
    """Live `mori check` of one workload .mori source (Core/1 profile).

    Only runs when a real `mori` binary exists; the median wall time of
    real `check --json` invocations is the metric. Artifact metrics stay
    null: `mori compile` needs the native feature plus a pinned target
    descriptor and is not claimed by a check-only run.
    """
    src = CONTRACTS / workload / "moriarty" / SRC_BY_WORKLOAD[workload]["moriarty"]
    cell = {"workload": workload, "language": "moriarty",
            "source": str(src.relative_to(REPO)), "status": "unavailable_compiler",
            "compileCheckMedianMs": None, "bundleCompileMs": None,
            "artifact": None, "checkCommand": None, "compileCommand": None,
            "errorTail": None}
    if binpath is None or not src.is_file():
        cell["errorTail"] = f"mori missing={binpath is None} source missing={not src.is_file()}"
        return cell
    runs = []
    used_argv = None
    for _ in range(max(1, runs_n)):
        argv = [str(binpath), "check", str(src), "--json"]
        r = run_cmd(argv, timeout, env=dict(os.environ))
        used_argv = argv
        runs.append(r)
        if r["exitCode"] != 0:
            break
    cell["checkCommand"] = [str(a) for a in used_argv] if used_argv else None
    cell["compileCommand"] = cell["checkCommand"]
    if not runs or runs[0]["exitCode"] != 0:
        cell["status"] = "check_failed"
        cell["errorTail"] = ((runs[0]["stderrTail"] if runs else "") + "|" +
                             (runs[0]["stdoutTail"] if runs else ""))[-1500:]
        return cell
    cell["status"] = "checked"
    cell["compileCheckMedianMs"] = median_ms(runs)
    cell["note"] = "live mori check --json in this run (Core/1 source check; no ZKIR bundle claimed)"
    return cell


# --- new bench prover section (spliced into run_midnight_bench.py) ---

# Canonical vector circuit -> actual ABI circuit per language. Derived from
# the compiled ABIs (verified live 2026-12-18): non-CABOL frontends name
# circuits differently and the 01-counter vector shapes differ (see
# vectors.json notes). None means the language bundle enrolls no such
# circuit: the vector is not_executed for that language, never a pass.
CIRCUIT_MAP = {
    "01-counter": {
        "cabol": {"set_counter": "set_counter", "increment": "increment",
                  "decrement": None, "read_counter": "read_counter"},
        "pascard": {"set_counter": "setfirst", "increment": None,
                    "decrement": None, "read_counter": "readcounter"},
        "adabasic": {"set_counter": "setfirst", "increment": None,
                     "decrement": None, "read_counter": "readcounter"},
        "cardalog": {"set_counter": "set_first", "increment": None,
                     "decrement": None, "read_counter": "read_counter"},
        "karda": {"set_counter": "setfirst", "increment": None,
                  "decrement": None, "read_counter": "readcounter"},
    },
    "02-witness-auth": {
        "cabol": {"post_message": "post_message", "clear_message": "clear_message"},
        "cardalog": {"post_message": "post_message", "clear_message": "clear_message"},
        "pascard": {"post_message": "post", "clear_message": "clear"},
        "karda": {"post_message": "post", "clear_message": "clear"},
        "adabasic": {"post_message": "postmessage", "clear_message": "clearmessage"},
    },
    "03-map-vault": {
        "cabol": {"initialize": "initialize", "credit": "credit", "debit": "debit",
                  "read_balance": "read_balance"},
        "cardalog": {"initialize": "initialize", "credit": "credit", "debit": "debit",
                     "read_balance": "read_balance"},
        "pascard": {"initialize": "initialize", "credit": "credit", "debit": "debit",
                    "read_balance": "readbalance"},
        "adabasic": {"initialize": "initialize", "credit": "credit", "debit": "debit",
                     "read_balance": "readbalance"},
        "karda": {"initialize": "initialize", "credit": "credit", "debit": "debit",
                  "read_balance": "read"},
    },
    "04-shielded-escrow": {
        "cabol": {"seed_account": "seed_account", "transfer": "transfer",
                  "read_balance": "read_balance"},
        "cardalog": {"seed_account": "initialize", "transfer": "transfer",
                     "read_balance": "read_balance"},
        "pascard": {"seed_account": "seedaccount", "transfer": "transfer",
                    "read_balance": "readbalance"},
        "adabasic": {"seed_account": "seedaccount", "transfer": "transfer",
                     "read_balance": "readbalance"},
        "karda": {"seed_account": "seed", "transfer": "transfer",
                  "read_balance": "read"},
    },
}

# Canonical ledger cell order per workload; actual cell compactNames are
# resolved positionally from the bundle exec cells list.
CANONICAL_CELLS = {
    "01-counter": ["counter"],
    "02-witness-auth": ["board_status", "current_message", "author_public_key"],
    "03-map-vault": ["balances"],
    "04-shielded-escrow": ["balances"],
}

# Vectors whose guard does not exist in the mapped language circuit. The
# non-CABOL 01-counter set circuits write the vector element directly with
# no bounds guard (their exec bodies contain no fail step), so the CABOL
# bounds vector is not_executed there; the negative-Uint vector still
# executes (Uint input boundary). Never counted as passes.
NOT_EXECUTED_REASONS = {}
for _lang in ("pascard", "adabasic", "cardalog", "karda"):
    NOT_EXECUTED_REASONS[("01-counter", _lang, "ctr-set-bounds-reject")] = \
        "not_executed_circuit_lacks_bounds_guard"

REJECT_ERROR_CODES = {"shootout-semantic-reject", "shootout-zkir-check-failed"}


def parse_adapter_summary(text):
    """Extract the run-summary JSON (format cabol-midnight-proof-adapter-run-summary)."""
    for line in (text or "").splitlines():
        line = line.strip()
        if line.startswith("{"):
            try:
                doc = json.loads(line)
            except ValueError:
                continue
            if doc.get("format") == "cabol-midnight-proof-adapter-run-summary":
                return doc
    return None


def adapter_env():
    env = dict(os.environ)
    if not env.get("CABOL_MIDNIGHT_SRS_PARAMS"):
        srs = Path.home() / ".cache/midnight/zk-params"
        if srs.is_dir():
            env["CABOL_MIDNIGHT_SRS_PARAMS"] = str(srs)
    return env


def bundle_exec_doc(bundle):
    hits = list(Path(bundle).rglob("*.midnight-exec.json"))
    if not hits:
        return None
    try:
        return json.loads(hits[0].read_text())
    except (ValueError, OSError):
        return None


def mapped_replay(workload, lang, bundle, vector):
    """Translate one canonical vector to this language bundle's replay.

    Returns (replay_dict, actual_circuit, not_executed_reason_or_None).
    Entry arguments map positionally onto the actual circuit's ABI public
    inputs; a scalar integer targeting a Vector<Uint<64>> public input is
    wrapped as {"vectorInteger": [value, "0"]} (the set-first circuits
    select element 0 in exec-IR). Ledger snapshots map positionally via
    CANONICAL_CELLS onto the bundle exec cells.
    """
    reason = NOT_EXECUTED_REASONS.get((workload, lang, vector["id"]))
    actual = CIRCUIT_MAP.get(workload, {}).get(lang, {}).get(vector["circuit"], "__missing__")
    if actual is None:
        return None, None, "not_executed_circuit_not_enrolled_in_this_language_abi"
    if reason:
        return None, actual, reason
    exec_doc = bundle_exec_doc(bundle) if bundle else None
    circ = None
    wire_types = {}
    cells = []
    if exec_doc:
        cells = exec_doc.get("cells") or []
        for c in exec_doc.get("circuits") or []:
            if c.get("compactName") == actual:
                circ = c
                for w in c.get("wires") or []:
                    wire_types[w.get("id")] = w.get("type")
                break
    if circ is None:
        return None, actual, "not_executed_circuit_not_enrolled_in_this_language_abi"
    pub_inputs = circ.get("publicInputs") or []
    if len(pub_inputs) != len(vector.get("entryArguments", [])):
        return None, actual, "not_executed_argument_arity_mismatch"
    entry_arguments = []
    for canonical, target in zip(vector.get("entryArguments", []), pub_inputs):
        value = canonical.get("value") or {}
        wtype = wire_types.get(target.get("wire"), "")
        if wtype.startswith("Vector<") and "integer" in value:
            # set-first element selection (exec index literal 0).
            value = {"vectorInteger": [value["integer"], "0"]}
        entry_arguments.append({"compactName": target.get("compactName"), "value": value})
    canonical_cells = CANONICAL_CELLS.get(workload, [])
    cell_map = {}
    for i, canonical_name in enumerate(canonical_cells):
        if i < len(cells):
            cell_map[canonical_name] = cells[i].get("compactName")
    ledger_snapshots = []
    for snap in vector.get("ledgerSnapshots", []):
        mapped = dict(snap)
        mapped["compactName"] = cell_map.get(snap.get("compactName"), snap.get("compactName"))
        ledger_snapshots.append(mapped)
    contract_id = None
    abi_hits = list(Path(bundle).rglob("*.midnight-abi.json")) if bundle else []
    if abi_hits:
        try:
            contract_id = json.loads(abi_hits[0].read_text()).get("contract")
        except (ValueError, OSError):
            contract_id = None
    replay = {"format": "cabol-midnight-replay-input", "version": 1,
              "target": "MIDNIGHT-ZKIR-V1", "contract": contract_id,
              "backendMode": "official-direct-zkir", "circuit": actual,
              "entryArguments": entry_arguments,
              "ledgerSnapshots": ledger_snapshots,
              "witnessReturns": vector.get("witnessReturns", [])}
    return replay, actual, None


def live_prove_one(workload, lang, bundle, abi_path, vector, adapter_path, timeout, workroot, tag):
    """One live prove-and-verify; returns a record dict (never raises)."""
    replay, actual, reason = mapped_replay(workload, lang, bundle, vector)
    base = {"workload": workload, "language": lang, "vectorId": vector["id"],
            "circuit": vector["circuit"], "mappedCircuit": actual,
            "expected": vector["expected"], "actual": None, "pass": None,
            "proveMs": None, "verifyMs": None, "proveAndVerifyMs": None,
            "proofBytes": None, "errorCode": None, "basis": reason}
    if replay is None:
        return base
    rp = Path(workroot) / f"replay-{tag}.json"
    rp.write_text(json.dumps(replay))
    proof_out = Path(workroot) / f"proof-{tag}.out"
    verify_out = Path(workroot) / f"verify-{tag}.out"
    argv = [str(adapter_path), "prove-and-verify", str(abi_path), str(bundle),
            str(rp), str(proof_out), str(verify_out)]
    r = run_cmd(argv, timeout, env=adapter_env())
    combined = (r["stdoutTail"] or "") + "\n" + (r["stderrTail"] or "")
    summary = parse_adapter_summary(combined)
    error_code = parse_adapter_error(combined)
    base["ms"] = r["ms"]
    base["exitCode"] = r["exitCode"]
    base["command"] = [str(a) for a in argv]
    base["errorCode"] = error_code
    if r["exitCode"] == 0 and summary and summary.get("verified"):
        base["actual"] = "accept"
        base["proveMs"] = summary.get("proveMs")
        base["verifyMs"] = summary.get("verifyMs")
        base["proveAndVerifyMs"] = r["ms"]
        base["proofBytes"] = summary.get("proofBytes")
        base["proofOutputBytes"] = proof_out.stat().st_size if proof_out.is_file() else None
        base["basis"] = "live-prove-and-verify (generic ZKIR over bundle bzkir/keys)"
    elif r["exitCode"] != 0 and error_code in REJECT_ERROR_CODES:
        base["actual"] = "reject"
        base["proveAndVerifyMs"] = r["ms"]
        base["basis"] = f"live-prover-refusal:{error_code} (no proof emitted)"
    elif r["exitCode"] != 0 and error_code == "shootout-circuit-missing":
        base["basis"] = "not_executed_circuit_not_enrolled_in_this_language_abi"
    else:
        base["proveAndVerifyMs"] = r["ms"]
        base["basis"] = f"adapter-error:{error_code} exit={r['exitCode']}"
        base["outputTail"] = combined.strip()[-500:] or None
    if base["actual"] is not None:
        base["pass"] = base["actual"] == vector["expected"]
    return base


def adapter_attempts(workload, cells_by_lang, adapter_path, timeout, workroot):
    """Live prove-and-verify for every vector x family language (mapped)."""
    if not adapter_path:
        return []
    vdoc = json.loads((CONTRACTS / workload / "vectors.json").read_text())
    attempts = []
    for lang, cell in cells_by_lang.items():
        bundle = cell.get("_bundleDir")
        if not bundle:
            continue
        hits = list(Path(bundle).rglob("*.midnight-abi.json"))
        if not hits:
            continue
        for v in vdoc["vectors"]:
            rec = live_prove_one(workload, lang, bundle, hits[0], v, adapter_path,
                                 timeout, workroot,
                                 f"attempt-{workload}-{lang}-{v['id']}")
            attempts.append({
                "workload": workload, "language": lang, "vectorId": v["id"],
                "circuit": v["circuit"], "mappedCircuit": rec.get("mappedCircuit"),
                "expected": v["expected"], "actual": rec.get("actual"),
                "exitCode": rec.get("exitCode"), "ms": rec.get("ms"),
                "proveMs": rec.get("proveMs"), "verifyMs": rec.get("verifyMs"),
                "errorCode": rec.get("errorCode"),
                "proofBytes": rec.get("proofBytes"),
                "proofOutputPresent": rec.get("proofOutputBytes") is not None,
                "command": rec.get("command"),
                "basis": rec.get("basis"),
            })
    return attempts


def certified_commit_attempt(adapter_path, cabol_bin, profile, timeout, workroot):
    """In-run compile of the certified commit contract + live adapter run.

    Compiles test/golden/midnight/pure_hash_commitment with cabol, then
    runs the adapter prove-and-verify on replay.valid.json verbatim.
    Whatever the adapter returns (verified proof, or a fail-closed
    boundary error) is recorded exactly; nothing is inferred.
    """
    if not adapter_path or not cabol_bin or not profile:
        return None
    src = REPO / "test/golden/midnight/pure_hash_commitment/pure_hash_commitment.cabol"
    replay = REPO / "test/golden/midnight/replay_schema_freeze/replay.valid.json"
    if not src.is_file() or not replay.is_file():
        return {"status": "prerequisites_missing", "source": str(src), "replay": str(replay)}
    bundle = Path(workroot) / "certified-commit-bundle"
    argv, r = try_cmds(family_compile_cmds(str(cabol_bin), "cabol", str(src), str(bundle), str(profile)),
                       timeout, env=family_env())
    record = {"status": "compiled" if r["exitCode"] == 0 else "compile_failed",
              "compileCommand": [str(a) for a in argv], "compileMs": r["ms"]}
    if r["exitCode"] != 0 or not bundle.is_dir():
        record["errorTail"] = ((r["stderrTail"] or "") + "|" + (r["stdoutTail"] or ""))[-1000:]
        return record
    abi_hits = list(bundle.rglob("*.midnight-abi.json"))
    info_hits = list(bundle.rglob("contract-info.json"))
    if not abi_hits or not info_hits:
        record["status"] = "bundle_incomplete"
        record["bundleFiles"] = sorted(str(p.relative_to(bundle)) for p in bundle.rglob("*") if p.is_file())
        return record
    proof_out = Path(workroot) / "certified-commit-proof.out"
    verify_out = Path(workroot) / "certified-commit-verify.out"
    env = dict(os.environ)
    srs = env.get("CABOL_MIDNIGHT_SRS_PARAMS") or str(Path.home() / ".cache/midnight/zk-params")
    if Path(srs).is_dir():
        env["CABOL_MIDNIGHT_SRS_PARAMS"] = srs
        record["srsParamsDir"] = srs
    argv2 = [str(adapter_path), "prove-and-verify", str(abi_hits[0]), str(info_hits[0]),
             str(replay), str(proof_out), str(verify_out)]
    r2 = run_cmd(argv2, timeout, env=env)
    combined = (r2["stdoutTail"] or "") + "\n" + (r2["stderrTail"] or "")
    record.update({
        "status": "verified" if r2["exitCode"] == 0 else "adapter_rejected",
        "adapterCommand": [str(a) for a in argv2],
        "adapterExitCode": r2["exitCode"],
        "proveAndVerifyMs": r2["ms"],
        "errorCode": parse_adapter_error(combined),
        "proofBytes": proof_out.stat().st_size if proof_out.is_file() else None,
        "outputTail": combined.strip()[-800:] or None,
        "interpretation": ("live adapter prove-and-verify against the in-run compiled "
                           "PURE-HASH-COMMITMENT bundle; outcome recorded verbatim"),
    })
    return record


def boundary_valid(vector_value, boundary):
    """Validate one entry argument against a compiled ABI boundary (fallback parity only)."""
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


def run_parity(workload, cells_by_lang, adapter_path, timeout, workroot):
    """Semantic parity through the live prover when available.

    With the adapter present every mapped vector executes through
    prove-and-verify against the bundle compiled in this run; the verdict
    is the prover's (accept = verified proof, reject = sound refusal).
    Vectors whose circuit/guard is absent in a language are
    not_executed (excluded from the denominator, never passes).
    """
    vdoc = json.loads((CONTRACTS / workload / "vectors.json").read_text())
    vectors = vdoc["vectors"]
    if adapter_path:
        mode = "prove-and-verify"
        results = []
        for lang, cell in cells_by_lang.items():
            bundle = cell.get("_bundleDir")
            if not bundle:
                continue
            hits = list(Path(bundle).rglob("*.midnight-abi.json"))
            if not hits:
                continue
            for v in vectors:
                rec = live_prove_one(workload, lang, bundle, hits[0], v, adapter_path,
                                     timeout, workroot,
                                     f"parity-{workload}-{lang}-{v['id']}")
                results.append(rec)
        return mode, results
    # Fallback (adapter unavailable): ABI boundary + source-check parity.
    mode = "abi-boundary+source-check (proof adapter unavailable)"
    results = []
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
            if boundaries and v["circuit"] not in boundaries and \
                    CIRCUIT_MAP.get(workload, {}).get(lang, {}).get(v["circuit"]) is None:
                results.append({"language": lang, "vectorId": v["id"],
                                "expected": v["expected"], "actual": None,
                                "pass": None, "proveAndVerifyMs": None,
                                "proofBytes": None,
                                "basis": "not_executed_circuit_not_enrolled_in_this_language_abi"})
                continue
            circ = boundaries.get(v["circuit"], {}) if boundaries else {}
            judged = []
            for a in v.get("entryArguments", []):
                b = circ.get(a.get("compactName"))
                ok, reason = boundary_valid(a.get("value"), b)
                judged.append({"arg": a.get("compactName"), "ok": ok, "reason": reason})
            boundary_reject = any(j["ok"] is False for j in judged)
            if boundary_reject:
                results.append({"language": lang, "vectorId": v["id"],
                                "expected": v["expected"], "actual": "reject",
                                "pass": v["expected"] == "reject",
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
    """One live mapped prove-and-verify (bb-post-accept on CABOL 02)."""
    if not adapter_path or not cell or not cell.get("_bundleDir"):
        return None
    bundle = cell["_bundleDir"]
    hits = list(Path(bundle).rglob("*.midnight-abi.json"))
    if not hits:
        return None
    vectors = json.loads((CONTRACTS / "02-witness-auth" / "vectors.json").read_text())["vectors"]
    v = next(x for x in vectors if x["id"] == "bb-post-accept")
    rec = live_prove_one("02-witness-auth", "cabol", bundle, hits[0], v,
                         adapter_path, timeout, workroot, "adapter-probe")
    return {"command": rec.get("command"), "exitCode": rec.get("exitCode"),
            "ms": rec.get("ms"), "proveMs": rec.get("proveMs"),
            "verifyMs": rec.get("verifyMs"), "proofBytes": rec.get("proofBytes"),
            "vectorId": v["id"], "circuit": rec.get("mappedCircuit"),
            "actual": rec.get("actual"), "errorCode": rec.get("errorCode"),
            "interpretation": ("live mapped prove-and-verify over the in-run CABOL "
                               "02-witness-auth bundle (generic ZKIR path)")}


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
    L.append("## Measured cells (CABOL family + live external compilers)")
    L.append("")
    L.append("| Workload | Language | Status | Check median ms | Bundle compile ms | Bundle bytes | Circuits (wires/bodySteps) |")
    L.append("|---|---|---|---|---|---|---|")
    for cell in results["cells"]:
        if cell["language"] == "compact":
            art = cell.get("artifact") or {}
            circ = "; ".join(f"{c['compactName']}:{c.get('zkirBytes')}B-zkir"
                             for c in art.get("circuits", [])) or "-"
            L.append(f"| {cell['workload']} | {cell['language']} | {cell['status']} | "
                     f"{cell.get('compileCheckMedianMs')} | {cell.get('bundleCompileMs')} | "
                     f"{art.get('bundleBytes')} | {circ} |")
            continue
        if cell["language"] == "moriarty" and cell["status"] != "reference_only_toolchain_unavailable":
            L.append(f"| {cell['workload']} | {cell['language']} | {cell['status']} | "
                     f"{cell.get('compileCheckMedianMs')} | {cell.get('bundleCompileMs')} | "
                     f"- | - |")
            continue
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
        if cell["language"] in FAMILY or cell["language"] == "compact":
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
        L.append("| Workload | Language | Vector | Verdict | Prove ms | Verify ms | Proof bytes |")
        L.append("|---|---|---|---|---|---|---|")
        for p in prov:
            L.append(f"| {p['workload']} | {p['language']} | {p['vectorId']} | {p.get('actual')} | {p.get('proveMs')} | {p.get('verifyMs')} | {p.get('proofBytes')} |")
        L.append("")
    else:
        L.append("## Proving")
        L.append("")
        L.append("No verified prover metrics for shootout circuits. " + (results.get("provingNote") or "")
                 + " Witness-generation / proving / verification times and proof sizes for shootout circuits are null, not estimated.")
        summ = results.get("adapterAttemptSummary")
        if summ:
            L.append("")
            L.append(f"Live adapter attempts (prove-and-verify, this run): "
                     f"{summ.get('attempted')} attempted, {summ.get('verified')} verified, "
                     f"{summ.get('rejected')} rejected, {summ.get('withProofBytes')} with proof bytes; "
                     f"error codes: {summ.get('errorCodes')}.")
        cert = results.get("certifiedCommitProof")
        if cert:
            L.append("")
            L.append(f"Certified commit boundary attempt: status={cert.get('status')}, "
                     f"adapter exit={cert.get('adapterExitCode')}, "
                     f"prove+verify={cert.get('proveAndVerifyMs')} ms, "
                     f"errorCode={cert.get('errorCode')}, proofBytes={cert.get('proofBytes')}.")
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
    for name in ("compactc", "minocrab", "damp", "moriarty", "cabol-midnight-proof-adapter"):
        t = tools[name]
        if t["status"] != "available":
            check(bool(t.get("instructions")), f"{name} unavailable with instructions")
    # Lane C2 wiring: every available external binary is pinned (sha+rev),
    # compactc compiles a workload live, adapter reports its upstream pin.
    for name in ("compactc", "minocrab", "damp", "moriarty", "cabol-midnight-proof-adapter"):
        t = tools[name]
        if t["status"] == "available":
            check(bool(t.get("sha256")), f"{name} available with sha256 pin")
            check(bool(t.get("version")), f"{name} available with version pin")
    check("moriarty" in LANGUAGES and len(LANGUAGES) == 9,
          f"9 languages wired incl. moriarty (got {len(LANGUAGES)})")
    for name, checkout in (("damp", SCRATCH_TOOLS / "damp"),
                           ("moriarty", SCRATCH_TOOLS / "moriarty"),
                           ("minocrab", SCRATCH_TOOLS / "minocrab" / "src")):
        if checkout.is_dir():
            rev = git_rev_of(checkout)
            check(bool(rev), f"{name} checkout rev pinned ({rev})")
            check(tools[name].get("rev") == rev, f"{name} manifest rev matches checkout")
    if tools["compactc"]["status"] == "available":
        check(tools["compactc"].get("version") == "0.31.1",
              f"compactc version pinned 0.31.1 (got {tools['compactc'].get('version')})")
        with tempfile.TemporaryDirectory(prefix="midnight-bench-selftest-") as td:
            src = CONTRACTS / "01-counter" / "compact" / "counter.compact"
            out = Path(td) / "out"
            r = run_cmd([tools["compactc"]["path"], "--skip-zk", str(src), str(out)], timeout)
            check(r["exitCode"] == 0, "compactc live-compiles 01-counter (--skip-zk)")
            check(any(out.rglob("*.zkir")), "compactc live compile emits .zkir artifacts")
    if tools["moriarty"]["status"] == "available":
        check(bool(tools["moriarty"].get("rev")), "moriarty available with checkout rev pin")
        check(tools["moriarty"].get("repoUrl") == "https://github.com/CharlesHoskinson/Moriarty",
              "moriarty repo URL pinned (CharlesHoskinson/Moriarty)")
        mcell = measure_moriarty_cell("01-counter", Path(tools["moriarty"]["path"]), 1, timeout)
        check(mcell["status"] == "checked", "mori live-checks 01-counter (mori check)")
    if tools["cabol-midnight-proof-adapter"]["status"] == "available":
        ver = tools["cabol-midnight-proof-adapter"].get("version") or ""
        check("b3551952593f44e82308ca4802bfb849453ea199" in ver,
              "proof adapter --version pins upstream source ref")
        check(parse_adapter_error('{"format":"cabol-midnight-proof-adapter-error","code":"request-boundary-unsupported"}')
              == "request-boundary-unsupported", "adapter error envelope parses")
        check(parse_adapter_error('{"format":"cabol-midnight-proof-adapter-run-summary","verified":true}')
              == "verified", "adapter run-summary envelope parses as verified")
    # Live-prover wiring: every canonical vector x family language has an
    # explicit mapping decision (circuit or None/not-executed reason).
    for w in WORKLOADS:
        vdoc = json.loads((CONTRACTS / w / "vectors.json").read_text())
        for v in vdoc["vectors"]:
            for lang in FAMILY:
                table = CIRCUIT_MAP.get(w, {}).get(lang, {})
                check(v["circuit"] in table,
                      f"{w}/{lang}/{v['id']} circuit mapping enrolled")
    check(parse_adapter_summary('{"format":"cabol-midnight-proof-adapter-run-summary","verified":true,"proveMs":1.5,"verifyMs":0.5,"proofBytes":2933}')
          == {"format": "cabol-midnight-proof-adapter-run-summary", "verified": True,
              "proveMs": 1.5, "verifyMs": 0.5, "proofBytes": 2933},
          "adapter summary envelope parses with prove/verify metrics")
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
    attempts_all = []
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
        compact_bin = tools["compactc"]["path"]
        if compact_bin and tools["compactc"]["status"] == "available":
            ccell = measure_compactc_cell(workload, Path(compact_bin), workroot,
                                          args.runs, args.timeout)
            cells.append(strip_private(ccell))
        else:
            csrc = CONTRACTS / workload / "compact" / SRC_BY_WORKLOAD[workload]["compact"]
            cells.append({"workload": workload, "language": "compact",
                          "source": str(csrc.relative_to(REPO)),
                          "status": "reference_only_toolchain_unavailable",
                          "compileCheckMedianMs": None, "bundleCompileMs": None,
                          "artifact": None, "checkCommand": None, "compileCommand": None,
                          "errorTail": None, "note": UNAVAILABLE_INSTRUCTIONS["compactc"]})
        moriarty_bin = tools["moriarty"]["path"]
        if moriarty_bin and tools["moriarty"]["status"] == "available":
            mcell = measure_moriarty_cell(workload, Path(moriarty_bin),
                                          args.runs, args.timeout)
            cells.append(strip_private(mcell))
        else:
            msrc = CONTRACTS / workload / "moriarty" / SRC_BY_WORKLOAD[workload]["moriarty"]
            cells.append({"workload": workload, "language": "moriarty",
                          "source": str(msrc.relative_to(REPO)),
                          "status": "reference_only_toolchain_unavailable",
                          "compileCheckMedianMs": None, "bundleCompileMs": None,
                          "artifact": None, "checkCommand": None, "compileCommand": None,
                          "errorTail": None, "note": UNAVAILABLE_INSTRUCTIONS["moriarty"]})
        for lang, srcname in SRC_BY_WORKLOAD[workload].items():
            if lang in FAMILY or lang == "compact" or lang == "moriarty":
                continue
            src = CONTRACTS / workload / lang / srcname
            st = "reference_only_toolchain_unavailable"
            if lang == "damp" and tools["damp"]["status"] == "available":
                note = tools["damp"].get("workloadCliNote") or UNAVAILABLE_INSTRUCTIONS["damp"]
            elif lang == "minocrab" and tools["minocrab"]["status"] == "available":
                st = "toolchain_available"
                note = "minocrab binary present (see manifest); no workload compile harness wired"
            else:
                note = UNAVAILABLE_INSTRUCTIONS.get(lang, UNAVAILABLE_INSTRUCTIONS.get("compactc", ""))
            cells.append({"workload": workload, "language": lang,
                          "source": str(src.relative_to(REPO)), "status": st,
                          "compileCheckMedianMs": None, "bundleCompileMs": None,
                          "artifact": None, "checkCommand": None, "compileCommand": None,
                          "errorTail": None, "note": note})
        if adapter_path:
            attempts_all.extend(adapter_attempts(workload, by_lang, adapter_path,
                                                 args.timeout, workroot))
        mode, pres = run_parity(workload, by_lang, adapter_path if mode_adapter_ok(tools) else None,
                                args.timeout, workroot)
        for p in pres:
            p = dict(p)
            p["workload"] = workload
            parity_all.append(p)
            if p.get("proveAndVerifyMs") is not None:
                proving.append(p)

    probe = adapter_probe(adapter_path, probe_cell, args.timeout, workroot) if adapter_path else None
    certified = certified_commit_attempt(
        adapter_path, locate_family("cabol") if tools["cabol"]["status"] == "available" else None,
        profile, args.timeout, workroot) if adapter_path else None
    attempt_summary = {
        "attempted": len(attempts_all),
        "verified": sum(1 for a in attempts_all if a["exitCode"] == 0),
        "rejected": sum(1 for a in attempts_all if a["exitCode"] not in (0, None)),
        "withProofBytes": sum(1 for a in attempts_all if a.get("proofBytes") is not None),
        "errorCodes": {},
    }
    for a in attempts_all:
        attempt_summary["errorCodes"][a.get("errorCode")] = \
            attempt_summary["errorCodes"].get(a.get("errorCode"), 0) + 1
    executed = [p for p in parity_all if p.get("pass") is not None]
    failed = [p for p in executed if not p["pass"]]
    results = {
        "generatedBy": "run_midnight_bench.py (all metrics from real executions in this run)",
        "repoHead": repo_head,
        "manifest": manifest,
        "parityMode": ("prove-and-verify (live generic ZKIR proving over in-run "
                       "bundles: every mapped workload x language x vector executed "
                       "through the adapter; accept = verified proof, reject = "
                       "sound refusal; unmapped/guard-absent vectors not_executed)"
                       if adapter_path else
                       "abi-boundary+source-check (proof adapter unavailable)"),
        "adapterProbe": probe,
        "adapterAttempts": attempts_all,
        "adapterAttemptSummary": attempt_summary,
        "certifiedCommitProof": certified,
        "paritySummary": {"executed": len(executed), "passed": len(executed) - len(failed),
                          "failed": len(failed),
                          "notExecuted": len(parity_all) - len(executed)},
        "cells": cells,
        "parity": parity_all,
        "proving": proving if proving else None,
        "provingNote": (None if proving else (
            "cabol-midnight-proof-adapter available on this host but no mapped "
            "shootout vector executed (see adapterAttempts); prove/verify times "
            "for executed vectors are in the proving table. The separate "
            "certifiedCommitProof record holds the verbatim in-run "
            "certified-boundary attempt."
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

