"""Bounded source-control preparation, before candidate construction.

During this package the API is used only by explicit compiler-control tests.
Stage 2 authority/manifest pinning is added after reviewed facts are frozen;
this development control is not a qualifying contract oracle.
"""
import json
from pathlib import Path
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
OCAMLC = Path("/nix/store/g33vax2gr1mai9vlrg2zigd17xzvz4h7-ocaml-5.3.0/bin/ocamlc")


def command(argv, cwd):
    result = subprocess.run([str(x) for x in argv], cwd=cwd, capture_output=True, timeout=10)
    if result.returncode:
        raise ValueError("COMPILER_CONTROL: " + result.stderr.decode(errors="replace"))
    return result.stdout


def compile_probe(scratch):
    scratch = Path(scratch)
    source = scratch / "stage2_probe.ml"
    source.write_bytes((HERE / source.name).read_bytes())
    executable = scratch / "stage2_probe"
    command([OCAMLC, "-w", "-a", "-I", "+compiler-libs", "ocamlcommon.cma", source.name,
             "-o", executable.name], scratch)
    return executable


def observe_source(probe, source, scratch):
    directory = Path(tempfile.mkdtemp(prefix=Path(source).stem + "-", dir=scratch))
    materialized = directory / Path(source).name
    materialized.write_bytes(Path(source).read_bytes())
    parsed = json.loads(command([probe, "parse", materialized.name], directory))
    command([OCAMLC, "-w", "-a", "-bin-annot", "-c", materialized.name], directory)
    annotation = ".cmti" if materialized.suffix == ".mli" else ".cmt"
    typed = json.loads(command([probe, "typed", materialized.with_suffix(annotation).name], directory))
    return {"parse": parsed, "typed": typed}


def observe_absence(probe, source, scratch):
    directory = Path(tempfile.mkdtemp(prefix=Path(source).stem + "-", dir=scratch))
    materialized = directory / Path(source).name
    materialized.write_bytes(Path(source).read_bytes())
    parsed = json.loads(command([probe, "parse", materialized.name], directory))
    argv = [str(OCAMLC), "-w", "-a", "-color", "never", "-error-style", "short", "-c", materialized.name]
    result = subprocess.run(argv, cwd=directory, capture_output=True, timeout=10)
    if result.returncode != 2:
        raise ValueError("PRECISE_TYPING_REFUSAL_REQUIRED: " + str(result.returncode))
    return {"parse": parsed, "typed": None, "argv": argv, "returncode": result.returncode,
            "stdout": result.stdout.decode(), "stderr": result.stderr.decode()}


def exactly_one(rows, diagnostic):
    if len(rows) != 1:
        raise ValueError(diagnostic + ": " + str(len(rows)))
    return rows[0]


def selected_typed_use(observed, path, constructor, name, typed_constructor, *, field="identifier"):
    node = exactly_one([row for row in observed["parse"]["nodes"]
                        if row["path"] == path and row["constructor"] == constructor], "SOURCE_SELECTOR")
    occurrence = exactly_one([row for row in observed["parse"]["names"]
                              if row["owner"] == path and row["field"] == field
                              and row["name"] == name and row["role"] == "use"], "SOURCE_SELECTOR")
    return exactly_one([row for row in observed["typed"]
                        if row["constructor"] == typed_constructor and row["span"] == node["span"]
                        and row["token"] == occurrence["span"] and row["name"] == name], "TYPED_ASSOCIATION")
