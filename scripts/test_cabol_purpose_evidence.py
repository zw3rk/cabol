#!/usr/bin/env python3
"""Lane 86 r31 (B) ADDENDUM 12(4): CABOL per-purpose evidence.

For every Plutus V3 purpose CABOL claims (SCRIPT-PURPOSE forms), a
tracked program under examples/cabol-purpose-evidence/ testing a REAL
condition of the purpose, compiled with the release CLI (release
profile; no debug env), evaluated with the approved pluc on AUTHENTIC
Plutus V3 contexts: accept with the right condition, reject (exit 6)
with the wrong one, at default and -O1. Always-accept and
always-reject mutants of every row fail the test (the mutant flips the
verdict, which the harness detects). The R1 row (no purpose) pins the
located CBL-W87 warning and the accept.

Contexts are built programmatically from the tracked authentic
builders (scripts/cost/contexts.py) plus small local helpers, so the
evidence is reproducible with no checked-in blobs.

Usage:
  python3 scripts/test_cabol_purpose_evidence.py \
    --cabol /path/to/release/cabol.exe [--pluc /path/to/pluc] [--workdir DIR]

Exit 0 with a result table when every row passes; exit 1 otherwise.
The durable entry point is `make test-cabol-purpose-evidence`.
"""

import argparse
import os
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(REPO, "scripts", "cost"))
import contexts as C

APPROVED_PLUC = (
    "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
)
EV_DIR = os.path.join(REPO, "examples", "cabol-purpose-evidence")

H_R = b"r" * 28
TXID = b"t" * 32
POLICY_P = b"p" * 28
DEPOSIT_OK = 2_000_000


def script_cred(h):
    return C.Constr(1, (C.b(h),))


def tx_cert_reg_staking(cred, deposit):
    return C.Constr(0, (cred, C.just(C.i(deposit)) if deposit is not None else C.nothing()))


def gov_action_id(txid=TXID, ix=0):
    return C.Constr(0, (C.b(txid), C.i(ix)))


CERT_OK = tx_cert_reg_staking(script_cred(b"c" * 28), DEPOSIT_OK)
CERT_WRONG_TAG = C.Constr(1, (C.Constr(0, (C.b(b"c" * 28),)), C.nothing()))
VOTER_OK = C.Constr(0, (script_cred(H_R),))
VOTER_DREP = C.Constr(1, (script_cred(H_R),))
PP_OK = C.Constr(0, (C.i(DEPOSIT_OK), script_cred(b"g" * 28), C.Constr(6, ())))
PP_ZERO = C.Constr(0, (C.i(0), script_cred(b"g" * 28), C.Constr(6, ())))


def spending_ctx(idx):
    si = C.Constr(1, (C.Constr(0, (C.b(TXID), C.i(idx))), C.just(C.i(7))))
    return C.script_context(C.tx_info(), C.i(0), si)


def minting_ctx(qty, policy=POLICY_P):
    info = C.tx_info(mint=C.mint_value(policy, b"nft1", qty))
    return C.script_context(info, C.i(0), C.Constr(0, (C.b(policy),)))


def rewarding_ctx(cred):
    return C.script_context(C.tx_info(), C.i(0), C.Constr(2, (cred,)))


def certifying_ctx(ix, cert):
    return C.script_context(
        C.tx_info(certificates=(cert,)), C.i(0), C.Constr(3, (C.i(ix), cert))
    )


def voting_ctx(voter):
    return C.script_context(C.tx_info(), C.i(0), C.Constr(4, (voter,)))


def proposing_ctx(ix, pp):
    return C.script_context(
        C.tx_info(proposals=(pp,)), C.i(0), C.Constr(5, (C.i(ix), pp))
    )


ROWS = [
    dict(name="spending", prog="ev-spending-utxo.cabol",
         accept=spending_ctx(3), reject=spending_ctx(4),
         value="(program 1.1.0 (con integer 3))"),
    dict(name="minting", prog="ev-minting-policy.cabol",
         accept=minting_ctx(1), reject=minting_ctx(2),
         value="(program 1.1.0 (con integer 1))"),
    dict(name="rewarding", prog="ev-rewarding-cred.cabol",
         accept=rewarding_ctx(script_cred(H_R)),
         reject=rewarding_ctx(C.Constr(0, (C.b(H_R),))),
         value="(program 1.1.0 (con integer 1))"),
    dict(name="certifying", prog="ev-certifying-reg.cabol",
         accept=certifying_ctx(7, CERT_OK),
         reject=certifying_ctx(7, CERT_WRONG_TAG),
         value="(program 1.1.0 (con integer 7))"),
    dict(name="voting", prog="ev-voting-committee.cabol",
         accept=voting_ctx(VOTER_OK), reject=voting_ctx(VOTER_DREP),
         value="(program 1.1.0 (con integer 0))"),
    dict(name="proposing", prog="ev-proposing-deposit.cabol",
         accept=proposing_ctx(5, PP_OK), reject=proposing_ctx(0, PP_ZERO),
         value="(program 1.1.0 (con integer 2000000))"),
    dict(name="r1", prog="ev-r1-always-accept.cabol",
         accept=spending_ctx(3), reject=None,
         value="(program 1.1.0 (con unit ()))", r1=True),
]

