#!/usr/bin/env python3
"""Verdict matrix of a program, and a compare of two matrices.

The matrix of a case is: one well-formed context for each of the six
script purposes; the case's accepting and rejecting contexts; the 13
malformed vesting shapes when the case is a vesting fixture; and a
bounded mutation of every field of each accepting context.

``compare`` exits 0 when every verdict and rejection kind agrees, and 1
when a verdict flips or a rejection kind changes. A check replaced by a
builtin fault fails the gate. An experiment error is not a verdict:
compare refuses a matrix that contains one.
"""

from __future__ import annotations

import argparse
import json
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from cost.contexts import (  # noqa: E402
    MUTATION_DEPTH,
    context_digest,
    malformed_vesting,
    mutate,
    named_context,
    purpose_context,
    render_arg,
    PURPOSES,
)
from cost.evaluate import (  # noqa: E402
    artifact_paths,
    artifacts_were_written,
    clear_artifacts,
    compile_argv,
    resolve_compiler,
    evaluate_arg,
    file_sha256,
    params_argv,
    pluc_version,
    run_compile,
    script_sizes,
)
from cost.fee import default_parameters_path, load_parameters  # noqa: E402
from cost.manifest import Case, declared_gap, repo_root, select_cases  # noqa: E402


def dumps(value: object) -> str:
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=True) + "\n"


def purpose_rows(case: Case) -> list[tuple[str, object]]:
    """Six purposes. A purpose that has an accepting context uses that context."""
    by_tag = {}
    for name in case.accepting:
        ctx = named_context(name)
        info = ctx.fields[2]
        by_tag.setdefault(getattr(info, "tag", None), ctx)
    rows = []
    for purpose in PURPOSES:
        from cost.contexts import PURPOSE_FIELD_COUNTS

        tag = PURPOSE_FIELD_COUNTS[purpose][0]
        if tag in by_tag:
            rows.append((f"purpose.{purpose}", by_tag[tag]))
        elif purpose == "minting":
            rows.append((f"purpose.{purpose}", purpose_context("minting")))
        else:
            rows.append((f"purpose.{purpose}", purpose_context(purpose)))
    return rows


def matrix_contexts(case: Case, *, max_depth: int) -> list[tuple[str, object]]:
    rows = purpose_rows(case)
    for name in case.accepting:
        rows.append((f"accept.{name}", named_context(name)))
    for name in case.rejecting:
        rows.append((f"reject.{name}", named_context(name)))
    if case.vesting_fixture and case.accepting:
        base = named_context(case.accepting[0])
        for name, ctx in malformed_vesting(base):
            rows.append((f"malformed.{name}", ctx))
    for name in case.accepting:
        base = named_context(name)
        for mutation_name, ctx in mutate(base, max_depth=max_depth):
            rows.append((f"mutate.{name}.{mutation_name}", ctx))
    return rows


def compile_one(
    case: Case,
    *,
    bindir: Path | None,
    work: Path,
    root: Path,
) -> tuple[Path | None, str, list[str], Path, int | None]:
    output = work / f"{case.id}.uplc"
    binary = Path(case.binary).resolve() if case.binary else None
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
        return None, f"compiler not found: {exc.filename or case.compiler}", [], Path(case.compiler), None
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
        return None, f"compiler not found: {exc.filename}", argv, compiler, None
    if code != 0 or not artifacts_were_written(expected):
        return None, err or "compiler exited 0 without writing the output", argv, compiler, code
    return output, "", argv, compiler, code


MUTATION_GENERATOR = "bounded-preorder"
REJECT_KINDS = frozenset({"check", "evaluator", "non_unit"})


def _source_sha256(case: Case, source_root: Path | None) -> str | None:
    path = Path(case.source)
    if not path.is_absolute():
        path = (source_root or repo_root()) / path
    if not path.is_file():
        return None
    return file_sha256(path)


