#!/usr/bin/env python3
"""Verdict matrix of a program, a compare of two matrices, and equality
across cases of one matrix.

The matrix of a case is: one well-formed context for each of the six
script purposes; the case's accepting and rejecting contexts; the 13
malformed vesting shapes when the case is a vesting fixture; and a
bounded mutation of every field of each accepting context.

``compare`` exits 0 when every verdict and rejection kind agrees, and 1
when a verdict flips or a rejection kind changes. A check replaced by a
builtin fault fails the gate. An experiment error is not a verdict:
compare refuses a matrix that contains one. It also refuses two matrices
whose sources, contexts, evaluator, or parameters differ.

``equal`` checks named cases inside one matrix. They must name the same
rows and agree on the verdict and the rejection kind of every row. It
exits 1 when a verdict or a kind differs, and 2 when the row sets differ,
a named case is missing or failed, a cell is not a valid accept or reject
outcome, or the matrix cannot be read. Different sources are allowed:
that refusal stays in ``compare``.

``expect`` checks the declared contexts of the named cases. Each
``accept.<name>`` row must accept and each ``reject.<name>`` row must
reject. Purpose rows and mutations have no declared verdict. It exits 1
when a declared verdict differs, and 2 when a case or a declared row is
missing, a case failed or is excluded, or a cell is not a valid outcome.

``--profile unchecked`` is for a matrix built with ``--unchecked``. A
ledger-context row is reported and not compared when that class is off,
and a purpose row is reported and not compared when purpose is off. A
row that changes the redeemer, the datum, or another user value is
compared. With fault-guards off, ``compare`` still requires every
compared verdict to match, and allows only a rejection kind change from
``check`` to ``evaluator``. ``equal`` still requires the compared rows,
kinds included, to match across the named cases.

``--profile d2`` is the D2 reject-kind rule (user decision 2026-11-05):
every compared verdict must still match — accept to reject is a flip —
but a default-level row whose verdict stays reject may move its
rejection kind between ``check`` and ``evaluator``; that move is
reported, not flipped. Any other kind change is a flip. Rows compiled
below O3 stay strict: the allowance needs default/O3 emission on both
sides (read off each case's recorded compile command). ``compare`` is
directional (baseline to changed: only ``check`` to ``evaluator`` moves
are reported); ``equal`` compares sibling languages with no temporal
direction, so either side may carry the named check. ``equal`` also
accepts ``--profile unchecked,d2``: the class-off waivers plus the D2
kind allowance, for matrices built with ``--unchecked`` at the default
level.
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
CHECK_CLASSES = ("ledger-context", "fault-guards", "purpose")


def classes_off(argv: list[str]) -> frozenset[str]:
    """Classes turned off by ``--unchecked`` / ``--checked`` in a compile argv.

    ``--checked`` wins, including ``--checked=all``. An unknown token is
    ignored: the compiler already rejected it, so this matrix has no rows.
    """
    unchecked: set[str] = set()
    checked: set[str] = set()
    checked_all = False
    index = 0
    while index < len(argv):
        token = argv[index]
        if token == "--":
            break
        flag = None
        value = None
        for name in ("--unchecked", "--checked"):
            if token == name:
                flag = name
                index += 1
                if index < len(argv):
                    value = argv[index]
                break
            prefix = name + "="
            if token.startswith(prefix):
                flag = name
                value = token[len(prefix) :]
                break
        if flag is None or value is None:
            index += 1
            continue
        names = [part.strip() for part in value.split(",") if part.strip()]
        known = [name for name in names if name in CHECK_CLASSES]
        if flag == "--unchecked":
            unchecked.update(known)
        else:
            if "all" in names:
                checked_all = True
            checked.update(known)
        index += 1
    if checked_all:
        return frozenset()
    return frozenset(
        name for name in CHECK_CLASSES if name in unchecked and name not in checked
    )


def row_subject(name: str) -> str:
    """``purpose``, ``ledger``, or ``user`` for one matrix row.

    The spending datum, including its Maybe wrapper, and the redeemer are
    user data. The ScriptInfo tag is the purpose. TxInfo, the context
    shape, the spent output reference, and the rest of the ScriptInfo
    shape are ledger-built.
    """
    if name.startswith("purpose."):
        return "purpose"
    if name.startswith("malformed.reference_"):
        return "ledger"
    if not name.startswith("mutate."):
        return "user"
    head, separator, kind = name.rpartition(":")
    if not separator:
        return "user"
    root_at = head.find(".root")
    if root_at < 0:
        return "user"
    path = head[root_at + 1 :]
    if path == "root.2" and kind == "wrong_tag":
        return "purpose"
    if (
        path == "root"
        or path.startswith("root.0")
        or path.startswith("root.2.0")
        or path == "root.2"
    ):
        return "ledger"
    return "user"


def _waived(subject: str, off: frozenset[str]) -> bool:
    if subject == "ledger" and "ledger-context" in off:
        return True
    if subject == "purpose" and "purpose" in off:
        return True
    return False


def _fault_kind_only(
    before_verdict: object,
    before_kind: object,
    after_verdict: object,
    after_kind: object,
) -> bool:
    """A check that became the builtin fault, with the verdict unchanged."""
    return (
        before_verdict == after_verdict == "reject"
        and before_kind == "check"
        and after_kind == "evaluator"
    )


def _d2_equal_kind_only(
    reference_verdict: object,
    reference_kind: object,
    verdict: object,
    kind: object,
) -> bool:
    """A D2 reject-kind move across sibling languages, verdict unchanged.

    ``equal`` has no temporal direction: D2 drops kind probes
    per frontend, so at the default level either side may carry the
    named check while the other faults in the evaluator. Same reject
    verdict with kinds differing only within check/evaluator is the
    same verdict under D2 (user decision 2026-11-05).
    """
    return (
        reference_verdict == verdict == "reject"
        and reference_kind in ("check", "evaluator")
        and kind in ("check", "evaluator")
        and reference_kind != kind
    )


def _classes_of_case(case: dict) -> frozenset[str] | str:
    argv = case.get("compile_argv")
    if not isinstance(argv, list) or not argv or not all(isinstance(item, str) for item in argv):
        return "missing compile_argv"
    return classes_off(argv)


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


def _verdict_kind_error(label: str, case_id: str, name: str, row: dict) -> str | None:
    """Cell rule shared by compare and equal, so the two modes cannot drift.

    A reject needs a string in REJECT_KINDS. An accept may carry only an
    absent or null kind. The text names the case and the row. ``label``
    is the mode prefix (``baseline``, ``changed``, or ``equal``).
    """
    kind = row.get("reject_kind")
    if row["verdict"] == "accept":
        if kind is not None:
            return f"{label}: {case_id} {name} accept carries a rejection kind"
        return None
    # A list or object is not a member of the set; it is an invalid kind.
    if not isinstance(kind, str) or kind not in REJECT_KINDS:
        return f"{label}: {case_id} {name} invalid rejection kind {kind}"
    return None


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
            detail = _verdict_kind_error(label, case_id, name, row)
            if detail is not None:
                raise SystemExit(detail)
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


def _argv_opts_below_o3(argv: object) -> bool:
    """True when a compile argv selects below-O3 output.

    D2 (user decision 2026-11-05) drops kind probes only at default/O3:
    ``-O0``/``-O1``/``-O2`` (and ``--no-optimize``) keep every named
    check, so a kind change on such a row is never the D2 rule. An
    unreadable argv stays strict, and so do an empty argv (real
    compiles always record the program and its subcommand) and a
    trailing bare ``-O`` whose level is unknown.
    """
    if (
        not isinstance(argv, list)
        or not argv
        or not all(isinstance(item, str) for item in argv)
    ):
        return True
    for index, token in enumerate(argv):
        if token == "--no-optimize":
            return True
        if token == "-O":
            if index + 1 >= len(argv) or argv[index + 1].strip() in (
                "0",
                "1",
                "2",
            ):
                return True
        elif (
            token.startswith("-O")
            and len(token) > 2
            and token[2:].strip() in ("0", "1", "2")
        ):
            return True
    return False


def d2_compare(
    baseline: dict,
    changed: dict,
    *,
    pairs: list[tuple[str, str]] | None = None,
) -> tuple[list[dict], list[dict]]:
    """Compare under the D2 reject-kind rule (user decision 2026-11-05).

    Returns ``(flips, reported)``. Every compared verdict must match:
    accept to reject (or the reverse) is a flip. A default-level row
    whose verdict stays reject and whose rejection kind moves from
    ``check`` to ``evaluator`` is the same verdict under D2 and is
    reported, not flipped. Any other kind change is a flip. Rows
    compiled below O3 stay strict: the allowance needs default/O3
    emission on both sides, read off each case's ``compile_argv``
    (a missing or unreadable argv stays strict).
    """
    left = _validate_document(baseline, "baseline")
    right = _validate_document(changed, "changed")
    flips: list[dict] = []
    reported: list[dict] = []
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
            item = _difference(before, after, name, bver, aver, bkind, akind)
            if (
                _fault_kind_only(bver, bkind, aver, akind)
                and not _argv_opts_below_o3(before.get("compile_argv"))
                and not _argv_opts_below_o3(after.get("compile_argv"))
            ):
                reported.append(item)
                continue
            flips.append(item)
    return flips, reported


def _difference(
    before: dict,
    after: dict,
    name: str,
    bver: object,
    aver: object,
    bkind: object,
    akind: object,
) -> dict:
    return {
        "case_id": before["case_id"],
        "changed_case_id": after["case_id"],
        "name": name,
        "change": "verdict" if bver != aver else "reject_kind",
        "baseline": bver,
        "changed": aver,
        "baseline_reject_kind": bkind,
        "changed_reject_kind": akind,
        "subject": row_subject(name),
    }


def unchecked_compare(
    baseline: dict,
    changed: dict,
    *,
    pairs: list[tuple[str, str]] | None = None,
) -> tuple[list[dict], list[dict]]:
    """Compare a checked matrix with one built under ``--unchecked``.

    Returns ``(flips, reported)``. A ledger row is reported, not a flip,
    when ledger-context is off on the changed compile. A purpose row is
    reported when purpose is off. Compared rows must keep the verdict.
    With fault-guards off, the only allowed kind change is ``check`` to
    ``evaluator``.
    """
    left = _validate_document(baseline, "baseline")
    right = _validate_document(changed, "changed")
    flips: list[dict] = []
    reported: list[dict] = []
    for before, after in _pair_cases(left, right, pairs):
        _same_coverage(before, after)
        if before.get("status") == "excluded":
            continue
        off = _classes_of_case(after)
        if isinstance(off, str):
            raise SystemExit(f"changed: {after['case_id']}: {off}")
        brow = {row["name"]: row for row in before["rows"]}
        arow = {row["name"]: row for row in after["rows"]}
        for name in [row["name"] for row in before["rows"]]:
            bver = brow[name]["verdict"]
            aver = arow[name]["verdict"]
            bkind = brow[name].get("reject_kind")
            akind = arow[name].get("reject_kind")
            if bver == aver and bkind == akind:
                continue
            item = _difference(before, after, name, bver, aver, bkind, akind)
            if _waived(item["subject"], off):
                reported.append(item)
                continue
            if "fault-guards" in off and _fault_kind_only(bver, bkind, aver, akind):
                continue
            flips.append(item)
    return flips, reported


def write_document(path: Path, cases: list[dict], version: str, parameters_sha: str) -> None:
    document = {
        "cases": cases,
        "parameters_sha256": parameters_sha,
        "pluc_version": version,
    }
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(dumps(document), encoding="utf-8")


def _case_with_args(case: Case, extra: tuple[str, ...]) -> Case:
    return Case(
        id=case.id,
        language=case.language,
        source=case.source,
        compiler=case.compiler,
        accepting=case.accepting,
        rejecting=case.rejecting,
        vesting_fixture=case.vesting_fixture,
        compile_args=case.compile_args + extra,
        binary=case.binary,
        note=case.note,
        params_json=case.params_json,
        profile=case.profile,
    )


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
                compile_args=tuple(args.compile_arg or ()),
                binary=str(Path(args.binary).resolve()) if args.binary else None,
                note=None,
            )
        ]
    extra_args = tuple(args.compile_arg or ())
    if extra_args and not args.source:
        selected = [_case_with_args(case, extra_args) for case in selected]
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
                    compile_args=case.compile_args,
                    binary=case.binary,
                    note=case.note,
                    params_json=case.params_json,
                    profile=case.profile,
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
                    compile_args=case.compile_args,
                    binary=case.binary,
                    note=case.note,
                    params_json=case.params_json,
                    profile=case.profile,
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


def _report_line(item: dict) -> str:
    return (
        f"reported {item['changed_case_id']} {item['name']} "
        f"{_verdict_cell(item['baseline'], item['baseline_reject_kind'])} -> "
        f"{_verdict_cell(item['changed'], item['changed_reject_kind'])}"
    )


def cmd_compare(args: argparse.Namespace) -> int:
    baseline = load_document(args.baseline)
    changed = load_document(args.changed)
    pairs = _parse_pairs(args.pair)
    reported: list[dict] = []
    if args.profile == "unchecked":
        flips, reported = unchecked_compare(baseline, changed, pairs=pairs)
    elif args.profile == "d2":
        flips, reported = d2_compare(baseline, changed, pairs=pairs)
    elif args.profile is not None:
        print(f"compare: unknown profile {args.profile}", file=sys.stderr)
        return 2
    else:
        flips = compare_matrices(baseline, changed, pairs=pairs)
    text = dumps(flips)
    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(text, encoding="utf-8")
    sys.stdout.write(text)
    for item in reported:
        print(_report_line(item), file=sys.stderr)
    if reported:
        noun = "row" if len(reported) == 1 else "rows"
        print(f"{len(reported)} {noun} reported, not compared", file=sys.stderr)
    if flips:
        print(f"{len(flips)} flip(s)", file=sys.stderr)
        return 1
    print("no flips", file=sys.stderr)
    return 0


def _equal_error(message: str) -> int:
    print(message, file=sys.stderr)
    return 2


def _verdict_cell(verdict: object, kind: object) -> str:
    shown = "None" if kind is None else str(kind)
    return f"{verdict}/{shown}"


def _index_matrix_cases(
    document: object,
    wanted: list[str],
    label: str = "equal",
) -> dict[str, dict] | str:
    """Named cases, or a diagnostic when the document cannot be used."""
    cases = document.get("cases") if isinstance(document, dict) else None
    if not isinstance(cases, list):
        return f"{label}: not a matrix document"
    indexed: dict[str, dict] = {}
    occurrences: dict[str, int] = {}
    for case in cases:
        if not isinstance(case, dict):
            return f"{label}: a case is not an object"
        case_id = case.get("case_id")
        if not isinstance(case_id, str) or not case_id:
            return f"{label}: missing case id"
        occurrences[case_id] = occurrences.get(case_id, 0) + 1
        indexed[case_id] = case
    duplicated = [case_id for case_id in wanted if occurrences.get(case_id, 0) > 1]
    if duplicated:
        return f"{label}: duplicate case id " + ", ".join(duplicated)
    return indexed


def _experiment_failure(case: dict) -> str | None:
    """A compile or experiment failure has no verdict rows to compare."""
    status = case.get("status")
    if status == "error" or case.get("error"):
        detail = case.get("diagnostic") or case.get("error") or "experiment error"
        return str(detail)
    rows = case.get("rows")
    if status != "measured" or not isinstance(rows, list) or len(rows) == 0:
        detail = case.get("diagnostic") or case.get("note") or f"status {status}"
        return f"no verdict rows ({detail})"
    for row in rows:
        verdict = row.get("verdict") if isinstance(row, dict) else None
        if verdict not in ("accept", "reject"):
            name = row.get("name") if isinstance(row, dict) else None
            return f"row {name} is not a script verdict ({verdict})"
    return None


def _index_rows(case_id: str, rows: list) -> dict[str, dict] | str:
    indexed: dict[str, dict] = {}
    for row in rows:
        if not isinstance(row, dict):
            return f"equal: {case_id} has a row that is not an object"
        name = row.get("name")
        if not isinstance(name, str) or not name:
            return f"equal: {case_id} has a row with no name"
        if name in indexed:
            return f"equal: duplicate row name in {case_id}: {name}"
        indexed[name] = row
    return indexed


def _row_set_message(
    case_id: str,
    reference: str,
    only_reference: list[str],
    only_case: list[str],
) -> str:
    parts = []
    if only_reference:
        parts.append("only in " + reference + ": " + ", ".join(only_reference))
    if only_case:
        parts.append("only in " + case_id + ": " + ", ".join(only_case))
    return f"equal: row names differ for {case_id}: " + "; ".join(parts)


def equal_cases(
    document: object,
    case_ids: list[str],
    reference: str,
    profile: str | None = None,
) -> tuple[int, str, dict | None]:
    """Compare named cases in one matrix to ``reference``.

    Returns ``(status, text, payload)``. Status 0 is identical coverage
    and identical verdicts. Status 1 is a verdict or rejection-kind
    difference. Status 2 is a usage or input problem; ``text`` is the
    diagnostic and ``payload`` is ``None``. Profiles relax kind
    comparison only: ``unchecked`` waives ledger/purpose rows when those
    classes are off, and ``d2`` reports (not diffs) a same-verdict
    reject row whose kind moves between ``check`` and ``evaluator`` at
    the default level, strict below O3. Accept to reject (or the
    reverse) is always a difference. A difference in row names is
    status 2, never status 0. So is a cell that is not a valid accept
    or reject outcome, including when both sides carry the same invalid
    cell. Every selected case, the reference included, is checked before
    any comparison or payload is built.

    Source bytes are not required to match. ``compare`` keeps that rule
    for two matrices. Both modes use ``_verdict_kind_error``.
    """
    if len(case_ids) != len(set(case_ids)):
        repeated = sorted({case_id for case_id in case_ids if case_ids.count(case_id) > 1})
        message = "equal: duplicate case " + ", ".join(repeated)
        return 2, message, None
    if len(case_ids) < 2:
        return 2, "equal: fewer than two cases", None
    if reference not in case_ids:
        return 2, f"equal: reference {reference} is not a named case", None
    indexed = _index_matrix_cases(document, case_ids)
    if isinstance(indexed, str):
        return 2, indexed, None
    missing = [case_id for case_id in case_ids if case_id not in indexed]
    if missing:
        return 2, "equal: missing case " + ", ".join(missing), None
    failures = []
    for case_id in case_ids:
        detail = _experiment_failure(indexed[case_id])
        if detail is not None:
            failures.append(f"equal: experiment failure in {case_id}: {detail}")
    if failures:
        return 2, "\n".join(failures), None

    tables: dict[str, dict[str, dict]] = {}
    for case_id in case_ids:
        rows = indexed[case_id]["rows"]
        table = _index_rows(case_id, rows)
        if isinstance(table, str):
            return 2, table, None
        tables[case_id] = table

    # Before coverage or verdict comparison, and before any payload exists.
    kind_errors = []
    for case_id in case_ids:
        for name in sorted(tables[case_id]):
            detail = _verdict_kind_error("equal", case_id, name, tables[case_id][name])
            if detail is not None:
                kind_errors.append(detail)
    if kind_errors:
        return 2, "\n".join(kind_errors), None

    reference_names = set(tables[reference])
    coverage = []
    others = [case_id for case_id in case_ids if case_id != reference]
    for case_id in others:
        names = set(tables[case_id])
        if names == reference_names:
            continue
        only_reference = sorted(reference_names - names)
        only_case = sorted(names - reference_names)
        coverage.append(_row_set_message(case_id, reference, only_reference, only_case))
    if coverage:
        return 2, "\n".join(coverage), None

    parts: set[str] = set()
    if profile is not None:
        if not isinstance(profile, str):
            return 2, f"equal: unknown profile {profile}", None
        parts = set(profile.split(","))
        if not parts <= {"unchecked", "d2"}:
            return 2, f"equal: unknown profile {profile}", None
    off: frozenset[str] | None = None
    if "unchecked" in parts:
        found: list[frozenset[str]] = []
        for case_id in case_ids:
            parsed = _classes_of_case(indexed[case_id])
            if isinstance(parsed, str):
                return 2, f"equal: {case_id}: {parsed}", None
            found.append(parsed)
        if any(item != found[0] for item in found):
            return 2, "equal: unchecked profile: check classes differ", None
        off = found[0]
    d2 = "d2" in parts

    results = []
    lines = []
    differing_cases = 0
    reported_count = 0
    for case_id in others:
        diffs = []
        reported = []
        for name in sorted(reference_names):
            before = tables[reference][name]
            after = tables[case_id][name]
            before_verdict = before.get("verdict")
            after_verdict = after.get("verdict")
            before_kind = before.get("reject_kind")
            after_kind = after.get("reject_kind")
            if before_verdict == after_verdict and before_kind == after_kind:
                continue
            item = {
                "name": name,
                "reference_verdict": before_verdict,
                "reference_reject_kind": before_kind,
                "verdict": after_verdict,
                "reject_kind": after_kind,
            }
            if off is not None and _waived(row_subject(name), off):
                reported.append({**item, "subject": row_subject(name)})
                continue
            if (
                d2
                and _d2_equal_kind_only(
                    before_verdict, before_kind, after_verdict, after_kind
                )
                and not _argv_opts_below_o3(
                    indexed[reference].get("compile_argv")
                )
                and not _argv_opts_below_o3(
                    indexed[case_id].get("compile_argv")
                )
            ):
                reported.append({**item, "subject": row_subject(name)})
                continue
            diffs.append(item)
        if diffs:
            differing_cases += 1
        reported_count += len(reported)
        noun = "row" if len(diffs) == 1 else "rows"
        lines.append(f"{case_id}: {len(diffs)} differing {noun}")
        for item in reported:
            lines.append(
                f"reported {case_id} {item['name']} "
                f"{_verdict_cell(item['reference_verdict'], item['reference_reject_kind'])} -> "
                f"{_verdict_cell(item['verdict'], item['reject_kind'])}"
            )
        for diff in diffs:
            lines.append(
                f"{case_id} {diff['name']} "
                f"{_verdict_cell(diff['reference_verdict'], diff['reference_reject_kind'])} -> "
                f"{_verdict_cell(diff['verdict'], diff['reject_kind'])}"
            )
        result = {
            "case": case_id,
            "count": len(diffs),
            "rows": diffs,
            "reported": reported,
        }
        results.append(result)
    if reported_count:
        noun = "row" if reported_count == 1 else "rows"
        lines.append(f"{reported_count} {noun} reported, not compared")
    if differing_cases == 0 and reported_count:
        lines.append(f"all compared rows equal to {reference}")
    elif differing_cases == 0:
        lines.append(f"all equal to {reference}")
    elif differing_cases == 1:
        lines.append(f"1 case differs from {reference}")
    else:
        lines.append(f"{differing_cases} cases differ from {reference}")
    payload = {
        "cases": list(case_ids),
        "reference": reference,
        "results": results,
    }
    return (1 if differing_cases else 0), "\n".join(lines) + "\n", payload


def _declared_rows(case_id: str, manifest: Case) -> list[tuple[str, str]] | str:
    """Manifest accept/reject names for one case, as matrix row names."""
    if not manifest.accepting:
        return f"expect: {case_id}: no accepting context"
    declared = [(f"accept.{name}", "accept") for name in manifest.accepting]
    declared += [(f"reject.{name}", "reject") for name in manifest.rejecting]
    return declared


def expect_cases(document: object, case_ids: list[str]) -> tuple[int, str]:
    """Check declared accept and reject rows. Returns (status, text).

    Status 0: every declared row has its verdict. Status 1: a declared
    verdict differs. Status 2: the document, a case, or a declared row
    cannot be checked. An unknown case id is refused before the document
    is read for verdicts.
    """
    ordered: list[str] = []
    for case_id in case_ids:
        if case_id not in ordered:
            ordered.append(case_id)
    manifests = {case.id: case for case in select_cases(ordered)}
    indexed = _index_matrix_cases(document, ordered, "expect")
    if isinstance(indexed, str):
        return 2, indexed + "\n"
    problems: list[str] = []
    mismatches: list[str] = []
    held: list[str] = []
    for case_id in ordered:
        case = indexed.get(case_id)
        if case is None:
            problems.append(f"expect: missing case {case_id}")
            continue
        failure = _experiment_failure(case)
        if failure is not None:
            problems.append(f"expect: {case_id}: {failure}")
            continue
        rows = _index_rows(case_id, case["rows"])
        if isinstance(rows, str):
            problems.append(rows.replace("equal:", "expect:", 1))
            continue
        declared = _declared_rows(case_id, manifests[case_id])
        if isinstance(declared, str):
            problems.append(declared)
            continue
        case_bad = False
        for name, wanted in declared:
            row = rows.get(name)
            if row is None:
                problems.append(f"expect: {case_id}: missing row {name}")
                case_bad = True
                continue
            cell = _verdict_kind_error("expect", case_id, name, row)
            if cell is not None:
                problems.append(cell)
                case_bad = True
                continue
            if row["verdict"] != wanted:
                mismatches.append(
                    f"{case_id} {name} expected {wanted}, "
                    f"got {_verdict_cell(row['verdict'], row.get('reject_kind'))}"
                )
                case_bad = True
        if not case_bad:
            held.append(f"{case_id}: declared verdicts hold")
    if problems:
        return 2, "\n".join(problems) + "\n"
    if mismatches:
        count = len(mismatches)
        noun = "verdict differs" if count == 1 else "verdicts differ"
        lines = held + mismatches + [f"{count} declared {noun}"]
        return 1, "\n".join(lines) + "\n"
    if len(held) == 1:
        tail = "1 case matches declared verdicts"
    else:
        tail = f"{len(held)} cases match declared verdicts"
    return 0, "\n".join(held + [tail]) + "\n"


def cmd_expect(args: argparse.Namespace) -> int:
    try:
        document = load_document(args.matrix)
    except (OSError, UnicodeError, json.JSONDecodeError) as exc:
        detail = " ".join(str(exc).split())
        print(f"expect: cannot read {args.matrix}: {detail}", file=sys.stderr)
        return 2
    status, text = expect_cases(document, list(args.case or []))
    if status == 2:
        if text:
            print(text, end="" if text.endswith("\n") else "\n", file=sys.stderr)
        return 2
    sys.stdout.write(text)
    return status


def cmd_equal(args: argparse.Namespace) -> int:
    case_ids = list(args.case or [])
    reference = case_ids[0] if args.reference is None else args.reference
    try:
        document = load_document(args.matrix)
    except (OSError, UnicodeError, json.JSONDecodeError) as exc:
        detail = " ".join(str(exc).split())
        return _equal_error(f"equal: cannot read {args.matrix}: {detail}")
    status, text, payload = equal_cases(document, case_ids, reference, args.profile)
    if status == 2:
        if text:
            print(text, file=sys.stderr)
        return 2
    sys.stdout.write(text)
    if args.json_out is not None:
        args.json_out.parent.mkdir(parents=True, exist_ok=True)
        args.json_out.write_text(dumps(payload), encoding="utf-8")
    return status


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
    matrix.add_argument(
        "--compile-arg",
        action="append",
        default=None,
        help="Extra compiler argument, repeated. "
        "Example: --compile-arg=--unchecked=ledger-context",
    )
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
    compare.add_argument(
        "--profile",
        choices=("unchecked", "d2"),
        default=None,
        help="unchecked: report ledger and purpose rows when those classes "
        "are off, and allow check to become evaluator when fault-guards is off. "
        "d2: same verdict required, but a default-level reject row may move "
        "from check to evaluator (the D2 reject-kind rule); rows compiled "
        "below O3 stay strict.",
    )
    compare.set_defaults(func=cmd_compare)

    equal = sub.add_parser(
        "equal",
        help="Fail unless named cases in one matrix share verdicts and rejection kinds.",
    )
    equal.add_argument("matrix", type=Path)
    equal.add_argument("--case", action="append", required=True, dest="case")
    equal.add_argument(
        "--reference",
        default=None,
        help="Case the others are compared with. Default: the first --case.",
    )
    equal.add_argument(
        "--json",
        type=Path,
        default=None,
        dest="json_out",
        help="Write the per-case differences as JSON.",
    )
    equal.add_argument(
        "--profile",
        default=None,
        help="unchecked: user-data rows must match, including the rejection "
        "kind. Ledger and purpose rows are reported and not compared when "
        "those classes are off. d2: the D2 reject-kind rule — a "
        "same-verdict reject row may move between check and evaluator at "
        "the default level (reported, not a difference); rows compiled "
        "below O3 stay strict. unchecked,d2: both allowances together.",
    )
    equal.set_defaults(func=cmd_equal)

    expect = sub.add_parser(
        "expect",
        help="Fail unless each declared accept and reject context has its verdict.",
    )
    expect.add_argument("matrix", type=Path)
    expect.add_argument("--case", action="append", required=True, dest="case")
    expect.set_defaults(func=cmd_expect)
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(sys.argv[1:] if argv is None else argv)
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
