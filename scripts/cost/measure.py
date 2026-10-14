#!/usr/bin/env python3
"""Compile each manifest case and measure it with pluc.

One JSON row per (case, context). A case with no accepting context is one
row that records the reason and, when the source compiles, the sizes.
Rows are sorted, so two runs write the same bytes.

The printed table, one block per language, is the accepting rows: CPU,
memory, witness bytes, the fee score, and the reference-script score.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from cost.contexts import named_context, render_arg  # noqa: E402
from cost.evaluate import (  # noqa: E402
    artifact_paths,
    artifacts_were_written,
    clear_artifacts,
    compile_argv,
    evaluate_arg,
    file_sha256,
    params_argv,
    pluc_version,
    resolve_compiler,
    run_compile,
    script_sizes,
)
from cost.fee import (  # noqa: E402
    default_parameters_path,
    load_parameters,
    score_row,
)
from cost.manifest import Case, cases as manifest_cases, declared_gap, repo_root  # noqa: E402


def dumps(rows: list) -> str:
    return json.dumps(rows, sort_keys=True, separators=(",", ":"), ensure_ascii=True) + "\n"


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Measure the cost manifest with pluc.")
    parser.add_argument(
        "--bindir",
        type=Path,
        default=None,
        help="Directory of cabol, pascard, adabasic, karda and cardalog. "
        "The default is the compilers on PATH.",
    )
    parser.add_argument("--out", type=Path, required=True, help="JSON rows.")
    parser.add_argument("--pluc", default="pluc", help="Evaluator executable.")
    parser.add_argument(
        "--parameters",
        type=Path,
        default=None,
        help="Protocol parameters JSON. The default is the pinned file.",
    )
    parser.add_argument(
        "--case",
        action="append",
        default=None,
        help="Measure only this case id. Repeat to select several.",
    )
    parser.add_argument(
        "--work",
        type=Path,
        default=None,
        help="Where compiled UPLC is written. The default is <out>.work.",
    )
    return parser.parse_args(argv)


def select(only: list[str] | None) -> list[Case]:
    found = manifest_cases()
    if not only:
        return found
    known = {case.id for case in found}
    missing = [name for name in only if name not in known]
    if missing:
        raise SystemExit("unknown case: " + ", ".join(missing))
    wanted = set(only)
    return [case for case in found if case.id in wanted]


def empty_metrics() -> dict:
    return {
        "text_bytes": None,
        "flat_bytes": None,
        "witness_bytes": None,
        "uplc_sha256": None,
        "cpu": None,
        "memory": None,
    }


def base_row(
    case: Case,
    *,
    context_id: str | None,
    role: str | None,
    compiler: Path,
    version: str,
    parameters: dict,
    argv: list[str],
) -> dict:
    row = {
        "case_id": case.id,
        "language": case.language,
        "source": case.source,
        "context_id": context_id,
        "context_role": role,
        "status": "measured",
        "verdict": None,
        "reject_kind": None,
        "error": None,
        "returncode": None,
        "diagnostic": "",
        "compiler": case.compiler,
        "compiler_path": str(compiler),
        "compiler_sha256": file_sha256(compiler) if compiler.is_file() else None,
        "compile_argv": argv,
        "pluc_version": version,
        "note": case.note,
        **empty_metrics(),
    }
    row.update(
        score_row(size_bytes=None, memory=None, cpu=None, parameters=parameters)
    )
    return row


def _error_row(
    case: Case,
    *,
    compiler: Path,
    version: str,
    parameters: dict,
    argv: list[str],
    category: str,
    diagnostic: str,
    returncode: int | None,
) -> dict:
    row = base_row(
        case,
        context_id=None,
        role=None,
        compiler=compiler,
        version=version,
        parameters=parameters,
        argv=argv,
    )
    row["status"] = "error"
    row["verdict"] = "error"
    row["error"] = category
    row["returncode"] = returncode
    row["diagnostic"] = diagnostic
    row["note"] = diagnostic or case.note
    return row


def measure_case(
    case: Case,
    *,
    bindir: Path | None,
    work: Path,
    pluc: str,
    version: str,
    parameters: dict,
    root: Path,
) -> list[dict]:
    output = work / f"{case.id}.uplc"
    binary = Path(case.binary).resolve() if case.binary else None
    if declared_gap(case):
        # The five manifest gaps have no authentic context. Recording a
        # verdict here would invent acceptance or rejection evidence.
        placeholder = binary if binary is not None else Path(case.compiler)
        row = base_row(
            case,
            context_id=None,
            role=None,
            compiler=placeholder,
            version=version,
            parameters=parameters,
            argv=[],
        )
        row["status"] = "excluded"
        row["verdict"] = None
        row["note"] = case.note
        return [row]
    try:
        if binary is not None:
            compiler = binary
            if not compiler.is_file():
                missing = FileNotFoundError(case.compiler)
                missing.filename = case.compiler
                raise missing
        else:
            compiler = resolve_compiler(case.compiler, bindir)
    except FileNotFoundError as exc:
        return [
            _error_row(
                case,
                compiler=binary if binary is not None else Path(case.compiler),
                version=version,
                parameters=parameters,
                argv=[],
                category="missing_tool",
                diagnostic=f"compiler not found: {exc.filename or case.compiler}",
                returncode=None,
            )
        ]
    argv = compile_argv(
        case.compiler,
        root / case.source,
        output,
        bindir=bindir,
        binary=compiler,
        extra=(*case.compile_args, *params_argv(case.params_json, work, case.id)),
        profile=case.profile,
    )
    expected = artifact_paths(output, case.profile)
    clear_artifacts(expected)
    try:
        code, err = run_compile(argv, cwd=root)
    except FileNotFoundError as exc:
        return [
            _error_row(
                case,
                compiler=compiler,
                version=version,
                parameters=parameters,
                argv=argv,
                category="missing_tool",
                diagnostic=f"compiler not found: {exc.filename}",
                returncode=None,
            )
        ]
    if code != 0 or not artifacts_were_written(expected):
        return [
            _error_row(
                case,
                compiler=compiler,
                version=version,
                parameters=parameters,
                argv=argv,
                category="compile",
                diagnostic=err or "compiler exited 0 without writing the output",
                returncode=code,
            )
        ]

    sizes = script_sizes(output, pluc=pluc)
    if not case.accepting and not case.rejecting:
        row = base_row(
            case,
            context_id=None,
            role=None,
            compiler=compiler,
            version=version,
            parameters=parameters,
            argv=argv,
        )
        row.update(sizes)
        row["status"] = "excluded"
        row["verdict"] = None
        row["note"] = case.note
        row.update(
            score_row(size_bytes=None, memory=None, cpu=None, parameters=parameters)
        )
        return [row]

    rows = []
    contexts = [(name, "accepting") for name in case.accepting] + [
        (name, "rejecting") for name in case.rejecting
    ]
    for name, role in contexts:
        data = named_context(name)
        outcome = evaluate_arg(output, render_arg(data), pluc=pluc)
        if outcome["verdict"] == "error":
            return [
                _error_row(
                    case,
                    compiler=compiler,
                    version=version,
                    parameters=parameters,
                    argv=argv,
                    category=outcome["error"],
                    diagnostic=f"{name}: {outcome['diagnostic']}",
                    returncode=outcome["returncode"],
                )
            ]
        row = base_row(
            case,
            context_id=name,
            role=role,
            compiler=compiler,
            version=version,
            parameters=parameters,
            argv=argv,
        )
        row.update(sizes)
        row["verdict"] = outcome["verdict"]
        row["reject_kind"] = outcome["reject_kind"]
        if outcome["verdict"] == "accept":
            row["cpu"] = outcome["cpu"]
            row["memory"] = outcome["memory"]
            row.update(
                score_row(
                    size_bytes=sizes["witness_bytes"],
                    memory=outcome["memory"],
                    cpu=outcome["cpu"],
                    parameters=parameters,
                )
            )
        rows.append(row)
    return rows


def print_tables(rows: list[dict]) -> None:
    languages: list[str] = []
    for row in rows:
        if row["language"] not in languages:
            languages.append(row["language"])
    for language in languages:
        print(f"## {language}")
        print(
            f"{'case':<42} {'cpu':>12} {'memory':>10} {'witness':>8} "
            f"{'fee':>16} {'fee_ref':>16}"
        )
        seen = False
        for row in rows:
            if row["language"] != language:
                continue
            if row["verdict"] == "accept" and row["context_role"] == "accepting":
                seen = True
                print(
                    f"{row['case_id']:<42} {row['cpu']:>12} {row['memory']:>10} "
                    f"{row['witness_bytes']:>8} {row['fee_lovelace']:>16} "
                    f"{row['fee_ref_script_lovelace']:>16}"
                )
            elif row["context_role"] == "accepting" and row["verdict"] != "accept":
                seen = True
                print(
                    f"{row['case_id']:<42} {row['context_id']} verdict {row['verdict']}"
                )
            elif row.get("status") == "excluded":
                seen = True
                print(f"{row['case_id']:<42} excluded")
                if row.get("note"):
                    print(f"    {row['note']}")
            elif row.get("status") == "error" or row["verdict"] == "error":
                seen = True
                print(f"{row['case_id']:<42} experiment error ({row.get('error')})")
                if row.get("diagnostic"):
                    print(f"    {row['diagnostic']}")
        if not seen:
            print("(no accepting row)")
        print()


def main(argv: list[str] | None = None) -> int:
    args = parse_args(sys.argv[1:] if argv is None else argv)
    parameters_path = args.parameters or default_parameters_path()
    parameters = load_parameters(parameters_path)
    version = pluc_version(args.pluc)
    root = repo_root()
    work = args.work or args.out.with_suffix(args.out.suffix + ".work")
    work.mkdir(parents=True, exist_ok=True)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    rows: list[dict] = []
    for case in select(args.case):
        rows.extend(
            measure_case(
                case,
                bindir=args.bindir.resolve() if args.bindir else None,
                work=work,
                pluc=args.pluc,
                version=version,
                parameters=parameters,
                root=root,
            )
        )
    rows.sort(key=lambda row: (row["case_id"], row["context_id"] or ""))
    text = dumps(rows)
    args.out.write_text(text, encoding="utf-8")
    print_tables(rows)
    failed = [row for row in rows if row.get("status") == "error" or row.get("verdict") == "error"]
    if failed:
        for row in failed:
            print(
                f"experiment error: {row['case_id']}: {row.get('diagnostic') or row.get('error')}",
                file=sys.stderr,
            )
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
