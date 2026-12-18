#!/usr/bin/env python3
"""Eval_reference parity for the Top-30 shootout (Wave 2A evidence).

Re-evaluates every business vector in vectors.py through the in-tree
reference evaluator (`<lang> run SRC -O3 [--unchecked=...] --context
<CBOR hex>`; see USAGE.md "Evaluation inputs") for all 25 contracts x
5 languages x both modes, plus the structural probes in checked mode.
A verdict mismatch against vectors.py, or any invocation that does not
report Success/Failure, fails the run. This complements run_top30.py,
which measures the same vectors through pinned pluc.

Run from the repo root: nix develop -c python3 \
  comparison/v3-bench-top30/run_evalref_parity.py
"""
import sys, subprocess, concurrent.futures as cf
from pathlib import Path
sys.path.insert(0, "comparison/v3-bench-top30"); sys.path.insert(0, "scripts")
import vectors
from cost import contexts as C

def enc_head(major, n):
    mt = major << 5
    if n < 24: return bytes([mt | n])
    if n < 256: return bytes([mt | 24, n])
    if n < 65536: return bytes([mt | 25]) + n.to_bytes(2, "big")
    if n < 4294967296: return bytes([mt | 26]) + n.to_bytes(4, "big")
    return bytes([mt | 27]) + n.to_bytes(8, "big")

def enc_data(d):
    if isinstance(d, C.Constr):
        tag = 121 + d.tag if d.tag < 128 else 1280 + (d.tag - 128)
        return enc_head(6, tag) + enc_head(4, len(d.fields)) + b"".join(enc_data(f) for f in d.fields)
    if isinstance(d, C.Integer):
        return enc_head(0, d.value) if d.value >= 0 else enc_head(1, -1 - d.value)
    if isinstance(d, C.Bytes):
        return enc_head(2, len(d.value)) + d.value
    if isinstance(d, C.List):
        return enc_head(4, len(d.items)) + b"".join(enc_data(i) for i in d.items)
    if isinstance(d, C.Map):
        return enc_head(5, len(d.pairs)) + b"".join(enc_data(k) + enc_data(v) for k, v in d.pairs)
    raise TypeError(type(d))

LANGS = [("cabol", ".cabol"), ("pascard", ".pascard"), ("adabasic", ".abas"), ("cardalog", ".clog"), ("karda", ".karda")]
UNCHECKED = "--unchecked=ledger-context,fault-guards,purpose,payload-shape,purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds"
BIN = Path("_build/install/default/bin")

def job(j):
    slug, lang, ext, mode, vec = j
    exe = str(BIN / lang)
    src = f"comparison/v3-bench-top30/contracts/{slug}-{lang}/contract{ext}"
    argv = [exe, "run", src, "-O3"]
    if mode == "unchecked":
        argv.append(UNCHECKED)
    argv += ["--context", enc_data(vec.ctx).hex()]
    try:
        p = subprocess.run(argv, capture_output=True, text=True, timeout=180)
    except Exception as e:
        return (slug, lang, mode, vec.name, vec.accept, "error", str(e)[:200])
    out = (p.stdout + p.stderr).strip()
    if p.returncode == 0 and "Success" in out:
        verdict = "accept"
    elif p.returncode != 0 and "Failure" in out:
        verdict = "reject"
    else:
        verdict = "error"
    return (slug, lang, mode, vec.name, vec.accept, verdict, out[:200])

jobs = []
for slug in vectors.WORKLOADS:
    for lang, ext in LANGS:
        for mode in ("checked", "unchecked"):
            for v in vectors.WORKLOADS[slug]():
                jobs.append((slug, lang, ext, mode, v))
        for v in vectors.STRUCTURAL[slug]():
            jobs.append((slug, lang, ext, "checked", v))
print("jobs", len(jobs), flush=True)
fails = []
done = 0
with cf.ThreadPoolExecutor(max_workers=4) as pool:
    for r in pool.map(job, jobs):
        done += 1
        slug, lang, mode, name, accept, verdict, diag = r
        exp = "accept" if accept else "reject"
        if verdict != exp:
            fails.append(r)
            print(f"MISMATCH {slug}-{lang}[{mode}] {name} exp={exp} got={verdict} diag={diag}", flush=True)
        if done % 500 == 0:
            print(f"...{done}/{len(jobs)} fails={len(fails)}", flush=True)
print(f"\nDONE {done} jobs, mismatches/errors: {len(fails)}")
for f in fails[:40]:
    print(" -", f)
sys.exit(1 if fails else 0)
