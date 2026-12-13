#!/usr/bin/env python3
"""CIR --unchecked/--checked regression for V3 ScriptContext checks.

The production (cardano-ir) route must preserve the legacy-CPS
check-class semantics for the V3 preamble, exercised here through the
public CLI only:

  * ScriptContext shape: wrong tag, extra/missing fields, non-Constr;
  * TxInfo envelope: wrong tag and arity (extra/missing fields);
  * ScriptInfo payload: wrong purpose tag (right and wrong arity),
    extra/missing fields, and payload kind/shape (Spending TxOutRef,
    Minting currency symbol);
  * check classes: ledger-context, purpose, purpose-tag,
    scriptinfo-payload, txinfo-arity, payload-shape, fault-guards and
    field-kinds turning individual legacy checks off, and
    --checked=<class|all> turning them back on (checked beats
    unchecked, in either order -- see test/test_check_policy.ml and
    test/test_cabol_check_directive.ml for the legacy unit contract).

Expected verdicts below were measured from the saved legacy oracle
(cabol-9865d8420-release, default legacy route, -O0, pinned pluc).
Missing fields and non-Constr payloads keep REJECTING even with their
owning class off: the unchecked projection faults in the evaluator
instead of accepting. A compile refusal (including any
CBL-CIR-FALLBACK or CABOL-CHECK-ROUTE diagnostic) is a test failure,
never an accept.

Contexts are authentic Plutus V3 Data built with the shared helpers in
scripts/cost/contexts.py (the same module test_cabol_cir_parity.py
renders batteries with); each compiled program is run with the pinned
pluc and classified with that module's classify_eval (rc 0 plus an
actual unit program is ACCEPT, rc 6 is REJECT, anything else fails).

Run (subject defaults to CABOL_EXE / CABOL_CIR_CLI / the dune build;
--oracle additionally re-checks every expectation on the saved
legacy executable):

  timeout 900 python3 scripts/test/test_cir_options.py \\
      --cabol _build/default/src/cabol.exe \\
      --oracle /path/to/cabol-9865d8420-release
"""

from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "scripts"))
sys.path.insert(0, str(REPO / "scripts" / "cost"))
sys.path.insert(0, str(REPO / "scripts" / "test"))

import contexts as C  # noqa: E402
from test_cabol_cir_parity import (  # noqa: E402
    classify_eval,
    resolve_cli,
    resolve_pluc,
)

COMPILE_TIMEOUT = 120
EVAL_TIMEOUT = 120

SPENDING_SOURCE = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. CIR-OPTS-SPEND.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 CONTRACT-TRANSACTION.
       05 CONTRACT-REDEEMER.
       05 SCRIPT-INFO.
       10 CONTRACT-DATUM.
       PROCEDURE DIVISION.
       MAIN-PARA.
           ACCEPT.
       END CONTRACT CIR-OPTS-SPEND.
"""

MINTING_SOURCE = """       IDENTIFICATION DIVISION.
       CONTRACT-ID. CIR-OPTS-MINT.
       SCRIPT-PURPOSE. MINTING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 CONTRACT-TRANSACTION.
       05 CONTRACT-REDEEMER.
       05 SCRIPT-INFO.
       10 CONTRACT-DATUM.
       PROCEDURE DIVISION.
       MAIN-PARA.
           ACCEPT.
       END CONTRACT CIR-OPTS-MINT.
