#!/usr/bin/env python3
"""Pure proposed document bytes. This module never reads or writes acceptance.

Freeze this scratch snapshot before measuring policy roots. Later acceptance
must independently derive the same rows and approve these exact bytes.
"""
import argparse
import copy
import hashlib
import json
from pathlib import Path
import shutil
import tempfile

import check_family_contract_coverage as law


def canonical(value):
    return json.dumps(value, sort_keys=True, indent=2, allow_nan=False) + "\n"


def render(manifest, proposed_rows, observations):
    law.check_manifest_shape(manifest)
    selected = law.publication_source_bindings(manifest)
    expected = {tuple(row[:3]) for row in manifest["implementation_rows"]}
    keys = [tuple(row[:3]) for row in proposed_rows]
    if len(keys) != 40 or len(set(keys)) != 40 or set(keys) != expected:
        raise ValueError("PREVIEW: exact forty distinct proposed routes required")
    declarations = {tuple(row[:3]): row[4] for row in manifest["implementation_rows"]}
    for row in proposed_rows:
        if (len(row) != 6 or row[4] not in law.LEVEL_ORDER
                or row[3] != declarations[tuple(row[:3])]
                or not isinstance(row[5], str) or not row[5]):
            raise ValueError("PREVIEW: invalid proposed level/gate")
    # This summary is descriptive input, not a machine-evidence validator or
    # a review verdict. Bind its source inventory so the preview cannot use
    # duplicated, borrowed or stale sources to manufacture its counts.
    languages = {".pascard": "PasCard", ".abas": "AdaBasic", ".clog": "CardaLog", ".karda": "Karda"}
    sources = {row[1]: row for row in manifest["source_rows"]
               if row[1].startswith("examples/family/contracts/")
               and Path(row[1]).suffix in languages}
    seen = set()
    for row in observations["implementations"]:
        path = row["source_path"]
        if path not in sources or path in seen:
            raise ValueError("PREVIEW: foreign or duplicate observed source")
        seen.add(path)
        current = hashlib.sha256(b"cabol.family.source\x1f" + (law.ROOT / path).read_bytes()).hexdigest()
        if current != row["source_root"]:
            raise ValueError("PREVIEW: stale observed source")
        if any(type(row[field]) is not bool for field in ("parser_located", "checker_located")):
            raise ValueError("PREVIEW: invalid located summary")
    if seen != set(sources) or len(seen) != 53:
        raise ValueError("PREVIEW: exact fifty-three source observations required")
    selected_paths = {binding["path"] for binding in selected.values()}
    if not selected_paths <= seen:
        raise ValueError("PREVIEW: selected source observation missing")
    proposal = copy.deepcopy(manifest)
    unused = sorted((sources[path][5], languages[Path(path).suffix], Path(path).stem)
                    for path in seen - selected_paths)
    notes = [f"{policy}/{language}/{variant}: compiled and measured, "
             "but is not selected as qualifying implementation evidence"
             for policy, language, variant in unused]
    promotion = (sorted(proposed_rows), notes)
    gates = law.derived_implementation_gates(proposal, promotion=promotion)
    for row in proposal["implementation_rows"]:
        row[4:6] = gates[tuple(row[:3])]
    cells = law.derived_cell_gates(proposal, promotion=promotion)
    for row in proposal["cell_rows"]:
        row[2:4] = cells[tuple(row[:2])]
    law.check_manual_hashes()
    law.check_r3_block(proposal)
    files = {str(law.MANIFEST.relative_to(law.ROOT)): canonical(proposal)}
    block = law.generated_block(proposal, promotion=promotion)
    for path in law.DOCS:
        old = path.read_text()
        if old.count(law.BLOCK_BEGIN) != 1 or old.count(law.BLOCK_END) != 1:
            raise ValueError("PREVIEW: generated document markers")
        files[str(path.relative_to(law.ROOT))] = (old.split(law.BLOCK_BEGIN, 1)[0]
            + block + old.split(law.BLOCK_END, 1)[1])
    files[str(law.REPORT.relative_to(law.ROOT))] = law.report_text(
        proposal, promotion=promotion, observations=observations)
    return {"status": "UNACCEPTED", "files": files,
            "r3_sha256": hashlib.sha256(law.R3_AUTHORITY.read_bytes()).hexdigest(),
            "observations_sha256": hashlib.sha256(canonical(observations).encode()).hexdigest(),
            "proposed_rows": [list(row) for row in sorted(proposed_rows)]}


def write(candidate, destination):
    destination = Path(destination)
    parent = destination.parent
    permitted = [Path(tempfile.gettempdir()).resolve(), Path("/tmp").resolve()]
    if (candidate.get("status") != "UNACCEPTED" or not destination.is_absolute()
            or parent != parent.resolve() or destination.name in ("", ".", "..")
            or not any(parent.is_relative_to(root) for root in permitted)
            or destination.is_relative_to(law.ROOT.resolve())):
        raise ValueError("PREVIEW: new canonical temporary destination required")
    for ancestor in (parent, *parent.parents):
        if any((ancestor / marker).exists() for marker in (".git", "dune-project", "receipt.json")):
            raise ValueError("PREVIEW: checkout/publication destination forbidden")
    # Exclusive reservation exposes only an explicitly unaccepted scratch
    # directory. UNACCEPTED.json is written last; no partial acceptance exists.
    try:
        destination.mkdir(mode=0o700)
    except FileExistsError as error:
        raise ValueError("PREVIEW: destination exists") from error
    try:
        rows = []
        for relative, text in sorted(candidate["files"].items()):
            path = Path(relative)
            if path.is_absolute() or ".." in path.parts or path.as_posix() != relative:
                raise ValueError("PREVIEW: invalid document path")
            output = destination / path
            output.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
            data = text.encode()
            with output.open("xb") as stream:
                stream.write(data)
            rows.append({"path": relative, "bytes": len(data),
                         "sha256": hashlib.sha256(data).hexdigest()})
        envelope = {key: value for key, value in candidate.items() if key != "files"}
        envelope.update(schema="cabol.family.unaccepted-document-preview/1", files=rows)
        with (destination / "UNACCEPTED.json").open("x") as stream:
            stream.write(canonical(envelope))
    except BaseException:
        shutil.rmtree(destination)
        raise


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--proposed-rows", type=Path, required=True)
    parser.add_argument("--observations", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    proposal = law.loads_strict_json(args.proposed_rows.read_text(), "PREVIEW-ROWS")
    if (not isinstance(proposal, dict) or set(proposal) != {"schema", "status", "rows"}
            or proposal["schema"] != "cabol.family.proposed-levels/1"
            or proposal["status"] != "UNACCEPTED"):
        parser.error("explicit UNACCEPTED proposed-levels/1 input required")
    observations = law.loads_strict_json(args.observations.read_text(), "PREVIEW-OBSERVATIONS")
    candidate = render(law.load_manifest(), proposal["rows"], observations)
    write(candidate, args.output)
    print("UNACCEPTED document preview written; no evidence or review accepted")


if __name__ == "__main__":
    main()
