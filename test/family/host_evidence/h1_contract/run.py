#!/usr/bin/env python3
"""Externally supervised Stage 1 driver; product gaps remain deferred."""
import argparse
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import unittest

HERE = Path(__file__).resolve().parent
LIGHTWEIGHT = ("test_boundary_red", "test_schema", "test_stage1", "test_evidence_retention", "test_output_tamper", "test_cli_evidence")
STAGE1 = (*LIGHTWEIGHT, "test_source_contract", "test_dune_contract", "test_checker_contract")


class SupervisorSignal(BaseException):
    def __init__(self, signum):
        self.signum = signum


def supervise(argv, timeout_seconds, *, cwd=None, grace_seconds=2):
    """Bound the whole worker process group outside unittest's exception catch."""
    process = subprocess.Popen(argv, cwd=cwd, start_new_session=True)

    def stop_group():
        for signum in (signal.SIGTERM, signal.SIGKILL):
            try:
                os.killpg(process.pid, signum)
            except ProcessLookupError:
                pass
            if signum == signal.SIGTERM:
                try:
                    process.wait(timeout=grace_seconds)
                except subprocess.TimeoutExpired:
                    pass
        process.wait()

    def interrupted(signum, _frame):
        raise SupervisorSignal(signum)

    previous = {signum: signal.signal(signum, interrupted) for signum in (signal.SIGINT, signal.SIGTERM)}
    try:
        return process.wait(timeout=timeout_seconds)
    except subprocess.TimeoutExpired:
        stop_group()
        print(f"Stage 1 aggregate timeout after {timeout_seconds}s; worker group stopped", file=sys.stderr)
        return 124
    except SupervisorSignal as error:
        stop_group()
        return 128 + error.signum
    finally:
        for signum, handler in previous.items():
            signal.signal(signum, handler)


def run_suite(lightweight):
    if not lightweight:
        from test_support import session
        session()  # One failing compiler control stops setup; no class-by-class retry.
    suite = unittest.defaultTestLoader.loadTestsFromNames(LIGHTWEIGHT if lightweight else STAGE1)
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    manifest = json.loads((HERE / "stage1_manifest.json").read_bytes())
    print(json.dumps({"stage": 1, "complete_h1": False, "mode": "lightweight" if lightweight else "contracts",
                      "registered_counts": manifest["counts"], "test_methods_run": result.testsRun,
                      "success": result.wasSuccessful()}, sort_keys=True))
    return 0 if result.wasSuccessful() else 1


def evidence_directory_argument(raw):
    # Validate before Path can erase an empty or '.' final component.
    if raw.rsplit(os.sep, 1)[-1] in ("", ".", ".."):
        raise argparse.ArgumentTypeError("evidence destination requires a nonempty final component other than '.' or '..'")
    return Path(raw)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--lightweight", action="store_true")
    mode.add_argument("--contracts", action="store_true")
    mode.add_argument("--product-gaps", action="store_true")
    parser.add_argument("--require-product", action="store_true")
    parser.add_argument("--evidence-dir", type=evidence_directory_argument,
                        help="controller-selected new directory for raw Stage 1 controls")
    parser.add_argument("--_worker", action="store_true", help=argparse.SUPPRESS)
    args = parser.parse_args()
    if args.product_gaps or args.require_product:
        parser.error("Stage 1 does not classify product gaps; Stage 2 is not implemented")
    if args.contracts and args.evidence_dir is None:
        parser.error("--contracts requires a controller-selected --evidence-dir")
    if args.evidence_dir is not None:
        # Preserve the final component in both supervisor and worker. Resolving
        # it here would redirect a dangling symlink before exclusive publication.
        evidence = args.evidence_dir
        os.environ["H1_STAGE1_EVIDENCE_DIR"] = str(evidence.parent.resolve() / evidence.name)
    if args._worker:
        return run_suite(args.lightweight)
    return supervise([sys.executable, "-B", str(Path(__file__).resolve()), *sys.argv[1:], "--_worker"], 180)


if __name__ == "__main__":
    raise SystemExit(main())