def build_matrix(
    case: Case,
    uplc: Path | None,
    *,
    pluc: str,
    version: str,
    compiler: Path,
    argv: list[str],
    compile_error: str,
    parameters_sha: str,
    max_depth: int,
    source_root: Path | None = None,
    compile_returncode: int | None = None,
) -> dict:
    matrix = {
        "case_id": case.id,
        "language": case.language,
        "source": case.source,
        "source_sha256": _source_sha256(case, source_root),
        "compiler": case.compiler,
        "compiler_path": str(compiler),
        "compiler_sha256": file_sha256(compiler) if compiler.is_file() else None,
        "compile_argv": argv,
        "pluc_version": version,
        "parameters_sha256": parameters_sha,
        "mutation_depth": max_depth,
        "mutation_generator": MUTATION_GENERATOR,
        "status": "measured",
        "note": case.note,
        "uplc_sha256": None,
        "rows": [],
    }
    if declared_gap(case):
        matrix["status"] = "excluded"
        matrix["note"] = case.note
        return matrix
    if uplc is None:
        matrix["status"] = "error"
        matrix["error"] = (
            "missing_tool" if compile_error.startswith("compiler not found:") else "compile"
        )
        # The compiler status from run_compile, including 0 and a signal.
        # None only when no compiler process was started.
        matrix["returncode"] = compile_returncode
        matrix["diagnostic"] = compile_error or "compiler produced no output"
        matrix["note"] = matrix["diagnostic"]
        return matrix
    sizes = script_sizes(uplc, pluc=pluc)
    matrix["uplc_sha256"] = sizes["uplc_sha256"]
    contexts = matrix_contexts(case, max_depth=max_depth)

    def one(item: tuple[str, object]) -> dict:
        name, ctx = item
        argument = render_arg(ctx)
        outcome = evaluate_arg(uplc, argument, pluc=pluc)
        row = {
            "name": name,
            "verdict": outcome["verdict"],
            "reject_kind": outcome["reject_kind"],
            "context_sha256": context_digest(ctx),
        }
        if outcome["verdict"] == "error":
            row["error"] = outcome["error"]
            row["returncode"] = outcome["returncode"]
            row["diagnostic"] = outcome["diagnostic"]
        return row

    # pluc is a separate process, so a few at a time is safe. The rows
    # are sorted afterwards, so the order of completion does not matter.
    workers = min(4, len(contexts)) or 1
    with ThreadPoolExecutor(max_workers=workers) as pool:
        rows = list(pool.map(one, contexts))
    failed = [row for row in rows if row["verdict"] == "error"]
    if failed:
        # A partial verdict list would let compare treat the surviving
        # rows as the whole experiment. Keep the diagnostic, drop the verdicts.
        first = failed[0]
        matrix["status"] = "error"
        matrix["error"] = first.get("error")
        matrix["returncode"] = first.get("returncode")
        matrix["diagnostic"] = "; ".join(
            f"{row['name']}: {row.get('diagnostic') or row.get('error')}" for row in failed
        )
        matrix["rows"] = []
        return matrix
    rows.sort(key=lambda row: row["name"])
    matrix["rows"] = rows
    return matrix


