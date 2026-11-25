#!/usr/bin/env python3
"""Corruption regression for the AdaBasic corpus checker (lane 99 r30 B6).

Ports the review-r29 checker_mutants.py spirit to the current tree: each
mutant corrupts the worktree the way a bad lane edit (or a lying battery)
would, runs the checker, and must FAIL. The tree is restored after every
mutant; any leftover raises.

Usage:
  timeout 600 python3 scripts/test/family/adabasic_corpus_mutants.py
  timeout 900 python3 scripts/test/family/adabasic_corpus_mutants.py --live

--live additionally runs the two live mutants (needs the built exe and the
approved pluc; a few minutes). Exit 0 iff every mutant fails the checker
as expected and the tree is clean afterwards.
"""
import io
import os
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.dirname(os.path.abspath(__file__)))))
CHK = [sys.executable,
       "scripts/test/family/check_adabasic_corpus_records.py"]


def sh(args, timeout):
    p = subprocess.run(args, capture_output=True, text=True, timeout=timeout,
                       cwd=REPO)
    return p.returncode, (p.stdout or "") + (p.stderr or "")


def edit(path, old, new, count=1):
    with io.open(path, encoding="utf-8") as f:
        t = f.read()
    assert t.count(old) == count, (path, old[:70])
    with io.open(path, encoding="utf-8", mode="w") as f:
        f.write(t.replace(old, new))


U = "examples/corpus-idiomatic/cardano-2026-08-29/"
B = "test/adabasic/corpus_batteries/"
P = "test/adabasic/corpus_capability_probes/"
LEDGER = "corpus-idiomatic/cardano-2026-08-29/adabasic-r24-ledger.jsonl"

COMPILE_PROBE = """CONTRACT ProbeCompiles
TARGET PlutusV3
VALIDATOR Probe
    SPENDING CONTEXT Ctx
    REJECT "no"
END VALIDATOR
END CONTRACT
"""

STATIC = [
    ("tally bumped (ledger rows_tested 11->12)",
     [(LEDGER, '"rows_tested": 11', '"rows_tested": 12', 1)],
     ["--check"], "dual-tally"),
    ("accepts overclaimed (CU-029 9/9->10/10)",
     [(LEDGER, '"accepts_matched": "9/9"', '"accepts_matched": "10/10"', 1)],
     ["--check"], "dual-tally"),
    ("disclosed row relabelled accept (CU-022 NegInf/0)",
     [(B + "CU-022-cardano-foundation-template-htlc-scalus_battery.py",
       'C.i(0))), TIMEOUT_R, "accept", "reject"),  # HtlcValidator.scala:57',
       'C.i(0))), TIMEOUT_R, "accept", "accept"),  # HtlcValidator.scala:57', 1)],
     ["--check"], "dual-tally"),
    ("encoder line dropped (CU-117 redeemer)",
     [(B + "CU-117-vesting-permissioned-oracle_battery.py",
       "#   redeemer: contract.py:39-48 KIND Constr 0 ClaimRedeemer / Constr 1 RefundRedeemer (CONSTR_ID)\n", "", 1)],
     ["--check"], "battery-encoder"),
    ("encoder range loses its cite (CU-236 row 5)",
     [(B + "CU-236-pyscc-prototype-example_battery.py",
       "#   row 5: real_sc.py:9-10", "#   row 5: real_sc.py:13", 1)],
     ["--check"], "battery-encoder"),
    ("PARTIAL overclaimed FAITHFUL (CU-022 has D=6)",
     [(LEDGER, ("LINE", "CU-022-cardano-foundation-template-htlc-scalus",
                '"class": "PARTIAL"', '"class": "FAITHFUL"'))],
     ["--check"], "dual-faithful"),
    ("dual row loses its oracle cite (CU-212)",
     [(B + "CU-212-pebble-two-party-escrow_battery.py",
       '), ORIG, RFD, "accept", "accept"),  # index.pebble:76-81 fence + signature',
       '), ORIG, RFD, "accept", "accept"),  # see header', 1)],
     ["--check"], "dual-cite"),
    ("gap location drifted (CU-204 :94->:95)",
     [(LEDGER, "CU-204-vesting.abas:94:34", "CU-204-vesting.abas:95:34", 1)],
     ["--check"], "gap-loc"),
    ("accepting-artifact text on a gap (CU-047)",
     [(U + "CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.abas",
       "RECORDED GAP — no artifact ships (check",
       "RECORDED GAP — no artifact ships (check; note the artifact accepts all spends", 1)],
     ["--check"], "gap-text"),
    ("stale artifact beside a gap (CU-031 .uplc)",
     [(U + "CU-031-cardano-foundation-template-simple-walle/PLACEHOLDER.uplc",
       None, "stale-bytes", 0)],
     ["--check"], "gap-artifact"),
    ("WIRE declaration dropped (CU-033 DATUM)",
     [(B + "CU-033-cardano-foundation-template-storage-aike_battery.py",
       "# WIRE-DATUM: Constr(tags=0;arity=4)|bytes|none @ storage.ak:11\n", "", 1)],
     ["--check"], "battery-wire"),
    ("WIRE cite points at another original (CU-112)",
     [(B + "CU-112-opshin-example-vesting_battery.py",
       "# WIRE-DATUM: Constr(tags=0|1|1441327542;arity=2)|none @ vesting.py:5-8",
       "# WIRE-DATUM: Constr(tags=0|1|1441327542;arity=2)|none @ htlc.ak:1-1", 1)],
     ["--check"], "battery-wire"),
    ("disclosed count shaved (CU-117 8->7)",
     [(LEDGER, '"disclosed": 8', '"disclosed": 7', 1)],
     ["--check"], "dual-tally"),
    ("ORIGINAL-NO-ACCEPT dropped (CU-033)",
     [(B + "CU-033-cardano-foundation-template-storage-aike_battery.py",
       "# ORIGINAL-NO-ACCEPT: storage.ak:11-17", "# NO-ACCEPT:", 1)],
     ["--check"], "dual-golden"),
    ("battery path points nowhere (CU-233)",
     [(LEDGER,
       '"battery": "test/adabasic/corpus_batteries/CU-233-julc-java-examples_battery.py"',
       '"battery": "test/adabasic/corpus_batteries/MISSING_battery.py"', 1)],
     ["--check"], "battery"),
]