"""

SOURCES = {"spending": SPENDING_SOURCE, "minting": MINTING_SOURCE}

# Flagsets under test. "checked_*" flagsets pair --unchecked with the
# overriding --checked and must restore the default rejection.
FLAGSETS = {
    "default": [],
    "un_ledger": ["--unchecked=ledger-context"],
    "un_purpose": ["--unchecked=purpose"],
    "un_purpose-tag": ["--unchecked=purpose-tag"],
    "un_si-payload": ["--unchecked=scriptinfo-payload"],
    "un_txinfo-arity": ["--unchecked=txinfo-arity"],
    "un_payload-shape": ["--unchecked=payload-shape"],
    "un_fault-guards": ["--unchecked=fault-guards"],
    "un_field-kinds": ["--unchecked=field-kinds"],
    "un_ledger+purpose": ["--unchecked=ledger-context,purpose"],
    "un_ledger_chk_ledger": [
        "--unchecked=ledger-context", "--checked=ledger-context"],
    "un_txinfo_chk_all": ["--unchecked=txinfo-arity", "--checked=all"],
    "un_purpose_chk_purpose": ["--unchecked=purpose", "--checked=purpose"],
    "un_payload_chk_payload": [
        "--unchecked=payload-shape", "--checked=payload-shape"],
}


def _spending_cases():
    valid = C.spending_context(datum=C.vesting_datum())
    txinfo, redeemer, script_info = valid.fields

    def with_txinfo(info):
        return C.Constr(0, (info, redeemer, script_info))

    def with_script_info(info):
        return C.Constr(0, (txinfo, redeemer, info))

    return {
        "valid": valid,
        # Envelope (ScriptContext) tag / arity / kind.
        "sc_wrong_tag": C.Constr(1, valid.fields),
        "sc_extra_field": C.Constr(0, valid.fields + (C.i(99),)),
        "sc_missing_field": C.Constr(0, valid.fields[:2]),
        "sc_nonconstr": C.i(7),
        # TxInfo envelope tag / arity.
        "txinfo_wrong_tag": with_txinfo(C.Constr(1, txinfo.fields)),
        "txinfo_extra_field": with_txinfo(
            C.Constr(0, txinfo.fields + (C.i(1),))),
        "txinfo_missing_field": with_txinfo(
            C.Constr(0, txinfo.fields[:15])),
        # ScriptInfo (Spending) tag: right arity accepts under
        # purpose/purpose-tag off; the minting shape (1 field) still
        # rejects on arity.
        "si_wrong_tag_right_arity": with_script_info(
            C.Constr(2, script_info.fields)),
        "si_wrong_tag_minting": with_script_info(
            C.minting_script_info(b"p" * 28)),
        "si_extra_field": with_script_info(
            C.Constr(1, script_info.fields + (C.i(5),))),
        "si_missing_field": with_script_info(
            C.Constr(1, script_info.fields[:1])),
        # Spending TxOutRef payload (payload-shape family).
        "si_txoutref_wrong_kind": with_script_info(
            C.Constr(1, (C.i(3), script_info.fields[1]))),
        "si_txoutref_wrong_arity": with_script_info(
            C.Constr(1, (C.Constr(0, (C.b(b"t" * 32),)),
                         script_info.fields[1]))),
        "si_txoutref_wrong_tag": with_script_info(
            C.Constr(1, (C.Constr(7, C.tx_out_ref(b"t" * 32, 0).fields),
                         script_info.fields[1]))),
        "si_nonconstr": with_script_info(C.i(9)),
    }


def _minting_cases():
    valid = C.purpose_context("minting")
    txinfo, redeemer, script_info = valid.fields

    def with_script_info(info):
        return C.Constr(0, (txinfo, redeemer, info))

    return {
        "valid": valid,
        "si_wrong_tag_right_arity": with_script_info(
            C.Constr(1, script_info.fields)),
        "si_extra_field": with_script_info(
            C.Constr(0, script_info.fields + (C.i(5),))),
        # CurrencySymbol must be a bytestring (scriptinfo-payload /
        # field-kinds family, not payload-shape).
        "si_currency_wrong_kind": with_script_info(
            C.Constr(0, (C.i(3),))),
        "si_nonconstr": with_script_info(C.b(b"x")),
    }


CASE_BUILDERS = {"spending": _spending_cases, "minting": _minting_cases}

A, R = "ACCEPT", "REJECT"

# (purpose, case) -> {flagset: expected verdict}. Every case must pin
# its default verdict; unlisted cells are deliberately untested.
EXPECTED = {
    ("spending", "valid"): {
        "default": A, "un_ledger": A, "un_purpose": A},
    ("spending", "sc_wrong_tag"): {
        "default": R, "un_ledger": A, "un_txinfo-arity": A,
        "un_purpose": R, "un_payload-shape": R, "un_si-payload": R,
        "un_fault-guards": R, "un_field-kinds": R,
        "un_ledger_chk_ledger": R, "un_txinfo_chk_all": R},
    ("spending", "sc_extra_field"): {
        "default": R, "un_ledger": A, "un_txinfo-arity": A,
        "un_purpose": R, "un_ledger_chk_ledger": R},
    ("spending", "sc_missing_field"): {
        "default": R, "un_ledger": R, "un_txinfo-arity": R},
    ("spending", "sc_nonconstr"): {
        "default": R, "un_ledger": R, "un_fault-guards": R},
    ("spending", "txinfo_wrong_tag"): {
        "default": R, "un_ledger": A, "un_txinfo-arity": A,
        "un_purpose": R, "un_ledger_chk_ledger": R},
    ("spending", "txinfo_extra_field"): {
        "default": R, "un_ledger": A, "un_txinfo-arity": A,
        "un_txinfo_chk_all": R},
    ("spending", "txinfo_missing_field"): {
        "default": R, "un_txinfo-arity": R, "un_ledger": R},
    ("spending", "si_wrong_tag_right_arity"): {
        "default": R, "un_purpose": A, "un_purpose-tag": A,
        "un_ledger": R, "un_si-payload": R, "un_payload-shape": R,
        "un_ledger+purpose": A, "un_purpose_chk_purpose": R},
    ("spending", "si_wrong_tag_minting"): {
        "default": R, "un_purpose": R, "un_purpose-tag": R},
    ("spending", "si_extra_field"): {
        "default": R, "un_si-payload": A, "un_ledger": A,
        "un_payload-shape": R, "un_txinfo-arity": R,
        "un_txinfo_chk_all": R},
    ("spending", "si_missing_field"): {
        "default": R, "un_si-payload": R, "un_ledger": R},
    ("spending", "si_txoutref_wrong_kind"): {
        "default": R, "un_payload-shape": A, "un_si-payload": R,
        "un_ledger": R, "un_field-kinds": R,
        "un_payload_chk_payload": R},
    ("spending", "si_txoutref_wrong_arity"): {
        "default": R, "un_payload-shape": A, "un_si-payload": R},
    ("spending", "si_txoutref_wrong_tag"): {
        "default": R, "un_ledger": A, "un_payload-shape": A,
        "un_si-payload": R},
    ("spending", "si_nonconstr"): {
        "default": R, "un_purpose": R, "un_si-payload": R},
    ("minting", "valid"): {"default": A},
    ("minting", "si_wrong_tag_right_arity"): {
        "default": R, "un_purpose": A, "un_purpose-tag": A,
        "un_ledger": R},
    ("minting", "si_extra_field"): {
        "default": R, "un_si-payload": A, "un_ledger": A,
        "un_payload-shape": R},
    ("minting", "si_currency_wrong_kind"): {
        "default": R, "un_si-payload": A, "un_ledger": A,
        "un_field-kinds": A, "un_payload-shape": R, "un_purpose": R,
        "un_txinfo_chk_all": R},
    ("minting", "si_nonconstr"): {
        "default": R, "un_si-payload": R, "un_ledger": R},
}


def _run(cmd, timeout):
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True,
                              timeout=timeout)
        return proc.returncode, proc.stdout or "", proc.stderr or ""
    except subprocess.TimeoutExpired as exc:
        return None, "", f"timeout after {timeout}s: {exc}"


class Route:
    """One CLI executable lowered on one backend, compiled per flagset."""

    def __init__(self, cli, backend, pluc, workdir):
        self.cli, self.backend, self.pluc = cli, backend, pluc
        self.workdir = Path(workdir)
        self._compiled = {}
        self._compile_errors = {}

    def compile(self, purpose, flagset):
        """-> (uplc path, stderr); compiles once per flagset, fresh file."""
        key = (purpose, flagset)
        if key in self._compiled:
            return self._compiled[key]
        if key in self._compile_errors:
            raise AssertionError(self._compile_errors[key])
        cell = self.workdir / f"{purpose}-{flagset}-{self.backend}"
        cell.mkdir(parents=True, exist_ok=True)
        source = cell / "source.cabol"
        source.write_text(SOURCES[purpose])
        uplc = cell / "script.uplc"
        if uplc.exists():
            uplc.unlink()
        cmd = ([self.cli, "compile", "--backend=" + self.backend, "-O0"]
               + FLAGSETS[flagset] + [str(source), "-o", str(uplc)])
        rc, _out, err = _run(cmd, COMPILE_TIMEOUT)
        if rc != 0 or not (uplc.is_file() and uplc.stat().st_size > 0):
            detail = "; ".join((err or _out).strip().splitlines()[-3:])
            message = (f"{self.backend} compile failed for "
                       f"{purpose}/{flagset} (rc={rc}): {detail}")
            self._compile_errors[key] = message
            raise AssertionError(message)
        self._compiled[key] = (uplc, err)
        return uplc, err

    def verdict(self, purpose, case, flagset, arg):
        uplc, _err = self.compile(purpose, flagset)
        rc, out, err = _run(
            [self.pluc, "--timeout", "60", str(uplc), "--arg", arg],
            EVAL_TIMEOUT)
        verdict = classify_eval(rc, out)
        self.assertIn(
            verdict, (A, R),
            f"{self.backend} {purpose}/{case}/{flagset}: evaluator "
            f"verdict {verdict} (rc={rc}): {err.strip()[:300]}")
        return verdict

    @staticmethod
    def assertIn(member, container, msg):
        if member not in container:
            raise AssertionError(msg)


class CirOptionsTest(unittest.TestCase):
    cli = None
    oracle_cli = None
    pluc = None
    workdir = None
    subject = None
    oracle = None

    @classmethod
    def setUpClass(cls):
        cls.subject = Route(cls.cli, "cardano-ir", cls.pluc, cls.workdir)
        if cls.oracle_cli is not None:
            cls.oracle = Route(cls.oracle_cli, "legacy-cps", cls.pluc,
                               cls.workdir)

    def check_matrix(self, route, label):
        cases = {purpose: build()
                 for purpose, build in CASE_BUILDERS.items()}
        # Coverage contract: every built case pins a default verdict
        # and every expected case is built.
        for purpose, built in cases.items():
            for name in built:
                self.assertIn((purpose, name), EXPECTED,
                              f"{label}: no expectations for {purpose}/{name}")
                self.assertIn("default", EXPECTED[(purpose, name)],
                              f"{label}: {purpose}/{name} lacks default")
        for (purpose, name), cells in EXPECTED.items():
            self.assertIn(name, cases[purpose],
                          f"{label}: stale expectation {purpose}/{name}")
            for flagset, want in cells.items():
                self.assertIn(flagset, FLAGSETS,
                              f"{label}: unknown flagset {flagset}")
                with self.subTest(route=route.backend, purpose=purpose,
                                  case=name, flagset=flagset):
                    got = route.verdict(
                        purpose, name, flagset,
                        C.render_arg(cases[purpose][name]))
                    self.assertEqual(
                        want, got,
                        f"{label} {route.backend} {purpose}/{name} "
                        f"[{flagset}]: want {want}, got {got}")
        return cases

    def test_cardano_ir_preserves_legacy_check_classes(self):
        self.check_matrix(self.subject, "subject")

    def test_oracle_matches_recorded_verdicts(self):
        if self.oracle is None:
            self.skipTest("no --oracle legacy executable supplied")
        self.check_matrix(self.oracle, "oracle")

    def test_unchecked_warning_and_checked_override(self):
        # --unchecked warns on stderr; the matching --checked removes it.
        ctx = C.render_arg(_spending_cases()["sc_wrong_tag"])
        _uplc, err = self.subject.compile("spending", "un_ledger")
        self.assertIn("warning: check class ledger-context is off "
                      "(command line)", err)
        _uplc, err = self.subject.compile("spending", "un_ledger_chk_ledger")
        self.assertNotIn("ledger-context is off", err)
        self.assertEqual(
            R, self.subject.verdict("spending", "sc_wrong_tag",
                                    "un_ledger_chk_ledger", ctx))


def _pop_arg(argv, name):
    """Remove `--name VALUE` / `--name=VALUE`; return (value, rest)."""
    out, value, i = [], None, 0
    while i < len(argv):
        arg = argv[i]
        if arg == name and i + 1 < len(argv):
            value = argv[i + 1]
            i += 2
        elif arg.startswith(name + "="):
            value = arg[len(name) + 1:]
            i += 1
        else:
            out.append(arg)
            i += 1
    return value, out


def _explicit_executable(value, label):
    if value is None:
        return None
    path = Path(value)
    if not path.is_file() or not os.access(path, os.X_OK):
        raise SystemExit(f"explicit {label} not executable: {value}")
    return str(path)


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    cabol, argv = _pop_arg(argv, "--cabol")
    oracle, argv = _pop_arg(argv, "--oracle")
    pluc_arg, argv = _pop_arg(argv, "--pluc")
    workdir_arg, argv = _pop_arg(argv, "--workdir")
    try:
        cli = resolve_cli(
            _explicit_executable(cabol, "cabol CLI")
            or os.environ.get("CABOL_EXE"))
        oracle_cli = _explicit_executable(
            oracle or os.environ.get("CABOL_LEGACY_ORACLE"), "oracle CLI")
        pluc = resolve_pluc(
            _explicit_executable(pluc_arg, "pluc") or "/nix/store/"
            "yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc")
    except ValueError as exc:
        raise SystemExit(f"[test_cir_options] FAIL {exc}")
    if cli is None:
        raise SystemExit("[test_cir_options] FAIL need --cabol executable")
    if pluc is None:
        raise SystemExit("[test_cir_options] FAIL need pinned pluc")
    CirOptionsTest.cli = cli
    CirOptionsTest.oracle_cli = oracle_cli
    CirOptionsTest.pluc = pluc
    print(f"[test_cir_options] subject={cli} oracle={oracle_cli} pluc={pluc}",
          flush=True)
    if workdir_arg is not None:
        CirOptionsTest.workdir = workdir_arg
        Path(workdir_arg).mkdir(parents=True, exist_ok=True)
        program = unittest.main(argv=[sys.argv[0]] + argv, exit=False)
    else:
        with tempfile.TemporaryDirectory(prefix="test-cir-options-") as tmp:
            CirOptionsTest.workdir = tmp
            program = unittest.main(argv=[sys.argv[0]] + argv, exit=False)
    return 0 if program.result.wasSuccessful() else 1


if __name__ == "__main__":
    sys.exit(main())