def load_document(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def _require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(message)


def _hex64(value: object) -> bool:
    return isinstance(value, str) and len(value) == 64 and all(
        character in "0123456789abcdef" for character in value
    )


def _validate_document(document: dict, label: str) -> dict[str, dict]:
    """Refuse an invalid matrix before any verdict is compared.

    An experiment error is not coverage. Empty coverage, duplicate ids,
    duplicate context names, and a verdict that is not accept or reject
    all fail closed.
    """
    cases = document.get("cases") if isinstance(document, dict) else None
    _require(isinstance(cases, list), f"{label}: not a matrix document")
    _require(bool(cases), f"{label}: coverage: empty matrix")
    indexed: dict[str, dict] = {}
    assert isinstance(cases, list)
    for case in cases:
        _require(isinstance(case, dict), f"{label}: a case is not an object")
        case_id = case.get("case_id")
        _require(isinstance(case_id, str) and bool(case_id), f"{label}: missing case id")
        _require(case_id not in indexed, f"{label}: duplicate case id {case_id}")
        if case.get("status") == "error" or case.get("error"):
            detail = case.get("diagnostic") or case.get("error")
            raise SystemExit(f"{label}: experiment error in {case_id}: {detail}")
        rows = case.get("rows")
        _require(isinstance(rows, list), f"{label}: {case_id} rows are missing")
        assert isinstance(rows, list)
        for row in rows:
            verdict = row.get("verdict") if isinstance(row, dict) else None
            if verdict not in ("accept", "reject"):
                name = row.get("name") if isinstance(row, dict) else None
                raise SystemExit(
                    f"{label}: {case_id} {name} is not a script verdict ({verdict})"
                )
        status = case.get("status")
        _require(
            status in ("measured", "excluded"),
            f"{label}: {case_id} invalid status {status}",
        )
        _require(bool(case.get("pluc_version")), f"{label}: {case_id} missing evaluator version")
        _require(
            bool(case.get("parameters_sha256")),
            f"{label}: {case_id} missing parameter digest",
        )
        _require(
            case.get("mutation_generator") == MUTATION_GENERATOR,
            f"{label}: {case_id} missing mutation configuration",
        )
        _require(isinstance(case.get("mutation_depth"), int), f"{label}: {case_id} missing mutation depth")
        _require(_hex64(case.get("source_sha256")), f"{label}: {case_id} missing source digest")
        names = []
        for row in rows:
            name = row.get("name")
            _require(isinstance(name, str) and bool(name), f"{label}: {case_id} missing context name")
            _require(name not in names, f"{label}: {case_id} duplicate context name {name}")
            names.append(name)
            if status == "excluded":
                continue
            _require(
                _hex64(row.get("context_sha256")),
                f"{label}: {case_id} {name} missing context digest",
            )
            kind = row.get("reject_kind")
            if row["verdict"] == "accept":
                _require(kind is None, f"{label}: {case_id} {name} accept carries a rejection kind")
            else:
                _require(kind in REJECT_KINDS, f"{label}: {case_id} {name} invalid rejection kind {kind}")
        if status == "excluded":
            _require(rows == [], f"{label}: {case_id} excluded coverage still has rows")
        else:
            _require(bool(rows), f"{label}: {case_id} measured coverage is empty")
        doc_version = document.get("pluc_version")
        if doc_version is not None:
            _require(
                doc_version == case.get("pluc_version"),
                f"{label}: document evaluator does not match {case_id}",
            )
        doc_parameters = document.get("parameters_sha256")
        if doc_parameters is not None:
            _require(
                doc_parameters == case.get("parameters_sha256"),
                f"{label}: document parameters do not match {case_id}",
            )
        indexed[case_id] = case
    return indexed


def _pair_cases(
    left: dict[str, dict],
    right: dict[str, dict],
    pairs: list[tuple[str, str]] | None,
) -> list[tuple[dict, dict]]:
    if pairs:
        seen_left = []
        seen_right = []
        paired: list[tuple[dict, dict]] = []
        for left_id, right_id in pairs:
            _require(left_id in left, f"pair names a missing baseline case {left_id}")
            _require(right_id in right, f"pair names a missing changed case {right_id}")
            _require(left_id not in seen_left and right_id not in seen_right, "duplicate pair")
            seen_left.append(left_id)
            seen_right.append(right_id)
            paired.append((left[left_id], right[right_id]))
        _require(
            set(seen_left) == set(left) and set(seen_right) == set(right),
            "the pair list does not cover the case set",
        )
        return paired
    if set(left) != set(right):
        raise SystemExit("the two matrices do not name the same cases")
    return [(left[key], right[key]) for key in sorted(left)]


def _same_coverage(before: dict, after: dict) -> None:
    """Fail when the two sides did not run the same inputs.

    Compiler and UPLC digests are allowed to differ: an experiment is a
    new binary. Source text, contexts, mutation setup, the evaluator and
    the protocol parameters are not.
    """
    case_id = before["case_id"]
    _require(
        before.get("status") == after.get("status"),
        f"coverage: status differs for {case_id}",
    )
    _require(
        before.get("source_sha256") == after.get("source_sha256"),
        f"coverage: source digest differs for {case_id}",
    )
    _require(
        before.get("mutation_depth") == after.get("mutation_depth")
        and before.get("mutation_generator") == after.get("mutation_generator"),
        f"coverage: mutation configuration differs for {case_id}",
    )
    _require(
        before.get("pluc_version") == after.get("pluc_version"),
        f"coverage: evaluator version differs for {case_id}",
    )
    _require(
        before.get("parameters_sha256") == after.get("parameters_sha256"),
        f"coverage: parameter digest differs for {case_id}",
    )
    if before.get("status") == "excluded":
        return
    left_names = [row["name"] for row in before["rows"]]
    right_names = [row["name"] for row in after["rows"]]
    if left_names != right_names and set(left_names) != set(right_names):
        raise SystemExit(f"coverage: context names differ for {case_id}")
    if set(left_names) != set(right_names):
        raise SystemExit(f"coverage: context names differ for {case_id}")
    brow = {row["name"]: row for row in before["rows"]}
    arow = {row["name"]: row for row in after["rows"]}
    for name in left_names:
        if brow[name].get("context_sha256") != arow[name].get("context_sha256"):
            raise SystemExit(f"coverage: context content differs for {case_id} {name}")


def compare_matrices(
    baseline: dict,
    changed: dict,
    *,
    pairs: list[tuple[str, str]] | None = None,
) -> list[dict]:
    """Verdict and rejection-kind changes between two matrices.

    The case sets must match, unless ``pairs`` names an explicit mapping
    (the deleted-compiler control). A single case is not paired just
    because each document has one. Context names that appear on only one
    side are a coverage error, not a semantic flip.
    """
    left = _validate_document(baseline, "baseline")
    right = _validate_document(changed, "changed")
    flips = []
    for before, after in _pair_cases(left, right, pairs):
        _same_coverage(before, after)
        if before.get("status") == "excluded":
            continue
        brow = {row["name"]: row for row in before["rows"]}
        arow = {row["name"]: row for row in after["rows"]}
        for name in [row["name"] for row in before["rows"]]:
            bver = brow[name]["verdict"]
            aver = arow[name]["verdict"]
            bkind = brow[name].get("reject_kind")
            akind = arow[name].get("reject_kind")
            if bver == aver and bkind == akind:
                continue
            flips.append(
                {
                    "case_id": before["case_id"],
                    "changed_case_id": after["case_id"],
                    "name": name,
                    "change": "verdict" if bver != aver else "reject_kind",
                    "baseline": bver,
                    "changed": aver,
                    "baseline_reject_kind": bkind,
                    "changed_reject_kind": akind,
                }
            )
    return flips


def write_document(path: Path, cases: list[dict], version: str, parameters_sha: str) -> None:
    document = {
        "cases": cases,
        "parameters_sha256": parameters_sha,
        "pluc_version": version,
    }
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(dumps(document), encoding="utf-8")


def cmd_matrix(args: argparse.Namespace) -> int:
    root = repo_root()
    parameters = load_parameters(args.parameters or default_parameters_path())
    version = pluc_version(args.pluc)
    work = args.work or args.out.with_suffix(args.out.suffix + ".work")
    work.mkdir(parents=True, exist_ok=True)
    if args.source:
        selected = []
    else:
        selected = select_cases(args.case)
    if args.source:
        selected = [
            Case(
                id=args.id or "adhoc",
                language=args.language or "pascard",
                source=str(Path(args.source).resolve()),
                compiler=args.compiler or "pascard",
                accepting=tuple(args.accepting or ()),
                rejecting=tuple(args.rejecting or ()),
                vesting_fixture=args.vesting_fixture,
                binary=str(Path(args.binary).resolve()) if args.binary else None,
                note=None,
            )
        ]
    matrices = []
    for case in selected:
        source_root = root
        run_case = case
        if args.source:
            source_path = Path(case.source)
            if not source_path.is_absolute():
                source_path = root / source_path
            source_path = source_path.resolve()
            try:
                relative = source_path.relative_to(root.resolve())
            except ValueError:
                source_root = source_path.parent
                run_case = Case(
                    id=case.id,
                    language=case.language,
                    source=source_path.name,
                    compiler=case.compiler,
                    accepting=case.accepting,
                    rejecting=case.rejecting,
                    vesting_fixture=case.vesting_fixture,
                    binary=case.binary,
                    note=case.note,
                )
            else:
                run_case = Case(
                    id=case.id,
                    language=case.language,
                    source=relative.as_posix(),
                    compiler=case.compiler,
                    accepting=case.accepting,
                    rejecting=case.rejecting,
                    vesting_fixture=case.vesting_fixture,
                    binary=case.binary,
                    note=case.note,
                )
        if declared_gap(run_case):
            uplc, err, argv, compiler, code = None, "", [], Path(run_case.compiler), None
        else:
            uplc, err, argv, compiler, code = compile_one(
                run_case, bindir=args.bindir.resolve() if args.bindir else None, work=work, root=source_root
            )
        matrices.append(
            build_matrix(
                run_case,
                uplc,
                pluc=args.pluc,
                version=version,
                compiler=compiler,
                argv=argv,
                compile_error=err,
                parameters_sha=str(parameters["sha256"]),
                max_depth=args.depth,
                source_root=source_root,
                compile_returncode=code,
            )
        )
    matrices.sort(key=lambda item: item["case_id"])
    write_document(args.out, matrices, version, str(parameters["sha256"]))
    failed = False
    for matrix in matrices:
        if matrix.get("status") == "excluded":
            print(f"{matrix['case_id']}: excluded")
            continue
        if matrix.get("status") == "error":
            failed = True
            print(
                f"experiment error: {matrix['case_id']}: {matrix.get('diagnostic') or matrix.get('error')}",
                file=sys.stderr,
            )
            continue
        counts: dict[str, int] = {}
        for row in matrix["rows"]:
            counts[row["verdict"]] = counts.get(row["verdict"], 0) + 1
        print(f"{matrix['case_id']}: {len(matrix['rows'])} rows {counts}")
    return 1 if failed else 0


def _parse_pairs(raw: list[str] | None) -> list[tuple[str, str]] | None:
    if not raw:
        return None
    pairs = []
    for item in raw:
        if item.count("=") != 1:
            raise SystemExit(f"pair must be LEFT=RIGHT: {item}")
        left, right = item.split("=", 1)
        if not left or not right:
            raise SystemExit(f"pair must be LEFT=RIGHT: {item}")
        pairs.append((left, right))
    return pairs


def cmd_compare(args: argparse.Namespace) -> int:
    flips = compare_matrices(
        load_document(args.baseline),
        load_document(args.changed),
        pairs=_parse_pairs(args.pair),
    )
    text = dumps(flips)
    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(text, encoding="utf-8")
    sys.stdout.write(text)
    if flips:
        print(f"{len(flips)} flip(s)", file=sys.stderr)
        return 1
    print("no flips", file=sys.stderr)
    return 0


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Verdict guard for compiled scripts.")
    sub = parser.add_subparsers(dest="command", required=True)

    matrix = sub.add_parser("matrix", help="Write the verdict matrix.")
    matrix.add_argument("--bindir", type=Path, default=None)
    matrix.add_argument("--out", type=Path, required=True)
    matrix.add_argument("--pluc", default="pluc")
    matrix.add_argument("--parameters", type=Path, default=None)
    matrix.add_argument("--case", action="append", default=None)
    matrix.add_argument("--work", type=Path, default=None)
    matrix.add_argument("--depth", type=int, default=MUTATION_DEPTH)
    matrix.add_argument("--source", default=None, help="One source, instead of the manifest.")
    matrix.add_argument("--binary", default=None, help="Compiler executable for --source.")
    matrix.add_argument("--compiler", default=None)
    matrix.add_argument("--language", default=None)
    matrix.add_argument("--id", default=None)
    matrix.add_argument("--accepting", action="append", default=None)
    matrix.add_argument("--rejecting", action="append", default=None)
    matrix.add_argument("--vesting-fixture", action="store_true")
    matrix.set_defaults(func=cmd_matrix)

    compare = sub.add_parser("compare", help="Fail when any verdict flips.")
    compare.add_argument("baseline", type=Path)
    compare.add_argument("changed", type=Path)
    compare.add_argument("--out", type=Path, default=None)
    compare.add_argument(
        "--pair",
        action="append",
        default=None,
        metavar="LEFT=RIGHT",
        help="Pair case ids explicitly. Required when the ids differ. "
        "Does not waive source, context, evaluator, or parameter identity.",
    )
    compare.set_defaults(func=cmd_compare)
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(sys.argv[1:] if argv is None else argv)
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