LIVE = [
    ("wire shape swapped to non-original shape (CU-033 Constr 0 [] datum)",
     [(B + "CU-033-cardano-foundation-template-storage-aike_battery.py",
       '("owner-signed spend Daily datum (source REJECT hard-coded fail)", ctx([OWNER]), REG_DAILY, REDEEM0, "reject", "reject")',
       '("owner-signed spend Daily datum (source REJECT hard-coded fail)", ctx([OWNER], REDEEM0), REDEEM0, REDEEM0, "reject", "reject")', 1)],
     ["--check", "--reverify", "--only",
      "CU-033-cardano-foundation-template-storage-aike"], "reverify-wire"),
    ("capability probe starts compiling (ABA-13)",
     [(P + "ABA-13-foreach.abas", None, COMPILE_PROBE, 0)],
     ["--check", "--reverify", "--only",
      "CU-033-cardano-foundation-template-storage-aike"],
     "capability-probe"),
]


def run_mutants(cases, live):
    bad = []
    for name, edits, args, want in cases:
        backed = {}
        try:
            for ed in edits:
                path, old = ed[0], ed[1]
                new = ed[2] if len(ed) > 2 else None
                _rest = ed[3:] if len(ed) > 3 else []
                full = os.path.join(REPO, path)
                if full not in backed:
                    backed[full] = (open(full, "rb").read()
                                    if os.path.exists(full) else None)
                if old is None:
                    with open(full, "wb") as f:
                        f.write(new.encode("utf-8"))
                elif isinstance(old, tuple) and old[0] == "LINE":
                    _, unit, o, n = old
                    with open(full, encoding="utf-8") as f:
                        lines = f.readlines()
                    hit = [i for i, l in enumerate(lines) if unit in l]
                    assert len(hit) == 1, (path, unit)
                    assert lines[hit[0]].count(o) == 1, (path, o[:60])
                    lines[hit[0]] = lines[hit[0]].replace(o, n)
                    with open(full, "w", encoding="utf-8") as f:
                        f.writelines(lines)
                else:
                    edit(full, old, new, _rest[0] if _rest else 1)
            rc, out = sh(CHK + args, 280)
            status = "DEFEATED" if (rc != 0 and want in out) else "SURVIVED"
            print("%-58s %s" % (name, status), flush=True)
            if status != "DEFEATED":
                print("--- output tail ---")
                print(out[-1200:])
                bad.append(name)
        finally:
            for full, blob in backed.items():
                if blob is None:
                    if os.path.exists(full):
                        os.remove(full)
                else:
                    with open(full, "wb") as f:
                        f.write(blob)
    leftover = subprocess.run(["git", "status", "--short"],
                              capture_output=True, text=True,
                              cwd=REPO).stdout.strip()
    if leftover:
        print("TREE NOT CLEAN AFTER RESTORE:")
        print(leftover)
        return 2
    if bad:
        print("SURVIVED: %d" % len(bad))
        return 1
    print("ALL %d MUTANTS DEFEATED" % len(cases))
    return 0


if __name__ == "__main__":
    live = "--live" in sys.argv[1:]
    cases = list(STATIC) + (list(LIVE) if live else [])
    if not live:
        print("(static only; pass --live for the 2 live mutants)")
    raise SystemExit(run_mutants(cases, live))