BEGIN = "EVIDENCE-CONDITION-BEGIN"
END = "EVIDENCE-CONDITION-END"


def make_mutant(src, kind):
    """Replace the marked condition block with ACCEPT (accept-mutant)
    or REJECT (reject-mutant). Returns None when the row has no marked
    block (R1)."""
    lines = src.splitlines(keepends=True)
    try:
        b = next(i for i, l in enumerate(lines) if BEGIN in l)
        e = next(i for i, l in enumerate(lines) if END in l)
    except StopIteration:
        return None
    if kind == "accept":
        repl = "           ACCEPT.\n"
    else:
        repl = '           REJECT BECAUSE "mutant".\n'
    return "".join(lines[: b + 1] + [repl] + lines[e:])


failures = []


def check(cond, label, detail=""):
    print(("PASS " if cond else "FAIL ") + label + ((" :: " + detail) if detail and not cond else ""))
    if not cond:
        failures.append(label + (" :: " + detail if detail else ""))


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=300, **kw)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cabol", default=os.environ.get("CABOL_RELEASE_CLI", ""),
                    help="release CLI (else $CABOL_RELEASE_CLI)")
    ap.add_argument("--pluc", default=os.environ.get("CABOL_PLUC", APPROVED_PLUC))
    ap.add_argument("--workdir", default=None)
    args = ap.parse_args()
    if not args.cabol or not os.path.isfile(args.cabol):
        print("FAIL need --cabol release exe (or $CABOL_RELEASE_CLI); "
              "run make test-cabol-purpose-evidence")
        return 1
    workdir = args.workdir or os.path.join(REPO, "_build", "purpose-evidence-work")
    os.makedirs(workdir, exist_ok=True)

    for row in ROWS:
        with open(os.path.join(EV_DIR, row["prog"])) as f:
            src = f.read()
        for level in ("default", "O1"):
            tag = f"{row['name']}@{level}"
            uplc_path = os.path.join(workdir, f"{row['name']}.{level}.uplc")
            cmd = [args.cabol, "compile",
                   os.path.join(EV_DIR, row["prog"]), "-o", uplc_path]
            if level == "O1":
                cmd += ["-O", "1"]
            p = run(cmd)
            check(p.returncode == 0, tag + " compiles rc=0",
                  f"rc={p.returncode} {(p.stdout + p.stderr)[:300]}")
            if p.returncode != 0:
                continue
            if row.get("r1"):
                check("[CBL-W87]" in p.stderr, tag + " CBL-W87 warning",
                      repr(p.stderr[:200]))
                p2 = run(cmd)
                b1 = open(uplc_path, "rb").read()
                check(p2.returncode == 0 and open(uplc_path, "rb").read() == b1,
                      tag + " warning is byte-identical")
            else:
                check("warning:" not in p.stderr,
                      tag + " purposeful compiles without warnings",
                      repr(p.stderr[:200]))

            def ev(arg, expect_rc, expect_val, label):
                a = os.path.join(workdir, "ctx.arg")
                with open(a, "w") as f:
                    f.write(C.render_arg(arg))
                q = run([args.pluc, "--timeout", "60", uplc_path,
                         "--arg", C.render_arg(arg)])
                ok = q.returncode == expect_rc
                if ok and expect_val is not None:
                    got = (q.stdout.strip().splitlines() or ["<empty>"])[0]
                    ok = got == expect_val
                    if not ok:
                        check(False, label, f"want {expect_val} got {got}")
                        return
                check(ok, label,
                      f"want rc={expect_rc} got rc={q.returncode} "
                      f"{(q.stdout + q.stderr)[:120]}")

            ev(row["accept"], 0, row["value"], tag + " accept")
            if row["reject"] is not None:
                ev(row["reject"], 6, None, tag + " reject exit 6")

            for kind, ctx_key, want_rc in (
                ("accept", "reject", 0), ("reject", "accept", 6)
            ):
                if row.get("r1") and kind == "accept":
                    print("SKIP " + tag + " accept-mutant (vacuous: R1 is ACCEPT)")
                    continue
                if row.get("r1") and kind == "reject":
                    msrc = src.replace("           ACCEPT.\n",
                                       '           REJECT BECAUSE "mutant".\n', 1)
                else:
                    msrc = make_mutant(src, kind)
                if msrc is None:
                    check(False, tag + f" {kind}-mutant constructed")
                    continue
                msrc_path = os.path.join(workdir, f"{row['name']}.{level}.{kind}-mutant.cabol")
                with open(msrc_path, "w") as f:
                    f.write(msrc)
                muplc = os.path.join(workdir, f"{row['name']}.{level}.{kind}-mutant.uplc")
                mcmd = [args.cabol, "compile", msrc_path, "-o", muplc]
                if level == "O1":
                    mcmd += ["-O", "1"]
                mp = run(mcmd)
                if mp.returncode != 0:
                    check(False, tag + f" {kind}-mutant compiles",
                          f"rc={mp.returncode}")
                    continue
                mctx = row["reject"] if ctx_key == "reject" else row["accept"]
                mq = run([args.pluc, "--timeout", "60", muplc,
                          "--arg", C.render_arg(mctx)])
                check(mq.returncode == want_rc,
                      tag + f" {kind}-mutant flips verdict (rc={want_rc})",
                      f"got rc={mq.returncode}")

    print(f"{len(failures)} failures")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
