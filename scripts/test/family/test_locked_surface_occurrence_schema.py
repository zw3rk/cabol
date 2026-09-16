from __future__ import annotations

import base64
import ast
import copy
import contextlib
import hashlib
import importlib.util
import inspect
import io
import json
import os
import re
import subprocess
import tempfile
import sys
import textwrap
from pathlib import Path
import unittest
from unittest import mock


SCRIPT = Path(__file__).with_name("locked_surface_occurrence_schema.py")
SPEC = importlib.util.spec_from_file_location("locked_surface_occurrence_schema", SCRIPT)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError(f"cannot load {SCRIPT}")
schema = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(schema)

CHECKER_SCRIPT = Path(__file__).with_name("check_locked_surface_migration_ledger.py")
CHECKER_SPEC = importlib.util.spec_from_file_location("check_locked_surface_migration_ledger", CHECKER_SCRIPT)
if CHECKER_SPEC is None or CHECKER_SPEC.loader is None:
    raise RuntimeError(f"cannot load {CHECKER_SCRIPT}")
checker = importlib.util.module_from_spec(CHECKER_SPEC)
CHECKER_SPEC.loader.exec_module(checker)

PUBLIC_PATHS = (
    "schema.validate_authority", "checker._load_catalog_authority",
    "checker.validate_document", "schema.audit_document",
    "schema.audit_document.final", "checker.main.stage0", "checker.main.audit",
)


EMPTY_SHA256 = hashlib.sha256(b"").hexdigest()

# These are the pinned source excerpts used by the language-family review.
# They stay inline so tests remain hermetic and do not depend on review files.
CABOL_SWALLOWED_ASSERTION = (
    b'let assert_compile_fails ?(msg="Expected compilation error") code =\n'
    b'  match Parse.parse_string ~filename:"test.cabol" code with\n'
    b'  | Ok prog ->\n'
    b'      (try\n'
    b'         let cps = Cabol_cps.Transform.transform_program prog in\n'
    b'         let field_info = Cabol_cps.Field_analysis.collect_field_info prog in\n'
    b'         let _ = Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info\n'
    b'           field_info cps.params cps.body in\n'
    b'         assert_failure msg\n'
    b'       with _ -> ())\n'
    b'  | Error err ->\n'
    b'      assert_failure (Printf.sprintf "Unexpected parse error: %s" (Parse.format_error err))\n'
)

KARDA_SPLIT_COMPILE = (
    b'    "plutus: v3\\n\\\n'
    b'     ctx: ScriptContext\\n\\\n'
    b'     s: Spending $ ctx`script\\n\\\n'
    b'     signed: "ben" in signatories\\n\\\n'
    b'     require["x"] signed"\n'
    b'  in\n'
    b'  (match Narrowing.split narrowing_bad with\n'
    b'   | Error error ->\n'
    b'       fail ("narrowing split refused early: " ^ Typed.string_of_error error)\n'
    b'   | Ok None -> fail "narrowing split missed header"\n'
    b'   | Ok (Some split) -> (\n'
    b'       try\n'
    b'         ignore (Narrowing.compile ~path:"installed-narrowing-bad.karda" split);\n'
    b'         fail "Narrowing.compile unexpectedly succeeded"\n'
    b'       with\n'
    b'       | Invalid_argument message ->\n'
    b'           let expected_prefix =\n'
    b'             "KARD-E2612 line 4, column 18-line 4, column 29:"\n'
    b'           in\n'
    b'           if not (starts_with message expected_prefix) then\n'
    b'             fail ("Narrowing.compile Invalid_argument expected prefix "\n'
    b'               ^ expected_prefix ^ " but got: " ^ message)\n'
    b'           else print_endline "installed Narrowing.compile Invalid_argument ok"\n'
    b'       | Typed.Refuse error ->\n'
    b'           fail ("Narrowing.compile raised Typed.Refuse ("\n'
)

KARDA_HOST_REFUSAL = (
    b'(** Prepared FC03 seams must not be visible through installed public modules. *)\n'
    b'let test_installed_fc03_prepared_seams_hidden _ =\n'
    b'  let () = ignore Ox_install_ready.ready in\n'
    b'  let cases =\n'
    b'    [ ( "live_lower_checked",\n'
    b'        {client|open Cabol_karda\nlet _ = Fc03_live.lower_checked\n|client},\n'
    b'        "Fc03_live.lower_checked" ) ]\n'
    b'  in\n'
    b'  List.iter\n'
    b'    (fun (label, source, needle) ->\n'
    b'      let status, stdout, stderr = compile_against_install ~label source in\n'
    b'      assert_bool "expected installed compile failure" (status <> 0);\n'
    b'      assert_bool "expected Unbound value diagnostic" (includes stderr "Unbound value")\n'
    b'    ) cases\n'
)


def content(data: bytes) -> dict[str, object]:
    return {
        "bytes": len(data),
        "sha256": hashlib.sha256(data).hexdigest(),
        "encoding": "base64",
        "data": base64.b64encode(data).decode("ascii"),
    }


def combined_context_source(context: dict[str, dict[str, object]]) -> bytes:
    """Return the exact enrolled Fixture/A/B source composition."""
    fixture = next(item for item in context["A"]["sources"] if item["local_id"] == "fixture-module")
    return (
        base64.b64decode(fixture["data"])
        + b"module B = struct\n" + base64.b64decode(context["B"]["hosts"][0]["data"]) + b"end\n"
        + b"module A = struct\n" + base64.b64decode(context["A"]["hosts"][0]["data"]) + b"end\n"
    )


def authority() -> dict[str, object]:
    host = {"local_id": "physical-host", "kind": "physical", "path": "src/client.ml", **content(b"let x = 1\n")}
    sink = {"local_id": "compile", "resolved": "Cabol.compile", "language": "cabol", "result_type": "Plan"}
    occurrence = {
        "local_id": "call-1",
        "row_id": "shared:src/client.ml",
        "language": "cabol",
        "host_ref": "physical-host",
        "sink_ref": "compile",
        "expression_span": {"byte_start": 4, "byte_end": 9},
        "arguments": [{"role": "source", "index": 0, "span": {"byte_start": 4, "byte_end": 9}, "resolution": {"kind": "source", "source_ref": "source-1"}}],
        "stages": [
            {"id": "parse", "subject": "call-1", "phase": "parse", "domain": "source-language", "predicate_ref": "authority:parse-ok", "verdict": "success", "tool": "cabol-check"},
            {"id": "compile", "subject": "call-1", "phase": "compile", "domain": "source-language", "predicate_ref": "authority:compile-ok", "verdict": "success", "tool": "cabol-compile"},
        ],
    }
    source_sha256 = hashlib.sha256(b"source").hexdigest()
    def receipt(fields: dict[str, object]) -> dict[str, object]:
        record = {"receipt_schema": schema.RECEIPT_SCHEMA, "kind": "receipt", "trusted": True, **fields}
        record["subject_identity"] = {"namespace": "cabol-main", "kind": "occurrence", "local_id": record["subject"]}
        record["input_identities"] = [{"namespace": "cabol-main", "kind": "source", "local_id": input_id} for input_id in record["inputs"]]
        record["facts"] = {key: record[key] for key in ("subject", "phase", "domain", "actual_verdict", "tool", "inputs")}
        record.update(content(schema.canonical({key: value for key, value in record.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}})))
        return record

    evidence = receipt({"local_id": "receipt-parse", "subject": "call-1", "phase": "parse", "domain": "source-language", "actual_verdict": "success", "tool": "cabol-check", "source_ref": "source-1", "source_sha256": source_sha256, "inputs": ["source-1"]})
    compile_evidence = receipt({"local_id": "receipt-compile", "subject": "call-1", "phase": "compile", "domain": "source-language", "actual_verdict": "success", "tool": "cabol-compile", "source_ref": "source-1", "source_sha256": source_sha256, "inputs": ["source-1"]})
    result = {
        "schema": "cabol.family.occurrence-authority/v2",
        "authority_id": "cabol-main",
        "languages": ["cabol"],
        "census_commit": "fixture",
        "source_report_sha256": "f" * 64,
        "hosts": [host],
        "sinks": [sink],
        "occurrences": [occurrence],
        "predicates": [{"local_id": "parse-ok", "subject": "call-1", "phase": "parse", "domain": "source-language", "verdict": "success", "source_ref": "source-1", "source_sha256": source_sha256}, {"local_id": "compile-ok", "subject": "call-1", "phase": "compile", "domain": "source-language", "verdict": "success", "source_ref": "source-1", "source_sha256": source_sha256}],
        "evidence": [evidence, compile_evidence],
        "products": [],
        "sources": [{"local_id": "source-1", **content(b"source") }],
        "reasons": [{"local_id": "reason-1", "text": "tool not run", "dependency_id": "execution-parse"}],
        "dependencies": [
            {"local_id": "execution-parse", "owner": "controller", "work_package": "stage0", "row_id": "shared:src/client.ml", "subject": "call-1", "stage_id": "parse", "phase": "parse", "evidence_refs": ["receipt-parse"], "closure": "closed", "kind": "execution"},
            {"local_id": "execution-compile", "owner": "controller", "work_package": "stage0", "row_id": "shared:src/client.ml", "subject": "call-1", "stage_id": "compile", "phase": "compile", "evidence_refs": ["receipt-compile"], "closure": "closed", "kind": "execution"},
        ],
    }
    refresh_digest(result)
    return result


def outcomes(*, observed_compile: bool = False) -> dict[str, object]:
    stages: list[dict[str, object]] = [
        {
            "id": "parse",
            "phase": "parse",
            "domain": "source-language",
            "expectation": {"state": "specified", "verdict": "success", "predicate_ref": "authority:parse-ok"},
            "observation": {"state": "unobserved", "dependency_id": "execution-parse"},
        },
        {
            "id": "compile",
            "phase": "compile",
            "domain": "source-language",
            "expectation": {"state": "specified", "verdict": "success", "predicate_ref": "authority:compile-ok"},
            "observation": {"state": "unobserved", "dependency_id": "execution-compile"},
        },
    ]
    if observed_compile:
        stages[1]["observation"] = {"state": "observed", "actual_verdict": "success", "evidence_refs": ["receipt-compile"]}
    return {"schema": "cabol.family.outcomes/v2", "stages": stages}


def refresh_digest(value: dict[str, object]) -> None:
    registries = {
        key: value.get(key, [])
        for key in (
            "hosts", "sinks", "occurrences", "products", "evidence",
            "sources", "predicates", "guards",
            "dependencies", "reasons", "content_registry", "projections",
            "derivation_proofs", "producers",
            "product_proofs",
            "external_contracts", "cross_authority_refs",
            "artifacts",
        )
    }
    value["semantic_registry_sha256"] = hashlib.sha256(schema.canonical(registries)).hexdigest()


def runtime_authority_fixture() -> tuple[dict[str, object], dict[str, object]]:
    """Return a source -> UPLC product -> runtime consumer fixture.

    Receipt ``data`` is a canonical JSON payload containing the same identity
    and ordered input facts as its enclosing record.  The fixture represents
    an admitted test contract; it does not claim that a compiler or runtime
    was executed during this test.
    """
    auth = authority()
    host_bytes = (
        b"let source = Fixture.source\n"
        b"let compiled = Fixture.compile source\n"
        b"let datum = Fixture.Data.Int 0\n"
        b"let result = Fixture.run compiled datum\n"
        b"let () = assert (result = Fixture.Rejected)\n"
    )
    auth["hosts"][0] = {"local_id": "physical-host", "kind": "physical", "path": "src/client.ml", **content(host_bytes)}
    artifact = b"(program 1.1.0 (error))"
    data_input = b"\x00"
    program_source = b"rejects Data.Int 0\n"
    fixture_module = (
        b"module Fixture = struct\n"
        b"  let source = \"rejects Data.Int 0\\n\"\n"
        b"  let compile source =\n"
        b"    assert (source = \"rejects Data.Int 0\\n\");\n"
        b"    \"(program 1.1.0 (error))\"\n"
        b"  module Data = struct type t = Int of int end\n"
        b"  type execution_result = Accepted | Rejected\n"
        b"  let run _ = function\n"
        b"  | Data.Int 0 -> Rejected\n"
        b"  | _ -> Accepted\n"
        b"  let run_no_input _ = Rejected\n"
        b"  let run_many _ first second =\n"
        b"    match first, second with\n"
        b"    | Data.Int 0, Data.Int 1 -> Rejected\n"
        b"    | _ -> Accepted\n"
        b"end\n"
    )
    auth["sources"] = [
        {"local_id": "program-source", "kind": "program-source", "module_ref": "fixture-module", **content(program_source)},
        {"local_id": "fixture-module", "kind": "fixture-module", **content(fixture_module)},
        {"local_id": "assertion-source", "kind": "host-assertion", **content(host_bytes)},
    ]
    auth["sinks"] = [
        {"local_id": "compile", "resolved": "Fixture.compile", "language": "cabol", "result_type": "UPLC"},
        {"local_id": "runtime", "resolved": "Fixture.run", "language": "cabol", "result_type": "Fixture.execution_result"},
    ]
    compile_start = host_bytes.index(b"Fixture.compile")
    compile_end = host_bytes.index(b"\n", compile_start)
    source_start = host_bytes.index(b"source", compile_start)
    runtime_start = host_bytes.index(b"Fixture.run")
    runtime_end = host_bytes.index(b"\n", runtime_start)
    compiled_start = host_bytes.index(b"compiled", runtime_start)
    datum_start = host_bytes.index(b"datum", runtime_start)
    compile_occurrence = {
        "local_id": "compile-call",
        "row_id": "shared:src/client.ml",
        "language": "cabol",
        "host_ref": "physical-host",
        "sink_ref": "compile",
        "expression_span": {"byte_start": compile_start, "byte_end": compile_end},
        "arguments": [{"role": "source", "index": 0, "span": {"byte_start": source_start, "byte_end": source_start + len(b"source")}, "resolution": {"kind": "source", "source_ref": "program-source"}}],
        "stages": [{"id": "compile", "subject": "compile-call", "phase": "compile", "domain": "source-language", "predicate_ref": "authority:compile-ok", "verdict": "success", "tool": "cabol-compile"}],
    }
    runtime_occurrence = {
        "local_id": "runtime-call",
        "row_id": "shared:src/client.ml",
        "language": "cabol",
        "host_ref": "physical-host",
        "sink_ref": "runtime",
        "expression_span": {"byte_start": runtime_start, "byte_end": runtime_end},
        "arguments": [
            {"role": "compiled-plan", "index": 0, "span": {"byte_start": compiled_start, "byte_end": compiled_start + len(b"compiled")}, "resolution": {"kind": "product", "product_ref": "compiled-plan"}},
            {"role": "datum", "index": 1, "span": {"byte_start": datum_start, "byte_end": datum_start + len(b"datum")}, "resolution": {"kind": "product", "product_ref": "data-zero"}},
        ],
        "stages": [{"id": "runtime", "subject": "runtime-call", "phase": "runtime", "domain": "artifact", "predicate_ref": "authority:runtime-rejection", "verdict": "runtime-rejection", "tool": "cabol-runtime"}],
    }
    auth["occurrences"] = [compile_occurrence, runtime_occurrence]
    auth["products"] = [
        {"local_id": "compiled-plan", "type": "UPLC", "producer": "compile-call", "artifact_ref": "artifact-1", "output_sha256": hashlib.sha256(artifact).hexdigest()},
        {"local_id": "data-zero", "type": "Data", "direct_construction": {"proof_ref": "datum-proof"}},
    ]
    auth["artifacts"] = [{"local_id": "artifact-1", "kind": "compiled-uplc", "product_ref": "compiled-plan", "type": "UPLC", **content(artifact)}]
    auth["content_registry"] = [{"local_id": "data-zero-cbor", "kind": "typed-data", **content(data_input)}]
    constructor_start = host_bytes.index(b"Fixture.Data.Int 0")
    constructor_end = constructor_start + len(b"Fixture.Data.Int 0")
    literal_start = host_bytes.index(b"0", constructor_start)
    auth["sources"].append({"local_id": "literal-zero", "kind": "literal", **content(b"0")})
    auth["producers"] = [{"local_id": "datum-constructor", "kind": "direct-constructor", "source_ref": "assertion-source", "source_sha256": auth["sources"][2]["sha256"], "host_ref": "physical-host", "span": {"byte_start": constructor_start, "byte_end": constructor_end}, "type": "Data", "output_ref": "data-zero-cbor", "output_sha256": hashlib.sha256(data_input).hexdigest(), "arguments": [{"role": "literal", "index": 0, "span": {"byte_start": literal_start, "byte_end": literal_start + 1}, "resolution": {"kind": "source", "source_ref": "literal-zero"}}]}]
    auth["product_proofs"] = [{"local_id": "datum-proof", "producer": "datum-constructor", "source_ref": "assertion-source", "source_sha256": auth["sources"][2]["sha256"], "host_ref": "physical-host", "constructor_span": {"byte_start": constructor_start, "byte_end": constructor_end}, "constructor": "Fixture.Data.Int 0", "type": "Data", "output_ref": "data-zero-cbor", "output_sha256": hashlib.sha256(data_input).hexdigest(), "owner": "controller", "work_package": "stage0"}]
    source_sha = auth["sources"][0]["sha256"]
    assertion_sha = auth["sources"][2]["sha256"]
    data_sha = hashlib.sha256(data_input).hexdigest()
    auth["predicates"] = [
        {"local_id": "compile-ok", "subject": "compile-call", "phase": "compile", "domain": "source-language", "verdict": "success", "source_ref": "assertion-source", "source_sha256": assertion_sha, "assertion": "let compiled = Fixture.compile source"},
        {"local_id": "runtime-rejection", "subject": "runtime-call", "phase": "runtime", "domain": "artifact", "verdict": "runtime-rejection", "source_ref": "assertion-source", "source_sha256": assertion_sha, "assertion": "let () = assert (result = Fixture.Rejected)"},
    ]
    auth["evidence"] = []

    def receipt(fields: dict[str, object], input_kinds: dict[str, str]) -> dict[str, object]:
        record = {"receipt_schema": "cabol.family.execution-receipt/v1", "kind": "receipt", "trusted": True, **fields}
        record["subject_identity"] = {"namespace": "cabol-main", "kind": "occurrence", "local_id": record["subject"]}
        record["input_identities"] = [
            {"namespace": "cabol-main", "kind": input_kinds[input_id], "local_id": input_id}
            for input_id in record["inputs"]
        ]
        if "artifact_ref" in record:
            record["artifact_identity"] = {
                "namespace": "cabol-main", "kind": "artifact",
                "local_id": record["artifact_ref"],
            }
            record["product_identity"] = {
                "namespace": "cabol-main", "kind": "product",
                "local_id": record["product_ref"],
            }
            record["producer_identity"] = {
                "namespace": "cabol-main", "kind": "occurrence",
                "local_id": "compile-call",
            }
        record["facts"] = {key: record[key] for key in ("subject", "phase", "domain", "actual_verdict", "tool", "inputs")}
        record.update(content(schema.canonical({key: value for key, value in record.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}})))
        return record

    auth["evidence"] = [
        receipt({"local_id": "compile-receipt", "subject": "compile-call", "phase": "compile", "domain": "source-language", "actual_verdict": "success", "tool": "cabol-compile", "source_ref": "program-source", "source_sha256": source_sha, "inputs": ["program-source"]}, {"program-source": "source"}),
        receipt({"local_id": "runtime-receipt", "subject": "runtime-call", "phase": "runtime", "domain": "artifact", "actual_verdict": "runtime-rejection", "tool": "cabol-runtime", "product_ref": "compiled-plan", "input_ref": "data-zero", "inputs": ["compiled-plan", "data-zero"], "artifact_ref": "artifact-1", "artifact_sha256": hashlib.sha256(artifact).hexdigest(), "runtime_vector": {"arguments": [{"index": 0, "namespace": "cabol-main", "kind": "product", "type": "UPLC", "ref": "compiled-plan", "sha256": hashlib.sha256(artifact).hexdigest()}, {"index": 1, "namespace": "cabol-main", "kind": "product", "type": "Data", "ref": "data-zero", "sha256": data_sha}], "result": {"namespace": "cabol-main", "kind": "execution-result", "type": "Fixture.execution_result", "disposition": "runtime-rejection"}}}, {"compiled-plan": "product", "data-zero": "product"}),
    ]
    auth["dependencies"] = [
        {"local_id": "execution-compile", "owner": "controller", "work_package": "stage0", "row_id": "shared:src/client.ml", "subject": "compile-call", "stage_id": "compile", "phase": "compile", "evidence_refs": ["compile-receipt"], "closure": "closed", "kind": "execution"},
        {"local_id": "execution-runtime", "owner": "controller", "work_package": "stage0", "row_id": "shared:src/client.ml", "subject": "runtime-call", "stage_id": "runtime", "phase": "runtime", "evidence_refs": ["runtime-receipt"], "closure": "closed", "kind": "execution"},
    ]
    auth["reasons"] = []
    refresh_digest(auth)
    outcomes_value = {
        "schema": schema.OUTCOMES_SCHEMA,
        "occurrences": {
            "compile-call": {"schema": schema.OUTCOMES_SCHEMA, "stages": [{"id": "compile", "phase": "compile", "domain": "source-language", "expectation": {"state": "specified", "verdict": "success", "predicate_ref": "authority:compile-ok"}, "observation": {"state": "observed", "actual_verdict": "success", "evidence_refs": ["compile-receipt"]}}]},
            "runtime-call": {"schema": schema.OUTCOMES_SCHEMA, "stages": [{"id": "runtime", "phase": "runtime", "domain": "artifact", "expectation": {"state": "specified", "verdict": "runtime-rejection", "predicate_ref": "authority:runtime-rejection"}, "observation": {"state": "observed", "actual_verdict": "runtime-rejection", "evidence_refs": ["runtime-receipt"]}}]},
        },
    }
    row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": len(host_bytes), "disposition": "supported-positive", "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["compile-call", "runtime-call"], "outcomes": outcomes_value}}
    return auth, row


def embedded_inventory_runtime_fixture() -> tuple[dict[str, object], dict[str, object]]:
    """Return the runtime fixture with source markers confined to a comment."""
    auth, row = runtime_authority_fixture()
    host_bytes = base64.b64decode(auth["hosts"][0]["data"]) + (
        b"\n(* IDENTIFICATION DIVISION. PROCEDURE DIVISION. *)\n"
    )
    auth["hosts"][0].update(content(host_bytes))
    auth["sources"][2].update(content(host_bytes))
    assertion_sha = auth["sources"][2]["sha256"]
    for registry in ("producers", "product_proofs", "predicates"):
        for item in auth[registry]:
            if item.get("source_ref") == "assertion-source":
                item["source_sha256"] = assertion_sha
    refresh_digest(auth)
    row["old_sha256"] = auth["hosts"][0]["sha256"]
    row["old_bytes"] = len(host_bytes)
    return auth, row


def refresh_runtime_receipt(auth: dict[str, object]) -> None:
    """Re-encode the runtime receipt after a structural fixture mutation."""
    receipt = auth["evidence"][1]
    receipt["facts"] = {key: receipt[key] for key in ("subject", "phase", "domain", "actual_verdict", "tool", "inputs")}
    payload = {key: value for key, value in receipt.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}}
    receipt.update(content(schema.canonical(payload)))


def runtime_authority_variant(data_count: int) -> tuple[dict[str, object], dict[str, object]]:
    """Transform the admitted fixture to zero or two typed Data inputs."""
    if data_count not in {0, 2}:
        raise ValueError("variant data_count must be zero or two")
    auth, row = runtime_authority_fixture()
    if data_count == 0:
        host_bytes = (
            b"let source = Fixture.source\n"
            b"let compiled = Fixture.compile source\n"
            b"let result = Fixture.run_no_input compiled\n"
            b"let () = assert (result = Fixture.Rejected)\n"
        )
        auth["sinks"][1]["resolved"] = "Fixture.run_no_input"
    else:
        host_bytes = (
            b"let source = Fixture.source\n"
            b"let compiled = Fixture.compile source\n"
            b"let datum_zero = Fixture.Data.Int 0\n"
            b"let datum_one = Fixture.Data.Int 1\n"
            b"let result = Fixture.run_many compiled datum_zero datum_one\n"
            b"let () = assert (result = Fixture.Rejected)\n"
        )
        auth["sinks"][1]["resolved"] = "Fixture.run_many"
    auth["hosts"][0].update(content(host_bytes))
    auth["sources"][2].update(content(host_bytes))
    runtime = auth["occurrences"][1]
    runtime_start = host_bytes.index(b"Fixture.run", host_bytes.index(b"let result"))
    runtime_end = host_bytes.index(b"\n", runtime_start)
    compiled_start = host_bytes.index(b"compiled", runtime_start)
    arguments = [{"role": "compiled-plan", "index": 0, "span": {"byte_start": compiled_start, "byte_end": compiled_start + len(b"compiled")}, "resolution": {"kind": "product", "product_ref": "compiled-plan"}}]
    data_ids: list[str] = []
    if data_count == 2:
        for number in (0, 1):
            data_id = f"data-{number}"
            data_ids.append(data_id)
            token = f"datum_{'zero' if number == 0 else 'one'}".encode()
            start = host_bytes.index(token, runtime_start)
            arguments.append({"role": data_id, "index": len(arguments), "span": {"byte_start": start, "byte_end": start + len(token)}, "resolution": {"kind": "product", "product_ref": data_id}})
    runtime.update(expression_span={"byte_start": runtime_start, "byte_end": runtime_end}, arguments=arguments)
    auth["products"] = [auth["products"][0]]
    auth["content_registry"] = []
    auth["producers"] = []
    auth["product_proofs"] = []
    if data_count == 2:
        auth["sources"].append({"local_id": "literal-one", "kind": "literal", **content(b"1")})
        for number, data_id in enumerate(data_ids):
            data_bytes = bytes([number])
            output_ref = f"{data_id}-cbor"
            proof_ref = f"{data_id}-proof"
            constructor = f"Fixture.Data.Int {number}".encode()
            constructor_start = host_bytes.index(constructor)
            constructor_end = constructor_start + len(constructor)
            auth["products"].append({"local_id": data_id, "type": "Data", "direct_construction": {"proof_ref": proof_ref}})
            auth["content_registry"].append({"local_id": output_ref, "kind": "typed-data", **content(data_bytes)})
            literal_id = f"literal-{'zero' if number == 0 else 'one'}"
            literal_start = host_bytes.index(str(number).encode(), constructor_start)
            auth["producers"].append({"local_id": f"{data_id}-constructor", "kind": "direct-constructor", "source_ref": "assertion-source", "source_sha256": auth["sources"][2]["sha256"], "host_ref": "physical-host", "span": {"byte_start": constructor_start, "byte_end": constructor_end}, "type": "Data", "output_ref": output_ref, "output_sha256": hashlib.sha256(data_bytes).hexdigest(), "arguments": [{"role": "literal", "index": 0, "span": {"byte_start": literal_start, "byte_end": literal_start + 1}, "resolution": {"kind": "source", "source_ref": literal_id}}]})
            auth["product_proofs"].append({"local_id": proof_ref, "producer": f"{data_id}-constructor", "source_ref": "assertion-source", "source_sha256": auth["sources"][2]["sha256"], "host_ref": "physical-host", "constructor_span": {"byte_start": constructor_start, "byte_end": constructor_end}, "constructor": constructor.decode(), "type": "Data", "output_ref": output_ref, "output_sha256": hashlib.sha256(data_bytes).hexdigest(), "owner": "controller", "work_package": "stage0"})
    runtime_receipt = auth["evidence"][1]
    runtime_receipt["inputs"] = ["compiled-plan", *data_ids]
    runtime_receipt["input_identities"] = [{"namespace": "cabol-main", "kind": "product", "local_id": input_id} for input_id in runtime_receipt["inputs"]]
    if len(data_ids) == 1:
        runtime_receipt["input_ref"] = data_ids[0]
    else:
        runtime_receipt.pop("input_ref", None)
    artifact_sha = auth["artifacts"][0]["sha256"]
    vector = [{"index": 0, "namespace": "cabol-main", "kind": "product", "type": "UPLC", "ref": "compiled-plan", "sha256": artifact_sha}]
    for number, data_id in enumerate(data_ids):
        vector.append({"index": number + 1, "namespace": "cabol-main", "kind": "product", "type": "Data", "ref": data_id, "sha256": hashlib.sha256(bytes([number])).hexdigest()})
    runtime_receipt["runtime_vector"]["arguments"] = vector
    refresh_runtime_receipt(auth)
    for predicate in auth["predicates"]:
        predicate["source_sha256"] = auth["sources"][2]["sha256"]
    refresh_digest(auth)
    row["old_sha256"] = auth["hosts"][0]["sha256"]
    row["old_bytes"] = len(host_bytes)
    return auth, row


def qualified_product_graph_fixture(
    *, foreign_product_id: str = "plan"
) -> tuple[dict[str, dict[str, object]], bytes]:
    """Build source-faithful A -> B product authorities.

    Both authorities intentionally use the local product ID ``plan`` by
    default.  The host source still carries the qualified ``B.plan`` name,
    so a valid implementation must distinguish namespace, kind, and local
    ID when constructing provenance edges.
    """
    foreign_variable = foreign_product_id.replace("-", "_")
    module = (
        b"module Fixture = struct\n"
        b"  type plan = Plan\n"
        b"  let compile (_ : string) = Plan\n"
        b"  let compile_pair (_ : string) = (Plan, Plan)\n"
        b"  let dynamic_input () = \"\"\n"
        b"  let transform (p : plan) = p\n"
        b"  let transform_fn (f : unit -> plan) = f\n"
        b"  let duplicate (p : plan) = (p, p)\n"
        b"  let ok (p : plan) = p = Plan\n"
        b"end\n"
    )
    b_host = (
        f"let input = \"\"\n"
        f"let client = \"let x = 1\\n\"\n"
        f"let {foreign_variable} = Fixture.compile input\n"
        f"let () = assert (Fixture.ok {foreign_variable})\n"
    ).encode()
    a_host = (
        f"let plan = Fixture.transform B.{foreign_variable}\n"
        "let () = assert (Fixture.ok plan)\n"
    ).encode()

    def make_authority(
        name: str,
        host_bytes: bytes,
        sink_name: str,
        call_text: bytes,
        argument_text: bytes,
        argument: dict[str, object],
    ) -> dict[str, object]:
        host_path = f"src/{name.lower()}.ml"
        row_id = f"shared:{host_path}"
        call_start = host_bytes.index(call_text)
        argument_start = host_bytes.index(argument_text, call_start)
        stage = {
            "id": "compile",
            "subject": "call",
            "phase": "compile",
            "domain": "source-language",
            "predicate_ref": "authority:assert-ok",
            "tool": "fixture-compiler",
        }
        host_source = content(host_bytes)
        authority_value: dict[str, object] = {
            "schema": schema.AUTHORITY_SCHEMA,
            "authority_id": name,
            "languages": ["cabol"],
            "census_commit": "f" * 40,
            "source_report_sha256": "e" * 64,
            "hosts": [{"local_id": "host", "kind": "physical", "path": host_path, **host_source}],
            "sinks": [{"local_id": "sink", "resolved": sink_name, "language": "cabol", "result_type": "Fixture.plan"}],
            "occurrences": [{
                "local_id": "call",
                "row_id": row_id,
                "language": "cabol",
                "host_ref": "host",
                "sink_ref": "sink",
                "expression_span": {"byte_start": call_start, "byte_end": call_start + len(call_text)},
                "arguments": [{
                    **argument,
                    "index": 0,
                    "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument_text)},
                }],
                "stages": [stage],
            }],
            "products": [{"local_id": foreign_product_id if name == "B" else "plan", "type": "Fixture.plan", "producer": "call"}],
            "sources": [
                {"local_id": "input", **content(b"")},
                {"local_id": "host-source", **host_source},
                {"local_id": "fixture-module", **content(module)},
            ],
            "predicates": [{
                "local_id": "assert-ok",
                "subject": "call",
                "phase": "compile",
                "domain": "source-language",
                "verdict": "success",
                "source_ref": "host-source",
                "source_sha256": host_source["sha256"],
                "assertion": f"let () = assert (Fixture.ok {foreign_variable if name == 'B' else 'plan'})",
            }],
            "evidence": [],
            "dependencies": [{
                "local_id": "execute",
                "owner": "controller",
                "work_package": "review",
                "row_id": row_id,
                "subject": "call",
                "stage_id": "compile",
                "phase": "compile",
                "closure": "open",
                "kind": "execution",
                "evidence_refs": [],
            }],
            "reasons": [],
        }
        if name == "A":
            authority_value["cross_authority_refs"] = [{
                "local_id": "B-plan",
                "authority_id": "B",
                "target_ref": foreign_product_id,
                "kind": "product",
                "type": "Fixture.plan",
            }]
        refresh_digest(authority_value)
        return authority_value

    b = make_authority(
        "B", b_host, "Fixture.compile", b"Fixture.compile input", b"input",
        {"role": "source", "resolution": {"kind": "source", "source_ref": "input"}},
    )
    a = make_authority(
        "A", a_host, "Fixture.transform", f"Fixture.transform B.{foreign_variable}".encode(),
        f"B.{foreign_variable}".encode(),
        {"role": "typed-input", "resolution": {"kind": "product", "product_ref": foreign_product_id, "authority_id": "B", "type": "Fixture.plan"}},
    )
    combined = module + b"module B = struct\n" + b_host + b"end\nmodule A = struct\n" + a_host + b"end\n"
    return {"A": a, "B": b}, combined


def complete_graph_observations(context: dict[str, dict[str, object]]) -> None:
    """Add source-bound receipts and closed execution dependencies to a graph."""
    for value in context.values():
        occurrence = value["occurrences"][0]
        identities = []
        for argument in occurrence["arguments"]:
            resolution = argument["resolution"]
            identities.append({
                "namespace": resolution.get("authority_id", value["authority_id"]),
                "kind": resolution["kind"],
                "local_id": resolution.get("product_ref", resolution.get("source_ref")),
            })
        receipt = {
            "receipt_schema": schema.RECEIPT_SCHEMA, "kind": "receipt", "trusted": True,
            "local_id": "graph-receipt", "subject": occurrence["local_id"], "phase": "compile",
            "domain": "source-language", "actual_verdict": "success", "tool": "fixture-compiler",
            "inputs": [identity["local_id"] for identity in identities],
            "input_identities": identities,
            "subject_identity": {"namespace": value["authority_id"], "kind": "occurrence", "local_id": occurrence["local_id"]},
        }
        if identities[0]["kind"] == "product":
            receipt["product_ref"] = identities[0]["local_id"]
        else:
            receipt["source_ref"] = identities[0]["local_id"]
            source = next(item for item in value["sources"] if item["local_id"] == identities[0]["local_id"])
            receipt["source_sha256"] = source["sha256"]
        receipt["facts"] = {key: receipt[key] for key in ("subject", "phase", "domain", "actual_verdict", "tool", "inputs")}
        receipt.update(content(schema.canonical({
            key: item for key, item in receipt.items()
            if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}
        })))
        value["evidence"] = [receipt]
        value["dependencies"][0].update(closure="closed", evidence_refs=["graph-receipt"])
        refresh_digest(value)


def namespaced_ordinary_cycle_fixture() -> tuple[dict[str, dict[str, object]], bytes]:
    """Build a cycle using only two namespaced ordinary occurrence edges."""
    context, combined = qualified_product_graph_fixture()
    value = context["B"]
    host = (
        b'let input = ""\n'
        b'let client = "let x = 1\\n"\n'
        b'let plan = Fixture.transform A.plan\n'
        b'let () = assert (Fixture.ok plan)\n'
    )
    value["hosts"][0].update(content(host))
    host_source = next(item for item in value["sources"] if item["local_id"] == "host-source")
    host_source.update(content(host))
    call = b"Fixture.transform A.plan"
    start = host.index(call)
    argument = b"A.plan"
    argument_start = host.index(argument, start)
    value["occurrences"][0].update(
        expression_span={"byte_start": start, "byte_end": start + len(call)},
        arguments=[{
            "role": "typed-input", "index": 0,
            "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument)},
            "resolution": {"kind": "product", "product_ref": "plan", "authority_id": "A", "type": "Fixture.plan"},
        }],
    )
    value["sinks"][0].update(resolved="Fixture.transform")
    value["predicates"][0].update(source_sha256=host_source["sha256"], assertion="let () = assert (Fixture.ok plan)")
    value["cross_authority_refs"] = [{
        "local_id": "A-plan", "authority_id": "A", "target_ref": "plan", "kind": "product", "type": "Fixture.plan",
    }]
    literal = b"A.plan"
    context["A"]["sources"].append({"local_id": "ordinary-cycle-literal", "kind": "literal", **content(b"B.plan")})
    context["B"]["sources"].append({"local_id": "ordinary-cycle-literal", "kind": "literal", **content(literal)})
    for authority_value in context.values():
        host_source = next(item for item in authority_value["sources"] if item["local_id"] == "host-source")
        for record in [*authority_value.get("producers", []), *authority_value.get("product_proofs", [])]:
            if record.get("source_ref") == "host-source":
                record["source_sha256"] = host_source["sha256"]
        authority_value["predicates"][0]["source_sha256"] = host_source["sha256"]
    complete_graph_observations(context)
    return context, combined_context_source(context)


def namespaced_multi_output_cycle_fixture(output_id: str) -> tuple[dict[str, dict[str, object]], bytes]:
    """Build one cycle that requires the selected output of one ordinary call."""
    if output_id not in {"plan", "constructor-plan"}:
        raise ValueError(output_id)
    context, combined = qualified_product_graph_fixture()
    context["A"]["products"].append({"local_id": "constructor-plan", "type": "Fixture.plan", "producer": "call"})
    # The A occurrence is the ordinary producer whose two outputs are tested.
    # Its qualified input is already B.plan.  Make B's ordinary producer point
    # back to precisely the selected A output, then pair the cycle with a
    # declaration-backed local literal for the DAG control.
    value = context["A"]
    host = (
        b"let plan, constructor_plan = Fixture.duplicate B.plan\n"
        b"let () = assert (Fixture.ok plan)\n"
    )
    value["hosts"][0].update(content(host))
    host_source = next(item for item in value["sources"] if item["local_id"] == "host-source")
    host_source.update(content(host))
    tuple_type = "Fixture.plan * Fixture.plan"
    value["sinks"][0]["result_type"] = tuple_type
    value["projections"] = [
        {
            "local_id": "tuple-plan",
            "source_type": tuple_type,
            "field": "plan",
            "type": "Fixture.plan",
            "container": tuple_type,
            "producer": "call",
            "source_ref": "host-source",
            "source_sha256": host_source["sha256"],
        },
        {
            "local_id": "tuple-constructor-plan",
            "source_type": tuple_type,
            "field": "constructor_plan",
            "type": "Fixture.plan",
            "container": tuple_type,
            "producer": "call",
            "source_ref": "host-source",
            "source_sha256": host_source["sha256"],
        },
    ]
    for product, projection_ref, field in (
        ("plan", "tuple-plan", "plan"),
        ("constructor-plan", "tuple-constructor-plan", "constructor_plan"),
    ):
        next(item for item in value["products"] if item["local_id"] == product)["projection"] = {
            "projection_ref": projection_ref,
            "source_type": tuple_type,
            "field": field,
            "type": "Fixture.plan",
            "container": tuple_type,
        }
    call = b"Fixture.duplicate B.plan"
    start = host.index(call)
    argument = b"B.plan"
    argument_start = host.index(argument, start)
    value["occurrences"][0].update(
        expression_span={"byte_start": start, "byte_end": start + len(call)},
        arguments=[{
            "role": "typed-input", "index": 0,
            "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument)},
            "resolution": {"kind": "product", "product_ref": "plan", "authority_id": "B", "type": "Fixture.plan"},
        }],
    )
    value["sinks"][0].update(resolved="Fixture.duplicate")
    value["predicates"][0].update(source_sha256=host_source["sha256"], assertion="let () = assert (Fixture.ok plan)")
    value = context["B"]
    host = (
        b'let input = ""\n'
        b'let client = "let x = 1\\n"\n'
        b'let plan = Fixture.transform A.' + output_id.replace("constructor-plan", "constructor_plan").encode() + b'\n'
        b'let () = assert (Fixture.ok plan)\n'
    )
    value["hosts"][0].update(content(host))
    host_source = next(item for item in value["sources"] if item["local_id"] == "host-source")
    host_source.update(content(host))
    source_output = output_id.replace("constructor-plan", "constructor_plan")
    call = b"Fixture.transform A." + source_output.encode()
    start = host.index(call)
    argument = b"A." + source_output.encode()
    argument_start = host.index(argument, start)
    value["occurrences"][0].update(
        expression_span={"byte_start": start, "byte_end": start + len(call)},
        arguments=[{
            "role": "typed-input", "index": 0,
            "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument)},
            "resolution": {"kind": "product", "product_ref": output_id, "authority_id": "A", "type": "Fixture.plan"},
        }],
    )
    value["sinks"][0].update(resolved="Fixture.transform")
    value["predicates"][0].update(source_sha256=host_source["sha256"], assertion="let () = assert (Fixture.ok plan)")
    value["cross_authority_refs"] = [{
        "local_id": f"A-{output_id}", "authority_id": "A", "target_ref": output_id, "kind": "product", "type": "Fixture.plan",
    }]
    context["A"]["sources"].append({"local_id": "multi-output-cycle-literal", "kind": "literal", **content(b"B.plan")})
    context["B"]["sources"].append({"local_id": "multi-output-cycle-literal", "kind": "literal", **content(argument)})
    for authority_value in context.values():
        host_source = next(item for item in authority_value["sources"] if item["local_id"] == "host-source")
        for record in [*authority_value.get("producers", []), *authority_value.get("product_proofs", [])]:
            if record.get("source_ref") == "host-source":
                record["source_sha256"] = host_source["sha256"]
        authority_value["predicates"][0]["source_sha256"] = host_source["sha256"]
    complete_graph_observations(context)
    return context, combined_context_source(context)


def faithful_dag_variant(context: dict[str, dict[str, object]], *, multi_output: bool) -> dict[str, dict[str, object]]:
    """Change the enrolled A source so its selected input is a local value."""
    candidate = copy.deepcopy(context)
    value = candidate["A"]
    if multi_output:
        host = (
            b"let local_plan = Fixture.transform Fixture.Plan\n"
            b"let plan, constructor_plan = Fixture.duplicate local_plan\n"
            b"let () = assert (Fixture.ok plan)\n"
        )
        call = b"Fixture.duplicate local_plan"
        literal_id = "multi-output-cycle-literal"
    else:
        host = (
            b"let local_plan = Fixture.transform Fixture.Plan\n"
            b"let plan = Fixture.transform local_plan\n"
            b"let () = assert (Fixture.ok plan)\n"
        )
        call = b"Fixture.transform local_plan"
        literal_id = "ordinary-cycle-literal"
    value["hosts"][0].update(content(host))
    host_source = next(item for item in value["sources"] if item["local_id"] == "host-source")
    host_source.update(content(host))
    for projection in value.get("projections", []):
        projection["source_sha256"] = host_source["sha256"]
    start = host.index(call)
    argument = b"local_plan"
    argument_start = host.index(argument, start)
    value["occurrences"][0].update(
        expression_span={"byte_start": start, "byte_end": start + len(call)},
        arguments=[{
            "role": "typed-input", "index": 0,
            "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument)},
            "resolution": {"kind": "source", "source_ref": literal_id},
        }],
    )
    value["sinks"][0]["resolved"] = "Fixture.duplicate" if multi_output else "Fixture.transform"
    value["predicates"][0].update(source_sha256=host_source["sha256"], assertion="let () = assert (Fixture.ok plan)")
    literal = next(item for item in value["sources"] if item["local_id"] == literal_id)
    literal.update(content(argument))
    for record in [*value.get("producers", []), *value.get("product_proofs", [])]:
        if record.get("source_ref") == "host-source":
            record["source_sha256"] = host_source["sha256"]
    complete_graph_observations(candidate)
    return candidate


@contextlib.contextmanager
def _public_constructor_graph_enrollment(context: dict[str, dict[str, object]]):
    """Enroll a two-authority graph and expose its seven public routes."""
    context = copy.deepcopy(context)
    for authority_id, value in context.items():
        path = f"src/{authority_id.lower()}.cabol"
        value["hosts"][0]["path"] = path
        row_id = f"cabol:{path}"
        for occurrence in value["occurrences"]:
            occurrence["row_id"] = row_id
        for dependency in value["dependencies"]:
            dependency["row_id"] = row_id
        refresh_digest(value)
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        for value in context.values():
            host = value["hosts"][0]
            path = root / host["path"]
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(base64.b64decode(host["data"]))
        for command in (
            ["git", "init", "-q", "-b", "master"],
            ["git", "config", "user.email", "fixture@example.invalid"],
            ["git", "config", "user.name", "Fixture"],
            ["git", "add", "."],
            ["git", "commit", "-qm", "source"],
        ):
            subprocess.run(command, cwd=root, check=True, timeout=30)
        census = subprocess.run(
            ["git", "rev-parse", "HEAD"], cwd=root, check=True,
            capture_output=True, text=True, timeout=30,
        ).stdout.strip()
        authority_paths = {authority_id: root / f"{authority_id}.json" for authority_id in context}
        catalog_path = root / "catalog.json"
        preflight = root / checker.PREFLIGHT
        preflight.parent.mkdir(parents=True, exist_ok=True)

        def write_enrollment(candidate: dict[str, dict[str, object]]) -> str:
            entries = []
            for authority_id, value in candidate.items():
                value["census_commit"] = census
                refresh_digest(value)
                raw = schema.canonical(value)
                authority_paths[authority_id].write_bytes(raw)
                entries.append({
                    "authority_id": authority_id, "schema": schema.AUTHORITY_SCHEMA,
                    "path": authority_paths[authority_id].name,
                    "sha256": hashlib.sha256(raw).hexdigest(), "census_commit": census,
                    "languages": ["cabol"], "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
                    "source_report_sha256": value["source_report_sha256"],
                    "review_reference": "constructor graph fixture",
                })
            catalog = schema.canonical({"schema": schema.CATALOG_SCHEMA, "entries": entries})
            catalog_path.write_bytes(catalog)
            preflight.write_bytes(schema.canonical({"migration_census_commit": census, "controller": {"head": census}}))
            return hashlib.sha256(catalog).hexdigest()

        catalog_hash = write_enrollment(context)
        subprocess.run(["git", "add", "."], cwd=root, check=True, timeout=30)
        subprocess.run(["git", "commit", "-qm", "catalog enrollment"], cwd=root, check=True, timeout=30)
        rows_by_id = {}
        for authority_id, value in context.items():
            occurrence = value["occurrences"][0]
            row_id = occurrence["row_id"]
            rows_by_id[row_id] = {
                "id": row_id, "path": value["hosts"][0]["path"],
                "old_sha256": value["hosts"][0]["sha256"], "old_bytes": value["hosts"][0]["bytes"],
                "reconciliation": {
                    "schema": schema.RECONCILIATION_SCHEMA, "authority_id": authority_id,
                    "occurrences": [occurrence["local_id"]],
                    "outcomes": {
                        "schema": schema.OUTCOMES_SCHEMA,
                        "stages": [{
                            "id": "compile", "phase": "compile", "domain": "source-language",
                            "expectation": {"state": "specified", "verdict": "success", "predicate_ref": "authority:assert-ok"},
                            "observation": {"state": "observed", "actual_verdict": "success", "evidence_refs": ["graph-receipt"]},
                        }],
                    },
                },
            }
        document = _fixture_expected_document(checker, root, catalog_path)
        document.update({
            "occurrence_authority_catalog_path": "catalog.json",
            "occurrence_authority_catalog_sha256": catalog_hash,
            "occurrence_authorities": [{
                "authority_id": authority_id, "path": authority_paths[authority_id].name,
                "sha256": hashlib.sha256(authority_paths[authority_id].read_bytes()).hexdigest(),
                "schema": schema.AUTHORITY_SCHEMA, "languages": ["cabol"],
                "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
            } for authority_id in sorted(context)],
        })
        for expected_row in document["rows"]:
            fixture_row = rows_by_id[expected_row["id"]]
            expected_row.update(copy.deepcopy(fixture_row))
            expected_row.update({
                "baseline_status": "measured", "open_dependencies": [],
                "old_public_route": "constructor graph fixture", "public_invocation": "constructor graph fixture",
                "purpose": "SPENDING", "abi": "Plutus V3", "behavior": "constructor graph fixture",
                "replacement_path": "dist/cabol.plutus", "replacement_sha256": "a" * 64,
                "replacement_evidence": [{"kind": "artifact", "reference": "fixture-artifact"}],
                "required_features": ["constructor-graph"], "required_features_basis": "constructor graph fixture",
                "baseline_evidence": [{"kind": "source-review", "reference": "constructor graph fixture"}],
                "review": [{"kind": "review", "reference": "constructor graph fixture"}],
                "embedded_inventory_status": "not-applicable",
            })
        ledger_path = root / checker.LEDGER
        ledger_path.parent.mkdir(parents=True, exist_ok=True)
        ledger_path.write_bytes(checker._encoded(document))

        def run(candidate: dict[str, dict[str, object]]) -> dict[str, object]:
            candidate = copy.deepcopy(candidate)
            for authority_id, value in candidate.items():
                path = f"src/{authority_id.lower()}.cabol"
                value["hosts"][0]["path"] = path
                row_id = f"cabol:{path}"
                for occurrence in value["occurrences"]:
                    occurrence["row_id"] = row_id
                for dependency in value["dependencies"]:
                    dependency["row_id"] = row_id
            complete_graph_observations(candidate)
            catalog_hash = write_enrollment(candidate)
            candidate_document = copy.deepcopy(document)
            candidate_document["occurrence_authority_catalog_sha256"] = catalog_hash
            candidate_document["occurrence_authorities"] = [{
                "authority_id": authority_id, "path": authority_paths[authority_id].name,
                "sha256": hashlib.sha256(authority_paths[authority_id].read_bytes()).hexdigest(),
                "schema": schema.AUTHORITY_SCHEMA, "languages": ["cabol"],
                "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
            } for authority_id in sorted(candidate)]
            ledger_path.write_bytes(checker._encoded(candidate_document))
            ledger_before = ledger_path.read_bytes()
            stdout, stderr = io.StringIO(), io.StringIO()
            with mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")), \
                 mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", catalog_hash):
                authority_results = [schema.validate_authority(value, trusted_authorities=candidate) for value in candidate.values()]
                loader_results = [checker._load_catalog_authority(root, authority_id)[1] for authority_id in sorted(candidate)]
                stage_result = checker.validate_document(candidate_document, candidate_document, repo=root)
                audit_result = schema.audit_document(candidate_document, candidate)
                final_result = schema.audit_document(candidate_document, candidate, final=True)
                cli_results = {}
                for flag in ("--stage0-audit", "--audit"):
                    stdout.seek(0); stdout.truncate(0); stderr.seek(0); stderr.truncate(0)
                    try:
                        with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
                            status = checker.main(["--repo", str(root), flag])
                    except Exception as error:  # pragma: no cover - public safety guard
                        status = None
                        stderr.write(f"EXCEPTION {type(error).__name__}: {error}")
                    cli_results[flag] = {"status": status, "stdout": stdout.getvalue(), "stderr": stderr.getvalue()}
            return {
                "schema.validate_authority": [error for errors in authority_results for error in errors],
                "checker._load_catalog_authority": [error for errors in loader_results for error in errors],
                "checker.validate_document": stage_result,
                "schema.audit_document": audit_result,
                "schema.audit_document.final": final_result,
                "checker.main.stage0": cli_results["--stage0-audit"],
                "checker.main.audit": cli_results["--audit"],
                "_ledger_unchanged": ledger_path.read_bytes() == ledger_before,
            }

        yield run


@contextlib.contextmanager
def _public_faithful_graph_enrollment(
    context: dict[str, dict[str, object]], *, observed: bool = True,
    write_state: str = "existing", subprocess_cli: bool = False,
):
    """Run each source variant in its own pinned Git enrollment."""
    context = copy.deepcopy(context)

    def run(candidate: dict[str, dict[str, object]]) -> dict[str, object]:
        candidate = copy.deepcopy(candidate)
        for authority_id, value in candidate.items():
            path = f"src/{authority_id.lower().replace(chr(0), '_')}.cabol"
            value["hosts"][0]["path"] = path
            row_id = f"cabol:{path}"
            for occurrence in value["occurrences"]:
                occurrence["row_id"] = row_id
            for dependency in value["dependencies"]:
                dependency["row_id"] = row_id
        if observed:
            complete_graph_observations(candidate)
        else:
            for value in candidate.values():
                for dependency in value["dependencies"]:
                    dependency.update(closure="open", evidence_refs=[])
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for value in candidate.values():
                host = value["hosts"][0]
                path = root / host["path"]
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(base64.b64decode(host["data"]))
            for command in (
                ["git", "init", "-q", "-b", "master"],
                ["git", "config", "user.email", "fixture@example.invalid"],
                ["git", "config", "user.name", "Fixture"],
                ["git", "add", "."],
                ["git", "commit", "-qm", "source"],
            ):
                subprocess.run(command, cwd=root, check=True, timeout=30)
            census = subprocess.run(
                ["git", "rev-parse", "HEAD"], cwd=root, check=True,
                capture_output=True, text=True, timeout=30,
            ).stdout.strip()
            authority_paths = {
                authority_id: root / f"{authority_id.replace(chr(0), '_')}.json"
                for authority_id in candidate
            }
            catalog_path = root / "catalog.json"
            preflight = root / checker.PREFLIGHT
            preflight.parent.mkdir(parents=True, exist_ok=True)
            entries = []
            pending_authorities = {}
            for authority_id, value in candidate.items():
                value["census_commit"] = census
                refresh_digest(value)
                raw = schema.canonical(value)
                pending_authorities[authority_paths[authority_id]] = raw
                entries.append({
                    "authority_id": authority_id, "schema": schema.AUTHORITY_SCHEMA,
                    "path": authority_paths[authority_id].name, "sha256": hashlib.sha256(raw).hexdigest(),
                    "census_commit": census, "languages": ["cabol"],
                    "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
                    "source_report_sha256": value["source_report_sha256"], "review_reference": "constructor graph fixture",
                })
            catalog = schema.canonical({"schema": schema.CATALOG_SCHEMA, "entries": entries})
            preflight.write_bytes(schema.canonical({"migration_census_commit": census, "controller": {"head": census}}))
            document = _fixture_census_document(checker, root, catalog_path, catalog)
            for path, raw in pending_authorities.items():
                path.write_bytes(raw)
            catalog_path.write_bytes(catalog)
            subprocess.run(["git", "add", "."], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "catalog enrollment"], cwd=root, check=True, timeout=30)
            catalog_hash = hashlib.sha256(catalog).hexdigest()
            document.update({
                "occurrence_authority_catalog_path": "catalog.json",
                "occurrence_authority_catalog_sha256": catalog_hash,
                "occurrence_authorities": [{
                    "authority_id": authority_id, "path": authority_paths[authority_id].name,
                    "sha256": hashlib.sha256(authority_paths[authority_id].read_bytes()).hexdigest(),
                    "schema": schema.AUTHORITY_SCHEMA, "languages": ["cabol"],
                    "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
                } for authority_id in sorted(candidate)],
            })
            rows_by_id = {}
            for authority_id, value in candidate.items():
                occurrence = value["occurrences"][0]
                row_id = occurrence["row_id"]
                rows_by_id[row_id] = {
                    "id": row_id, "path": value["hosts"][0]["path"],
                    "old_sha256": value["hosts"][0]["sha256"], "old_bytes": value["hosts"][0]["bytes"],
                    "reconciliation": {
                        "schema": schema.RECONCILIATION_SCHEMA, "authority_id": authority_id,
                        "occurrences": [occurrence["local_id"]], "outcomes": {
                            "schema": schema.OUTCOMES_SCHEMA, "stages": [{
                                "id": "compile", "phase": "compile", "domain": "source-language",
                                "expectation": {"state": "specified", "verdict": "success", "predicate_ref": "authority:assert-ok"},
                                "observation": {"state": "observed", "actual_verdict": "success", "evidence_refs": ["graph-receipt"]} if observed else {
                                    "state": "unobserved", "dependency_id": next(
                                        dependency["local_id"] for dependency in value["dependencies"]
                                        if dependency["subject"] == occurrence["local_id"] and dependency["stage_id"] == "compile"
                                    ),
                                },
                            }],
                        },
                    },
                }
            for expected_row in document["rows"]:
                expected_row.update(copy.deepcopy(rows_by_id[expected_row["id"]]))
                expected_row.update({
                    "baseline_status": "measured", "open_dependencies": [],
                    "old_public_route": "constructor graph fixture", "public_invocation": "constructor graph fixture",
                    "purpose": "SPENDING", "abi": "Plutus V3", "behavior": "constructor graph fixture",
                    "replacement_path": "dist/cabol.plutus", "replacement_sha256": "a" * 64,
                    "replacement_evidence": [{"kind": "artifact", "reference": "fixture-artifact"}],
                    "required_features": ["constructor-graph"], "required_features_basis": "constructor graph fixture",
                    "baseline_evidence": [{"kind": "source-review", "reference": "constructor graph fixture"}],
                    "review": [{"kind": "review", "reference": "constructor graph fixture"}],
                    "embedded_inventory_status": "not-applicable",
                })
            ledger_path = root / checker.LEDGER
            ledger_path.parent.mkdir(parents=True, exist_ok=True)
            ledger_path.write_bytes(checker._encoded(document))
            ledger_before = ledger_path.read_bytes()
            stdout, stderr = io.StringIO(), io.StringIO()
            with mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")), \
                 mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", catalog_hash):
                authority_results = [schema.validate_authority(value, trusted_authorities=candidate) for value in candidate.values()]
                loader_results = [checker._load_catalog_authority(root, authority_id)[1] for authority_id in sorted(candidate)]
                results: dict[str, object] = {
                    "schema.validate_authority": [error for errors in authority_results for error in errors],
                    "checker._load_catalog_authority": [error for errors in loader_results for error in errors],
                    "checker.validate_document": checker.validate_document(document, document, repo=root),
                    "schema.audit_document": schema.audit_document(document, candidate),
                    "schema.audit_document.final": schema.audit_document(document, candidate, final=True),
                }
                for flag, route in (("--stage0-audit", "checker.main.stage0"), ("--audit", "checker.main.audit")):
                    stdout.seek(0); stdout.truncate(0); stderr.seek(0); stderr.truncate(0)
                    try:
                        with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
                            status = checker.main(["--repo", str(root), flag])
                    except Exception as error:  # pragma: no cover - public safety guard
                        status = None
                        stderr.write(f"EXCEPTION {type(error).__name__}: {error}")
                    results[route] = {"status": status, "stdout": stdout.getvalue(), "stderr": stderr.getvalue()}
                try:
                    checker.expected_document(root)
                    results["checker.expected_document"] = {"derived": True, "errors": []}
                except checker.ExpectedDocumentError as error:
                    results["checker.expected_document"] = {"derived": False, "errors": error.errors}
                if write_state not in {"existing", "absent"}:
                    raise ValueError(write_state)
                if write_state == "absent":
                    ledger_path.unlink()
                write_before = ledger_path.read_bytes() if ledger_path.exists() else None
                inode_before = ledger_path.stat().st_ino if ledger_path.exists() else None
                mtime_before = ledger_path.stat().st_mtime_ns if ledger_path.exists() else None
                stdout.seek(0); stdout.truncate(0); stderr.seek(0); stderr.truncate(0)
                with mock.patch.object(checker.os, "replace", wraps=checker.os.replace) as publication, \
                     contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
                    write_status = checker.main(["--repo", str(root), "--write"])
                write_after = ledger_path.read_bytes() if ledger_path.exists() else None
                results["checker.main.write"] = {
                    "status": write_status, "stderr": stderr.getvalue(), "replace_calls": publication.call_count,
                    "bytes_unchanged": write_after == write_before,
                    "sha256_before": hashlib.sha256(write_before).hexdigest() if write_before is not None else None,
                    "sha256_after": hashlib.sha256(write_after).hexdigest() if write_after is not None else None,
                    "inode_before": inode_before,
                    "inode_after": ledger_path.stat().st_ino if ledger_path.exists() else None,
                    "mtime_before": mtime_before,
                    "mtime_after": ledger_path.stat().st_mtime_ns if ledger_path.exists() else None,
                    "exists_before": write_before is not None,
                    "exists_after": write_after is not None,
                }
                if any(loader_results):
                    assert type(write_status) is int and write_status != 0
                    assert publication.call_count == 0
                    assert write_after == write_before
                    assert (ledger_path.stat().st_ino if ledger_path.exists() else None) == inode_before
                    assert (ledger_path.stat().st_mtime_ns if ledger_path.exists() else None) == mtime_before
                else:
                    assert write_status == 0, stderr.getvalue()
            subprocess_results = {}
            if subprocess_cli:
                cli_source = CHECKER_SCRIPT.read_text(encoding="utf-8")
                cli_source = re.sub(
                    r'OCCURRENCE_CATALOG = Path\((?:\s*"[^"]+"\s*)+\)',
                    'OCCURRENCE_CATALOG = Path("catalog.json")', cli_source,
                )
                cli_source = re.sub(
                    r'OCCURRENCE_CATALOG_SHA256 = "[0-9a-f]+"',
                    f'OCCURRENCE_CATALOG_SHA256 = "{catalog_hash}"', cli_source,
                )
                cli_script = root / "checker-cli.py"
                cli_script.write_text(cli_source, encoding="utf-8")
                (root / "locked_surface_occurrence_schema.py").write_text(
                    Path(schema.__file__).read_text(encoding="utf-8"), encoding="utf-8"
                )
                for flag in ("--stage0-audit", "--audit", "--write"):
                    if write_state == "absent" and write_status == 0:
                        if flag == "--write":
                            if ledger_path.exists():
                                ledger_path.unlink()
                        else:
                            ledger_path.write_bytes(checker._encoded(document))
                    before = {
                        "bytes": ledger_path.read_bytes() if ledger_path.exists() else None,
                        "inode": ledger_path.stat().st_ino if ledger_path.exists() else None,
                        "mtime": ledger_path.stat().st_mtime_ns if ledger_path.exists() else None,
                    }
                    completed = subprocess.run(
                        [sys.executable, os.fspath(cli_script), "--repo", os.fspath(root), flag],
                        capture_output=True, text=True, timeout=30,
                    )
                    after = {
                        "bytes": ledger_path.read_bytes() if ledger_path.exists() else None,
                        "inode": ledger_path.stat().st_ino if ledger_path.exists() else None,
                        "mtime": ledger_path.stat().st_mtime_ns if ledger_path.exists() else None,
                    }
                    subprocess_results[flag] = {
                        "status": completed.returncode,
                        "stdout": completed.stdout,
                        "stderr": completed.stderr,
                        "bytes_unchanged": after["bytes"] == before["bytes"],
                        "sha256_before": hashlib.sha256(before["bytes"]).hexdigest() if before["bytes"] is not None else None,
                        "sha256_after": hashlib.sha256(after["bytes"]).hexdigest() if after["bytes"] is not None else None,
                        "inode_before": before["inode"], "inode_after": after["inode"],
                        "mtime_before": before["mtime"], "mtime_after": after["mtime"],
                        "exists_before": before["bytes"] is not None, "exists_after": after["bytes"] is not None,
                    }
            final_bytes = ledger_path.read_bytes() if ledger_path.exists() else None
            results["_ledger_unchanged"] = final_bytes == write_before
            results["checker.subprocess"] = subprocess_results
            return results

    yield run



def qualified_constructor_graph_fixture() -> tuple[dict[str, dict[str, object]], bytes]:
    """Build a complete two-authority constructor graph with source-faithful spans."""
    context, combined = qualified_product_graph_fixture(foreign_product_id="plan")
    for value in context.values():
        value["products"].append({
            "local_id": "constructor-plan", "type": "Fixture.plan", "producer": "call",
        })
    for consumer, target in (("A", "B"), ("B", "A")):
        value = context[consumer]
        tuple_type = "Fixture.plan * Fixture.plan"
        if consumer == "A":
            host = (
                b"let plan, constructor_plan = Fixture.duplicate B.plan\n"
                b"let () = assert (Fixture.ok plan)\n"
            )
            call = b"Fixture.duplicate B.plan"
            argument = b"B.plan"
            argument_resolution = {
                "kind": "product", "product_ref": "plan", "authority_id": "B", "type": "Fixture.plan",
            }
            argument_role = "typed-input"
            sink_name = "Fixture.duplicate"
        else:
            host = (
                b'let input = ""\n'
                b'let client = "let x = 1\\n"\n'
                b"let plan, constructor_plan = Fixture.compile_pair input\n"
                b"let () = assert (Fixture.ok plan)\n"
            )
            call = b"Fixture.compile_pair input"
            argument = b"input"
            argument_resolution = {"kind": "source", "source_ref": "input"}
            argument_role = "source"
            sink_name = "Fixture.compile_pair"
        value["hosts"][0].update(content(host))
        host_source = next(item for item in value["sources"] if item["local_id"] == "host-source")
        host_source.update(content(host))
        value["sinks"][0].update(resolved=sink_name, result_type=tuple_type)
        value["predicates"][0].update(source_sha256=host_source["sha256"], assertion=host.decode().splitlines()[-1])
        call_start = host.index(call)
        argument_start = host.index(argument, call_start)
        span = {"byte_start": call_start, "byte_end": call_start + len(call)}
        value["occurrences"][0].update(
            expression_span=span,
            arguments=[{
                "role": argument_role, "index": 0,
                "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument)},
                "resolution": argument_resolution,
            }],
        )
        value["projections"] = [
            {
                "local_id": "qualified-tuple-plan", "source_type": tuple_type,
                "field": "plan", "type": "Fixture.plan", "container": tuple_type,
                "producer": "call", "source_ref": "host-source", "source_sha256": host_source["sha256"],
            },
            {
                "local_id": "qualified-tuple-constructor-plan", "source_type": tuple_type,
                "field": "constructor_plan", "type": "Fixture.plan", "container": tuple_type,
                "producer": "call", "source_ref": "host-source", "source_sha256": host_source["sha256"],
            },
        ]
        for product, projection_ref, field in (
            ("plan", "qualified-tuple-plan", "plan"),
            ("constructor-plan", "qualified-tuple-constructor-plan", "constructor_plan"),
        ):
            next(item for item in value["products"] if item["local_id"] == product)["projection"] = {
                "projection_ref": projection_ref, "source_type": tuple_type,
                "field": field, "type": "Fixture.plan", "container": tuple_type,
            }
        host = host + b"let boxed = " + f"Fixture.transform {target}.constructor_plan".encode() + b"\n"
        value["hosts"][0].update(content(host))
        host_source.update(content(host))
        for projection in value["projections"]:
            projection["source_sha256"] = host_source["sha256"]
        value["predicates"][0].update(source_sha256=host_source["sha256"])
        call = f"Fixture.transform {target}.constructor_plan".encode()
        argument = f"{target}.constructor_plan".encode()
        call_start = host.index(call)
        argument_start = host.index(argument, call_start)
        span = {"byte_start": call_start, "byte_end": call_start + len(call)}
        output = b"Box(Plan)"
        value["content_registry"] = [{"local_id": "boxed-output", "kind": "typed-data", "type": "Fixture.plan", **content(output)}]
        value["products"].append({
            "local_id": "boxed", "type": "Fixture.plan",
            "direct_construction": {"proof_ref": "boxed-proof"},
        })
        value["producers"] = [{
            "local_id": "boxed-constructor", "kind": "direct-constructor",
            "source_ref": "host-source", "source_sha256": host_source["sha256"],
            "host_ref": "host", "span": span, "type": "Fixture.plan",
            "output_ref": "boxed-output", "output_sha256": hashlib.sha256(output).hexdigest(),
            "arguments": [{
                "role": "qualified-plan", "index": 0,
                "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument)},
                "resolution": {
                    "kind": "product", "product_ref": "constructor-plan",
                    "authority_id": target, "type": "Fixture.plan",
                },
            }],
        }]
        value["product_proofs"] = [{
            "local_id": "boxed-proof", "producer": "boxed-constructor",
            "source_ref": "host-source", "source_sha256": host_source["sha256"],
            "host_ref": "host", "constructor_span": span,
            "constructor": call.decode(), "type": "Fixture.plan",
            "output_ref": "boxed-output", "output_sha256": hashlib.sha256(output).hexdigest(),
            "owner": "controller", "work_package": "stage0",
        }]
        value.setdefault("cross_authority_refs", []).append({
            "local_id": f"{target}-constructor-plan", "authority_id": target,
            "target_ref": "constructor-plan", "kind": "product", "type": "Fixture.plan",
        })
    for value in context.values():
        refresh_digest(value)
    combined = combined_context_source(context)
    return context, combined


def constructor_graph_matrix_fixture() -> tuple[dict[str, dict[str, object]], bytes]:
    """Extend the qualified graph with a local constructor and a real DAG edge."""
    context, combined = qualified_constructor_graph_fixture()
    for value in context.values():
        host = base64.b64decode(value["hosts"][0]["data"])
        call = b"Fixture.transform plan"
        host = host + b"let local_boxed = " + call + b"\n"
        value["hosts"][0].update(content(host))
        host_source = next(item for item in value["sources"] if item["local_id"] == "host-source")
        host_source.update(content(host))
        for projection in value.get("projections", []):
            projection["source_sha256"] = host_source["sha256"]
        for record in [*value.get("producers", []), *value.get("product_proofs", [])]:
            if record.get("source_ref") == "host-source":
                record["source_sha256"] = host_source["sha256"]
        value["predicates"][0].update(source_sha256=host_source["sha256"], assertion=host.decode().splitlines()[-1])
        start = host.index(call)
        argument = b"plan"
        argument_start = host.index(argument, start)
        span = {"byte_start": start, "byte_end": start + len(call)}
        output = b"LocalBox(Plan)"
        value["content_registry"].append({"local_id": "local-boxed-output", "kind": "typed-data", "type": "Fixture.plan", **content(output)})
        value["products"].append({"local_id": "local-boxed", "type": "Fixture.plan", "direct_construction": {"proof_ref": "local-boxed-proof"}})
        value["producers"].append({
            "local_id": "local-constructor", "kind": "direct-constructor",
            "source_ref": "host-source", "source_sha256": host_source["sha256"],
            "host_ref": "host", "span": span, "type": "Fixture.plan",
            "output_ref": "local-boxed-output", "output_sha256": hashlib.sha256(output).hexdigest(),
            "arguments": [{
                "role": "local-plan", "index": 0,
                "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument)},
                "resolution": {"kind": "product", "product_ref": "plan", "type": "Fixture.plan"},
            }],
        })
        value["product_proofs"].append({
            "local_id": "local-boxed-proof", "producer": "local-constructor",
            "source_ref": "host-source", "source_sha256": host_source["sha256"],
            "host_ref": "host", "constructor_span": span,
            "constructor": call.decode(), "type": "Fixture.plan",
            "output_ref": "local-boxed-output", "output_sha256": hashlib.sha256(output).hexdigest(),
            "owner": "controller", "work_package": "stage0",
        })
    for value in context.values():
        host_source = next(item for item in value["sources"] if item["local_id"] == "host-source")
        occurrence = value["occurrences"][0]
        identities = []
        for argument in occurrence["arguments"]:
            resolution = argument["resolution"]
            identities.append({
                "namespace": resolution.get("authority_id", value["authority_id"]),
                "kind": resolution["kind"],
                "local_id": resolution.get("product_ref", resolution.get("source_ref")),
            })
        receipt = {
            "receipt_schema": schema.RECEIPT_SCHEMA, "kind": "receipt", "trusted": True,
            "local_id": "graph-receipt", "subject": "call", "phase": "compile",
            "domain": "source-language", "actual_verdict": "success", "tool": "fixture-compiler",
            "inputs": [identity["local_id"] for identity in identities],
            "input_identities": identities,
            "subject_identity": {"namespace": value["authority_id"], "kind": "occurrence", "local_id": "call"},
        }
        if identities[0]["kind"] == "product":
            receipt["product_ref"] = identities[0]["local_id"]
        else:
            receipt["source_ref"] = identities[0]["local_id"]
            source = next(item for item in value["sources"] if item["local_id"] == identities[0]["local_id"])
            receipt["source_sha256"] = source["sha256"]
        receipt["facts"] = {key: receipt[key] for key in ("subject", "phase", "domain", "actual_verdict", "tool", "inputs")}
        receipt.update(content(schema.canonical({
            key: item for key, item in receipt.items()
            if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}
        })))
        value["evidence"] = [receipt]
        value["dependencies"][0].update(closure="closed", evidence_refs=["graph-receipt"])
        refresh_digest(value)
    combined = combined_context_source(context)
    return context, combined



def multi_output_cycle_fixture() -> tuple[dict[str, dict[str, object]], bytes]:
    """Create two independent cycles, one for each output of ordinary ``call``."""
    context, combined = constructor_graph_matrix_fixture()
    for value in context.values():
        host = base64.b64decode(value["hosts"][0]["data"])
        call = b"Fixture.transform constructor_plan"
        host = host + b"let second_boxed = " + call + b"\n"
        value["hosts"][0].update(content(host))
        host_source = next(item for item in value["sources"] if item["local_id"] == "host-source")
        host_source.update(content(host))
        for projection in value.get("projections", []):
            projection["source_sha256"] = host_source["sha256"]
        for record in [*value.get("producers", []), *value.get("product_proofs", [])]:
            if record.get("source_ref") == "host-source":
                record["source_sha256"] = host_source["sha256"]
        value["predicates"][0].update(source_sha256=host_source["sha256"])
        start = host.index(call)
        argument = b"constructor_plan"
        argument_start = host.index(argument, start)
        span = {"byte_start": start, "byte_end": start + len(call)}
        output = b"SecondBox(Plan)"
        value["content_registry"].append({"local_id": "second-boxed-output", "kind": "typed-data", "type": "Fixture.plan", **content(output)})
        value["products"].append({"local_id": "second-boxed", "type": "Fixture.plan", "direct_construction": {"proof_ref": "second-boxed-proof"}})
        value["producers"].append({
            "local_id": "second-constructor", "kind": "direct-constructor", "source_ref": "host-source",
            "source_sha256": host_source["sha256"], "host_ref": "host", "span": span, "type": "Fixture.plan",
            "output_ref": "second-boxed-output", "output_sha256": hashlib.sha256(output).hexdigest(),
            "arguments": [{
                "role": "constructor-plan", "index": 0,
                "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument)},
                "resolution": {"kind": "product", "product_ref": "constructor-plan", "type": "Fixture.plan"},
            }],
        })
        value["product_proofs"].append({
            "local_id": "second-boxed-proof", "producer": "second-constructor", "source_ref": "host-source",
            "source_sha256": host_source["sha256"], "host_ref": "host", "constructor_span": span,
            "constructor": call.decode(), "type": "Fixture.plan", "output_ref": "second-boxed-output",
            "output_sha256": hashlib.sha256(output).hexdigest(), "owner": "controller", "work_package": "stage0",
        })
    for value in context.values():
        refresh_digest(value)
    return context, combined_context_source(context)

def ordinary_inferred_cycle_fixture() -> tuple[dict[str, dict[str, object]], bytes]:
    """Add a real ordinary occurrence and constructor cycle to authority A."""
    context, combined = constructor_graph_matrix_fixture()
    value = context["A"]
    host = base64.b64decode(value["hosts"][0]["data"])
    extra = (
        b"let rec cycle_plan () = Fixture.transform (cycle_boxed ())\n"
        b"and cycle_boxed () = Fixture.transform (cycle_plan ())\n"
    )
    value["hosts"][0].update(content(host + extra))
    host = host + extra
    host_source = next(item for item in value["sources"] if item["local_id"] == "host-source")
    host_source.update(content(host))
    for projection in value.get("projections", []):
        projection["source_sha256"] = host_source["sha256"]
    for record in [*value.get("producers", []), *value.get("product_proofs", [])]:
        if record.get("source_ref") == "host-source":
            record["source_sha256"] = host_source["sha256"]
    value["predicates"][0].update(source_sha256=host_source["sha256"])
    compile_call = b"Fixture.transform (cycle_boxed ())"
    compile_start = host.index(compile_call)
    compile_arg = b"cycle_boxed ()"
    compile_arg_start = host.index(compile_arg, compile_start)
    stage = {
        "id": "cycle-compile", "subject": "ordinary-cycle-call", "phase": "compile",
        "domain": "source-language", "predicate_ref": "authority:cycle-ok", "tool": "fixture-compiler",
    }
    value["sinks"].append({"local_id": "cycle-sink", "resolved": "Fixture.transform", "language": "cabol", "result_type": "Fixture.plan"})
    value["occurrences"].append({
        "local_id": "ordinary-cycle-call", "row_id": value["occurrences"][0]["row_id"],
        "language": "cabol", "host_ref": "host", "sink_ref": "cycle-sink",
        "expression_span": {"byte_start": compile_start, "byte_end": compile_start + len(compile_call)},
        "arguments": [{
            "role": "cycle-boxed", "index": 0,
            "span": {"byte_start": compile_arg_start, "byte_end": compile_arg_start + len(compile_arg)},
            "resolution": {"kind": "product", "product_ref": "cycle-boxed", "type": "Fixture.plan"},
        }],
        "stages": [stage],
    })
    value["predicates"].append({
        "local_id": "cycle-ok", "subject": "ordinary-cycle-call", "phase": "compile",
        "domain": "source-language", "verdict": "success", "source_ref": "host-source",
        "source_sha256": host_source["sha256"], "assertion": "let rec cycle_plan () = Fixture.transform (cycle_boxed ())",
    })
    value["dependencies"].append({
        "local_id": "cycle-execute", "owner": "controller", "work_package": "stage0",
        "row_id": value["occurrences"][0]["row_id"], "subject": "ordinary-cycle-call",
        "stage_id": "cycle-compile", "phase": "compile", "closure": "open", "kind": "execution", "evidence_refs": [],
    })
    output = b"CycleBox(Plan)"
    constructor_call = b"Fixture.transform (cycle_plan ())"
    constructor_start = host.index(constructor_call)
    constructor_arg = b"cycle_plan ()"
    constructor_arg_start = host.index(constructor_arg, constructor_start)
    span = {"byte_start": constructor_start, "byte_end": constructor_start + len(constructor_call)}
    value["content_registry"].append({"local_id": "cycle-boxed-output", "kind": "typed-data", "type": "Fixture.plan", **content(output)})
    value["products"].append({"local_id": "cycle-plan", "type": "Fixture.plan", "producer": "ordinary-cycle-call"})
    value["products"].append({"local_id": "cycle-boxed", "type": "Fixture.plan", "direct_construction": {"proof_ref": "cycle-boxed-proof"}})
    value["producers"].append({
        "local_id": "cycle-constructor", "kind": "direct-constructor", "source_ref": "host-source",
        "source_sha256": host_source["sha256"], "host_ref": "host", "span": span, "type": "Fixture.plan",
        "output_ref": "cycle-boxed-output", "output_sha256": hashlib.sha256(output).hexdigest(),
        "arguments": [{
            "role": "cycle-plan", "index": 0,
            "span": {"byte_start": constructor_arg_start, "byte_end": constructor_arg_start + len(constructor_arg)},
            "resolution": {"kind": "product", "product_ref": "cycle-plan", "type": "Fixture.plan"},
        }],
    })
    value["product_proofs"].append({
        "local_id": "cycle-boxed-proof", "producer": "cycle-constructor", "source_ref": "host-source",
        "source_sha256": host_source["sha256"], "host_ref": "host", "constructor_span": span,
        "constructor": constructor_call.decode(), "type": "Fixture.plan", "output_ref": "cycle-boxed-output",
        "output_sha256": hashlib.sha256(output).hexdigest(), "owner": "controller", "work_package": "stage0",
    })
    value["sources"].append({"local_id": "cycle-boxed-literal", "kind": "literal", **content(b"cycle_boxed ()")})
    refresh_digest(value)
    return context, combined_context_source(context)


def ordinary_inferred_cycle_dag_variant(context: dict[str, dict[str, object]]) -> tuple[dict[str, dict[str, object]], bytes]:
    """Rewrite the ordinary cycle source, retaining only the reverse edge."""
    candidate = copy.deepcopy(context)
    value = candidate["A"]
    old = (
        b"let rec cycle_plan () = Fixture.transform (cycle_boxed ())\n"
        b"and cycle_boxed () = Fixture.transform (cycle_plan ())\n"
    )
    new = (
        b"let rec cycle_plan () = Fixture.transform Fixture.Plan\n"
        b"and cycle_boxed () = Fixture.transform (cycle_plan ())\n"
    )
    old_host = base64.b64decode(value["hosts"][0]["data"])
    if old not in old_host:
        raise ValueError("ordinary cycle source is not the expected recursive form")
    host = old_host.replace(old, new, 1)
    value["hosts"][0].update(content(host))
    host_source = next(item for item in value["sources"] if item["local_id"] == "host-source")
    host_source.update(content(host))
    value["sources"].append({"local_id": "cycle-plan-literal", "kind": "literal", **content(b"Fixture.Plan")})
    for projection in value.get("projections", []):
        projection["source_sha256"] = host_source["sha256"]
    for record in [*value.get("producers", []), *value.get("product_proofs", [])]:
        if record.get("source_ref") == "host-source":
            record["source_sha256"] = host_source["sha256"]
    occurrence = next(item for item in value["occurrences"] if item["local_id"] == "ordinary-cycle-call")
    call = b"Fixture.transform Fixture.Plan"
    argument = b"Fixture.Plan"
    start = host.index(call)
    argument_start = host.index(argument, start)
    occurrence.update(
        expression_span={"byte_start": start, "byte_end": start + len(call)},
        arguments=[{
            "role": "cycle-plan-literal", "index": 0,
            "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument)},
            "resolution": {"kind": "source", "source_ref": "cycle-plan-literal", "type": "Fixture.plan"},
        }],
    )
    producer = next(item for item in value["producers"] if item["local_id"] == "cycle-constructor")
    constructor_call = b"Fixture.transform (cycle_plan ())"
    constructor_arg = b"cycle_plan ()"
    constructor_start = host.index(constructor_call)
    constructor_arg_start = host.index(constructor_arg, constructor_start)
    span = {"byte_start": constructor_start, "byte_end": constructor_start + len(constructor_call)}
    producer.update(span=span, source_sha256=host_source["sha256"])
    producer["arguments"][0].update(span={"byte_start": constructor_arg_start, "byte_end": constructor_arg_start + len(constructor_arg)})
    proof = next(item for item in value["product_proofs"] if item["local_id"] == "cycle-boxed-proof")
    proof.update(constructor_span=span, source_sha256=host_source["sha256"])
    value["predicates"][0].update(source_sha256=host_source["sha256"])
    cycle_predicate = next(item for item in value["predicates"] if item["local_id"] == "cycle-ok")
    cycle_predicate.update(
        source_sha256=host_source["sha256"],
        assertion="let rec cycle_plan () = Fixture.transform Fixture.Plan",
    )
    refresh_digest(value)
    return candidate, combined_context_source(candidate)

def prepare_qualified_host_context(context: dict[str, dict[str, object]], *, foreign: bool = True) -> None:
    """Add source-bound virtual clients and configure A's selected input."""
    client_bytes = b"let x = 1\n"
    physical = context["B"]["hosts"][0]
    physical_bytes = base64.b64decode(physical["data"], validate=True)
    literal = b'"let x = 1\\n"'
    literal_start = physical_bytes.index(literal)
    client_span = {"byte_start": literal_start, "byte_end": literal_start + len(literal)}
    context["B"]["hosts"].append({
        "local_id": "client",
        "kind": "virtual",
        **content(client_bytes),
        "origin": "host",
        "derivation": {"op": "literal-extract", "proof_ref": "client-proof"},
    })
    context["B"]["producers"] = [{
        "local_id": "client-extractor",
        "kind": "language-sidecar",
        "source_ref": "host-source",
        "source_sha256": physical["sha256"],
        "host_ref": "host",
        "output_host": "client",
        "span": client_span,
        "type": "string",
        "output_ref": "client",
        "output_sha256": hashlib.sha256(client_bytes).hexdigest(),
    }]
    context["B"]["derivation_proofs"] = [{
        "local_id": "client-proof",
        "origin_host": "host",
        "output_host": "client",
        "input_sha256": physical["sha256"],
        "output_sha256": hashlib.sha256(client_bytes).hexdigest(),
        "producer": "client-extractor",
        "input_span": client_span,
        "owner": "controller",
        "work_package": "stage0",
    }]

    if foreign:
        host_bytes = b'let local_client = "let x = 2\\n"\nlet plan = Fixture.compile B.client\nlet () = assert (B.client = "let x = 1\\n" && local_client <> B.client && Fixture.ok plan)\n'
        call_text = b"Fixture.compile B.client"
        argument_text = b"B.client"
        argument_resolution = {"kind": "host", "host_ref": "client", "authority_id": "B", "type": "string"}
        assertion = 'let () = assert (B.client = "let x = 1\\n" && local_client <> B.client && Fixture.ok plan)'
        cross_authority_refs = [{"local_id": "B-client", "authority_id": "B", "target_ref": "client", "kind": "host", "type": "string"}]
    else:
        host_bytes = b'let local_client = "let x = 2\\n"\nlet plan = Fixture.compile local_client\nlet () = assert (local_client = "let x = 2\\n" && B.client <> local_client && Fixture.ok plan)\n'
        call_text = b"Fixture.compile local_client"
        argument_text = b"local_client"
        argument_resolution = {"kind": "host", "host_ref": "client", "type": "string"}
        assertion = 'let () = assert (local_client = "let x = 2\\n" && B.client <> local_client && Fixture.ok plan)'
        cross_authority_refs = []
    local_client_bytes = b"let x = 2\n"
    local_physical = context["A"]["hosts"][0]
    local_literal = b'"let x = 2\\n"'
    local_physical_span = {
        "byte_start": host_bytes.index(local_literal),
        "byte_end": host_bytes.index(local_literal) + len(local_literal),
    }
    context["A"]["hosts"][0].update(content(host_bytes))
    context["A"]["sources"][1].update(content(host_bytes))
    context["A"]["hosts"].append({
        "local_id": "client",
        "kind": "virtual",
        **content(local_client_bytes),
        "origin": "host",
        "derivation": {"op": "literal-extract", "proof_ref": "local-client-proof"},
    })
    context["A"]["producers"] = [{
        "local_id": "local-client-extractor",
        "kind": "language-sidecar",
        "source_ref": "host-source",
        "source_sha256": context["A"]["sources"][1]["sha256"],
        "host_ref": "host",
        "output_host": "client",
        "span": local_physical_span,
        "type": "string",
        "output_ref": "client",
        "output_sha256": hashlib.sha256(local_client_bytes).hexdigest(),
    }]
    context["A"]["derivation_proofs"] = [{
        "local_id": "local-client-proof",
        "origin_host": "host",
        "output_host": "client",
        "input_sha256": context["A"]["hosts"][0]["sha256"],
        "output_sha256": hashlib.sha256(local_client_bytes).hexdigest(),
        "producer": "local-client-extractor",
        "input_span": local_physical_span,
        "owner": "controller",
        "work_package": "stage0",
    }]
    call_start = host_bytes.index(call_text)
    argument_start = host_bytes.index(argument_text, call_start)
    occurrence = context["A"]["occurrences"][0]
    occurrence["expression_span"] = {"byte_start": call_start, "byte_end": call_start + len(call_text)}
    occurrence["arguments"] = [{
        "role": "typed-input", "index": 0,
        "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument_text)},
        "resolution": argument_resolution,
    }]
    context["A"]["sinks"][0]["resolved"] = "Fixture.compile"
    context["A"]["predicates"][0].update(
        source_sha256=context["A"]["sources"][1]["sha256"],
        assertion=assertion,
    )
    context["A"]["cross_authority_refs"] = cross_authority_refs


def prepare_qualified_source_context(context: dict[str, dict[str, object]]) -> None:
    """Make A consume B.input as a qualified source with a local ID collision."""
    host_bytes = b'let plan = Fixture.compile B.input\nlet () = assert (Fixture.ok plan)\n'
    call_text = b"Fixture.compile B.input"
    argument_text = b"B.input"
    call_start = host_bytes.index(call_text)
    argument_start = host_bytes.index(argument_text, call_start)
    context["A"]["hosts"][0].update(content(host_bytes))
    context["A"]["sources"][1].update(content(host_bytes))
    context["A"]["occurrences"][0].update(
        expression_span={"byte_start": call_start, "byte_end": call_start + len(call_text)},
        arguments=[{
            "role": "source", "index": 0,
            "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument_text)},
            "resolution": {"kind": "source", "source_ref": "input", "authority_id": "B", "type": "string"},
        }],
    )
    context["A"]["sinks"][0]["resolved"] = "Fixture.compile"
    context["A"]["predicates"][0].update(
        source_sha256=context["A"]["sources"][1]["sha256"],
        assertion="let () = assert (Fixture.ok plan)",
    )
    context["A"]["cross_authority_refs"] = [{
        "local_id": "B-input", "authority_id": "B", "target_ref": "input",
        "kind": "source", "type": "string",
    }]


def virtual_sidecar_authority_fixture() -> tuple[dict[str, object], dict[str, object]]:
    auth, row = runtime_authority_fixture()
    auth["hosts"].append({
        "local_id": "virtual", "kind": "virtual", **content(b"let y = 2\n"),
        "origin": "physical-host", "derivation": {"op": "sidecar-proof", "proof_ref": "proof-1"},
    })
    auth["producers"].append({
        "local_id": "cabol-sidecar", "kind": "language-sidecar", "source_ref": "program-source",
        "host_ref": "physical-host", "output_host": "virtual",
    })
    auth["derivation_proofs"] = [{
        "local_id": "proof-1", "origin_host": "physical-host", "output_host": "virtual",
        "input_sha256": auth["hosts"][0]["sha256"], "output_sha256": auth["hosts"][1]["sha256"],
        "producer": "cabol-sidecar", "owner": "controller", "work_package": "stage0",
    }]
    refresh_digest(auth)
    return auth, row


def faithful_constructor_sidecar_fixture() -> tuple[dict[str, object], dict[str, object]]:
    auth = authority()
    host_bytes = (
        b"let source = Fixture.source\n"
        b"let plan = Fixture.compile source\n"
        b"let boxed = Fixture.Box (source, plan)\n"
    )
    host = auth["hosts"][0]
    host.update(content(host_bytes))
    auth["sinks"][0]["resolved"] = "Fixture.compile"
    fixture_module = (
        b"module Fixture = struct\n"
        b"  type plan = Plan of string\n"
        b"  let source = \"source\"\n"
        b"  let compile (_ : string) = Plan \"compiled\"\n"
        b"  type boxed = Box of string * plan\n"
        b"end\n"
    )
    auth["sources"].append({"local_id": "fixture-module", "kind": "fixture-module", **content(fixture_module)})
    auth["sinks"][0]["result_type"] = "Fixture.plan"
    call_start = host_bytes.index(b"Fixture.compile source")
    call_end = call_start + len(b"Fixture.compile source")
    source_start = host_bytes.index(b"source", call_start)
    auth["occurrences"][0].update(
        expression_span={"byte_start": call_start, "byte_end": call_end},
        arguments=[{
            "role": "source", "index": 0,
            "span": {"byte_start": source_start, "byte_end": source_start + len(b"source")},
            "resolution": {"kind": "source", "source_ref": "source-1"},
        }],
    )
    for dependency in auth["dependencies"]:
        dependency["row_id"] = "shared:src/client.ml"
    constructor_text = b"Fixture.Box (source, plan)"
    constructor_start = host_bytes.index(constructor_text)
    source_arg_start = host_bytes.index(b"source", constructor_start)
    plan_arg_start = host_bytes.index(b"plan", constructor_start)
    output = b"boxed-plan"
    auth["sources"].append({"local_id": "constructor-host", "kind": "host-assertion", **content(host_bytes)})
    auth["content_registry"] = [{"local_id": "boxed-output", "kind": "typed-data", "type": "Fixture.boxed", **content(output)}]
    auth["products"] = [
        {"local_id": "typed-plan", "type": "Fixture.plan", "producer": "call-1"},
        {"local_id": "boxed-plan", "type": "Fixture.boxed", "direct_construction": {"proof_ref": "boxed-proof"}},
    ]
    auth["producers"] = [{
        "local_id": "boxed-sidecar", "kind": "language-sidecar",
        "source_ref": "constructor-host", "source_sha256": auth["sources"][-1]["sha256"],
        "host_ref": "physical-host",
        "span": {"byte_start": constructor_start, "byte_end": constructor_start + len(constructor_text)},
        "type": "Fixture.boxed", "output_ref": "boxed-output",
        "output_sha256": hashlib.sha256(output).hexdigest(),
        "arguments": [
            {"role": "source", "index": 0, "span": {"byte_start": source_arg_start, "byte_end": source_arg_start + len(b"source")}, "resolution": {"kind": "source", "source_ref": "source-1"}},
            {"role": "typed-plan", "index": 1, "span": {"byte_start": plan_arg_start, "byte_end": plan_arg_start + len(b"plan")}, "resolution": {"kind": "product", "product_ref": "typed-plan", "type": "Fixture.plan"}},
        ],
    }]
    auth["product_proofs"] = [{
        "local_id": "boxed-proof", "producer": "boxed-sidecar",
        "source_ref": "constructor-host", "source_sha256": auth["sources"][-1]["sha256"],
        "host_ref": "physical-host",
        "constructor_span": {"byte_start": constructor_start, "byte_end": constructor_start + len(constructor_text)},
        "constructor": "Fixture.Box (source, plan)", "type": "Fixture.boxed", "output_ref": "boxed-output",
        "output_sha256": hashlib.sha256(output).hexdigest(), "owner": "controller", "work_package": "stage0",
    }]
    row_outcomes = outcomes(observed_compile=True)
    row_outcomes["stages"][0]["observation"] = {
        "state": "observed", "actual_verdict": "success", "evidence_refs": ["receipt-parse"],
    }
    row = {
        "id": "shared:src/client.ml", "path": "src/client.ml",
        "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": len(host_bytes),
        "reconciliation": {
            "schema": schema.RECONCILIATION_SCHEMA,
            "authority_id": "cabol-main", "occurrences": ["call-1"],
            "outcomes": row_outcomes,
        },
    }
    refresh_digest(auth)
    return auth, row


def canonical_field_fixture() -> tuple[dict[str, object], dict[str, object]]:
    """Retain exact runtime/sidecar bytes while exercising each registry kind."""
    auth, row = virtual_sidecar_authority_fixture()
    auth["hosts"].append({
        "local_id": "copy-host", "kind": "virtual", "origin": "physical-host",
        **content(base64.b64decode(auth["hosts"][0]["data"])),
        "derivation": {"op": "copy", "host_ref": "physical-host", "input_sha256": auth["hosts"][0]["sha256"]},
    })
    source = auth["sources"][2]
    auth["guards"] = [{"local_id": "runtime-guard", "subject": "runtime-call", "phase": "runtime", "domain": "artifact", "operator": "and", "clauses": [{"kind": "diagnostic-present"}]}]
    auth["occurrences"][1]["stages"][0]["guard_ref"] = "runtime-guard"
    row["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["expectation"]["guard_ref"] = "runtime-guard"
    auth["reasons"] = [{"local_id": "runtime-reason", "text": "runtime fixture", "dependency_id": "execution-runtime"}]
    auth["external_contracts"] = [{"local_id": "fixture-external", "resolved": "Fixture.run", "source_ref": source["local_id"], "source_sha256": source["sha256"]}]
    auth["projections"] = [{"local_id": "fixture-projection", "source_type": "UPLC", "field": "compiled", "type": "UPLC", "container": "UPLC", "producer": "compile-call", "source_ref": source["local_id"], "source_sha256": source["sha256"]}]
    auth["cross_authority_refs"] = [{"local_id": "peer-source", "authority_id": "peer", "target_ref": "source", "kind": "source"}]
    input_source = auth["sources"][0]
    receipt = auth["evidence"][0]
    receipt["input_contents"] = [{"index": 0, "role": "source", "namespace": "cabol-main", "kind": "source", "local_id": input_source["local_id"], "bytes": input_source["bytes"], "sha256": input_source["sha256"]}]
    receipt.update(content(schema.canonical({key: value for key, value in receipt.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}})))
    refresh_digest(auth)
    return auth, row


# Paths name live-v2 records, not similarly named submitted stage fields.
LIVE_V2_ALIAS_CASES = (
    *(("registries", (), primary, alternate) for primary, alternate in (
        ("sinks", "sink_registry"), ("evidence", "evidence_registry"),
        ("reasons", "reason_registry"), ("dependencies", "obligations"),
        ("semantic_registry_sha256", "registry_sha256"),
    )),
    *(("registries", (registry, 0), "local_id", "id") for registry in (
        "hosts", "sinks", "occurrences", "products", "evidence", "sources", "predicates",
        "guards", "dependencies", "reasons", "content_registry", "projections",
        "derivation_proofs", "producers", "product_proofs", "external_contracts", "cross_authority_refs", "artifacts",
    )),
    ("registries", ("sinks", 0), "resolved", "resolved_callee"),
    ("registries", ("hosts", 1), "origin", "origin_host"),
    ("registries", ("products", 0), "type", "result_type"),
    ("registries", ("products", 0), "producer", "producer_occurrence_id"),
    *(("references", (registry, index), primary, alternate) for registry, index, primary, alternate in (
        ("occurrences", 0, "host_ref", "host_id"), ("occurrences", 0, "sink_ref", "sink_id"),
        ("producers", 0, "host_ref", "host_id"), ("producers", 0, "source_ref", "source_id"),
        ("producers", 1, "host_ref", "host_id"), ("producers", 1, "source_ref", "source_id"),
        ("product_proofs", 0, "host_ref", "host_id"), ("product_proofs", 0, "source_ref", "source_id"),
        ("predicates", 0, "source_ref", "source_id"), ("projections", 0, "source_ref", "source_id"),
        ("external_contracts", 0, "source_ref", "source_id"),
        ("evidence", 0, "source_ref", "source_id"), ("evidence", 1, "product_ref", "product_id"),
    )),
    ("references", ("occurrences", 0, "arguments", 0, "resolution"), "source_ref", "source_id"),
    ("references", ("occurrences", 1, "arguments", 0, "resolution"), "product_ref", "product_id"),
    ("references", ("producers", 0, "arguments", 0, "resolution"), "source_ref", "source_id"),
    ("references", ("hosts", 2, "derivation"), "host_ref", "host_id"),
    *(("references", path, "local_id", "id") for path in (
        ("evidence", 0, "subject_identity"), ("evidence", 0, "input_identities", 0),
        ("evidence", 1, "artifact_identity"), ("evidence", 1, "product_identity"),
        ("evidence", 1, "producer_identity"),
    )),
    ("constructor", ("producers", 0, "arguments", 1, "resolution"), "product_ref", "product_id"),
    ("materialized", ("artifacts", 0), "product_ref", "product_id"),
    ("materialized", ("evidence", 0, "input_contents", 0), "local_id", "id"),
)


def trusted_stage_variants(auth):
    """Fresh authorities; never let a negative depend on a prior mutation."""
    for label in ("equal-duplicate", "earlier-conflict", "later-conflict"):
        candidate = copy.deepcopy(auth)
        stages = candidate["occurrences"][0]["stages"]
        duplicate = copy.deepcopy(stages[0])
        if label != "equal-duplicate":
            duplicate["domain"] = "host-language"
        stages.insert(len(stages) if label == "later-conflict" else 0, duplicate)
        refresh_digest(candidate)
        yield label, candidate, "occurrence compile-call has duplicate trusted stage id compile"
    for label, value in (("empty", ""), ("null", None), ("boolean", True), ("integer", 1), ("float", 1.0), ("list", []), ("object", {}), ("missing", None), ("record-null", None)):
        candidate = copy.deepcopy(auth)
        stage = copy.deepcopy(candidate["occurrences"][0]["stages"][0])
        if label == "record-null":
            stage = None
        elif label == "missing":
            stage.pop("id")
        else:
            stage["id"] = value
        candidate["occurrences"][0]["stages"].append(stage)
        refresh_digest(candidate)
        yield label, candidate, "occurrence compile-call has an empty or malformed trusted stage id"


class OccurrenceSchemaV2Test(unittest.TestCase):
    def assert_public_validation(self, results, diagnostic=None, unaffected=()) -> None:
        self.assertTrue(results["_ledger_unchanged"])
        for route in PUBLIC_PATHS:
            with self.subTest(route=route):
                result = results[route]
                expected = None if route in unaffected else diagnostic
                if route.startswith("checker.main"):
                    self.assertIs(type(result["status"]), int)
                    self.assertNotIn("EXCEPTION", result["stderr"])
                    if expected is None:
                        self.assertEqual(result["status"], 0)
                        self.assertEqual(result["stderr"], "")
                    else:
                        self.assertNotEqual(result["status"], 0)
                        self.assertIn(expected, result["stderr"])
                else:
                    self.assertIsInstance(result, list)
                    self.assertTrue(all(isinstance(error, str) for error in result))
                    if expected is None:
                        self.assertEqual(result, [])
                    else:
                        self.assertIn(expected, "\n".join(result))

    def test_trusted_stage_ids_are_unique_on_all_routes(self) -> None:
        for control in ("canonical", "distinct-local", "reused-across-occurrences"):
            auth, row = runtime_authority_fixture()
            if control == "distinct-local":
                auth["occurrences"][0]["stages"].append({**auth["occurrences"][0]["stages"][0], "id": "compile-extra"})
                stages = row["reconciliation"]["outcomes"]["occurrences"]["compile-call"]["stages"]
                stages.append({**copy.deepcopy(stages[0]), "id": "compile-extra"})
                auth["dependencies"].append({**auth["dependencies"][0], "local_id": "execute-extra", "stage_id": "compile-extra"})
            elif control == "reused-across-occurrences":
                auth["occurrences"][1]["stages"][0]["id"] = "compile"
                auth["dependencies"][1]["stage_id"] = "compile"
                row["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["id"] = "compile"
            refresh_digest(auth)
            with self.subTest(control=control), _public_runtime_enrollment(auth, row) as public:
                self.assert_public_validation(public(auth))
        auth, row = runtime_authority_fixture()
        with _public_runtime_enrollment(auth, row) as public:
            for label, candidate, diagnostic in trusted_stage_variants(auth):
                with self.subTest(stage=label):
                    self.assert_public_validation(public(candidate), diagnostic)

    def test_trusted_stage_ids_standalone_and_continuation(self) -> None:
        auth, row = runtime_authority_fixture()
        value = row["reconciliation"]["outcomes"]["occurrences"]["compile-call"]
        self.assertEqual(schema.validate_outcomes(value, auth, occurrence_id="compile-call"), [])
        for label, candidate, diagnostic in trusted_stage_variants(auth):
            with self.subTest(stage=label):
                submitted = copy.deepcopy(value)
                submitted["stages"][0]["phase"] = "absent"
                errors = schema.validate_outcomes(submitted, candidate, occurrence_id="compile-call")
                self.assertIsInstance(errors, list)
                self.assertTrue(all(isinstance(error, str) for error in errors))
                self.assertIn(diagnostic, errors)
                self.assertIn("outcomes stage compile has invalid phase", errors)
        candidate = next(trusted_stage_variants(auth))[1]
        candidate["dependencies"][1]["owner"] = ""
        refresh_digest(candidate)
        with _public_runtime_enrollment(auth, row) as public:
            results = public(candidate)
        self.assert_public_validation(results, "occurrence compile-call has duplicate trusted stage id compile")
        for route in PUBLIC_PATHS:
            with self.subTest(continuation=route):
                self.assertIn("dependency execution-runtime has an empty or malformed binding", _public_result_text(results[route]))

    def test_trusted_stage_consumers_do_not_restore_last_wins_maps(self) -> None:
        tree = ast.parse(Path(schema.__file__).read_text())
        bad = []
        for function in tree.body:
            if isinstance(function, ast.FunctionDef) and function.name in {"_obligation_map", "_validate_dependency_bindings"}:
                for node in ast.walk(function):
                    if isinstance(node, ast.DictComp) and any(isinstance(part.iter, ast.Name) and part.iter.id in {"values", "stage_values"} for part in node.generators):
                        bad.append((function.name, node.lineno))
        self.assertEqual(bad, [])

    def test_invalid_trusted_stage_inventories_produce_no_map(self) -> None:
        auth, _ = runtime_authority_fixture()
        errors = []
        occurrence = auth["occurrences"][0]
        self.assertEqual(schema._trusted_stage_map(occurrence, "compile-call", errors), {"compile": occurrence["stages"][0]})
        self.assertEqual(errors, [])
        for label, candidate, diagnostic in trusted_stage_variants(auth):
            with self.subTest(stage=label):
                errors = []
                self.assertEqual(schema._trusted_stage_map(candidate["occurrences"][0], "compile-call", errors), {})
                self.assertIn(diagnostic, errors)

    def test_checker_canonical_rows_cover_manifest_and_plural_routes(self) -> None:
        auth, row = runtime_authority_fixture()
        diagnostic = "unsupported field consumer_reconciliation; use reconciliation"
        for layout in ("singular", "manifest", "plural"):
            for form in ("canonical", "alternate-only", "equal", "conflicting", "null", "list", "object"):
                candidate_row = copy.deepcopy(row)
                if layout == "plural":
                    candidate_row["reconciliations"] = [candidate_row.pop("reconciliation")]
                if form != "canonical":
                    candidate_row["consumer_reconciliation"] = copy.deepcopy(row["reconciliation"]) if form in {"alternate-only", "equal"} else {
                        "conflicting": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "absent"},
                        "null": None, "list": [], "object": {},
                    }[form]
                    if form == "alternate-only":
                        candidate_row.pop("reconciliation", None)
                        candidate_row.pop("reconciliations", None)
                with self.subTest(layout=layout, form=form), _public_runtime_enrollment(auth, candidate_row, manifest=layout == "manifest") as public:
                    self.assert_public_validation(public(auth), None if form == "canonical" else diagnostic,
                        unaffected=("schema.validate_authority", "checker._load_catalog_authority"))

    def test_singular_plural_reconciliations_are_exclusive_on_all_routes(self) -> None:
        auth, row = runtime_authority_fixture()
        diagnostic = "reconciliation and reconciliations are mutually exclusive"
        cases = [("singular", row), ("plural", {**{key: value for key, value in row.items() if key != "reconciliation"}, "reconciliations": [row["reconciliation"]]})]
        for label, singular, plural in (
            ("both-valid", row["reconciliation"], [row["reconciliation"]]),
            *(("singular-" + label, value, [row["reconciliation"]]) for label, value in (("empty", {}), ("null", None), ("list", []), ("scalar", 1), ("foreign", {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "absent"}))),
            *(("plural-" + label, row["reconciliation"], value) for label, value in (("empty", []), ("null", None), ("object", {}), ("scalar", 1), ("foreign", [{"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "absent"}]))),
        ):
            cases.append((label, {**row, "reconciliation": singular, "reconciliations": plural}))
        for label, candidate_row in cases:
            with self.subTest(layout=label), _public_runtime_enrollment(auth, candidate_row) as public:
                results = public(auth, include_write=label not in {"singular", "plural"})
                self.assert_public_validation(results, None if label in {"singular", "plural"} else diagnostic,
                    unaffected=("schema.validate_authority", "checker._load_catalog_authority"))
                if label not in {"singular", "plural"}:
                    self.assertIs(type(results["checker.main.write"]["status"]), int)
                    self.assertNotEqual(results["checker.main.write"]["status"], 0)
                    self.assertIn(diagnostic, results["checker.main.write"]["stderr"])
                    self.assertTrue(results["_ledger_unchanged"])
        conflicting = {**row, "reconciliations": [row["reconciliation"]], "open_dependencies": [{"id": "still-open"}]}
        errors = schema.audit_document({"rows": [conflicting]}, {"cabol-main": auth}, final=True)
        self.assertTrue(all(isinstance(error, str) for error in errors))
        self.assertIn(diagnostic, "\n".join(errors))
        self.assertIn("final ledger has unresolved open dependencies", "\n".join(errors))

    def test_standalone_outcomes_validate_occurrence_identity_inventory(self) -> None:
        auth, row = runtime_authority_fixture()
        value = row["reconciliation"]["outcomes"]["occurrences"]["compile-call"]
        self.assertEqual(schema.validate_outcomes(value, auth, occurrence_id="compile-call"), [])
        for label in ("equal", "earlier-conflict", "later-conflict", "missing", "empty", "null", "boolean", "integer", "float", "list", "object", "record-null"):
            candidate = copy.deepcopy(auth)
            duplicate = copy.deepcopy(candidate["occurrences"][0])
            if label in {"earlier-conflict", "later-conflict"}:
                duplicate["stages"][0]["domain"] = "host-language"
            elif label == "missing":
                duplicate.pop("local_id")
            elif label == "record-null":
                duplicate = None
            elif label != "equal":
                duplicate["local_id"] = {"empty": "", "null": None, "boolean": True, "integer": 1, "float": 1.0, "list": [], "object": {}}[label]
            candidate["occurrences"].insert(len(candidate["occurrences"]) if label == "later-conflict" else 0, duplicate)
            refresh_digest(candidate)
            with self.subTest(identity=label):
                errors = schema.validate_outcomes(value, candidate, occurrence_id="compile-call")
                self.assertIsInstance(errors, list)
                self.assertTrue(all(isinstance(error, str) for error in errors))
                self.assertIn("authority occurrences contains a malformed record" if label == "record-null" else "authority occurrences contains a duplicate or missing local_id", errors)
        for label in ("equal", "earlier-conflict", "later-conflict"):
            candidate = copy.deepcopy(auth)
            duplicate = copy.deepcopy(candidate["occurrences"][0])
            if label != "equal":
                duplicate["stages"][0]["domain"] = "host-language"
            candidate["occurrences"].insert(len(candidate["occurrences"]) if label == "later-conflict" else 0, duplicate)
            refresh_digest(candidate)
            with self.subTest(enrolled=label), _public_runtime_enrollment(auth, row) as public:
                self.assert_public_validation(public(candidate), "authority occurrences contains a duplicate or missing local_id")

    def test_standalone_occurrence_inventory_precedes_selection(self) -> None:
        tree = ast.parse(Path(schema.__file__).read_text())
        function = next(node for node in tree.body if isinstance(node, ast.FunctionDef) and node.name == "validate_outcomes")
        calls = [node for node in ast.walk(function) if isinstance(node, ast.Call) and isinstance(node.func, ast.Name)]
        inventory = [node for node in calls if node.func.id == "_ids" and any(isinstance(value, ast.Constant) and value.value == "authority occurrences" for value in node.args)]
        selections = [node for node in calls if node.func.id == "_obligation_map"]
        self.assertEqual(len(inventory), 1)
        self.assertTrue(selections)
        self.assertLess(inventory[0].lineno, min(node.lineno for node in selections))

    def test_duplicate_json_public_load_boundaries_refuse_exact_bytes(self) -> None:
        auth, row = runtime_authority_fixture()
        def member(raw, key, invalid):
            duplicate = b"{" + json.dumps(key).encode() + b":" + schema.canonical(invalid) + b"," + raw.lstrip()[1:]
            self.assertNotEqual(duplicate, raw)
            self.assertEqual(json.loads(duplicate), json.loads(raw))
            return duplicate
        def nested_reconciliation(raw):
            document = json.loads(raw)
            first = document["rows"][0]
            canonical_row = schema.canonical(first).rstrip(b"\n")
            duplicate_row = b'{"reconciliation":{},' + canonical_row[1:]
            encoded = schema.canonical(document)
            duplicate = encoded.replace(canonical_row, duplicate_row, 1)
            self.assertNotEqual(duplicate, encoded)
            self.assertEqual(json.loads(duplicate), document)
            return duplicate
        cases = (
            ("ledger-reconciliation", "ledger", "reconciliation", nested_reconciliation),
            ("ledger-rows", "ledger", "rows", lambda raw: member(raw, "rows", [{"consumer_reconciliation": None}])),
            ("authority-schema", "authority", "schema", lambda raw: member(raw, "schema", "invalid")),
            ("authority-occurrences", "authority", "occurrences", lambda raw: member(raw, "occurrences", [])),
            ("catalog-entries", "catalog", "entries", lambda raw: member(raw, "entries", [])),
            ("catalog-schema", "catalog", "schema", lambda raw: member(raw, "schema", "invalid")),
            ("preflight-census", "preflight", "migration_census_commit", lambda raw: member(raw, "migration_census_commit", "invalid")),
            ("preflight-controller", "preflight", "controller", lambda raw: member(raw, "controller", {"head": "invalid"})),
        )
        with _public_runtime_enrollment(auth, row) as public:
            self.assert_public_validation(public(auth))
            for label, boundary, key, edit in cases:
                results = public(auth, raw_target=boundary, raw_edit=edit, include_write=True)
                diagnostic = f"duplicate JSON object member {key!r}"
                with self.subTest(boundary=label, check="unchanged-ledger"):
                    self.assertTrue(results["_ledger_unchanged"])
                routes = ["checker.main.stage0", "checker.main.audit", "checker.main.write"]
                if boundary in {"authority", "catalog", "preflight"}:
                    routes.extend(["checker._load_catalog_authority", "checker.validate_document"])
                if boundary == "catalog":
                    routes.append("schema.load_catalog")
                for route in routes:
                    with self.subTest(boundary=label, route=route):
                        result = results[route]
                        if route.startswith("checker.main"):
                            self.assertIs(type(result["status"]), int)
                            self.assertNotEqual(result["status"], 0)
                            self.assertIn(diagnostic, result["stderr"])
                            self.assertNotIn("EXCEPTION", result["stderr"])
                            self.assertNotIn("Traceback", result["stderr"])
                        else:
                            self.assertIsInstance(result, list)
                            self.assertTrue(all(isinstance(error, str) for error in result))
                            self.assertIn(diagnostic, "\n".join(result))

    def test_catalog_errors_prevent_expected_document_publication(self) -> None:
        auth, row = runtime_authority_fixture()
        with _public_runtime_enrollment(auth, row) as public:
            valid = public(auth, include_write=True)
            self.assertEqual(valid["checker.main.write"]["status"], 0, valid["checker.main.write"])
            for invalid in (None, "unsupported", [], {}):
                with self.subTest(required_schema=invalid):
                    results = public(auth, required_schema=invalid, include_write=True)
                    self.assertTrue(results["_ledger_unchanged"])
                    for route in ("checker.main.stage0", "checker.main.audit", "checker.main.write"):
                        result = results[route]
                        self.assertIs(type(result["status"]), int)
                        self.assertNotEqual(result["status"], 0)
                        self.assertIn("unsupported reconciliation schema" if invalid == "unsupported" else "required_reconciliation_schema", result["stderr"])
                        self.assertNotIn("EXCEPTION", result["stderr"])
                        self.assertNotIn("Traceback", result["stderr"])

    def check_metadata_results(self, results, diagnostic, *, authority_invalid=False, catalog_invalid=False, allow_authority_errors=False):
        self.assertTrue(results["_audit_ledger_bytes_unchanged"])
        self.assertTrue(results["_audit_ledger_inode_unchanged"])
        unaffected = set()
        if not authority_invalid:
            unaffected.update(("schema.validate_authority", "schema.audit_document", "schema.audit_document.final"))
        if not catalog_invalid:
            unaffected.update(("schema.validate_catalog", "schema.load_catalog"))
        routes = (*PUBLIC_PATHS, "schema.validate_catalog", "schema.load_catalog", "checker._catalog_v2_requirements", "checker.audit_document", "checker.audit_document.final")
        for route in routes:
            with self.subTest(route=route):
                result = results[route]
                if route.startswith("checker.main"):
                    self.assertIs(type(result["status"]), int)
                    self.assertEqual(result["status"] == 0, diagnostic is None)
                    self.assertNotIn("EXCEPTION", result["stderr"])
                    self.assertNotIn("Traceback", result["stderr"])
                    if diagnostic is not None:
                        self.assertIn(diagnostic, result["stderr"])
                else:
                    self.assertIsInstance(result, list)
                    self.assertTrue(all(isinstance(error, str) for error in result))
                    if allow_authority_errors and route in {"schema.validate_authority", "schema.audit_document", "schema.audit_document.final"}:
                        continue
                    if diagnostic is None or route in unaffected:
                        self.assertEqual(result, [], route)
                    else:
                        self.assertIn(diagnostic, "\n".join(result))
        derivation, write = results["checker.expected_document"], results["checker.main.write"]
        with self.subTest(route="checker.expected_document"):
            self.assertIsInstance(derivation["errors"], list)
            self.assertTrue(all(isinstance(error, str) for error in derivation["errors"]))
            self.assertEqual(derivation["derived"], diagnostic is None)
            if diagnostic is not None:
                self.assertIn(diagnostic, "\n".join(derivation["errors"]))
            self.assertEqual(derivation["replace_calls"], 0)
            self.assertTrue(derivation["bytes_unchanged"])
            self.assertEqual(derivation["inode_before"], derivation["inode_after"])
        with self.subTest(route="checker.main.write"):
            self.assertIs(type(write["status"]), int)
            self.assertEqual(write["status"] == 0, diagnostic is None)
            self.assertNotIn("EXCEPTION", write["stderr"])
            self.assertNotIn("Traceback", write["stderr"])
            if diagnostic is not None:
                self.assertIn(diagnostic, write["stderr"])
                self.assertEqual(write["replace_calls"], [])
                self.assertTrue(write["bytes_unchanged"])
                self.assertEqual(write["inode_before"], write["inode_after"])
            else:
                self.assertEqual(len(write["replace_calls"]), 1)

    def test_merge_evidence_embedded_status_is_typed_before_membership(self) -> None:
        expected = {"rows": [{"id": "cabol:src/cabol.ml", "embedded_inventory_status": "open"}]}
        invalid_statuses = (None, True, False, 0, 1, 1.0, [], {}, "", " ", "invalid-status", "not-applicable")
        for status in invalid_statuses:
            with self.subTest(direct_status=status):
                actual = {"rows": [{"id": "cabol:src/cabol.ml", "embedded_inventory_status": status}]}
                with self.assertRaisesRegex(ValueError, "invalid embedded_inventory_status"):
                    checker.merge_evidence(expected, actual)
        self.assertEqual(
            checker.merge_evidence(expected, {"rows": [{"id": "cabol:src/cabol.ml"}]}),
            expected,
        )
        for status in ("open", "reviewed"):
            with self.subTest(direct_valid_status=status):
                actual = {"rows": [{"id": "cabol:src/cabol.ml", "embedded_inventory_status": status}]}
                merged = checker.merge_evidence(expected, actual)
                self.assertEqual(merged["rows"][0]["embedded_inventory_status"], status)

        auth, row = embedded_inventory_runtime_fixture()

        def edit_status(document: dict[str, object], status: object) -> None:
            submitted = next(item for item in document["rows"] if item["id"] == "cabol:src/cabol.ml")
            submitted["embedded_inventory_status"] = status
            if status == "reviewed":
                submitted["embedded_inventory_reviews"] = {
                    "cabol": {
                        "status": "reviewed",
                        "finding": "markers occur only in a comment",
                        "program_ids": [],
                    }
                }
                submitted["embedded_programs"] = []

        for status in ("reviewed", "open"):
            with self.subTest(control_status=status), _public_runtime_enrollment(auth, row, host_path="src/cabol.ml") as public:
                result = public(
                    auth,
                    document_edit=lambda document, status=status: edit_status(document, status),
                    include_write=True,
                    subprocess_cli=True,
                )
                self.assertEqual(result["checker.main.stage0"]["status"], 1 if status == "open" else 0)
                self.assertEqual(result["checker.main.audit"]["status"], 1 if status == "open" else 0)
                self.assertEqual(result["checker.main.write"]["status"], 0)
                for flag in ("--stage0-audit", "--audit", "--write"):
                    self.assertNotIn("Traceback", result["checker.subprocess"][flag]["stderr"])
                    self.assertNotIn("EXCEPTION", result["checker.subprocess"][flag]["stderr"])

        for status in invalid_statuses:
            repeats = []
            for repeat in range(2):
                with self.subTest(status=status, repeat=repeat), _public_runtime_enrollment(auth, row, host_path="src/cabol.ml") as public:
                    result = public(
                        auth,
                        document_edit=lambda document, status=status: edit_status(document, status),
                        include_write=True,
                        subprocess_cli=True,
                    )
                    repeats.append(result)
            first, second = repeats
            for result in repeats:
                self.assertTrue(result["_ledger_unchanged"])
                write = result["checker.main.write"]
                self.assertIs(type(write["status"]), int)
                self.assertNotEqual(write["status"], 0)
                self.assertEqual(write["replace_calls"], [])
                self.assertTrue(write["bytes_unchanged"])
                self.assertEqual(write["sha256_before"], write["sha256_after"])
                self.assertEqual(write["inode_before"], write["inode_after"])
                self.assertEqual(write["mtime_before"], write["mtime_after"])
                self.assertNotIn("Traceback", write["stderr"])
                self.assertNotIn("EXCEPTION", write["stderr"])
                self.assertIn("invalid embedded_inventory_status", write["stderr"])
                for flag in ("--stage0-audit", "--audit", "--write"):
                    command = result["checker.subprocess"][flag]
                    self.assertEqual(command["status"], 1, (status, flag, command["stderr"]))
                    self.assertNotIn("Traceback", command["stderr"])
                    self.assertNotIn("EXCEPTION", command["stderr"])
                    self.assertIn("invalid embedded_inventory_status", command["stderr"])
            for flag in ("--stage0-audit", "--audit", "--write"):
                first_command = first["checker.subprocess"][flag]
                second_command = second["checker.subprocess"][flag]
                for field in (
                    "status", "stdout", "stderr", "bytes_unchanged",
                    "sha256_before", "sha256_after", "exists_before", "exists_after",
                ):
                    self.assertEqual(first_command[field], second_command[field], (status, flag, field))
                for command in (first_command, second_command):
                    if command["exists_before"]:
                        self.assertEqual(command["inode_before"], command["inode_after"], (status, flag))
                        self.assertEqual(command["mtime_before"], command["mtime_after"], (status, flag))

    def test_public_audits_reject_malformed_embedded_hash_and_disposition(self) -> None:
        """Audit subprocesses keep malformed ledger values structured."""
        def row_with(*, program_hash: object = "0" * 64, disposition: object = "supported-positive") -> dict[str, object]:
            return {
                "id": "probe", "language": "cabol", "affected_languages": ["cabol"],
                "source_or_consumer": "consumer", "discovery_method": "fixture",
                "path": "src/probe.cabol", "old_sha256": "0" * 64, "old_bytes": 1,
                "old_git_blob": "blob", "old_blob_reference": "fixture", "owner": "controller",
                "corpus_role": "canonical-family", "disposition": disposition,
                "baseline_status": "measured", "open_dependencies": [],
                "old_public_route": "fixture", "public_invocation": "fixture",
                "purpose": "SPENDING", "abi": "Plutus V3", "behavior": "fixture",
                "replacement_path": "dist/probe.plutus", "replacement_sha256": "0" * 64,
                "replacement_evidence": [{"kind": "artifact", "reference": "fixture"}],
                "required_features": [], "required_features_basis": "fixture",
                "baseline_evidence": [{"kind": "source-review", "reference": "fixture"}],
                "review": [{"kind": "review", "reference": "fixture"}],
                "embedded_inventory_status": "reviewed",
                "embedded_inventory_reviews": {"cabol": {"status": "reviewed", "finding": "one program", "program_ids": ["program"]}},
                "embedded_programs": [{
                    "language": "cabol", "local_id": "program", "sha256": program_hash,
                    "bytes": 1, "completeness": "complete", "disposition": "supported-positive",
                    "required_features": [], "host_line_start": 1, "host_line_end": 1,
                    "review": [{"kind": "review", "reference": "fixture"}],
                    "replacement_sha256": "0" * 64,
                    "replacement_evidence": [{"kind": "artifact", "reference": "fixture"}],
                }],
            }

        cases = (
            ("valid-stage0", "--stage0-audit", "0" * 64, "supported-positive", None),
            ("valid-final", "--audit", "0" * 64, "supported-positive", None),
            ("hash-list-stage0", "--stage0-audit", [], "supported-positive", "invalid embedded program evidence"),
            ("hash-object-stage0", "--stage0-audit", {}, "supported-positive", "invalid embedded program evidence"),
            ("hash-list-final", "--audit", [], "supported-positive", "invalid embedded program evidence"),
            ("hash-object-final", "--audit", {}, "supported-positive", "invalid embedded program evidence"),
            ("disposition-list-stage0", "--stage0-audit", "0" * 64, [], "has no accepted disposition"),
            ("disposition-object-stage0", "--stage0-audit", "0" * 64, {}, "has no accepted disposition"),
            ("disposition-list-final", "--audit", "0" * 64, [], "has no accepted disposition"),
            ("disposition-object-final", "--audit", "0" * 64, {}, "has no accepted disposition"),
        )
        for label, flag, program_hash, disposition, diagnostic in cases:
            with self.subTest(case=label):
                with tempfile.TemporaryDirectory() as tmp:
                    root = Path(tmp)
                    ledger_path = root / checker.LEDGER
                    ledger_path.parent.mkdir(parents=True)
                    ledger_path.write_bytes(checker.occurrence_schema.canonical({"rows": [row_with(program_hash=program_hash, disposition=disposition)]}))
                    before = ledger_path.read_bytes()
                    inode = ledger_path.stat().st_ino
                    result = subprocess.run(
                        [sys.executable, os.fspath(CHECKER_SCRIPT), "--repo", os.fspath(root), flag],
                        capture_output=True, text=True, timeout=10,
                    )
                    self.assertIs(type(result.returncode), int)
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn("missing trusted occurrence authority catalog", result.stderr)
                    self.assertNotIn("Traceback", result.stderr)
                    self.assertEqual(ledger_path.read_bytes(), before)
                    self.assertEqual(ledger_path.stat().st_ino, inode)
                    if diagnostic is not None:
                        self.assertIn(diagnostic, result.stderr)

    def test_public_audits_reject_malformed_v1_outcome_status(self) -> None:
        """Audit routes keep malformed v1 outcome status values structured."""
        def row_with(status: object) -> dict[str, object]:
            return {
                "id": "probe",
                "reconciliation": {
                    "schema": "cabol.family.reconciliation/v1",
                    "consumers": [{"id": "consumer", "outcome": {"status": status}}],
                },
            }

        cases = (
            ("valid-stage0", "--stage0-audit", "positive", "reconciliation has no sink registry version/hash"),
            ("valid-final", "--audit", "positive", "positive v1 outcome requires trusted v2 migration"),
            ("status-list-stage0", "--stage0-audit", [], "has unknown or omitted outcome"),
            ("status-object-stage0", "--stage0-audit", {}, "has unknown or omitted outcome"),
            ("status-list-final", "--audit", [], "has unknown or omitted outcome"),
            ("status-object-final", "--audit", {}, "has unknown or omitted outcome"),
        )
        for label, flag, status, diagnostic in cases:
            with self.subTest(case=label):
                with tempfile.TemporaryDirectory() as tmp:
                    root = Path(tmp)
                    ledger_path = root / checker.LEDGER
                    ledger_path.parent.mkdir(parents=True)
                    ledger_path.write_bytes(
                        checker.occurrence_schema.canonical(
                            {"rows": [row_with(status), {"id": "later-sentinel"}]}
                        )
                    )
                    before = ledger_path.read_bytes()
                    inode = ledger_path.stat().st_ino
                    result = subprocess.run(
                        [sys.executable, os.fspath(CHECKER_SCRIPT), "--repo", os.fspath(root), flag],
                        capture_output=True,
                        text=True,
                        timeout=10,
                    )
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn("missing trusted occurrence authority catalog", result.stderr)
                    self.assertIn("later-sentinel: has no accepted disposition", result.stderr)
                    self.assertIn(diagnostic, result.stderr)
                    self.assertNotIn("Traceback", result.stderr)
                    self.assertNotIn("TypeError", result.stderr)
                    self.assertEqual(ledger_path.read_bytes(), before)
                    self.assertEqual(ledger_path.stat().st_ino, inode)

    def test_malformed_authority_occurrence_registries_are_structured_on_all_routes(self) -> None:
        auth, row = runtime_authority_fixture()
        diagnostic = "authority occurrences"
        with _public_runtime_enrollment(auth, row) as public:
            self.assert_public_validation(public(auth))
            for label, value in (
                ("null", None), ("true", True), ("integer", 1),
            ):
                candidate = copy.deepcopy(auth)
                candidate["occurrences"] = value
                refresh_digest(candidate)
                with self.subTest(registry=label):
                    results = public(candidate, include_write=True)
                    self.assertTrue(results["_ledger_unchanged"])
                    for route in PUBLIC_PATHS:
                        result = results[route]
                        if route.startswith("checker.main"):
                            self.assertIs(type(result["status"]), int, route)
                            self.assertNotEqual(result["status"], 0, route)
                            self.assertNotIn("EXCEPTION", result["stderr"])
                            self.assertNotIn("Traceback", result["stderr"])
                            self.assertIn(diagnostic, result["stderr"], route)
                        else:
                            self.assertIsInstance(result, list, route)
                            self.assertTrue(all(isinstance(error, str) for error in result), route)
                            self.assertIn(diagnostic, "\n".join(result), route)
                    derivation = results["checker.expected_document"]
                    self.assertFalse(derivation["derived"])
                    self.assertIn(diagnostic, "\n".join(derivation["errors"]))
                    self.assertEqual(derivation["replace_calls"], 0)
                    self.assertTrue(derivation["bytes_unchanged"])
                    self.assertEqual(derivation["inode_before"], derivation["inode_after"])
                    write = results["checker.main.write"]
                    self.assertIs(type(write["status"]), int)
                    self.assertNotEqual(write["status"], 0)
                    self.assertIn(diagnostic, write["stderr"])
                    self.assertNotIn("Traceback", write["stderr"])
                    self.assertEqual(write["replace_calls"], [])
                    self.assertTrue(write["bytes_unchanged"])
                    self.assertEqual(write["inode_before"], write["inode_after"])

    def test_malformed_reason_registries_are_structured_and_reason_bindings_remain(self) -> None:
        auth, row = runtime_authority_fixture()
        auth["reasons"] = [{
            "local_id": "reason-1", "text": "tool not run", "dependency_id": "execution-compile",
        }]
        used_outcome = copy.deepcopy(row["reconciliation"]["outcomes"]["occurrences"]["compile-call"])
        used_outcome["stages"][0]["expectation"] = {
            "state": "unknown", "reason_ref": "reason-1", "dependency_id": "execution-compile",
        }
        self.assertEqual(schema.validate_outcomes(used_outcome, auth, occurrence_id="compile-call"), [])
        with _public_runtime_enrollment(auth, row) as public:
            valid = public(auth, include_write=True)
            self.assert_public_validation(valid)
            self.assertEqual(valid["checker.main.write"]["status"], 0)
            empty = copy.deepcopy(auth)
            empty["reasons"] = []
            refresh_digest(empty)
            empty_results = public(empty, include_write=True)
            self.assert_public_validation(empty_results)
            self.assertEqual(empty_results["checker.main.write"]["status"], 0)
            for label, value in (
                ("null", None), ("true", True), ("integer", 1), ("object", {}),
                ("record-null", [None]), ("record-object", [{}]),
                ("duplicate-equal", [
                    {"local_id": "reason-1", "text": "tool not run", "dependency_id": "execution-compile"},
                    {"local_id": "reason-1", "text": "tool not run", "dependency_id": "execution-compile"},
                ]),
                ("duplicate-conflicting", [
                    {"local_id": "reason-1", "text": "tool not run", "dependency_id": "execution-compile"},
                    {"local_id": "reason-1", "text": "different reason", "dependency_id": "execution-compile"},
                ]),
                ("duplicate-conflicting-reversed", [
                    {"local_id": "reason-1", "text": "different reason", "dependency_id": "execution-compile"},
                    {"local_id": "reason-1", "text": "tool not run", "dependency_id": "execution-compile"},
                ]),
            ):
                candidate = copy.deepcopy(auth)
                candidate["reasons"] = value
                refresh_digest(candidate)
                with self.subTest(registry=label):
                    results = public(candidate, include_write=True)
                    self.assertTrue(results["_ledger_unchanged"])
                    for route in PUBLIC_PATHS:
                        result = results[route]
                        if route.startswith("checker.main"):
                            self.assertIs(type(result["status"]), int, route)
                            self.assertNotEqual(result["status"], 0, route)
                            self.assertNotIn("EXCEPTION", result["stderr"])
                            self.assertNotIn("Traceback", result["stderr"])
                            self.assertIn("authority reasons", result["stderr"], route)
                        else:
                            self.assertIsInstance(result, list, route)
                            self.assertTrue(all(isinstance(error, str) for error in result), route)
                            self.assertIn("authority reasons", "\n".join(result), route)
                    derivation = results["checker.expected_document"]
                    self.assertFalse(derivation["derived"])
                    self.assertIn("authority reasons", "\n".join(derivation["errors"]))
                    self.assertEqual(derivation["replace_calls"], 0)
                    self.assertTrue(derivation["bytes_unchanged"])
                    self.assertEqual(derivation["inode_before"], derivation["inode_after"])
                    write = results["checker.main.write"]
                    self.assertIs(type(write["status"]), int)
                    self.assertNotEqual(write["status"], 0)
                    self.assertIn("authority reasons", write["stderr"])
                    self.assertNotIn("Traceback", write["stderr"])
                    self.assertEqual(write["replace_calls"], [])
                    self.assertTrue(write["bytes_unchanged"])
                    self.assertEqual(write["inode_before"], write["inode_after"])

    def test_nonfinite_json_is_rejected_at_shared_public_read_boundaries(self) -> None:
        self.assertEqual(schema.loads_json('{"value": 1.25}'), {"value": 1.25})
        self.assertEqual(schema.loads_json('{"value": 1e308}'), {"value": 1e308})
        self.assertEqual(schema.loads_json('{"value": -1e308}'), {"value": -1e308})
        for constant in ("NaN", "Infinity", "-Infinity", "1e400", "-1e400"):
            with self.subTest(constant=constant):
                with self.assertRaises(json.JSONDecodeError):
                    schema.loads_json('{"value": ' + constant + '}')

        def inject(raw: bytes, constant: str) -> bytes:
            return raw.replace(b"{", b'{"nonfinite":' + constant.encode() + b',', 1)

        auth, row = runtime_authority_fixture()
        for target, diagnostic in (
            ("authority", "non-finite JSON"),
            ("catalog", "catalog is not valid JSON"),
            ("preflight", "source bytes are unavailable"),
            ("ledger", "invalid migration ledger input"),
        ):
            with self.subTest(target=target):
                with _public_runtime_enrollment(auth, row) as public:
                    clean = public(auth, include_write=True)
                    self.assert_public_validation(clean)
                    raw = {
                        "authority": base64.b64decode(clean["_raw_authority"]),
                        "catalog": base64.b64decode(clean["_raw_catalog"]),
                        "preflight": base64.b64decode(clean["_raw_preflight"]),
                        "ledger": base64.b64decode(clean["_raw_ledger"]),
                    }[target]
                    for constant in ("NaN", "Infinity", "-Infinity", "1e400", "-1e400"):
                        results = public(
                            auth,
                            raw_target=target,
                            raw_edit=lambda _raw, constant=constant, raw=raw: inject(raw, constant),
                            include_write=True,
                            subprocess_cli=target == "ledger",
                        )
                        self.assertTrue(results["_ledger_unchanged"])
                        for route in ("checker.main.stage0", "checker.main.audit", "checker.main.write"):
                            result = results[route]
                            self.assertIs(type(result["status"]), int, route)
                            self.assertNotEqual(result["status"], 0, route)
                            self.assertNotIn("EXCEPTION", result["stderr"])
                            self.assertNotIn("Traceback", result["stderr"])
                            self.assertIn(diagnostic, result["stderr"], route)
                            if route.endswith("write"):
                                self.assertEqual(result["replace_calls"], [])
                        derivation = results["checker.expected_document"]
                        if target != "ledger":
                            self.assertFalse(derivation["derived"])
                        self.assertEqual(derivation["replace_calls"], 0)
                        self.assertTrue(derivation["bytes_unchanged"])
                        self.assertEqual(derivation["inode_before"], derivation["inode_after"])
                        if target == "ledger":
                            for flag in ("--stage0-audit", "--audit", "--write"):
                                cli_result = results["checker.subprocess"][flag]
                                self.assertNotEqual(cli_result["status"], 0, flag)
                                self.assertNotIn("Traceback", cli_result["stderr"], flag)
                                self.assertIn("invalid migration ledger input", cli_result["stderr"], flag)

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, target_path = root / "input.json", root / "output.json"
            source.write_bytes(schema.canonical({"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "fixture"}))
            command = [sys.executable, os.fspath(CHECKER_SCRIPT.with_name("migrate_locked_surface_reconciliation.py")), "--input", os.fspath(source), "--output", os.fspath(target_path)]
            finite = subprocess.run(command, capture_output=True, text=True, timeout=30)
            self.assertEqual(finite.returncode, 0, finite.stderr)
            before = b"previous output"
            target_path.write_bytes(before)
            for constant in ("NaN", "Infinity", "-Infinity", "1e400", "-1e400"):
                source.write_bytes(
                    b'{"schema":"cabol.family.reconciliation/v1","value":'
                    + constant.encode()
                    + b"}"
                )
                source_inode = target_path.stat().st_ino
                rejected = subprocess.run(command, capture_output=True, text=True, timeout=30)
                self.assertNotEqual(rejected.returncode, 0)
                self.assertIn("non-finite", rejected.stderr)
                self.assertNotIn("Traceback", rejected.stderr)
                self.assertEqual(target_path.read_bytes(), before)
                self.assertEqual(target_path.stat().st_ino, source_inode)

        with _public_runtime_enrollment(auth, row) as public:
            candidate = copy.deepcopy(auth)
            receipt = candidate["evidence"][0]
            receipt_raw = base64.b64decode(receipt["data"])
            for constant in ("NaN", "Infinity", "-Infinity"):
                candidate = copy.deepcopy(auth)
                receipt = candidate["evidence"][0]
                receipt_raw = base64.b64decode(receipt["data"])
                receipt.update(content(inject(receipt_raw, constant)))
                refresh_digest(candidate)
                results = public(candidate, include_write=True)
                for route in PUBLIC_PATHS:
                    result = results[route]
                    if route.startswith("checker.main"):
                        self.assertIs(type(result["status"]), int, route)
                        self.assertNotEqual(result["status"], 0, route)
                        self.assertNotIn("EXCEPTION", result["stderr"])
                        self.assertNotIn("Traceback", result["stderr"])
                        self.assertIn("receipt bytes are not canonical JSON", result["stderr"], route)
                    else:
                        self.assertIsInstance(result, list, route)
                        self.assertTrue(all(isinstance(error, str) for error in result), route)
                        self.assertIn("receipt bytes are not canonical JSON", "\n".join(result), route)
                write = results["checker.main.write"]
                self.assertEqual(write["replace_calls"], [])
                self.assertTrue(write["bytes_unchanged"])
                self.assertEqual(write["inode_before"], write["inode_after"])

    def check_language_metadata(self, target, values):
        auth, row = runtime_authority_fixture()
        diagnostic = "languages must be a non-empty list of unique non-empty strings"
        with _public_runtime_enrollment(auth, row) as public:
            for label, languages in values:
                for state in ("absent", "existing", "whitespace-sentinel"):
                    candidate = copy.deepcopy(auth)
                    edit = None
                    if target == "authority":
                        candidate["languages"] = copy.deepcopy(languages)
                    else:
                        edit = lambda catalog, value=languages: catalog["entries"][0].update(languages=copy.deepcopy(value))
                    with self.subTest(target=target, languages=label, output=state):
                        results = public(candidate, catalog_edit=edit, include_write=True, write_state=state)
                        self.check_metadata_results(results, diagnostic, authority_invalid=target == "authority", catalog_invalid=target == "catalog")

    def test_authority_language_containers_are_structured_rejections(self) -> None:
        self.check_language_metadata("authority", [("null", None), ("true", True), ("false", False), ("integer", 1), ("float", 1.0), ("string", "cabol"), ("object", {}), ("empty-list", [])])

    def test_catalog_language_containers_are_structured_rejections(self) -> None:
        self.check_language_metadata("catalog", [("null", None), ("true", True), ("false", False), ("integer", 1), ("float", 1.0), ("string", "cabol"), ("object", {}), ("empty-list", [])])

    def test_authority_language_elements_are_structured_rejections(self) -> None:
        self.check_language_metadata("authority", [("object", [{}]), ("list", [[]]), ("null", [None]), ("true", [True]), ("false", [False]), ("integer", [1]), ("float", [1.0]), ("empty-string", [""]), ("duplicate", ["cabol", "cabol"]), ("mixed", ["cabol", {}])])

    def test_catalog_language_elements_are_structured_rejections(self) -> None:
        self.check_language_metadata("catalog", [("object", [{}]), ("list", [[]]), ("null", [None]), ("true", [True]), ("false", [False]), ("integer", [1]), ("float", [1.0]), ("empty-string", [""]), ("duplicate", ["cabol", "cabol"]), ("mixed", ["cabol", {}])])

    def test_language_metadata_valid_multiple_names_and_continuation(self) -> None:
        auth, row = runtime_authority_fixture()
        with _public_runtime_enrollment(auth, row) as public:
            for languages, catalog_languages in ((["cabol"], ["cabol"]), (["cabol", "pascard"], ["cabol", "pascard"]), (["cabol", "pascard"], ["pascard", "cabol"])):
                candidate = copy.deepcopy(auth)
                candidate["languages"] = languages
                with self.subTest(valid_languages=languages, catalog_order=catalog_languages):
                    results = public(candidate, catalog_edit=lambda catalog: catalog["entries"][0].update(languages=catalog_languages), include_write=True)
                    self.check_metadata_results(results, None)
            mismatch = public(auth, catalog_edit=lambda catalog: catalog["entries"][0].update(languages=["pascard"]), include_write=True)
            self.check_metadata_results(mismatch, "metadata languages differ")
            candidate = copy.deepcopy(auth)
            candidate["languages"] = [{}]
            candidate["sinks"][0]["resolved"] = ""
            errors = schema.validate_authority(candidate)
            self.assertTrue(all(isinstance(error, str) for error in errors))
            self.assertIn("languages must be a non-empty list of unique non-empty strings", "\n".join(errors))
            self.assertIn("lacks resolved identity/language", "\n".join(errors))
            catalog = {"schema": schema.CATALOG_SCHEMA, "entries": [{"authority_id": "one", "languages": [{}]}, {"authority_id": "one", "languages": ["cabol"]}]}
            errors = schema.validate_catalog(catalog)
            self.assertTrue(all(isinstance(error, str) for error in errors))
            self.assertIn("languages must be a non-empty list of unique non-empty strings", "\n".join(errors))
            self.assertIn("catalog authority ids are duplicate or missing", errors)
            authority_results = public(candidate, include_write=True)
            self.check_metadata_results(authority_results, "languages must be a non-empty list of unique non-empty strings", authority_invalid=True)
            for route in (*PUBLIC_PATHS, "checker._catalog_v2_requirements", "checker.audit_document", "checker.audit_document.final", "checker.main.write"):
                with self.subTest(continuation="authority", route=route):
                    self.assertIn("lacks resolved identity/language", _public_result_text(authority_results[route]))
            def bad_catalog(value):
                value["entries"][0]["languages"] = [{}]
                value["entries"].append(copy.deepcopy(value["entries"][0]))
            catalog_results = public(auth, catalog_edit=bad_catalog, include_write=True)
            self.check_metadata_results(catalog_results, "languages must be a non-empty list of unique non-empty strings", catalog_invalid=True)
            for route in ("schema.validate_catalog", "schema.load_catalog", "checker._load_catalog_authority", "checker._catalog_v2_requirements", "checker.validate_document", "checker.audit_document", "checker.audit_document.final", "checker.main.stage0", "checker.main.audit", "checker.main.write"):
                with self.subTest(continuation="catalog", route=route):
                    self.assertIn("catalog authority ids are duplicate or missing", _public_result_text(catalog_results[route]))

    def test_adjacent_catalog_metadata_shapes_return_structured_errors(self) -> None:
        auth, row = runtime_authority_fixture()
        cases = [("entries-" + label, lambda catalog, value=value: catalog.update(entries=value), "catalog has no entries") for label, value in (("null", None), ("true", True), ("integer", 1), ("object", {}))]
        cases += [(field + "-" + label, lambda catalog, field=field, value=value: catalog["entries"][0].update({field: value}), "catalog authority ids are duplicate or missing" if field == "authority_id" else "lacks " + field)
            for field in ("authority_id", "path", "sha256", "schema", "census_commit", "source_report_sha256", "required_reconciliation_schema") for label, value in (("list", []), ("object", {}))]
        with _public_runtime_enrollment(auth, row) as public:
            self.check_metadata_results(public(auth, include_write=True), None)
            for label, edit, diagnostic in cases:
                for state in ("absent", "existing"):
                    with self.subTest(metadata=label, output=state):
                        results = public(auth, catalog_edit=edit, include_write=True, write_state=state)
                        self.check_metadata_results(results, diagnostic, catalog_invalid=True)

    def test_adjacent_authority_metadata_shapes_return_structured_errors(self) -> None:
        auth, row = runtime_authority_fixture()
        with _public_runtime_enrollment(auth, row) as public:
            self.check_metadata_results(public(auth, include_write=True), None)
            for field in ("authority_id", "schema", "census_commit", "source_report_sha256"):
                for value in ([], {}):
                    for state in ("absent", "existing"):
                        def mutate(candidate, field=field, value=value):
                            candidate[field] = copy.deepcopy(value)
                        with self.subTest(metadata=field, value=value, output=state):
                            results = public(auth, after_refresh=mutate, include_write=True, write_state=state)
                            self.check_metadata_results(results, f"metadata {field} differs", allow_authority_errors=True)

    def test_constructor_graph_enrollment_executes_all_seven_routes(self) -> None:
        context, _ = qualified_constructor_graph_fixture()
        with _public_constructor_graph_enrollment(context) as public:
            results = public(context)
        self.assert_public_validation(results)
        self.assertTrue(results["_ledger_unchanged"])
        for route in ("checker.main.stage0", "checker.main.audit"):
            self.assertEqual(results[route]["stderr"], "")

    def test_oversized_json_integers_are_structured_on_public_readers(self) -> None:
        supported = "7" * 4000
        oversized = "7" * 5000
        self.assertEqual(schema.loads_json('{"value": ' + supported + '}')["value"], int(supported))
        with self.assertRaises(json.JSONDecodeError):
            schema.loads_json('{"value": ' + oversized + '}')

        def inject_integer(raw: bytes, digits: str) -> bytes:
            body = raw.rstrip()
            self.assertTrue(body.endswith(b"}"))
            return body[:-1] + b',"review_integer":' + digits.encode() + b"}\n"

        auth, row = runtime_authority_fixture()
        for target in ("ledger", "catalog", "authority"):
            with _public_runtime_enrollment(auth, row) as public:
                control = public(
                    auth, raw_target=target,
                    raw_edit=lambda raw: inject_integer(raw, supported),
                    include_write=True, subprocess_cli=True,
                )
                for flag in ("--stage0-audit", "--audit", "--write"):
                    self.assertEqual(
                        control["checker.subprocess"][flag]["status"], 0,
                        (target, flag, control["checker.subprocess"][flag]["stderr"]),
                    )
                    self.assertNotIn("Traceback", control["checker.subprocess"][flag]["stderr"])
            states = ("existing",) if target == "ledger" else ("existing", "absent")
            for state in states:
                with _public_runtime_enrollment(auth, row) as public:
                    rejected = public(
                        auth, raw_target=target,
                        raw_edit=lambda raw: inject_integer(raw, oversized),
                        include_write=True, write_state=state, subprocess_cli=True,
                    )
                    write = rejected["checker.main.write"]
                    self.assertEqual(write["status"], 1)
                    self.assertEqual(write["replace_calls"], [])
                    self.assertTrue(write["bytes_unchanged"])
                    self.assertEqual(write["sha256_before"], write["sha256_after"])
                    if state == "existing":
                        self.assertEqual(write["inode_before"], write["inode_after"])
                        self.assertEqual(write["mtime_before"], write["mtime_after"])
                    else:
                        self.assertFalse(write["exists_after"])
                    for flag in ("--stage0-audit", "--audit", "--write"):
                        result = rejected["checker.subprocess"][flag]
                        self.assertEqual(result["status"], 1)
                        self.assertNotIn("Traceback", result["stderr"])
                        self.assertNotIn("EXCEPTION", result["stderr"])

    def test_deep_json_is_structured_at_shared_public_boundaries(self) -> None:
        supported = 64
        oversized = 10_000

        def nested(depth: int) -> bytes:
            return b"[" * depth + b"0" + b"]" * depth

        decoded = schema.loads_json(nested(supported).decode())
        for _ in range(supported):
            self.assertIsInstance(decoded, list)
            self.assertEqual(len(decoded), 1)
            decoded = decoded[0]
        self.assertEqual(decoded, 0)
        with self.assertRaises(json.JSONDecodeError):
            schema.loads_json(nested(oversized).decode())

        def inject_nesting(raw: bytes, depth: int) -> bytes:
            body = raw.rstrip()
            self.assertTrue(body.endswith(b"}"))
            return body[:-1] + b',"review_nesting":' + nested(depth) + b"}\n"

        auth, row = runtime_authority_fixture()
        for target in ("ledger", "catalog", "authority", "preflight"):
            with self.subTest(target=target, depth=supported):
                with _public_runtime_enrollment(auth, row) as public:
                    control = public(
                        auth, raw_target=target,
                        raw_edit=lambda raw: inject_nesting(raw, supported),
                        include_write=True, subprocess_cli=True,
                    )
                    for flag in ("--stage0-audit", "--audit", "--write"):
                        result = control["checker.subprocess"][flag]
                        self.assertEqual(result["status"], 0, (target, flag, result["stderr"]))
                        self.assertNotIn("Traceback", result["stderr"])
                        self.assertNotIn("EXCEPTION", result["stderr"])

            states = ("existing",) if target == "ledger" else ("existing", "absent")
            for state in states:
                results = []
                for repeat in range(2):
                    with self.subTest(target=target, state=state, depth=oversized, repeat=repeat), _public_runtime_enrollment(auth, row) as public:
                        results.append(public(
                            auth, raw_target=target,
                            raw_edit=lambda raw: inject_nesting(raw, oversized),
                            include_write=True, write_state=state, subprocess_cli=True,
                        ))
                first, second = results
                for result in results:
                    self.assertTrue(result["_ledger_unchanged"])
                    write = result["checker.main.write"]
                    self.assertEqual(write["status"], 1)
                    self.assertEqual(write["replace_calls"], [])
                    self.assertTrue(write["bytes_unchanged"])
                    self.assertEqual(write["sha256_before"], write["sha256_after"])
                    if state == "existing":
                        self.assertEqual(write["inode_before"], write["inode_after"])
                        self.assertEqual(write["mtime_before"], write["mtime_after"])
                    else:
                        self.assertFalse(write["exists_after"])
                    for flag in ("--stage0-audit", "--audit", "--write"):
                        command = result["checker.subprocess"][flag]
                        self.assertEqual(command["status"], 1, (target, state, flag, command["stderr"]))
                        self.assertNotIn("Traceback", command["stderr"])
                        self.assertNotIn("EXCEPTION", command["stderr"])
                for flag in ("--stage0-audit", "--audit", "--write"):
                    first_command = first["checker.subprocess"][flag]
                    second_command = second["checker.subprocess"][flag]
                    for field in (
                        "status", "stdout", "stderr", "bytes_unchanged",
                        "sha256_before", "sha256_after", "exists_before", "exists_after",
                    ):
                        self.assertEqual(first_command[field], second_command[field], (target, state, flag, field))
                    for command in (first_command, second_command):
                        if command["exists_before"]:
                            self.assertEqual(command["inode_before"], command["inode_after"], (target, state, flag))
                            self.assertEqual(command["mtime_before"], command["mtime_after"], (target, state, flag))

    def test_json_encoder_overflow_is_structured_before_publication(self) -> None:
        def nested(depth: int) -> bytes:
            return b"[" * depth + b"0" + b"]" * depth

        def migration_input(depth: int) -> bytes:
            return (
                b'{"schema":"cabol.family.reconciliation/v1","consumers":[],"auxiliary":'
                + nested(depth)
                + b"}\n"
            )

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, output = root / "input.json", root / "output.json"
            command = [
                sys.executable,
                os.fspath(CHECKER_SCRIPT.with_name("migrate_locked_surface_reconciliation.py")),
                "--input", os.fspath(source), "--output", os.fspath(output),
            ]
            for depth in (64, 1000):
                source.write_bytes(migration_input(depth))
                converted = schema.loads_json(source.read_text(encoding="utf-8"))
                self.assertIsInstance(converted, dict)
                migrated = schema.migrate_v1_record(converted, source.read_bytes())
                self.assertIsInstance(migrated, dict)
                if depth == 64:
                    if output.exists():
                        output.unlink()
                    result = subprocess.run(command, capture_output=True, text=True, timeout=30)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertNotIn("Traceback", result.stderr)
                    self.assertTrue(output.is_file())
                else:
                    for existing in (True, False):
                        if output.exists():
                            output.unlink()
                        if existing:
                            output.write_bytes(b"previous output must survive")
                        before = output.read_bytes() if existing else None
                        before_stat = output.stat() if existing else None
                        before_sha256 = hashlib.sha256(before).hexdigest() if before is not None else None
                        result = subprocess.run(command, capture_output=True, text=True, timeout=30)
                        self.assertNotEqual(result.returncode, 0)
                        self.assertIn("migration failed:", result.stderr)
                        self.assertNotIn("Traceback", result.stderr)
                        self.assertEqual(output.read_bytes() if output.exists() else None, before)
                        self.assertEqual(
                            hashlib.sha256(output.read_bytes()).hexdigest() if output.exists() else None,
                            before_sha256,
                        )
                        if existing:
                            self.assertEqual(output.stat().st_ino, before_stat.st_ino)
                            self.assertEqual(output.stat().st_mtime_ns, before_stat.st_mtime_ns)
                        else:
                            self.assertFalse(output.exists())

        def inject_nesting(raw: bytes, depth: int) -> bytes:
            body = raw.rstrip()
            marker = b'"rows": [\n    {'
            self.assertEqual(body.count(marker), 1)
            return body.replace(
                marker,
                marker + b'\n      "encoder_nesting": ' + nested(depth) + b",",
                1,
            ) + b"\n"

        auth, row = runtime_authority_fixture()
        with _public_runtime_enrollment(auth, row) as public:
            control = public(
                auth,
                raw_target="ledger",
                raw_edit=lambda raw: inject_nesting(raw, 64),
                include_write=True,
                subprocess_cli=True,
            )
            for flag in ("--stage0-audit", "--audit", "--write"):
                result = control["checker.subprocess"][flag]
                self.assertEqual(result["status"], 0, (flag, result["stderr"]))
                self.assertNotIn("Traceback", result["stderr"])

        for repeat in range(2):
            with self.subTest(repeat=repeat), _public_runtime_enrollment(auth, row) as public:
                result = public(
                    auth,
                    raw_target="ledger",
                    raw_edit=lambda raw: inject_nesting(raw, 1000),
                    include_write=True,
                    write_state="existing",
                    subprocess_cli=True,
                )
                write = result["checker.main.write"]
                self.assertEqual(write["status"], 1)
                self.assertEqual(write["replace_calls"], [])
                self.assertTrue(write["bytes_unchanged"])
                self.assertEqual(write["sha256_before"], write["sha256_after"])
                self.assertEqual(write["inode_before"], write["inode_after"])
                self.assertEqual(write["mtime_before"], write["mtime_after"])
                self.assertIn("invalid migration ledger output:", write["stderr"])
                self.assertNotIn("Traceback", write["stderr"])
                for flag in ("--stage0-audit", "--audit"):
                    command_result = result["checker.subprocess"][flag]
                    self.assertEqual(command_result["status"], 0, (flag, command_result["stderr"]))
                    self.assertNotIn("Traceback", command_result["stderr"])
                write_command = result["checker.subprocess"]["--write"]
                self.assertEqual(write_command["status"], 1)
                self.assertIn("invalid migration ledger output:", write_command["stderr"])
                self.assertNotIn("Traceback", write_command["stderr"])

    def test_trusted_receipt_errors_prevent_derivation_and_publication(self) -> None:
        auth, row = runtime_authority_fixture()
        cases = [("valid", auth, None)]
        for member in ("subject", "actual_verdict"):
            candidate = copy.deepcopy(auth)
            receipt = candidate["evidence"][0]
            raw = base64.b64decode(receipt["data"])
            duplicate = b"{" + json.dumps(member).encode() + b':"invalid",' + raw[1:]
            self.assertNotEqual(duplicate, raw)
            self.assertEqual(json.loads(duplicate), json.loads(raw))
            receipt.update(content(duplicate))
            refresh_digest(candidate)
            cases.append(("duplicate-" + member, candidate, f"duplicate JSON object member {member!r}"))
        for label, raw, diagnostic in (
            ("invalid-json", b"{", "receipt bytes are not canonical JSON"),
            ("non-object", b"[]", "receipt payload must be an object"),
            ("wrong-payload", b"{}", "receipt payload disagrees with its outer identity"),
        ):
            candidate = copy.deepcopy(auth)
            candidate["evidence"][0].update(content(raw))
            refresh_digest(candidate)
            cases.append((label, candidate, diagnostic))
        for label, candidate, diagnostic in cases:
            for state in ("existing", "absent", "whitespace-sentinel"):
                with self.subTest(receipt=label, output=state), _public_runtime_enrollment(auth, row) as public:
                    results = public(candidate, include_write=True, write_state=state)
                    derivation, write = results["checker.expected_document"], results["checker.main.write"]
                    with self.subTest(check="derivation-no-publication"):
                        self.assertEqual(derivation["replace_calls"], 0)
                        self.assertTrue(derivation["bytes_unchanged"])
                        self.assertEqual(derivation["inode_before"], derivation["inode_after"])
                    self.assertIs(type(write["status"]), int)
                    self.assertIsInstance(derivation["errors"], list)
                    self.assertTrue(all(isinstance(error, str) for error in derivation["errors"]))
                    if diagnostic is None:
                        self.assertTrue(derivation["derived"])
                        self.assertEqual(derivation["errors"], [])
                        self.assertEqual(write["status"], 0, write["stderr"])
                        self.assertEqual(write["stderr"], "")
                        self.assertEqual(len(write["replace_calls"]), 1)
                        self.assertTrue(write["exists_after"])
                    else:
                        for route in ("checker.main.stage0", "checker.main.audit", "checker.main.write"):
                            with self.subTest(route=route):
                                self.assertIs(type(results[route]["status"]), int)
                                self.assertNotEqual(results[route]["status"], 0)
                                self.assertIn(diagnostic, results[route]["stderr"])
                                self.assertNotIn("EXCEPTION", results[route]["stderr"])
                                self.assertNotIn("Traceback", results[route]["stderr"])
                        with self.subTest(check="typed-derivation"):
                            self.assertFalse(derivation["derived"])
                            self.assertIn(diagnostic, "\n".join(derivation["errors"]))
                        with self.subTest(check="no-publication"):
                            self.assertEqual(write["replace_calls"], [])
                        with self.subTest(check="byte-preservation"):
                            self.assertTrue(write["bytes_unchanged"])
                        with self.subTest(check="inode-preservation"):
                            self.assertEqual(write["inode_after"], write["inode_before"])
                        with self.subTest(check="existence-preservation"):
                            self.assertEqual(write["exists_after"], state != "absent")

    def test_trusted_loader_errors_prevent_derivation_and_publication(self) -> None:
        auth, row = runtime_authority_fixture()
        for label, edit, required_schema, diagnostic in (
            ("authority-schema", lambda candidate: candidate.update(schema="invalid"), schema.RECONCILIATION_SCHEMA, "metadata schema differs"),
            ("authority-source-report", lambda candidate: candidate.update(source_report_sha256="e" * 64), schema.RECONCILIATION_SCHEMA, "metadata source_report_sha256 differs"),
            ("receipt-hash", lambda candidate: candidate["evidence"][0].update(sha256="0" * 64), schema.RECONCILIATION_SCHEMA, "does not match decoded content"),
            ("catalog-requirement", lambda candidate: None, "unsupported", "unsupported reconciliation schema"),
        ):
            candidate = copy.deepcopy(auth)
            edit(candidate)
            for state in ("existing", "absent", "whitespace-sentinel"):
                with self.subTest(input=label, output=state), _public_runtime_enrollment(auth, row) as public:
                    results = public(candidate, required_schema=required_schema, include_write=True, write_state=state)
                    derivation, write = results["checker.expected_document"], results["checker.main.write"]
                    with self.subTest(check="derivation-no-publication"):
                        self.assertEqual(derivation["replace_calls"], 0)
                        self.assertTrue(derivation["bytes_unchanged"])
                        self.assertEqual(derivation["inode_before"], derivation["inode_after"])
                    with self.subTest(check="typed-derivation"):
                        self.assertFalse(derivation["derived"])
                        self.assertIsInstance(derivation["errors"], list)
                        self.assertTrue(all(isinstance(error, str) for error in derivation["errors"]))
                        self.assertIn(diagnostic, "\n".join(derivation["errors"]))
                    with self.subTest(check="write-refusal"):
                        self.assertIs(type(write["status"]), int)
                        self.assertNotEqual(write["status"], 0)
                        self.assertIn(diagnostic, write["stderr"])
                        self.assertNotIn("EXCEPTION", write["stderr"])
                    with self.subTest(check="no-publication"):
                        self.assertEqual(write["replace_calls"], [])
                        self.assertTrue(write["bytes_unchanged"])
                        self.assertEqual(write["inode_before"], write["inode_after"])
                        self.assertEqual(write["exists_after"], state != "absent")

    def test_duplicate_json_receipts_return_structured_errors(self) -> None:
        auth, row = runtime_authority_fixture()
        with _public_runtime_enrollment(auth, row) as public:
            self.assert_public_validation(public(auth))
            for name in ("subject", "actual_verdict"):
                candidate = copy.deepcopy(auth)
                receipt = candidate["evidence"][0]
                raw = base64.b64decode(receipt["data"])
                duplicate = b"{" + json.dumps(name).encode() + b':"invalid",' + raw[1:]
                self.assertNotEqual(duplicate, raw)
                self.assertEqual(json.loads(duplicate), json.loads(raw))
                receipt.update(content(duplicate))
                refresh_digest(candidate)
                with self.subTest(receipt_member=name):
                    self.assert_public_validation(public(candidate), f"duplicate JSON object member {name!r}")

    def test_duplicate_json_migration_input_never_publishes(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, target = root / "input.json", root / "output.json"
            value = {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "fixture"}
            raw = schema.canonical(value)
            source.write_bytes(raw)
            command = ["python3", "-B", str(SCRIPT.with_name("migrate_locked_surface_reconciliation.py")), "--input", str(source), "--output", str(target)]
            result = subprocess.run(command, capture_output=True, text=True, timeout=30)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(json.loads(target.read_bytes()), value)
            for member in ("schema", "authority_id"):
                duplicate = b"{" + json.dumps(member).encode() + b':"invalid",' + raw[1:]
                self.assertNotEqual(duplicate, raw)
                source.write_bytes(duplicate)
                for existing in (False, True):
                    if target.exists():
                        target.unlink()
                    if existing:
                        target.write_bytes(b"previous output must survive")
                    before = target.read_bytes() if existing else None
                    with self.subTest(member=member, existing=existing):
                        result = subprocess.run(command, capture_output=True, text=True, timeout=30)
                        self.assertIs(type(result.returncode), int)
                        self.assertNotEqual(result.returncode, 0)
                        self.assertIn(f"duplicate JSON object member {member!r}", result.stderr)
                        self.assertNotIn("Traceback", result.stderr)
                        self.assertEqual(target.read_bytes() if target.exists() else None, before)

    def test_live_v2_registry_aliases_are_rejected_on_all_routes(self) -> None:
        self.check_live_v2_alias_cases("registries")

    def test_live_v2_consumers_do_not_restore_removed_fallbacks(self) -> None:
        """Presence rejection must not hide a live compatibility consumer."""
        tree = ast.parse(Path(schema.__file__).read_text())
        alternate_names = {
            "sink_registry", "evidence_registry", "reason_registry", "registry_sha256",
            "consumer_reconciliation", "resolved_callee", "producer_occurrence_id",
            "host_id", "sink_id", "product_id", "source_id", "obligations", "outcome_obligations",
        }
        bad = []
        for function in tree.body:
            if not isinstance(function, ast.FunctionDef) or function.name == "migrate_v1_record":
                continue
            if function.name == "_items" and any(argument.arg == "fallback" for argument in function.args.args):
                bad.append((function.name, "registry fallback parameter"))
            for node in ast.walk(function):
                if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id == "_items" and len(node.args) > 2:
                    bad.append((function.name, node.lineno, "registry fallback argument"))
                if isinstance(node, ast.Assign) and any(isinstance(target, ast.Name) and target.id == "key_by_kind" for target in node.targets):
                    for value in ast.walk(node.value):
                        if isinstance(value, ast.Constant) and value.value in alternate_names:
                            bad.append((function.name, value.lineno, "qualified reference fallback", value.value))
                if not isinstance(node, ast.Call) or not isinstance(node.func, ast.Attribute) or node.func.attr != "get" or not node.args:
                    continue
                field = node.args[0].value if isinstance(node.args[0], ast.Constant) else None
                if field in alternate_names:
                    bad.append((function.name, node.lineno, field))
                if field == "expectation" and isinstance(node.func.value, ast.Name) and node.func.value.id == "obligation":
                    bad.append((function.name, node.lineno, "nested trusted expectation"))
                if len(node.args) == 2 and isinstance(node.args[1], ast.Call):
                    fallback = node.args[1]
                    other = fallback.args[0].value if fallback.args and isinstance(fallback.args[0], ast.Constant) else None
                    if (field, other) in {("local_id", "id"), ("origin", "origin_host"), ("type", "result_type")}:
                        bad.append((function.name, node.lineno, (field, other)))
        self.assertEqual(bad, [])

    def test_live_v2_reference_aliases_are_rejected_on_all_routes(self) -> None:
        self.check_live_v2_alias_cases("references")

    def test_live_v2_constructor_reference_aliases_are_rejected(self) -> None:
        self.check_live_v2_alias_cases("constructor", faithful_constructor_sidecar_fixture)

    def test_live_v2_materialized_identity_aliases_are_rejected(self) -> None:
        self.check_live_v2_alias_cases("materialized")

    def test_live_v2_qualified_host_aliases_are_rejected(self) -> None:
        context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
        prepare_qualified_host_context(context)
        for value in context.values():
            refresh_digest(value)
        with _public_faithful_graph_enrollment(context, observed=False) as public:
            self.assert_public_validation(public(context), "remains unobserved",
                unaffected=tuple(route for route in PUBLIC_PATHS if route not in {"schema.audit_document.final", "checker.main.audit"}))
            for form in ("alternate-only", "equal", "conflicting", "null", "list", "object"):
                with self.subTest(form=form):
                    candidate = copy.deepcopy(context)
                    resolution = candidate["A"]["occurrences"][0]["arguments"][0]["resolution"]
                    resolution["host_id"] = resolution["host_ref"] if form in {"alternate-only", "equal"} else {"conflicting": "other", "null": None, "list": [], "object": {}}[form]
                    if form == "alternate-only":
                        resolution.pop("host_ref")
                    refresh_digest(candidate["A"])
                    self.assert_public_validation(public(candidate), "unsupported field host_id; use host_ref")

    def check_live_v2_alias_cases(self, group: str, fixture=canonical_field_fixture) -> None:
        auth, row = fixture()
        with _public_runtime_enrollment(auth, row, host_path="src/cabol.ml") as public:
            self.assert_public_validation(public(auth))
            for case_group, path, primary, alternate in LIVE_V2_ALIAS_CASES:
                if case_group != group:
                    continue
                for form in ("alternate-only", "equal", "conflicting", "null", "list", "object"):
                    with self.subTest(path=path, alternate=alternate, form=form):
                        def mutate(candidate):
                            source_content = [(registry, item["data"], item["bytes"], item["sha256"]) for registry in ("sources", "hosts") for item in candidate[registry]]
                            record = candidate
                            for key in path:
                                record = record[key]
                            record[alternate] = copy.deepcopy(record[primary]) if form in {"alternate-only", "equal"} else {
                                "conflicting": "other", "null": None, "list": [], "object": {},
                            }[form]
                            if form == "alternate-only":
                                record.pop(primary)
                            # Receipt payloads describe exactly the edited outer
                            # facts. Source and host bytes stay unchanged.
                            for receipt in candidate.get("evidence", []):
                                if receipt.get("kind") == "receipt":
                                    payload = {key: value for key, value in receipt.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}}
                                    receipt.update(content(schema.canonical(payload)))
                            refresh_digest(candidate)
                            if path == () and primary == "semantic_registry_sha256":
                                if form in {"alternate-only", "equal"}:
                                    candidate[alternate] = candidate[primary]
                                if form == "alternate-only":
                                    candidate.pop(primary)
                            self.assertEqual(source_content, [(registry, item["data"], item["bytes"], item["sha256"]) for registry in ("sources", "hosts") for item in candidate[registry]])
                        results = public(auth, after_refresh=mutate)
                        self.assert_public_validation(results, f"unsupported field {alternate}; use {primary}")

    def test_live_v2_obligations_use_only_local_flat_layout(self) -> None:
        auth, row = canonical_field_fixture()
        with _public_runtime_enrollment(auth, row, host_path="src/cabol.ml") as public:
            self.assert_public_validation(public(auth))
            for layout in ("outcome_obligations", "predicate_ref", "guard_ref"):
                for form in ("alternate-only", "equal", "conflicting", "null", "list", "object"):
                    with self.subTest(layout=layout, form=form):
                        def mutate(candidate):
                            if layout == "outcome_obligations":
                                candidate[layout] = copy.deepcopy([stage for occurrence in candidate["occurrences"] for stage in occurrence["stages"]])
                                if form == "alternate-only":
                                    for occurrence in candidate["occurrences"]:
                                        occurrence.pop("stages")
                                if form not in {"alternate-only", "equal"}:
                                    candidate[layout] = {"conflicting": [{"id": "foreign"}], "null": None, "list": [], "object": {}}[form]
                            else:
                                stage = candidate["occurrences"][1]["stages"][0]
                                stage["expectation"] = {layout: copy.deepcopy(stage[layout])}
                                if form == "alternate-only":
                                    stage.pop(layout)
                                elif form == "conflicting":
                                    stage["expectation"][layout] = "other"
                                elif form not in {"alternate-only", "equal"}:
                                    stage["expectation"] = {"null": None, "list": [], "object": {}}[form]
                            refresh_digest(candidate)
                        self.assert_public_validation(public(auth, after_refresh=mutate),
                            "unsupported field outcome_obligations; use occurrence stages" if layout == "outcome_obligations" else
                            "unsupported field expectation; use flat predicate_ref/guard_ref")

    def test_live_v2_row_aliases_and_later_diagnostics(self) -> None:
        auth, row = canonical_field_fixture()
        for form in ("canonical", "alternate-only", "equal", "conflicting", "null", "list", "object"):
            with self.subTest(form=form):
                candidate_row = copy.deepcopy(row)
                if form != "canonical":
                    candidate_row["consumer_reconciliation"] = copy.deepcopy(candidate_row["reconciliation"]) if form in {"alternate-only", "equal"} else {
                        "conflicting": {}, "null": None, "list": [], "object": {},
                    }[form]
                    if form == "alternate-only":
                        candidate_row.pop("reconciliation")
                with _public_runtime_enrollment(auth, candidate_row, host_path="src/cabol.ml") as public:
                    self.assert_public_validation(public(auth),
                        None if form == "canonical" else "unsupported field consumer_reconciliation; use reconciliation",
                        unaffected=("schema.validate_authority", "checker._load_catalog_authority"))
        candidate_row = copy.deepcopy(row)
        candidate_row["consumer_reconciliation"] = copy.deepcopy(row["reconciliation"])
        candidate = copy.deepcopy(auth)
        candidate["evidence"][1]["runtime_vector"]["result"]["type"] = "Wrong.Result"
        refresh_runtime_receipt(candidate)
        refresh_digest(candidate)
        with _public_runtime_enrollment(candidate, candidate_row, host_path="src/cabol.ml") as public:
            results = public(candidate)
        self.assert_public_validation(results, "unsupported field consumer_reconciliation; use reconciliation",
            unaffected=("schema.validate_authority", "checker._load_catalog_authority"))
        for route in PUBLIC_PATHS[2:]:
            with self.subTest(row_continuation=route):
                self.assertIn("runtime result identity is not trusted", _public_result_text(results[route]))
        for path, primary, alternate in (
            ((), "sinks", "sink_registry"), (("products", 0), "type", "result_type"),
            (("occurrences", 0), "host_ref", "host_id"),
        ):
            with self.subTest(continuation=alternate):
                def mutate(candidate):
                    record = candidate
                    for key in path:
                        record = record[key]
                    record[alternate] = None
                    candidate["evidence"][1]["runtime_vector"]["result"]["type"] = "Wrong.Result"
                    refresh_runtime_receipt(candidate)
                    refresh_digest(candidate)
                with _public_runtime_enrollment(auth, row, host_path="src/cabol.ml") as public:
                    results = public(auth, after_refresh=mutate)
                self.assert_public_validation(results, f"unsupported field {alternate}; use {primary}")
                for route in PUBLIC_PATHS[2:]:
                    with self.subTest(route=route):
                        self.assertIn("runtime result identity is not trusted", _public_result_text(results[route]))

    def test_arguments_spelling_is_canonical_on_all_routes(self) -> None:
        cycle, _ = namespaced_ordinary_cycle_fixture()
        dag = faithful_dag_variant(cycle, multi_output=False)
        unsupported = "uses unsupported argument inventory spelling argument_roles; use arguments"
        for graph, base in (("cycle", cycle), ("dag", dag)):
            with _public_faithful_graph_enrollment(base, observed=False) as public:
                for spelling in ("canonical", "alternate-only", "equal-duplicate", "null", "list", "object"):
                    with self.subTest(graph=graph, spelling=spelling):
                        candidate = copy.deepcopy(base)
                        for value in candidate.values():
                            for occurrence in value["occurrences"]:
                                if spelling == "alternate-only":
                                    occurrence["argument_roles"] = occurrence.pop("arguments")
                                elif spelling == "equal-duplicate":
                                    occurrence["argument_roles"] = copy.deepcopy(occurrence["arguments"])
                                elif spelling != "canonical":
                                    occurrence["argument_roles"] = {"null": None, "list": [], "object": {}}[spelling]
                            refresh_digest(value)
                        results = public(candidate)
                        if spelling != "canonical":
                            self.assert_public_validation(results, unsupported)
                        elif graph == "cycle":
                            self.assert_public_validation(results, "namespaced product provenance contains a cycle")
                        else:
                            self.assert_public_validation(
                                results, "outcomes stage compile remains unobserved",
                                unaffected=tuple(route for route in PUBLIC_PATHS if route not in {"schema.audit_document.final", "checker.main.audit"}),
                            )
        with _public_faithful_graph_enrollment(dag) as public:
            self.assert_public_validation(public(dag))

    def test_runtime_vector_indexes_are_exact_integers_on_all_routes(self) -> None:
        auth, row = runtime_authority_fixture()
        diagnostic = "outcomes stage runtime runtime argument vector is not trusted"
        with _public_runtime_enrollment(auth, row, host_path="src/cabol.ml") as public:
            for position in (0, 1):
                for label, index in (
                    ("integer", position), ("boolean", bool(position)), ("float", float(position)),
                    ("null", None), ("missing", None), ("list", []), ("object", {}),
                    ("negative", -1), ("out-of-bounds", 2), ("duplicate", 1 - position),
                    ("null-record", None), ("list-record", []),
                ):
                    with self.subTest(position=position, index=label):
                        candidate = copy.deepcopy(auth)
                        arguments = candidate["evidence"][1]["runtime_vector"]["arguments"]
                        if label.endswith("-record"):
                            arguments[position] = index
                        elif label == "missing":
                            arguments[position].pop("index")
                        else:
                            arguments[position]["index"] = index
                        refresh_runtime_receipt(candidate)
                        refresh_digest(candidate)
                        self.assert_public_validation(
                            public(candidate), None if label == "integer" else diagnostic,
                            unaffected=("schema.validate_authority", "checker._load_catalog_authority"),
                        )
                        errors = schema.validate_outcomes(
                            row["reconciliation"]["outcomes"]["occurrences"]["runtime-call"],
                            candidate, occurrence_id="runtime-call", final=True,
                            row_disposition="supported-positive",
                        )
                        self.assertIsInstance(errors, list)
                        self.assertTrue(all(isinstance(error, str) for error in errors))
                        if label == "integer":
                            self.assertEqual(errors, [])
                        else:
                            self.assertIn(diagnostic, errors)

    def test_receipt_payload_identity_preserves_json_scalar_types(self) -> None:
        diagnostic = "authority evidence runtime-receipt receipt payload disagrees with its outer identity"
        for position, values in enumerate(((False, 0.0, 7), (True, 1.0, 8))):
            for value in values:
                with self.subTest(position=position, value=value):
                    trusted_auth, row = runtime_authority_fixture()
                    auth = copy.deepcopy(trusted_auth)
                    receipt = auth["evidence"][1]
                    payload = schema.loads_json(
                        base64.b64decode(receipt["data"], validate=True).decode("utf-8")
                    )
                    payload["runtime_vector"]["arguments"][position]["index"] = value
                    receipt.update(content(schema.canonical(payload)))
                    refresh_digest(auth)
                    for state in ("existing", "absent"):
                        with self.subTest(output=state), _public_runtime_enrollment(trusted_auth, row) as public:
                            results = public(auth, include_write=True, write_state=state, subprocess_cli=True)
                        self.assert_public_validation(results, diagnostic)
                        standalone = schema.validate_outcomes(
                            row["reconciliation"]["outcomes"]["occurrences"]["runtime-call"], auth,
                            occurrence_id="runtime-call", final=True,
                            row_disposition="supported-positive",
                        )
                        self.assertIsInstance(standalone, list)
                        self.assertIn(diagnostic, standalone)
                        for route in (
                            "checker._catalog_v2_requirements", "checker.audit_document",
                            "checker.audit_document.final", "checker.expected_document",
                        ):
                            value_result = results[route]
                            errors = value_result["errors"] if route == "checker.expected_document" else value_result
                            self.assertIsInstance(errors, list, route)
                            self.assertIn(diagnostic, errors, route)
                        for flag in ("--stage0-audit", "--audit", "--write"):
                            command = results["checker.subprocess"][flag]
                            self.assertEqual(command["status"], 1, flag)
                            self.assertIn(diagnostic, command["stderr"], flag)
                            self.assertNotIn("Traceback", command["stderr"], flag)
                            self.assertTrue(command["bytes_unchanged"], flag)
                            self.assertEqual(command["sha256_before"], command["sha256_after"], flag)
                            if state == "existing":
                                self.assertEqual(command["inode_before"], command["inode_after"], flag)
                                self.assertEqual(command["mtime_before"], command["mtime_after"], flag)
                            else:
                                self.assertFalse(command["exists_after"], flag)
                        write = results["checker.main.write"]
                        self.assertEqual(write["status"], 1)
                        self.assertIn(diagnostic, write["stderr"])
                        self.assertEqual(write["replace_calls"], [])
                        self.assertTrue(write["bytes_unchanged"])
                        self.assertEqual(write["sha256_before"], write["sha256_after"])
                        if state == "existing":
                            self.assertEqual(write["inode_before"], write["inode_after"])
                            self.assertEqual(write["mtime_before"], write["mtime_after"])
                        else:
                            self.assertFalse(write["exists_after"])

            auth, row = runtime_authority_fixture()
        for state in ("existing", "absent"):
            with self.subTest(valid="integer", output=state), _public_runtime_enrollment(auth, row) as public:
                results = public(auth, include_write=True, write_state=state, subprocess_cli=state == "existing")
            standalone = schema.validate_outcomes(
                row["reconciliation"]["outcomes"]["occurrences"]["runtime-call"], auth,
                occurrence_id="runtime-call", final=True,
                row_disposition="supported-positive",
            )
            self.assertEqual(standalone, [])
            self.assertEqual(results["checker._catalog_v2_requirements"], [])
            self.assertEqual(results["checker.audit_document"], [])
            self.assertEqual(results["checker.audit_document.final"], [])
            self.assertTrue(results["checker.expected_document"]["derived"])
            if state == "existing":
                for flag in ("--stage0-audit", "--audit", "--write"):
                    command = results["checker.subprocess"][flag]
                    self.assertEqual(command["status"], 0, flag)
                    self.assertNotIn("Traceback", command["stderr"], flag)
            for route in PUBLIC_PATHS:
                route_result = results[route]
                if route.startswith("checker.main"):
                    self.assertEqual(route_result["status"], 0, route)
                    self.assertEqual(route_result["stderr"], "", route)
                else:
                    self.assertEqual(route_result, [], route)
            self.assertEqual(results["checker.main.write"]["status"], 0)

    def test_conflicting_root_authority_uses_typed_identity(self) -> None:
        enrolled = authority()
        root = copy.deepcopy(enrolled)
        enrolled["review_extension"] = 0
        root["review_extension"] = False
        refresh_digest(enrolled)
        refresh_digest(root)
        self.assertFalse(schema._typed_equal(root, enrolled))
        errors = schema.validate_authority(root, trusted_authorities={"cabol-main": enrolled})
        self.assertIn("trusted authority context has conflicting root authority cabol-main", errors)

    def test_dependent_closure_subjects_return_structured_errors_on_all_routes(self) -> None:
        for label, subject in (
            ("valid", "call-1"), ("null", None), ("integer", 1),
            ("unknown-string", "absent"), ("empty-string", ""),
            ("list", []), ("object", {}), ("list-later", []), ("object-later", {}),
        ):
            with self.subTest(subject=label):
                auth = authority()
                value = outcomes(observed_compile=True)
                for occurrence in auth["occurrences"]:
                    occurrence["row_id"] = "cabol:src/cabol.ml"
                for dependency in auth["dependencies"]:
                    dependency["row_id"] = "cabol:src/cabol.ml"
                for stage in value["stages"]:
                    stage["subject"] = "call-1"
                    stage["observation"] = {"state": "observed", "actual_verdict": "success", "evidence_refs": ["receipt-" + stage["id"]]}
                closures = [
                    {**{key: dependency[key] for key in ("row_id", "subject", "stage_id", "phase")},
                     "dependency_id": dependency["local_id"], "closure": "closed", "domain": "source-language",
                     "evidence_refs": ["receipt-" + dependency["stage_id"]]}
                    for dependency in auth["dependencies"]
                ]
                if label.endswith("-later"):
                    closures[1]["domain"] = "artifact"
                row = {
                    "id": "cabol:src/cabol.ml", "path": "src/cabol.ml",
                    "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": auth["hosts"][0]["bytes"],
                    "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": auth["authority_id"],
                                       "occurrences": ["call-1"], "outcomes": value, "dependency_closures": closures},
                }
                refresh_digest(auth)
                candidate = copy.deepcopy(auth)
                candidate["dependencies"][0]["subject"] = subject
                candidate_value = copy.deepcopy(value)
                candidate_value["stages"][0]["subject"] = subject
                candidate_closures = copy.deepcopy(closures)
                candidate_closures[0]["subject"] = subject
                if label.endswith("-later"):
                    candidate_closures[1]["domain"] = "artifact"

                def mutate_row(document: dict[str, object]) -> None:
                    candidate_row = next(item for item in document["rows"] if item["id"] == row["id"])
                    reconciliation = candidate_row["reconciliation"]
                    reconciliation["outcomes"] = candidate_value
                    reconciliation["dependency_closures"] = candidate_closures

                with _public_runtime_enrollment(auth, row, host_path="src/cabol.ml") as public:
                    results = public(candidate, row_edit=mutate_row)
                diagnostic = None if label == "valid" else (
                    "dependency execution-parse names an unknown subject" if label == "unknown-string" else
                    "dependency execution-parse has an empty or malformed binding"
                )
                self.assert_public_validation(results, diagnostic)
                if label.endswith("-later"):
                    for route in PUBLIC_PATHS[2:]:
                        with self.subTest(route=route):
                            self.assertIn("dependency closure execution-compile changes domain", _public_result_text(results[route]))

    def test_products_registry_spelling_is_canonical_on_all_routes(self) -> None:
        cycle, _ = namespaced_ordinary_cycle_fixture()
        dag = faithful_dag_variant(cycle, multi_output=False)
        with _public_faithful_graph_enrollment(cycle) as public:
            for label, context, diagnostic in (
                ("cycle", cycle, "namespaced product provenance contains a cycle"),
                ("dag", dag, None),
            ):
                with self.subTest(graph=label, spelling="products"):
                    self.assert_public_validation(public(context), diagnostic)
                alternate = copy.deepcopy(context)
                for value in alternate.values():
                    value["typed_products"] = value.pop("products")
                    refresh_digest(value)
                with self.subTest(graph=label, spelling="typed_products"):
                    self.assert_public_validation(
                        public(alternate), "authority uses unsupported product registry spelling typed_products; use products",
                    )

    def test_product_and_sidecar_shapes_return_structured_errors_on_all_routes(self) -> None:
        auth, row = runtime_authority_fixture()
        with _public_runtime_enrollment(auth, row, host_path="src/cabol.ml") as public:
            self.assert_public_validation(public(auth))
            for bad in (True, 1):
                candidate = copy.deepcopy(auth)
                candidate["products"] = bad
                refresh_digest(candidate)
                with self.subTest(registry="products", shape=bad):
                    self.assert_public_validation(public(candidate), "authority products must be a list")
            for bad in (None, True, False, 1, [], {}, "", "absent"):
                candidate = copy.deepcopy(auth)
                candidate["typed_products"] = bad
                refresh_digest(candidate)
                with self.subTest(registry="typed_products", shape=bad):
                    self.assert_public_validation(public(candidate), "authority uses unsupported product registry spelling typed_products; use products")

        auth, row = virtual_sidecar_authority_fixture()
        with _public_runtime_enrollment(auth, row, host_path="src/cabol.ml") as public:
            self.assert_public_validation(public(auth))
            for registry, index, field in (
                ("derivation_proofs", 0, "origin_host"), ("derivation_proofs", 0, "output_host"),
                ("producers", 1, "host_ref"), ("producers", 1, "output_host"),
            ):
                for bad in ([], {}):
                    candidate = copy.deepcopy(auth)
                    candidate[registry][index][field] = bad
                    refresh_digest(candidate)
                    with self.subTest(registry=registry, field=field, shape=bad):
                        self.assert_public_validation(public(candidate), "derivation proof proof-1 has malformed host identifiers")
            for field, diagnostic in (
                ("input_sha256", "derivation proof proof-1 changes origin bytes"),
                ("output_sha256", "derivation proof proof-1 changes output bytes"),
            ):
                candidate = copy.deepcopy(auth)
                candidate["derivation_proofs"][0][field] = "0" * 64
                refresh_digest(candidate)
                with self.subTest(sidecar_hash=field):
                    self.assert_public_validation(public(candidate), diagnostic)

    def test_product_and_sidecar_shapes_keep_later_diagnostics(self) -> None:
        shapes = (None, True, False, 1, [], {}, "", "absent")
        for label, auth in (
            ("basic", authority()), ("runtime", runtime_authority_fixture()[0]),
            ("sidecar", virtual_sidecar_authority_fixture()[0]),
        ):
            self.assertEqual(schema.validate_authority(auth), [])
            for registry in ("products", "typed_products"):
                for bad in shapes:
                    candidate = copy.deepcopy(auth)
                    candidate[registry] = bad
                    candidate["sinks"][-1]["resolved"] = ""
                    refresh_digest(candidate)
                    with self.subTest(fixture=label, registry=registry, shape=bad):
                        errors = schema.validate_authority(candidate)
                        self.assertIsInstance(errors, list)
                        self.assertTrue(all(isinstance(error, str) for error in errors))
                        self.assertIn(f"sink {candidate['sinks'][-1]['local_id']} lacks resolved identity/language", errors)
                        if registry == "typed_products":
                            self.assertIn("authority uses unsupported product registry spelling typed_products; use products", errors)
                        elif not isinstance(bad, list):
                            self.assertIn("authority products must be a list", errors)
        auth, _ = virtual_sidecar_authority_fixture()
        for registry, index, field in (
            ("derivation_proofs", 0, "origin_host"), ("derivation_proofs", 0, "output_host"),
            ("producers", 1, "host_ref"), ("producers", 1, "output_host"),
        ):
            for bad in shapes:
                candidate = copy.deepcopy(auth)
                candidate[registry][index][field] = bad
                candidate["sinks"][-1]["resolved"] = ""
                refresh_digest(candidate)
                with self.subTest(registry=registry, field=field, shape=bad):
                    errors = schema.validate_authority(candidate)
                    self.assertIsInstance(errors, list)
                    self.assertTrue(all(isinstance(error, str) for error in errors))
                    self.assertIn(f"sink {candidate['sinks'][-1]['local_id']} lacks resolved identity/language", errors)
                    if not isinstance(bad, str) or not bad:
                        self.assertIn("derivation proof proof-1 has malformed host identifiers", errors)

    def test_catalog_reconciliation_shapes_return_structured_errors(self) -> None:
        auth, row = runtime_authority_fixture()
        with _public_runtime_enrollment(auth, row, host_path="src/cabol.ml") as public:
            self.assert_public_validation(public(auth))
            for bad in ([], {}):
                with self.subTest(catalog_schema=bad):
                    self.assert_public_validation(
                        public(auth, required_schema=bad),
                        "catalog cabol-main has an unsupported reconciliation schema",
                        unaffected=("schema.validate_authority", "schema.audit_document", "schema.audit_document.final"),
                    )
        entry = {
            "authority_id": "cabol-main", "schema": schema.AUTHORITY_SCHEMA, "path": "authority.json",
            "sha256": "a" * 64, "census_commit": "fixture", "source_report_sha256": "f" * 64,
            "review_reference": "fixture-review", "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
            "languages": ["cabol"],
        }
        self.assertEqual(schema.validate_catalog({"schema": schema.CATALOG_SCHEMA, "entries": [entry]}), [])
        for bad in (None, True, False, 1, [], {}, "", "absent"):
            candidate = copy.deepcopy(entry)
            candidate["required_reconciliation_schema"] = bad
            with self.subTest(catalog_shape=bad):
                errors = schema.validate_catalog({"schema": schema.CATALOG_SCHEMA, "entries": [candidate, None]})
                self.assertIsInstance(errors, list)
                self.assertTrue(all(isinstance(error, str) for error in errors))
                self.assertIn("catalog cabol-main has an unsupported reconciliation schema", errors)
                self.assertIn("catalog entry is malformed", errors)

    def test_empty_content_is_exact_and_distinct_from_missing(self) -> None:
        self.assertEqual(schema.validate_content(content(b""), "empty"), [])
        self.assertTrue(schema.validate_content({"bytes": 0, "sha256": EMPTY_SHA256}, "missing"))
        self.assertTrue(schema.validate_content({**content(b""), "bytes": 1}, "wrong-length"))

    def test_v2_outcomes_separate_expectation_from_unobserved_observation(self) -> None:
        errors = schema.validate_outcomes(outcomes(), authority())
        self.assertEqual(errors, [])
        bad = outcomes()
        bad["stages"][0]["observation"]["actual_verdict"] = "success"
        self.assertTrue(schema.validate_outcomes(bad, authority()))

    def test_unknown_expectation_requires_owned_obligation_and_forbids_verdict(self) -> None:
        value = outcomes()
        value["stages"][0]["expectation"] = {"state": "unknown", "reason_ref": "reason-1", "dependency_id": "execution-parse"}
        self.assertEqual(schema.validate_outcomes(value, authority()), [])
        value["stages"][0]["expectation"]["verdict"] = "success"
        self.assertTrue(schema.validate_outcomes(value, authority()))
        value = outcomes()
        value["stages"][0]["expectation"] = {"state": "unknown", "reason_ref": "foreign-reason", "dependency_id": "execution-parse"}
        self.assertTrue(schema.validate_outcomes(value, authority()))
        value["stages"][0]["expectation"] = {"state": "unknown", "reason_ref": "reason-1", "dependency_id": "execution-compile"}
        self.assertTrue(schema.validate_outcomes(value, authority()))

    def test_required_stages_and_subjects_are_authority_bound(self) -> None:
        value = outcomes()
        del value["stages"][1]
        self.assertTrue(schema.validate_outcomes(value, authority()))

    def test_expression_and_argument_spans_are_required_and_nonzero(self) -> None:
        auth = authority()
        self.assertEqual(schema.validate_authority(auth), [])
        del auth["occurrences"][0]["expression_span"]
        refresh_digest(auth)
        self.assertTrue(schema.validate_authority(auth))
        auth = authority()
        auth["occurrences"][0]["arguments"][0]["span"]["byte_end"] = 4
        refresh_digest(auth)
        self.assertTrue(schema.validate_authority(auth))
        value = outcomes()
        value["stages"][0]["subject"] = "foreign-call"
        self.assertTrue(schema.validate_outcomes(value, authority()))

    def test_guard_semantics_and_binding_are_trusted(self) -> None:
        auth = authority()
        guard = {"local_id": "guard-parse", "subject": "call-1", "phase": "parse", "domain": "source-language", "operator": "or", "clauses": [{"kind": "diagnostic-present"}, {"kind": "artifacts-absent"}]}
        auth["guards"] = [guard]
        auth["occurrences"][0]["stages"][0]["guard_ref"] = "guard-parse"
        value = outcomes()
        value["stages"][0]["expectation"]["guard_ref"] = "guard-parse"
        refresh_digest(auth)
        self.assertEqual(schema.validate_authority(auth), [])

        self.assertEqual(schema.validate_outcomes(value, auth), [])
        value["stages"][0]["expectation"]["guard_ref"] = "foreign-guard"
        self.assertTrue(schema.validate_outcomes(value, auth))

    def test_observed_evidence_must_resolve_to_trusted_bytes_and_identity(self) -> None:
        value = outcomes(observed_compile=True)
        for stage in value["stages"]:
            stage["subject"] = "call-1"
        self.assertEqual(schema.validate_outcomes(value, authority()), [])
        value["stages"][1]["observation"]["evidence_refs"] = ["fabricated"]
        self.assertTrue(schema.validate_outcomes(value, authority()))
        auth = authority()
        auth["evidence"][1]["tool"] = "wrong-tool"
        refresh_digest(auth)
        self.assertTrue(schema.validate_outcomes(outcomes(observed_compile=True), auth))

    def test_recomputed_receipt_mutation_still_disagrees_with_observation(self) -> None:
        auth = authority()
        value = outcomes(observed_compile=True)
        value["stages"][0]["observation"] = {"state": "observed", "actual_verdict": "success", "evidence_refs": ["receipt-parse"]}
        auth["evidence"][0]["actual_verdict"] = "refusal"
        refresh_digest(auth)
        self.assertTrue(schema.validate_outcomes(value, auth))

    def test_recomputed_registry_digest_cannot_forge_source_links(self) -> None:
        auth = authority()
        auth["sources"][0].update(content(b"forged-source"))
        refresh_digest(auth)
        self.assertTrue(schema.validate_authority(auth))

    def test_product_projections_and_cycles_are_checked(self) -> None:
        auth = authority()
        auth["products"] = [
            {"local_id": "p1", "type": "Plan", "producer": "call-1", "dependencies": ["p2"]},
            {"local_id": "p2", "type": "Plan", "producer": "call-2", "dependencies": ["p1"]},
        ]
        self.assertTrue(schema.validate_authority(auth))
        auth["projections"] = [{"local_id": "plan-field", "producer": "call-1", "container": "Plan", "source_type": "Plan", "field": "field", "type": "Int", "source_ref": "source-1", "source_sha256": auth["sources"][0]["sha256"]}]
        auth["products"] = [{"local_id": "p1", "type": "Int", "producer": "call-1", "projection": {"projection_ref": "plan-field", "field": "field", "source_type": "Plan", "type": "Int", "container": "Plan"}}]
        refresh_digest(auth)
        self.assertEqual(schema.validate_authority(auth), [])

        auth["products"][0]["projection"]["field"] = "other"
        refresh_digest(auth)
        self.assertTrue(schema.validate_authority(auth))
        auth["products"][0]["projection"]["field"] = "field"
        auth["products"][0]["projection"]["projection_ref"] = "foreign"
        refresh_digest(auth)
        self.assertTrue(schema.validate_authority(auth))

    def test_graph_traversal_is_iterative_and_qualified_ids_are_structural(self) -> None:
        def chain(length: int) -> dict[str, set[str]]:
            return {
                f"node-{index}": {f"node-{index + 1}"}
                for index in range(length)
            } | {f"node-{length}": set()}

        for length in (64, 1100):
            errors: list[str] = []
            schema._check_cycles(chain(length), errors, "host origin graph")
            self.assertEqual(errors, [])

        cycle_errors: list[str] = []
        schema._check_cycles({"a": {"b"}, "b": {"a"}}, cycle_errors, "host origin graph")
        self.assertEqual(cycle_errors, ["host origin graph contains a cycle"])
        unknown_errors: list[str] = []
        schema._check_cycles({"a": {"missing"}}, unknown_errors, "host origin graph")
        self.assertEqual(unknown_errors, ["host origin graph names unknown dependency missing"])

        first_authority = "A"
        second_authority = "A\x00product\x00x"
        first_product = "x\x00product\x00B"
        authorities = {
            first_authority: {
                "authority_id": first_authority,
                "products": [{"local_id": first_product, "type": "Plan", "producer": "call"}],
                "occurrences": [{
                    "local_id": "call",
                    "arguments": [{"resolution": {
                        "kind": "product", "product_ref": "B",
                        "authority_id": second_authority,
                    }}],
                }],
            },
            second_authority: {
                "authority_id": second_authority,
                "products": [{"local_id": "B", "type": "Plan"}],
                "occurrences": [],
            },
        }
        records = schema._context_records(authorities)
        graph_errors: list[str] = []
        schema._validate_context_graph(authorities, records, graph_errors)
        self.assertEqual(graph_errors, [])
        self.assertEqual(
            set(records), {
                (first_authority, "product", first_product),
                (second_authority, "product", "B"),
                (first_authority, "occurrence", "call"),
            },
        )

        auth, row = runtime_authority_fixture()
        physical = auth["hosts"][0]
        raw = base64.b64decode(physical["data"], validate=True)
        previous = physical["local_id"]
        for index in range(1100):
            local_id = f"virtual-chain-{index:04d}"
            auth["hosts"].append({
                "local_id": local_id,
                "kind": "virtual",
                **content(raw),
                "origin": previous,
                "derivation": {
                    "op": "copy", "host_ref": previous,
                    "input_sha256": physical["sha256"],
                },
            })
            previous = local_id
        refresh_digest(auth)
        with _public_runtime_enrollment(auth, row, host_path="src/cabol.ml") as public:
            results = public(auth, include_write=True, subprocess_cli=True)
        for route in ("checker.main.stage0", "checker.main.audit", "checker.main.write"):
            self.assertEqual(results[route]["status"], 0, route)
            self.assertNotIn("Traceback", results[route]["stderr"], route)
        for flag in ("--stage0-audit", "--audit", "--write"):
            command = results["checker.subprocess"][flag]
            self.assertEqual(command["status"], 0, (flag, command["stderr"]))
            self.assertNotIn("Traceback", command["stderr"], flag)

    def test_graph_matrix_keeps_long_dags_unknown_tails_and_delimiter_cycles(self) -> None:
        """Keep graph depth, missing tails, and structural identity distinct."""
        long_graph: dict[tuple[str, str, str], set[tuple[str, str, str]]] = {}
        for index in range(1100):
            node = ("authority", "product", f"plan-{index:04d}")
            long_graph[node] = {
                ("authority", "product", f"plan-{index + 1:04d}")
            }
        long_graph[("authority", "product", "plan-1100")] = set()
        long_errors: list[str] = []
        schema._check_cycles(long_graph, long_errors, "namespaced product provenance")
        self.assertEqual(long_errors, [])

        unknown_errors: list[str] = []
        schema._check_cycles(
            {
                ("authority", "product", "plan"): {
                    ("authority", "product", "unknown-tail")
                }
            },
            unknown_errors,
            "namespaced product provenance",
        )
        self.assertEqual(
            unknown_errors,
            ["namespaced product provenance names unknown dependency ('authority', 'product', 'unknown-tail')"],
        )

        def qualified_graph(*, cycle: bool) -> dict[str, dict[str, object]]:
            first_authority = "A"
            second_authority = "A\x00product\x00x"
            first_product = "x\x00product\x00B"
            first_occurrence = {
                "local_id": "call-a",
                "arguments": [{"resolution": {
                    "kind": "product", "product_ref": "B",
                    "authority_id": second_authority,
                }}],
            }
            second_occurrence = {
                "local_id": "call-b",
                "arguments": [{"resolution": {
                    "kind": "product", "product_ref": first_product,
                    "authority_id": first_authority,
                }}],
            }
            return {
                first_authority: {
                    "authority_id": first_authority,
                    "products": [{"local_id": first_product, "type": "Plan", "producer": "call-a"}],
                    "occurrences": [first_occurrence],
                },
                second_authority: {
                    "authority_id": second_authority,
                    "products": [{"local_id": "B", "type": "Plan", "producer": "call-b" if cycle else None}],
                    "occurrences": [second_occurrence] if cycle else [],
                },
            }

        distinct_errors: list[str] = []
        distinct = qualified_graph(cycle=False)
        schema._validate_context_graph(distinct, schema._context_records(distinct), distinct_errors)
        self.assertEqual(distinct_errors, [])

        cycle_errors: list[str] = []
        cycle = qualified_graph(cycle=True)
        schema._validate_context_graph(cycle, schema._context_records(cycle), cycle_errors)
        self.assertEqual(cycle_errors, ["namespaced product provenance contains a cycle"])

    def test_enrolled_long_product_and_descendant_first_host_dags(self) -> None:
        def assert_valid(results: dict[str, object]) -> None:
            self.assertTrue(results["checker.expected_document"]["derived"])
            for route in PUBLIC_PATHS:
                value = results[route]
                if route.startswith("checker.main"):
                    self.assertEqual(value["status"], 0, route)
                    self.assertNotIn("Traceback", value["stderr"], route)
                else:
                    self.assertEqual(value, [], route)
            self.assertEqual(results["checker.main.write"]["status"], 0)
            for flag in ("--stage0-audit", "--audit", "--write"):
                self.assertEqual(results["checker.subprocess"][flag]["status"], 0, flag)

        auth, row = runtime_authority_fixture()
        for index in range(1100):
            auth["products"].append({
                "local_id": f"product-dag-{index:04d}", "type": "UPLC",
                "producer": "compile-call",
                "dependencies": [f"product-dag-{index + 1:04d}"] if index < 1099 else [],
            })
        refresh_digest(auth)
        with _public_runtime_enrollment(auth, row) as public:
            assert_valid(public(auth, include_write=True, subprocess_cli=True))

        auth, row = runtime_authority_fixture()
        physical = auth["hosts"][0]
        raw = base64.b64decode(physical["data"], validate=True)
        virtuals = []
        previous = physical["local_id"]
        for index in range(1100):
            local_id = f"descendant-host-{index:04d}"
            virtuals.append({
                "local_id": local_id, "kind": "virtual", **content(raw),
                "origin": previous,
                "derivation": {"op": "copy", "host_ref": previous, "input_sha256": physical["sha256"]},
            })
            previous = local_id
        auth["hosts"] = [physical, *reversed(virtuals)]
        refresh_digest(auth)
        with _public_runtime_enrollment(auth, row) as public:
            assert_valid(public(auth, include_write=True, subprocess_cli=True))

    def test_enrolled_unknown_product_tail_is_refused_before_write(self) -> None:
        clean, row = runtime_authority_fixture()
        auth = copy.deepcopy(clean)
        for index in range(12):
            auth["products"].append({
                "local_id": f"product-tail-{index:02d}", "type": "UPLC",
                "producer": "compile-call",
                "dependencies": [f"product-tail-{index + 1:02d}"] if index < 11 else ["unknown-tail"],
            })
        refresh_digest(auth)
        diagnostic = "product provenance names unknown dependency unknown-tail"
        for state in ("existing", "absent"):
            with self.subTest(output=state), _public_runtime_enrollment(clean, row) as public:
                results = public(auth, include_write=True, write_state=state, subprocess_cli=True)
            self.assert_public_validation(results, diagnostic)
            self.assertFalse(results["checker.expected_document"]["derived"])
            for flag in ("--stage0-audit", "--audit", "--write"):
                command = results["checker.subprocess"][flag]
                self.assertNotEqual(command["status"], 0, flag)
                self.assertIn(diagnostic, command["stderr"], flag)
                self.assertNotIn("Traceback", command["stderr"], flag)
                self.assertTrue(command["bytes_unchanged"], flag)
                self.assertEqual(command["sha256_before"], command["sha256_after"], flag)
                if state == "existing":
                    self.assertEqual(command["inode_before"], command["inode_after"], flag)
                    self.assertEqual(command["mtime_before"], command["mtime_after"], flag)
                    self.assertTrue(command["exists_before"], flag)
                    self.assertTrue(command["exists_after"], flag)
                else:
                    self.assertIsNone(command["inode_before"], flag)
                    self.assertIsNone(command["inode_after"], flag)
                    self.assertIsNone(command["mtime_before"], flag)
                    self.assertIsNone(command["mtime_after"], flag)
                    self.assertFalse(command["exists_before"], flag)
                    self.assertFalse(command["exists_after"], flag)
            write = results["checker.main.write"]
            self.assertNotEqual(write["status"], 0)
            self.assertEqual(write["replace_calls"], [])
            self.assertTrue(write["bytes_unchanged"])
            self.assertEqual(write["sha256_before"], write["sha256_after"])
            if state == "existing":
                self.assertEqual(write["inode_before"], write["inode_after"])
                self.assertEqual(write["mtime_before"], write["mtime_after"])
                self.assertTrue(write["exists_before"])
                self.assertTrue(write["exists_after"])
            else:
                self.assertIsNone(write["inode_before"])
                self.assertIsNone(write["inode_after"])
                self.assertIsNone(write["mtime_before"])
                self.assertIsNone(write["mtime_after"])
                self.assertFalse(write["exists_before"])
                self.assertFalse(write["exists_after"])

    def test_enrolled_delimiter_identity_collision_has_dag_and_cycle_controls(self) -> None:
        """Enrolled qualified IDs keep delimiter text structural across CLI routes."""
        context, _ = qualified_product_graph_fixture()
        delimiter_authority = "A\x00product\x00x"
        delimiter_product = "x\x00product\x00B"
        foreign = context.pop("B")
        foreign["authority_id"] = delimiter_authority
        foreign["products"][0]["local_id"] = "B"
        first = context["A"]
        first["products"][0]["local_id"] = delimiter_product
        resolution = first["occurrences"][0]["arguments"][0]["resolution"]
        resolution.update(product_ref="B", authority_id=delimiter_authority)
        first["cross_authority_refs"][0].update(
            authority_id=delimiter_authority, target_ref="B",
        )
        context[delimiter_authority] = foreign
        for value in context.values():
            refresh_digest(value)
        expected_outputs = {
            "A": {delimiter_product}, delimiter_authority: {"B"},
        }
        for authority_id, value in context.items():
            self.assertEqual(
                {item["local_id"] for item in value["products"]},
                expected_outputs[authority_id],
            )
        for state in ("existing", "absent"):
            with self.subTest(output=state), _public_faithful_graph_enrollment(
                context, write_state=state, subprocess_cli=True,
            ) as public:
                results = public(context)
            self.assertTrue(results["checker.expected_document"]["derived"])
            for route in PUBLIC_PATHS:
                value = results[route]
                if route.startswith("checker.main"):
                    self.assertEqual(value["status"], 0, route)
                    self.assertNotIn("Traceback", value["stderr"], route)
                else:
                    self.assertEqual(value, [], route)
            self.assertEqual(results["checker.main.write"]["status"], 0)
            write = results["checker.main.write"]
            self.assertTrue(write["exists_after"])
            if state == "existing":
                self.assertTrue(write["exists_before"])
                self.assertTrue(write["bytes_unchanged"])
                self.assertEqual(write["sha256_before"], write["sha256_after"])
                self.assertNotEqual(write["inode_before"], write["inode_after"])
                self.assertNotEqual(write["mtime_before"], write["mtime_after"])
            else:
                self.assertFalse(write["exists_before"])
                self.assertIsNone(write["sha256_before"])
                self.assertIsNone(write["inode_before"])
                self.assertIsNone(write["mtime_before"])
            for flag in ("--stage0-audit", "--audit", "--write"):
                command = results["checker.subprocess"][flag]
                self.assertNotIn("Traceback", command["stderr"], flag)
                if state == "existing":
                    self.assertEqual(command["status"], 0, flag)
                    self.assertTrue(command["bytes_unchanged"], flag)
                    self.assertEqual(command["sha256_before"], command["sha256_after"], flag)
                else:
                    self.assertEqual(command["status"], 0, flag)
                    if flag == "--write":
                        self.assertFalse(command["exists_before"], flag)
                        self.assertTrue(command["exists_after"], flag)
                    else:
                        self.assertTrue(command["exists_before"], flag)
                        self.assertTrue(command["exists_after"], flag)

    def test_enrolled_delimiter_cycle_is_refused_with_output_snapshots(self) -> None:
        """A real qualified delimiter cycle is rejected in both output states."""
        context, _ = namespaced_ordinary_cycle_fixture()
        delimiter_authority = "A\x00product\x00x"
        delimiter_product = "x\x00product\x00B"
        foreign = context.pop("B")
        foreign["authority_id"] = delimiter_authority
        foreign["products"][0]["local_id"] = "B"
        first = context["A"]
        first["products"][0]["local_id"] = delimiter_product
        first["occurrences"][0]["arguments"][0]["resolution"].update(
            authority_id=delimiter_authority, product_ref="B",
        )
        first["cross_authority_refs"][0].update(
            authority_id=delimiter_authority, target_ref="B",
        )
        foreign["occurrences"][0]["arguments"][0]["resolution"].update(
            kind="product", authority_id="A", product_ref=delimiter_product,
        )
        foreign["cross_authority_refs"] = [{
            "local_id": "A-delimiter-product", "authority_id": "A",
            "target_ref": delimiter_product, "kind": "product", "type": "Fixture.plan",
        }]
        context[delimiter_authority] = foreign
        for value in context.values():
            refresh_digest(value)
        diagnostic = "namespaced product provenance contains a cycle"
        for state in ("existing", "absent"):
            with self.subTest(output=state), _public_faithful_graph_enrollment(
                context, write_state=state, subprocess_cli=True,
            ) as public:
                results = public(context)
            self.assertFalse(results["checker.expected_document"]["derived"])
            self.assertIn(diagnostic, results["checker.expected_document"]["errors"])
            for route in PUBLIC_PATHS:
                result = results[route]
                if route.startswith("checker.main"):
                    self.assertNotEqual(result["status"], 0, route)
                    self.assertIn(diagnostic, result["stderr"], route)
                    self.assertNotIn("Traceback", result["stderr"], route)
                else:
                    self.assertIn(diagnostic, result, route)
            for flag in ("--stage0-audit", "--audit", "--write"):
                command = results["checker.subprocess"][flag]
                self.assertNotEqual(command["status"], 0, flag)
                self.assertIn(diagnostic, command["stderr"], flag)
                self.assertNotIn("Traceback", command["stderr"], flag)
                self.assertTrue(command["bytes_unchanged"], flag)
                self.assertEqual(command["sha256_before"], command["sha256_after"], flag)
                self.assertEqual(command["inode_before"], command["inode_after"], flag)
                self.assertEqual(command["mtime_before"], command["mtime_after"], flag)
                if state == "existing":
                    self.assertTrue(command["exists_before"], flag)
                    self.assertTrue(command["exists_after"], flag)
                else:
                    self.assertFalse(command["exists_before"], flag)
                    self.assertFalse(command["exists_after"], flag)
            write = results["checker.main.write"]
            self.assertEqual(write["replace_calls"], 0)
            self.assertTrue(write["bytes_unchanged"])
            self.assertEqual(write["sha256_before"], write["sha256_after"])
            self.assertEqual(write["inode_before"], write["inode_after"])
            self.assertEqual(write["mtime_before"], write["mtime_after"])

    def test_enrolled_constructor_and_declared_delimiter_matrix(self) -> None:
        """Constructor and declared edges retain structural delimiter identities."""
        def make_context(*, collision: bool, cycle: bool) -> dict[str, dict[str, object]]:
            context, _ = qualified_constructor_graph_fixture()
            delimiter_authority = "A\x00product\x00x" if collision else "A\x00product\x00safe"
            delimiter_product = "x\x00product\x00B" if collision else "x\x00product\x00C"
            foreign = context.pop("B")
            foreign["authority_id"] = delimiter_authority
            first = context["A"]
            first["occurrences"][0]["arguments"][0]["resolution"]["authority_id"] = delimiter_authority
            next(item for item in first["cross_authority_refs"] if item["target_ref"] == "plan")["authority_id"] = delimiter_authority
            next(item for item in first["products"] if item["local_id"] == "constructor-plan")["local_id"] = delimiter_product
            next(item for item in foreign["products"] if item["local_id"] == "constructor-plan")["local_id"] = "B"
            constructor = next(item for item in first["producers"] if item["local_id"] == "boxed-constructor")
            constructor["arguments"][0]["resolution"].update(
                authority_id=delimiter_authority, product_ref="B",
            )
            declaration = next(
                item for item in first["cross_authority_refs"]
                if item["target_ref"] == "constructor-plan"
            )
            declaration.update(authority_id=delimiter_authority, target_ref="B")
            foreign_constructor = next(
                item for item in foreign["producers"] if item["local_id"] == "boxed-constructor"
            )
            if cycle:
                foreign_constructor["arguments"][0]["resolution"].update(
                    authority_id="A", product_ref=delimiter_product,
                )
                foreign["cross_authority_refs"][0]["target_ref"] = delimiter_product
                next(item for item in first["products"] if item["local_id"] == delimiter_product)["dependencies"] = ["boxed"]
                next(item for item in foreign["products"] if item["local_id"] == "B")["dependencies"] = ["boxed"]
            else:
                # Keep this DAG source-faithful: the local constructor really
                # consumes local plan, so repin its source token and proof.
                host = base64.b64decode(foreign["hosts"][0]["data"])
                old_token = b"Fixture.transform A.constructor_plan"
                new_token = b"Fixture.transform plan"
                self.assertEqual(host.count(old_token), 1)
                host = host.replace(old_token, new_token)
                foreign["hosts"][0].update(content(host))
                source = next(item for item in foreign["sources"] if item["local_id"] == "host-source")
                source.update(content(host))
                for projection in foreign.get("projections", []):
                    projection["source_sha256"] = source["sha256"]
                foreign["predicates"][0]["source_sha256"] = source["sha256"]
                constructor_span = {
                    "byte_start": host.index(new_token),
                    "byte_end": host.index(new_token) + len(new_token),
                }
                foreign_constructor.update(
                    source_sha256=source["sha256"], span=constructor_span,
                )
                foreign_constructor["arguments"][0].update(
                    span={
                        "byte_start": host.index(b"plan", constructor_span["byte_start"]),
                        "byte_end": host.index(b"plan", constructor_span["byte_start"]) + len(b"plan"),
                    },
                    resolution={"kind": "product", "product_ref": "plan", "type": "Fixture.plan"},
                )
                proof = next(item for item in foreign["product_proofs"] if item["local_id"] == "boxed-proof")
                proof.update(
                    source_sha256=source["sha256"], constructor="Fixture.transform plan",
                    constructor_span=constructor_span,
                )
                dag_product = next(
                    item for item in first["products"] if item["local_id"] == delimiter_product
                )
                dag_product["dependencies"] = ["boxed"]
                foreign["cross_authority_refs"] = []
            context[delimiter_authority] = foreign
            for value in context.values():
                refresh_digest(value)
            return context

        diagnostic = "namespaced product provenance contains a cycle"
        for label, collision, cycle in (
            ("constructor-delimiter-dag", True, False),
            ("constructor-delimiter-cycle", True, True),
            ("declared-delimiter-control", False, False),
            ("declared-delimiter-cycle", False, True),
        ):
            context = make_context(collision=collision, cycle=cycle)
            if not cycle:
                dag_product = next(
                    item for item in context["A"]["products"]
                    if item["local_id"] == ("x\x00product\x00B" if collision else "x\x00product\x00C")
                )
                self.assertEqual(dag_product["dependencies"], ["boxed"], label)
                captured_graph: dict[object, set[object]] = {}

                def capture_graph(graph: dict[object, set[object]], errors: list[str], graph_label: str) -> None:
                    del errors, graph_label
                    captured_graph.update(graph)

                with mock.patch.object(schema, "_check_cycles", side_effect=capture_graph):
                    schema._validate_context_graph(
                        context, schema._context_records(context), [],
                    )
                product_identity = ("A", "product", dag_product["local_id"])
                self.assertEqual(
                    captured_graph[product_identity],
                    {
                        ("A", "product", "boxed"),
                        (context[next(key for key in context if key != "A")]["authority_id"], "product", "plan"),
                    },
                    label,
                )
            for state in ("existing", "absent"):
                with self.subTest(graph=label, output=state), _public_faithful_graph_enrollment(
                    context, write_state=state, subprocess_cli=True,
                ) as public:
                    results = public(context)
                self.assertEqual(results["checker.expected_document"]["derived"], not cycle, label)
                for route in PUBLIC_PATHS:
                    result = results[route]
                    if route.startswith("checker.main"):
                        self.assertEqual(result["status"] != 0, cycle, route)
                        self.assertNotIn("Traceback", result["stderr"], route)
                        if cycle:
                            self.assertIn(diagnostic, result["stderr"], route)
                    elif cycle:
                        self.assertIn(diagnostic, result, route)
                    else:
                        self.assertEqual(result, [], route)
                for flag in ("--stage0-audit", "--audit", "--write"):
                    command = results["checker.subprocess"][flag]
                    self.assertNotIn("Traceback", command["stderr"], (label, flag))
                    if cycle:
                        self.assertNotEqual(command["status"], 0, (label, flag))
                        self.assertIn(diagnostic, command["stderr"], (label, flag))
                        self.assertTrue(command["bytes_unchanged"], (label, flag))
                        self.assertEqual(command["sha256_before"], command["sha256_after"], (label, flag))
                        self.assertEqual(command["inode_before"], command["inode_after"], (label, flag))
                        self.assertEqual(command["mtime_before"], command["mtime_after"], (label, flag))
                        self.assertEqual(command["exists_before"], state == "existing", (label, flag))
                        self.assertEqual(command["exists_after"], state == "existing", (label, flag))
                    elif state == "existing":
                        self.assertEqual(command["status"], 0, (label, flag))
                    else:
                        self.assertEqual(command["status"], 0, (label, flag))

    def test_direct_constructor_malformed_product_refs_preserve_outputs_on_all_routes(self) -> None:
        """Every malformed constructor product reference is refused before publication."""
        context, _ = constructor_graph_matrix_fixture()
        malformed_refs = (None, False, True, 0, 1.0, [], {}, "", " ", "unknown")
        for ref in malformed_refs:
            for write_state in ("existing", "absent"):
                with self.subTest(product_ref=ref, write_state=write_state):
                    candidate = copy.deepcopy(context)
                    resolution = candidate["A"]["producers"][-1]["arguments"][0]["resolution"]
                    resolution["product_ref"] = ref
                    for value in candidate.values():
                        refresh_digest(value)
                    with _public_faithful_graph_enrollment(
                        context, write_state=write_state, subprocess_cli=True,
                    ) as public:
                        results = public(candidate)
                    diagnostic = "producer local-constructor names an unknown product input"
                    self.assertTrue(results["_ledger_unchanged"])
                    self.assertIn(diagnostic, results["checker.expected_document"]["errors"])
                    for route in PUBLIC_PATHS:
                        route_result = results[route]
                        with self.subTest(route=route):
                            if route.startswith("checker.main"):
                                self.assertIsInstance(route_result, dict)
                                self.assertIsInstance(route_result.get("status"), int)
                                self.assertNotEqual(route_result["status"], 0)
                                self.assertIn(diagnostic, route_result["stderr"])
                                self.assertNotIn("Traceback", route_result.get("stderr", ""))
                            else:
                                self.assertIsInstance(route_result, list)
                                self.assertTrue(route_result)
                                self.assertIn(diagnostic, route_result)
                    write = results["checker.main.write"]
                    self.assertNotEqual(write["status"], 0)
                    self.assertIn(diagnostic, write["stderr"])
                    self.assertEqual(write["replace_calls"], 0)
                    self.assertTrue(write["bytes_unchanged"])
                    if write_state == "existing":
                        self.assertIsNotNone(write["sha256_before"])
                        self.assertEqual(write["sha256_before"], write["sha256_after"])
                        self.assertEqual(write["inode_before"], write["inode_after"])
                        self.assertEqual(write["mtime_before"], write["mtime_after"])
                        self.assertTrue(write["exists_before"])
                        self.assertTrue(write["exists_after"])
                    else:
                        self.assertIsNone(write["sha256_before"])
                        self.assertIsNone(write["sha256_after"])
                        self.assertIsNone(write["inode_before"])
                        self.assertIsNone(write["inode_after"])
                        self.assertIsNone(write["mtime_before"])
                        self.assertIsNone(write["mtime_after"])
                        self.assertFalse(write["exists_before"])
                        self.assertFalse(write["exists_after"])
                    for flag in ("--stage0-audit", "--audit", "--write"):
                        command = results["checker.subprocess"][flag]
                        self.assertNotEqual(command["status"], 0, flag)
                        self.assertIn(diagnostic, command["stderr"], flag)
                        self.assertNotIn("Traceback", command["stderr"], flag)
                        self.assertTrue(command["bytes_unchanged"], flag)
                        self.assertEqual(command["sha256_before"], command["sha256_after"], flag)
                        if write_state == "existing":
                            self.assertEqual(command["inode_before"], command["inode_after"], flag)
                            self.assertEqual(command["mtime_before"], command["mtime_after"], flag)
                        else:
                            self.assertFalse(command["exists_after"], flag)

    def test_constructor_qualifier_dag_controls_cover_derivation_and_cli(self) -> None:
        """Omitted, null, and local qualifiers retain the enrolled constructor DAG."""
        context, _ = constructor_graph_matrix_fixture()
        expected_outputs = {"plan", "constructor-plan", "boxed", "local-boxed"}
        for authority_id, value in context.items():
            self.assertEqual(
                {item["local_id"] for item in value["products"]}, expected_outputs,
                authority_id,
            )
        for label in ("omitted", "null", "local"):
            candidate = copy.deepcopy(context)
            resolution = candidate["A"]["producers"][-1]["arguments"][0]["resolution"]
            if label == "omitted":
                resolution.pop("authority_id", None)
            elif label == "null":
                resolution["authority_id"] = None
            else:
                resolution["authority_id"] = "A"
            for value in candidate.values():
                refresh_digest(value)
            with self.subTest(qualifier=label), _public_faithful_graph_enrollment(
                context, subprocess_cli=True,
            ) as public:
                results = public(candidate)
            for authority_id, value in candidate.items():
                self.assertEqual(
                    {item["local_id"] for item in value["products"]}, expected_outputs,
                    authority_id,
                )
            self.assertTrue(results["checker.expected_document"]["derived"])
            for route in PUBLIC_PATHS:
                value = results[route]
                if route.startswith("checker.main"):
                    self.assertEqual(value["status"], 0, route)
                    self.assertNotIn("Traceback", value["stderr"], route)
                else:
                    self.assertEqual(value, [], route)
            self.assertEqual(results["checker.main.write"]["status"], 0)
            for flag in ("--stage0-audit", "--audit", "--write"):
                self.assertEqual(results["checker.subprocess"][flag]["status"], 0, flag)

        for label, qualifier in (
            ("empty", ""), ("whitespace", " "), ("boolean", True),
            ("integer", 1), ("float", 1.0), ("list", []), ("object", {}),
            ("unknown", "foreign"),
        ):
            for state in ("existing", "absent"):
                candidate = copy.deepcopy(context)
                candidate["A"]["producers"][-1]["arguments"][0]["resolution"]["authority_id"] = qualifier
                for value in candidate.values():
                    refresh_digest(value)
                with self.subTest(malformed_qualifier=label, output=state), _public_faithful_graph_enrollment(
                    context, write_state=state, subprocess_cli=True,
                ) as public:
                    results = public(candidate)
                diagnostic = "producer local-constructor qualified product input has no trusted cross-authority declaration"
                self.assertIn(diagnostic, results["checker.expected_document"]["errors"])
                for route in PUBLIC_PATHS:
                    value = results[route]
                    if route.startswith("checker.main"):
                        self.assertNotEqual(value["status"], 0, route)
                        self.assertIn(diagnostic, value["stderr"], route)
                        self.assertNotIn("Traceback", value["stderr"], route)
                    else:
                        self.assertTrue(value, route)
                        self.assertIn(diagnostic, value, route)
                write = results["checker.main.write"]
                self.assertNotEqual(write["status"], 0)
                self.assertEqual(write["replace_calls"], 0)
                self.assertTrue(write["bytes_unchanged"])
                self.assertIn(diagnostic, write["stderr"])
                for flag in ("--stage0-audit", "--audit", "--write"):
                    command = results["checker.subprocess"][flag]
                    self.assertNotEqual(command["status"], 0, flag)
                    self.assertIn(diagnostic, command["stderr"], flag)
                    self.assertNotIn("Traceback", command["stderr"], flag)
                    self.assertTrue(command["bytes_unchanged"], flag)
                    self.assertEqual(command["sha256_before"], command["sha256_after"], flag)
                    if state == "existing":
                        self.assertEqual(command["inode_before"], command["inode_after"], flag)
                        self.assertEqual(command["mtime_before"], command["mtime_after"], flag)
                    else:
                        self.assertFalse(command["exists_after"], flag)

    def test_virtual_host_requires_content_and_acyclic_origin(self) -> None:
        auth = authority()
        auth["hosts"].append({"local_id": "virtual", "kind": "virtual", **content(b"let x = 1\n"), "origin": "physical-host", "derivation": {"op": "copy", "host_ref": "physical-host", "input_sha256": auth["hosts"][0]["sha256"]}})
        refresh_digest(auth)
        self.assertEqual(schema.validate_authority(auth), [])
        auth["hosts"][1]["origin"] = "virtual"
        self.assertTrue(schema.validate_authority(auth))

    def test_virtual_copy_origins_return_structured_errors_on_all_routes(self) -> None:
        auth, row = runtime_authority_fixture()
        physical = auth["hosts"][0]
        virtual = copy.deepcopy(physical)
        virtual.update(
            local_id="virtual-copy", kind="virtual", origin=physical["local_id"],
            derivation={"op": "copy", "host_ref": physical["local_id"], "input_sha256": physical["sha256"]},
        )
        auth["hosts"].append(virtual)
        refresh_digest(auth)

        def self_cycle(host: dict[str, object]) -> None:
            host["origin"] = host["local_id"]
            host["derivation"]["host_ref"] = host["local_id"]

        variants = (
            ("exact-copy", lambda host: None, None),
            ("list-origin", lambda host: host.update(origin=[]), "virtual host virtual-copy lacks an exact origin"),
            ("object-origin", lambda host: host.update(origin={}), "virtual host virtual-copy lacks an exact origin"),
            ("unknown-origin", lambda host: host.update(origin="absent"), "virtual host virtual-copy lacks an exact origin"),
            ("changed-copy-bytes", lambda host: host.update(content(b"changed")), "virtual host virtual-copy copy result differs from origin bytes"),
            ("wrong-origin-binding", lambda host: host["derivation"].update(host_ref="virtual-copy"), "virtual host virtual-copy derivation does not bind its origin"),
            ("self-cycle", self_cycle, "host origin graph contains a cycle"),
        )
        with _public_runtime_enrollment(auth, row) as public:
            for label, mutate, diagnostic in variants:
                candidate = copy.deepcopy(auth)
                mutate(candidate["hosts"][-1])
                refresh_digest(candidate)
                results = public(candidate)
                self.assertTrue(results["_ledger_unchanged"], label)
                for route in PUBLIC_PATHS:
                    with self.subTest(virtual_copy=label, route=route):
                        result = results[route]
                        if route.startswith("checker.main"):
                            self.assertIs(type(result["status"]), int)
                            self.assertNotIn("EXCEPTION", result["stderr"])
                            if diagnostic is None:
                                self.assertEqual(result["status"], 0)
                                self.assertEqual(result["stderr"], "")
                            else:
                                self.assertNotEqual(result["status"], 0)
                                self.assertIn(diagnostic, result["stderr"])
                        else:
                            self.assertIsInstance(result, list)
                            self.assertTrue(all(isinstance(error, str) for error in result))
                            if diagnostic is None:
                                self.assertEqual(result, [])
                            else:
                                self.assertIn(diagnostic, "\n".join(result))
                if label == "self-cycle":
                    for state in ("existing", "absent"):
                        with self.subTest(virtual_copy=label, write_state=state), _public_runtime_enrollment(auth, row) as write_public:
                            protected = write_public(
                                candidate,
                                include_write=True,
                                write_state=state,
                                subprocess_cli=True,
                            )
                        write = protected["checker.main.write"]
                        self.assertEqual(write["status"], 1)
                        self.assertEqual(write["replace_calls"], [])
                        self.assertTrue(write["bytes_unchanged"])
                        if state == "existing":
                            self.assertEqual(write["inode_before"], write["inode_after"])
                            self.assertEqual(write["mtime_before"], write["mtime_after"])
                        else:
                            self.assertFalse(write["exists_after"])
                        for flag in ("--stage0-audit", "--audit", "--write"):
                            command = protected["checker.subprocess"][flag]
                            self.assertEqual(command["status"], 1, (state, flag, command["stderr"]))
                            self.assertNotIn("Traceback", command["stderr"])

    def test_dependency_records_bind_owner_work_package_and_scope(self) -> None:
        auth = authority()
        auth["dependencies"] = [
            {"local_id": "execution-parse"},
            {"local_id": "execution-compile"},
        ]
        refresh_digest(auth)
        self.assertTrue(schema.validate_authority(auth))
        self.assertTrue(schema.validate_outcomes(outcomes(), auth))

    def test_dependency_binding_rejects_empty_null_and_wrong_types(self) -> None:
        fields = ("owner", "work_package", "row_id", "subject", "stage_id", "phase", "closure")
        for field in fields:
            for bad in ("", None, 0):
                with self.subTest(field=field, bad=bad):
                    auth = authority()
                    auth["dependencies"][0][field] = bad
                    refresh_digest(auth)
                    self.assertTrue(schema.validate_authority(auth))

    def test_source_backed_refusal_unknown_and_swallowed_assertion_remain_distinct(self) -> None:
        auth = authority()
        source_bytes = CABOL_SWALLOWED_ASSERTION
        # The helper must parse successfully.  Its broad catch also swallows
        # assert_failure, so compilation has no observed or specified verdict.
        auth["sources"][0].update(content(source_bytes))
        auth["hosts"][0].update(content(source_bytes))
        auth["occurrences"][0]["expression_span"] = {"byte_start": 4, "byte_end": source_bytes.index(b"Parse.parse_string") + len(b"Parse.parse_string")}
        auth["occurrences"][0]["arguments"][0]["span"] = {"byte_start": 4, "byte_end": source_bytes.index(b"code with") + len(b"code")}
        auth["predicates"] = [auth["predicates"][0]]
        auth["predicates"][0].update(source_ref="source-1", source_sha256=auth["sources"][0]["sha256"], verdict="success", subject="call-1", phase="parse", domain="source-language")
        auth["occurrences"][0]["stages"][1].pop("predicate_ref")
        auth["evidence"] = []
        auth["dependencies"][0].update(evidence_refs=[], closure="open")
        auth["dependencies"][1].update(evidence_refs=[], closure="open")
        auth["reasons"].append({"local_id": "reason-compile", "text": "assertion is swallowed by the helper", "dependency_id": "execution-compile"})
        refresh_digest(auth)
        self.assertEqual(schema.validate_authority(auth), [])
        unknown = outcomes()
        unknown["stages"][0]["expectation"] = {"state": "specified", "verdict": "success", "predicate_ref": "authority:parse-ok"}
        unknown["stages"][1]["expectation"] = {"state": "unknown", "reason_ref": "reason-compile", "dependency_id": "execution-compile"}
        self.assertEqual(schema.validate_outcomes(unknown, auth), [])
        self.assertIn(b"assert_failure msg", source_bytes)
        row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": len(source_bytes), "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": unknown}}
        self.assertTrue(schema.audit_reconciliation(row, auth, final=True))

    def test_karda_split_success_compile_refusal_are_source_bound_unobserved(self) -> None:
        auth = authority()
        host_bytes = KARDA_SPLIT_COMPILE
        auth["languages"] = ["karda"]
        auth["hosts"][0].update(path="test/karda/test_installed_source_truth_client.ml", **content(host_bytes))
        row_id = "shared:test/karda/test_installed_source_truth_client.ml"
        auth["sources"] = [
            {"local_id": "split-source", **content(KARDA_SPLIT_COMPILE)},
            {"local_id": "compile-source", **content(KARDA_SPLIT_COMPILE)},
        ]
        auth["sinks"] = [
            {"local_id": "split", "resolved": "Karda.Narrowing.split", "language": "karda", "result_type": "Plan"},
            {"local_id": "compile", "resolved": "Karda.Narrowing.compile", "language": "karda", "result_type": "Plan"},
        ]
        split_start = host_bytes.index(b"Narrowing.split")
        compile_start = host_bytes.index(b"Narrowing.compile")
        first = auth["occurrences"][0]
        first.update(local_id="split-call", row_id=row_id, language="karda", sink_ref="split", expression_span={"byte_start": split_start, "byte_end": split_start + len(b"Narrowing.split")})
        first["arguments"] = [{"role": "source", "index": 0, "span": {"byte_start": split_start, "byte_end": split_start + len(b"Narrowing.split")}, "resolution": {"kind": "source", "source_ref": "split-source"}}]
        first["stages"] = [{"id": "split", "subject": "split-call", "phase": "compile", "domain": "source-language", "predicate_ref": "authority:split-ok", "verdict": "success", "tool": "karda-narrowing"}]
        second = copy.deepcopy(first)
        second.update(local_id="compile-call", sink_ref="compile", expression_span={"byte_start": compile_start, "byte_end": compile_start + len(b"Narrowing.compile")})
        second["arguments"][0].update(span={"byte_start": compile_start, "byte_end": compile_start + len(b"Narrowing.compile")}, resolution={"kind": "source", "source_ref": "compile-source"})
        second["stages"] = [{"id": "compile-refusal", "subject": "compile-call", "phase": "compile", "domain": "source-language", "predicate_ref": "authority:compile-refusal", "verdict": "refusal", "tool": "karda-narrowing"}]
        auth["occurrences"] = [first, second]
        plan = {"local_id": "split-plan", "type": "Plan", "producer": "split-call"}
        projection = {"local_id": "split-plan-field", "source_product": "split-plan", "source_type": "Plan", "field": "script", "type": "Script", "producer": "split-call", "source_ref": "split-source", "source_sha256": auth["sources"][0]["sha256"]}
        auth["products"] = [plan, {"local_id": "split-script", "type": "Script", "producer": "split-call", "projection": {"projection_ref": "split-plan-field", "field": "script", "source_type": "Plan", "type": "Script"}}]
        auth["projections"] = [projection]
        auth["predicates"] = [
            {"local_id": "split-ok", "subject": "split-call", "phase": "compile", "domain": "source-language", "verdict": "success", "source_ref": "split-source", "source_sha256": auth["sources"][0]["sha256"], "assertion": "Ok (Some split)"},
            {"local_id": "compile-refusal", "subject": "compile-call", "phase": "compile", "domain": "source-language", "verdict": "refusal", "source_ref": "compile-source", "source_sha256": auth["sources"][1]["sha256"], "assertion": "Invalid_argument KARD-E2612"},
        ]
        auth["evidence"] = []
        auth["dependencies"] = [
            {"local_id": "execution-split", "owner": "controller", "work_package": "stage0", "row_id": row_id, "subject": "split-call", "stage_id": "split", "phase": "compile", "evidence_refs": [], "closure": "open", "kind": "execution"},
            {"local_id": "execution-compile-refusal", "owner": "controller", "work_package": "stage0", "row_id": row_id, "subject": "compile-call", "stage_id": "compile-refusal", "phase": "compile", "evidence_refs": [], "closure": "open", "kind": "execution"},
        ]
        auth["reasons"] = []
        refresh_digest(auth)
        self.assertEqual(schema.validate_authority(auth), [])
        value = {"schema": schema.OUTCOMES_SCHEMA, "occurrences": {"split-call": {"schema": schema.OUTCOMES_SCHEMA, "stages": [{"id": "split", "phase": "compile", "domain": "source-language", "expectation": {"state": "specified", "verdict": "success", "predicate_ref": "authority:split-ok"}, "observation": {"state": "unobserved", "dependency_id": "execution-split"}}]}, "compile-call": {"schema": schema.OUTCOMES_SCHEMA, "stages": [{"id": "compile-refusal", "phase": "compile", "domain": "source-language", "expectation": {"state": "specified", "verdict": "refusal", "predicate_ref": "authority:compile-refusal"}, "observation": {"state": "unobserved", "dependency_id": "execution-compile-refusal"}}]}}}
        row = {"id": "shared:test/karda/test_installed_source_truth_client.ml", "path": "test/karda/test_installed_source_truth_client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": len(host_bytes), "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["split-call", "compile-call"], "outcomes": value}}
        self.assertEqual(schema.audit_reconciliation(row, auth), [])
        mutated = copy.deepcopy(auth)
        mutated["predicates"][1]["verdict"] = "success"
        refresh_digest(mutated)
        self.assertTrue(schema.audit_reconciliation(row, mutated))

    def test_karda_hidden_symbol_refusal_is_host_language_and_source_bound(self) -> None:
        auth = authority()
        auth["languages"] = ["karda"]
        auth["hosts"][0].update(path="test/karda/clients/hidden.ml", **content(KARDA_HOST_REFUSAL))
        auth["sinks"] = [{"local_id": "compile", "resolved": "Karda.host_compile", "language": "karda", "result_type": "Plan"}]
        auth["sources"] = [{"local_id": "hidden-source", **content(KARDA_HOST_REFUSAL)}]
        occurrence = auth["occurrences"][0]
        occurrence.update(language="karda", expression_span={"byte_start": KARDA_HOST_REFUSAL.index(b"Fc03_live.lower_checked"), "byte_end": KARDA_HOST_REFUSAL.index(b"Fc03_live.lower_checked") + len(b"Fc03_live.lower_checked")})
        occurrence["arguments"][0].update(resolution={"kind": "source", "source_ref": "hidden-source"})
        occurrence["stages"] = [{"id": "hidden-host-compile", "subject": "call-1", "phase": "host-compile", "domain": "host-language", "predicate_ref": "authority:hidden-refusal", "verdict": "refusal", "tool": "ocamlc"}]
        auth["predicates"] = [{"local_id": "hidden-refusal", "subject": "call-1", "phase": "host-compile", "domain": "host-language", "verdict": "refusal", "source_ref": "hidden-source", "source_sha256": auth["sources"][0]["sha256"], "assertion": "Unbound value Fc03_live.lower_checked"}]
        auth["evidence"] = []
        auth["dependencies"] = [{"local_id": "execution-hidden", "owner": "controller", "work_package": "stage0", "row_id": "shared:src/client.ml", "subject": "call-1", "stage_id": "hidden-host-compile", "phase": "host-compile", "evidence_refs": [], "closure": "open", "kind": "execution"}]
        auth["reasons"] = []
        refresh_digest(auth)
        self.assertEqual(schema.validate_authority(auth), [])

        value = outcomes()
        value["stages"] = [{"id": "hidden-host-compile", "phase": "host-compile", "domain": "host-language", "expectation": {"state": "specified", "verdict": "refusal", "predicate_ref": "authority:hidden-refusal"}, "observation": {"state": "unobserved", "dependency_id": "execution-hidden"}}]
        hidden_row = {"id": "shared:src/client.ml", "path": "test/karda/clients/hidden.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": len(KARDA_HOST_REFUSAL), "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": value}}
        self.assertEqual(schema.audit_reconciliation(hidden_row, auth), [])
        # The canonical trusted obligation stays in the host-language domain.
        bad_outcomes = copy.deepcopy(value)
        bad_outcomes["stages"][0]["domain"] = "source-language"
        bad_row = copy.deepcopy(hidden_row)
        bad_row["reconciliation"]["outcomes"] = bad_outcomes
        self.assertIn("outcomes stage hidden-host-compile changes trusted domain", schema.audit_reconciliation(bad_row, auth))

    def test_runtime_rejection_requires_enrolled_artifact_and_vector(self) -> None:
        auth = authority()
        artifact = b"runtime artifact"
        auth["artifacts"] = [{"local_id": "artifact-1", **content(artifact)}]
        auth["occurrences"][0]["stages"] = [auth["occurrences"][0]["stages"][0]]
        auth["dependencies"] = [auth["dependencies"][0]]
        auth["predicates"] = [auth["predicates"][0]]
        auth["evidence"] = [auth["evidence"][0]]
        stage = auth["occurrences"][0]["stages"][0]
        stage.update(phase="runtime", domain="artifact")
        auth["dependencies"][0].update(phase="runtime", evidence_refs=["receipt-parse"])
        auth["predicates"][0].update(phase="runtime", domain="artifact", verdict="runtime-rejection")
        auth["evidence"][0].update(phase="runtime", domain="artifact", actual_verdict="runtime-rejection", artifact_ref="artifact-1", artifact_sha256=hashlib.sha256(artifact).hexdigest(), runtime_vector={"arguments": [{"index": 0, "type": "Source", "ref": "source-1", "sha256": auth["sources"][0]["sha256"]}], "result": {"type": "Plan", "disposition": "runtime-rejection"}})
        refresh_digest(auth)
        value = outcomes()
        value["stages"] = [value["stages"][0]]
        value["stages"][0].update(phase="runtime", domain="artifact", expectation={"state": "specified", "verdict": "runtime-rejection", "predicate_ref": "authority:parse-ok"}, observation={"state": "observed", "actual_verdict": "runtime-rejection", "evidence_refs": ["receipt-parse"]})
        row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": 10, "disposition": "supported-positive", "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": value}}
        # This legacy-shaped fixture has no product produced by a compile
        # occurrence.  A runtime receipt must therefore remain rejected.
        self.assertTrue(schema.audit_reconciliation(row, auth, final=True))
        auth["evidence"][0]["artifact_sha256"] = hashlib.sha256(b"wrong").hexdigest()
        refresh_digest(auth)
        self.assertTrue(schema.audit_reconciliation(row, auth, final=True))

    def test_runtime_rejection_positive_binds_product_artifact_vector_and_receipt(self) -> None:
        auth, row = runtime_authority_fixture()
        self.assertEqual(schema.validate_authority(auth), [])
        self.assertEqual(schema.audit_reconciliation(row, auth, final=True), [])

        def checked(mutate: object, label: str, *, sync_receipt: bool = True) -> None:
            with self.subTest(runtime_mutation=label):
                mutated_auth, mutated_row = runtime_authority_fixture()
                mutate(mutated_auth, mutated_row)
                if sync_receipt:
                    refresh_runtime_receipt(mutated_auth)
                refresh_digest(mutated_auth)
                self.assertTrue(schema.audit_reconciliation(mutated_row, mutated_auth, final=True))

        checked(lambda value, _row: value["products"].clear(), "missing-compiled-product")
        checked(lambda value, _row: value["products"][0].update(type="Wrong.Program"), "wrong-compiled-product-type")
        checked(lambda value, _row: value["artifacts"][0].update(**content(b"changed artifact")), "artifact-bytes-and-hash")
        checked(lambda value, _row: value["evidence"][1].pop("runtime_vector"), "missing-runtime-vector")
        checked(lambda value, _row: value["evidence"][1].update(runtime_vector=None), "null-runtime-vector")
        checked(lambda value, _row: value["evidence"][1].update(runtime_vector={"arbitrary": "vector"}), "arbitrary-runtime-vector")
        checked(lambda value, _row: value["evidence"][1]["runtime_vector"]["arguments"][0].update(type="Data"), "wrong-first-argument-type")
        checked(lambda value, _row: value["evidence"][1]["runtime_vector"]["arguments"][0].update(ref="data-0"), "wrong-first-argument-ref")
        checked(lambda value, _row: value["evidence"][1]["runtime_vector"].update(arguments=list(reversed(value["evidence"][1]["runtime_vector"]["arguments"]))), "wrong-argument-order")
        checked(lambda value, _row: value["evidence"][1]["runtime_vector"]["arguments"][0].update(index=1), "wrong-argument-index")
        checked(lambda value, _row: value["evidence"][1]["runtime_vector"].update(arguments=value["evidence"][1]["runtime_vector"]["arguments"][:1]), "wrong-argument-count")
        checked(lambda value, _row: value["evidence"][1]["runtime_vector"]["arguments"][1].update(sha256=EMPTY_SHA256), "wrong-argument-content")
        checked(lambda value, _row: value["evidence"][1]["input_identities"][0].update(kind="source"), "wrong-input-kind")
        checked(lambda value, _row: value["evidence"][1]["input_identities"][0].update(namespace="foreign"), "foreign-input-namespace")
        checked(lambda value, _row: value["evidence"][1]["input_identities"][1].update(local_id="other-product"), "wrong-input-id")
        checked(lambda value, _row: value["evidence"][1].update(product_ref="data-zero"), "wrong-receipt-product-role")
        checked(lambda value, _row: value["evidence"][1].update(input_ref="compiled-plan"), "wrong-receipt-input-role")
        checked(lambda value, _row: value["evidence"][1].pop("receipt_schema"), "missing-receipt-version")
        checked(lambda value, _row: value["evidence"][1].update(kind="classification"), "relabelled-receipt-kind")
        checked(lambda _value, value: value.update(disposition="unsupported-negative"), "negative-row-disposition")

        def opaque_receipt(value: dict[str, object], _row: dict[str, object]) -> None:
            receipt = value["evidence"][1]
            receipt.update(content(b"opaque receipt bytes"))

        checked(opaque_receipt, "opaque-receipt-bytes", sync_receipt=False)

        def inconsistent_receipt(value: dict[str, object], _row: dict[str, object]) -> None:
            receipt = value["evidence"][1]
            payload = json.loads(base64.b64decode(receipt["data"], validate=True).decode())
            payload["actual_verdict"] = "success"
            receipt.update(content(schema.canonical(payload)))

        checked(inconsistent_receipt, "receipt-facts-disagree-with-outer-identity", sync_receipt=False)

        def non_object_receipt(value: dict[str, object], _row: dict[str, object], payload: object) -> None:
            value["evidence"][1].update(content(schema.canonical(payload)))

        for payload in (None, [], True, 1, "receipt"):
            checked(
                lambda value, row, payload=payload: non_object_receipt(value, row, payload),
                f"receipt-payload-{type(payload).__name__}",
                sync_receipt=False,
            )

    def test_runtime_vectors_support_zero_and_multiple_typed_inputs(self) -> None:
        """Ordered vectors must represent calls with zero or many data inputs."""
        for data_count in (0, 2):
            with self.subTest(data_count=data_count):
                auth, row = runtime_authority_variant(data_count)
                self.assertEqual(schema.validate_authority(auth), [])
                self.assertEqual(schema.audit_reconciliation(row, auth, final=True), [])

    def test_runtime_proof_references_return_structured_errors_on_all_routes(self) -> None:
        for target in ("single", "two-first", "two-second"):
            auth, row = runtime_authority_fixture() if target == "single" else runtime_authority_variant(2)
            product_index = 2 if target == "two-second" else 1
            product_id = auth["products"][product_index]["local_id"]
            valid_ref = auth["products"][product_index]["direct_construction"]["proof_ref"]
            with _public_runtime_enrollment(auth, row, host_path="src/cabol.ml") as public:
                for label, proof_ref in (
                    ("valid", valid_ref), ("null", None), ("integer", 1),
                    ("unknown-string", "missing-proof"), ("empty-string", ""),
                    ("list", []), ("object", {}),
                ):
                    with self.subTest(target=target, proof_ref=label):
                        candidate = copy.deepcopy(auth)
                        candidate["products"][product_index]["direct_construction"]["proof_ref"] = proof_ref
                        refresh_digest(candidate)
                        diagnostic = None if label == "valid" else (
                            f"product {product_id} direct construction has no trusted proof"
                            if label == "unknown-string" else
                            f"product {product_id} direct construction proof_ref is malformed"
                        )
                        self.assert_public_validation(public(candidate), diagnostic)

    def test_runtime_proof_references_guard_qualified_and_local_outcomes(self) -> None:
        for target in ("single", "two-first", "two-second"):
            for lookup in ("qualified", "local"):
                for label, proof_ref in (
                    ("valid", "enrolled-proof"), ("null", None), ("integer", 1),
                    ("unknown-string", "missing-proof"), ("empty-string", ""),
                    ("list", []), ("object", {}),
                ):
                    with self.subTest(target=target, lookup=lookup, proof_ref=label):
                        auth, row = runtime_authority_fixture() if target == "single" else runtime_authority_variant(2)
                        product_index = 2 if target == "two-second" else 1
                        product = auth["products"][product_index]
                        proof = auth["product_proofs"][product_index - 1]
                        # Admit the string identity first. Malformed JSON must
                        # not resolve to that record by string conversion.
                        admitted_ref = "enrolled-proof" if label in {"valid", "unknown-string", "empty-string"} else str(proof_ref)
                        proof["local_id"] = admitted_ref
                        product["direct_construction"]["proof_ref"] = admitted_ref
                        refresh_digest(auth)
                        value = row["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]

                        def checked_outcomes() -> list[str]:
                            context = schema._context_records({auth["authority_id"]: auth})
                            if lookup == "local":
                                context = {key: record for key, record in context.items() if key[1] != "product-proof"}
                            errors = schema.validate_outcomes(
                                value, auth, occurrence_id="runtime-call", final=True,
                                row_disposition="supported-positive", _context_index=context,
                            )
                            self.assertIsInstance(errors, list)
                            self.assertTrue(all(isinstance(error, str) for error in errors))
                            return errors

                        self.assertEqual(schema.validate_authority(auth), [])
                        self.assertEqual(checked_outcomes(), [])
                        product["direct_construction"]["proof_ref"] = proof_ref
                        refresh_digest(auth)
                        errors = checked_outcomes()
                        if label == "valid":
                            self.assertEqual(errors, [])
                        else:
                            self.assertIn("outcomes stage runtime runtime argument vector is not trusted", errors)
                            if label != "unknown-string":
                                self.assertIn(
                                    f"outcomes stage runtime runtime product {product['local_id']} direct construction proof_ref is malformed",
                                    errors,
                                )

    def test_runtime_proof_references_preserve_later_result_diagnostic(self) -> None:
        later = "outcomes stage runtime runtime result identity is not trusted"
        for label, proof_ref in (("list", []), ("object", {})):
            with self.subTest(proof_ref=label):
                auth, row = runtime_authority_fixture()
                candidate = copy.deepcopy(auth)
                candidate["products"][1]["direct_construction"]["proof_ref"] = proof_ref
                candidate["evidence"][1]["runtime_vector"]["result"]["type"] = "Wrong.Result"
                refresh_runtime_receipt(candidate)
                refresh_digest(candidate)
                with _public_runtime_enrollment(auth, row, host_path="src/cabol.ml") as public:
                    results = public(candidate)
                self.assert_public_validation(results, "product data-zero direct construction proof_ref is malformed")
                for route in PUBLIC_PATHS[2:]:
                    with self.subTest(route=route):
                        self.assertIn(later, _public_result_text(results[route]))
                errors = schema.validate_outcomes(
                    row["reconciliation"]["outcomes"]["occurrences"]["runtime-call"],
                    candidate, occurrence_id="runtime-call", final=True,
                    row_disposition="supported-positive",
                )
                self.assertIsInstance(errors, list)
                self.assertTrue(all(isinstance(error, str) for error in errors))
                self.assertIn(later, errors)

    def test_observed_virtual_host_receipt_binds_exact_input_bytes(self) -> None:
        context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
        prepare_qualified_host_context(context)
        # prepare_qualified_host_context adds the enrolled virtual host and
        # its extraction proof to B.  Seal that peer before using it as trust
        # context; A is resealed by row_for after its evidence changes.
        refresh_digest(context["B"])
        authority_value = context["A"]
        host = context["B"]["hosts"][-1]

        def receipt(input_sha256: str) -> dict[str, object]:
            record: dict[str, object] = {
                "receipt_schema": schema.RECEIPT_SCHEMA, "kind": "receipt", "trusted": True,
                "local_id": "observed-receipt", "subject": "call", "phase": "compile",
                "domain": "source-language", "actual_verdict": "success", "tool": "fixture-compiler",
                "inputs": ["client"], "input_ref": "client", "input_sha256": input_sha256,
                "input_identities": [{"namespace": "B", "kind": "host", "local_id": "client"}],
                "subject_identity": {"namespace": "A", "kind": "occurrence", "local_id": "call"},
            }
            record["facts"] = {key: record[key] for key in ("subject", "phase", "domain", "actual_verdict", "tool", "inputs")}
            record.update(content(schema.canonical(record)))
            return record

        def row_for(value: dict[str, object], record: dict[str, object]) -> dict[str, object]:
            value["evidence"] = [record]
            value["dependencies"][0].update(closure="closed", evidence_refs=["observed-receipt"])
            refresh_digest(value)
            return {
                "id": value["occurrences"][0]["row_id"], "path": value["hosts"][0]["path"],
                "old_sha256": value["hosts"][0]["sha256"], "old_bytes": value["hosts"][0]["bytes"],
                "owner": "controller", "reconciliation": {
                    "schema": schema.RECONCILIATION_SCHEMA, "authority_id": "A", "occurrences": ["call"],
                    "outcomes": {"schema": schema.OUTCOMES_SCHEMA, "stages": [{
                        "id": "compile", "phase": "compile", "domain": "source-language",
                        "expectation": {"state": "specified", "verdict": "success", "predicate_ref": "authority:assert-ok"},
                        "observation": {"state": "observed", "actual_verdict": "success", "evidence_refs": ["observed-receipt"]},
                    }]},
                },
            }

        valid_record = receipt(host["sha256"])
        valid_row = row_for(authority_value, valid_record)
        with self.subTest(host_receipt="valid-qualified-host"):
            self.assertEqual(schema.audit_reconciliation(valid_row, authority_value, final=True, trusted_authorities=context), [])

        def run_host_fixture(value: dict[str, dict[str, object]]) -> None:
            fixture_module = base64.b64decode(value["B"]["sources"][2]["data"], validate=True)
            b_host = base64.b64decode(value["B"]["hosts"][0]["data"], validate=True)
            a_host = base64.b64decode(value["A"]["hosts"][0]["data"], validate=True)
            b_module = b"module B = struct\n" + b_host + b"end\n"
            a_module = b"module A = struct\n" + a_host + b"end\n"
            with tempfile.TemporaryDirectory() as tmp:
                source_path = Path(tmp) / "qualified_host.ml"
                executable = Path(tmp) / "qualified_host.exe"
                source_path.write_bytes(fixture_module + b"\n" + b_module + a_module)
                compiled = subprocess.run(
                    ["ocamlc", "-o", str(executable), str(source_path)],
                    check=False, capture_output=True, text=True, timeout=30,
                )
                self.assertEqual(compiled.returncode, 0, compiled.stderr)
                executed = subprocess.run([str(executable)], check=False, capture_output=True, text=True, timeout=10)
                self.assertEqual(executed.returncode, 0, executed.stderr)

        run_host_fixture(context)
        bad_context = copy.deepcopy(context)
        bad_record = receipt(bad_context["B"]["hosts"][-1]["sha256"])
        bad_record["input_sha256"] = "0" * 64
        bad_record.update(content(schema.canonical({key: value for key, value in bad_record.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}})))
        with self.subTest(host_receipt="input-bytes-hash-conflict"):
            self.assertTrue(schema.audit_reconciliation(row_for(bad_context["A"], bad_record), bad_context["A"], final=True, trusted_authorities=bad_context))

        def reseal(record: dict[str, object]) -> None:
            record["facts"] = {key: record[key] for key in ("subject", "phase", "domain", "actual_verdict", "tool", "inputs") if key in record}
            payload = {key: value for key, value in record.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}}
            record.update(content(schema.canonical(payload)))

        alias_mutations = {
            "missing-input-hash": lambda record, _ctx: record.pop("input_sha256"),
            "wrong-input-ref": lambda record, _ctx: record.update(input_ref="input"),
            "wrong-input-list": lambda record, _ctx: record.update(inputs=["input"]),
            "extra-input": lambda record, _ctx: record.update(inputs=["client", "input"]),
            "local-collision-hash": lambda record, ctx: record.update(input_sha256=ctx["A"]["hosts"][-1]["sha256"]),
        }
        for label, mutate in alias_mutations.items():
            with self.subTest(host_receipt=label):
                candidate_context = copy.deepcopy(context)
                candidate_record = receipt(host["sha256"])
                mutate(candidate_record, candidate_context)
                reseal(candidate_record)
                self.assertTrue(schema.audit_reconciliation(row_for(candidate_context["A"], candidate_record), candidate_context["A"], final=True, trusted_authorities=candidate_context))

        changed_context = copy.deepcopy(context)
        changed_host = changed_context["B"]["hosts"][-1]
        changed_bytes = b"let x = 9\n"
        changed_host.update(content(changed_bytes))
        changed_proof = changed_context["B"]["derivation_proofs"][0]
        changed_proof["output_sha256"] = changed_host["sha256"]
        changed_producer = changed_context["B"]["producers"][0]
        changed_producer["output_sha256"] = changed_host["sha256"]
        changed_physical = changed_context["B"]["hosts"][0]
        changed_physical_bytes = base64.b64decode(changed_physical["data"], validate=True).replace(
            b'"let x = 1\\n"', b'"let x = 9\\n"', 1
        )
        changed_physical.update(content(changed_physical_bytes))
        changed_host_source = next(item for item in changed_context["B"]["sources"] if item["local_id"] == "host-source")
        changed_host_source.update(content(changed_physical_bytes))
        for predicate in changed_context["B"]["predicates"]:
            predicate["source_sha256"] = changed_host_source["sha256"]
        changed_literal = b'"let x = 9\\n"'
        changed_span = {"byte_start": changed_physical_bytes.index(changed_literal), "byte_end": changed_physical_bytes.index(changed_literal) + len(changed_literal)}
        changed_proof["input_sha256"] = changed_physical["sha256"]
        changed_proof["input_span"] = changed_span
        changed_producer["source_sha256"] = changed_physical["sha256"]
        changed_producer["span"] = changed_span
        changed_context["A"]["hosts"][0].update(content(
            base64.b64decode(changed_context["A"]["hosts"][0]["data"], validate=True).replace(
                b'"let x = 1\\n"', b'"let x = 9\\n"', 1
            )
        ))
        changed_a_source = next(item for item in changed_context["A"]["sources"] if item["local_id"] == "host-source")
        changed_a_bytes = base64.b64decode(changed_context["A"]["hosts"][0]["data"], validate=True)
        changed_a_source.update(content(changed_a_bytes))
        changed_context["A"]["predicates"][0].update(source_sha256=changed_a_source["sha256"], assertion='let () = assert (B.client = "let x = 9\\n" && local_client <> B.client && Fixture.ok plan)')
        local_client_span = {
            "byte_start": changed_a_bytes.index(b'"let x = 2\\n"'),
            "byte_end": changed_a_bytes.index(b'"let x = 2\\n"') + len(b'"let x = 2\\n"'),
        }
        changed_context["A"]["producers"][0].update(source_sha256=changed_a_source["sha256"], span=local_client_span)
        changed_context["A"]["derivation_proofs"][0].update(input_sha256=changed_context["A"]["hosts"][0]["sha256"], input_span=local_client_span)
        refresh_digest(changed_context["B"])
        refresh_digest(changed_context["A"])
        changed_record = receipt(changed_host["sha256"])
        changed_row = row_for(changed_context["A"], changed_record)
        with self.subTest(host_receipt="changed-physical-virtual-proof-and-receipt-control"):
            self.assertEqual(schema.audit_reconciliation(changed_row, changed_context["A"], final=True, trusted_authorities=changed_context), [])
        run_host_fixture(changed_context)
        with self.subTest(host_receipt="changed-physical-virtual-content-stale-receipt-hash"):
            stale_record = receipt(host["sha256"])
            self.assertTrue(schema.audit_reconciliation(row_for(changed_context["A"], stale_record), changed_context["A"], final=True, trusted_authorities=changed_context))

    def test_multi_source_observation_binds_every_source_content(self) -> None:
        auth, row = runtime_authority_fixture()
        host_bytes = (
            b"let source = Fixture.source\n"
            b"let source2 = Fixture.source2\n"
            b"let compiled = Fixture.compile source source2\n"
            b"let datum = Fixture.Data.Int 0\n"
            b"let result = Fixture.run compiled datum\n"
            b"let () = assert (result = Fixture.Rejected)\n"
        )
        auth["hosts"][0].update(content(host_bytes))
        auth["sources"][2].update(content(host_bytes))
        auth["sources"].append({"local_id": "program-source-2", "kind": "program-source", **content(b"accepts Data.Int 1\n")})
        compile_start = host_bytes.index(b"Fixture.compile source source2")
        compile_end = compile_start + len(b"Fixture.compile source source2")
        source_start = host_bytes.index(b"source", compile_start)
        source2_start = host_bytes.index(b"source2", compile_start)
        compile_occurrence = auth["occurrences"][0]
        compile_occurrence["expression_span"] = {"byte_start": compile_start, "byte_end": compile_end}
        compile_occurrence["arguments"].append({
            "role": "source-origin", "index": 1,
            "span": {"byte_start": source2_start, "byte_end": source2_start + len(b"source2")},
            "resolution": {"kind": "source", "source_ref": "program-source-2"},
        })
        compile_occurrence["arguments"][0]["span"] = {"byte_start": source_start, "byte_end": source_start + len(b"source")}
        runtime_occurrence = auth["occurrences"][1]
        runtime_start = host_bytes.index(b"Fixture.run", host_bytes.index(b"let result"))
        runtime_end = host_bytes.index(b"\n", runtime_start)
        compiled_start = host_bytes.index(b"compiled", runtime_start)
        datum_start = host_bytes.index(b"datum", runtime_start)
        runtime_occurrence["expression_span"] = {"byte_start": runtime_start, "byte_end": runtime_end}
        runtime_occurrence["arguments"][0]["span"] = {"byte_start": compiled_start, "byte_end": compiled_start + len(b"compiled")}
        runtime_occurrence["arguments"][1]["span"] = {"byte_start": datum_start, "byte_end": datum_start + len(b"datum")}
        auth["sinks"][0]["result_type"] = "UPLC"
        module = next(item for item in auth["sources"] if item["local_id"] == "fixture-module")
        module_bytes = base64.b64decode(module["data"], validate=True).replace(
            b'let source = "rejects Data.Int 0\\n"',
            b'let source = "rejects Data.Int 0\\n"\n  let source2 = "accepts Data.Int 1\\n"',
        ).replace(
            b'let compile source =\n    assert (source = "rejects Data.Int 0\\n");',
            b'let compile source source2 =\n    assert (source = "rejects Data.Int 0\\n" && source2 = "accepts Data.Int 1\\n");',
        )
        module.update(content(module_bytes))

        def run_two_source_fixture(fixture_bytes: bytes) -> None:
            with tempfile.TemporaryDirectory() as tmp:
                fixture_path = Path(tmp) / "two_source_fixture.ml"
                executable = Path(tmp) / "two_source_fixture.exe"
                fixture_path.write_bytes(fixture_bytes + b"\n" + host_bytes)
                compiled = subprocess.run(
                    ["ocamlc", "-o", str(executable), str(fixture_path)],
                    check=False, capture_output=True, text=True, timeout=30,
                )
                self.assertEqual(compiled.returncode, 0, compiled.stderr)
                executed = subprocess.run([str(executable)], check=False, capture_output=True, text=True, timeout=10)
                self.assertEqual(executed.returncode, 0, executed.stderr)

        run_two_source_fixture(module_bytes)
        receipt = auth["evidence"][0]
        receipt["inputs"] = ["program-source", "program-source-2"]
        receipt["input_identities"] = [
            {"namespace": "cabol-main", "kind": "source", "local_id": "program-source"},
            {"namespace": "cabol-main", "kind": "source", "local_id": "program-source-2"},
        ]
        receipt["input_contents"] = [
            {"index": 0, "role": "source", "namespace": "cabol-main", "kind": "source", "local_id": "program-source", "bytes": auth["sources"][0]["bytes"], "sha256": auth["sources"][0]["sha256"]},
            {"index": 1, "role": "source-origin", "namespace": "cabol-main", "kind": "source", "local_id": "program-source-2", "bytes": auth["sources"][-1]["bytes"], "sha256": auth["sources"][-1]["sha256"]},
        ]
        receipt["facts"]["inputs"] = copy.deepcopy(receipt["inputs"])
        receipt.update(content(schema.canonical({key: value for key, value in receipt.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}})))
        auth["predicates"][0]["source_sha256"] = auth["sources"][2]["sha256"]
        for predicate in auth["predicates"]:
            predicate["source_sha256"] = auth["sources"][2]["sha256"]
        auth["predicates"][0]["assertion"] = "let compiled = Fixture.compile source source2"
        for producer in auth.get("producers", []):
            producer["source_sha256"] = auth["sources"][2]["sha256"]
        for proof in auth.get("product_proofs", []):
            proof["source_sha256"] = auth["sources"][2]["sha256"]
        constructor_start = host_bytes.index(b"Fixture.Data.Int 0")
        constructor_span = {"byte_start": constructor_start, "byte_end": constructor_start + len(b"Fixture.Data.Int 0")}
        literal_start = host_bytes.index(b"0", constructor_start)
        for producer in auth.get("producers", []):
            producer["span"] = constructor_span
            for argument in producer.get("arguments", []):
                argument["span"] = {"byte_start": literal_start, "byte_end": literal_start + 1}
        for proof in auth.get("product_proofs", []):
            proof["constructor_span"] = constructor_span
        row["old_sha256"] = auth["hosts"][0]["sha256"]
        row["old_bytes"] = auth["hosts"][0]["bytes"]
        refresh_digest(auth)
        with self.subTest(source_receipt="valid-two-source-control"):
            self.assertEqual(schema.audit_reconciliation(row, auth, final=True), [])

        def reseal_receipt(record: dict[str, object]) -> None:
            record["facts"] = {key: record[key] for key in ("subject", "phase", "domain", "actual_verdict", "tool", "inputs")}
            payload = {key: value for key, value in record.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}}
            record.update(content(schema.canonical(payload)))

        for label, mutate in (
            ("input-content-order-changed", lambda contents: contents.reverse()),
            ("input-content-role-changed", lambda contents: contents[1].update(role="product")),
        ):
            with self.subTest(source_receipt=label):
                candidate = copy.deepcopy(auth)
                mutate(candidate["evidence"][0]["input_contents"])
                reseal_receipt(candidate["evidence"][0])
                refresh_digest(candidate)
                self.assertTrue(schema.audit_reconciliation(row, candidate, final=True))

        changed_source = copy.deepcopy(auth)
        source_two = next(item for item in changed_source["sources"] if item["local_id"] == "program-source-2")
        source_two.update(content(b"accepts Data.Int 9\n"))
        changed_module = next(item for item in changed_source["sources"] if item["local_id"] == "fixture-module")
        changed_module_bytes = base64.b64decode(changed_module["data"], validate=True).replace(
            b'"accepts Data.Int 1\\n"', b'"accepts Data.Int 9\\n"', 2
        )
        changed_module.update(content(changed_module_bytes))
        run_two_source_fixture(changed_module_bytes)
        changed_receipt = changed_source["evidence"][0]
        changed_receipt["input_contents"][1].update(bytes=source_two["bytes"], sha256=source_two["sha256"])
        reseal_receipt(changed_receipt)
        refresh_digest(changed_source)
        with self.subTest(source_receipt="changed-second-source-with-updated-receipt"):
            self.assertEqual(schema.audit_reconciliation(row, changed_source, final=True), [])
        mutated = copy.deepcopy(changed_source)
        stale_entry = copy.deepcopy(auth["evidence"][0]["input_contents"][1])
        mutated["evidence"][0]["input_contents"][1] = stale_entry
        reseal_receipt(mutated["evidence"][0])
        refresh_digest(mutated)
        with self.subTest(source_receipt="second-source-content-changed-with-stale-receipt"):
            self.assertTrue(schema.audit_reconciliation(row, mutated, final=True))

    def test_closed_analysis_dependency_needs_its_own_evidence_and_domain(self) -> None:
        auth, _ = runtime_authority_fixture()
        with self.subTest(dependency_case="valid-closed-execution"):
            self.assertEqual(schema.validate_authority(auth), [])
        analysis = copy.deepcopy(auth)
        analysis["dependencies"].append({
            "local_id": "analysis-parse", "owner": "controller", "work_package": "stage0-analysis",
            "row_id": "shared:src/client.ml", "subject": "compile-call", "stage_id": "compile", "phase": "compile",
            "domain": "source-language", "closure": "closed", "kind": "analysis", "evidence_refs": ["compile-receipt"],
        })
        refresh_digest(analysis)
        with self.subTest(dependency_case="analysis-closed-on-execution-receipt"):
            self.assertTrue(schema.validate_authority(analysis))
        wrong_domain = copy.deepcopy(auth)
        wrong_domain["dependencies"][0]["domain"] = "host-language"
        refresh_digest(wrong_domain)
        with self.subTest(dependency_case="closed-domain-disagrees-with-stage"):
            self.assertTrue(schema.validate_authority(wrong_domain))

    def test_outcomes_reject_ignored_extra_and_conflicting_keyed_facts(self) -> None:
        auth = authority()
        valid = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": 10, "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": {"schema": schema.OUTCOMES_SCHEMA, "occurrences": {"call-1": outcomes()}}}}
        with self.subTest(outcome_shape="valid-keyed"):
            self.assertEqual(schema.audit_reconciliation(valid, auth), [])

        extra = copy.deepcopy(valid)
        extra["reconciliation"]["outcomes"]["occurrences"]["other-call"] = outcomes()
        with self.subTest(outcome_shape="extra-keyed"):
            self.assertTrue(schema.audit_reconciliation(extra, auth))

        conflicting = copy.deepcopy(valid)
        conflicting["reconciliation"]["outcomes"]["stages"] = outcomes()["stages"]
        with self.subTest(outcome_shape="keyed-and-unkeyed"):
            self.assertTrue(schema.audit_reconciliation(conflicting, auth))

    def test_observation_authority_qualifier_must_match_enrolled_authority(self) -> None:
        auth = authority()
        value = outcomes(observed_compile=True)
        value["stages"][0]["observation"] = {"state": "observed", "actual_verdict": "success", "evidence_refs": ["receipt-parse"]}
        row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": 10, "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": value}}
        self.assertEqual(schema.audit_reconciliation(row, auth, final=True), [])
        local = copy.deepcopy(row)
        local["reconciliation"]["outcomes"]["stages"][0]["observation"]["authority_id"] = "cabol-main"
        with self.subTest(observation_state="observed-local"):
            self.assertEqual(schema.audit_reconciliation(local, auth, final=True), [])
        mutated = copy.deepcopy(row)
        mutated["reconciliation"]["outcomes"]["stages"][0]["observation"]["authority_id"] = "foreign"
        with self.subTest(observation_state="observed-foreign"):
            self.assertTrue(schema.audit_reconciliation(mutated, auth, final=True))

        unobserved = copy.deepcopy(row)
        for stage in unobserved["reconciliation"]["outcomes"]["stages"]:
            stage["observation"] = {"state": "unobserved", "dependency_id": f"execution-{stage['id']}"}
        unobserved["reconciliation"]["outcomes"]["stages"][0]["observation"]["authority_id"] = "cabol-main"
        with self.subTest(observation_state="unobserved-local"):
            self.assertEqual(schema.audit_reconciliation(unobserved, auth), [])
        foreign_unobserved = copy.deepcopy(unobserved)
        foreign_unobserved["reconciliation"]["outcomes"]["stages"][0]["observation"]["authority_id"] = "foreign"
        with self.subTest(observation_state="unobserved-foreign"):
            self.assertTrue(schema.audit_reconciliation(foreign_unobserved, auth))

    def test_open_authority_observation_needs_verified_closure_mapping(self) -> None:
        # Stage 0 may record a truthful open execution obligation.  A later
        # ledger must close it with independently verified evidence while the
        # enrolled source authority remains byte-for-byte unchanged.
        auth = authority()
        for dependency in auth["dependencies"]:
            dependency.update(closure="open", evidence_refs=[])
        refresh_digest(auth)
        authority_bytes = schema.canonical(auth)
        stage0 = outcomes()
        for stage in stage0["stages"]:
            stage["subject"] = "call-1"
        row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": len(b"let x = 1\n"), "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": stage0}}
        with self.subTest(control="stage0-open-unobserved"):
            self.assertEqual(schema.audit_reconciliation(row, auth, final=False), [])
        with self.subTest(control="final-open-unobserved"):
            self.assertTrue(schema.audit_reconciliation(row, auth, final=True))
        observed = outcomes(observed_compile=True)
        for stage in observed["stages"]:
            stage["subject"] = "call-1"
        observed["stages"][0]["observation"] = {"state": "observed", "actual_verdict": "success", "evidence_refs": ["receipt-parse"]}
        observed_row = copy.deepcopy(row)
        observed_row["reconciliation"]["outcomes"] = observed
        with self.subTest(control="observed-without-closure"):
            self.assertTrue(schema.audit_reconciliation(observed_row, auth, final=True))
            self.assertEqual(schema.canonical(auth), authority_bytes)

        mapped_row = copy.deepcopy(observed_row)
        mapped_row["reconciliation"]["dependency_closures"] = [
            {"dependency_id": "execution-parse", "row_id": "shared:src/client.ml", "subject": "call-1", "stage_id": "parse", "phase": "parse", "domain": "source-language", "closure": "closed", "evidence_refs": ["receipt-parse"]},
            {"dependency_id": "execution-compile", "row_id": "shared:src/client.ml", "subject": "call-1", "stage_id": "compile", "phase": "compile", "domain": "source-language", "closure": "closed", "evidence_refs": ["receipt-compile"]},
        ]
        # Desired positive: the verified ledger closure closes the open
        # authority obligation without rewriting the enrolled authority.
        with self.subTest(control="observed-with-verified-closure"):
            self.assertEqual(schema.audit_reconciliation(mapped_row, auth, final=True), [])
            self.assertEqual(schema.canonical(auth), authority_bytes)

        for forged in (
            [{"dependency_id": "execution-parse", "row_id": "shared:src/client.ml", "subject": "call-1", "stage_id": "compile", "phase": "parse", "domain": "source-language", "closure": "closed", "evidence_refs": ["receipt-parse"]}],
            [{"dependency_id": "execution-parse", "row_id": "shared:src/client.ml", "subject": "call-1", "stage_id": "parse", "phase": "parse", "domain": "source-language", "closure": "closed", "evidence_refs": ["receipt-compile"]}],
            [{"dependency_id": "execution-parse", "row_id": "shared:src/client.ml", "subject": "other-call", "stage_id": "parse", "phase": "parse", "domain": "source-language", "closure": "closed", "evidence_refs": ["receipt-parse"]}],
            [{"dependency_id": "execution-parse", "row_id": "shared:src/client.ml", "subject": "call-1", "stage_id": "parse", "phase": "compile", "domain": "source-language", "closure": "closed", "evidence_refs": ["receipt-parse"]}],
        ):
            with self.subTest(forged_closure=forged):
                forged_row = copy.deepcopy(observed_row)
                forged_row["reconciliation"]["dependency_closures"] = forged
                self.assertTrue(schema.audit_reconciliation(forged_row, auth, final=True))
                self.assertEqual(schema.canonical(auth), authority_bytes)

        for label, closure_entries in (
            ("duplicate", mapped_row["reconciliation"]["dependency_closures"] + [copy.deepcopy(mapped_row["reconciliation"]["dependency_closures"][0])]),
            ("foreign", mapped_row["reconciliation"]["dependency_closures"] + [{"dependency_id": "unused-open", "row_id": "shared:src/client.ml", "subject": "call-1", "stage_id": "parse", "phase": "parse", "domain": "source-language", "closure": "open", "evidence_refs": []}]),
        ):
            with self.subTest(closure_extra=label):
                extra_row = copy.deepcopy(mapped_row)
                extra_row["reconciliation"]["dependency_closures"] = closure_entries
                self.assertTrue(schema.audit_reconciliation(extra_row, auth, final=True))
                self.assertEqual(schema.canonical(auth), authority_bytes)

    def test_analysis_open_dependency_cannot_close_with_execution_receipt(self) -> None:
        baseline = authority()
        baseline_value = outcomes(observed_compile=True)
        baseline_value["stages"][0]["observation"] = {"state": "observed", "actual_verdict": "success", "evidence_refs": ["receipt-parse"]}
        baseline_row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": baseline["hosts"][0]["sha256"], "old_bytes": 10, "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": baseline_value}}
        self.assertEqual(schema.audit_reconciliation(baseline_row, baseline, final=True), [])
        auth = authority()
        auth["dependencies"].append({"local_id": "analysis-open", "owner": "controller", "work_package": "stage0", "row_id": "shared:src/client.ml", "subject": "call-1", "stage_id": "parse", "phase": "parse", "evidence_refs": [], "closure": "open", "kind": "analysis"})
        refresh_digest(auth)
        value = outcomes(observed_compile=True)
        for stage in value["stages"]:
            stage["subject"] = "call-1"
        value["stages"][0]["observation"] = {"state": "observed", "actual_verdict": "success", "evidence_refs": ["receipt-parse"]}
        row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": 10, "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": value, "dependency_closures": [{"dependency_id": "analysis-open", "row_id": "shared:src/client.ml", "subject": "call-1", "stage_id": "parse", "phase": "parse", "domain": "source-language", "closure": "closed", "evidence_refs": ["receipt-parse"]}]}}
        self.assertTrue(schema.audit_reconciliation(row, auth, final=True))

    def test_open_input_is_not_closed_by_a_closed_execution_receipt(self) -> None:
        auth = authority()
        value = outcomes(observed_compile=True)
        value["stages"][0]["observation"] = {"state": "observed", "actual_verdict": "success", "evidence_refs": ["receipt-parse"]}
        row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": 10, "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": value}}
        self.assertEqual(schema.audit_reconciliation(row, auth, final=True), [])

        auth["occurrences"][0]["arguments"][0]["resolution"] = {"kind": "open", "dependency_id": "execution-parse"}
        evidence = auth["evidence"][0]
        evidence["input_ref"] = evidence.pop("source_ref")
        raw = json.dumps(
            {key: item for key, item in evidence.items() if key not in {"data", "encoding", "sha256", "bytes"}},
            sort_keys=True,
        ).encode()
        evidence.update(content(raw))
        refresh_digest(auth)
        self.assertTrue(schema.audit_reconciliation(row, auth, final=True))

    def test_multirow_closures_are_row_local(self) -> None:
        auth = authority()
        host_bytes = b"let x = 1\n"
        auth["hosts"].append({"local_id": "physical-host-2", "kind": "physical", "path": "src/second.ml", **content(host_bytes)})
        auth["sources"].append({"local_id": "source-2", **content(b"source-2")})
        second = copy.deepcopy(auth["occurrences"][0])
        second.update(local_id="call-2", row_id="shared:src/second.ml", host_ref="physical-host-2")
        second["arguments"][0]["resolution"] = {"kind": "source", "source_ref": "source-2"}
        second["stages"] = [{**stage, "id": f"{stage['id']}-2", "subject": "call-2", "predicate_ref": f"authority:{stage['id']}-ok-2"} for stage in second["stages"]]
        auth["occurrences"].append(second)
        auth["predicates"].extend([{**predicate, "local_id": f"{predicate['local_id']}-2", "subject": "call-2", "source_ref": "source-2", "source_sha256": auth["sources"][1]["sha256"]} for predicate in auth["predicates"]])
        second_receipts = []
        for receipt in auth["evidence"]:
            clone = copy.deepcopy(receipt)
            clone.update(local_id=f"{receipt['local_id']}-2", subject="call-2", source_ref="source-2", source_sha256=auth["sources"][1]["sha256"], inputs=["source-2"])
            clone["subject_identity"] = {"namespace": "cabol-main", "kind": "occurrence", "local_id": "call-2"}
            clone["input_identities"] = [{"namespace": "cabol-main", "kind": "source", "local_id": "source-2"}]
            clone["facts"] = {key: clone[key] for key in ("subject", "phase", "domain", "actual_verdict", "tool", "inputs")}
            payload = {key: value for key, value in clone.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}}
            clone.update(content(schema.canonical(payload)))
            second_receipts.append(clone)
        auth["evidence"].extend(second_receipts)
        auth["dependencies"] = [{**dependency, "closure": "open", "evidence_refs": []} for dependency in auth["dependencies"]] + [{**dependency, "local_id": f"{dependency['local_id']}-2", "row_id": "shared:src/second.ml", "subject": "call-2", "stage_id": f"{dependency['stage_id']}-2", "closure": "open", "evidence_refs": []} for dependency in auth["dependencies"]]
        refresh_digest(auth)
        self.assertEqual(schema.validate_authority(auth), [])
        first_outcome = outcomes(observed_compile=True)
        for stage in first_outcome["stages"]:
            stage["subject"] = "call-1"
        first_outcome["stages"][0]["observation"] = {"state": "observed", "actual_verdict": "success", "evidence_refs": ["receipt-parse"]}
        first_row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": 10, "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": first_outcome, "dependency_closures": [{"dependency_id": "execution-parse", "row_id": "shared:src/client.ml", "subject": "call-1", "stage_id": "parse", "phase": "parse", "domain": "source-language", "closure": "closed", "evidence_refs": ["receipt-parse"]}, {"dependency_id": "execution-compile", "row_id": "shared:src/client.ml", "subject": "call-1", "stage_id": "compile", "phase": "compile", "domain": "source-language", "closure": "closed", "evidence_refs": ["receipt-compile"]}]}}
        self.assertEqual(schema.audit_reconciliation(first_row, auth, final=True), [])
        second_row = {"id": "shared:src/second.ml", "path": "src/second.ml", "old_sha256": auth["hosts"][1]["sha256"], "old_bytes": 10, "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-2"], "outcomes": {"schema": schema.OUTCOMES_SCHEMA, "stages": [{"id": "parse-2", "phase": "parse", "domain": "source-language", "expectation": {"state": "specified", "verdict": "success", "predicate_ref": "authority:parse-ok-2"}, "observation": {"state": "unobserved", "dependency_id": "execution-parse-2"}}, {"id": "compile-2", "phase": "compile", "domain": "source-language", "expectation": {"state": "specified", "verdict": "success", "predicate_ref": "authority:compile-ok-2"}, "observation": {"state": "unobserved", "dependency_id": "execution-compile-2"}}]}}}
        self.assertTrue(schema.audit_reconciliation(second_row, auth, final=True))

    def test_catalog_loader_requires_complete_foreign_authority_context(self) -> None:
        source = b"test"
        first = authority()
        second = authority()
        first["authority_id"] = "A"
        second["authority_id"] = "B"
        for auth in (first, second):
            auth["languages"] = ["karda"]
            auth["occurrences"][0]["language"] = "karda"
            auth["sinks"][0]["language"] = "karda"
            auth["hosts"][0].update(path="src/karda/review_client.ml", **content(source))
            auth["occurrences"][0]["row_id"] = "karda:src/karda/review_client.ml"
            auth["occurrences"][0]["expression_span"] = {"byte_start": 0, "byte_end": 4}
            auth["occurrences"][0]["arguments"][0]["span"] = {"byte_start": 0, "byte_end": 4}
            for dependency in auth["dependencies"]:
                dependency["row_id"] = "karda:src/karda/review_client.ml"
            auth["census_commit"] = "fixture"
        first["cross_authority_refs"] = [{"local_id": "foreign-source", "authority_id": "B", "target_ref": "source-1", "kind": "source"}]
        first["occurrences"][0]["arguments"][0]["resolution"] = {"kind": "source", "source_ref": "source-1", "authority_id": "B"}
        refresh_digest(first)
        refresh_digest(second)
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "src/karda").mkdir(parents=True)
            (root / "src/karda/review_client.ml").write_bytes(source)
            subprocess.run(["git", "init", "-q", "-b", "master"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "config", "user.email", "fixture@example.invalid"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "config", "user.name", "Fixture"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "add", "src/karda/review_client.ml"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "census"], cwd=root, check=True, timeout=30)
            census = subprocess.run(["git", "rev-parse", "HEAD"], cwd=root, check=True, capture_output=True, text=True, timeout=30).stdout.strip()
            for auth in (first, second):
                auth["census_commit"] = census
                refresh_digest(auth)
            entries = []
            for auth, filename in ((first, "a.json"), (second, "b.json")):
                path = root / filename
                path.write_bytes((json.dumps(auth, sort_keys=True) + "\n").encode())
                entries.append({"authority_id": auth["authority_id"], "schema": schema.AUTHORITY_SCHEMA, "path": filename, "sha256": hashlib.sha256(path.read_bytes()).hexdigest(), "census_commit": census, "languages": ["karda"], "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA, "source_report_sha256": "f" * 64, "review_reference": "fixture"})
            catalog = {"schema": schema.CATALOG_SCHEMA, "entries": entries}
            catalog_path = root / "catalog.json"
            catalog_path.write_bytes((json.dumps(catalog, sort_keys=True) + "\n").encode())
            preflight = root / checker.PREFLIGHT
            preflight.parent.mkdir(parents=True)
            preflight.write_text(json.dumps({"migration_census_commit": census, "controller": {"head": census}}), encoding="utf-8")
            subprocess.run(["git", "add", "."], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "catalog"], cwd=root, check=True, timeout=30)
            with mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")), mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()):
                loaded, errors = checker._load_catalog_authority(root, "A")
                self.assertIsNotNone(loaded)
                self.assertEqual(errors, [])
                for label, authority_id, target_ref in (("missing-authority", "C", "source-1"), ("missing-target", "B", "missing-source")):
                    with self.subTest(foreign_variant=label):
                        mutated = copy.deepcopy(first)
                        mutated["cross_authority_refs"][0].update(authority_id=authority_id, target_ref=target_ref)
                        refresh_digest(mutated)
                        path = root / "a.json"
                        path.write_bytes((json.dumps(mutated, sort_keys=True) + "\n").encode())
                        changed_catalog = copy.deepcopy(catalog)
                        changed_catalog["entries"][0]["sha256"] = hashlib.sha256(path.read_bytes()).hexdigest()
                        catalog_path.write_bytes((json.dumps(changed_catalog, sort_keys=True) + "\n").encode())
                        with mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()):
                            _, variant_errors = checker._load_catalog_authority(root, "A")
                        self.assertTrue(variant_errors)

    def test_complete_enrolled_context_is_validated_before_foreign_resolution(self) -> None:
        context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
        row = {
            "id": context["A"]["occurrences"][0]["row_id"],
            "path": context["A"]["hosts"][0]["path"],
            "old_sha256": context["A"]["hosts"][0]["sha256"],
            "old_bytes": context["A"]["hosts"][0]["bytes"],
            "reconciliation": {
                "schema": schema.RECONCILIATION_SCHEMA, "authority_id": "A",
                "occurrences": ["call"], "outcomes": {
                    "schema": schema.OUTCOMES_SCHEMA,
                    "stages": [{
                        "id": "compile", "phase": "compile", "domain": "source-language",
                        "expectation": {"state": "specified", "verdict": "success", "predicate_ref": "authority:assert-ok"},
                        "observation": {"state": "unobserved", "dependency_id": "execute"},
                    }],
                },
            },
        }
        with self.subTest(context_variant="valid-enrolled-map"):
            self.assertEqual(schema.audit_reconciliation(row, context["A"], trusted_authorities=context), [])

        def checked(label: str, mutate: object) -> None:
            with self.subTest(context_variant=label):
                bad = copy.deepcopy(context)
                mutate(bad)
                for authority_value in bad.values():
                    refresh_digest(authority_value)
                self.assertTrue(schema.audit_reconciliation(row, bad["A"], trusted_authorities=bad))

        checked("mapping-key-authority-ID-disagreement", lambda value: value.update(C=value.pop("B")))
        checked("enrolled-authority-ID-disagreement", lambda value: value["B"].update(authority_id="C"))
        checked("duplicate-enrolled-occurrence", lambda value: value["B"]["occurrences"].append(copy.deepcopy(value["B"]["occurrences"][0])))
        checked("corrupt-enrolled-source-bytes", lambda value: value["B"]["sources"][0].update(data=None))
        checked("missing-enrolled-product-producer", lambda value: value["B"]["products"][0].pop("producer"))

    def test_namespaced_product_graph_requires_typed_qualified_edges(self) -> None:
        def all_errors(context: dict[str, dict[str, object]]) -> list[str]:
            return [
                error
                for authority_value in context.values()
                for error in schema.validate_authority(authority_value, trusted_authorities=context)
            ]

        with tempfile.TemporaryDirectory() as tmp:
            source_path = Path(tmp) / "qualified_graph.ml"
            executable = Path(tmp) / "qualified_graph.exe"
            for product_id in ("plan", "foreign-plan"):
                context, source = qualified_product_graph_fixture(foreign_product_id=product_id)
                source_path.write_bytes(source)
                compiled = subprocess.run(
                    ["ocamlc", "-o", str(executable), str(source_path)],
                    check=False, capture_output=True, text=True, timeout=30,
                )
                with self.subTest(control=f"ocaml-{product_id}"):
                    self.assertEqual(compiled.returncode, 0, compiled.stderr)
                    executed = subprocess.run([str(executable)], check=False, capture_output=True, text=True, timeout=10)
                    self.assertEqual(executed.returncode, 0, executed.stderr)
                with self.subTest(control=f"qualified-{product_id}"):
                    if product_id == "plan":
                        # This is the source-faithful regression for the
                        # local-ID collision that the current graph flattens.
                        self.assertEqual(all_errors(context), [])
                    else:
                        self.assertEqual(all_errors(context), [])

        def checked(label: str, mutate: object, diagnostic: str | None = None) -> None:
            with self.subTest(graph_mutation=label):
                context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
                self.assertEqual(all_errors(context), [], "distinct-ID control must be valid before mutation")
                mutate(context)
                for authority_value in context.values():
                    refresh_digest(authority_value)
                errors = all_errors(context)
                if diagnostic is None:
                    self.assertTrue(errors, label)
                else:
                    self.assertRegex("\n".join(errors), diagnostic)

        def retarget(
            context: dict[str, dict[str, object]],
            authority_id: str,
            host_bytes: bytes,
            sink_name: str,
            call_text: bytes,
            argument_text: bytes,
            resolution: dict[str, object],
        ) -> None:
            authority_value = context[authority_id]
            authority_value["hosts"][0].update(content(host_bytes))
            authority_value["sources"][1].update(content(host_bytes))
            occurrence = authority_value["occurrences"][0]
            occurrence["sink_ref"] = "sink"
            call_start = host_bytes.index(call_text)
            occurrence["expression_span"] = {
                "byte_start": call_start,
                "byte_end": call_start + len(call_text),
            }
            argument_start = host_bytes.index(argument_text, call_start)
            occurrence["arguments"][0].update(
                span={
                    "byte_start": argument_start,
                    "byte_end": argument_start + len(argument_text),
                },
                resolution=resolution,
            )
            authority_value["sinks"][0].update(resolved=sink_name)
            authority_value["predicates"][0].update(
                source_sha256=authority_value["sources"][1]["sha256"],
                assertion=host_bytes.decode().splitlines()[-1],
            )

        def make_qualified_cycle(
            context: dict[str, dict[str, object]],
            retarget_fn: object,
        ) -> None:
            cycle_host = b"let plan = Fixture.transform A.plan\nlet () = assert (Fixture.ok plan)\n"
            retarget_fn(
                context, "B", cycle_host, "Fixture.transform", b"Fixture.transform A.plan", b"A.plan",
                {"kind": "product", "product_ref": "plan", "authority_id": "A", "type": "Fixture.plan"},
            )
            context["B"].setdefault("cross_authority_refs", []).append({
                "local_id": "A-plan", "authority_id": "A", "target_ref": "plan",
                "kind": "product", "type": "Fixture.plan",
            })

        def make_source_qualified(context: dict[str, dict[str, object]]) -> None:
            source_host = b"let plan = Fixture.compile B.input\nlet () = assert (Fixture.ok plan)\n"
            retarget(
                context, "A", source_host, "Fixture.compile", b"Fixture.compile B.input", b"B.input",
                {"kind": "source", "source_ref": "input", "authority_id": "B", "type": "string"},
            )
            context["A"]["cross_authority_refs"] = [{
                "local_id": "B-input", "authority_id": "B", "target_ref": "input",
                "kind": "source", "type": "string",
            }]

        def make_host_qualified(context: dict[str, dict[str, object]]) -> None:
            prepare_qualified_host_context(context)

        def remove_qualified_host(context: dict[str, dict[str, object]]) -> None:
            make_host_qualified(context)
            context["B"]["hosts"][:] = [item for item in context["B"]["hosts"] if item.get("local_id") != "client"]
            context["B"]["producers"] = []
            context["B"]["derivation_proofs"] = []

        def make_longer_cycle(context: dict[str, dict[str, object]]) -> None:
            c = copy.deepcopy(context["B"])
            c["authority_id"] = "C"
            c["hosts"][0]["path"] = "src/c.ml"
            c["occurrences"][0]["row_id"] = "shared:src/c.ml"
            c["dependencies"][0]["row_id"] = "shared:src/c.ml"
            c["products"][0]["local_id"] = "c-plan"
            c_host = b"let c_plan = Fixture.transform A.plan\nlet () = assert (Fixture.ok c_plan)\n"
            c["sources"][1].update(content(c_host))
            c["hosts"][0].update(content(c_host))
            c["occurrences"][0]["arguments"][0].update(
                role="typed-input",
                span={"byte_start": c_host.index(b"A.plan"), "byte_end": c_host.index(b"A.plan") + len(b"A.plan")},
                resolution={"kind": "product", "product_ref": "plan", "authority_id": "A", "type": "Fixture.plan"},
            )
            c["occurrences"][0].update(
                sink_ref="sink",
                expression_span={"byte_start": c_host.index(b"Fixture.transform A.plan"), "byte_end": c_host.index(b"Fixture.transform A.plan") + len(b"Fixture.transform A.plan")},
            )
            c["sinks"][0]["resolved"] = "Fixture.transform"
            c["predicates"][0].update(source_sha256=c["sources"][1]["sha256"], assertion="let () = assert (Fixture.ok c_plan)")
            c["cross_authority_refs"] = [{"local_id": "A-plan", "authority_id": "A", "target_ref": "plan", "kind": "product", "type": "Fixture.plan"}]
            context["C"] = c
            b_host = b"let foreign_plan = Fixture.transform C.c_plan\nlet () = assert (Fixture.ok foreign_plan)\n"
            retarget(context, "B", b_host, "Fixture.transform", b"Fixture.transform C.c_plan", b"C.c_plan", {"kind": "product", "product_ref": "c-plan", "authority_id": "C", "type": "Fixture.plan"})
            context["B"]["cross_authority_refs"] = [{"local_id": "C-plan", "authority_id": "C", "target_ref": "c-plan", "kind": "product", "type": "Fixture.plan"}]

        def make_direct_occurrence_cycle(context: dict[str, dict[str, object]]) -> None:
            host = b"let direct_plan = Fixture.transform direct_plan\nlet () = assert (Fixture.ok direct_plan)\n"
            retarget(context, "A", host, "Fixture.transform", b"Fixture.transform direct_plan", b"direct_plan", {"kind": "product", "product_ref": "direct-plan"})
            constructor = b"Fixture.transform direct_plan"
            constructor_start = host.index(constructor)
            argument_start = host.index(b"direct_plan", constructor_start)
            output = b"Plan"
            context["A"]["content_registry"] = [{"local_id": "direct-output", **content(output)}]
            context["A"]["producers"] = [{
                "local_id": "direct-constructor", "kind": "direct-constructor",
                "source_ref": "host-source", "source_sha256": context["A"]["sources"][1]["sha256"],
                "host_ref": "host", "span": {"byte_start": constructor_start, "byte_end": constructor_start + len(constructor)},
                "type": "Fixture.plan", "output_ref": "direct-output",
                "output_sha256": hashlib.sha256(output).hexdigest(),
                "arguments": [{
                    "role": "typed-input", "index": 0,
                    "span": {"byte_start": argument_start, "byte_end": argument_start + len(b"direct_plan")},
                    "resolution": {"kind": "product", "product_ref": "direct-plan", "type": "Fixture.plan"},
                }],
            }]
            context["A"]["product_proofs"] = [{
                "local_id": "direct-proof", "producer": "direct-constructor", "source_ref": "host-source",
                "source_sha256": context["A"]["sources"][1]["sha256"], "host_ref": "host",
                "constructor_span": {"byte_start": constructor_start, "byte_end": constructor_start + len(constructor)},
                "constructor": constructor.decode(), "type": "Fixture.plan", "output_ref": "direct-output",
                "output_sha256": hashlib.sha256(output).hexdigest(), "owner": "controller", "work_package": "review",
            }]
            context["A"]["products"].append({"local_id": "direct-plan", "type": "Fixture.plan", "direct_construction": {"proof_ref": "direct-proof"}})

        checked(
            "qualified-product-cycle",
            lambda context: make_qualified_cycle(context, retarget),
        )
        checked("qualified-longer-cycle", make_longer_cycle)
        checked("direct-occurrence-proof-cycle", make_direct_occurrence_cycle, "namespaced product provenance contains a cycle")
        checked(
            "ordinary-producer-self-consumption",
            lambda context: retarget(
                context, "B", b"let foreign_plan = Fixture.transform foreign_plan\nlet () = assert (Fixture.ok foreign_plan)\n",
                "Fixture.transform", b"Fixture.transform foreign_plan", b"foreign_plan",
                {"kind": "product", "product_ref": "foreign-plan"},
            ),
        )
        checked(
            "qualified-product-type-mismatch",
            lambda context: (
                context["B"]["products"][0].update(type="Other.plan"),
                context["B"]["sinks"][0].update(result_type="Other.plan"),
            ),
        )
        checked(
            "qualified-reference-kind-mismatch",
            lambda context: context["A"]["cross_authority_refs"][0].update(kind="source"),
        )
        checked(
            "qualified-reference-type-mismatch",
            lambda context: context["A"]["cross_authority_refs"][0].update(type="Other.plan"),
        )
        checked(
            "missing-qualified-authority",
            lambda context: (
                context["A"]["occurrences"][0]["arguments"][0]["resolution"].update(authority_id="missing"),
                context["A"]["cross_authority_refs"][0].update(authority_id="missing"),
            ),
        )
        checked(
            "missing-argument-inventory",
            lambda context: context["B"]["occurrences"][0].pop("arguments"),
        )
        checked(
            "empty-argument-inventory",
            lambda context: context["B"]["occurrences"][0].update(arguments=[]),
        )
        checked(
            "null-argument-inventory",
            lambda context: context["B"]["occurrences"][0].update(arguments=None),
        )
        checked(
            "conflicting-source-alias",
            lambda context: context["B"]["occurrences"][0]["arguments"][0]["resolution"].update(source_id="absent"),
        )
        checked(
            "conflicting-product-registry-alias",
            lambda context: context["A"].update(typed_products=[{"local_id": "plan", "type": "Other.plan", "producer": "other"}]),
        )
        checked(
            "conflicting-product-type-alias",
            lambda context: context["B"]["products"][0].update(result_type="Other.plan"),
        )
        checked(
            "conflicting-product-ID-alias",
            lambda context: context["B"]["products"][0].update(id="other-plan"),
        )
        checked(
            "conflicting-product-reference-alias",
            lambda context: context["A"]["occurrences"][0]["arguments"][0]["resolution"].update(product_id="other-plan"),
        )
        checked(
            "conflicting-host-reference-alias",
            lambda context: context["B"]["occurrences"][0].update(host_id="other-host"),
        )
        checked(
            "conflicting-producer-alias",
            lambda context: context["A"]["products"][0].update(producer_occurrence_id="other-call"),
        )
        with self.subTest(qualified_reference="source-positive"):
            context, source = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
            make_source_qualified(context)
            for authority_value in context.values():
                refresh_digest(authority_value)
            self.assertEqual(all_errors(context), [])
            with tempfile.TemporaryDirectory() as tmp:
                source_path = Path(tmp) / "qualified_source.ml"
                executable = Path(tmp) / "qualified_source.exe"
                module = base64.b64decode(context["B"]["sources"][2]["data"], validate=True)
                b_host = base64.b64decode(context["B"]["hosts"][0]["data"], validate=True)
                a_host = base64.b64decode(context["A"]["hosts"][0]["data"], validate=True)
                source_path.write_bytes(module + b"module B = struct\n" + b_host + b"end\nmodule A = struct\n" + a_host + b"end\n")
                compiled = subprocess.run(["ocamlc", "-o", str(executable), str(source_path)], check=False, capture_output=True, text=True, timeout=30)
                self.assertEqual(compiled.returncode, 0, compiled.stderr)
                executed = subprocess.run([str(executable)], check=False, capture_output=True, text=True, timeout=10)
                self.assertEqual(executed.returncode, 0, executed.stderr)
        with self.subTest(qualified_reference="host-positive"):
            context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
            make_host_qualified(context)
            for authority_value in context.values():
                refresh_digest(authority_value)
            self.assertEqual(all_errors(context), [])
            with tempfile.TemporaryDirectory() as tmp:
                source_path = Path(tmp) / "qualified_host.ml"
                executable = Path(tmp) / "qualified_host.exe"
                module = base64.b64decode(context["B"]["sources"][2]["data"], validate=True)
                b_host = base64.b64decode(context["B"]["hosts"][0]["data"], validate=True)
                a_host = base64.b64decode(context["A"]["hosts"][0]["data"], validate=True)
                source_path.write_bytes(module + b"module B = struct\n" + b_host + b"end\nmodule A = struct\n" + a_host + b"end\n")
                compiled = subprocess.run(["ocamlc", "-o", str(executable), str(source_path)], check=False, capture_output=True, text=True, timeout=30)
                self.assertEqual(compiled.returncode, 0, compiled.stderr)
                executed = subprocess.run([str(executable)], check=False, capture_output=True, text=True, timeout=10)
                self.assertEqual(executed.returncode, 0, executed.stderr)
        checked(
            "wrong-qualified-host-target",
            lambda context: (
                make_host_qualified(context),
                context["A"]["occurrences"][0]["arguments"][0]["resolution"].update(host_ref="missing"),
            ),
        )
        checked(
            "qualified-host-local-shadow",
            remove_qualified_host,
        )
        checked(
            "qualified-host-kind-mismatch",
            lambda context: (
                make_host_qualified(context),
                context["A"]["cross_authority_refs"][0].update(kind="product"),
            ),
        )
        checked(
            "conflicting-argument-role-alias",
            lambda context: context["B"]["occurrences"][0].update(argument_roles=[]),
        )
        checked(
            "conflicting-sink-registry-alias",
            lambda context: context["B"].update(sink_registry=[{"local_id": "sink", "resolved": "Other.call", "language": "cabol", "result_type": "Other"}]),
        )
        checked(
            "conflicting-evidence-registry-alias",
            lambda context: context["B"].update(evidence_registry=[{"local_id": "foreign-evidence"}]),
        )
        checked(
            "conflicting-dependency-registry-alias",
            lambda context: context["B"].update(obligations=[{"local_id": "foreign-dependency"}]),
        )
        checked(
            "conflicting-reason-registry-alias",
            lambda context: context["B"].update(reason_registry=[{"local_id": "foreign-reason"}]),
        )
        checked(
            "conflicting-registry-digest-alias",
            lambda context: context["B"].update(registry_sha256="0" * 64),
        )

    def test_public_cli_uses_namespaced_graph_context(self) -> None:
        def run_case(product_id: str, mutation: object | None = None) -> int:
            context, combined = qualified_product_graph_fixture(foreign_product_id=product_id)
            shared_path = "src/backend/compile.ml"
            for name, authority_value in context.items():
                host_content = content(combined)
                authority_value["hosts"][0].update(path=shared_path, **host_content)
                authority_value["sources"][1].update(host_content)
                authority_value["occurrences"][0]["row_id"] = f"shared:{shared_path}"
                if name == "B":
                    call_text, argument_text = b"Fixture.compile input", b"input"
                else:
                    foreign_variable = product_id.replace("-", "_")
                    call_text, argument_text = f"Fixture.transform B.{foreign_variable}".encode(), f"B.{foreign_variable}".encode()
                call_start = combined.index(call_text)
                argument_start = combined.index(argument_text, call_start)
                occurrence = authority_value["occurrences"][0]
                occurrence["expression_span"] = {"byte_start": call_start, "byte_end": call_start + len(call_text)}
                occurrence["arguments"][0]["span"] = {"byte_start": argument_start, "byte_end": argument_start + len(argument_text)}
                for dependency in authority_value["dependencies"]:
                    dependency["row_id"] = f"shared:{shared_path}"
                authority_value["predicates"][0]["source_sha256"] = authority_value["sources"][1]["sha256"]
                refresh_digest(authority_value)
            if mutation is not None:
                replacement = mutation(context, combined)
                if isinstance(replacement, bytes):
                    combined = replacement
                    for authority_value in context.values():
                        authority_value["hosts"][0].update(content(combined))
                        authority_value["sources"][1].update(content(combined))
                        authority_value["predicates"][0]["source_sha256"] = authority_value["sources"][1]["sha256"]
                for authority_value in context.values():
                    refresh_digest(authority_value)
            with tempfile.TemporaryDirectory() as tmp:
                root = Path(tmp)
                (root / shared_path).parent.mkdir(parents=True)
                (root / shared_path).write_bytes(combined)
                subprocess.run(["git", "init", "-q", "-b", "master"], cwd=root, check=True, timeout=30)
                subprocess.run(["git", "config", "user.email", "fixture@example.invalid"], cwd=root, check=True, timeout=30)
                subprocess.run(["git", "config", "user.name", "Fixture"], cwd=root, check=True, timeout=30)
                subprocess.run(["git", "add", shared_path], cwd=root, check=True, timeout=30)
                subprocess.run(["git", "commit", "-qm", "census source"], cwd=root, check=True, timeout=30)
                census = subprocess.run(["git", "rev-parse", "HEAD"], cwd=root, check=True, capture_output=True, text=True, timeout=30).stdout.strip()
                for authority_value in context.values():
                    authority_value["census_commit"] = census
                    refresh_digest(authority_value)
                entries = []
                pending_authorities = {}
                for name in ("A", "B"):
                    authority_path = root / f"{name.lower()}.json"
                    raw = (json.dumps(context[name], sort_keys=True) + "\n").encode()
                    pending_authorities[authority_path] = raw
                    entries.append({
                        "authority_id": name, "schema": schema.AUTHORITY_SCHEMA,
                        "path": authority_path.name, "sha256": hashlib.sha256(raw).hexdigest(),
                        "census_commit": census, "languages": ["cabol"],
                        "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
                        "source_report_sha256": "e" * 64, "review_reference": "fixture",
                    })
                catalog = {"schema": schema.CATALOG_SCHEMA, "entries": entries}
                catalog_path = root / "catalog.json"
                catalog_raw = (json.dumps(catalog, sort_keys=True) + "\n").encode()
                preflight = root / checker.PREFLIGHT
                preflight.parent.mkdir(parents=True)
                preflight.write_text(json.dumps({"migration_census_commit": census, "controller": {"head": census}}), encoding="utf-8")
                expected = _fixture_census_document(checker, root, catalog_path, catalog_raw)
                for path, raw in pending_authorities.items():
                    path.write_bytes(raw)
                catalog_path.write_bytes(catalog_raw)
                subprocess.run(["git", "add", "."], cwd=root, check=True, timeout=30)
                subprocess.run(["git", "commit", "-qm", "trusted graph catalog"], cwd=root, check=True, timeout=30)
                expected["occurrence_authority_catalog_path"] = "catalog.json"
                expected["occurrence_authority_catalog_sha256"] = hashlib.sha256(catalog_path.read_bytes()).hexdigest()
                expected["occurrence_authorities"] = [{
                    key: entry[key]
                    for key in ("authority_id", "path", "sha256", "schema", "languages", "required_reconciliation_schema")
                } for entry in entries]
                row = next(row for row in expected["rows"] if row["id"] == f"shared:{shared_path}")
                row["reconciliations"] = []
                for name in ("A", "B"):
                    stage = context[name]["occurrences"][0]["stages"][0]
                    row["reconciliations"].append({
                        "schema": schema.RECONCILIATION_SCHEMA,
                        "authority_id": name,
                        "occurrences": ["call"],
                        "outcomes": {"schema": schema.OUTCOMES_SCHEMA, "stages": [{
                            "id": stage["id"], "phase": stage["phase"], "domain": stage["domain"],
                            "expectation": {"state": "specified", "verdict": "success", "predicate_ref": "authority:assert-ok"},
                            "observation": {"state": "unobserved", "dependency_id": "execute"},
                        }]},
                    })
                row.update({
                    "baseline_status": "measured",
                    "old_public_route": "fixture route",
                    "public_invocation": "fixture invocation",
                    "purpose": "SPENDING",
                    "abi": "Plutus V3",
                    "behavior": "fixture behavior",
                    "required_features_basis": "fixture source review",
                    "baseline_evidence": [
                        {"kind": "git-blob", "reference": f"git:{census}:{shared_path}"},
                        {"kind": "source-review", "reference": "fixture"},
                    ],
                    "review": [{"kind": "review", "reference": "fixture"}],
                })
                ledger_path = root / checker.LEDGER
                ledger_path.parent.mkdir(parents=True, exist_ok=True)
                ledger_path.write_bytes(checker._encoded(expected))
                catalog_hash = hashlib.sha256(catalog_path.read_bytes()).hexdigest()
                with mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")), mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", catalog_hash):
                    return checker.main(["--repo", str(root), "--stage0-audit"])

        with self.subTest(cli_control="same-local-ID-qualified-product"):
            self.assertEqual(run_case("plan"), 0)
        with self.subTest(cli_control="distinct-local-ID-qualified-product"):
            self.assertEqual(run_case("foreign-plan"), 0)

        def wrong_type(context: dict[str, dict[str, object]], _combined: bytes) -> None:
            context["B"]["products"][0]["type"] = "Other.plan"
            context["B"]["sinks"][0]["result_type"] = "Other.plan"

        def product_cycle(context: dict[str, dict[str, object]], _combined: bytes) -> None:
            context["B"]["products"][0]["dependencies"] = [context["B"]["products"][0]["local_id"]]

        def foreign_product_cycle(context: dict[str, dict[str, object]], _combined: bytes) -> bytes:
            module = base64.b64decode(context["B"]["sources"][2]["data"], validate=True)
            b_host = b"let foreign_plan = Fixture.transform A.plan\nlet () = assert (Fixture.ok foreign_plan)\n"
            a_host = b"let plan = Fixture.transform B.foreign_plan\nlet () = assert (Fixture.ok plan)\n"
            replacement = module + b"module B = struct\n" + b_host + b"end\nmodule A = struct\n" + a_host + b"end\n"
            b_call = b"Fixture.transform A.plan"
            b_argument = b"A.plan"
            b_call_start = replacement.index(b_call)
            b_argument_start = replacement.index(b_argument, b_call_start)
            context["B"]["occurrences"][0].update(
                sink_ref="sink",
                expression_span={"byte_start": b_call_start, "byte_end": b_call_start + len(b_call)},
                arguments=[{
                    "role": "typed-input", "index": 0,
                    "span": {"byte_start": b_argument_start, "byte_end": b_argument_start + len(b_argument)},
                    "resolution": {"kind": "product", "product_ref": "plan", "authority_id": "A", "type": "Fixture.plan"},
                }],
            )
            context["B"]["sinks"][0]["resolved"] = "Fixture.transform"
            context["B"]["cross_authority_refs"] = [{
                "local_id": "A-plan", "authority_id": "A", "target_ref": "plan",
                "kind": "product", "type": "Fixture.plan",
            }]
            a_call = b"Fixture.transform B.foreign_plan"
            a_argument = b"B.foreign_plan"
            a_call_start = replacement.index(a_call)
            a_argument_start = replacement.index(a_argument, a_call_start)
            context["A"]["occurrences"][0].update(
                expression_span={"byte_start": a_call_start, "byte_end": a_call_start + len(a_call)},
                arguments=[{
                    "role": "typed-input", "index": 0,
                    "span": {"byte_start": a_argument_start, "byte_end": a_argument_start + len(a_argument)},
                    "resolution": {"kind": "product", "product_ref": "foreign-plan", "authority_id": "B", "type": "Fixture.plan"},
                }],
            )
            return replacement

        with self.subTest(cli_negative="qualified-product-type"):
            self.assertNotEqual(run_case("foreign-plan", wrong_type), 0)
        with self.subTest(cli_negative="qualified-product-cycle"):
            self.assertNotEqual(run_case("foreign-plan", product_cycle), 0)
        with self.subTest(cli_negative="foreign-product-cycle"):
            self.assertNotEqual(run_case("foreign-plan", foreign_product_cycle), 0)

    def test_observed_qualified_input_receipts_preserve_namespace_and_kind(self) -> None:
        def receipt_for(
            authority_value: dict[str, object],
            input_ref: str,
            identity: dict[str, str],
            *,
            source_ref: str | None = None,
            source_authority: dict[str, object] | None = None,
            input_sha256: str | None = None,
        ) -> dict[str, object]:
            record: dict[str, object] = {
                "receipt_schema": schema.RECEIPT_SCHEMA,
                "kind": "receipt",
                "trusted": True,
                "local_id": "observed-receipt",
                "subject": "call",
                "phase": "compile",
                "domain": "source-language",
                "actual_verdict": "success",
                "tool": "fixture-compiler",
                "inputs": [input_ref],
                "input_identities": [identity],
                "subject_identity": {"namespace": authority_value["authority_id"], "kind": "occurrence", "local_id": "call"},
            }
            if source_ref is not None:
                record["source_ref"] = source_ref
                owner = source_authority if source_authority is not None else authority_value
                record["source_sha256"] = next(item["sha256"] for item in owner["sources"] if item["local_id"] == source_ref)
            else:
                record["input_ref"] = input_ref
            if input_sha256 is not None:
                record["input_sha256"] = input_sha256
            record["facts"] = {key: record[key] for key in ("subject", "phase", "domain", "actual_verdict", "tool", "inputs")}
            payload = {key: value for key, value in record.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}}
            record.update(content(schema.canonical(payload)))
            return record

        def reseal_receipt(record: dict[str, object]) -> None:
            payload = {key: value for key, value in record.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}}
            record.update(content(schema.canonical(payload)))

        def observed_row(authority_value: dict[str, object], receipt: dict[str, object]) -> dict[str, object]:
            authority_value["evidence"] = [receipt]
            authority_value["dependencies"][0].update(closure="closed", evidence_refs=[receipt["local_id"]])
            refresh_digest(authority_value)
            stage = authority_value["occurrences"][0]["stages"][0]
            result = {
                "schema": schema.OUTCOMES_SCHEMA,
                "stages": [{
                    "id": stage["id"], "phase": stage["phase"], "domain": stage["domain"],
                    "expectation": {"state": "specified", "verdict": "success", "predicate_ref": "authority:assert-ok"},
                    "observation": {"state": "observed", "actual_verdict": "success", "evidence_refs": [receipt["local_id"]]},
                }],
            }
            return {
                "id": authority_value["occurrences"][0]["row_id"],
                "path": authority_value["hosts"][0]["path"],
                "old_sha256": authority_value["hosts"][0]["sha256"],
                "old_bytes": authority_value["hosts"][0]["bytes"],
                "owner": "controller",
                "reconciliation": {
                    "schema": schema.RECONCILIATION_SCHEMA,
                    "authority_id": authority_value["authority_id"],
                    "occurrences": ["call"],
                    "outcomes": result,
                },
            }

        context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
        local_receipt = receipt_for(
            context["B"], "input",
            {"namespace": "B", "kind": "source", "local_id": "input"},
            source_ref="input",
        )
        for authority_value in context.values():
            refresh_digest(authority_value)
        context["B"]["dependencies"][0].update(closure="closed", evidence_refs=["observed-receipt"])
        refresh_digest(context["B"])
        with self.subTest(receipt_input="local-source"):
            self.assertEqual(schema.audit_reconciliation(observed_row(context["B"], local_receipt), context["B"], final=True, trusted_authorities=context), [])
        with self.subTest(receipt_input="missing-source-ref"):
            bad_context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
            bad_receipt = receipt_for(
                bad_context["B"], "input",
                {"namespace": "B", "kind": "source", "local_id": "input"},
                source_ref="input",
            )
            bad_receipt["source_ref"] = "missing"
            reseal_receipt(bad_receipt)
            bad_context["B"]["dependencies"][0].update(closure="closed", evidence_refs=["observed-receipt"])
            refresh_digest(bad_context["B"])
            self.assertTrue(schema.audit_reconciliation(observed_row(bad_context["B"], bad_receipt), bad_context["B"], final=True, trusted_authorities=bad_context))

        context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
        prepare_qualified_source_context(context)
        for authority_value in context.values():
            refresh_digest(authority_value)
        foreign_source_receipt = receipt_for(
            context["A"], "input",
            {"namespace": "B", "kind": "source", "local_id": "input"},
            source_ref="input", source_authority=context["B"],
        )
        context["A"]["dependencies"][0].update(closure="closed", evidence_refs=["observed-receipt"])
        refresh_digest(context["A"])
        with self.subTest(receipt_input="foreign-source"):
            self.assertEqual(schema.audit_reconciliation(observed_row(context["A"], foreign_source_receipt), context["A"], final=True, trusted_authorities=context), [])
        with self.subTest(receipt_input="same-id-local-source"):
            bad_context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
            prepare_qualified_source_context(bad_context)
            bad_receipt = receipt_for(
                bad_context["A"], "input",
                {"namespace": "A", "kind": "source", "local_id": "input"},
            )
            bad_context["A"]["dependencies"][0].update(closure="closed", evidence_refs=["observed-receipt"])
            refresh_digest(bad_context["A"])
            self.assertTrue(schema.audit_reconciliation(observed_row(bad_context["A"], bad_receipt), bad_context["A"], final=True, trusted_authorities=bad_context))
        with self.subTest(receipt_input="foreign-source-bytes-mutated"):
            bad_context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
            prepare_qualified_source_context(bad_context)
            bad_receipt = receipt_for(
                bad_context["A"], "input",
                {"namespace": "B", "kind": "source", "local_id": "input"},
                source_ref="input", source_authority=bad_context["B"],
            )
            bad_context["B"]["sources"][0].update(content(b"forged foreign source"))
            bad_context["A"]["dependencies"][0].update(closure="closed", evidence_refs=["observed-receipt"])
            refresh_digest(bad_context["B"])
            refresh_digest(bad_context["A"])
            self.assertTrue(schema.audit_reconciliation(observed_row(bad_context["A"], bad_receipt), bad_context["A"], final=True, trusted_authorities=bad_context))

        context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
        foreign_product_receipt = receipt_for(
            context["A"], "foreign-plan",
            {"namespace": "B", "kind": "product", "local_id": "foreign-plan"},
        )
        refresh_digest(context["A"])
        context["A"]["dependencies"][0].update(closure="closed", evidence_refs=["observed-receipt"])
        refresh_digest(context["A"])
        with self.subTest(receipt_input="foreign-product"):
            self.assertEqual(schema.audit_reconciliation(observed_row(context["A"], foreign_product_receipt), context["A"], final=True, trusted_authorities=context), [])
        with self.subTest(receipt_input="missing-product-ref"):
            bad_context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
            bad_receipt = receipt_for(
                bad_context["A"], "foreign-plan",
                {"namespace": "B", "kind": "product", "local_id": "foreign-plan"},
            )
            bad_receipt["input_ref"] = "missing"
            reseal_receipt(bad_receipt)
            bad_context["A"]["dependencies"][0].update(closure="closed", evidence_refs=["observed-receipt"])
            refresh_digest(bad_context["A"])
            self.assertTrue(schema.audit_reconciliation(observed_row(bad_context["A"], bad_receipt), bad_context["A"], final=True, trusted_authorities=bad_context))
        for label, identity in (
            ("same-id-local-product", {"namespace": "A", "kind": "product", "local_id": "foreign-plan"}),
            ("foreign-kind-source", {"namespace": "B", "kind": "source", "local_id": "foreign-plan"}),
        ):
            with self.subTest(receipt_input=label):
                bad_context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
                if label == "same-id-local-product":
                    bad_context["A"]["products"].append({
                        "local_id": "foreign-plan", "type": "Fixture.plan", "producer": "call",
                    })
                bad_receipt = receipt_for(bad_context["A"], "foreign-plan", identity)
                bad_context["A"]["dependencies"][0].update(closure="closed", evidence_refs=["observed-receipt"])
                refresh_digest(bad_context["A"])
                self.assertTrue(schema.audit_reconciliation(observed_row(bad_context["A"], bad_receipt), bad_context["A"], final=True, trusted_authorities=bad_context))

        context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
        prepare_qualified_host_context(context)
        refresh_digest(context["B"])
        refresh_digest(context["A"])
        host_receipt = receipt_for(
            context["A"], "client",
            {"namespace": "B", "kind": "host", "local_id": "client"},
            input_sha256=context["B"]["hosts"][-1]["sha256"],
        )
        context["A"]["dependencies"][0].update(closure="closed", evidence_refs=["observed-receipt"])
        refresh_digest(context["A"])
        with self.subTest(receipt_input="foreign-host"):
            self.assertEqual(schema.audit_reconciliation(observed_row(context["A"], host_receipt), context["A"], final=True, trusted_authorities=context), [])
        with self.subTest(receipt_input="missing-host-ref"):
            bad_context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
            prepare_qualified_host_context(bad_context)
            bad_receipt = receipt_for(
                bad_context["A"], "client",
                {"namespace": "B", "kind": "host", "local_id": "client"},
            )
            bad_receipt["input_ref"] = "missing"
            reseal_receipt(bad_receipt)
            bad_context["A"]["dependencies"][0].update(closure="closed", evidence_refs=["observed-receipt"])
            refresh_digest(bad_context["B"])
            refresh_digest(bad_context["A"])
            self.assertTrue(schema.audit_reconciliation(observed_row(bad_context["A"], bad_receipt), bad_context["A"], final=True, trusted_authorities=bad_context))
        with self.subTest(receipt_input="foreign-host-bytes-mutated"):
            bad_context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
            prepare_qualified_host_context(bad_context)
            bad_receipt = receipt_for(
                bad_context["A"], "client",
                {"namespace": "B", "kind": "host", "local_id": "client"},
                input_sha256=bad_context["B"]["hosts"][-1]["sha256"],
            )
            bad_context["B"]["hosts"][-1].update(content(b"let x = 9\n"))
            bad_context["A"]["dependencies"][0].update(closure="closed", evidence_refs=["observed-receipt"])
            refresh_digest(bad_context["B"])
            refresh_digest(bad_context["A"])
            self.assertTrue(schema.audit_reconciliation(observed_row(bad_context["A"], bad_receipt), bad_context["A"], final=True, trusted_authorities=bad_context))
        with self.subTest(receipt_input="local-host"):
            local_context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
            prepare_qualified_host_context(local_context, foreign=False)
            local_receipt = receipt_for(
                local_context["A"], "client",
                {"namespace": "A", "kind": "host", "local_id": "client"},
                input_sha256=local_context["A"]["hosts"][-1]["sha256"],
            )
            local_context["A"]["dependencies"][0].update(closure="closed", evidence_refs=["observed-receipt"])
            refresh_digest(local_context["B"])
            refresh_digest(local_context["A"])
            self.assertEqual(schema.audit_reconciliation(observed_row(local_context["A"], local_receipt), local_context["A"], final=True, trusted_authorities=local_context), [])
        with self.subTest(receipt_input="local-product"):
            local_product_auth, local_product_row = runtime_authority_fixture()
            self.assertEqual(schema.audit_reconciliation(local_product_row, local_product_auth, final=True), [])

    def test_projection_is_a_trusted_source_bound_declaration(self) -> None:
        auth = authority()
        auth["products"] = [{
            "local_id": "p1",
            "type": "Invented.Field",
            "producer": "call-1",
            "projection": {
                "projection_ref": "plan-field",
                "field": "nonexistent",
                "source_type": "Plan",
                "type": "Invented.Field",
            },
        }]
        refresh_digest(auth)
        self.assertTrue(schema.validate_authority(auth))

    def test_virtual_host_derivation_requires_replay_or_trusted_proof(self) -> None:
        auth = authority()
        auth["hosts"].append({
            "local_id": "virtual",
            "kind": "virtual",
            **content(b"let y = 2\n"),
            "origin": "physical-host",
            "derivation": {"op": "invented_transform"},
        })
        refresh_digest(auth)
        self.assertTrue(schema.validate_authority(auth))

    def test_virtual_host_accepts_only_exact_enrolled_sidecar_proof(self) -> None:
        auth = authority()
        output = b"let y = 2\n"
        auth["hosts"].append({
            "local_id": "virtual",
            "kind": "virtual",
            **content(output),
            "origin": "physical-host",
            "derivation": {"op": "sidecar-proof", "proof_ref": "proof-1"},
        })
        auth["producers"] = [{"local_id": "cabol-sidecar", "kind": "language-sidecar", "source_ref": "source-1", "host_ref": "physical-host", "output_host": "virtual"}]
        auth["derivation_proofs"] = [{
            "local_id": "proof-1",
            "origin_host": "physical-host",
            "output_host": "virtual",
            "input_sha256": auth["hosts"][0]["sha256"],
            "output_sha256": hashlib.sha256(output).hexdigest(),
            "producer": "cabol-sidecar",
            "owner": "controller",
            "work_package": "stage0",
        }]
        refresh_digest(auth)
        self.assertEqual(schema.validate_authority(auth), [])
        auth["derivation_proofs"][0]["output_sha256"] = auth["hosts"][0]["sha256"]
        refresh_digest(auth)
        self.assertTrue(schema.validate_authority(auth))

    def test_multiple_namespaced_authorities_can_share_one_row(self) -> None:
        first = authority()
        second = copy.deepcopy(first)
        second["authority_id"] = "cabol-secondary"
        row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": first["hosts"][0]["sha256"], "old_bytes": first["hosts"][0]["bytes"], "reconciliations": [
            {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": outcomes()},
            {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-secondary", "occurrences": ["call-1"], "outcomes": outcomes()},
        ]}
        self.assertEqual(schema.audit_document({"rows": [row]}, {"cabol-main": first, "cabol-secondary": second}), [])

    def test_all_language_namespaces_and_mixed_shared_row_are_supported(self) -> None:
        authorities: dict[str, dict[str, object]] = {}
        for language in ("adabasic", "cabol", "cardalog", "karda", "pascard"):
            auth = authority()
            auth["authority_id"] = language
            auth["languages"] = [language]
            auth["sinks"][0]["language"] = language
            auth["occurrences"][0]["language"] = language
            refresh_digest(auth)
            self.assertEqual(schema.validate_authority(auth), [])
            authorities[language] = auth
        row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": authority()["hosts"][0]["sha256"], "old_bytes": 10, "reconciliations": [
            {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": language, "occurrences": ["call-1"], "outcomes": outcomes()}
            for language in authorities
        ]}
        self.assertEqual(schema.audit_document({"rows": [row]}, authorities), [])

    def test_multi_argument_source_and_product_resolutions_remain_distinct(self) -> None:
        auth = authority()
        host_bytes = (
            b'let source = "source"\n'
            b'let origin = "origin"\n'
            b"let product = Fixture.make_plan origin\n"
            b"let combined = Fixture.combine source origin product\n"
        )
        fixture_module = (
            b"module Fixture = struct\n"
            b"  type plan = Plan of string\n"
            b"  let make_plan (value : string) : plan = Plan value\n"
            b"  let combine (_ : string) (_ : string) (value : plan) : plan = value\n"
            b"end\n"
        )
        auth["hosts"][0].update(content(host_bytes))
        auth["sinks"][0].update(resolved="Fixture.combine", result_type="Fixture.plan")
        auth["sources"] = [
            {"local_id": "source-1", "kind": "program-source", **content(b"source")},
            {"local_id": "source-2", "kind": "program-source", **content(b"origin")},
            {"local_id": "fixture-module", "kind": "fixture-module", **content(fixture_module)},
            {"local_id": "host-source", "kind": "host-assertion", **content(host_bytes)},
        ]
        call = b"Fixture.combine source origin product"
        call_start = host_bytes.index(call)
        product_call = b"Fixture.make_plan origin"
        product_start = host_bytes.index(product_call)
        source_start = host_bytes.index(b"source", call_start)
        origin_start = host_bytes.index(b"origin", call_start)
        product_arg_start = host_bytes.index(b"product", call_start)
        auth["occurrences"][0].update(
            expression_span={"byte_start": call_start, "byte_end": call_start + len(call)},
            arguments=[
                {"role": "source", "index": 0, "span": {"byte_start": source_start, "byte_end": source_start + 6}, "resolution": {"kind": "source", "source_ref": "source-1"}},
                {"role": "source-origin", "index": 1, "span": {"byte_start": origin_start, "byte_end": origin_start + 6}, "resolution": {"kind": "source", "source_ref": "source-2"}},
                {"role": "typed-input", "index": 2, "span": {"byte_start": product_arg_start, "byte_end": product_arg_start + 7}, "resolution": {"kind": "product", "product_ref": "product-1", "type": "Fixture.plan"}},
            ],
        )
        auth["products"] = [{"local_id": "product-1", "type": "Fixture.plan", "direct_construction": {"proof_ref": "product-proof-1"}}]
        auth["content_registry"] = [{"local_id": "product-output", "kind": "typed-data", "type": "Fixture.plan", **content(b"product-1")}]
        auth["producers"] = [{"local_id": "fixture-constructor", "kind": "language-sidecar", "source_ref": "host-source", "source_sha256": auth["sources"][-1]["sha256"], "host_ref": "physical-host", "span": {"byte_start": product_start, "byte_end": product_start + len(product_call)}, "type": "Fixture.plan", "output_ref": "product-output", "output_sha256": hashlib.sha256(b"product-1").hexdigest(), "arguments": [{"role": "source", "index": 0, "span": {"byte_start": product_start + len(b"Fixture.make_plan "), "byte_end": product_start + len(product_call)}, "resolution": {"kind": "source", "source_ref": "source-2"}}]}]
        auth["product_proofs"] = [{"local_id": "product-proof-1", "producer": "fixture-constructor", "source_ref": "host-source", "source_sha256": auth["sources"][-1]["sha256"], "host_ref": "physical-host", "constructor_span": {"byte_start": product_start, "byte_end": product_start + len(product_call)}, "constructor": product_call.decode(), "type": "Fixture.plan", "output_ref": "product-output", "output_sha256": hashlib.sha256(b"product-1").hexdigest(), "owner": "controller", "work_package": "stage0"}]
        for predicate in auth["predicates"]:
            predicate.update(source_ref="source-1", source_sha256=auth["sources"][0]["sha256"])
        auth["evidence"] = []
        auth["dependencies"] = []
        auth["occurrences"][0]["stages"] = []
        auth["reasons"] = []
        refresh_digest(auth)
        self.assertEqual(schema.validate_authority(auth), [])

        def compile_authority(value: dict[str, object]) -> subprocess.CompletedProcess[str]:
            sources = {item["local_id"]: item for item in value["sources"]}
            module = base64.b64decode(sources["fixture-module"]["data"])
            host = base64.b64decode(sources["host-source"]["data"])
            occurrence = value["occurrences"][0]
            sink = next(item for item in value["sinks"] if item["local_id"] == occurrence["sink_ref"])
            expr_span = occurrence["expression_span"]
            expression = host[expr_span["byte_start"]:expr_span["byte_end"]]
            arguments = occurrence["arguments"]

            def application_arguments(span, callee, inputs):
                selected = [host[item["span"]["byte_start"]:item["span"]["byte_end"]] for item in inputs]
                position = span["byte_start"] + len(callee) + 1
                for index, (item, raw) in enumerate(zip(inputs, selected)):
                    self.assertEqual(item["index"], index)
                    self.assertEqual(
                        item["span"], {"byte_start": position, "byte_end": position + len(raw)},
                        f"argument position {index} must identify this application",
                    )
                    position += len(raw) + 1
                self.assertEqual(position - 1, span["byte_end"], "argument positions must end with this application")
                self.assertEqual(host[span["byte_start"]:span["byte_end"]], callee + b" " + b" ".join(selected))
                return selected

            arg_bytes = application_arguments(expr_span, sink["resolved"].encode(), arguments)
            direct = value["products"][0]["direct_construction"]
            proof = next(item for item in value["product_proofs"] if item["local_id"] == direct["proof_ref"])
            producer = next(item for item in value["producers"] if item["local_id"] == proof["producer"])
            constructor_span = producer["span"]
            constructor = host[constructor_span["byte_start"]:constructor_span["byte_end"]]
            self.assertEqual(proof["constructor_span"], constructor_span)
            self.assertEqual(proof["constructor"].encode(), constructor)
            application_arguments(constructor_span, constructor.split(b" ", 1)[0], producer["arguments"])

            # This fixture has exactly two plain string bindings followed by
            # the product and consumer bindings. Keep this check specific to
            # that host; it is not a general OCaml source resolver.
            declarations = host.splitlines()
            self.assertEqual(len(declarations), 4)
            source_bindings = {}
            for declaration in declarations[:2]:
                binding = re.fullmatch(rb'let ([a-z][a-z0-9_]*) = "([^"\\]*)"', declaration)
                self.assertIsNotNone(binding, "fixture source binding must be a plain string literal")
                name, literal = binding.groups()
                self.assertNotIn(name, source_bindings, "fixture source bindings must be distinct")
                source_bindings[name] = literal
            self.assertEqual(declarations[2:], [b"let " + arg_bytes[2] + b" = " + constructor, b"let combined = " + expression])
            for argument in arguments + producer["arguments"]:
                resolution = argument["resolution"]
                if resolution["kind"] == "source":
                    source = sources[resolution["source_ref"]]
                    span = argument["span"]
                    name = host[span["byte_start"]:span["byte_end"]]
                    self.assertIn(name, source_bindings, "source argument must resolve to a fixture binding")
                    self.assertEqual(
                        base64.b64decode(source["data"]), source_bindings[name],
                        f"source bytes for {resolution['source_ref']} must match its host binding",
                    )
            annotations = (
                f"\nlet __sink : {sink['result_type']} = ".encode() + expression
                + f"\nlet __source : string = ".encode() + arg_bytes[0]
                + f"\nlet __origin : string = ".encode() + arg_bytes[1]
                + f"\nlet __product : {arguments[2]['resolution']['type']} = ".encode() + arg_bytes[2]
                + f"\nlet __direct : {producer['type']} = ".encode() + constructor + b"\n"
            )
            with tempfile.TemporaryDirectory() as tmp:
                path = Path(tmp) / "multi_argument.ml"
                path.write_bytes(module + host + annotations)
                return subprocess.run(["ocamlc", "-c", str(path)], capture_output=True, text=True, timeout=15)

        compiled = compile_authority(auth)
        self.assertEqual(compiled.returncode, 0, compiled.stderr)

        def change_source_bytes(value: dict[str, object]) -> None:
            source = next(item for item in value["sources"] if item["local_id"] == "source-1")
            source.update(content(b"other!"))
            for predicate in value["predicates"]:
                if predicate.get("source_ref") == source["local_id"]:
                    predicate["source_sha256"] = source["sha256"]

        def move_argument_to_declaration(value: dict[str, object]) -> None:
            host = base64.b64decode(value["hosts"][0]["data"])
            start = host.index(b"source")
            value["occurrences"][0]["arguments"][0]["span"] = {
                "byte_start": start, "byte_end": start + len(b"source"),
            }

        for label, mutate, diagnostic in (
            ("same-spelling-outside-application", move_argument_to_declaration, "argument position"),
            ("changed-enrolled-source", change_source_bytes, "source bytes"),
        ):
            candidate = copy.deepcopy(auth)
            mutate(candidate)
            refresh_digest(candidate)
            with self.subTest(compiler_negative=label):
                self.assertEqual(schema.validate_authority(candidate), [])
                with self.assertRaisesRegex(AssertionError, diagnostic):
                    compile_authority(candidate)

        # Changing both the enrolled source and its host binding is a valid
        # control. Source contents need not equal the variable's spelling.
        candidate = copy.deepcopy(auth)
        change_source_bytes(candidate)
        changed_host = host_bytes.replace(b'"source"', b'"other!"')
        candidate["hosts"][0].update(content(changed_host))
        host_source = next(item for item in candidate["sources"] if item["local_id"] == "host-source")
        host_source.update(content(changed_host))
        for record in candidate["producers"] + candidate["product_proofs"]:
            record["source_sha256"] = host_source["sha256"]
        refresh_digest(candidate)
        self.assertEqual(schema.validate_authority(candidate), [])
        compiled = compile_authority(candidate)
        self.assertEqual(compiled.returncode, 0, compiled.stderr)

        negatives = (
            ("unknown-source", lambda value: value["occurrences"][0]["arguments"][0]["resolution"].update(source_ref="missing-source"), "occurrence call-1 names an unknown source input"),
            ("wrong-product-kind", lambda value: value["occurrences"][0]["arguments"][2]["resolution"].update(kind="source", source_ref="product-1"), "occurrence call-1 names an unknown source input"),
        )
        for label, mutate, diagnostic in negatives:
            candidate = copy.deepcopy(auth)
            mutate(candidate)
            refresh_digest(candidate)
            with self.subTest(negative=label):
                self.assertIn(diagnostic, schema.validate_authority(candidate))

        original_validate_authority = schema.validate_authority
        def without_unknown_source_guard(value: dict[str, object]) -> list[str]:
            return [error for error in original_validate_authority(value)
                    if "names an unknown source input" not in error]
        with mock.patch.object(schema, "validate_authority", side_effect=without_unknown_source_guard):
            candidate = copy.deepcopy(auth)
            candidate["occurrences"][0]["arguments"][0]["resolution"].update(source_ref="missing-source")
            refresh_digest(candidate)
            with self.assertRaises(AssertionError):
                self.assertIn("occurrence call-1 names an unknown source input", schema.validate_authority(candidate))

    def test_v2_reconciliation_routes_through_stage0_and_final_audits(self) -> None:
        row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": hashlib.sha256(b"let x = 1\n").hexdigest(), "old_bytes": 10, "reconciliation": {"schema": "cabol.family.reconciliation/v2", "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": outcomes()}}
        self.assertEqual(schema.audit_reconciliation(row, authority(), final=False), [])
        self.assertTrue(schema.audit_reconciliation(row, authority(), final=True))
        row["reconciliation"]["outcomes"] = outcomes(observed_compile=True)
        self.assertTrue(schema.audit_reconciliation(row, authority(), final=True))
        complete = outcomes(observed_compile=True)
        complete["stages"][0]["observation"] = {"state": "observed", "actual_verdict": "success", "evidence_refs": ["receipt-parse"]}
        row["reconciliation"]["outcomes"] = complete
        self.assertEqual(schema.audit_reconciliation(row, authority(), final=True), [])

    def test_reconciliation_aliases_must_not_disagree(self) -> None:
        auth = authority()
        row = {
            "id": "shared:src/client.ml", "path": "src/client.ml",
            "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": 10,
            "reconciliation": {
                "schema": schema.RECONCILIATION_SCHEMA,
                "authority_id": "cabol-main", "occurrences": ["call-1"],
                "outcomes": outcomes(),
            },
        }
        with self.subTest(alias_state="canonical"):
            self.assertEqual(schema.audit_reconciliation(row, auth), [])
        for alias in (
            {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "foreign", "occurrences": ["call-1"], "outcomes": outcomes()},
            {"schema": "foreign/reconciliation", "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": outcomes()},
        ):
            with self.subTest(alias_state="consumer-reconciliation-conflict"):
                conflicting = copy.deepcopy(row)
                conflicting["consumer_reconciliation"] = alias
                self.assertTrue(schema.audit_reconciliation(conflicting, auth))

    def test_checker_stage0_and_final_use_catalog_loaded_authority(self) -> None:
        auth = authority()
        auth["hosts"][0] = {"local_id": "physical-host", "kind": "physical", "path": "Makefile", **content(b"test")}
        auth["occurrences"][0]["row_id"] = "shared:Makefile"
        auth["occurrences"][0]["expression_span"] = {"byte_start": 0, "byte_end": 4}
        auth["occurrences"][0]["arguments"][0]["span"] = {"byte_start": 0, "byte_end": 4}
        for dependency in auth["dependencies"]:
            dependency["row_id"] = "shared:Makefile"
        refresh_digest(auth)
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "Makefile").write_bytes(b"test")
            subprocess.run(["git", "init", "-q", "-b", "master"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "config", "user.email", "fixture@example.invalid"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "config", "user.name", "Fixture"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "add", "Makefile"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "census"], cwd=root, check=True, timeout=30)
            census = subprocess.run(["git", "rev-parse", "HEAD"], cwd=root, check=True, capture_output=True, text=True, timeout=30).stdout.strip()
            auth["census_commit"] = census
            authority_path = root / "authority.json"
            authority_path.write_bytes((json.dumps(auth, sort_keys=True) + "\n").encode())
            catalog = {"schema": schema.CATALOG_SCHEMA, "entries": [{"authority_id": "cabol-main", "schema": schema.AUTHORITY_SCHEMA, "path": "authority.json", "sha256": hashlib.sha256(authority_path.read_bytes()).hexdigest(), "census_commit": census, "languages": ["cabol"], "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA, "source_report_sha256": "f" * 64, "review_reference": "fixture-review"}]}
            catalog_path = root / "catalog.json"
            catalog_path.write_bytes((json.dumps(catalog, sort_keys=True) + "\n").encode())
            preflight = root / checker.PREFLIGHT
            preflight.parent.mkdir(parents=True)
            preflight.write_text(json.dumps({"migration_census_commit": census, "controller": {"head": census}}), encoding="utf-8")
            subprocess.run(["git", "add", "."], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "trusted metadata"], cwd=root, check=True, timeout=30)
            patches = (mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")), mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()), mock.patch.object(checker, "OCCURRENCE_AUTHORITY", Path("authority.json")), mock.patch.object(checker, "OCCURRENCE_AUTHORITY_SHA256", hashlib.sha256(authority_path.read_bytes()).hexdigest()))
            with patches[0], patches[1], patches[2], patches[3]:
                document = _fixture_expected_document(checker, root, catalog_path)
                row = document["rows"][0]
                row["reconciliation"] = {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": outcomes()}
                row.update({"old_public_route": "fixture route", "public_invocation": "fixture invocation", "purpose": "SPENDING", "abi": "fixture", "behavior": "fixture behavior", "required_features_basis": "fixture", "baseline_evidence": [{"kind": "source-review", "reference": "fixture"}], "review": [{"kind": "review", "reference": "fixture"}]})
                self.assertEqual(checker.audit_document(document, repo=root), [])
                del row["reconciliation"]
                self.assertTrue(any("mapping is missing" in error for error in checker.audit_document(document, repo=root)))
                self.assertTrue(checker.audit_document(document, repo=root, final=True))

    def test_checker_validate_document_uses_expected_row_and_catalog(self) -> None:
        auth = authority()
        auth["hosts"][0] = {"local_id": "physical-host", "kind": "physical", "path": "Makefile", **content(b"test")}
        auth["occurrences"][0]["row_id"] = "shared:Makefile"
        auth["occurrences"][0]["expression_span"] = {"byte_start": 0, "byte_end": 4}
        auth["occurrences"][0]["arguments"][0]["span"] = {"byte_start": 0, "byte_end": 4}
        for dependency in auth["dependencies"]:
            dependency["row_id"] = "shared:Makefile"
        refresh_digest(auth)
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "Makefile").write_bytes(b"test")
            subprocess.run(["git", "init", "-q", "-b", "master"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "config", "user.email", "fixture@example.invalid"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "config", "user.name", "Fixture"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "add", "Makefile"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "census"], cwd=root, check=True, timeout=30)
            census = subprocess.run(["git", "rev-parse", "HEAD"], cwd=root, check=True, capture_output=True, text=True, timeout=30).stdout.strip()
            auth["census_commit"] = census
            authority_path = root / "authority.json"
            authority_path.write_bytes((json.dumps(auth, sort_keys=True) + "\n").encode())
            catalog = {"schema": schema.CATALOG_SCHEMA, "entries": [{"authority_id": "cabol-main", "schema": schema.AUTHORITY_SCHEMA, "path": "authority.json", "sha256": hashlib.sha256(authority_path.read_bytes()).hexdigest(), "census_commit": census, "languages": ["cabol"], "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA, "source_report_sha256": "f" * 64, "review_reference": "fixture-review"}]}
            catalog_path = root / "catalog.json"
            catalog_path.write_bytes((json.dumps(catalog, sort_keys=True) + "\n").encode())
            preflight = root / checker.PREFLIGHT
            preflight.parent.mkdir(parents=True)
            preflight.write_text(json.dumps({"migration_census_commit": census, "controller": {"head": census}}), encoding="utf-8")
            subprocess.run(["git", "add", "."], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "trusted metadata"], cwd=root, check=True, timeout=30)
            patches = (mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")), mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()), mock.patch.object(checker, "OCCURRENCE_AUTHORITY", Path("authority.json")), mock.patch.object(checker, "OCCURRENCE_AUTHORITY_SHA256", hashlib.sha256(authority_path.read_bytes()).hexdigest()))
            with patches[0], patches[1], patches[2], patches[3]:
                expected = _fixture_expected_document(checker, root, catalog_path)
                actual = json.loads(json.dumps(expected))
                actual["rows"][0]["reconciliation"] = {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": outcomes()}
                self.assertEqual(checker.validate_document(expected, actual, repo=root), [])
                del actual["rows"][0]["reconciliation"]
                self.assertTrue(any("mapping is missing" in error for error in checker.validate_document(expected, actual, repo=root)))

    def test_main_cli_uses_committed_census_and_catalog_obligations(self) -> None:
        source = b"let compile_auto = 1\n"
        auth = authority()
        auth["hosts"][0] = {"local_id": "physical-host", "kind": "physical", "path": "src/cabol.ml", **content(source)}
        auth["occurrences"][0]["row_id"] = "cabol:src/cabol.ml"
        auth["occurrences"][0]["expression_span"] = {"byte_start": 4, "byte_end": 11}
        for dependency in auth["dependencies"]:
            dependency["row_id"] = "cabol:src/cabol.ml"
        refresh_digest(auth)
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            subprocess.run(["git", "init", "-q", "-b", "master"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "config", "user.email", "fixture@example.invalid"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "config", "user.name", "Fixture"], cwd=root, check=True, timeout=30)
            (root / "src").mkdir()
            (root / "src/cabol.ml").write_bytes(source)
            subprocess.run(["git", "add", "src/cabol.ml"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "census source"], cwd=root, check=True, timeout=30)
            census = subprocess.run(["git", "rev-parse", "HEAD"], cwd=root, check=True, capture_output=True, text=True, timeout=30).stdout.strip()
            auth["census_commit"] = census
            refresh_digest(auth)
            authority_path = root / "authority.json"
            authority_path.write_bytes((json.dumps(auth, sort_keys=True) + "\n").encode())
            catalog = {"schema": "cabol.family.occurrence-authorities/v1", "entries": [{
                "authority_id": "cabol-main", "schema": schema.AUTHORITY_SCHEMA,
                "path": "authority.json", "sha256": hashlib.sha256(authority_path.read_bytes()).hexdigest(),
                "census_commit": census, "languages": ["cabol"],
                "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
                "source_report_sha256": "f" * 64, "review_reference": "fixture-review",
            }]}
            catalog_path = root / "catalog.json"
            catalog_path.write_bytes((json.dumps(catalog, sort_keys=True) + "\n").encode())
            preflight = root / "lode/language-family/locked-surface-migration-2026-09-14/preflight.json"
            preflight.parent.mkdir(parents=True)
            preflight.write_text(json.dumps({"migration_census_commit": census, "controller": {"head": census}}), encoding="utf-8")
            subprocess.run(["git", "add", "authority.json", "catalog.json", str(preflight.relative_to(root))], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "trusted fixture metadata"], cwd=root, check=True, timeout=30)
            expected = _fixture_expected_document(checker, root, catalog_path)
            row = expected["rows"][0]
            self.assertEqual(row["id"], "cabol:src/cabol.ml")
            complete = outcomes(observed_compile=True)
            complete["stages"][0]["observation"] = {"state": "observed", "actual_verdict": "success", "evidence_refs": ["receipt-parse"]}
            row["reconciliation"] = {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": complete}
            row.update({"baseline_status": "measured", "open_dependencies": [], "old_public_route": "fixture route", "public_invocation": "fixture invocation", "purpose": "SPENDING", "abi": "Plutus V3", "behavior": "fixture behavior", "replacement_path": "dist/cabol.plutus", "replacement_sha256": "a" * 64, "replacement_evidence": [{"kind": "artifact", "reference": "fixture-artifact"}], "required_features": ["fixture"], "required_features_basis": "fixture source review", "baseline_evidence": [{"kind": "source-review", "reference": "fixture"}], "review": [{"kind": "review", "reference": "fixture"}], "embedded_inventory_status": "not-applicable"})
            expected["occurrence_authority_path"] = "authority.json"
            expected["occurrence_authority_sha256"] = hashlib.sha256(authority_path.read_bytes()).hexdigest()
            expected["occurrence_authority_catalog_path"] = "catalog.json"
            expected["occurrence_authority_catalog_sha256"] = hashlib.sha256(catalog_path.read_bytes()).hexdigest()
            expected["occurrence_authorities"] = [{key: catalog["entries"][0][key] for key in ("authority_id", "path", "sha256", "schema", "languages", "required_reconciliation_schema")}]
            ledger_path = root / checker.LEDGER
            ledger_path.parent.mkdir(parents=True, exist_ok=True)
            ledger_path.write_bytes(checker._encoded(expected))
            pin_patches = [
                mock.patch.object(checker, "OCCURRENCE_AUTHORITY", Path("authority.json")),
                mock.patch.object(checker, "OCCURRENCE_AUTHORITY_SHA256", hashlib.sha256(authority_path.read_bytes()).hexdigest()),
                mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")),
                mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()),
            ]
            with pin_patches[0], pin_patches[1], pin_patches[2], pin_patches[3]:
                self.assertEqual(checker.validate_document(expected, expected, repo=root), [])
                self.assertEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                original_catalog = catalog_path.read_bytes()
                original_authority = authority_path.read_bytes()
                for label, mutate in (
                    ("evidence-kind-list", lambda value: (value["dependencies"][0].update(kind="analysis"), value["evidence"][0].update(kind=[]))),
                    ("evidence-kind-map", lambda value: (value["dependencies"][0].update(kind="analysis"), value["evidence"][0].update(kind={}))),
                    ("source-ref-list", lambda value: value["occurrences"][0]["arguments"][0]["resolution"].update(source_ref=[])),
                    ("source-ref-map", lambda value: value["occurrences"][0]["arguments"][0]["resolution"].update(source_ref={})),
                    ("stages-null", lambda value: value["occurrences"][0].update(stages=None)),
                    ("stages-bool", lambda value: value["occurrences"][0].update(stages=False)),
                    ("stages-int", lambda value: value["occurrences"][0].update(stages=1)),
                ):
                    with self.subTest(public_authority_shape=label):
                        mutated_auth = copy.deepcopy(auth)
                        mutate(mutated_auth)
                        if label.startswith("evidence-kind"):
                            receipt = mutated_auth["evidence"][0]
                            payload = {key: value for key, value in receipt.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}}
                            receipt.update(content(schema.canonical(payload)))
                        refresh_digest(mutated_auth)
                        authority_path.write_bytes((json.dumps(mutated_auth, sort_keys=True) + "\n").encode())
                        mutated_catalog = copy.deepcopy(catalog)
                        mutated_catalog["entries"][0]["sha256"] = hashlib.sha256(authority_path.read_bytes()).hexdigest()
                        catalog_path.write_bytes((json.dumps(mutated_catalog, sort_keys=True) + "\n").encode())
                        mutated_expected = copy.deepcopy(expected)
                        mutated_expected["occurrence_authorities"][0]["sha256"] = mutated_catalog["entries"][0]["sha256"]
                        mutated_expected["occurrence_authority_sha256"] = mutated_catalog["entries"][0]["sha256"]
                        mutated_expected["occurrence_authority_catalog_sha256"] = hashlib.sha256(catalog_path.read_bytes()).hexdigest()
                        ledger_path.write_bytes(checker._encoded(mutated_expected))
                        try:
                            with mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()):
                                loaded, load_errors = checker._load_catalog_authority(root, "cabol-main")
                                self.assertIsNotNone(loaded)
                                self.assertTrue(load_errors)
                                self.assertNotEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                                self.assertNotEqual(checker.main(["--repo", str(root), "--audit"]), 0)
                        except Exception as error:  # pragma: no cover - public safety contract
                            self.fail(f"{label} raised {type(error).__name__}: {error}")
                        authority_path.write_bytes(original_authority)
                        catalog_path.write_bytes(original_catalog)
                        ledger_path.write_bytes(checker._encoded(expected))
                for label, mutate in (
                    ("missing-source-data", lambda value: value["sources"][0].pop("data")),
                    ("null-source-data", lambda value: value["sources"][0].update(data=None)),
                    ("negative-source-count", lambda value: value["sources"][0].update(bytes=-1)),
                    ("boolean-source-count", lambda value: value["sources"][0].update(bytes=False)),
                    ("unresolved-source-ref", lambda value: (value["sources"][0].pop("data"), value["sources"][0].update(content_ref="missing"))),
                ):
                    with self.subTest(cli_mutation=label):
                        mutated_auth = copy.deepcopy(auth)
                        mutate(mutated_auth)
                        refresh_digest(mutated_auth)
                        authority_path.write_bytes((json.dumps(mutated_auth, sort_keys=True) + "\n").encode())
                        mutated_catalog = copy.deepcopy(catalog)
                        mutated_catalog["entries"][0]["sha256"] = hashlib.sha256(authority_path.read_bytes()).hexdigest()
                        catalog_path.write_bytes((json.dumps(mutated_catalog, sort_keys=True) + "\n").encode())
                        mutated_expected = copy.deepcopy(expected)
                        mutated_expected["occurrence_authorities"][0]["sha256"] = mutated_catalog["entries"][0]["sha256"]
                        mutated_expected["occurrence_authority_sha256"] = mutated_catalog["entries"][0]["sha256"]
                        mutated_expected["occurrence_authority_catalog_sha256"] = hashlib.sha256(catalog_path.read_bytes()).hexdigest()
                        ledger_path.write_bytes(checker._encoded(mutated_expected))
                        with mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()):
                            loaded, load_errors = checker._load_catalog_authority(root, "cabol-main")
                            self.assertIsNotNone(loaded)
                            self.assertTrue(load_errors)
                            self.assertNotEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                        authority_path.write_bytes(original_authority)
                        catalog_path.write_bytes(original_catalog)
                        ledger_path.write_bytes(checker._encoded(expected))
                mutated_auth = copy.deepcopy(auth)
                mutated_auth["hosts"][0].update(content(b"let changed = 0\n"))
                refresh_digest(mutated_auth)
                authority_path.write_bytes((json.dumps(mutated_auth, sort_keys=True) + "\n").encode())
                mutated_catalog = copy.deepcopy(catalog)
                mutated_catalog["entries"][0]["sha256"] = hashlib.sha256(authority_path.read_bytes()).hexdigest()
                catalog_path.write_bytes((json.dumps(mutated_catalog, sort_keys=True) + "\n").encode())
                with mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()):
                    self.assertNotEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                authority_path.write_bytes(original_authority)
                catalog_path.write_bytes(original_catalog)
                ledger_path.write_bytes(checker._encoded(expected))

                hash_mutation = copy.deepcopy(auth)
                hash_mutation["hosts"][0]["sha256"] = "0" * 64
                refresh_digest(hash_mutation)
                authority_path.write_bytes((json.dumps(hash_mutation, sort_keys=True) + "\n").encode())
                hash_catalog = copy.deepcopy(catalog)
                hash_catalog["entries"][0]["sha256"] = hashlib.sha256(authority_path.read_bytes()).hexdigest()
                catalog_path.write_bytes((json.dumps(hash_catalog, sort_keys=True) + "\n").encode())
                hash_expected = copy.deepcopy(expected)
                hash_expected["occurrence_authorities"][0]["sha256"] = hash_catalog["entries"][0]["sha256"]
                hash_expected["occurrence_authority_sha256"] = hash_catalog["entries"][0]["sha256"]
                hash_expected["occurrence_authority_catalog_sha256"] = hashlib.sha256(catalog_path.read_bytes()).hexdigest()
                ledger_path.write_bytes(checker._encoded(hash_expected))
                with mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()):
                    self.assertNotEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                authority_path.write_bytes(original_authority)
                catalog_path.write_bytes(original_catalog)
                ledger_path.write_bytes(checker._encoded(expected))

                virtual_mutation = copy.deepcopy(auth)
                virtual_mutation["hosts"].append({"local_id": "untracked-physical", "kind": "physical", "path": "untracked/foreign.ml", **content(source)})
                virtual_mutation["hosts"].append({"local_id": "virtual-untracked", "kind": "virtual", "path": "generated/cabol.ml", **content(source), "origin": "untracked-physical", "derivation": {"op": "copy", "host_ref": "untracked-physical", "input_sha256": auth["hosts"][0]["sha256"]}})
                virtual_mutation["occurrences"][0]["host_ref"] = "virtual-untracked"
                refresh_digest(virtual_mutation)
                authority_path.write_bytes((json.dumps(virtual_mutation, sort_keys=True) + "\n").encode())
                virtual_catalog = copy.deepcopy(catalog)
                virtual_catalog["entries"][0]["sha256"] = hashlib.sha256(authority_path.read_bytes()).hexdigest()
                catalog_path.write_bytes((json.dumps(virtual_catalog, sort_keys=True) + "\n").encode())
                virtual_expected = copy.deepcopy(expected)
                virtual_expected["occurrence_authorities"][0]["sha256"] = virtual_catalog["entries"][0]["sha256"]
                virtual_expected["occurrence_authority_sha256"] = virtual_catalog["entries"][0]["sha256"]
                virtual_expected["occurrence_authority_catalog_sha256"] = hashlib.sha256(catalog_path.read_bytes()).hexdigest()
                ledger_path.write_bytes(checker._encoded(virtual_expected))
                with mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()):
                    self.assertNotEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                authority_path.write_bytes(original_authority)
                catalog_path.write_bytes(original_catalog)
                ledger_path.write_bytes(checker._encoded(expected))
                wrong_owner = copy.deepcopy(expected)
                wrong_owner["rows"][0]["owner"] = "foreign-owner"
                ledger_path.write_bytes(checker._encoded(wrong_owner))
                self.assertNotEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                ledger_path.write_bytes(checker._encoded(expected))
                for field, replacement in (("authority_id", "foreign"), ("schema", "foreign/schema"), ("census_commit", "foreign-census"), ("languages", ["foreign-language"]), ("source_report_sha256", "e" * 64)):
                    mutated_catalog = copy.deepcopy(catalog)
                    mutated_catalog["entries"][0][field] = replacement
                    catalog_path.write_bytes((json.dumps(mutated_catalog, sort_keys=True) + "\n").encode())
                    with mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()):
                        self.assertNotEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                    catalog_path.write_bytes(original_catalog)
                malformed_auth = copy.deepcopy(auth)
                malformed_auth["hosts"][0]["data"] = None
                authority_path.write_bytes((json.dumps(malformed_auth, sort_keys=True) + "\n").encode())
                mutated_catalog = copy.deepcopy(catalog)
                mutated_catalog["entries"][0]["sha256"] = hashlib.sha256(authority_path.read_bytes()).hexdigest()
                catalog_path.write_bytes((json.dumps(mutated_catalog, sort_keys=True) + "\n").encode())
                with mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()):
                    self.assertNotEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                catalog_path.write_bytes(original_catalog)
                authority_path.write_bytes(authority_path.read_bytes().replace(b"physical-host", b"physical-mut"))
                self.assertNotEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                authority_path.write_bytes((json.dumps(auth, sort_keys=True) + "\n").encode())
                missing_catalog = root / "catalog.missing"
                catalog_path.rename(missing_catalog)
                self.assertNotEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                missing_catalog.rename(catalog_path)
                self.assertEqual(checker.main(["--repo", str(root), "--audit"]), 0)
                ledger_path.write_text("null", encoding="utf-8")
                self.assertNotEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                ledger_path.write_bytes(checker._encoded(expected))
                del row["reconciliation"]
                ledger_path.write_bytes(checker._encoded(expected))
                self.assertNotEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)

    def test_migration_is_deterministic_and_preserves_legacy_record(self) -> None:
        legacy = {"schema": "cabol.family.reconciliation/v1", "consumers": [{"id": "c", "outcome": {"status": "positive"}}]}
        with tempfile.TemporaryDirectory() as tmp:
            src, first, second = (Path(tmp) / name for name in ("in.json", "one.json", "two.json"))
            src.write_text(json.dumps(legacy), encoding="utf-8")
            for out in (first, second):
                result = subprocess.run(["python3", str(SCRIPT.with_name("migrate_locked_surface_reconciliation.py")), "--input", str(src), "--output", str(out)], check=False, capture_output=True, text=True)
                self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(first.read_bytes(), second.read_bytes())
            migrated = json.loads(first.read_text())
            self.assertEqual(migrated["migration"]["legacy_sha256"], hashlib.sha256(src.read_bytes()).hexdigest())
            self.assertEqual(migrated["schema"], "cabol.family.reconciliation/v2")
            self.assertEqual(migrated["outcomes"]["stages"][0]["expectation"]["state"], "unknown")
            conflict = Path(tmp) / "conflict.json"
            conflict.write_text(json.dumps({"schema": schema.RECONCILIATION_SCHEMA, "outcome": {"status": "positive"}}), encoding="utf-8")
            result = subprocess.run(["python3", str(SCRIPT.with_name("migrate_locked_surface_reconciliation.py")), "--input", str(conflict), "--output", str(second)], check=False, capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)

    def test_temp_git_two_owned_rows_and_mixed_shared_row_use_public_cli(self) -> None:
        """Use real source rows and exact call/literal spans through the CLI."""
        one = b'let result = Fixture.compile ""\nlet () = assert (Fixture.ok result)\n'
        two = b'let result = Fixture.compile ""\nlet () = assert (Fixture.ok result)\n'
        shared = b'let k = Karda_fixture.compile ""\nlet () = assert (Fixture.ok k)\nlet c = Cabol_fixture.compile ""\nlet () = assert (Fixture.ok c)\n'
        files = {
            Path("src/karda/one.ml"): one,
            Path("src/karda/two.ml"): two,
            Path("src/backend/compile.ml"): shared,
        }

        def make_authority(authority_id: str, language: str, specs: list[tuple[str, Path, bytes, str]]) -> dict[str, object]:
            hosts, sources, occurrences, predicates, dependencies, sinks = [], [], [], [], [], []
            sink_ids = set()
            for call_id, path, host_bytes, callee in specs:
                host_id = f"host-{call_id}"
                source_id = f"source-{call_id}"
                analysis_source_id = f"analysis-{call_id}"
                stage_id = f"stage-{call_id}"
                dependency_id = f"dep-{call_id}"
                sink_id = f"sink-{call_id}"
                start = host_bytes.index(callee.encode())
                end = start + len(callee.encode()) + len(b' ""')
                literal = host_bytes.index(b'""', start)
                hosts.append({"local_id": host_id, "kind": "physical", "path": path.as_posix(), **content(host_bytes)})
                sources.extend([{"local_id": source_id, **content(b"")}, {"local_id": analysis_source_id, **content(host_bytes)}])
                occurrences.append({
                    "local_id": call_id,
                    "row_id": ("shared:" if path == Path("src/backend/compile.ml") else language + ":") + path.as_posix(),
                    "language": language,
                    "host_ref": host_id,
                    "sink_ref": sink_id,
                    "expression_span": {"byte_start": start, "byte_end": end},
                    "arguments": [{"role": "source", "index": 0, "span": {"byte_start": literal, "byte_end": literal + 2}, "resolution": {"kind": "source", "source_ref": source_id}}],
                    "stages": [{"id": stage_id, "subject": call_id, "phase": "compile", "domain": "source-language", "predicate_ref": f"authority:pred-{call_id}", "verdict": "success", "tool": "fixture"}],
                })
                predicates.append({"local_id": f"pred-{call_id}", "subject": call_id, "phase": "compile", "domain": "source-language", "verdict": "success", "source_ref": analysis_source_id, "source_sha256": hashlib.sha256(host_bytes).hexdigest(), "assertion": f"{callee} accepts the exact empty-source assertion in its host"})
                dependencies.append({"local_id": dependency_id, "owner": "controller", "work_package": "stage0", "row_id": ("shared:" if path == Path("src/backend/compile.ml") else language + ":") + path.as_posix(), "subject": call_id, "stage_id": stage_id, "phase": "compile", "evidence_refs": [], "closure": "open", "kind": "execution"})
                if sink_id not in sink_ids:
                    sinks.append({"local_id": sink_id, "resolved": callee, "language": language, "result_type": "Plan"})
                    sink_ids.add(sink_id)
            auth = {"schema": schema.AUTHORITY_SCHEMA, "authority_id": authority_id, "languages": [language], "census_commit": "fixture", "source_report_sha256": "f" * 64, "hosts": hosts, "sinks": sinks, "occurrences": occurrences, "predicates": predicates, "evidence": [], "products": [],  "sources": sources, "reasons": [], "dependencies": dependencies}
            refresh_digest(auth)
            return auth

        def one_outcome(call_id: str) -> dict[str, object]:
            return {"schema": schema.OUTCOMES_SCHEMA, "stages": [{"id": f"stage-{call_id}", "phase": "compile", "domain": "source-language", "expectation": {"state": "specified", "verdict": "success", "predicate_ref": f"authority:pred-{call_id}"}, "observation": {"state": "unobserved", "dependency_id": f"dep-{call_id}"}}]}

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for command in (
                ["git", "init", "-q", "-b", "master"],
                ["git", "config", "user.email", "fixture@example.invalid"],
                ["git", "config", "user.name", "Fixture"],
            ):
                subprocess.run(command, cwd=root, check=True, timeout=30)
            for path, data in files.items():
                (root / path).parent.mkdir(parents=True, exist_ok=True)
                (root / path).write_bytes(data)
            subprocess.run(["git", "add", "."], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "source census"], cwd=root, check=True, timeout=30)
            census = subprocess.run(["git", "rev-parse", "HEAD"], cwd=root, check=True, capture_output=True, text=True, timeout=30).stdout.strip()
            karda = make_authority("karda-authority", "karda", [("karda-one", Path("src/karda/one.ml"), one, "Fixture.compile"), ("karda-two", Path("src/karda/two.ml"), two, "Fixture.compile"), ("karda-shared", Path("src/backend/compile.ml"), shared, "Karda_fixture.compile")])
            cabol = make_authority("cabol-authority", "cabol", [("cabol-shared", Path("src/backend/compile.ml"), shared, "Cabol_fixture.compile")])
            authorities = [(karda, "karda.json"), (cabol, "cabol.json")]
            entries = []
            for auth, filename in authorities:
                auth["census_commit"] = census
                refresh_digest(auth)
                path = root / filename
                path.write_bytes((json.dumps(auth, sort_keys=True) + "\n").encode())
                entries.append({"authority_id": auth["authority_id"], "schema": schema.AUTHORITY_SCHEMA, "path": filename, "sha256": hashlib.sha256(path.read_bytes()).hexdigest(), "census_commit": census, "languages": auth["languages"], "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA, "source_report_sha256": auth["source_report_sha256"], "review_reference": "fixture-review"})
            catalog = {"schema": schema.CATALOG_SCHEMA, "entries": entries}
            catalog_path = root / "catalog.json"
            catalog_path.write_bytes((json.dumps(catalog, sort_keys=True) + "\n").encode())
            preflight = root / "lode/language-family/locked-surface-migration-2026-09-14/preflight.json"
            preflight.parent.mkdir(parents=True)
            preflight.write_text(json.dumps({"migration_census_commit": census, "controller": {"head": census}}), encoding="utf-8")
            subprocess.run(["git", "add", "."], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "trusted catalog"], cwd=root, check=True, timeout=30)
            patches = (
                mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")),
                mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()),
                mock.patch.object(checker, "OCCURRENCE_AUTHORITY", Path("karda.json")),
                mock.patch.object(checker, "OCCURRENCE_AUTHORITY_SHA256", hashlib.sha256((root / "karda.json").read_bytes()).hexdigest()),
            )
            with patches[0], patches[1], patches[2], patches[3]:
                expected = _fixture_expected_document(checker, root, catalog_path)
                self.assertEqual({row["id"] for row in expected["rows"]}, {"karda:src/karda/one.ml", "karda:src/karda/two.ml", "shared:src/backend/compile.ml"})
                row_by_id = {row["id"]: row for row in expected["rows"]}
                row_by_id["karda:src/karda/one.ml"]["reconciliation"] = {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "karda-authority", "occurrences": ["karda-one"], "outcomes": one_outcome("karda-one")}
                row_by_id["karda:src/karda/two.ml"]["reconciliation"] = {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "karda-authority", "occurrences": ["karda-two"], "outcomes": one_outcome("karda-two")}
                row_by_id["shared:src/backend/compile.ml"]["reconciliations"] = [{"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "karda-authority", "occurrences": ["karda-shared"], "outcomes": one_outcome("karda-shared")}, {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-authority", "occurrences": ["cabol-shared"], "outcomes": one_outcome("cabol-shared")}]
                for row in expected["rows"]:
                    row.update({"old_public_route": "fixture route", "public_invocation": "fixture invocation", "purpose": "SPENDING", "abi": "Plutus V3", "behavior": "fixture behavior", "replacement_path": row["path"], "replacement_sha256": "a" * 64, "replacement_evidence": [{"kind": "artifact", "reference": "fixture-artifact"}], "required_features": ["fixture"], "required_features_basis": "fixture source review", "baseline_evidence": [{"kind": "source-review", "reference": "fixture"}], "review": [{"kind": "review", "reference": "fixture"}], "embedded_inventory_status": "not-applicable"})
                expected["occurrence_authorities"] = [{key: entry[key] for key in ("authority_id", "path", "sha256", "schema", "languages", "required_reconciliation_schema")} for entry in entries]
                expected["occurrence_authority_catalog_path"] = "catalog.json"
                expected["occurrence_authority_catalog_sha256"] = hashlib.sha256(catalog_path.read_bytes()).hexdigest()
                ledger_path = root / checker.LEDGER
                ledger_path.parent.mkdir(parents=True, exist_ok=True)
                ledger_path.write_bytes(checker._encoded(expected))
                # This is the desired valid Stage 0 control.  Current code is
                # expected to remain red on shared-row language/membership.
                stage0 = checker.main(["--repo", str(root), "--stage0-audit"])
                baseline_failure = None
                try:
                    self.assertEqual(stage0, 0)
                except AssertionError as error:
                    baseline_failure = error
                self.assertNotEqual(checker.main(["--repo", str(root), "--audit"]), 0)
                with self.subTest(absent_expected_row=True):
                    missing = copy.deepcopy(expected)
                    missing["rows"] = [row for row in missing["rows"] if row["id"] != "karda:src/karda/two.ml"]
                    ledger_path.write_bytes(checker._encoded(missing))
                    self.assertNotEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                if baseline_failure is not None:
                    raise baseline_failure

    def test_migration_preserves_verified_evidence_and_legacy_phase(self) -> None:
        receipt = {"kind": "receipt", "trusted": True, "subject": "c", "phase": "source", "domain": "source-language", "actual_verdict": "success", "tool": "legacy-check", "source_ref": "source-1", "inputs": ["source-1"], **content(b"verified")}
        legacy = {"schema": "cabol.family.reconciliation/v1", "consumers": [{"id": "c", "row_id": "shared:src/client.ml", "outcome": {"status": "positive", "phase": "source", "evidence": receipt}}]}
        migrated = schema.migrate_v1_record(legacy, json.dumps(legacy, sort_keys=True).encode())
        stage = migrated["outcomes"]["stages"][0]
        self.assertEqual(stage["phase"], "source")
        self.assertEqual(stage["legacy_phase"], "source")
        self.assertEqual(stage["observation"]["state"], "unobserved")
        self.assertEqual(migrated["migration"]["unverified_evidence"][0]["record"]["actual_verdict"], "success")

        missing_phase = {"schema": "cabol.family.reconciliation/v1", "consumers": [{"id": "c", "outcome": {"status": "positive"}}]}
        missing = schema.migrate_v1_record(missing_phase)
        self.assertEqual(missing["outcomes"]["stages"][0]["phase"], "unknown")
        self.assertEqual(missing["outcomes"]["stages"][0]["legacy_phase"], "missing")
        self.assertEqual(missing["outcomes"]["stages"][0]["observation"]["state"], "unobserved")

    def test_v1_positive_labels_need_verified_observation_at_final(self) -> None:
        reconciliation = {
            "schema": "cabol.family.reconciliation/v1",
            "sink_registry": {"version": "fixture", "sha256": "0" * 64},
            "consumers": [{"id": "c", "resolution": {"kind": "external", "reason": "fixture"}, "classifications": ["component"], "source_evidence": "fixture", "compatibility": "fixture", "outcome": {"status": "positive"}}],
            "assemblies": [],
        }
        errors: list[str] = []
        checker._audit_reconciliation("shared:src/client.ml", reconciliation, [], errors, final=True)
        self.assertTrue(any("requires trusted v2 migration" in error for error in errors))
        evidence = {"kind": "receipt", "trusted": True, "subject": "c", "phase": "source", "domain": "source-language", "actual_verdict": "success", "tool": "legacy-check", "source_ref": "source-1", "inputs": ["source-1"], **content(b"verified")}
        reconciliation["consumers"][0]["outcome"]["evidence"] = evidence
        errors = []
        checker._audit_reconciliation("shared:src/client.ml", reconciliation, [], errors, final=True)
        self.assertTrue(any("requires trusted v2 migration" in error for error in errors))

    def test_authority_source_content_errors_are_not_discarded(self) -> None:
        for index, mutation in enumerate((
            lambda source: source.pop("data"),
            lambda source: source.update(data=None),
            lambda source: source.update(data=base64.b64encode(b"forged").decode()),
            lambda source: source.update(bytes=-1),
            lambda source: source.update(bytes=False),
            lambda source: (source.pop("data"), source.update(content_ref="missing")),
        )):
            with self.subTest(variant=index):
                auth = authority()
                mutation(auth["sources"][0])
                refresh_digest(auth)
                self.assertTrue(schema.validate_authority(auth))

    def test_virtual_origin_must_belong_to_the_pinned_row(self) -> None:
        auth = authority()
        auth["hosts"].append({"local_id": "virtual", "kind": "virtual", **content(b"let x = 1\n"), "origin": "foreign", "derivation": {"op": "copy", "host_ref": "foreign", "input_sha256": auth["hosts"][0]["sha256"]}})
        auth["hosts"].append({"local_id": "foreign", "kind": "physical", "path": "untracked/foreign.ml", **content(b"let x = 1\n")})
        auth["occurrences"][0]["host_ref"] = "virtual"
        refresh_digest(auth)
        row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": 10, "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": outcomes()}}
        self.assertTrue(schema.audit_reconciliation(row, auth))

    def test_product_provenance_derives_argument_edges_and_requires_proofs(self) -> None:
        auth = authority()
        auth["products"] = [{"local_id": "p", "type": "Plan", "producer": "call-1"}]
        auth["occurrences"][0]["arguments"].append({"role": "typed-input", "index": 1, "span": {"byte_start": 4, "byte_end": 9}, "resolution": {"kind": "product", "product_ref": "p"}})
        refresh_digest(auth)
        self.assertTrue(schema.validate_authority(auth))
        direct = authority()
        direct["products"] = [{"local_id": "p", "type": "Plan", "direct_construction": {"invented": True}}]
        refresh_digest(direct)
        self.assertTrue(schema.validate_authority(direct))

    def test_argument_resolutions_and_qualifiers_are_closed(self) -> None:
        for resolution in (
            {"kind": "open", "dependency_id": "missing"},
            {"kind": "host", "host_ref": "missing"},
            {"kind": "external", "contract": "missing"},
            {"kind": "source", "source_ref": "source-1", "authority_id": "foreign"},
        ):
            auth = authority()
            auth["occurrences"][0]["arguments"][0]["resolution"] = resolution
            refresh_digest(auth)
            self.assertTrue(schema.validate_authority(auth))

    def test_local_external_and_open_inputs_need_explicit_owned_context(self) -> None:
        external_context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
        external = external_context["B"]
        external["external_contracts"] = [{
            "local_id": "fixture-compile",
            "resolved": "Fixture.compile",
            "source_ref": "fixture-module",
            "source_sha256": external["sources"][2]["sha256"],
            "argument_ref": "input",
            "argument_sha256": external["sources"][0]["sha256"],
        }]
        external["occurrences"][0]["arguments"][0]["resolution"] = {
            "kind": "external", "contract_ref": "fixture-compile", "argument_ref": "input",
            "argument_sha256": external["sources"][0]["sha256"], "type": "string",
        }
        refresh_digest(external)
        with self.subTest(input_kind="local-external"):
            self.assertEqual(schema.validate_authority(external), [])

        open_context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
        open_input = open_context["B"]
        open_host = b'let dynamic = Fixture.dynamic_input ()\nlet plan = Fixture.compile dynamic\nlet () = assert (Fixture.ok plan)\n'
        call_text = b"Fixture.compile dynamic"
        argument_text = b"dynamic"
        call_start = open_host.index(call_text)
        argument_start = open_host.index(argument_text, call_start)
        open_input["hosts"][0].update(content(open_host))
        open_input["sources"][1].update(content(open_host))
        open_input["occurrences"][0].update(
            expression_span={"byte_start": call_start, "byte_end": call_start + len(call_text)},
            arguments=[{
                "role": "dynamic-input", "index": 0,
                "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument_text)},
                "resolution": {"kind": "open", "dependency_id": "analysis-input", "type": "string"},
            }],
        )
        open_input["sinks"][0]["resolved"] = "Fixture.compile"
        open_input["predicates"][0].update(source_sha256=open_input["sources"][1]["sha256"], assertion="let () = assert (Fixture.ok plan)")
        open_input["dependencies"].append({
            "local_id": "analysis-input", "owner": "controller", "work_package": "stage0",
            "row_id": open_input["occurrences"][0]["row_id"], "subject": "call", "stage_id": "compile",
            "phase": "compile", "evidence_refs": [], "closure": "open", "kind": "analysis",
        })
        refresh_digest(open_input)
        with self.subTest(input_kind="local-open"):
            self.assertEqual(schema.validate_authority(open_input), [])
            open_outcomes = {
                "schema": schema.OUTCOMES_SCHEMA,
                "stages": [{
                    "id": "compile", "phase": "compile", "domain": "source-language",
                    "expectation": {"state": "specified", "verdict": "success", "predicate_ref": "authority:assert-ok"},
                    "observation": {"state": "unobserved", "dependency_id": "execute"},
                }],
            }
            row = {
                "id": open_input["occurrences"][0]["row_id"], "path": open_input["hosts"][0]["path"],
                "old_sha256": open_input["hosts"][0]["sha256"], "old_bytes": len(open_host),
                "reconciliation": {
                    "schema": schema.RECONCILIATION_SCHEMA,
                    "authority_id": "B", "occurrences": ["call"],
                    "outcomes": open_outcomes,
                },
            }
            self.assertEqual(schema.audit_reconciliation(row, open_input), [])
            self.assertTrue(schema.audit_reconciliation(row, open_input, final=True))

        for label, resolution in (
            ("foreign-external", {"kind": "external", "contract_ref": "fixture-compile", "authority_id": "foreign", "type": "string"}),
            ("foreign-open", {"kind": "open", "dependency_id": "analysis-input", "authority_id": "foreign", "type": "string"}),
        ):
            with self.subTest(input_kind=label):
                bad = copy.deepcopy(external if label == "foreign-external" else open_input)
                bad["occurrences"][0]["arguments"][0]["resolution"] = resolution
                refresh_digest(bad)
                self.assertTrue(schema.validate_authority(bad))

    def test_predicate_and_runtime_evidence_links_are_exact(self) -> None:
        auth = authority()
        auth["predicates"][0].pop("source_ref")
        auth["predicates"][0].pop("source_sha256")
        auth["predicates"][0]["evidence_refs"] = []
        refresh_digest(auth)
        self.assertTrue(schema.validate_authority(auth))
        runtime = authority()
        runtime["occurrences"][0]["stages"][0]["phase"] = "runtime"
        runtime["dependencies"][0]["phase"] = "runtime"
        runtime["predicates"][0].update(phase="runtime", verdict="runtime-rejection")
        runtime["evidence"][0].update(phase="runtime", actual_verdict="runtime-rejection", artifact_ref="missing", runtime_vector={"x": 1})
        runtime["evidence"][0].update(content(json.dumps(runtime["evidence"][0], sort_keys=True).encode()))
        refresh_digest(runtime)
        self.assertTrue(schema.validate_authority(runtime))

    def test_final_legacy_negative_and_unused_authority_open_are_rejected(self) -> None:
        reconciliation = {"schema": "cabol.family.reconciliation/v1", "sink_registry": {"version": "fixture", "sha256": "0" * 64}, "consumers": [{"id": "c", "resolution": {"kind": "external", "reason": "fixture"}, "classifications": ["component"], "source_evidence": "fixture", "compatibility": "fixture", "outcome": {"status": "source-negative", "phase": "compile", "assertion": "fixture"}}], "assemblies": []}
        errors: list[str] = []
        checker._audit_reconciliation("shared:src/client.ml", reconciliation, [], errors, final=True)
        self.assertTrue(any("requires trusted v2 migration" in error for error in errors))
        auth = authority()
        complete = outcomes(observed_compile=True)
        complete["stages"][0]["observation"] = {"state": "observed", "actual_verdict": "success", "evidence_refs": ["receipt-parse"]}
        closed_row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": 10, "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": complete}}
        self.assertEqual(schema.audit_reconciliation(closed_row, auth, final=True), [])
        auth["dependencies"].append({"local_id": "unused", "owner": "controller", "work_package": "stage0", "row_id": "shared:src/client.ml", "subject": "call-1", "stage_id": "parse", "phase": "parse", "evidence_refs": [], "closure": "open"})
        refresh_digest(auth)
        row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": 10, "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": complete}}
        self.assertTrue(schema.audit_reconciliation(row, auth, final=True))

    def test_migration_rejects_input_aliases_and_mixed_live_schemas(self) -> None:
        legacy = {"schema": "cabol.family.reconciliation/v1", "consumers": [{"id": "c", "outcome": {"status": "positive"}}]}
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source = root / "input.json"
            source.write_text(json.dumps(legacy), encoding="utf-8")
            for output in (source, root / "hardlink.json", root / "symlink.json"):
                with self.subTest(output=output.name):
                    source.write_text(json.dumps(legacy), encoding="utf-8")
                    if output != source:
                        if output.exists() or output.is_symlink():
                            output.unlink()
                        if output.name.startswith("hard"):
                            output.hardlink_to(source)
                        else:
                            output.symlink_to(source)
                    result = subprocess.run(["python3", str(SCRIPT.with_name("migrate_locked_surface_reconciliation.py")), "--input", str(source), "--output", str(output)], check=False, capture_output=True, text=True, timeout=20)
                    self.assertNotEqual(result.returncode, 0)
            for mixed in (
                {"schema": schema.RECONCILIATION_SCHEMA, "consumers": legacy["consumers"], "outcomes": outcomes()},
                {"schema": schema.RECONCILIATION_SCHEMA, "reconciliation": {"outcome": {"status": "positive"}}},
            ):
                mixed_path = root / "mixed.json"
                mixed_path.write_text(json.dumps(mixed), encoding="utf-8")
                result = subprocess.run(["python3", str(SCRIPT.with_name("migrate_locked_surface_reconciliation.py")), "--input", str(mixed_path), "--output", str(root / "mixed-out.json")], check=False, capture_output=True, text=True, timeout=20)
                self.assertNotEqual(result.returncode, 0)

    def test_malformed_registries_aliases_and_duplicate_ids_are_rejected(self) -> None:
        for mutation in (
            lambda auth: auth.update(sources=None),
            lambda auth: auth.update(predicates=auth["predicates"] + [copy.deepcopy(auth["predicates"][0])]),
            lambda auth: auth.update(content_registry=[{"local_id": "same", **content(b"a")}, {"local_id": "same", **content(b"b")}]),
            lambda auth: auth["occurrences"][0].update(host_id="foreign"),
            lambda auth: auth["occurrences"][0].update(sink_id="foreign"),
        ):
            with self.subTest(mutation=mutation):
                auth = authority()
                mutation(auth)
                refresh_digest(auth)
                self.assertTrue(schema.validate_authority(auth))

    def test_two_occurrences_use_distinct_outcome_records_and_empty_inputs(self) -> None:
        auth = authority()
        host_bytes = b'let a = compile ""\nlet b = compile ""\n'
        auth["hosts"][0].update(content(host_bytes))
        auth["sources"].extend([
            {"local_id": "empty-a", **content(b"")},
            {"local_id": "empty-b", **content(b"")},
            {"local_id": "assertion-host", **content(host_bytes)},
        ])
        first_start = host_bytes.index(b"compile")
        first_end = first_start + len(b'compile ""')
        second_start = host_bytes.index(b"compile", first_end)
        second_end = second_start + len(b'compile ""')
        auth["occurrences"][0]["expression_span"] = {"byte_start": first_start, "byte_end": first_end}
        auth["occurrences"][0]["arguments"][0].update(
            span={"byte_start": first_start + len(b"compile "), "byte_end": first_end},
            resolution={"kind": "source", "source_ref": "empty-a"},
        )
        # Both stages are deliberately unobserved.  The authority still
        # proves their distinct empty input identities through source refs.
        auth["evidence"] = []
        for predicate in auth["predicates"]:
            predicate.update(source_ref="assertion-host", source_sha256=auth["sources"][-1]["sha256"])
        for dependency in auth["dependencies"]:
            dependency.update(evidence_refs=[], closure="open")
        second = copy.deepcopy(auth["occurrences"][0])
        second["local_id"] = "call-2"
        second["expression_span"] = {"byte_start": second_start, "byte_end": second_end}
        second["arguments"][0].update(
            span={"byte_start": second_start + len(b"compile "), "byte_end": second_end},
            resolution={"kind": "source", "source_ref": "empty-b"},
        )
        second["stages"] = [{**stage, "id": f"{stage['id']}-2", "subject": "call-2", "predicate_ref": f"authority:{stage['id']}-ok-2"} for stage in second["stages"]]
        auth["occurrences"].append(second)
        auth["predicates"].extend([
            {**predicate, "local_id": f"{predicate['local_id']}-2", "subject": "call-2", "source_ref": "assertion-host", "source_sha256": auth["sources"][-1]["sha256"]}
            for predicate in auth["predicates"]
        ])
        auth["dependencies"].extend([{**dependency, "local_id": f"{dependency['local_id']}-2", "subject": "call-2", "stage_id": f"{dependency['stage_id']}-2"} for dependency in auth["dependencies"]])
        refresh_digest(auth)
        second_outcomes = outcomes()
        for stage in second_outcomes["stages"]:
            stage["id"] = f"{stage['id']}-2"
            stage_name = stage["id"].removesuffix("-2")
            stage["expectation"]["predicate_ref"] = f"authority:{stage_name}-ok-2"
            stage["observation"]["dependency_id"] = f"{stage['observation']['dependency_id']}-2"
        row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": len(host_bytes), "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1", "call-2"], "outcomes": {"schema": schema.OUTCOMES_SCHEMA, "occurrences": {"call-1": outcomes(), "call-2": second_outcomes}}}}
        self.assertEqual(schema.validate_authority(auth), [])
        self.assertEqual(schema.audit_reconciliation(row, auth), [])

    def test_authority_backed_non_invocation_is_a_real_positive(self) -> None:
        auth = authority()
        host_bytes = (
            b"module Fixture = struct type plan = Plan type ast = Ast "
            b"let compile (_ : string) = Plan let parse (_ : string) = Ast "
            b"let ok _ = true end\nopen Fixture\nlet signature = Fixture.compile\n"
        )
        auth["hosts"][0].update(content(host_bytes))
        auth["sinks"][0]["resolved"] = "Fixture.compile"
        auth["sources"].append({"local_id": "assertion-host", **content(host_bytes)})
        auth["occurrences"][0]["non_invocation"] = True
        auth["occurrences"][0]["classification"] = "not-applicable"
        auth["occurrences"][0]["expression_span"] = {"byte_start": 166, "byte_end": 181}
        auth["occurrences"][0]["arguments"] = []
        for stage in auth["occurrences"][0]["stages"]:
            stage["non_invocation"] = True
            stage["classification"] = "not-applicable"
        for predicate in auth["predicates"]:
            predicate["verdict"] = "not-applicable"
            predicate["source_ref"] = "assertion-host"
            predicate["source_sha256"] = auth["sources"][-1]["sha256"]
        for evidence in auth["evidence"]:
            evidence.update(
                kind="classification", actual_verdict="not-applicable",
                input_ref="assertion-host", input_sha256=auth["sources"][-1]["sha256"],
                inputs=["assertion-host"],
                subject_identity={"namespace": "cabol-main", "kind": "occurrence", "local_id": "call-1"},
                input_identities=[{"namespace": "cabol-main", "kind": "source", "local_id": "assertion-host"}],
                facts={"subject": "call-1", "phase": evidence["phase"], "domain": evidence["domain"], "actual_verdict": "not-applicable", "tool": evidence["tool"], "inputs": ["assertion-host"]},
            )
            evidence.pop("source_ref", None)
            evidence.pop("source_sha256", None)
            evidence.pop("receipt_schema", None)
            payload = {key: value for key, value in evidence.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}}
            evidence.update(content(schema.canonical(payload)))
        refresh_digest(auth)
        value = outcomes()
        for stage in value["stages"]:
            stage["expectation"]["verdict"] = "not-applicable"
            stage["observation"] = {"state": "observed", "actual_verdict": "not-applicable", "evidence_refs": ["receipt-parse" if stage["id"] == "parse" else "receipt-compile"]}
        row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": len(host_bytes), "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": value}}
        self.assertEqual(schema.validate_authority(auth), [])
        self.assertEqual(schema.audit_reconciliation(row, auth, final=True), [])
        for label, mutation in (
            ("missing", lambda occurrence: occurrence.pop("arguments")),
            ("null", lambda occurrence: occurrence.update(arguments=None)),
        ):
            with self.subTest(observed_non_invocation_inventory=label):
                bad = copy.deepcopy(auth)
                mutation(bad["occurrences"][0])
                refresh_digest(bad)
                self.assertTrue(schema.audit_reconciliation(row, bad, final=True))

        public_row = copy.deepcopy(row)
        public_row["disposition"] = "supported-positive"
        for label, reference in (
            ("valid-classification", "receipt-parse"), ("unknown-string", "absent"),
            ("list-reference", []), ("object-reference", {}),
        ):
            candidate_row = copy.deepcopy(public_row)
            candidate_row["reconciliation"]["outcomes"]["stages"][0]["observation"]["evidence_refs"] = [reference]
            with _public_runtime_enrollment(auth, candidate_row) as public:
                results = public(auth)
            self.assertTrue(results["_ledger_unchanged"], label)
            diagnostic = f"outcomes stage parse has untrusted evidence reference {reference}"
            for route in PUBLIC_PATHS:
                with self.subTest(classification_reference=label, route=route):
                    result = results[route]
                    if route.startswith("checker.main"):
                        self.assertIs(type(result["status"]), int)
                        self.assertNotIn("EXCEPTION", result["stderr"])
                        if label == "valid-classification":
                            self.assertEqual(result["status"], 0)
                            self.assertEqual(result["stderr"], "")
                        else:
                            self.assertNotEqual(result["status"], 0)
                            self.assertIn(diagnostic, result["stderr"])
                    else:
                        self.assertIsInstance(result, list)
                        self.assertTrue(all(isinstance(error, str) for error in result))
                        if label == "valid-classification" or route in PUBLIC_PATHS[:2]:
                            self.assertEqual(result, [])
                        else:
                            self.assertIn(diagnostic, "\n".join(result))

    def test_classification_dependency_closure_is_limited_to_non_invocation(self) -> None:
        auth = authority()
        host_bytes = (
            b"module Fixture = struct type plan = Plan type ast = Ast "
            b"let compile (_ : string) = Plan let parse (_ : string) = Ast "
            b"let ok _ = true end\nopen Fixture\nlet signature = Fixture.compile\n"
        )
        auth["hosts"][0].update(content(host_bytes))
        auth["sinks"][0]["resolved"] = "Fixture.compile"
        auth["sources"].append({"local_id": "assertion-host", **content(host_bytes)})
        auth["occurrences"][0].update(
            non_invocation=True, classification="not-applicable",
            expression_span={"byte_start": 166, "byte_end": 181}, arguments=[],
        )
        for stage in auth["occurrences"][0]["stages"]:
            stage.update(non_invocation=True, classification="not-applicable")
        for predicate in auth["predicates"]:
            predicate.update(verdict="not-applicable", source_ref="assertion-host", source_sha256=auth["sources"][-1]["sha256"])
        for evidence in auth["evidence"]:
            evidence.update(
                kind="classification", actual_verdict="not-applicable",
                input_ref="assertion-host", input_sha256=auth["sources"][-1]["sha256"],
                inputs=["assertion-host"],
                subject_identity={"namespace": "cabol-main", "kind": "occurrence", "local_id": "call-1"},
                input_identities=[{"namespace": "cabol-main", "kind": "source", "local_id": "assertion-host"}],
                facts={"subject": "call-1", "phase": evidence["phase"], "domain": evidence["domain"], "actual_verdict": "not-applicable", "tool": evidence["tool"], "inputs": ["assertion-host"]},
            )
            for field in ("receipt_schema", "source_ref", "source_sha256"):
                evidence.pop(field, None)
            payload = {key: value for key, value in evidence.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}}
            evidence.update(content(schema.canonical(payload)))
        for dependency in auth["dependencies"]:
            dependency.update(kind="classification", closure="closed")
        refresh_digest(auth)
        value = outcomes()
        for stage in value["stages"]:
            stage["expectation"]["verdict"] = "not-applicable"
            stage["observation"] = {"state": "observed", "actual_verdict": "not-applicable", "evidence_refs": ["receipt-parse" if stage["id"] == "parse" else "receipt-compile"]}
        row = {"id": "shared:src/client.ml", "path": "src/client.ml", "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": len(host_bytes), "reconciliation": {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "cabol-main", "occurrences": ["call-1"], "outcomes": value}}
        with self.subTest(dependency_case="verified-non-invocation-classification"):
            self.assertEqual(schema.audit_reconciliation(row, auth, final=True), [])

        def candidate_evidence(authority_value: dict[str, object], local_id: str, kind: str) -> None:
            candidate = copy.deepcopy(authority_value["evidence"][0])
            candidate["local_id"] = local_id
            candidate["kind"] = kind
            payload = {
                key: value for key, value in candidate.items()
                if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}
            }
            candidate.update(content(schema.canonical(payload)))
            authority_value["evidence"].append(candidate)

        for label, evidence_kind in (
            ("candidate-classification", "classification"),
            ("candidate-artifact", "artifact"),
            ("candidate-analysis", "analysis"),
            ("candidate-garbage", "garbage"),
        ):
            candidate_auth = copy.deepcopy(auth)
            candidate_id = f"observation-{evidence_kind}"
            candidate_evidence(candidate_auth, candidate_id, evidence_kind)
            candidate_row = copy.deepcopy(row)
            candidate_row["reconciliation"]["outcomes"]["stages"][0]["observation"]["evidence_refs"] = [candidate_id]
            refresh_digest(candidate_auth)
            with self.subTest(dependency_case=label):
                if evidence_kind == "classification":
                    self.assertEqual(schema.audit_reconciliation(candidate_row, candidate_auth, final=True), [])
                else:
                    self.assertTrue(schema.audit_reconciliation(candidate_row, candidate_auth, final=True))

        candidate_auth = copy.deepcopy(auth)
        candidate_evidence(candidate_auth, "observation-artifact", "artifact")
        candidate_row = copy.deepcopy(row)
        candidate_row["reconciliation"]["outcomes"]["stages"][0]["observation"]["evidence_refs"] = ["observation-artifact"]
        refresh_digest(candidate_auth)
        original_validate_outcomes = schema.validate_outcomes
        def without_observation_classification_guard(*args: object, **kwargs: object) -> list[str]:
            return [error for error in original_validate_outcomes(*args, **kwargs) if "non-applicability requires classification evidence" not in error]
        with mock.patch.object(schema, "validate_outcomes", side_effect=without_observation_classification_guard):
            with self.subTest(dependency_case="observation-classification-guard-sensitivity"):
                self.assertEqual(schema.audit_reconciliation(candidate_row, candidate_auth, final=True), [])

        open_auth = copy.deepcopy(auth)
        for dependency in open_auth["dependencies"]:
            stage = next(
                stage for stage in open_auth["occurrences"][0]["stages"]
                if stage["id"] == dependency["stage_id"]
            )
            dependency.update(closure="open", evidence_refs=[], domain=stage["domain"])
        for stage in value["stages"]:
            stage["subject"] = "call-1"
        refresh_digest(open_auth)
        open_row = copy.deepcopy(row)
        open_row["reconciliation"]["dependency_closures"] = [
            {
                "dependency_id": dependency["local_id"], "row_id": dependency["row_id"],
                "subject": dependency["subject"], "stage_id": dependency["stage_id"],
                "phase": dependency["phase"], "domain": dependency["domain"],
                "closure": "closed", "evidence_refs": [
                    "receipt-parse" if dependency["stage_id"] == "parse" else "receipt-compile"
                ],
            }
            for dependency in open_auth["dependencies"]
        ]
        with self.subTest(dependency_case="row-local-classification-closure"):
            self.assertEqual(schema.audit_reconciliation(open_row, open_auth, final=True), [])

        legacy = copy.deepcopy(open_auth)
        for dependency in legacy["dependencies"]:
            dependency["kind"] = "execution"
        refresh_digest(legacy)
        with self.subTest(dependency_case="legacy-execution-classification-control"):
            self.assertEqual(schema.audit_reconciliation(open_row, legacy, final=True), [])

        legacy_garbage = copy.deepcopy(legacy)
        legacy_garbage["evidence"][0]["kind"] = "artifact"
        evidence_payload = {
            key: value for key, value in legacy_garbage["evidence"][0].items()
            if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}
        }
        legacy_garbage["evidence"][0].update(content(schema.canonical(evidence_payload)))
        refresh_digest(legacy_garbage)
        with self.subTest(dependency_case="legacy-execution-rejects-garbage-evidence"):
            self.assertTrue(schema.audit_reconciliation(open_row, legacy_garbage, final=True))

        substituted = copy.deepcopy(open_auth)
        substituted["evidence"][0]["kind"] = "artifact"
        evidence_payload = {
            key: value for key, value in substituted["evidence"][0].items()
            if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}
        }
        substituted["evidence"][0].update(content(schema.canonical(evidence_payload)))
        refresh_digest(substituted)
        with self.subTest(dependency_case="row-local-classification-rejects-artifact-evidence"):
            self.assertTrue(schema.audit_reconciliation(open_row, substituted, final=True))

        invocation, _ = runtime_authority_fixture()
        for dependency in invocation["dependencies"]:
            dependency["kind"] = "classification"
        refresh_digest(invocation)
        with self.subTest(dependency_case="classification-cannot-close-invocation"):
            self.assertTrue(schema.validate_authority(invocation))

        analysis = copy.deepcopy(auth)
        for dependency in analysis["dependencies"]:
            dependency.update(kind="analysis")
        refresh_digest(analysis)
        with self.subTest(dependency_case="analysis-cannot-close-with-classification"):
            self.assertTrue(schema.validate_authority(analysis))

    def test_implicit_dependency_domain_binds_receipt_to_stage(self) -> None:
        auth, row = runtime_authority_fixture()
        with self.subTest(dependency_domain="implicit-domain-valid"):
            self.assertEqual(schema.audit_reconciliation(row, auth, final=True), [])

        bad = copy.deepcopy(auth)
        # The actual compile receipt and dependency are used. The dependency
        # omits domain, so its trusted compile stage supplies the comparison.
        bad["evidence"][0]["domain"] = "host-language"
        bad["evidence"][0]["facts"]["domain"] = "host-language"
        receipt_payload = {
            key: value for key, value in bad["evidence"][0].items()
            if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}
        }
        bad["evidence"][0].update(content(schema.canonical(receipt_payload)))
        refresh_digest(bad)
        bad_row = copy.deepcopy(row)
        bad_row["reconciliation"]["outcomes"]["occurrences"]["compile-call"]["stages"][0]["observation"] = {
            "state": "unobserved", "dependency_id": "execution-compile",
        }
        with self.subTest(dependency_domain="implicit-domain-receipt-mismatch"):
            self.assertTrue(schema.audit_reconciliation(bad_row, bad, final=False))

        original_validate_dependencies = schema._validate_dependency_bindings
        def without_implicit_domain_receipt_comparison(authority_value: dict[str, object], occurrences: dict[str, object], evidence: dict[str, object], errors: list[str], dependency_records: object = None, reasons: object = None) -> None:
            rewritten = copy.deepcopy(evidence)
            for receipt in rewritten.values():
                if isinstance(receipt, dict) and receipt.get("local_id") == "compile-receipt":
                    receipt["domain"] = "source-language"
            original_validate_dependencies(authority_value, occurrences, rewritten, errors, dependency_records, reasons)

        with mock.patch.object(schema, "_validate_dependency_bindings", side_effect=without_implicit_domain_receipt_comparison):
            with self.subTest(dependency_domain="validator-sensitivity"):
                self.assertEqual(schema.audit_reconciliation(bad_row, bad, final=False), [])

    def test_runtime_bindings_use_full_enrolled_identity_and_hash(self) -> None:
        auth, row = runtime_authority_fixture()
        with self.subTest(runtime_case="local-control"):
            self.assertEqual(schema.audit_reconciliation(row, auth, final=True), [])

        foreign = copy.deepcopy(auth)
        foreign["authority_id"] = "B"
        foreign_artifact = base64.b64decode(auth["artifacts"][0]["data"], validate=True)
        foreign["artifacts"][0].update(content(foreign_artifact))
        foreign["products"][0]["output_sha256"] = foreign["artifacts"][0]["sha256"]
        foreign_receipt = foreign["evidence"][1]
        foreign_receipt["artifact_sha256"] = foreign["artifacts"][0]["sha256"]
        foreign_receipt["runtime_vector"]["arguments"][0]["sha256"] = foreign["artifacts"][0]["sha256"]
        refresh_runtime_receipt(foreign)
        refresh_digest(foreign)

        auth["occurrences"][1]["arguments"][0]["resolution"]["authority_id"] = "B"
        auth["cross_authority_refs"] = [{
            "local_id": "B-compiled-plan", "authority_id": "B",
            "target_ref": "compiled-plan", "kind": "product", "type": "UPLC",
        }]
        receipt = auth["evidence"][1]
        receipt["input_identities"][0]["namespace"] = "B"
        receipt["artifact_identity"] = {
            "namespace": "B", "kind": "artifact", "local_id": "artifact-1",
        }
        receipt["product_identity"] = {
            "namespace": "B", "kind": "product", "local_id": "compiled-plan",
        }
        receipt["producer_identity"] = {
            "namespace": "B", "kind": "occurrence", "local_id": "compile-call",
        }
        receipt["artifact_sha256"] = foreign["artifacts"][0]["sha256"]
        receipt["runtime_vector"]["arguments"][0].update(
            namespace="B", sha256=foreign["artifacts"][0]["sha256"],
        )
        refresh_runtime_receipt(auth)
        refresh_digest(auth)
        context = {"cabol-main": auth, "B": foreign}
        with self.subTest(runtime_case="foreign-product-control"):
            self.assertEqual(schema.audit_reconciliation(row, auth, final=True, trusted_authorities=context), [])

        qualified_ref = copy.deepcopy(context["cabol-main"])
        qualified_ref["evidence"][1]["artifact_identity"]["namespace"] = "cabol-main"
        refresh_runtime_receipt(qualified_ref)
        refresh_digest(qualified_ref)
        with self.subTest(runtime_case="foreign-artifact-namespace-substitution"):
            self.assertTrue(schema.audit_reconciliation(row, qualified_ref, final=True, trusted_authorities={"cabol-main": qualified_ref, "B": foreign}))

        for label, identity in (
            ("artifact-identity-wrong-kind", {"namespace": "B", "kind": "product", "local_id": "artifact-1"}),
            ("artifact-identity-missing-kind", {"namespace": "B", "local_id": "artifact-1"}),
            ("artifact-identity-null", None),
            ("artifact-identity-list", []),
        ):
            bad_identity = copy.deepcopy(context["cabol-main"])
            bad_identity["evidence"][1]["artifact_identity"] = identity
            refresh_runtime_receipt(bad_identity)
            refresh_digest(bad_identity)
            with self.subTest(runtime_case=label):
                self.assertTrue(schema.audit_reconciliation(row, bad_identity, final=True, trusted_authorities={"cabol-main": bad_identity, "B": foreign}))

        for label, field, identity in (
            ("product-identity-namespace", "product_identity", {"namespace": "cabol-main", "kind": "product", "local_id": "compiled-plan"}),
            ("producer-identity-local-id", "producer_identity", {"namespace": "B", "kind": "occurrence", "local_id": "other-call"}),
        ):
            bad_identity = copy.deepcopy(context["cabol-main"])
            bad_identity["evidence"][1][field] = identity
            refresh_runtime_receipt(bad_identity)
            refresh_digest(bad_identity)
            with self.subTest(runtime_case=label):
                self.assertTrue(schema.audit_reconciliation(row, bad_identity, final=True, trusted_authorities={"cabol-main": bad_identity, "B": foreign}))

        peer_ref = copy.deepcopy(foreign)
        peer_artifact = peer_ref["artifacts"][0]
        peer_artifact.pop("data")
        peer_artifact["content_ref"] = "peer-artifact"
        peer_ref["content_registry"].append({
            "local_id": "peer-artifact", "kind": "compiled-uplc", **content(foreign_artifact),
        })
        refresh_digest(peer_ref)
        with self.subTest(runtime_case="qualified-artifact-content-ref-control"):
            self.assertEqual(schema.audit_reconciliation(row, auth, final=True, trusted_authorities={"cabol-main": auth, "B": peer_ref}), [])

        peer_bad = copy.deepcopy(peer_ref)
        peer_bad["artifacts"][0]["content_ref"] = "missing-peer-artifact"
        refresh_digest(peer_bad)
        with self.subTest(runtime_case="qualified-artifact-content-ref-missing"):
            self.assertTrue(schema.audit_reconciliation(row, auth, final=True, trusted_authorities={"cabol-main": auth, "B": peer_bad}))

        # The candidate keeps the local artifact and producer identity while
        # selecting B.compiled-plan in the trusted argument inventory.
        wrong = copy.deepcopy(context["cabol-main"])
        wrong["evidence"][1].pop("artifact_identity")
        wrong["evidence"][1]["artifact_sha256"] = wrong["artifacts"][0]["sha256"]
        wrong["evidence"][1]["runtime_vector"]["arguments"][0].update(
            namespace="cabol-main", sha256=wrong["artifacts"][0]["sha256"],
        )
        refresh_runtime_receipt(wrong)
        refresh_digest(wrong)
        with self.subTest(runtime_case="foreign-product-must-bind-artifact-producer"):
            self.assertTrue(schema.audit_reconciliation(row, wrong, final=True, trusted_authorities={"cabol-main": wrong, "B": foreign}))

        success, success_row = runtime_authority_fixture()
        success["predicates"][1]["verdict"] = "success"
        success["evidence"][1]["actual_verdict"] = "success"
        success["evidence"][1]["artifact_sha256"] = "0" * 64
        success["evidence"][1]["runtime_vector"]["result"]["disposition"] = "success"
        success_row["disposition"] = "supported-positive"
        success_row["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["expectation"]["verdict"] = "success"
        success_row["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["observation"]["actual_verdict"] = "success"
        refresh_runtime_receipt(success)
        refresh_digest(success)
        with self.subTest(runtime_case="success-artifact-hash"):
            self.assertTrue(schema.audit_reconciliation(success_row, success, final=True))

    def test_dependency_aliases_are_rejected_without_losing_open_obligations(self) -> None:
        auth, row = runtime_authority_fixture()
        with self.subTest(dependency_case="control"):
            self.assertEqual(schema.audit_reconciliation(row, auth, final=True), [])

        duplicate = copy.deepcopy(auth)
        duplicate["dependencies"].insert(0, {
            **duplicate["dependencies"][0], "closure": "open", "evidence_refs": [],
        })
        refresh_digest(duplicate)
        with self.subTest(dependency_case="duplicate-open-then-closed"):
            self.assertTrue(schema.audit_reconciliation(row, duplicate, final=True))

        alias_only = copy.deepcopy(auth)
        alias_only["obligations"] = alias_only.pop("dependencies")
        alias_only["obligations"].append({
            "local_id": "unused-analysis", "owner": "controller",
            "work_package": "stage0", "row_id": row["id"],
            "subject": "runtime-call", "stage_id": "runtime", "phase": "runtime",
            "evidence_refs": [], "closure": "open", "kind": "analysis",
        })
        refresh_digest(alias_only)
        with self.subTest(dependency_case="alias-only-unused-open"):
            errors = schema.audit_reconciliation(row, alias_only, final=True)
            self.assertIn("authority uses unsupported field obligations; use dependencies", errors)
        canonical_open = copy.deepcopy(auth)
        canonical_open["dependencies"].append(copy.deepcopy(alias_only["obligations"][-1]))
        refresh_digest(canonical_open)
        self.assertIn("final audit has unresolved dependency unused-analysis", schema.audit_reconciliation(row, canonical_open, final=True))

    def test_namespaced_graph_includes_declared_and_inferred_edges(self) -> None:
        context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
        with self.subTest(graph_case="acyclic-control"):
            self.assertEqual(schema.validate_authority(context["A"], trusted_authorities=context), [])

        # B.foreign-plan -> B.tail is declared; B.tail -> A.plan and
        # A.plan -> B.foreign-plan are inferred qualified edges. Keep both
        # physical source slices and use the transform sink for the tail call.
        host = b"let foreign_plan = Fixture.compile input\nlet tail = Fixture.transform A.plan\nlet () = assert (Fixture.ok foreign_plan)\n"
        context["B"]["hosts"][0].update(content(host))
        context["B"]["sources"][1].update(content(host))
        context["B"]["predicates"][0].update(
            source_sha256=context["B"]["sources"][1]["sha256"],
            assertion="let () = assert (Fixture.ok foreign_plan)",
        )
        context["B"]["sinks"].append({
            "local_id": "transform", "resolved": "Fixture.transform",
            "language": "cabol", "result_type": "Fixture.plan",
        })
        context["B"]["products"].append({
            "local_id": "tail", "type": "Fixture.plan", "producer": "tail-call",
        })
        context["B"]["products"][0]["dependencies"] = ["tail"]
        context["B"]["cross_authority_refs"] = [{
            "local_id": "A-plan", "authority_id": "A", "target_ref": "plan",
            "kind": "product", "type": "Fixture.plan",
        }]
        tail_occurrence = copy.deepcopy(context["B"]["occurrences"][0])
        tail_occurrence["local_id"] = "tail-call"
        transform_start = host.index(b"Fixture.transform A.plan")
        argument_start = host.index(b"A.plan", transform_start)
        compile_start = host.index(b"Fixture.compile input")
        tail_occurrence["sink_ref"] = "transform"
        tail_occurrence["expression_span"] = {"byte_start": transform_start, "byte_end": transform_start + len(b"Fixture.transform A.plan")}
        tail_occurrence["arguments"][0]["span"] = {"byte_start": argument_start, "byte_end": argument_start + len(b"A.plan")}
        tail_occurrence["arguments"][0]["resolution"] = {
            "kind": "product", "product_ref": "plan", "authority_id": "A", "type": "Fixture.plan",
        }
        context["B"]["occurrences"][0]["expression_span"] = {"byte_start": compile_start, "byte_end": compile_start + len(b"Fixture.compile input")}
        context["B"]["occurrences"][0]["arguments"][0]["span"] = {"byte_start": host.index(b"input", compile_start), "byte_end": host.index(b"input", compile_start) + len(b"input")}
        tail_occurrence["stages"][0] = {**tail_occurrence["stages"][0], "subject": "tail-call"}
        tail_occurrence["row_id"] = context["B"]["occurrences"][0]["row_id"]
        context["B"]["occurrences"].append(tail_occurrence)
        context["B"]["dependencies"].append({**context["B"]["dependencies"][0], "local_id": "execute-tail", "subject": "tail-call"})
        refresh_digest(context["B"])
        with self.subTest(graph_case="mixed-declared-inferred-cycle"):
            self.assertTrue(schema.validate_authority(context["A"], trusted_authorities=context))

    def test_mandatory_expression_and_argument_spans_reject_null_and_bad_shapes(self) -> None:
        auth, _ = runtime_authority_fixture()
        self.assertEqual(schema.validate_authority(auth), [])
        for label, mutation in (
            ("expression-missing", lambda occurrence: occurrence.pop("expression_span")),
            ("expression-null", lambda occurrence: occurrence.update(expression_span=None)),
            ("expression-malformed", lambda occurrence: occurrence.update(expression_span={"byte_start": 1})),
            ("expression-zero-width", lambda occurrence: occurrence.update(expression_span={"byte_start": 1, "byte_end": 1})),
            ("argument-missing", lambda occurrence: occurrence["arguments"][0].pop("span")),
            ("argument-null", lambda occurrence: occurrence["arguments"][0].update(span=None)),
            ("argument-malformed", lambda occurrence: occurrence["arguments"][0].update(span={"byte_end": 1})),
            ("argument-zero-width", lambda occurrence: occurrence["arguments"][0].update(span={"byte_start": 1, "byte_end": 1})),
        ):
            bad = copy.deepcopy(auth)
            mutation(bad["occurrences"][0])
            refresh_digest(bad)
            with self.subTest(span_case=label):
                self.assertTrue(schema.validate_authority(bad))

    def test_actual_seven_authority_shape_guards_have_paired_controls(self) -> None:
        """Run every malformed authority value through every public path."""
        auth, fixture_row = runtime_authority_fixture()
        auth["hosts"][0]["path"] = "src/client.cabol"
        fixture_row["id"] = "cabol:src/client.cabol"
        fixture_row["path"] = "src/client.cabol"
        for occurrence in auth["occurrences"]:
            occurrence["row_id"] = fixture_row["id"]
        for dependency in auth["dependencies"]:
            dependency["row_id"] = fixture_row["id"]
        refresh_digest(auth)

        families = {
            "dependency-kind": (lambda value, malformed: value["dependencies"][0].update(kind=malformed), "dependency .* has an empty or malformed kind"),
            "occurrence-row-id": (lambda value, malformed: value["occurrences"][0].update(row_id=malformed), "(is attached to an unknown row|trusted authority has no occurrence for this row|dependency .* is bound to the wrong row)"),
            "occurrence-stage-id": (lambda value, malformed: value["occurrences"][0]["stages"][0].update(id=malformed), "occurrence .* has an empty or malformed trusted stage id"),
            "argument-resolution-kind": (lambda value, malformed: value["occurrences"][0]["arguments"][0]["resolution"].update(kind=malformed), "occurrence .* has an invalid argument resolution"),
            "runtime-sink-ref": (lambda value, malformed: value["occurrences"][1].update(sink_ref=malformed), "occurrence .* names an unknown sink"),
            "runtime-argument-product-ref": (lambda value, malformed: value["occurrences"][1]["arguments"][0]["resolution"].update(product_ref=malformed), "occurrence .* names an unknown argument product"),
            "source-local-id": (lambda value, malformed: value["sources"][0].update(local_id=malformed), "authority sources contains a duplicate or missing local_id"),
        }
        malformed_values = {
            "null": None, "bool-true": True, "bool-false": False,
            "int": 7, "list": [], "map": {},
        }

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source_path = root / "src/client.cabol"
            source_path.parent.mkdir(parents=True)
            source_path.write_bytes(base64.b64decode(auth["hosts"][0]["data"]))
            subprocess.run(["git", "init", "-q", "-b", "master"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "config", "user.email", "fixture@example.invalid"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "config", "user.name", "Fixture"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "add", "src/client.cabol"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "census source"], cwd=root, check=True, timeout=30)
            census = subprocess.run(["git", "rev-parse", "HEAD"], cwd=root, check=True, capture_output=True, text=True, timeout=30).stdout.strip()
            auth["census_commit"] = census
            authority_path = root / "authority.json"
            catalog_path = root / "catalog.json"
            preflight = root / checker.PREFLIGHT
            preflight.parent.mkdir(parents=True)

            def write_enrollment(candidate: dict[str, object]) -> tuple[str, str]:
                authority_path.write_bytes((json.dumps(candidate, sort_keys=True) + "\n").encode())
                authority_hash = hashlib.sha256(authority_path.read_bytes()).hexdigest()
                catalog = {"schema": schema.CATALOG_SCHEMA, "entries": [{
                    "authority_id": "cabol-main", "schema": schema.AUTHORITY_SCHEMA,
                    "path": "authority.json", "sha256": authority_hash,
                    "census_commit": census, "languages": ["cabol"],
                    "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
                    "source_report_sha256": "f" * 64, "review_reference": "fixture-review",
                }]}
                catalog_path.write_bytes((json.dumps(catalog, sort_keys=True) + "\n").encode())
                preflight.write_text(json.dumps({"migration_census_commit": census, "controller": {"head": census}}), encoding="utf-8")
                return authority_hash, hashlib.sha256(catalog_path.read_bytes()).hexdigest()

            authority_hash, catalog_hash = write_enrollment(auth)
            subprocess.run(["git", "add", "authority.json", "catalog.json", str(preflight.relative_to(root))], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "trusted fixture metadata"], cwd=root, check=True, timeout=30)
            expected = _fixture_expected_document(checker, root, catalog_path)
            expected_row = next(item for item in expected["rows"] if item["id"] == fixture_row["id"])
            expected_row.update(copy.deepcopy(fixture_row))
            expected_row.update({
                "baseline_status": "measured", "open_dependencies": [],
                "old_public_route": "fixture route", "public_invocation": "fixture invocation",
                "purpose": "SPENDING", "abi": "Plutus V3", "behavior": "fixture behavior",
                "replacement_path": "dist/cabol.plutus", "replacement_sha256": "a" * 64,
                "replacement_evidence": [{"kind": "artifact", "reference": "fixture-artifact"}],
                "required_features": ["fixture"], "required_features_basis": "fixture source review",
                "baseline_evidence": [{"kind": "source-review", "reference": "fixture"}],
                "review": [{"kind": "review", "reference": "fixture"}],
                "embedded_inventory_status": "not-applicable",
            })
            expected["occurrence_authority_path"] = "authority.json"
            expected["occurrence_authority_sha256"] = authority_hash
            expected["occurrence_authority_catalog_path"] = "catalog.json"
            expected["occurrence_authority_catalog_sha256"] = catalog_hash
            expected["occurrence_authorities"] = [{
                key: value for key, value in {
                    "authority_id": "cabol-main", "path": "authority.json", "sha256": authority_hash,
                    "schema": schema.AUTHORITY_SCHEMA, "languages": ["cabol"],
                    "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
                }.items()
            }]
            ledger_path = root / checker.LEDGER
            ledger_path.parent.mkdir(parents=True, exist_ok=True)
            ledger_path.write_bytes(checker._encoded(expected))
            pin_patches = (
                mock.patch.object(checker, "OCCURRENCE_AUTHORITY", Path("authority.json")),
                mock.patch.object(checker, "OCCURRENCE_AUTHORITY_SHA256", authority_hash),
                mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")),
                mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", catalog_hash),
            )

            def run_cli(flag: str) -> tuple[int, str]:
                stderr = io.StringIO()
                stdout = io.StringIO()
                with contextlib.redirect_stderr(stderr), contextlib.redirect_stdout(stdout):
                    status = checker.main(["--repo", str(root), flag])
                return status, stderr.getvalue()

            with pin_patches[0], pin_patches[1], pin_patches[2], pin_patches[3]:
                loaded, load_errors = checker._load_catalog_authority(root, "cabol-main")
                self.assertIsNotNone(loaded)
                self.assertEqual(load_errors, [])
                self.assertEqual(checker.validate_document(expected, expected, repo=root), [])
                self.assertEqual(schema.validate_authority(auth), [])
                self.assertEqual(schema.audit_document({"rows": [fixture_row]}, {"cabol-main": auth}), [])
                self.assertEqual(schema.audit_document({"rows": [fixture_row]}, {"cabol-main": auth}, final=True), [])
                for family, (mutate, diagnostic) in families.items():
                    for value_name, malformed in malformed_values.items():
                        with self.subTest(shape_family=family, malformed_value=value_name):
                            candidate_auth = copy.deepcopy(auth)
                            mutate(candidate_auth, malformed)
                            refresh_digest(candidate_auth)
                            authority_hash, catalog_hash = write_enrollment(candidate_auth)
                            candidate = copy.deepcopy(expected)
                            candidate["occurrence_authority_sha256"] = authority_hash
                            candidate["occurrence_authorities"][0]["sha256"] = authority_hash
                            candidate["occurrence_authority_catalog_sha256"] = catalog_hash
                            ledger_path.write_bytes(checker._encoded(candidate))
                            with mock.patch.object(checker, "OCCURRENCE_AUTHORITY_SHA256", authority_hash), mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", catalog_hash):
                                loaded, loader_errors = checker._load_catalog_authority(root, "cabol-main")
                                self.assertIsNotNone(loaded)
                                self.assertTrue(any(re.search(diagnostic, error) for error in loader_errors), loader_errors)
                                validation_errors = checker.validate_document(expected, candidate, repo=root)
                                self.assertRegex("\n".join(validation_errors), diagnostic)
                                for audit_kind in ("stage0", "final"):
                                    status, stderr = run_cli("--stage0-audit" if audit_kind == "stage0" else "--audit")
                                    self.assertNotEqual(status, 0)
                                    self.assertRegex(stderr, diagnostic)
                            errors_authority = schema.validate_authority(candidate_auth)
                            self.assertRegex("\n".join(errors_authority), diagnostic)
                            self.assertRegex("\n".join(schema.audit_document({"rows": [fixture_row]}, {"cabol-main": candidate_auth})), diagnostic)
                            self.assertRegex("\n".join(schema.audit_document({"rows": [fixture_row]}, {"cabol-main": candidate_auth}, final=True)), diagnostic)
                combined = copy.deepcopy(auth)
                for mutate, _diagnostic in families.values():
                    mutate(combined, [])
                refresh_digest(combined)
                authority_hash, catalog_hash = write_enrollment(combined)
                combined_candidate = copy.deepcopy(expected)
                combined_candidate["occurrence_authority_sha256"] = authority_hash
                combined_candidate["occurrence_authorities"][0]["sha256"] = authority_hash
                combined_candidate["occurrence_authority_catalog_sha256"] = catalog_hash
                ledger_path.write_bytes(checker._encoded(combined_candidate))
                with mock.patch.object(checker, "OCCURRENCE_AUTHORITY_SHA256", authority_hash), mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", catalog_hash):
                    combined_errors = checker.validate_document(expected, combined_candidate, repo=root)
                    for _family, (_mutate, diagnostic) in families.items():
                        self.assertRegex("\n".join(combined_errors), diagnostic)
                    for flag in ("--stage0-audit", "--audit"):
                        status, stderr = run_cli(flag)
                        self.assertNotEqual(status, 0)
                        for _family, (_mutate, diagnostic) in families.items():
                            self.assertRegex(stderr, diagnostic)
                ledger_path.write_bytes(checker._encoded(expected))

    def test_valid_closed_analysis_and_provenance_have_exact_zero_errors(self) -> None:
        """Exercise closed analysis/provenance bindings through real enrollment."""
        auth, fixture_row = runtime_authority_fixture()
        auth["hosts"][0]["path"] = "src/client.cabol"
        fixture_row["id"] = "cabol:src/client.cabol"
        fixture_row["path"] = "src/client.cabol"
        for occurrence in auth["occurrences"]:
            occurrence["row_id"] = fixture_row["id"]
        for dependency in auth["dependencies"]:
            dependency["row_id"] = fixture_row["id"]
        source = next(item for item in auth["sources"] if item["local_id"] == "assertion-source")
        for kind in ("analysis", "provenance"):
            evidence_id = f"{kind}-evidence"
            evidence = {
                "local_id": evidence_id, "kind": kind, "trusted": True,
                "subject": "compile-call", "phase": "compile", "domain": "source-language",
                "actual_verdict": "success", "tool": f"fixture-{kind}",
                "source_ref": "assertion-source", "source_sha256": source["sha256"],
                "inputs": ["assertion-source"],
                "input_identities": [{"namespace": "cabol-main", "kind": "source", "local_id": "assertion-source"}],
            }
            evidence["facts"] = {key: evidence[key] for key in ("subject", "phase", "domain", "actual_verdict", "tool", "inputs")}
            evidence.update(content(schema.canonical(evidence)))
            auth["evidence"].append(evidence)
            auth["dependencies"].append({
                "local_id": f"{kind}-compile", "owner": "controller", "work_package": f"stage0-{kind}",
                "row_id": fixture_row["id"], "subject": "compile-call", "stage_id": "compile",
                "phase": "compile", "domain": "source-language", "evidence_refs": [evidence_id],
                "closure": "closed", "kind": kind,
            })
        refresh_digest(auth)

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source_path = root / "src/client.cabol"
            source_path.parent.mkdir(parents=True)
            source_path.write_bytes(base64.b64decode(auth["hosts"][0]["data"]))
            subprocess.run(["git", "init", "-q", "-b", "master"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "config", "user.email", "fixture@example.invalid"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "config", "user.name", "Fixture"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "add", "src/client.cabol"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "census source"], cwd=root, check=True, timeout=30)
            census = subprocess.run(["git", "rev-parse", "HEAD"], cwd=root, check=True, capture_output=True, text=True, timeout=30).stdout.strip()
            auth["census_commit"] = census
            authority_path = root / "authority.json"
            catalog_path = root / "catalog.json"
            preflight = root / checker.PREFLIGHT
            preflight.parent.mkdir(parents=True)

            def write_enrollment(candidate: dict[str, object]) -> tuple[str, str]:
                authority_path.write_bytes((json.dumps(candidate, sort_keys=True) + "\n").encode())
                authority_hash = hashlib.sha256(authority_path.read_bytes()).hexdigest()
                catalog = {"schema": schema.CATALOG_SCHEMA, "entries": [{
                    "authority_id": "cabol-main", "schema": schema.AUTHORITY_SCHEMA,
                    "path": "authority.json", "sha256": authority_hash,
                    "census_commit": census, "languages": ["cabol"],
                    "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
                    "source_report_sha256": "f" * 64, "review_reference": "fixture-review",
                }]}
                catalog_path.write_bytes((json.dumps(catalog, sort_keys=True) + "\n").encode())
                preflight.write_text(json.dumps({"migration_census_commit": census, "controller": {"head": census}}), encoding="utf-8")
                return authority_hash, hashlib.sha256(catalog_path.read_bytes()).hexdigest()

            authority_hash, catalog_hash = write_enrollment(auth)
            subprocess.run(["git", "add", "authority.json", "catalog.json", str(preflight.relative_to(root))], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "trusted fixture metadata"], cwd=root, check=True, timeout=30)
            expected = _fixture_expected_document(checker, root, catalog_path)
            expected_row = next(item for item in expected["rows"] if item["id"] == fixture_row["id"])
            expected_row.update(copy.deepcopy(fixture_row))
            expected_row.update({
                "baseline_status": "measured", "open_dependencies": [],
                "old_public_route": "fixture route", "public_invocation": "fixture invocation",
                "purpose": "SPENDING", "abi": "Plutus V3", "behavior": "fixture behavior",
                "replacement_path": "dist/cabol.plutus", "replacement_sha256": "a" * 64,
                "replacement_evidence": [{"kind": "artifact", "reference": "fixture-artifact"}],
                "required_features": ["fixture"], "required_features_basis": "fixture source review",
                "baseline_evidence": [{"kind": "source-review", "reference": "fixture"}],
                "review": [{"kind": "review", "reference": "fixture"}],
                "embedded_inventory_status": "not-applicable",
            })
            expected["occurrence_authority_path"] = "authority.json"
            expected["occurrence_authority_sha256"] = authority_hash
            expected["occurrence_authority_catalog_path"] = "catalog.json"
            expected["occurrence_authority_catalog_sha256"] = catalog_hash
            expected["occurrence_authorities"] = [{
                "authority_id": "cabol-main", "path": "authority.json", "sha256": authority_hash,
                "schema": schema.AUTHORITY_SCHEMA, "languages": ["cabol"],
                "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
            }]
            ledger_path = root / checker.LEDGER
            ledger_path.parent.mkdir(parents=True, exist_ok=True)
            ledger_path.write_bytes(checker._encoded(expected))
            pins = (
                mock.patch.object(checker, "OCCURRENCE_AUTHORITY", Path("authority.json")),
                mock.patch.object(checker, "OCCURRENCE_AUTHORITY_SHA256", authority_hash),
                mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")),
                mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", catalog_hash),
            )

            def candidate_document(candidate_hash: str, candidate_catalog_hash: str) -> dict[str, object]:
                candidate = copy.deepcopy(expected)
                candidate["occurrence_authority_sha256"] = candidate_hash
                candidate["occurrence_authorities"][0]["sha256"] = candidate_hash
                candidate["occurrence_authority_catalog_sha256"] = candidate_catalog_hash
                return candidate

            def run_cli(flag: str) -> tuple[int, str]:
                stderr = io.StringIO()
                stdout = io.StringIO()
                with contextlib.redirect_stderr(stderr), contextlib.redirect_stdout(stdout):
                    status = checker.main(["--repo", str(root), flag])
                return status, stderr.getvalue()

            with pins[0], pins[1], pins[2], pins[3]:
                self.assertEqual(schema.validate_authority(auth), [])
                document = {"rows": [fixture_row]}
                self.assertEqual(schema.audit_document(document, {"cabol-main": auth}), [])
                self.assertEqual(schema.audit_document(document, {"cabol-main": auth}, final=True), [])
                loaded, load_errors = checker._load_catalog_authority(root, "cabol-main")
                self.assertIsNotNone(loaded)
                self.assertEqual(load_errors, [])
                self.assertEqual(checker.validate_document(expected, expected, repo=root), [])
                self.assertEqual(run_cli("--stage0-audit")[0], 0)
                self.assertEqual(run_cli("--audit")[0], 0)

                malformed_values = {
                    "null": None, "bool-true": True, "bool-false": False,
                    "int": 7, "list": [], "map": {},
                }
                diagnostics = {
                    "analysis": "dependency analysis-compile analysis needs matching evidence",
                    "provenance": "dependency provenance-compile provenance needs matching evidence",
                }
                for kind in ("analysis", "provenance"):
                    for value_name, malformed in malformed_values.items():
                        candidate_auth = copy.deepcopy(auth)
                        evidence = next(item for item in candidate_auth["evidence"] if item["local_id"] == f"{kind}-evidence")
                        evidence["kind"] = malformed
                        payload = {key: value for key, value in evidence.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}}
                        evidence.update(content(schema.canonical(payload)))
                        refresh_digest(candidate_auth)
                        candidate_hash, candidate_catalog_hash = write_enrollment(candidate_auth)
                        candidate = candidate_document(candidate_hash, candidate_catalog_hash)
                        ledger_path.write_bytes(checker._encoded(candidate))
                        diagnostic = diagnostics[kind]
                        with self.subTest(kind=kind, malformed_value=value_name):
                            with mock.patch.object(checker, "OCCURRENCE_AUTHORITY_SHA256", candidate_hash), mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", candidate_catalog_hash):
                                loaded, errors = checker._load_catalog_authority(root, "cabol-main")
                                self.assertIsNotNone(loaded)
                                self.assertTrue(any(diagnostic in error for error in errors), errors)
                                validation_errors = checker.validate_document(expected, candidate, repo=root)
                                self.assertTrue(any(diagnostic in error for error in validation_errors), validation_errors)
                                for flag in ("--stage0-audit", "--audit"):
                                    status, stderr = run_cli(flag)
                                    self.assertNotEqual(status, 0)
                                    self.assertIn(diagnostic, stderr)
                            self.assertIn(diagnostic, schema.validate_authority(candidate_auth))
                            self.assertIn(diagnostic, schema.audit_document(document, {"cabol-main": candidate_auth}))
                            self.assertIn(diagnostic, schema.audit_document(document, {"cabol-main": candidate_auth}, final=True))

                combined = copy.deepcopy(auth)
                for kind in ("analysis", "provenance"):
                    evidence = next(item for item in combined["evidence"] if item["local_id"] == f"{kind}-evidence")
                    evidence["kind"] = []
                    payload = {key: value for key, value in evidence.items() if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}}
                    evidence.update(content(schema.canonical(payload)))
                refresh_digest(combined)
                combined_hash, combined_catalog_hash = write_enrollment(combined)
                ledger_path.write_bytes(checker._encoded(candidate_document(combined_hash, combined_catalog_hash)))
                with mock.patch.object(checker, "OCCURRENCE_AUTHORITY_SHA256", combined_hash), mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", combined_catalog_hash):
                    combined_errors = checker.validate_document(expected, candidate_document(combined_hash, combined_catalog_hash), repo=root)
                    for diagnostic in diagnostics.values():
                        self.assertIn(diagnostic, combined_errors)
                    for flag in ("--stage0-audit", "--audit"):
                        status, stderr = run_cli(flag)
                        self.assertNotEqual(status, 0)
                        for diagnostic in diagnostics.values():
                            self.assertIn(diagnostic, stderr)
                ledger_path.write_bytes(checker._encoded(expected))

    def test_runtime_source_reference_shapes_are_structured_rejections(self) -> None:
        for label, value in (("list", []), ("map", {})):
            auth, row = runtime_authority_fixture()
            auth["occurrences"][1]["arguments"][1]["resolution"] = {
                "kind": "source", "source_ref": value,
            }
            refresh_digest(auth)
            document = {"rows": [row]}
            with self.subTest(runtime_source_ref=label):
                try:
                    errors_authority = schema.validate_authority(auth)
                    errors_stage0 = schema.audit_document(document, {"cabol-main": auth})
                    errors_final = schema.audit_document(document, {"cabol-main": auth}, final=True)
                except Exception as error:  # pragma: no cover - public safety contract
                    self.fail(f"runtime source_ref {label} raised {type(error).__name__}: {error}")
                self.assertTrue(errors_authority)
                self.assertTrue(errors_stage0)
                self.assertTrue(errors_final)

    def test_runtime_source_reference_reaches_both_public_cli_paths(self) -> None:
        """A valid runtime source argument remains covered after CLI enrollment."""
        auth, fixture_row = runtime_authority_fixture()
        fixture_row["id"] = "cabol:src/client.cabol"
        fixture_row["path"] = "src/client.cabol"
        for occurrence in auth["occurrences"]:
            occurrence["row_id"] = fixture_row["id"]
        for dependency in auth["dependencies"]:
            dependency["row_id"] = fixture_row["id"]
        auth["hosts"][0]["path"] = fixture_row["path"]
        runtime = auth["occurrences"][1]
        runtime["arguments"][1]["resolution"] = {"kind": "source", "source_ref": "program-source"}
        receipt = auth["evidence"][1]
        receipt["inputs"] = ["compiled-plan", "program-source"]
        receipt["input_identities"] = [
            {"namespace": "cabol-main", "kind": "product", "local_id": "compiled-plan"},
            {"namespace": "cabol-main", "kind": "source", "local_id": "program-source"},
        ]
        receipt["source_ref"] = "program-source"
        receipt["source_sha256"] = auth["sources"][0]["sha256"]
        receipt.pop("input_ref", None)
        receipt["runtime_vector"]["arguments"][1] = {
            "index": 1, "namespace": "cabol-main", "kind": "source",
            "type": None, "ref": "program-source", "sha256": auth["sources"][0]["sha256"],
        }
        refresh_runtime_receipt(auth)
        refresh_digest(auth)
        self.assertEqual(schema.validate_authority(auth), [])

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source_path = root / "src/client.cabol"
            source_path.parent.mkdir(parents=True)
            source_path.write_bytes(base64.b64decode(auth["hosts"][0]["data"]))
            subprocess.run(["git", "init", "-q", "-b", "master"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "config", "user.email", "fixture@example.invalid"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "config", "user.name", "Fixture"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "add", "src/client.cabol"], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "census source"], cwd=root, check=True, timeout=30)
            census = subprocess.run(["git", "rev-parse", "HEAD"], cwd=root, check=True, capture_output=True, text=True, timeout=30).stdout.strip()
            auth["census_commit"] = census
            refresh_digest(auth)
            authority_path = root / "authority.json"
            authority_path.write_bytes((json.dumps(auth, sort_keys=True) + "\n").encode())
            catalog = {"schema": schema.CATALOG_SCHEMA, "entries": [{
                "authority_id": "cabol-main", "schema": schema.AUTHORITY_SCHEMA,
                "path": "authority.json", "sha256": hashlib.sha256(authority_path.read_bytes()).hexdigest(),
                "census_commit": census, "languages": ["cabol"],
                "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
                "source_report_sha256": "f" * 64, "review_reference": "fixture-review",
            }]}
            catalog_path = root / "catalog.json"
            catalog_path.write_bytes((json.dumps(catalog, sort_keys=True) + "\n").encode())
            preflight = root / checker.PREFLIGHT
            preflight.parent.mkdir(parents=True)
            preflight.write_text(json.dumps({"migration_census_commit": census, "controller": {"head": census}}), encoding="utf-8")
            subprocess.run(["git", "add", "authority.json", "catalog.json", str(preflight.relative_to(root))], cwd=root, check=True, timeout=30)
            subprocess.run(["git", "commit", "-qm", "trusted fixture metadata"], cwd=root, check=True, timeout=30)

            expected = _fixture_expected_document(checker, root, catalog_path)
            expected_row = next(item for item in expected["rows"] if item["id"] == fixture_row["id"])
            expected_row["reconciliation"] = copy.deepcopy(fixture_row["reconciliation"])
            expected_row.update({
                "baseline_status": "measured", "open_dependencies": [],
                "old_public_route": "fixture route", "public_invocation": "fixture invocation",
                "purpose": "SPENDING", "abi": "Plutus V3", "behavior": "fixture behavior",
                "replacement_path": "dist/cabol.plutus", "replacement_sha256": "a" * 64,
                "replacement_evidence": [{"kind": "artifact", "reference": "fixture-artifact"}],
                "required_features": ["fixture"], "required_features_basis": "fixture source review",
                "baseline_evidence": [{"kind": "source-review", "reference": "fixture"}],
                "review": [{"kind": "review", "reference": "fixture"}],
                "embedded_inventory_status": "not-applicable",
            })
            expected["occurrence_authority_path"] = "authority.json"
            expected["occurrence_authority_sha256"] = hashlib.sha256(authority_path.read_bytes()).hexdigest()
            expected["occurrence_authority_catalog_path"] = "catalog.json"
            expected["occurrence_authority_catalog_sha256"] = hashlib.sha256(catalog_path.read_bytes()).hexdigest()
            expected["occurrence_authorities"] = [{key: catalog["entries"][0][key] for key in ("authority_id", "path", "sha256", "schema", "languages", "required_reconciliation_schema")}]
            ledger_path = root / checker.LEDGER
            ledger_path.parent.mkdir(parents=True, exist_ok=True)
            ledger_path.write_bytes(checker._encoded(expected))
            patches = (
                mock.patch.object(checker, "OCCURRENCE_AUTHORITY", Path("authority.json")),
                mock.patch.object(checker, "OCCURRENCE_AUTHORITY_SHA256", expected["occurrence_authority_sha256"]),
                mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")),
                mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", expected["occurrence_authority_catalog_sha256"]),
            )
            with patches[0], patches[1], patches[2], patches[3]:
                self.assertEqual(checker.validate_document(expected, expected, repo=root), [])
                self.assertEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                self.assertEqual(checker.main(["--repo", str(root), "--audit"]), 0)
                original_authority = authority_path.read_bytes()
                original_ledger = ledger_path.read_bytes()
                for label, value in (("runtime-source-list", []), ("runtime-source-map", {})):
                    mutated = copy.deepcopy(auth)
                    mutated["occurrences"][1]["arguments"][1]["resolution"]["source_ref"] = value
                    refresh_digest(mutated)
                    authority_path.write_bytes((json.dumps(mutated, sort_keys=True) + "\n").encode())
                    mutated_catalog = copy.deepcopy(catalog)
                    mutated_authority_sha = hashlib.sha256(authority_path.read_bytes()).hexdigest()
                    mutated_catalog["entries"][0]["sha256"] = mutated_authority_sha
                    catalog_path.write_bytes((json.dumps(mutated_catalog, sort_keys=True) + "\n").encode())
                    mutated_expected = copy.deepcopy(expected)
                    mutated_expected["occurrence_authorities"][0]["sha256"] = mutated_authority_sha
                    mutated_expected["occurrence_authority_sha256"] = mutated_authority_sha
                    mutated_expected["occurrence_authority_catalog_sha256"] = hashlib.sha256(catalog_path.read_bytes()).hexdigest()
                    ledger_path.write_bytes(checker._encoded(mutated_expected))
                    with self.subTest(runtime_source_ref=label):
                        with mock.patch.object(checker, "OCCURRENCE_AUTHORITY_SHA256", mutated_authority_sha), mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()):
                            self.assertNotEqual(checker.main(["--repo", str(root), "--stage0-audit"]), 0)
                            self.assertNotEqual(checker.main(["--repo", str(root), "--audit"]), 0)
                    authority_path.write_bytes(original_authority)
                    catalog_path.write_bytes((json.dumps(catalog, sort_keys=True) + "\n").encode())
                    ledger_path.write_bytes(original_ledger)

    def test_malformed_candidate_shapes_return_errors_without_exceptions(self) -> None:
        auth, row = runtime_authority_fixture()
        document = {"rows": [{**row, "reconciliation": copy.deepcopy(row["reconciliation"])}]}
        cases = {
            "expectation-null": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0].update(expectation=None),
            "occurrence-object": lambda candidate: candidate["rows"][0]["reconciliation"].update(occurrences=[{}]),
            "evidence-ref-object": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["observation"].update(evidence_refs=[{}]),
            "phase-list": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0].update(phase=[]),
            "phase-null": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0].update(phase=None),
            "domain-map": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0].update(domain={}),
            "domain-null": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0].update(domain=None),
            "expectation-verdict-map": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["expectation"].update(verdict={}),
            "expectation-verdict-null": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["expectation"].update(verdict=None),
            "guard-map": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["expectation"].update(guard_ref={}),
            "unknown-dependency-list": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0].update(expectation={"state": "unknown", "reason_ref": "reason-1", "dependency_id": []}),
            "unknown-dependency-null": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0].update(expectation={"state": "unknown", "reason_ref": "reason-1", "dependency_id": None}),
            "unknown-reason-map": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0].update(expectation={"state": "unknown", "reason_ref": {}, "dependency_id": "execution-runtime"}),
            "unknown-reason-null": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0].update(expectation={"state": "unknown", "reason_ref": None, "dependency_id": "execution-runtime"}),
            "observation-verdict-map": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["observation"].update(actual_verdict={}),
            "observation-verdict-null": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["observation"].update(actual_verdict=None),
            "outcomes-envelope-schema-list": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"].update(schema=[]),
            "outcomes-envelope-schema-map": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"].update(schema={}),
            "outcomes-envelope-schema-null": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"].update(schema=None),
            "outcomes-envelope-schema-bool": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"].update(schema=False),
            "outcomes-envelope-schema-int": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"].update(schema=1),
            "observed-dependency-list": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["observation"].update(dependency_id=[]),
            "observed-dependency-map": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["observation"].update(dependency_id={}),
            "observed-dependency-null": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["observation"].update(dependency_id=None),
            "observed-dependency-bool": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["observation"].update(dependency_id=False),
            "observed-dependency-int": lambda candidate: candidate["rows"][0]["reconciliation"]["outcomes"]["occurrences"]["runtime-call"]["stages"][0]["observation"].update(dependency_id=1),
        }
        for label, mutation in cases.items():
            candidate = copy.deepcopy(document)
            mutation(candidate)
            with self.subTest(candidate_shape=label):
                try:
                    errors_stage0 = schema.audit_document(candidate, {"cabol-main": auth}, final=False)
                    errors_final = schema.audit_document(candidate, {"cabol-main": auth}, final=True)
                    expected = {
                        "schema": "cabol.locked-surface-migration-ledger.v1",
                        "reviewed_base": "fixture", "census_commit": "fixture",
                        "scope": "fixture", "external_240_row_corpus_in_scope": False,
                        "rows": [row],
                    }
                    with mock.patch.object(checker, "_catalog_v2_requirements", return_value=({"cabol-main": auth}, [])):
                        errors_validate = checker.validate_document(expected, candidate, repo=Path.cwd())
                except Exception as error:  # pragma: no cover - documents the public safety contract
                    self.fail(f"{label} raised {type(error).__name__}: {error}")
                self.assertTrue(errors_stage0)
                self.assertTrue(errors_final)
                self.assertTrue(errors_validate)

    def test_malformed_authority_identifiers_return_structured_errors_without_exceptions(self) -> None:
        auth, row = runtime_authority_fixture()
        document = {"rows": [{**row, "reconciliation": copy.deepcopy(row["reconciliation"])}]}
        expected = {
            "schema": "cabol.locked-surface-migration-ledger.v1",
            "reviewed_base": "fixture", "census_commit": "fixture",
            "scope": "fixture", "external_240_row_corpus_in_scope": False,
            "rows": [row],
        }
        cases = {
            "host-kind-list": lambda candidate: candidate["hosts"][0].update(kind=[]),
            "occurrence-host-ref-map": lambda candidate: candidate["occurrences"][0].update(host_ref={}),
            "occurrence-sink-ref-list": lambda candidate: candidate["occurrences"][0].update(sink_ref=[]),
            "product-producer-map": lambda candidate: candidate["products"][0].update(producer={}),
            "product-type-list": lambda candidate: candidate["products"][0].update(type=[]),
            "sink-result-type-map": lambda candidate: candidate["sinks"][0].update(result_type={}),
        }
        for label, mutation in cases.items():
            candidate_auth = copy.deepcopy(auth)
            mutation(candidate_auth)
            refresh_digest(candidate_auth)
            with self.subTest(authority_identifier=label):
                try:
                    errors_authority = schema.validate_authority(candidate_auth)
                    with mock.patch.object(checker, "_catalog_v2_requirements", return_value=({"cabol-main": candidate_auth}, [])):
                        errors_stage0 = checker.audit_document(document, repo=Path.cwd())
                        errors_final = checker.audit_document(document, final=True, repo=Path.cwd())
                        errors_validate = checker.validate_document(expected, document, repo=Path.cwd())
                except Exception as error:  # pragma: no cover - public safety contract
                    self.fail(f"{label} raised {type(error).__name__}: {error}")
                self.assertTrue(errors_authority)
                self.assertTrue(errors_stage0)
                self.assertTrue(errors_final)
                self.assertTrue(errors_validate)

    def test_graph_keeps_every_product_produced_by_one_occurrence(self) -> None:
        context, _ = qualified_product_graph_fixture(foreign_product_id="foreign-plan")
        context["B"]["products"].append({
            "local_id": "alias-plan", "type": "Fixture.plan", "producer": "call",
        })
        for authority_value in context.values():
            refresh_digest(authority_value)
        with self.subTest(graph_case="two-products-valid-control"):
            self.assertEqual(
                schema.validate_authority(context["A"], trusted_authorities=context), []
            )

        # B's one transform call now consumes A.plan while still producing
        # both B products.  The cycle closes through the first product; an
        # implementation that stores only the last product loses this edge.
        host = b"let plan = Fixture.transform A.plan\nlet () = assert (Fixture.ok plan)\n"
        call = b"Fixture.transform A.plan"
        argument = b"A.plan"
        start = host.index(call)
        argument_start = host.index(argument, start)
        context["B"]["hosts"][0].update(content(host))
        context["B"]["sources"][1].update(content(host))
        occurrence = context["B"]["occurrences"][0]
        occurrence.update(
            sink_ref="sink",
            expression_span={"byte_start": start, "byte_end": start + len(call)},
            arguments=[{
                "role": "typed-input", "index": 0,
                "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument)},
                "resolution": {"kind": "product", "product_ref": "plan", "authority_id": "A", "type": "Fixture.plan"},
            }],
        )
        context["B"]["sinks"][0]["resolved"] = "Fixture.transform"
        context["B"]["predicates"][0].update(
            source_sha256=context["B"]["sources"][1]["sha256"],
            assertion="let () = assert (Fixture.ok plan)",
        )
        context["B"]["cross_authority_refs"] = [{
            "local_id": "A-plan", "authority_id": "A", "target_ref": "plan",
            "kind": "product", "type": "Fixture.plan",
        }]
        for authority_value in context.values():
            refresh_digest(authority_value)
        with self.subTest(graph_case="cycle-through-first-product"):
            self.assertTrue(schema.validate_authority(context["A"], trusted_authorities=context))

    def test_zero_arity_flag_and_empty_source_are_not_callable_proof(self) -> None:
        auth = authority()
        empty = content(b"")
        auth["sources"][0].update(empty)
        for predicate in auth["predicates"]:
            predicate.update(source_sha256=empty["sha256"])
        auth["evidence"] = []
        for dependency in auth["dependencies"]:
            dependency.update(closure="open", evidence_refs=[])
        refresh_digest(auth)
        self.assertEqual(schema.validate_authority(auth), [])
        for label, proof in (
            ("source-id", "source-1"),
            ("self-asserted-contract", {
                "callable_arity": 0,
                "source_ref": "source-1",
                "source_sha256": empty["sha256"],
                "sink_ref": "compile",
            }),
        ):
            with self.subTest(zero_arity_proof=label):
                candidate = copy.deepcopy(auth)
                candidate["occurrences"][0].update(
                    arguments=[], zero_arity=True, arity_proof=proof,
                    arity_source_ref="source-1", arity_sha256=empty["sha256"],
                )
                refresh_digest(candidate)
                self.assertTrue(schema.validate_authority(candidate))

    def test_non_invocation_still_requires_an_explicit_empty_inventory(self) -> None:
        for label, mutation in (
            ("missing", lambda occurrence: occurrence.pop("arguments")),
            ("null", lambda occurrence: occurrence.update(arguments=None)),
        ):
            with self.subTest(inventory=label):
                auth = authority()
                auth["occurrences"][0].update(non_invocation=True, classification="not-applicable")
                mutation(auth["occurrences"][0])
                refresh_digest(auth)
                self.assertTrue(schema.validate_authority(auth))

                row = {
                    "id": "shared:src/client.ml", "path": "src/client.ml",
                    "old_sha256": auth["hosts"][0]["sha256"], "old_bytes": auth["hosts"][0]["bytes"],
                    "reconciliation": {
                        "schema": schema.RECONCILIATION_SCHEMA,
                        "authority_id": "cabol-main", "occurrences": ["call-1"],
                        "outcomes": outcomes(),
                    },
                }
                self.assertTrue(schema.audit_reconciliation(row, auth, final=True))

    def test_constructor_proof_public_matrix(self) -> None:
        """C01-C10 and required value/span shapes reach every public path."""
        auth, row = runtime_authority_fixture()
        def erase_known_argument(value: dict[str, object]) -> None:
            producer = value["producers"][0]
            proof = value["product_proofs"][0]
            evidence = {"local_id": "known-argument-evidence", "kind": "classification", "trusted": True, "tool": "constructor-admission", "subject": proof["local_id"], "phase": "source", "domain": "source-language", "actual_verdict": "not-applicable", "source_ref": producer["source_ref"], "source_sha256": producer["source_sha256"], "host_ref": producer["host_ref"], "constructor_span": copy.deepcopy(producer["span"]), "constructor": proof["constructor"], "argument_spans": [copy.deepcopy(producer["arguments"][0]["span"])], "inputs": [producer["source_ref"]]}
            evidence.update(content(b"known constructor argument evidence"))
            value["evidence"].append(evidence)
            producer.update(arguments=[], nullary={"owner": "controller", "work_package": "stage0", "evidence_ref": "known-argument-evidence"})
        mutations = [
            ("argument-wrong-enrolled-source", lambda value: value["producers"][0]["arguments"][0]["resolution"].update(source_ref="program-source"), "argument source bytes do not match host"),
            ("argument-same-byte-wrong-identity", lambda value: (value["sources"].append({"local_id": "same-byte-program", "kind": "program-source", **content(b"0")}), value["producers"][0]["arguments"][0]["resolution"].update(source_ref="same-byte-program")), "literal argument source is not a literal record"),
            ("argument-source-alias", lambda value: value["producers"][0]["arguments"][0]["resolution"].update(source_id="program-source"), "unsupported field source_id; use source_ref"),
            ("argument-source-qualifier", lambda value: value["producers"][0]["arguments"][0]["resolution"].update(authority_id="foreign"), "argument source has an unsupported authority qualifier"),
            ("argument-wrong-token-span", lambda value: value["producers"][0]["arguments"][0].update(span=copy.deepcopy(value["producers"][0]["span"])), "argument source bytes do not match host"),
            ("C01-source-hash", lambda value: value["producers"][0].update(source_sha256="1" * 64), "source bytes are not bound"),
            ("C02-host", lambda value: value["producers"][0].update(host_ref="absent"), "host binding is not trusted"),
            ("C03-type", lambda value: value["producers"][0].update(type="Other"), "type does not match"),
            ("C04-output-ref", lambda value: value["producers"][0].update(output_ref="absent"), "output is not enrolled"),
            ("C05-output-hash", lambda value: value["producers"][0].update(output_sha256="1" * 64), "output bytes are not bound"),
            ("C06-producer-span", lambda value: value["producers"][0].update(span={"byte_start": 10000, "byte_end": 10001}), "span is invalid"),
            ("C07-proof-span", lambda value: value["product_proofs"][0].update(constructor_span={"byte_start": 10000, "byte_end": 10001}), "constructor span is invalid"),
            ("C08-proof-host", lambda value: value["product_proofs"][0].update(host_ref="absent"), "host binding is not trusted"),
            ("C09-constructor", lambda value: value["product_proofs"][0].update(constructor="Fixture.Data.Int 999"), "constructor does not match host bytes"),
            ("C10-cycle", lambda value: value["producers"][0].update(arguments=[{"role": "self", "index": 0, "span": copy.deepcopy(value["producers"][0]["span"]), "resolution": {"kind": "product", "product_ref": "data-zero", "type": "Data"}}]), "input graph contains a cycle"),
            ("output-type", lambda value: value["content_registry"][0].update(type="Other"), "output type does not match"),
            ("null-direct-producer", lambda value: value["products"][1].update(producer=None), "competing producer and direct construction"),
            ("erased-known-argument-with-nullary", erase_known_argument, "nullary direct construction remains open"),
            ("explicit-null-output-type", lambda value: value["content_registry"][0].update(type=None), "output type must be declared"),
            ("literal-content", lambda value: next(item for item in value["sources"] if item["local_id"] == "literal-zero").update(**content(b"1")), "argument source bytes do not match host"),
        ]
        with _public_runtime_enrollment(auth, row) as public:
            def assert_public_rejection(results: dict[str, object], diagnostic: str, label: str) -> None:
                for path in PUBLIC_PATHS[:5]:
                    result = results[path]
                    self.assertIsInstance(result, list, path)
                    self.assertTrue(result, f"{label}: {path}")
                    self.assertRegex("\n".join(result), diagnostic, path)
                for path in PUBLIC_PATHS[5:]:
                    result = results[path]
                    self.assertIsInstance(result, dict, path)
                    self.assertNotIn("exception", result, path)
                    self.assertIsInstance(result.get("status"), int, path)
                    self.assertNotEqual(result["status"], 0, path)
                    self.assertRegex(result.get("stderr", ""), diagnostic, path)

            for case_id, mutate, diagnostic in mutations:
                candidate = copy.deepcopy(auth)
                mutate(candidate)
                refresh_digest(candidate)
                with self.subTest(case_id=case_id):
                    results = public(candidate)
                    self.assertTrue(results["_ledger_unchanged"], case_id)
                    for path in PUBLIC_PATHS:
                        result = results[path]
                        self.assertRegex(_public_result_text(result), diagnostic, path)
                        if path.startswith("checker.main"):
                            self.assertNotEqual(result["status"], 0, path)

            adjacent = [
                ("A01-conflicting-direct-alias", lambda value: value["products"][1].update(direct_construction_evidence={"proof_ref": "missing"}), "unsupported direct_construction_evidence"),
                ("A02-occurrence-substitution", lambda value: (value["product_proofs"][0].update(producer="compile-call"), value.update(producers=[])), "producer must resolve in producers registry"),
                ("A03-source-substitution", lambda value: (value["producers"][0].update(source_ref="program-source", source_sha256=value["sources"][0]["sha256"]), value["product_proofs"][0].update(source_ref="program-source", source_sha256=value["sources"][0]["sha256"])), "source host bytes are not bound"),
                ("A04-foreign-proof-qualifier", lambda value: value["product_proofs"][0].update(authority_id="foreign"), "unsupported authority qualifier"),
                ("A05-producer-kind-missing", lambda value: value["producers"][0].pop("kind"), "producer .* lacks kind"),
                ("A06-producer-source-hash-missing", lambda value: value["producers"][0].pop("source_sha256"), "producer .* lacks source_sha256"),
                ("A07-producer-host-missing", lambda value: value["producers"][0].pop("host_ref"), "producer .* lacks host_ref"),
                ("A08-producer-span-missing", lambda value: value["producers"][0].pop("span"), "producer .* lacks span"),
                ("A09-producer-type-missing", lambda value: value["producers"][0].pop("type"), "producer .* lacks type"),
                ("A10-producer-output-ref-missing", lambda value: value["producers"][0].pop("output_ref"), "producer .* lacks output_ref"),
                ("A11-producer-output-hash-missing", lambda value: value["producers"][0].pop("output_sha256"), "producer .* lacks output_sha256"),
                ("A12-proof-host-missing", lambda value: value["product_proofs"][0].pop("host_ref"), "product proof .* lacks host_ref"),
                ("A13-proof-span-missing", lambda value: value["product_proofs"][0].pop("constructor_span"), "product proof .* lacks constructor_span"),
                ("A14-proof-constructor-missing", lambda value: value["product_proofs"][0].pop("constructor"), "product proof .* lacks constructor"),
                ("A15-proof-type-missing", lambda value: value["product_proofs"][0].pop("type"), "product proof .* lacks type"),
            ]
            for case_id, mutate, diagnostic in adjacent:
                candidate = copy.deepcopy(auth)
                mutate(candidate)
                refresh_digest(candidate)
                with self.subTest(case_id=case_id):
                    results = public(candidate)
                    self.assertTrue(results["_ledger_unchanged"], case_id)
                    assert_public_rejection(results, diagnostic, case_id)

            shape_cases = {
                "producer-kind": ("producers", "kind"),
                "producer-source": ("producers", "source_ref"),
                "producer-host": ("producers", "host_ref"),
                "producer-type": ("producers", "type"),
                "proof-owner": ("product_proofs", "owner"),
                "proof-work-package": ("product_proofs", "work_package"),
                "proof-constructor": ("product_proofs", "constructor"),
            }
            malformed = [("null", None), ("true", True), ("false", False),
                         ("integer", 7), ("list", []), ("map", {})]
            for family, (registry, field) in shape_cases.items():
                for value_name, bad_value in malformed:
                    candidate = copy.deepcopy(auth)
                    candidate[registry][0][field] = bad_value
                    refresh_digest(candidate)
                    with self.subTest(shape=family, value=value_name):
                        results = public(candidate)
                        self.assertTrue(results["_ledger_unchanged"], family)
                        shape_diagnostics = {
                            "producer-kind": "producer .* unsupported constructor kind",
                            "producer-source": "producer .* source_ref must be a non-empty string|producer .* source is not enrolled",
                            "producer-host": "producer .* host_ref must be a non-empty string|producer .* host binding is not trusted",
                            "producer-type": "producer .* type must be a non-empty string",
                            "proof-owner": "product proof .* owner must be a non-empty string",
                            "proof-work-package": "product proof .* work_package must be a non-empty string",
                            "proof-constructor": "product proof .* constructor must be a non-empty string",
                        }
                        assert_public_rejection(results, shape_diagnostics[family], family)

            for registry, field in (("producers", "source_sha256"),
                                    ("producers", "output_sha256"),
                                    ("product_proofs", "source_sha256"),
                                    ("product_proofs", "output_sha256")):
                for value_name, bad_value in (("malformed", "bad"),
                                               ("wrong", "1" * 64)):
                    candidate = copy.deepcopy(auth)
                    candidate[registry][0][field] = bad_value
                    refresh_digest(candidate)
                    with self.subTest(hash_field=field, value=value_name):
                        results = public(candidate)
                        self.assertTrue(results["_ledger_unchanged"], field)
                        assert_public_rejection(
                            results,
                            "lowercase SHA-256|source bytes are not bound|output bytes are not bound",
                            f"{registry}.{field}",
                        )

            for field, bad_value in (
                ("span", None), ("span", {}),
                ("span", {"byte_start": True, "byte_end": 2}),
                ("span", {"byte_start": -1, "byte_end": 1}),
                ("span", {"byte_start": 1, "byte_end": 1}),
                ("span", {"byte_start": 2, "byte_end": 1}),
                ("span", {"byte_start": 0, "byte_end": 10000}),
                ("constructor_span", None), ("constructor_span", {}),
                ("constructor_span", {"byte_start": False, "byte_end": 2}),
            ):
                candidate = copy.deepcopy(auth)
                target = candidate["producers"][0] if field == "span" else candidate["product_proofs"][0]
                target[field] = bad_value
                refresh_digest(candidate)
                with self.subTest(span_field=field, value=repr(bad_value)):
                    results = public(candidate)
                    self.assertTrue(results["_ledger_unchanged"], field)
                    assert_public_rejection(
                        results,
                        "producer .* span is invalid|product proof .* constructor span is invalid",
                        field,
                    )

        def coherent_nullary(value: dict[str, object], *, content_claim: list[dict[str, object]] | None = None, tool: str = "constructor-admission") -> None:
            producer = value["producers"][0]
            proof = value["product_proofs"][0]
            producer.update(arguments=[], open_dependency="nullary-open", nullary={"owner": "controller", "work_package": "stage0", "evidence_ref": "nullary-evidence"})
            value["dependencies"].append({"local_id": "nullary-open", "owner": "controller", "work_package": "stage0", "row_id": "shared:src/client.ml", "subject": "runtime-call", "stage_id": "runtime", "phase": "runtime", "closure": "open", "kind": "provenance", "evidence_refs": []})
            evidence = {"local_id": "nullary-evidence", "kind": "classification", "trusted": True, "tool": tool, "subject": proof["local_id"], "phase": "source", "domain": "source-language", "actual_verdict": "not-applicable", "source_ref": producer["source_ref"], "source_sha256": producer["source_sha256"], "host_ref": producer["host_ref"], "constructor_span": copy.deepcopy(producer["span"]), "constructor": proof["constructor"], "argument_spans": [], "inputs": [producer["source_ref"]]}
            value["evidence"].append(evidence)
            if content_claim is None:
                evidence.update(content(b"self-asserted nullary"))
            else:
                payload = copy.deepcopy(evidence)
                payload["argument_spans"] = content_claim
                evidence.update(content(schema.canonical(payload)))

        nullary_mutations = [
            ("nullary-arbitrary-bytes", lambda value: coherent_nullary(value), "nullary direct construction remains open"),
            ("nullary-content-outer-disagreement", lambda value: coherent_nullary(value, content_claim=[copy.deepcopy(value["producers"][0]["span"])]), "nullary direct construction remains open"),
            ("nullary-self-consistent-empty", lambda value: coherent_nullary(value, content_claim=[]), "nullary direct construction remains open"),
            ("nullary-arbitrary-tool", lambda value: coherent_nullary(value, tool="candidate-claimed-tool"), "nullary direct construction remains open"),
        ]
        with _public_runtime_enrollment(auth, row) as public:
            for case_id, mutate, diagnostic in nullary_mutations:
                candidate = copy.deepcopy(auth)
                with self.subTest(case_id=case_id):
                    mutate(candidate)
                    refresh_digest(candidate)
                    results = public(candidate)
                    self.assertTrue(results["_ledger_unchanged"], case_id)
                    for path in PUBLIC_PATHS:
                        self.assertRegex(_public_result_text(results[path]), diagnostic, path)
                        if path.startswith("checker.main"):
                            self.assertNotEqual(results[path]["status"], 0, path)

    def test_constructor_proof_valid_controls(self) -> None:
        """Nonempty typed constructor controls and an explicitly open nullary control."""
        auth, row = runtime_authority_fixture()
        controls = [("nonempty-literal", auth)]
        sidecar = copy.deepcopy(auth)
        sidecar["producers"][0]["kind"] = "language-sidecar"
        controls.append(("typed-sidecar", sidecar))
        nullary = copy.deepcopy(auth)
        host = b"let source = Fixture.source\nlet unit = Fixture.Unit\n"
        nullary["hosts"].append({"local_id": "nullary-host", "kind": "physical", "path": "src/nullary.cabol", **content(host)})
        nullary["sources"].append({"local_id": "nullary-source", "kind": "host-assertion", **content(host)})
        start = host.index(b"Fixture.Unit")
        end = start + len(b"Fixture.Unit")
        nullary["content_registry"].append({"local_id": "unit-output", "kind": "typed-data", "type": "Unit", **content(b"unit")})
        nullary["products"].append({"local_id": "unit", "type": "Unit", "direct_construction": {"proof_ref": "unit-proof"}})
        nullary["producers"].append({"local_id": "unit-constructor", "kind": "language-sidecar", "source_ref": "nullary-source", "source_sha256": nullary["sources"][-1]["sha256"], "host_ref": "nullary-host", "span": {"byte_start": start, "byte_end": end}, "type": "Unit", "output_ref": "unit-output", "output_sha256": hashlib.sha256(b"unit").hexdigest(), "arguments": []})
        nullary["dependencies"].append({"local_id": "unit-nullary-open", "owner": "controller", "work_package": "stage0", "row_id": "shared:src/client.ml", "subject": "runtime-call", "stage_id": "runtime", "phase": "runtime", "closure": "open", "kind": "provenance", "evidence_refs": []})
        nullary["producers"][-1]["open_dependency"] = "unit-nullary-open"
        nullary["product_proofs"].append({"local_id": "unit-proof", "producer": "unit-constructor", "source_ref": "nullary-source", "source_sha256": nullary["sources"][-1]["sha256"], "host_ref": "nullary-host", "constructor_span": {"byte_start": start, "byte_end": end}, "constructor": "Fixture.Unit", "type": "Unit", "output_ref": "unit-output", "output_sha256": hashlib.sha256(b"unit").hexdigest(), "owner": "controller", "work_package": "stage0"})
        controls.append(("open-nullary", nullary))
        for case_id, candidate in controls:
            refresh_digest(candidate)
            with self.subTest(control=case_id):
                if case_id == "open-nullary":
                    self.assertRegex("\n".join(schema.validate_authority(candidate)), "nullary direct construction remains open")
                else:
                    self.assertEqual(schema.validate_authority(candidate), [], case_id)

    def test_constructor_proof_public_helper_valid_enrollment(self) -> None:
        """Five enrolled constructor controls pass all seven public paths."""
        auth, row = runtime_authority_fixture()
        controls: list[tuple[str, dict[str, object], dict[str, object]]] = [
            ("unchanged", auth, row),
        ]
        renamed_output = copy.deepcopy(auth)
        renamed_output["content_registry"][0]["local_id"] = "renamed-data-zero-cbor"
        renamed_output["producers"][0]["output_ref"] = "renamed-data-zero-cbor"
        renamed_output["product_proofs"][0]["output_ref"] = "renamed-data-zero-cbor"
        controls.append(("repinned-output-identity", renamed_output, copy.deepcopy(row)))
        renamed_literal = copy.deepcopy(auth)
        renamed_literal["sources"][-1]["local_id"] = "renamed-literal-zero"
        renamed_literal["producers"][0]["arguments"][0]["resolution"]["source_ref"] = "renamed-literal-zero"
        controls.append(("repinned-literal-identity", renamed_literal, copy.deepcopy(row)))
        host_content = copy.deepcopy(auth)
        host = host_content["hosts"][0]
        host_content["content_registry"].append({
            "local_id": "host-bytes",
            **{key: host[key] for key in ("bytes", "sha256", "encoding", "data")},
        })
        host.pop("data")
        host["content_ref"] = "host-bytes"
        controls.append(("host-content-reference", host_content, copy.deepcopy(row)))
        source_content = copy.deepcopy(auth)
        source = source_content["sources"][2]
        source_content["content_registry"].append({
            "local_id": "source-bytes",
            **{key: source[key] for key in ("bytes", "sha256", "encoding", "data")},
        })
        source.pop("data")
        source["content_ref"] = "source-bytes"
        controls.append(("source-content-reference", source_content, copy.deepcopy(row)))
        equal_byte_host = copy.deepcopy(auth)
        equal_byte_host["hosts"].append(copy.deepcopy(equal_byte_host["hosts"][0]))
        equal_byte_host["hosts"][-1]["local_id"] = "equal-byte-peer-host"
        equal_byte_host["hosts"][-1]["path"] = "src/client.cabol"
        equal_byte_host["producers"][0]["host_ref"] = "equal-byte-peer-host"
        equal_byte_host["product_proofs"][0]["host_ref"] = "equal-byte-peer-host"
        controls.append(("equal-byte-distinct-host", equal_byte_host, copy.deepcopy(row)))
        typed_sidecar = copy.deepcopy(auth)
        typed_sidecar["producers"][0]["kind"] = "language-sidecar"
        controls.append(("typed-sidecar", typed_sidecar, copy.deepcopy(row)))
        two_input, two_input_row = runtime_authority_variant(2)
        controls.append(("faithful-typed-input-chain", two_input, two_input_row))

        def assert_control(case_id: str, candidate: dict[str, object], public: object) -> None:
            refresh_digest(candidate)
            with self.subTest(control=case_id):
                results = public(candidate)
                self.assertTrue(results["_ledger_unchanged"], case_id)
                for path in PUBLIC_PATHS[:5]:
                    self.assertIsInstance(results[path], list, path)
                    self.assertEqual(results[path], [], path)
                for path in ("checker.main.stage0", "checker.main.audit"):
                    self.assertIsInstance(results[path], dict, path)
                    self.assertIsInstance(results[path]["status"], int, path)
                    self.assertEqual(results[path]["status"], 0, path)
                    self.assertEqual(results[path]["stderr"], "", path)

        # Keep the unchanged and both repinned identity controls in one
        # enrollment so validate_document sees metadata derived from each
        # actual candidate authority, not a stale baseline document.
        with _public_runtime_enrollment(auth, row) as public:
            for case_id, candidate, _candidate_row in controls[:3]:
                assert_control(case_id, candidate, public)
        for case_id, candidate, candidate_row in controls[3:]:
            with _public_runtime_enrollment(candidate, candidate_row) as public:
                assert_control(case_id, candidate, public)

    def test_constructor_proof_argument_graph(self) -> None:
        """Constructor, ordinary, qualified, and declared product edges are closed."""
        auth, _row = runtime_authority_fixture()
        graph_cases = [("valid-dag", auth, False)]
        self_cycle = copy.deepcopy(auth)
        self_cycle["producers"][0]["arguments"][0]["resolution"] = {"kind": "product", "product_ref": "data-zero", "type": "Data"}
        graph_cases.append(("local-self-cycle", self_cycle, True))
        two = copy.deepcopy(auth)
        two["products"].append({"local_id": "data-one", "type": "Data", "direct_construction": {"proof_ref": "one-proof"}})
        two["producers"].append(copy.deepcopy(two["producers"][0])); two["producers"][-1].update(local_id="one-constructor", output_ref="data-one-cbor", output_sha256=hashlib.sha256(b"\x01").hexdigest(), arguments=[{"role": "zero", "index": 0, "span": copy.deepcopy(two["producers"][-1]["span"]), "resolution": {"kind": "product", "product_ref": "data-zero", "type": "Data"}}])
        two["product_proofs"].append(copy.deepcopy(two["product_proofs"][0])); two["product_proofs"][-1].update(local_id="one-proof", producer="one-constructor", output_ref="data-one-cbor", output_sha256=hashlib.sha256(b"\x01").hexdigest())
        two["content_registry"].append({"local_id": "data-one-cbor", "kind": "typed-data", **content(b"\x01")})
        two["producers"][0]["arguments"] = [{"role": "one", "index": 0, "span": copy.deepcopy(two["producers"][0]["span"]), "resolution": {"kind": "product", "product_ref": "data-one", "type": "Data"}}]
        graph_cases.append(("two-constructor-cycle", two, True))
        for case_id, candidate, rejects in graph_cases:
            refresh_digest(candidate)
            with self.subTest(graph=case_id):
                errors = schema.validate_authority(candidate)
                if rejects:
                    self.assertRegex("\n".join(errors), "contains a cycle")
                else:
                    self.assertEqual(errors, [])

        qualified_a, _ = runtime_authority_fixture()
        qualified_b, _ = runtime_authority_fixture()
        qualified_a["authority_id"] = "A"
        qualified_b["authority_id"] = "B"
        for qualified in (qualified_a, qualified_b):
            qualified["occurrences"] = []
            qualified["evidence"] = []
            qualified["dependencies"] = []
            qualified["predicates"] = []
            qualified["products"] = [qualified["products"][1]]
            qualified["producers"] = [qualified["producers"][0]]
            qualified["product_proofs"] = [qualified["product_proofs"][0]]
            qualified["producers"][0]["arguments"] = []
            qualified["producers"][0]["nullary"] = {"owner": "controller", "work_package": "stage0"}
        qualified_a["cross_authority_refs"] = [{"local_id": "B-data-zero", "authority_id": "B", "target_ref": "data-zero", "kind": "product", "type": "Data"}]
        qualified_b["cross_authority_refs"] = [{"local_id": "A-data-zero", "authority_id": "A", "target_ref": "data-zero", "kind": "product", "type": "Data"}]
        qualified_a["producers"][0]["arguments"] = [{"role": "foreign", "index": 0, "span": copy.deepcopy(qualified_a["producers"][0]["span"]), "resolution": {"kind": "product", "product_ref": "data-zero", "authority_id": "B", "type": "Data"}}]
        qualified_b["producers"][0]["arguments"] = [{"role": "foreign", "index": 0, "span": copy.deepcopy(qualified_b["producers"][0]["span"]), "resolution": {"kind": "product", "product_ref": "data-zero", "authority_id": "A", "type": "Data"}}]
        refresh_digest(qualified_a)
        refresh_digest(qualified_b)
        with self.subTest(graph="qualified-two-authority-cycle"):
            self.assertRegex(
                "\n".join(schema.validate_authority(
                    qualified_a, trusted_authorities={"A": qualified_a, "B": qualified_b})),
                "namespaced product provenance contains a cycle",
            )

    def test_constructor_product_inputs_require_exact_alias_and_foreign_edges(self) -> None:
        """Constructor product inputs use the same identity rules as occurrences."""
        alias = copy.deepcopy(runtime_authority_fixture()[0])
        alias["producers"][0]["arguments"][0]["resolution"] = {
            "kind": "product", "product_ref": "compiled-plan",
            "product_id": "absent", "type": "UPLC",
        }
        refresh_digest(alias)
        with self.subTest(product_input="conflicting-alias"):
            self.assertRegex(
                "\n".join(schema.validate_authority(alias)),
                "unsupported field product_id; use product_ref",
            )

        contexts, _ = qualified_constructor_graph_fixture()
        declaration_diagnostic = (
            "producer boxed-constructor qualified product input has no trusted cross-authority declaration"
        )
        for consumer, target in (("A", "B"), ("B", "A")):
            with self.subTest(product_input=f"declared-{consumer}-to-{target}"):
                self.assertEqual(
                    schema.validate_authority(contexts[consumer], trusted_authorities=contexts),
                    [],
                )
            candidate = copy.deepcopy(contexts)
            candidate[consumer]["cross_authority_refs"] = [
                item for item in candidate[consumer].get("cross_authority_refs", [])
                if not (
                    item.get("authority_id") == target
                    and item.get("target_ref") == "constructor-plan"
                    and item.get("kind") == "product"
                )
            ]
            for value in candidate.values():
                refresh_digest(value)
            with self.subTest(product_input=f"undeclared-{consumer}-to-{target}"):
                errors = schema.validate_authority(candidate[consumer], trusted_authorities=candidate)
                self.assertTrue(errors)
                self.assertTrue(all(error == declaration_diagnostic for error in errors), errors)
                self.assertNotIn("unknown qualified product input", "\n".join(errors))


    def test_constructor_edge_specific_cycles_have_zero_error_dag_controls(self) -> None:
        """Each qualified, inferred, and producer-output edge has a paired DAG."""
        qualified, _ = constructor_graph_matrix_fixture()
        for value in qualified.values():
            product = next(item for item in value["products"] if item["local_id"] == "constructor-plan")
            product["dependencies"] = ["boxed"]
            refresh_digest(value)
        with self.subTest(edge="qualified-constructor"):
            self.assertTrue(any(
                "namespaced product provenance contains a cycle" in error
                for value in qualified.values()
                for error in schema.validate_authority(value, trusted_authorities=qualified)
            ))
        qualified_dag = copy.deepcopy(qualified)
        for value in qualified_dag.values():
            next(item for item in value["products"] if item["local_id"] == "constructor-plan").pop("dependencies", None)
            refresh_digest(value)
        for value in qualified_dag.values():
            self.assertEqual(schema.validate_authority(value, trusted_authorities=qualified_dag), [])

        ordinary, _ = ordinary_inferred_cycle_fixture()
        with self.subTest(edge="ordinary-inferred-occurrence"):
            errors = schema.validate_authority(ordinary["A"], trusted_authorities=ordinary)
            self.assertIn("product provenance contains a cycle", errors)
        ordinary_dag, _ = ordinary_inferred_cycle_dag_variant(ordinary)
        with self.subTest(edge="ordinary-inferred-occurrence-removed"):
            self.assertEqual(schema.validate_authority(ordinary_dag["A"], trusted_authorities=ordinary_dag), [])

        multi, _ = multi_output_cycle_fixture()
        for output_id, input_id in (("plan", "local-boxed"), ("constructor-plan", "second-boxed")):
            cycle = copy.deepcopy(multi)
            product = next(item for item in cycle["A"]["products"] if item["local_id"] == output_id)
            product["dependencies"] = [input_id]
            refresh_digest(cycle["A"])
            with self.subTest(edge=f"producer-output-{output_id}"):
                self.assertIn(
                    "product provenance contains a cycle",
                    schema.validate_authority(cycle["A"], trusted_authorities=cycle),
                )
            dag = copy.deepcopy(cycle)
            next(item for item in dag["A"]["products"] if item["local_id"] == output_id).pop("dependencies", None)
            refresh_digest(dag["A"])
            with self.subTest(edge=f"producer-output-{output_id}-removed"):
                self.assertEqual(schema.validate_authority(dag["A"], trusted_authorities=dag), [])

    def test_constructor_graph_sources_compile_with_enrolled_fixture_modules(self) -> None:
        """Cycle and source-rewritten DAG hosts compile with typed module stubs."""
        def compile_context(label: str, context: dict[str, dict[str, object]]) -> None:
            for authority_id, value in context.items():
                other = "B" if authority_id == "A" else "A"
                fixture_source = next(item for item in value["sources"] if item["local_id"] == "fixture-module")
                fixture = base64.b64decode(fixture_source["data"])
                stub = (
                    f"module {other} = struct\n"
                    "  let plan = Fixture.Plan\n"
                    "  let constructor_plan = Fixture.Plan\n"
                    "end\n"
                ).encode()
                host = base64.b64decode(value["hosts"][0]["data"])
                occurrence = value["occurrences"][0]
                expression = host[occurrence["expression_span"]["byte_start"]:occurrence["expression_span"]["byte_end"]]
                sink = next(item for item in value["sinks"] if item["local_id"] == occurrence["sink_ref"])
                annotated = (
                    b"\nlet __cabol_declared_result : " + sink["result_type"].encode()
                    + b" = " + expression + b"\n"
                )
                argument_number = 0
                for occurrence_item in value["occurrences"]:
                    for argument_item in occurrence_item.get("arguments", []):
                        argument_type = argument_item.get("resolution", {}).get("type")
                        argument_span = argument_item.get("span")
                        if not isinstance(argument_type, str) or not isinstance(argument_span, dict):
                            continue
                        argument_expression = host[argument_span["byte_start"]:argument_span["byte_end"]]
                        annotated += (
                            f"let __cabol_argument_{argument_number} : {argument_type} = ".encode()
                            + argument_expression + b"\n"
                        )
                        argument_number += 1
                for producer_item in value.get("producers", []):
                    for argument_item in producer_item.get("arguments", []):
                        argument_type = argument_item.get("resolution", {}).get("type")
                        argument_span = argument_item.get("span")
                        if not isinstance(argument_type, str) or not isinstance(argument_span, dict):
                            continue
                        argument_expression = host[argument_span["byte_start"]:argument_span["byte_end"]]
                        annotated += (
                            f"let __cabol_producer_argument_{argument_number} : {argument_type} = ".encode()
                            + argument_expression + b"\n"
                        )
                        argument_number += 1
                for product in value["products"]:
                    binding = {
                        "cycle-plan": "cycle_plan ()",
                        "cycle-boxed": "cycle_boxed ()",
                    }.get(product["local_id"], product["local_id"].replace("-", "_"))
                    annotated += f"let __cabol_output_{product['local_id'].replace('-', '_')} = {binding}\n".encode()
                with tempfile.TemporaryDirectory() as tmp:
                    source_path = Path(tmp) / f"{label}_{authority_id}.ml"
                    source_path.write_bytes(fixture + stub + host + annotated)
                    result = subprocess.run(
                        ["ocamlc", "-c", str(source_path)], capture_output=True,
                        text=True, timeout=15,
                    )
                with self.subTest(graph=label, authority=authority_id):
                    self.assertEqual(result.returncode, 0, result.stderr)

        cases = [("ordinary", namespaced_ordinary_cycle_fixture, False)]
        cases.extend((f"multi-{output_id}", lambda output_id=output_id: namespaced_multi_output_cycle_fixture(output_id), True) for output_id in ("plan", "constructor-plan"))
        for label, build, multi_output in cases:
            cycle, _ = build()
            dag = faithful_dag_variant(cycle, multi_output=multi_output)
            for variant, context in (("cycle", cycle), ("dag", dag)):
                compile_context(f"{label}_{variant}", context)

        for label, build in (
            ("qualified-constructor", qualified_constructor_graph_fixture),
            ("constructor-matrix", constructor_graph_matrix_fixture),
            ("ordinary-inferred-cycle", ordinary_inferred_cycle_fixture),
            ("multi-output-cycle", multi_output_cycle_fixture),
        ):
            compile_context(label, build()[0])

    def test_multi_output_fixture_has_one_tuple_producer_and_bound_projections(self) -> None:
        """The second output is declared only where the tuple is actually bound."""
        context, _ = namespaced_multi_output_cycle_fixture("constructor-plan")
        self.assertEqual(
            {item["local_id"] for item in context["B"]["products"]},
            {"plan"},
        )
        self.assertEqual(context["A"]["sinks"][0]["result_type"], "Fixture.plan * Fixture.plan")
        products = {item["local_id"]: item for item in context["A"]["products"]}
        self.assertEqual(
            {item["local_id"] for item in context["A"].get("projections", [])},
            {"tuple-plan", "tuple-constructor-plan"},
        )
        self.assertEqual(products["plan"]["projection"]["field"], "plan")
        self.assertEqual(products["constructor-plan"]["projection"]["field"], "constructor_plan")

    def test_qualified_constructor_factory_binds_each_ordinary_product(self) -> None:
        """Retained qualified factories must bind every ordinary product in source."""
        for factory in (qualified_constructor_graph_fixture, constructor_graph_matrix_fixture):
            context, combined = factory()
            with self.subTest(factory=factory.__name__, combined=True):
                fixture = next(item for item in context["A"]["sources"] if item["local_id"] == "fixture-module")
                expected_combined = (
                    base64.b64decode(fixture["data"])
                    + b"module B = struct\n" + base64.b64decode(context["B"]["hosts"][0]["data"]) + b"end\n"
                    + b"module A = struct\n" + base64.b64decode(context["A"]["hosts"][0]["data"]) + b"end\n"
                )
                self.assertEqual(combined, expected_combined)
            for authority_id, value in context.items():
                with self.subTest(factory=factory.__name__, authority=authority_id):
                    self.assertEqual(value["sinks"][0]["result_type"], "Fixture.plan * Fixture.plan")
                    self.assertIn(b"let plan, constructor_plan", base64.b64decode(value["hosts"][0]["data"]))
                    ordinary = {
                        item["local_id"] for item in value["products"] if item.get("producer") == "call"
                    }
                    self.assertEqual(ordinary, {"plan", "constructor-plan"})
                    self.assertEqual(
                        {item["local_id"] for item in value.get("projections", [])},
                        {"qualified-tuple-plan", "qualified-tuple-constructor-plan"},
                    )

    def test_derived_graph_factories_return_current_combined_source(self) -> None:
        """Every retained graph factory returns its current enrolled source bytes."""
        factories = (
            qualified_constructor_graph_fixture,
            constructor_graph_matrix_fixture,
            ordinary_inferred_cycle_fixture,
            multi_output_cycle_fixture,
            namespaced_ordinary_cycle_fixture,
            lambda: namespaced_multi_output_cycle_fixture("plan"),
            lambda: namespaced_multi_output_cycle_fixture("constructor-plan"),
        )
        for factory in factories:
            context, combined = factory()
            with self.subTest(factory=factory.__name__):
                self.assertEqual(combined, combined_context_source(context))

    def test_recursive_cycle_uses_complete_typed_argument_spans(self) -> None:
        """Recursive product arguments include their applications, not function names."""
        context, _ = ordinary_inferred_cycle_fixture()
        host = base64.b64decode(context["A"]["hosts"][0]["data"])
        occurrence = next(item for item in context["A"]["occurrences"] if item["local_id"] == "ordinary-cycle-call")
        argument = occurrence["arguments"][0]
        self.assertEqual(host[argument["span"]["byte_start"]:argument["span"]["byte_end"]], b"cycle_boxed ()")
        producer = next(item for item in context["A"]["producers"] if item["local_id"] == "cycle-constructor")
        argument = producer["arguments"][0]
        self.assertEqual(host[argument["span"]["byte_start"]:argument["span"]["byte_end"]], b"cycle_plan ()")

    def test_ordinary_cycle_dag_rewrites_source_and_keeps_reverse_edge(self) -> None:
        """The ordinary DAG removes its source edge while retaining the reverse edge."""
        cycle, _ = ordinary_inferred_cycle_fixture()
        dag, _ = ordinary_inferred_cycle_dag_variant(cycle)
        host = base64.b64decode(dag["A"]["hosts"][0]["data"])
        self.assertNotEqual(host, base64.b64decode(cycle["A"]["hosts"][0]["data"]))
        occurrence = next(item for item in dag["A"]["occurrences"] if item["local_id"] == "ordinary-cycle-call")
        self.assertEqual(occurrence["arguments"][0]["resolution"], {"kind": "source", "source_ref": "cycle-plan-literal", "type": "Fixture.plan"})
        producer = next(item for item in dag["A"]["producers"] if item["local_id"] == "cycle-constructor")
        self.assertEqual(producer["arguments"][0]["resolution"], {"kind": "product", "product_ref": "cycle-plan", "type": "Fixture.plan"})
        self.assertEqual(schema.validate_authority(dag["A"], trusted_authorities=dag), [])

    def test_constructor_graph_edge_pairs_are_enrolled_on_all_public_routes(self) -> None:
        """Enrolled inferred and multi-output edges each have exact cycle/DAG pairs."""
        def assert_routes(results: dict[str, object], *, cycle: bool, label: str) -> None:
            self.assertTrue(results["_ledger_unchanged"], label)
            self.assertEqual(results["checker.expected_document"]["derived"], not cycle, label)
            for route in PUBLIC_PATHS:
                result = results[route]
                with self.subTest(graph=label, route=route):
                    if route.startswith("checker.main"):
                        self.assertIsInstance(result, dict, route)
                        self.assertIsInstance(result.get("status"), int, route)
                        self.assertEqual(result["status"] != 0, cycle, route)
                        if cycle:
                            self.assertIn("namespaced product provenance contains a cycle", result.get("stderr", ""), route)
                        else:
                            self.assertEqual(result.get("status"), 0, route)
                            self.assertEqual(result.get("stderr"), "", route)
                    else:
                        self.assertIsInstance(result, list, route)
                        if cycle:
                            self.assertIn("namespaced product provenance contains a cycle", result, route)
                        else:
                            self.assertEqual(result, [], route)
            for flag in ("--stage0-audit", "--audit", "--write"):
                command = results["checker.subprocess"][flag]
                self.assertEqual(command["status"] != 0, cycle, (label, flag))
                self.assertNotIn("Traceback", command["stderr"], (label, flag))
                if cycle:
                    self.assertIn("namespaced product provenance contains a cycle", command["stderr"], (label, flag))
                    self.assertTrue(command["bytes_unchanged"], (label, flag))
                    self.assertEqual(command["sha256_before"], command["sha256_after"], (label, flag))
                    self.assertEqual(command["inode_before"], command["inode_after"], (label, flag))
                    self.assertEqual(command["mtime_before"], command["mtime_after"], (label, flag))
            if cycle:
                write = results["checker.main.write"]
                self.assertEqual(write["replace_calls"], 0, label)
                self.assertTrue(write["bytes_unchanged"], label)
                self.assertEqual(write["sha256_before"], write["sha256_after"], label)
                self.assertEqual(write["inode_before"], write["inode_after"], label)
                self.assertEqual(write["mtime_before"], write["mtime_after"], label)
                self.assertEqual(write["exists_before"], not label.endswith("-absent"), label)
                self.assertEqual(write["exists_after"], not label.endswith("-absent"), label)

        ordinary, _ = namespaced_ordinary_cycle_fixture()
        for write_state in ("existing", "absent"):
            with _public_faithful_graph_enrollment(
                ordinary, write_state=write_state, subprocess_cli=True,
            ) as public:
                with self.subTest(graph="namespaced-ordinary-cycle", output=write_state):
                    assert_routes(public(ordinary), cycle=True, label=f"namespaced-ordinary-cycle-{write_state}")
        with _public_faithful_graph_enrollment(ordinary, subprocess_cli=True) as public:
            ordinary_dag = faithful_dag_variant(ordinary, multi_output=False)
            with self.subTest(graph="namespaced-ordinary-dag"):
                assert_routes(public(ordinary_dag), cycle=False, label="namespaced-ordinary-dag")

        for output_id in ("plan", "constructor-plan"):
            multi, _ = namespaced_multi_output_cycle_fixture(output_id)
            for write_state in ("existing", "absent"):
                with _public_faithful_graph_enrollment(
                    multi, write_state=write_state, subprocess_cli=True,
                ) as public:
                    with self.subTest(graph=f"multi-output-{output_id}-cycle", output=write_state):
                        assert_routes(public(multi), cycle=True, label=f"multi-output-{output_id}-cycle-{write_state}")
            with _public_faithful_graph_enrollment(multi, subprocess_cli=True) as public:
                multi_dag = faithful_dag_variant(multi, multi_output=True)
                with self.subTest(graph=f"multi-output-{output_id}-dag"):
                    assert_routes(public(multi_dag), cycle=False, label=f"multi-output-{output_id}-dag")

        declared, _ = constructor_graph_matrix_fixture()
        for value in declared.values():
            next(item for item in value["products"] if item["local_id"] == "constructor-plan")["dependencies"] = ["boxed"]
            refresh_digest(value)
        for write_state in ("existing", "absent"):
            with _public_faithful_graph_enrollment(
                declared, write_state=write_state, subprocess_cli=True,
            ) as public:
                with self.subTest(graph="declared-dependency-cycle", output=write_state):
                    assert_routes(
                        public(declared), cycle=True,
                        label=f"declared-dependency-cycle-{write_state}",
                    )

    def test_graph_contract_mutation_sensitivity_receipt(self) -> None:
        """The graph and typed-identity controls kill their narrow mutants."""
        # Ordinary Python equality makes bool and int identities equal.  Run
        # the root comparison through its production path under that mutant;
        # the conflicting-root refusal must disappear, while a valid control
        # remains valid.
        enrolled = authority()
        root = copy.deepcopy(enrolled)
        enrolled["review_extension"] = 0
        root["review_extension"] = False
        refresh_digest(enrolled)
        refresh_digest(root)
        diagnostic = "trusted authority context has conflicting root authority cabol-main"
        self.assertIn(diagnostic, schema.validate_authority(root, trusted_authorities={"cabol-main": enrolled}))
        with mock.patch.object(schema, "_typed_equal", side_effect=lambda left, right: left == right):
            mutant_errors = schema.validate_authority(root, trusted_authorities={"cabol-main": enrolled})
            self.assertNotIn(diagnostic, mutant_errors)
            self.assertEqual(schema.validate_authority(enrolled, trusted_authorities={"cabol-main": enrolled}), [])

        # A recursive implementation cannot process the enrolled 1,100-node
        # chain under the normal interpreter recursion limit.
        graph = {}
        for index in range(1100):
            node = ("authority", "product", f"chain-{index:04d}")
            successor = ("authority", "product", f"chain-{index + 1:04d}")
            graph[node] = {successor} if index < 1099 else set()

        def recursive_check(
            candidate: dict[tuple[str, str, str], set[tuple[str, str, str]]],
            errors: list[str], label: str,
        ) -> None:
            del errors, label
            seen: set[tuple[str, str, str]] = set()

            def recursive_visit(node: tuple[str, str, str]) -> None:
                if node in seen:
                    return
                seen.add(node)
                for successor in candidate.get(node, ()):
                    recursive_visit(successor)

            recursive_visit(next(iter(candidate)))

        with mock.patch.object(schema, "_check_cycles", side_effect=recursive_check):
            with self.assertRaises(RecursionError):
                schema._check_cycles(graph, [], "namespaced product provenance")
        errors: list[str] = []
        schema._check_cycles(graph, errors, "namespaced product provenance")
        self.assertEqual(errors, [])

        # Mutate the production graph builder itself.  Joining qualified
        # identities before traversal merges the enrolled collision/control;
        # the valid structural control must pass, while the mutant must fail.
        collision_context, _ = qualified_product_graph_fixture()
        delimiter_authority = "A\x00product\x00x"
        delimiter_product = "x\x00product\x00B"
        foreign = collision_context.pop("B")
        foreign["authority_id"] = delimiter_authority
        foreign["products"][0]["local_id"] = "B"
        first = collision_context["A"]
        first["products"][0]["local_id"] = delimiter_product
        first["occurrences"][0]["arguments"][0]["resolution"].update(
            authority_id=delimiter_authority, product_ref="B",
        )
        first["cross_authority_refs"][0].update(
            authority_id=delimiter_authority, target_ref="B",
        )
        # Keep a structural DAG whose reverse edge is supplied only by the
        # foreign producer.  A joined builder merges its source and target
        # nodes and turns that valid edge into a self-cycle.
        first["products"][0]["producer"] = None
        foreign["occurrences"][0]["arguments"][0]["resolution"]["kind"] = "product"
        foreign["occurrences"][0]["arguments"][0]["resolution"].update(
            authority_id="A", product_ref=delimiter_product,
        )
        foreign["cross_authority_refs"] = [{
            "local_id": "A-delimiter-product", "authority_id": "A",
            "target_ref": delimiter_product, "kind": "product", "type": "Fixture.plan",
        }]
        collision_context[delimiter_authority] = foreign
        for value in collision_context.values():
            refresh_digest(value)
        errors = []
        schema._validate_context_graph(
            collision_context, schema._context_records(collision_context), errors,
        )
        self.assertEqual(errors, [])
        builder_source = textwrap.dedent(inspect.getsource(schema._validate_context_graph))
        for old, new in (
            (
                'node = (authority_id, "product", product_id)',
                'node = chr(0).join((authority_id, "product", product_id))',
            ),
            (
                'graph[node].add((authority_id, "product", dependency))',
                'graph[node].add(chr(0).join((authority_id, "product", dependency)))',
            ),
            (
                'graph[source_node].add((target_authority, "product", ref))',
                'graph[source_node].add(chr(0).join((target_authority, "product", ref)))',
            ),
            (
                'graph.setdefault(node, set()).add((target_authority, "product", ref))',
                'graph.setdefault(node, set()).add(chr(0).join((target_authority, "product", ref)))',
            ),
        ):
            self.assertIn(old, builder_source)
            builder_source = builder_source.replace(old, new)
        mutant_namespace = vars(schema).copy()
        exec(builder_source, mutant_namespace)
        mutant_validate = mutant_namespace["_validate_context_graph"]
        mutant_errors: list[str] = []
        mutant_validate(
            collision_context, schema._context_records(collision_context), mutant_errors,
        )
        self.assertIn("namespaced product provenance contains a cycle", mutant_errors)
        # A distinct delimiter control remains acyclic under the same mutant.
        control_context = copy.deepcopy(collision_context)
        control_authority = control_context.pop(delimiter_authority)
        control_authority["authority_id"] = "A\x00product\x00safe"
        control_context[control_authority["authority_id"]] = control_authority
        control_context["A"]["occurrences"][0]["arguments"][0]["resolution"]["authority_id"] = control_authority["authority_id"]
        control_context["A"]["cross_authority_refs"][0]["authority_id"] = control_authority["authority_id"]
        for value in control_context.values():
            refresh_digest(value)
        control_errors: list[str] = []
        mutant_validate(
            control_context, schema._context_records(control_context), control_errors,
        )
        self.assertEqual(control_errors, [])

        # Removing cycle detection from the production graph path would accept
        # the enrolled cycle; its paired DAG remains accepted.
        cycle, _ = namespaced_ordinary_cycle_fixture()
        cycle_errors: list[str] = []
        schema._validate_context_graph(cycle, schema._context_records(cycle), cycle_errors)
        self.assertIn("namespaced product provenance contains a cycle", cycle_errors)
        with mock.patch.object(schema, "_check_cycles", side_effect=lambda graph, errors, label: None):
            mutant_errors = []
            schema._validate_context_graph(cycle, schema._context_records(cycle), mutant_errors)
            self.assertNotIn("namespaced product provenance contains a cycle", mutant_errors)
        dag = faithful_dag_variant(cycle, multi_output=False)
        dag_errors: list[str] = []
        schema._validate_context_graph(dag, schema._context_records(dag), dag_errors)
        self.assertEqual(dag_errors, [])

    def test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes(self) -> None:
        """Null and malformed qualifiers cannot erase a source-faithful cycle."""
        context, _ = constructor_graph_matrix_fixture()
        b = context["B"]
        host = base64.b64decode(b["hosts"][0]["data"]).replace(
            b"Fixture.compile_pair input", b"Fixture.duplicate A.local_boxed",
        )
        b["hosts"][0].update(content(host))
        source = next(item for item in b["sources"] if item["local_id"] == "host-source")
        source.update(content(host))
        for projection in b.get("projections", []):
            projection["source_sha256"] = source["sha256"]
        b["predicates"][0].update(source_sha256=source["sha256"], assertion="let () = assert (Fixture.ok plan)")
        for record in b["producers"] + b["product_proofs"]:
            if record.get("source_ref") == "host-source":
                record["source_sha256"] = source["sha256"]
            constructor = record.get("constructor")
            if isinstance(constructor, str):
                constructor_bytes = constructor.encode()
                start = host.index(constructor_bytes)
                span_key = "constructor_span" if "constructor_span" in record else "span"
                record[span_key] = {"byte_start": start, "byte_end": start + len(constructor_bytes)}
            elif record.get("local_id") == "boxed-constructor":
                constructor_bytes = b"Fixture.transform A.constructor_plan"
                start = host.index(constructor_bytes)
                record["span"] = {"byte_start": start, "byte_end": start + len(constructor_bytes)}
            elif record.get("local_id") == "local-constructor":
                constructor_bytes = b"Fixture.transform plan"
                start = host.index(constructor_bytes)
                record["span"] = {"byte_start": start, "byte_end": start + len(constructor_bytes)}
            argument_text = {
                "boxed-constructor": b"A.constructor_plan",
                "local-constructor": b"plan",
            }.get(record.get("local_id"))
            if argument_text is not None and isinstance(record.get("arguments"), list):
                argument_start = host.index(argument_text, start)
                record["arguments"][0]["span"] = {
                    "byte_start": argument_start,
                    "byte_end": argument_start + len(argument_text),
                }
        occurrence = b["occurrences"][0]
        call = b"Fixture.duplicate A.local_boxed"
        argument = b"A.local_boxed"
        call_start = host.index(call)
        argument_start = host.index(argument, call_start)
        occurrence.update(
            expression_span={"byte_start": call_start, "byte_end": call_start + len(call)},
            arguments=[{
                "role": "typed-input", "index": 0,
                "span": {"byte_start": argument_start, "byte_end": argument_start + len(argument)},
                "resolution": {"kind": "product", "product_ref": "local-boxed", "authority_id": "A", "type": "Fixture.plan"},
            }],
        )
        b["cross_authority_refs"].append({
            "local_id": "A-local-boxed", "authority_id": "A", "target_ref": "local-boxed",
            "kind": "product", "type": "Fixture.plan",
        })
        b["sinks"][0].update(resolved="Fixture.duplicate")
        for value in context.values():
            refresh_digest(value)

        def compile_graph(value: dict[str, object], authorities: dict[str, dict[str, object]]) -> None:
            sources = {item["local_id"]: item for item in value["sources"]}
            module = base64.b64decode(sources["fixture-module"]["data"])
            host = base64.b64decode(sources["host-source"]["data"])
            occurrence = value["occurrences"][0]
            sink = next(item for item in value["sinks"] if item["local_id"] == occurrence["sink_ref"])
            expression_span = occurrence["expression_span"]
            expression = host[expression_span["byte_start"]:expression_span["byte_end"]]
            argument = occurrence["arguments"][0]
            argument_span = argument["span"]
            self.assertLessEqual(expression_span["byte_start"], argument_span["byte_start"])
            self.assertLessEqual(argument_span["byte_end"], expression_span["byte_end"])
            argument_expression = host[argument_span["byte_start"]:argument_span["byte_end"]]
            enrolled_application = sink["resolved"].encode() + b" " + argument_expression
            self.assertEqual(expression, enrolled_application)
            peer = next(authority_id for authority_id in authorities if authority_id != value["authority_id"])
            peer_stub = (
                f"module {peer} = struct\n  let plan = Fixture.Plan\n  let local_boxed = Fixture.Plan\n  let constructor_plan = Fixture.Plan\nend\n"
            ).encode()
            annotations = (
                f"\nlet __enrolled_sink : {sink['result_type']} = ".encode() + enrolled_application
                + f"\nlet __enrolled_argument : {argument['resolution'].get('type')} = ".encode() + argument_expression
            )
            for product in value["products"]:
                direct = product.get("direct_construction")
                if not isinstance(direct, dict):
                    continue
                proof = next(item for item in value["product_proofs"] if item["local_id"] == direct["proof_ref"])
                producer = next(item for item in value["producers"] if item["local_id"] == proof["producer"])
                span = producer["span"]
                constructor = host[span["byte_start"]:span["byte_end"]]
                annotations += f"\nlet __enrolled_{product['local_id'].replace('-', '_')} : {product['type']} = ".encode() + constructor
            with tempfile.TemporaryDirectory() as tmp:
                path = Path(tmp) / f"{value['authority_id']}.ml"
                path.write_bytes(module + peer_stub + host + annotations)
                result = subprocess.run(["ocamlc", "-c", str(path)], capture_output=True, text=True, timeout=15)
            self.assertEqual(result.returncode, 0, result.stderr)

        def routes(results: dict[str, object], *, cycle: bool, label: str) -> None:
            self.assertTrue(results["_ledger_unchanged"], label)
            for route in PUBLIC_PATHS:
                result = results[route]
                with self.subTest(variant=label, route=route):
                    if route.startswith("checker.main"):
                        self.assertIsInstance(result, dict)
                        self.assertIsInstance(result.get("status"), int)
                        self.assertEqual(result["status"] != 0, cycle)
                        if cycle:
                            self.assertIn("namespaced product provenance contains a cycle", result.get("stderr", ""))
                    else:
                        self.assertIsInstance(result, list)
                        if cycle:
                            self.assertIn("namespaced product provenance contains a cycle", result)
                        else:
                            self.assertEqual(result, [])

        with _public_faithful_graph_enrollment(context) as public:
            for value in context.values():
                compile_graph(value, context)
            for label, mutate in (
                ("truncated-callee", lambda value: value["B"]["sinks"][0].update(resolved="Fixture.dupli")),
                ("moved-argument-span", lambda value: value["B"]["occurrences"][0]["arguments"][0].update(
                    span={
                        "byte_start": base64.b64decode(value["B"]["hosts"][0]["data"]).index(b"A.constructor_plan"),
                        "byte_end": base64.b64decode(value["B"]["hosts"][0]["data"]).index(b"A.constructor_plan") + len(b"A.constructor_plan"),
                    }
                )),
            ):
                candidate = copy.deepcopy(context)
                mutate(candidate)
                with self.subTest(compiler_negative=label):
                    with self.assertRaises(AssertionError):
                        compile_graph(candidate["B"], candidate)
            for label, qualifier in (
                ("omitted", "__omit__"), ("explicit-local", "A"),
                ("explicit-null", None),
            ):
                candidate = copy.deepcopy(context)
                resolution = candidate["A"]["producers"][-1]["arguments"][0]["resolution"]
                if qualifier == "__omit__":
                    resolution.pop("authority_id", None)
                else:
                    resolution["authority_id"] = qualifier
                refresh_digest(candidate["A"])
                result = public(candidate)
                if qualifier == "foreign":
                    self.assertTrue(any(
                        "qualified product" in str(result[path]) or "authority qualifier" in str(result[path])
                        for path in PUBLIC_PATHS
                    ))
                else:
                    routes(result, cycle=True, label=label)

            for label, qualifier in (
                ("empty", ""), ("boolean", True), ("integer", 7),
                ("array", []), ("object", {}), ("unknown-foreign", "foreign"),
            ):
                candidate = copy.deepcopy(context)
                candidate["A"]["producers"][-1]["arguments"][0]["resolution"]["authority_id"] = qualifier
                refresh_digest(candidate["A"])
                result = public(candidate)
                self.assertTrue(result["_ledger_unchanged"], label)
                for path in PUBLIC_PATHS:
                    route_result = result[path]
                    with self.subTest(variant=label, route=path):
                        if path.startswith("checker.main"):
                            self.assertIsInstance(route_result, dict)
                            self.assertIsInstance(route_result.get("status"), int)
                            self.assertNotEqual(route_result["status"], 0)
                            self.assertRegex(route_result.get("stderr", ""), "authority qualifier|qualified product")
                        else:
                            self.assertIsInstance(route_result, list)
                            self.assertTrue(route_result)
                            self.assertRegex("\n".join(route_result), "authority qualifier|qualified product")

            # Each route assertion must remain necessary: a mutant that
            # falsely accepts any one route is rejected by this matrix.
            reference = result
            for exempt in PUBLIC_PATHS:
                mutant = copy.deepcopy(reference)
                if isinstance(mutant[exempt], list):
                    mutant[exempt] = []
                else:
                    mutant[exempt].update(status=0, stderr="")
                with self.subTest(sensitivity=exempt):
                    with self.assertRaises(AssertionError):
                        for path in PUBLIC_PATHS:
                            route_result = mutant[path]
                            if path.startswith("checker.main"):
                                self.assertNotEqual(route_result["status"], 0)
                                self.assertRegex(route_result.get("stderr", ""), "authority qualifier|qualified product")
                            else:
                                self.assertTrue(route_result)
                                self.assertRegex("\n".join(route_result), "authority qualifier|qualified product")

            dag = copy.deepcopy(context)
            a = dag["A"]
            host = base64.b64decode(a["hosts"][0]["data"]).replace(
                b"let local_boxed = Fixture.transform plan",
                b"let local_boxed = Fixture.transform Fixture.Plan",
            )
            a["hosts"][0].update(content(host))
            source = next(item for item in a["sources"] if item["local_id"] == "host-source")
            source.update(content(host))
            literal = {"local_id": "local-boxed-dag-literal", "kind": "literal", **content(b"Fixture.Plan")}
            a["sources"].append(literal)
            producer = next(item for item in a["producers"] if item["local_id"] == "local-constructor")
            start = host.index(b"Fixture.transform Fixture.Plan")
            producer["span"] = {"byte_start": start, "byte_end": start + len(b"Fixture.transform Fixture.Plan")}
            producer["arguments"][0].update(
                span={"byte_start": start + len(b"Fixture.transform "), "byte_end": start + len(b"Fixture.transform Fixture.Plan")},
                resolution={"kind": "source", "source_ref": "local-boxed-dag-literal", "type": "Fixture.plan"},
            )
            proof = next(item for item in a["product_proofs"] if item["local_id"] == "local-boxed-proof")
            proof["constructor_span"] = producer["span"]
            proof["constructor"] = "Fixture.transform Fixture.Plan"
            for item in a["projections"]:
                item["source_sha256"] = source["sha256"]
            for item in a["producers"] + a["product_proofs"]:
                if item.get("source_ref") == "host-source":
                    item["source_sha256"] = source["sha256"]
            a["predicates"][0]["source_sha256"] = source["sha256"]
            for value in dag.values():
                refresh_digest(value)
            for value in dag.values():
                compile_graph(value, dag)
            routes(public(dag), cycle=False, label="source-rewritten-dag")

    def test_constructor_graph_matrix_has_faithful_dags_cycles_and_multiple_outputs(self) -> None:
        """Keep mixed declared/inferred cycles and their faithful DAG control permanent."""
        context, _ = constructor_graph_matrix_fixture()
        for authority_id, value in context.items():
            with self.subTest(graph=f"valid-dag-{authority_id}"):
                self.assertEqual(schema.validate_authority(value, trusted_authorities=context), [])
            call_products = {
                item["local_id"] for item in value["products"]
                if item.get("producer") == "call"
            }
            with self.subTest(graph=f"multiple-products-{authority_id}"):
                self.assertEqual(call_products, {"plan", "constructor-plan"})
        with self.subTest(graph="qualified-same-local-id"):
            self.assertEqual(
                context["A"]["occurrences"][0]["arguments"][0]["resolution"]["product_ref"],
                context["B"]["products"][0]["local_id"],
            )
            self.assertEqual(
                context["B"]["occurrences"][0]["arguments"][0]["resolution"]["kind"],
                "source",
            )

        cyclic = copy.deepcopy(context)
        for value in cyclic.values():
            value["products"][0]["dependencies"] = ["local-boxed"]
            refresh_digest(value)
        for authority_id, value in cyclic.items():
            with self.subTest(graph=f"mixed-declared-inferred-cycle-{authority_id}"):
                errors = schema.validate_authority(value, trusted_authorities=cyclic)
                self.assertIn("namespaced product provenance contains a cycle", errors)

        repaired = copy.deepcopy(cyclic)
        for value in repaired.values():
            value["products"][0].pop("dependencies", None)
            refresh_digest(value)
        for authority_id, value in repaired.items():
            with self.subTest(graph=f"cycle-edge-removed-{authority_id}"):
                self.assertEqual(schema.validate_authority(value, trusted_authorities=repaired), [])


    def test_constructor_graph_catalog_enrollment_covers_all_public_routes(self) -> None:
        """Qualified constructor graphs use real two-authority catalog routes."""
        context, _ = constructor_graph_matrix_fixture()
        for authority_id, value in context.items():
            path = f"src/{authority_id.lower()}.cabol"
            value["hosts"][0]["path"] = path
            row_id = f"cabol:{path}"
            for occurrence in value["occurrences"]:
                occurrence["row_id"] = row_id
            for dependency in value["dependencies"]:
                dependency["row_id"] = row_id
            refresh_digest(value)

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for value in context.values():
                host = value["hosts"][0]
                path = root / host["path"]
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(base64.b64decode(host["data"]))
            for command in (
                ["git", "init", "-q", "-b", "master"],
                ["git", "config", "user.email", "fixture@example.invalid"],
                ["git", "config", "user.name", "Fixture"],
                ["git", "add", "."],
                ["git", "commit", "-qm", "source"],
            ):
                subprocess.run(command, cwd=root, check=True, timeout=30)
            census = subprocess.run(
                ["git", "rev-parse", "HEAD"], cwd=root, check=True,
                capture_output=True, text=True, timeout=30,
            ).stdout.strip()
            authority_paths = {authority_id: root / f"{authority_id}.json" for authority_id in context}
            catalog_path = root / "catalog.json"
            preflight = root / checker.PREFLIGHT
            preflight.parent.mkdir(parents=True)

            def write_enrollment(candidate: dict[str, dict[str, object]]) -> str:
                entries = []
                for authority_id, value in candidate.items():
                    value["census_commit"] = census
                    refresh_digest(value)
                    raw = schema.canonical(value)
                    authority_paths[authority_id].write_bytes(raw)
                    entries.append({
                        "authority_id": authority_id, "schema": schema.AUTHORITY_SCHEMA,
                        "path": authority_paths[authority_id].name,
                        "sha256": hashlib.sha256(raw).hexdigest(),
                        "census_commit": census, "languages": ["cabol"],
                        "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
                        "source_report_sha256": value["source_report_sha256"],
                        "review_reference": "constructor graph fixture",
                    })
                catalog = schema.canonical({"schema": schema.CATALOG_SCHEMA, "entries": entries})
                catalog_path.write_bytes(catalog)
                preflight.write_bytes(schema.canonical({
                    "migration_census_commit": census, "controller": {"head": census},
                }))
                return hashlib.sha256(catalog).hexdigest()

            catalog_hash = write_enrollment(context)
            subprocess.run(
                ["git", "add", "."], cwd=root, check=True, timeout=30,
            )
            subprocess.run(["git", "commit", "-qm", "catalog enrollment"], cwd=root, check=True, timeout=30)
            rows = []
            for authority_id, value in context.items():
                occurrence = value["occurrences"][0]
                path = value["hosts"][0]["path"]
                rows.append({
                    "id": occurrence["row_id"], "path": path,
                    "old_sha256": value["hosts"][0]["sha256"],
                    "old_bytes": value["hosts"][0]["bytes"],
                    "reconciliation": {
                        "schema": schema.RECONCILIATION_SCHEMA,
                        "authority_id": authority_id,
                        "occurrences": [occurrence["local_id"]],
                        "outcomes": {
                            "schema": schema.OUTCOMES_SCHEMA,
                            "stages": [{
                                "id": "compile", "phase": "compile", "domain": "source-language",
                                "expectation": {"state": "specified", "verdict": "success", "predicate_ref": "authority:assert-ok"},
                                "observation": {"state": "observed", "actual_verdict": "success", "evidence_refs": ["graph-receipt"]},
                            }],
                        },
                    },
                })
            document = _fixture_expected_document(checker, root, catalog_path)
            rows_by_id = {row["id"]: row for row in rows}
            document.update({
                "occurrence_authority_catalog_path": "catalog.json",
                "occurrence_authority_catalog_sha256": catalog_hash,
                "occurrence_authorities": [{
                    "authority_id": authority_id,
                    "path": authority_paths[authority_id].name,
                    "sha256": hashlib.sha256(authority_paths[authority_id].read_bytes()).hexdigest(),
                    "schema": schema.AUTHORITY_SCHEMA,
                    "languages": ["cabol"],
                    "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
                } for authority_id in ("A", "B")],
            })
            for expected_row in document["rows"]:
                fixture_row = rows_by_id[expected_row["id"]]
                expected_row.update(copy.deepcopy(fixture_row))
                expected_row.update({
                    "baseline_status": "measured", "open_dependencies": [],
                    "old_public_route": "constructor graph fixture",
                    "public_invocation": "constructor graph fixture",
                    "purpose": "SPENDING", "abi": "Plutus V3",
                    "behavior": "constructor graph fixture",
                    "replacement_path": "dist/cabol.plutus",
                    "replacement_sha256": "a" * 64,
                    "replacement_evidence": [{"kind": "artifact", "reference": "fixture-artifact"}],
                    "required_features": ["constructor-graph"],
                    "required_features_basis": "constructor graph fixture",
                    "baseline_evidence": [{"kind": "source-review", "reference": "constructor graph fixture"}],
                    "review": [{"kind": "review", "reference": "constructor graph fixture"}],
                    "embedded_inventory_status": "not-applicable",
                })
            patches = (
                mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")),
                mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", catalog_hash),
            )
            ledger_path = root / checker.LEDGER
            ledger_path.parent.mkdir(parents=True, exist_ok=True)

            def cli(flag: str) -> dict[str, object]:
                stdout, stderr = io.StringIO(), io.StringIO()
                try:
                    with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
                        status = checker.main(["--repo", str(root), flag])
                except Exception as error:  # pragma: no cover - public safety contract
                    return {"status": None, "stdout": stdout.getvalue(), "stderr": f"EXCEPTION {type(error).__name__}: {error}"}
                return {"status": status, "stdout": stdout.getvalue(), "stderr": stderr.getvalue()}

            with patches[0], patches[1]:
                valid_document = document
                ledger_path.write_bytes(checker._encoded(valid_document))
                ledger_before = ledger_path.read_bytes()
                for authority_id, value in context.items():
                    with self.subTest(route=f"schema.validate_authority.{authority_id}"):
                        self.assertEqual(schema.validate_authority(value, trusted_authorities=context), [])
                    with self.subTest(route=f"checker._load_catalog_authority.{authority_id}"):
                        loaded, errors = checker._load_catalog_authority(root, authority_id)
                        self.assertIsNotNone(loaded)
                        self.assertEqual(errors, [])
                with self.subTest(route="schema.audit_document"):
                    self.assertEqual(schema.audit_document(valid_document, context), [])
                ledger_path.write_bytes(checker._encoded(valid_document))
                valid_public_routes: dict[str, object] = {
                    "checker.validate_document": checker.validate_document(valid_document, valid_document, repo=root),
                    "schema.audit_document.final": schema.audit_document(valid_document, context, final=True),
                    "checker.main.stage0": cli("--stage0-audit"),
                    "checker.main.audit": cli("--audit"),
                }
                for route, result in valid_public_routes.items():
                    with self.subTest(route=f"valid.{route}"):
                        if isinstance(result, list):
                            self.assertEqual(result, [])
                        else:
                            self.assertIsInstance(result, dict, route)
                            self.assertIsInstance(result.get("status"), int, route)
                            self.assertEqual(result["status"], 0, route)
                            self.assertEqual(result.get("stderr"), "", route)
                self.assertEqual(ledger_path.read_bytes(), ledger_before)
                for consumer, target in (("A", "B"), ("B", "A")):
                    undeclared = copy.deepcopy(context)
                    undeclared[consumer]["cross_authority_refs"] = [
                        item for item in undeclared[consumer].get("cross_authority_refs", [])
                        if not (
                            item.get("authority_id") == target
                            and item.get("target_ref") == "constructor-plan"
                            and item.get("kind") == "product"
                        )
                    ]
                    for value in undeclared.values():
                        refresh_digest(value)
                    undeclared_hash = write_enrollment(undeclared)
                    ledger_path.write_bytes(checker._encoded(valid_document))
                    with mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", undeclared_hash):
                        route_results: dict[str, object] = {
                            "schema.validate_authority": schema.validate_authority(undeclared[consumer], trusted_authorities=undeclared),
                            "checker._load_catalog_authority": checker._load_catalog_authority(root, consumer)[1],
                            "checker.validate_document": checker.validate_document(valid_document, valid_document, repo=root),
                            "schema.audit_document": schema.audit_document(valid_document, undeclared),
                            "schema.audit_document.final": schema.audit_document(valid_document, undeclared, final=True),
                            "checker.main.stage0": cli("--stage0-audit"),
                            "checker.main.audit": cli("--audit"),
                        }
                        for route, result in route_results.items():
                            with self.subTest(route=f"undeclared-{consumer}-to-{target}.{route}"):
                                if isinstance(result, list):
                                    self.assertIn(
                                        "producer boxed-constructor qualified product input has no trusted cross-authority declaration",
                                        result,
                                    )
                                else:
                                    self.assertIsInstance(result, dict, route)
                                    self.assertIsInstance(result.get("status"), int, route)
                                    self.assertNotEqual(result["status"], 0, route)
                                    self.assertIn(
                                        "producer boxed-constructor qualified product input has no trusted cross-authority declaration",
                                        result.get("stderr", ""),
                                    )

                cyclic = copy.deepcopy(context)
                for value in cyclic.values():
                    constructor_product = next(item for item in value["products"] if item["local_id"] == "constructor-plan")
                    constructor_product["dependencies"] = ["boxed"]
                    refresh_digest(value)
                cyclic_hash = write_enrollment(cyclic)
                ledger_path.write_bytes(checker._encoded(valid_document))
                with mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", cyclic_hash):
                    for authority_id in ("A", "B"):
                        route_results: dict[str, object] = {
                            "schema.validate_authority": schema.validate_authority(cyclic[authority_id], trusted_authorities=cyclic),
                            "checker._load_catalog_authority": checker._load_catalog_authority(root, authority_id)[1],
                            "checker.validate_document": checker.validate_document(valid_document, valid_document, repo=root),
                            "schema.audit_document": schema.audit_document(valid_document, cyclic),
                            "schema.audit_document.final": schema.audit_document(valid_document, cyclic, final=True),
                            "checker.main.stage0": cli("--stage0-audit"),
                            "checker.main.audit": cli("--audit"),
                        }
                        for route, result in route_results.items():
                            with self.subTest(route=f"mixed-cycle-{authority_id}.{route}"):
                                if isinstance(result, list):
                                    self.assertIn("namespaced product provenance contains a cycle", result)
                                else:
                                    self.assertIsInstance(result, dict, route)
                                    self.assertIsInstance(result.get("status"), int, route)
                                    self.assertNotEqual(result["status"], 0, route)
                                    self.assertIn("namespaced product provenance contains a cycle", result.get("stderr", ""))

    def test_faithful_constructor_sidecar_consumes_source_and_typed_product(self) -> None:
        """A sidecar constructor keeps source and typed-product inputs distinct."""
        auth, row = faithful_constructor_sidecar_fixture()
        fixture_module = base64.b64decode(next(item for item in auth["sources"] if item["local_id"] == "fixture-module")["data"])
        with self.subTest(chain="source-plus-typed-product"):
            self.assertEqual(schema.validate_authority(auth), [])
        self.assertEqual(auth["sinks"][0]["resolved"], "Fixture.compile")
        self.assertEqual(
            next(item for item in auth["sources"] if item["local_id"] == "fixture-module")["kind"],
            "fixture-module",
        )
        def compile_enrolled(value: dict[str, object], tmp: str) -> subprocess.CompletedProcess[str]:
            sources = {item["local_id"]: item for item in value["sources"]}
            module_record = sources["fixture-module"]
            host_record = sources["constructor-host"]
            enrolled_module = base64.b64decode(module_record["data"])
            enrolled_host = base64.b64decode(host_record["data"])
            occurrence = next(item for item in value["occurrences"] if item["local_id"] == "call-1")
            sink = next(item for item in value["sinks"] if item["local_id"] == occurrence["sink_ref"])
            sink_expression = enrolled_host[
                occurrence["expression_span"]["byte_start"]:occurrence["expression_span"]["byte_end"]
            ]
            compile_producer = next(item for item in value["producers"] if item["local_id"] == "boxed-sidecar")
            typed_argument = next(item for item in compile_producer["arguments"] if item["role"] == "typed-plan")
            typed_product = next(item for item in value["products"] if item["local_id"] == "typed-plan")
            direct_product = next(item for item in value["products"] if item["local_id"] == "boxed-plan")
            direct_proof = next(item for item in value["product_proofs"] if item["local_id"] == direct_product["direct_construction"]["proof_ref"])
            direct_producer = next(item for item in value["producers"] if item["local_id"] == direct_proof["producer"])
            direct_output = next(item for item in value["content_registry"] if item["local_id"] == direct_producer["output_ref"])
            ordinary_expression = sink_expression
            typed_expression = enrolled_host[typed_argument["span"]["byte_start"]:typed_argument["span"]["byte_end"]]
            direct_expression = enrolled_host[direct_producer["span"]["byte_start"]:direct_producer["span"]["byte_end"]]
            annotations = (
                f"\nlet __enrolled_sink : {sink['result_type']} = " + sink_expression.decode()
                + f"\nlet __enrolled_argument : {typed_argument['resolution']['type']} = " + typed_expression.decode()
                + f"\nlet __enrolled_ordinary : {typed_product['type']} = " + ordinary_expression.decode()
                + f"\nlet __enrolled_direct_product : {direct_product['type']} = " + direct_expression.decode()
                + f"\nlet __enrolled_direct_producer : {direct_producer['type']} = " + direct_expression.decode()
                + f"\nlet __enrolled_direct_proof : {direct_proof['type']} = " + direct_expression.decode()
                + f"\nlet __enrolled_direct_output : {direct_output['type']} = " + direct_expression.decode() + "\n"
            ).encode()
            source_path = Path(tmp) / "sidecar.ml"
            source_path.write_bytes(enrolled_module + enrolled_host + annotations)
            return subprocess.run(
                ["ocamlc", "-c", str(source_path)], capture_output=True,
                text=True, timeout=15,
            )

        with tempfile.TemporaryDirectory() as tmp:
            compiled = compile_enrolled(auth, tmp)
            self.assertEqual(compiled.returncode, 0, compiled.stderr)
            mutations = (
                ("sink-argument-ordinary-swap", lambda value: (
                    value["sinks"][0].update(result_type="Fixture.boxed"),
                    value["producers"][0]["arguments"][1]["resolution"].update(type="Fixture.boxed"),
                    value["products"][0].update(type="Fixture.boxed"),
                )),
                ("direct-group-swap", lambda value: (
                    value["products"][1].update(type="Fixture.plan"),
                    value["producers"][0].update(type="Fixture.plan"),
                    value["product_proofs"][0].update(type="Fixture.plan"),
                    value["content_registry"][0].update(type="Fixture.plan"),
                )),
                ("both-groups-swap", lambda value: (
                    value["sinks"][0].update(result_type="Fixture.boxed"),
                    value["producers"][0]["arguments"][1]["resolution"].update(type="Fixture.boxed"),
                    value["products"][0].update(type="Fixture.boxed"),
                    value["products"][1].update(type="Fixture.plan"),
                    value["producers"][0].update(type="Fixture.plan"),
                    value["product_proofs"][0].update(type="Fixture.plan"),
                    value["content_registry"][0].update(type="Fixture.plan"),
                )),
                ("enrolled-module-ill-typed", lambda value: (
                    next(item for item in value["sources"] if item["local_id"] == "fixture-module").update(
                        **content(fixture_module.replace(b"type plan = Plan of string", b"type plan = Plan of int"))
                    ),
                )),
            )
            for label, mutate in mutations:
                candidate = copy.deepcopy(auth)
                mutate(candidate)
                refresh_digest(candidate)
                with self.subTest(authority_mutation=label):
                    rejected = compile_enrolled(candidate, tmp)
                    self.assertNotEqual(rejected.returncode, 0, label)

        def assert_public_rejection(results: dict[str, object], diagnostic: str, label: str) -> None:
            for path in PUBLIC_PATHS[:5]:
                result = results[path]
                self.assertIsInstance(result, list, f"{label}: {path}")
                self.assertTrue(result, f"{label}: {path}")
                self.assertRegex("\n".join(result), diagnostic, f"{label}: {path}")
            for path in PUBLIC_PATHS[5:]:
                result = results[path]
                self.assertIsInstance(result, dict, f"{label}: {path}")
                self.assertNotIn("exception", result, f"{label}: {path}")
                self.assertIsInstance(result.get("status"), int, f"{label}: {path}")
                self.assertNotEqual(result["status"], 0, f"{label}: {path}")
                self.assertRegex(result.get("stderr", ""), diagnostic, f"{label}: {path}")

        def add_second_output(value: dict[str, object]) -> None:
            value["content_registry"].append({"local_id": "boxed-output-2", "kind": "typed-data", "type": "Plan", **content(b"boxed-plan-2")})
            value["producers"][0]["output_ref"] = "boxed-output-2"

        public_mutations = (
            ("source-input-erased", lambda value: value["producers"][0]["arguments"][0]["resolution"].update(source_ref="missing-source"), "producer .* names an unknown source input|argument source bytes"),
            ("declared-type-substitution", lambda value: value["products"][1].update(type="Other"), "producer .* type does not match product"),
            ("multiple-output-substitution", add_second_output, "producer .* output identity does not match proof"),
            ("qualified-input-without-declaration", lambda value: value["producers"][0]["arguments"][1]["resolution"].update(authority_id="foreign"), "qualified product input has no trusted cross-authority declaration|unknown qualified product input"),
            ("typed-input-alias", lambda value: value["producers"][0]["arguments"][1]["resolution"].update(product_id="other-plan"), "unsupported field product_id; use product_ref"),
        )
        with _public_runtime_enrollment(auth, row) as public:
            valid = public(auth)
            self.assertTrue(valid["_ledger_unchanged"])
            for path in PUBLIC_PATHS[:5]:
                self.assertEqual(valid[path], [], path)
            for path in PUBLIC_PATHS[5:]:
                self.assertIsInstance(valid[path].get("status"), int, path)
                self.assertEqual(valid[path]["status"], 0, path)
            for label, mutate, diagnostic in public_mutations:
                candidate = copy.deepcopy(auth)
                mutate(candidate)
                refresh_digest(candidate)
                with self.subTest(chain=label):
                    results = public(candidate)
                    self.assertTrue(results["_ledger_unchanged"], label)
                    assert_public_rejection(results, diagnostic, label)

    def test_malformed_constructor_inputs_return_structured_errors_on_all_routes(self) -> None:
        auth, row = runtime_authority_fixture()

        def nullary_with_stages(value: dict[str, object], stages: object) -> None:
            producer = value["producers"][0]
            producer.update(arguments=[], open_dependency="malformed-stages")
            value["dependencies"].append({
                "local_id": "malformed-stages", "owner": "controller",
                "work_package": "stage0", "row_id": "shared:src/client.ml",
                "subject": "runtime-call", "stage_id": "runtime",
                "phase": "runtime", "closure": "open", "kind": "provenance",
                "evidence_refs": [],
            })
            value["occurrences"][1]["stages"] = stages

        cases = [
            (f"stages-{name}", lambda value, bad=bad: nullary_with_stages(value, bad))
            for name, bad in (("null", None), ("true", True), ("false", False), ("integer", 7))
        ]
        cases.append(("escaped-surrogate-constructor", lambda value: value["product_proofs"][0].update(constructor="\ud800")))
        with _public_runtime_enrollment(auth, row) as public:
            for case_id, mutate in cases:
                candidate = copy.deepcopy(auth)
                mutate(candidate)
                refresh_digest(candidate)
                with self.subTest(case_id=case_id):
                    results = public(candidate)
                    self.assertTrue(results["_ledger_unchanged"], case_id)
                    for path in PUBLIC_PATHS:
                        result = results[path]
                        self.assertNotIn("exception", result if isinstance(result, dict) else {}, path)
                        if isinstance(result, list):
                            self.assertTrue(result, path)
                            self.assertRegex("\n".join(result), "nullary direct construction remains open|constructor.*UTF-8", path)
                        else:
                            self.assertIsInstance(result.get("status"), int, path)
                            self.assertNotEqual(result["status"], 0, path)
                            self.assertRegex(result.get("stderr", ""), "nullary direct construction remains open|constructor.*UTF-8", path)



    def test_fixed_catalog_rejects_constructor_substitution(self) -> None:
        """A pinned catalog cannot be repointed to a substituted constructor proof."""
        auth, _row = runtime_authority_fixture()
        auth["hosts"][0]["path"] = "src/client.cabol"
        row_id = "cabol:src/client.cabol"
        for occurrence in auth["occurrences"]:
            occurrence["row_id"] = row_id
        for dependency in auth["dependencies"]:
            dependency["row_id"] = row_id
        host_bytes = base64.b64decode(auth["hosts"][0]["data"])
        refresh_digest(auth)
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "src").mkdir()
            (root / "src/client.cabol").write_bytes(host_bytes)
            for command in (
                ["git", "init", "-q", "-b", "master"],
                ["git", "config", "user.email", "fixture@example.invalid"],
                ["git", "config", "user.name", "Fixture"],
                ["git", "add", "src/client.cabol"],
                ["git", "commit", "-qm", "census source"],
            ):
                subprocess.run(command, cwd=root, check=True, timeout=30)
            census = subprocess.run(
                ["git", "rev-parse", "HEAD"], cwd=root, check=True,
                capture_output=True, text=True, timeout=30,
            ).stdout.strip()
            auth["census_commit"] = census
            authority_path = root / "authority.json"
            catalog_path = root / "catalog.json"
            authority_path.write_bytes((json.dumps(auth, sort_keys=True) + "\n").encode())
            authority_hash = hashlib.sha256(authority_path.read_bytes()).hexdigest()
            catalog = {
                "schema": schema.CATALOG_SCHEMA,
                "entries": [{
                    "authority_id": "cabol-main", "schema": schema.AUTHORITY_SCHEMA,
                    "path": "authority.json", "sha256": authority_hash,
                    "census_commit": census, "languages": ["cabol"],
                    "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
                    "source_report_sha256": "f" * 64, "review_reference": "fixture-review",
                }],
            }
            catalog_path.write_bytes((json.dumps(catalog, sort_keys=True) + "\n").encode())
            preflight = root / checker.PREFLIGHT
            preflight.parent.mkdir(parents=True)
            preflight.write_text(
                json.dumps({"migration_census_commit": census, "controller": {"head": census}}),
                encoding="utf-8",
            )
            subprocess.run(
                ["git", "add", "authority.json", "catalog.json", str(preflight.relative_to(root))],
                cwd=root, check=True, timeout=30,
            )
            subprocess.run(["git", "commit", "-qm", "trusted constructor catalog"], cwd=root, check=True, timeout=30)
            catalog_hash = hashlib.sha256(catalog_path.read_bytes()).hexdigest()
            patches = (
                mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")),
                mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", catalog_hash),
            )
            with patches[0], patches[1]:
                loaded, errors = checker._load_catalog_authority(root, "cabol-main")
                self.assertIsNotNone(loaded)
                self.assertEqual(errors, [])
                substituted = copy.deepcopy(auth)
                substituted["product_proofs"][0]["constructor"] = "Fixture.Data.Int 1"
                refresh_digest(substituted)
                authority_path.write_bytes((json.dumps(substituted, sort_keys=True) + "\n").encode())
                loaded, errors = checker._load_catalog_authority(root, "cabol-main")
                self.assertIsNone(loaded)
                self.assertRegex("\\n".join(errors), "hash drifted")


    def test_plural_reconciliation_inventory_rejects_malformed_member_on_public_routes(self) -> None:
        auth, row = runtime_authority_fixture()

        def as_plural(candidate: dict[str, object]) -> None:
            selected = candidate["rows"][0]
            selected["reconciliations"] = [selected.pop("reconciliation")]

        with _public_runtime_enrollment(auth, row) as public:
            valid = public(auth, row_edit=as_plural, include_write=True, subprocess_cli=True)
            for route in PUBLIC_PATHS:
                if route == "checker.main.write":
                    continue
                result = valid[route]
                if route.startswith("checker.main"):
                    self.assertEqual(result["status"], 0)
                    self.assertEqual(result["stderr"], "")
                else:
                    self.assertEqual(result, [])
            self.assertEqual(valid["checker.main.write"]["status"], 0)

        with _public_runtime_enrollment(auth, row) as public:
            for malformed_value in (None, False, 1, "bad", [], {}):
                def with_extra(candidate: dict[str, object], value=malformed_value) -> None:
                    selected = candidate["rows"][0]
                    selected["reconciliations"] = [selected.pop("reconciliation"), value]

                diagnostic = (
                    "reconciliations[1] must use " + schema.RECONCILIATION_SCHEMA
                    if isinstance(malformed_value, dict)
                    else "reconciliations[1] must be an object"
                )
                malformed = public(auth, row_edit=with_extra, include_write=True, subprocess_cli=True)
                self.assert_public_validation(
                    malformed, diagnostic,
                    unaffected=("schema.validate_authority", "checker._load_catalog_authority"),
                )
                write = malformed["checker.main.write"]
                self.assertEqual(write["status"], 1)
                self.assertEqual(write["replace_calls"], [])
                self.assertTrue(write["bytes_unchanged"])
                self.assertEqual(write["inode_before"], write["inode_after"])
                for flag in ("--stage0-audit", "--audit", "--write"):
                    result = malformed["checker.subprocess"][flag]
                    self.assertEqual(result["status"], 1)
                    self.assertNotIn("EXCEPTION", result["stderr"])

    def test_reconciliation_alias_is_rejected_before_publication(self) -> None:
        auth, row = runtime_authority_fixture()
        diagnostic = "cabol:src/client.cabol: unsupported field consumer_reconciliation; use reconciliation"

        with _public_runtime_enrollment(auth, row) as public:
            canonical = public(auth, include_write=True, subprocess_cli=True)
            for route in (
                "schema.validate_authority",
                "checker._load_catalog_authority",
                "checker.validate_document",
                "schema.audit_document",
                "schema.audit_document.final",
            ):
                self.assertEqual(canonical[route], [], route)
            for flag, route in (("--stage0-audit", "checker.main.stage0"), ("--audit", "checker.main.audit")):
                self.assertEqual(canonical[route]["status"], 0)
                self.assertEqual(canonical[route]["stderr"], "")
            write = canonical["checker.main.write"]
            self.assertEqual(write["status"], 0)
            self.assertEqual(write["stderr"], "")
            self.assertEqual(len(write["replace_calls"]), 1)
            self.assertTrue(write["exists_before"])
            self.assertTrue(write["exists_after"])
            self.assertNotEqual(write["inode_before"], write["inode_after"])
            self.assertEqual(canonical["checker.subprocess"]["--write"]["status"], 0)
            self.assertEqual(canonical["checker.subprocess"]["--write"]["stderr"], "")
            self.assertNotEqual(
                canonical["checker.subprocess"]["--write"]["inode_before"],
                canonical["checker.subprocess"]["--write"]["inode_after"],
            )

            aliases = (
                ("equal", copy.deepcopy(row["reconciliation"])),
                ("null", None),
                ("list", []),
                ("empty-object", {}),
                (
                    "conflicting-object",
                    {"schema": schema.RECONCILIATION_SCHEMA, "authority_id": "absent"},
                ),
            )
            for label, alias_value in aliases:
                def add_alias(candidate: dict[str, object], value=alias_value) -> None:
                    candidate["rows"][0]["consumer_reconciliation"] = copy.deepcopy(value)

                with self.subTest(alias=label):
                    results = public(
                        auth,
                        row_edit=add_alias,
                        include_write=True,
                        subprocess_cli=True,
                    )
                    self.assertEqual(results["schema.validate_authority"], [])
                    self.assertEqual(results["checker._load_catalog_authority"], [])
                    write = results["checker.main.write"]
                    self.assertEqual(write["status"], 1)
                    self.assertEqual(write["stdout"], "")
                    self.assertEqual(write["stderr"], diagnostic + "\n")
                    self.assertEqual(write["replace_calls"], [])
                    self.assertTrue(write["bytes_unchanged"])
                    self.assertEqual(write["sha256_before"], write["sha256_after"])
                    self.assertEqual(write["inode_before"], write["inode_after"])
                    self.assertEqual(write["mtime_before"], write["mtime_after"])
                    self.assertTrue(write["exists_before"])
                    self.assertTrue(write["exists_after"])
                    self.assertNotIn("Traceback", write["stderr"])
                    self.assertNotIn("EXCEPTION", write["stderr"])
                    subprocess_write = results["checker.subprocess"]["--write"]
                    self.assertEqual(subprocess_write["status"], 1)
                    self.assertEqual(subprocess_write["stdout"], "")
                    self.assertEqual(subprocess_write["stderr"], diagnostic + "\n")
                    self.assertTrue(subprocess_write["bytes_unchanged"])
                    self.assertEqual(subprocess_write["sha256_before"], subprocess_write["sha256_after"])
                    self.assertEqual(subprocess_write["inode_before"], subprocess_write["inode_after"])
                    self.assertEqual(subprocess_write["mtime_before"], subprocess_write["mtime_after"])
                    self.assertTrue(subprocess_write["exists_before"])
                    self.assertTrue(subprocess_write["exists_after"])
                    self.assertNotIn("Traceback", subprocess_write["stderr"])
                    self.assertNotIn("EXCEPTION", subprocess_write["stderr"])

    def test_row_inventory_and_preflight_head_refuse_before_subprocess_write(self) -> None:
        auth, row = runtime_authority_fixture()

        with _public_runtime_enrollment(auth, row) as public:
            for malformed_rows in (None, True, 1, "bad", {}, [None], [{}]):
                def edit_rows(candidate: dict[str, object], value=malformed_rows) -> None:
                    candidate["rows"] = value

                result = public(auth, document_edit=edit_rows, include_write=True, subprocess_cli=True)
                write = result["checker.main.write"]
                self.assertEqual(write["status"], 1)
                self.assertEqual(write["replace_calls"], [])
                self.assertTrue(write["bytes_unchanged"])
                self.assertEqual(write["inode_before"], write["inode_after"])
                for flag in ("--stage0-audit", "--audit", "--write"):
                    child = result["checker.subprocess"][flag]
                    self.assertEqual(child["status"], 1)
                    self.assertNotIn("EXCEPTION", child["stderr"])

            def duplicate_rows(candidate: dict[str, object]) -> None:
                first = copy.deepcopy(candidate["rows"][0])
                second = copy.deepcopy(first)
                second["review"] = [{"kind": "review", "reference": "duplicate"}]
                candidate["rows"] = [first, second]

            result = public(auth, document_edit=duplicate_rows, include_write=True, subprocess_cli=True)
            write = result["checker.main.write"]
            self.assertEqual(write["status"], 1)
            self.assertEqual(write["replace_calls"], [])
            self.assertTrue(write["bytes_unchanged"])
            self.assertEqual(write["inode_before"], write["inode_after"])
            self.assertIn("duplicate id", write["stderr"])
            self.assertEqual(result["checker.subprocess"]["--write"]["status"], 1)

        def malformed_head(raw: bytes) -> bytes:
            value = json.loads(raw)
            value["controller"]["head"] = None
            return schema.canonical(value)

        with _public_runtime_enrollment(auth, row) as public:
            for state in ("existing", "absent"):
                result = public(
                    auth, raw_target="preflight", raw_edit=malformed_head,
                    include_write=True, write_state=state, subprocess_cli=True,
                )
                write = result["checker.main.write"]
                self.assertEqual(write["status"], 1)
                self.assertEqual(write["replace_calls"], [])
                self.assertTrue(write["bytes_unchanged"])
                if state == "absent":
                    self.assertFalse(write["exists_after"])
                    self.assertIsNone(write["inode_before"])
                    self.assertIsNone(write["inode_after"])
                else:
                    self.assertEqual(write["inode_before"], write["inode_after"])
                for flag in ("--stage0-audit", "--audit", "--write"):
                    child = result["checker.subprocess"][flag]
                    self.assertEqual(child["status"], 1)
                    self.assertNotIn("EXCEPTION", child["stderr"])


def _public_result_text(value: object) -> str:
    """Render one structured public result for exact diagnostic assertions."""
    if isinstance(value, list):
        return "\n".join(str(item) for item in value)
    if isinstance(value, dict) and "exception" in value:
        return f"EXCEPTION {value['exception']}"
    if isinstance(value, dict) and "status" in value:
        return f"status={value.get('status')}\n{value.get('stderr', '')}"
    return str(value)


def _fixture_census_document(checker, root: Path, catalog_path: Path, candidate_raw: bytes) -> dict[str, object]:
    """Build test census shape before submitting a possibly invalid graph.

    A separate canonical authority with no occurrence claims supplies the clean
    control. Candidate authorities never gain admission from this document:
    every loader and CLI subsequently reads their actual enrolled bytes.
    """
    candidate_catalog = schema.loads_json(candidate_raw.decode())
    census = checker._census_commit(root)
    baseline = {
        "schema": schema.AUTHORITY_SCHEMA, "authority_id": "fixture-census",
        "languages": ["cabol"], "census_commit": census, "source_report_sha256": "f" * 64,
        "hosts": [], "sinks": [], "occurrences": [], "products": [], "evidence": [], "dependencies": [],
    }
    refresh_digest(baseline)
    baseline_path = root / "fixture-census-authority.json"
    baseline_path.write_bytes(schema.canonical(baseline))
    baseline_catalog = root / "fixture-census-catalog.json"
    entry = {
        "authority_id": baseline["authority_id"], "schema": schema.AUTHORITY_SCHEMA,
        "path": baseline_path.name, "sha256": hashlib.sha256(baseline_path.read_bytes()).hexdigest(),
        "census_commit": census, "source_report_sha256": baseline["source_report_sha256"],
        "languages": ["cabol"], "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
        "review_reference": "clean census fixture",
    }
    baseline_catalog.write_bytes(schema.canonical({"schema": schema.CATALOG_SCHEMA, "entries": [entry]}))
    fields = ("authority_id", "path", "sha256", "schema", "languages", "required_reconciliation_schema")
    expected = checker.build_document(checker._tracked_files_at(root, census), checker._reviewed_base(root), census)
    expected.update({
        "occurrence_authority_path": checker.OCCURRENCE_AUTHORITY.as_posix(),
        "occurrence_authority_sha256": checker.OCCURRENCE_AUTHORITY_SHA256,
        "occurrence_authority_catalog_path": baseline_catalog.name,
        "occurrence_authority_catalog_sha256": hashlib.sha256(baseline_catalog.read_bytes()).hexdigest(),
        "occurrence_authorities": [{key: entry[key] for key in fields}],
    })
    assert expected == _fixture_expected_document(checker, root, baseline_catalog)
    expected.update({
        "occurrence_authority_catalog_path": catalog_path.relative_to(root).as_posix(),
        "occurrence_authority_catalog_sha256": hashlib.sha256(candidate_raw).hexdigest(),
        "occurrence_authorities": [{key: item[key] for key in fields} for item in candidate_catalog["entries"]],
    })
    return expected


def _fixture_expected_document(checker, root: Path, catalog_path: Path) -> dict[str, object]:
    """Derive against the exact fixture catalog, as the public CLI does."""
    with mock.patch.object(checker, "OCCURRENCE_CATALOG", catalog_path.relative_to(root)), \
         mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()):
        return checker.expected_document(root)


@contextlib.contextmanager
def _public_runtime_enrollment(
    auth: dict[str, object], row: dict[str, object], *, host_path: str = "src/client.cabol", manifest: bool = False,
):
    """Enroll one runtime fixture and expose all seven public validations."""
    auth = copy.deepcopy(auth)
    row = copy.deepcopy(row)
    auth["hosts"][0]["path"] = host_path
    row["id"] = f"cabol:{host_path}"
    row["path"] = host_path
    if isinstance(auth.get("occurrences"), list):
        for occurrence in auth["occurrences"]:
            if isinstance(occurrence, dict):
                occurrence["row_id"] = row["id"]
    if isinstance(auth.get("dependencies"), list):
        for dependency in auth["dependencies"]:
            if isinstance(dependency, dict):
                dependency["row_id"] = row["id"]
    refresh_digest(auth)
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        source_path = root / host_path
        source_path.parent.mkdir(parents=True)
        host = auth["hosts"][0]
        if "data" in host:
            host_bytes = base64.b64decode(host["data"])
        else:
            content_ref = host.get("content_ref")
            content_record = next(
                item for item in auth["content_registry"]
                if isinstance(item, dict) and item.get("local_id") == content_ref
            )
            host_bytes = base64.b64decode(content_record["data"])
        source_path.write_bytes(host_bytes)
        git_env = os.environ.copy()
        git_env.update({
            "GIT_AUTHOR_DATE": "2000-01-01T00:00:00Z",
            "GIT_COMMITTER_DATE": "2000-01-01T00:00:00Z",
            "GIT_CONFIG_COUNT": "1",
            "GIT_CONFIG_KEY_0": "commit.gpgSign",
            "GIT_CONFIG_VALUE_0": "false",
        })
        for command in (
            ["git", "init", "-q", "-b", "master"],
            ["git", "config", "user.email", "fixture@example.invalid"],
            ["git", "config", "user.name", "Fixture"],
        ):
            subprocess.run(command, cwd=root, check=True, timeout=30, env=git_env)
        subprocess.run(["git", "add", host_path], cwd=root, check=True, timeout=30)
        subprocess.run(["git", "commit", "-qm", "census source"], cwd=root, check=True, timeout=30, env=git_env)
        census = subprocess.run(
            ["git", "rev-parse", "HEAD"], cwd=root, check=True,
            capture_output=True, text=True, timeout=30,
        ).stdout.strip()
        auth["census_commit"] = census
        authority_path = root / "authority.json"
        catalog_path = root / "catalog.json"
        preflight = root / checker.PREFLIGHT
        preflight.parent.mkdir(parents=True)

        def write_enrollment(candidate: dict[str, object], required_schema: object = schema.RECONCILIATION_SCHEMA) -> tuple[str, str]:
            authority_path.write_bytes((json.dumps(candidate, sort_keys=True) + "\n").encode())
            authority_hash = hashlib.sha256(authority_path.read_bytes()).hexdigest()
            catalog = {"schema": schema.CATALOG_SCHEMA, "entries": [{
                "authority_id": "cabol-main", "schema": schema.AUTHORITY_SCHEMA,
                "path": "authority.json", "sha256": authority_hash,
                "census_commit": census, "languages": ["cabol"],
                "required_reconciliation_schema": required_schema,
                "source_report_sha256": "f" * 64, "review_reference": "fixture-review",
            }]}
            catalog_path.write_bytes((json.dumps(catalog, sort_keys=True) + "\n").encode())
            preflight.write_text(json.dumps({"migration_census_commit": census, "controller": {"head": census}}), encoding="utf-8")
            return authority_hash, hashlib.sha256(catalog_path.read_bytes()).hexdigest()

        authority_hash, catalog_hash = write_enrollment(auth)
        subprocess.run(["git", "add", "authority.json", "catalog.json", str(preflight.relative_to(root))], cwd=root, check=True, timeout=30)
        subprocess.run(["git", "commit", "-qm", "trusted fixture metadata"], cwd=root, check=True, timeout=30, env=git_env)
        expected = _fixture_expected_document(checker, root, catalog_path)
        expected_row = next(item for item in expected["rows"] if item["id"] == row["id"])
        expected_row.update(copy.deepcopy(row))
        expected_row.update({
            "baseline_status": "measured", "open_dependencies": [],
            "old_public_route": "fixture route", "public_invocation": "fixture invocation",
            "purpose": "SPENDING", "abi": "Plutus V3", "behavior": "fixture behavior",
            "replacement_path": "dist/cabol.plutus", "replacement_sha256": "a" * 64,
            "replacement_evidence": [{"kind": "artifact", "reference": "fixture-artifact"}],
            "required_features": ["fixture"], "required_features_basis": "fixture source review",
            "baseline_evidence": [{"kind": "source-review", "reference": "fixture"}],
            "review": [{"kind": "review", "reference": "fixture"}],
            "embedded_inventory_status": "not-applicable",
        })
        expected.update({
            "occurrence_authority_path": "authority.json",
            "occurrence_authority_sha256": authority_hash,
            "occurrence_authority_catalog_path": "catalog.json",
            "occurrence_authority_catalog_sha256": catalog_hash,
            "occurrence_authorities": [{
                "authority_id": "cabol-main", "path": "authority.json", "sha256": authority_hash,
                "schema": schema.AUTHORITY_SCHEMA, "languages": ["cabol"],
                "required_reconciliation_schema": schema.RECONCILIATION_SCHEMA,
            }],
        })
        if manifest:
            expected["reconciliation_manifest"] = [{"row_id": row["id"], "occurrences": [{
                "id": row["id"], "path": row["path"], "sha256": row["old_sha256"], "bytes": row["old_bytes"],
            }]}]
        ledger_path = root / checker.LEDGER
        ledger_path.parent.mkdir(parents=True, exist_ok=True)
        ledger_path.write_bytes(checker._encoded(expected))

        def run(candidate: dict[str, object], *, required_schema: object = schema.RECONCILIATION_SCHEMA, after_refresh=None, row_edit=None, document_edit=None, raw_target=None, raw_edit=None, include_write=False, write_state="existing", catalog_edit=None, subprocess_cli=False) -> dict[str, object]:
            nonlocal authority_hash, catalog_hash
            candidate = copy.deepcopy(candidate)
            candidate["census_commit"] = census
            candidate["hosts"][0]["path"] = host_path
            if isinstance(candidate.get("occurrences"), list):
                for occurrence in candidate["occurrences"]:
                    if isinstance(occurrence, dict):
                        occurrence["row_id"] = row["id"]
            if isinstance(candidate.get("dependencies"), list):
                for dependency in candidate["dependencies"]:
                    if isinstance(dependency, dict):
                        dependency["row_id"] = row["id"]
            refresh_digest(candidate)
            if after_refresh is not None:
                after_refresh(candidate)
            authority_hash, catalog_hash = write_enrollment(auth)
            with mock.patch.object(checker, "OCCURRENCE_AUTHORITY", Path("authority.json")), \
                 mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")), \
                 mock.patch.object(checker, "OCCURRENCE_AUTHORITY_SHA256", authority_hash), \
                 mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", catalog_hash):
                # Derive from the exact clean enrollment before introducing raw
                # invalid JSON, which cannot itself yield an expected document.
                fresh_expected = _fixture_expected_document(checker, root, catalog_path)
            authority_hash, catalog_hash = write_enrollment(candidate, required_schema)
            if catalog_edit is not None:
                edited_catalog = json.loads(catalog_path.read_bytes())
                catalog_edit(edited_catalog)
                catalog_path.write_bytes(schema.canonical(edited_catalog))
            if raw_target == "authority":
                authority_path.write_bytes(raw_edit(authority_path.read_bytes()))
                authority_hash = hashlib.sha256(authority_path.read_bytes()).hexdigest()
                catalog = json.loads(catalog_path.read_bytes())
                catalog["entries"][0]["sha256"] = authority_hash
                catalog_path.write_bytes(schema.canonical(catalog))
            elif raw_target == "catalog":
                catalog_path.write_bytes(raw_edit(catalog_path.read_bytes()))
            elif raw_target == "preflight":
                preflight.write_bytes(raw_edit(preflight.read_bytes()))
            catalog_hash = hashlib.sha256(catalog_path.read_bytes()).hexdigest()
            candidate_document = copy.deepcopy(expected)
            candidate_document["occurrence_authority_sha256"] = authority_hash
            candidate_document["occurrence_authorities"][0]["sha256"] = authority_hash
            candidate_document["occurrence_authority_catalog_sha256"] = catalog_hash
            try:
                catalog_value = schema.loads_json(catalog_path.read_bytes().decode())
            except (UnicodeDecodeError, json.JSONDecodeError, schema.DuplicateJsonMember):
                catalog_value = {}
            entries = catalog_value.get("entries") if isinstance(catalog_value, dict) else None
            if isinstance(entries, list) and entries and isinstance(entries[0], dict):
                candidate_document["occurrence_authorities"][0]["languages"] = copy.deepcopy(entries[0].get("languages"))
            if row_edit is not None:
                row_edit(candidate_document)
            if document_edit is not None:
                document_edit(candidate_document)
            # Expected census shape was derived from clean authority bytes;
            # the loader independently checks the candidate's exact new pins.
            for field in ("occurrence_authority_sha256", "occurrence_authorities", "occurrence_authority_catalog_sha256"):
                fresh_expected[field] = copy.deepcopy(candidate_document[field])
            ledger_path.write_bytes(checker._encoded(candidate_document))
            if raw_target == "ledger":
                ledger_path.write_bytes(raw_edit(ledger_path.read_bytes()))
            ledger_before = ledger_path.read_bytes()
            audit_inode_before = ledger_path.stat().st_ino
            def safe(call: Callable[[], object]) -> object:
                try:
                    return call()
                except Exception as error:  # pragma: no cover - red safety guard
                    return {"exception": f"{type(error).__name__}: {error}"}

            with mock.patch.object(checker, "OCCURRENCE_AUTHORITY", Path("authority.json")), \
                 mock.patch.object(checker, "OCCURRENCE_CATALOG", Path("catalog.json")), \
                 mock.patch.object(checker, "OCCURRENCE_AUTHORITY_SHA256", authority_hash), \
                 mock.patch.object(checker, "OCCURRENCE_CATALOG_SHA256", catalog_hash):
                loader_text = safe(lambda: checker._load_catalog_authority(root, "cabol-main")[1])
                validation_text = safe(lambda: checker.validate_document(fresh_expected, candidate_document, repo=root))
                candidate_rows = candidate_document.get("rows")
                candidate_row = (
                    next((item for item in candidate_rows if isinstance(item, dict) and item.get("path") == host_path), None)
                    if isinstance(candidate_rows, list) else None
                )
                schema_document = (
                    {"rows": [candidate_row]}
                    if isinstance(candidate_row, dict)
                    and isinstance(candidate_rows, list)
                    and all(isinstance(item, dict) for item in candidate_rows)
                    else candidate_document
                )
                stage0_text = safe(lambda: schema.audit_document(schema_document, {"cabol-main": candidate}))
                final_text = safe(lambda: schema.audit_document(schema_document, {"cabol-main": candidate}, final=True))
                stage0_stdout, stage0_stderr = io.StringIO(), io.StringIO()
                try:
                    with contextlib.redirect_stdout(stage0_stdout), contextlib.redirect_stderr(stage0_stderr):
                        stage0_status = checker.main(["--repo", str(root), "--stage0-audit"])
                except Exception as error:  # pragma: no cover - red safety guard
                    stage0_status = None
                    stage0_stderr.write(f"EXCEPTION {type(error).__name__}: {error}")
                audit_stdout, audit_stderr = io.StringIO(), io.StringIO()
                try:
                    with contextlib.redirect_stdout(audit_stdout), contextlib.redirect_stderr(audit_stderr):
                        audit_status = checker.main(["--repo", str(root), "--audit"])
                except Exception as error:  # pragma: no cover - red safety guard
                    audit_status = None
                    audit_stderr.write(f"EXCEPTION {type(error).__name__}: {error}")
                audit_bytes_unchanged = ledger_path.read_bytes() == ledger_before
                audit_inode_unchanged = ledger_path.stat().st_ino == audit_inode_before
                write_result = None
                derivation_result = None
                if include_write:
                    if write_state == "absent":
                        ledger_path.unlink()
                    elif write_state == "whitespace-sentinel":
                        ledger_path.write_bytes(b"\n\t" + ledger_path.read_bytes())
                    ledger_before = ledger_path.read_bytes() if ledger_path.exists() else None
                    inode_before = ledger_path.stat().st_ino if ledger_path.exists() else None
                    mtime_before = ledger_path.stat().st_mtime_ns if ledger_path.exists() else None
                    with mock.patch.object(checker.os, "replace", wraps=checker.os.replace) as derivation_publication:
                        try:
                            checker.expected_document(root)
                            derivation_result = {"derived": True, "errors": []}
                        except checker.ExpectedDocumentError as error:
                            derivation_result = {"derived": False, "errors": error.errors}
                        except Exception as error:  # pragma: no cover - reject unstructured public failures
                            derivation_result = {"derived": False, "errors": {"exception": f"{type(error).__name__}: {error}"}}
                    derivation_result.update(
                        replace_calls=derivation_publication.call_count,
                        bytes_unchanged=(ledger_path.read_bytes() if ledger_path.exists() else None) == ledger_before,
                        inode_before=inode_before,
                        inode_after=ledger_path.stat().st_ino if ledger_path.exists() else None,
                        mtime_before=mtime_before,
                        mtime_after=ledger_path.stat().st_mtime_ns if ledger_path.exists() else None,
                    )
                    write_stdout, write_stderr = io.StringIO(), io.StringIO()
                    try:
                        with mock.patch.object(checker.os, "replace", wraps=checker.os.replace) as publication, \
                             contextlib.redirect_stdout(write_stdout), contextlib.redirect_stderr(write_stderr):
                            write_status = checker.main(["--repo", str(root), "--write"])
                    except Exception as error:  # pragma: no cover - red safety guard
                        write_status = None
                        write_stderr.write(f"EXCEPTION {type(error).__name__}: {error}")
                    write_result = {
                        "status": write_status, "stdout": write_stdout.getvalue(), "stderr": write_stderr.getvalue(),
                        "replace_calls": [[str(value) for value in call.args] for call in publication.call_args_list],
                        "sha256_before": hashlib.sha256(ledger_before).hexdigest() if ledger_before is not None else None,
                        "sha256_after": hashlib.sha256(ledger_path.read_bytes()).hexdigest() if ledger_path.exists() else None,
                        "inode_before": inode_before,
                        "inode_after": ledger_path.stat().st_ino if ledger_path.exists() else None,
                        "mtime_before": mtime_before,
                        "mtime_after": ledger_path.stat().st_mtime_ns if ledger_path.exists() else None,
                        "exists_before": ledger_before is not None,
                        "exists_after": ledger_path.exists(),
                        "bytes_unchanged": (ledger_path.read_bytes() if ledger_path.exists() else None) == ledger_before,
                    }
                metadata_results = {
                    "schema.validate_catalog": safe(lambda: schema.validate_catalog(catalog_value)),
                    "checker._catalog_v2_requirements": safe(lambda: checker._catalog_v2_requirements(root)[1]),
                    "checker.audit_document": safe(lambda: checker.audit_document(candidate_document, repo=root)),
                    "checker.audit_document.final": safe(lambda: checker.audit_document(candidate_document, repo=root, final=True)),
                }
            catalog_result = safe(lambda: schema.load_catalog(catalog_path, pinned_sha256=catalog_hash)[1])
            subprocess_results = {}
            if subprocess_cli:
                cli_source = CHECKER_SCRIPT.read_text(encoding="utf-8")
                cli_source = re.sub(
                    r'OCCURRENCE_AUTHORITY = Path\((?:\s*"[^"]+"\s*)+\)',
                    'OCCURRENCE_AUTHORITY = Path("authority.json")', cli_source,
                )
                cli_source = re.sub(
                    r'OCCURRENCE_AUTHORITY_SHA256 = "[0-9a-f]+"',
                    f'OCCURRENCE_AUTHORITY_SHA256 = "{authority_hash}"', cli_source,
                )
                cli_source = re.sub(
                    r'OCCURRENCE_CATALOG = Path\((?:\s*"[^"]+"\s*)+\)',
                    'OCCURRENCE_CATALOG = Path("catalog.json")', cli_source,
                )
                cli_source = re.sub(
                    r'OCCURRENCE_CATALOG_SHA256 = "[0-9a-f]+"',
                    f'OCCURRENCE_CATALOG_SHA256 = "{catalog_hash}"',
                    cli_source,
                )
                cli_script = root / "checker-cli.py"
                cli_script.write_text(cli_source, encoding="utf-8")
                (root / "locked_surface_occurrence_schema.py").write_text(
                    Path(schema.__file__).read_text(encoding="utf-8"), encoding="utf-8"
                )
                production_catalog = root / checker.OCCURRENCE_CATALOG
                production_catalog.parent.mkdir(parents=True, exist_ok=True)
                production_catalog.write_bytes(catalog_path.read_bytes())
                for flag in ("--stage0-audit", "--audit", "--write"):
                    # Exercise every successful CLI command independently in
                    # the absent control: audits receive the valid enrolled
                    # document, while write starts from a missing ledger.
                    if (
                        write_state == "absent"
                        and isinstance(write_result, dict)
                        and write_result.get("status") == 0
                    ):
                        if flag == "--write":
                            if ledger_path.exists():
                                ledger_path.unlink()
                        else:
                            ledger_path.write_bytes(checker._encoded(candidate_document))
                    before = {
                        "bytes": ledger_path.read_bytes() if ledger_path.exists() else None,
                        "inode": ledger_path.stat().st_ino if ledger_path.exists() else None,
                        "mtime": ledger_path.stat().st_mtime_ns if ledger_path.exists() else None,
                    }
                    command = [sys.executable, os.fspath(cli_script), "--repo", os.fspath(root), flag]
                    completed = subprocess.run(command, capture_output=True, text=True, timeout=15)
                    after = {
                        "bytes": ledger_path.read_bytes() if ledger_path.exists() else None,
                        "inode": ledger_path.stat().st_ino if ledger_path.exists() else None,
                        "mtime": ledger_path.stat().st_mtime_ns if ledger_path.exists() else None,
                    }
                    subprocess_results[flag] = {
                        "status": completed.returncode,
                        "stdout": completed.stdout,
                        "stderr": completed.stderr,
                        "bytes_unchanged": after["bytes"] == before["bytes"],
                        "sha256_before": hashlib.sha256(before["bytes"]).hexdigest() if before["bytes"] is not None else None,
                        "sha256_after": hashlib.sha256(after["bytes"]).hexdigest() if after["bytes"] is not None else None,
                        "inode_before": before["inode"], "inode_after": after["inode"],
                        "mtime_before": before["mtime"], "mtime_after": after["mtime"],
                        "exists_before": before["bytes"] is not None, "exists_after": after["bytes"] is not None,
                    }
            return {
                **metadata_results,
                "_audit_ledger_bytes_unchanged": audit_bytes_unchanged,
                "_audit_ledger_inode_unchanged": audit_inode_unchanged,
                "schema.load_catalog": catalog_result,
                "checker.main.write": write_result,
                "checker.expected_document": derivation_result,
                "_raw_ledger": base64.b64encode(ledger_before).decode() if ledger_before is not None else None,
                "_raw_authority": base64.b64encode(authority_path.read_bytes()).decode(),
                "_raw_catalog": base64.b64encode(catalog_path.read_bytes()).decode(),
                "_raw_preflight": base64.b64encode(preflight.read_bytes()).decode(),
                "_fresh_expected_sha256": schema.sha256(schema.canonical(fresh_expected)),
                "schema.validate_authority": safe(lambda: schema.validate_authority(candidate)),
                "checker._load_catalog_authority": loader_text,
                "checker.validate_document": validation_text,
                "schema.audit_document": stage0_text,
                "schema.audit_document.final": final_text,
                "checker.main.stage0": {"status": stage0_status, "stdout": stage0_stdout.getvalue(), "stderr": stage0_stderr.getvalue()},
                "checker.main.audit": {"status": audit_status, "stdout": audit_stdout.getvalue(), "stderr": audit_stderr.getvalue()},
                "checker.subprocess": subprocess_results,
                "_ledger_unchanged": (ledger_path.read_bytes() if ledger_path.exists() else None) == ledger_before,
            }

        yield run


if __name__ == "__main__":
    unittest.main()
