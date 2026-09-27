"""Strict, language-neutral Stage 0 reconciliation schema v2.

This module contains the shared structural and trust-boundary checks.  It does
not execute a compiler or a verifier supplied by a candidate.  A v2 record can
say that an operation is expected, or that it was observed with accepted
evidence; those are deliberately different states.
"""

from __future__ import annotations

import base64
import hashlib
import json
import math
from pathlib import Path
import re
from typing import Any, Callable, Iterable


RECONCILIATION_SCHEMA = "cabol.family.reconciliation/v2"
OUTCOMES_SCHEMA = "cabol.family.outcomes/v2"
AUTHORITY_SCHEMA = "cabol.family.occurrence-authority/v2"
CATALOG_SCHEMA = "cabol.family.occurrence-authorities/v1"
RECEIPT_SCHEMA = "cabol.family.execution-receipt/v1"
VERDICTS = {"success", "refusal", "runtime-rejection"}
OBSERVED_VERDICTS = VERDICTS | {"not-applicable"}
PHASES = {
    "preflight", "preprocess", "lex", "parse", "validate", "check",
    "lower", "compile", "assembly", "runtime", "publish", "host-compile", "source", "unknown",
}
DOMAINS = {"source-language", "host-language", "artifact"}
RESOLUTION_KINDS = {"source", "product", "host", "external", "open"}
SHA256_RE = re.compile(r"[0-9a-f]{64}\Z")
_CONTENT_FIELDS = {"bytes", "sha256", "encoding", "data", "content_ref"}


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def canonical(value: Any) -> bytes:
    return (json.dumps(value, sort_keys=True, separators=(",", ":"), allow_nan=False) + "\n").encode()


def _string(value: Any) -> bool:
    return isinstance(value, str) and bool(value)


def _typed_equal(left: Any, right: Any) -> bool:
    """Compare decoded JSON values without Python's bool/int equivalence."""
    pending = [(left, right)]
    while pending:
        actual, expected = pending.pop()
        if type(actual) is not type(expected):
            return False
        if isinstance(actual, dict):
            if actual.keys() != expected.keys():
                return False
            pending.extend((actual[key], expected[key]) for key in actual)
        elif isinstance(actual, list):
            if len(actual) != len(expected):
                return False
            pending.extend(zip(actual, expected))
        elif actual != expected:
            return False
    return True


def _resolved_authority(resolution: dict[str, Any], authority_id: Any) -> Any:
    """Resolve omitted and explicit-null qualifiers to the local authority."""
    qualifier = resolution.get("authority_id")
    return authority_id if qualifier is None else qualifier


def _integer(value: Any) -> bool:
    return isinstance(value, int) and not isinstance(value, bool)


def _member(value: Any, allowed: set[str]) -> bool:
    """Check an enum candidate without hashing an untrusted JSON value."""
    return isinstance(value, str) and value in allowed


def _errors(errors: list[str], prefix: str, messages: Iterable[str]) -> None:
    errors.extend(f"{prefix}: {message}" for message in messages)


def decode_content(
    value: Any,
    label: str = "content",
    resolver: Callable[[str], bytes | None] | dict[str, bytes] | None = None,
) -> tuple[bytes | None, list[str]]:
    """Validate and decode an exact byte-content value.

    ``content_ref`` is resolved only through the caller's trusted resolver.
    A path or digest selected by an untrusted candidate is not a resolver.
    """
    errors: list[str] = []
    if not isinstance(value, dict):
        return None, [f"{label} must be an object"]
    byte_count = value.get("bytes")
    digest = value.get("sha256")
    if not _integer(byte_count) or byte_count < 0:
        errors.append(f"{label}.bytes must be a non-negative integer")
    if not isinstance(digest, str) or SHA256_RE.fullmatch(digest) is None:
        errors.append(f"{label}.sha256 must be lowercase SHA-256")
    elif digest != digest.lower():
        errors.append(f"{label}.sha256 must be lowercase SHA-256")
    encoding = value.get("encoding")
    if encoding != "base64":
        errors.append(f"{label}.encoding must be base64")
    has_data = "data" in value
    has_ref = "content_ref" in value
    if has_data == has_ref:
        errors.append(f"{label} requires exactly one of data or content_ref")
    raw: bytes | None = None
    if has_data:
        if not isinstance(value.get("data"), str):
            errors.append(f"{label}.data must be a base64 string")
        else:
            try:
                raw = base64.b64decode(value["data"], validate=True)
            except Exception:
                errors.append(f"{label}.data is not valid base64")
    elif has_ref:
        reference = value.get("content_ref")
        if not _string(reference):
            errors.append(f"{label}.content_ref must be a stable reference")
        elif resolver is None:
            errors.append(f"{label}.content_ref cannot be resolved")
        else:
            try:
                raw = resolver(reference) if callable(resolver) else resolver.get(reference)
            except Exception:
                raw = None
            if not isinstance(raw, bytes):
                errors.append(f"{label}.content_ref is unresolved")
    if raw is not None:
        if _integer(byte_count) and len(raw) != byte_count:
            errors.append(f"{label}.bytes does not match decoded content")
        if isinstance(digest, str) and sha256(raw) != digest:
            errors.append(f"{label}.sha256 does not match decoded content")
    return raw, errors


def validate_content(value: Any, label: str = "content", resolver: Any = None) -> list[str]:
    return decode_content(value, label, resolver)[1]


class DuplicateJsonMember(ValueError):
    """A JSON object repeated a member before a dictionary could be formed."""


def _json_object(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
    seen: set[str] = set()
    for name, _ in pairs:
        if name in seen:
            raise DuplicateJsonMember(f"duplicate JSON object member {name!r}")
        seen.add(name)
    return dict(pairs)


def _reject_nonfinite(value: str) -> None:
    raise json.JSONDecodeError(f"non-finite JSON constant {value} is not permitted", value, 0)


def _parse_finite_float(value: str) -> float:
    parsed = float(value)
    if not math.isfinite(parsed):
        raise json.JSONDecodeError(f"non-finite JSON number {value} is not permitted", value, 0)
    return parsed


def _parse_integer(value: str) -> int:
    try:
        return int(value)
    except ValueError as error:
        raise json.JSONDecodeError(f"invalid JSON integer: {error}", value, 0) from error


def loads_json(value: str) -> Any:
    try:
        return json.loads(
            value,
            object_pairs_hook=_json_object,
            parse_constant=_reject_nonfinite,
            parse_float=_parse_finite_float,
            parse_int=_parse_integer,
        )
    except RecursionError as error:
        raise json.JSONDecodeError(f"invalid JSON nesting: {error}", value, 0) from error


def check_reconciliation_fields(row: dict[str, Any], errors: list[str]) -> bool:
    if "reconciliation" in row and "reconciliations" in row:
        errors.append(f"{row.get('id')}: reconciliation and reconciliations are mutually exclusive")
        return False
    return True


def reconciliation_records(row: dict[str, Any], errors: list[str]) -> list[Any]:
    if not check_reconciliation_fields(row, errors):
        return []
    if "reconciliations" in row:
        records = row["reconciliations"]
        if not isinstance(records, list):
            errors.append(f"{row.get('id')}: reconciliations must be a list")
            return []
        label = "reconciliations"
    elif "reconciliation" in row:
        # A singular record is the canonical field form.  The strict
        # inventory guarantee below applies to the explicitly supplied plural
        # collection.
        return [row["reconciliation"]]
    else:
        # An omitted reconciliation is an allowed optional singular field.
        return []
    malformed = False
    for index, record in enumerate(records):
        if not isinstance(record, dict):
            errors.append(f"{row.get('id')}: {label}[{index}] must be an object")
            malformed = True
        elif record.get("schema") != RECONCILIATION_SCHEMA:
            errors.append(
                f"{row.get('id')}: {label}[{index}] must use {RECONCILIATION_SCHEMA}"
            )
            malformed = True
    if malformed:
        return []
    return records


def validate_row_inventory(value: Any, label: str = "ledger rows") -> tuple[list[str], list[dict[str, Any]]]:
    """Validate a complete row inventory before any indexing or filtering."""
    if not isinstance(value, list):
        return [f"{label} must be a list"], []
    errors: list[str] = []
    rows: list[dict[str, Any]] = []
    ids: set[str] = set()
    for index, row in enumerate(value):
        if not isinstance(row, dict):
            errors.append(f"{label}[{index}] must be an object record")
            continue
        row_id = row.get("id")
        if not _string(row_id):
            errors.append(f"{label}[{index}] id must be a non-empty string")
            continue
        if row_id in ids:
            errors.append(f"{label} contains duplicate id {row_id}")
            continue
        ids.add(row_id)
        rows.append(row)
    return errors, rows


def reconciliation_row(row: dict[str, Any], record: dict[str, Any]) -> dict[str, Any]:
    """Scope an already validated singular/plural row to one selected record."""
    return {**{key: value for key, value in row.items() if key != "reconciliations"}, "reconciliation": record}


def validate_languages(value: Any, label: str, errors: list[str]) -> bool:
    """Check language names before any set construction or membership use."""
    if not isinstance(value, list) or not value or not all(_string(item) for item in value):
        errors.append(f"{label} languages must be a non-empty list of unique non-empty strings")
        return False
    if len(set(value)) != len(value):
        errors.append(f"{label} languages must be a non-empty list of unique non-empty strings")
        return False
    return True


def _ids(values: Any, label: str, errors: list[str]) -> dict[str, dict[str, Any]]:
    if not isinstance(values, list):
        errors.append(f"{label} must be a list")
        return {}
    result: dict[str, dict[str, Any]] = {}
    for item in values:
        if not isinstance(item, dict):
            errors.append(f"{label} contains a malformed record")
            continue
        local_id = item.get("local_id")
        if not _string(local_id) or local_id in result:
            errors.append(f"{label} contains a duplicate or missing local_id")
            continue
        result[local_id] = item
    return result


def _reject_fields(record: Any, label: str, fields: Iterable[tuple[str, str]], errors: list[str]) -> None:
    """Reject alternate spellings by presence, without interpreting their value."""
    if isinstance(record, dict):
        for primary, alternate in fields:
            if alternate in record:
                errors.append(f"{label} uses unsupported field {alternate}; use {primary}")


def _validate_canonical_authority(authority: dict[str, Any], errors: list[str]) -> None:
    """Live-v2 record boundaries; submitted outcome stages are a separate schema."""
    _reject_fields(authority, "authority", (
        ("sinks", "sink_registry"), ("evidence", "evidence_registry"),
        ("reasons", "reason_registry"), ("dependencies", "obligations"),
        ("semantic_registry_sha256", "registry_sha256"),
        ("occurrence stages", "outcome_obligations"),
    ), errors)
    reference_fields = (("host_ref", "host_id"), ("source_ref", "source_id"), ("product_ref", "product_id"))
    record_fields = {
        "sinks": (("resolved", "resolved_callee"),),
        "products": (("type", "result_type"), ("producer", "producer_occurrence_id")),
        "occurrences": (("host_ref", "host_id"), ("sink_ref", "sink_id")),
        "producers": (("host_ref", "host_id"), ("source_ref", "source_id")),
        "product_proofs": (("host_ref", "host_id"), ("source_ref", "source_id")),
        "predicates": (("source_ref", "source_id"),),
        "projections": (("source_ref", "source_id"),),
        "external_contracts": (("source_ref", "source_id"),),
        "evidence": (("source_ref", "source_id"), ("product_ref", "product_id")),
        "artifacts": (("product_ref", "product_id"),),
    }
    for registry in (
        "hosts", "sinks", "occurrences", "products", "evidence", "sources", "predicates",
        "guards", "dependencies", "reasons", "content_registry", "projections",
        "derivation_proofs", "producers", "product_proofs", "external_contracts",
        "cross_authority_refs", "artifacts",
    ):
        for index, record in enumerate(_items(authority, registry)):
            label = f"authority {registry}[{index}]"
            _reject_fields(record, label, (("local_id", "id"), *record_fields.get(registry, ())), errors)
            if not isinstance(record, dict):
                continue
            if registry == "hosts" and _member(record.get("kind"), {"virtual", "generated"}):
                _reject_fields(record, label, (("origin", "origin_host"),), errors)
                _reject_fields(record.get("derivation"), f"{label}.derivation", (("host_ref", "host_id"),), errors)
            if registry in {"occurrences", "producers"}:
                for argument_index, argument in enumerate(_items(record, "arguments")):
                    if isinstance(argument, dict):
                        _reject_fields(argument.get("resolution"), f"{label}.arguments[{argument_index}].resolution", reference_fields, errors)
            if registry == "occurrences":
                for stage_index, stage in enumerate(_items(record, "stages")):
                    _reject_fields(stage, f"{label}.stages[{stage_index}]", (("flat predicate_ref/guard_ref", "expectation"),), errors)
            if registry == "evidence":
                for field in ("subject_identity", "artifact_identity", "product_identity", "producer_identity"):
                    _reject_fields(record.get(field), f"{label}.{field}", (("local_id", "id"),), errors)
                for field in ("input_identities", "input_contents"):
                    for identity_index, identity in enumerate(_items(record, field)):
                        _reject_fields(identity, f"{label}.{field}[{identity_index}]", (("local_id", "id"),), errors)


def _authority_ref(value: Any, predicates: set[str]) -> bool:
    return _string(value) and value.startswith("authority:") and value[10:] in predicates


def _trusted_stage_map(occurrence: dict[str, Any], occurrence_id: str, errors: list[str]) -> dict[str, dict[str, Any]]:
    """Validate the complete ID inventory before constructing any trusted map."""
    values = occurrence.get("stages", [])
    if not isinstance(values, list):
        errors.append(f"occurrence {occurrence_id} stages must be a list")
        return {}
    seen: set[str] = set()
    invalid = False
    for stage in values:
        stage_id = stage.get("id") if isinstance(stage, dict) else None
        if not _string(stage_id):
            errors.append(f"occurrence {occurrence_id} has an empty or malformed trusted stage id")
            invalid = True
            continue
        if stage_id in seen:
            errors.append(f"occurrence {occurrence_id} has duplicate trusted stage id {stage_id}")
            invalid = True
        seen.add(stage_id)
    if invalid:
        return {}
    return {stage["id"]: stage for stage in values}


def _obligation_map(authority: dict[str, Any], occurrence_id: str, errors: list[str]) -> dict[str, dict[str, Any]]:
    occurrence = _records(authority, "occurrences").get(occurrence_id)
    stages = _trusted_stage_map(occurrence, occurrence_id, errors) if isinstance(occurrence, dict) else {}
    return {
        stage_id: stage for stage_id, stage in stages.items()
        if stage.get("subject", occurrence_id) == occurrence_id
    }


def _evidence_map(
    authority: dict[str, Any], errors: list[str], resolver: Any = None,
    context_index: dict[tuple[str, str, str], dict[str, Any]] | None = None,
) -> dict[str, dict[str, Any]]:
    records = authority.get("evidence", [])
    result = _ids(records, "authority evidence", errors)
    artifacts = _ids(authority.get("artifacts", []), "authority artifacts", errors)
    product_ids = set(_product_registry(authority, errors))
    artifact_bytes: dict[str, bytes] = {}
    for artifact_id, artifact in artifacts.items():
        raw_artifact, artifact_errors = decode_content(artifact, f"authority artifact {artifact_id}", resolver)
        errors.extend(artifact_errors)
        if raw_artifact is not None:
            artifact_bytes[artifact_id] = raw_artifact
    for evidence_id, evidence in result.items():
        raw, problems = decode_content(evidence, f"authority evidence {evidence_id}", resolver)
        errors.extend(problems)
        if evidence.get("receipt_schema") is not None and evidence.get("kind") != "receipt":
            errors.append(f"authority evidence {evidence_id} receipt schema has a non-receipt kind")
        if evidence.get("kind") == "receipt":
            if evidence.get("receipt_schema") != RECEIPT_SCHEMA:
                errors.append(f"authority evidence {evidence_id} lacks the required receipt schema")
            if raw is not None:
                try:
                    payload = loads_json(raw.decode("utf-8"))
                except DuplicateJsonMember as error:
                    payload = None
                    errors.append(f"authority evidence {evidence_id} receipt: {error}")
                except (UnicodeDecodeError, json.JSONDecodeError):
                    payload = None
                    errors.append(f"authority evidence {evidence_id} receipt bytes are not canonical JSON")
                expected_payload = {
                    key: value
                    for key, value in evidence.items()
                    if key not in {"bytes", "sha256", "encoding", "data", "content_ref"}
                }
                if not isinstance(payload, dict):
                    errors.append(f"authority evidence {evidence_id} receipt payload must be an object")
                elif not _typed_equal(payload, expected_payload):
                    errors.append(f"authority evidence {evidence_id} receipt payload disagrees with its outer identity")
                elif canonical(payload) != raw:
                    errors.append(f"authority evidence {evidence_id} receipt payload is not canonical JSON")
        if evidence.get("trusted") is not True:
            errors.append(f"authority evidence {evidence_id} is not trusted")
        if not _string(evidence.get("tool")) or not _string(evidence.get("subject")) or not _member(evidence.get("phase"), PHASES) or not _member(evidence.get("domain"), DOMAINS) or not _member(evidence.get("actual_verdict"), OBSERVED_VERDICTS):
            errors.append(f"authority evidence {evidence_id} lacks tool/subject/phase identity")
        if not any(_string(evidence.get(field)) for field in ("source_ref", "product_ref", "input_ref")):
            errors.append(f"authority evidence {evidence_id} lacks exact source/product input binding")
        source_ids = {
            str(item.get("local_id"))
            for item in _items(authority, "sources")
            if isinstance(item, dict) and _string(item.get("local_id"))
        }
        identities = evidence.get("input_identities")
        enrolled_inputs: dict[tuple[str, str], dict[str, Any]] = {}
        if isinstance(identities, list) and context_index is not None:
            for identity in identities:
                if not isinstance(identity, dict):
                    continue
                namespace, kind, local_id = identity.get("namespace"), identity.get("kind"), identity.get("local_id")
                record = context_index.get((str(namespace), str(kind), str(local_id)))
                if record is not None:
                    enrolled_inputs[(str(kind), str(local_id))] = record
        for field, allowed in (("source_ref", source_ids), ("product_ref", product_ids), ("input_ref", source_ids | product_ids)):
            value = evidence.get(field)
            # DEF-G-11: fix the qualified-kind set — the old inline literal
            # admitted "host" for every field and let "product"-kind inputs
            # qualify a source_ref.
            qualified_kinds = (
                {"source"} if field == "source_ref"
                else {"product"} if field == "product_ref"
                else {"source", "product"}
            )
            qualified = any(
                local_id == value and kind in qualified_kinds
                for kind, local_id in enrolled_inputs
            )
            if value is not None and (not _string(value) or value not in allowed) and not qualified:
                errors.append(f"authority evidence {evidence_id} names an unknown {field}")
        qualified_source_identity = next((identity for identity in identities if isinstance(identity, dict)
                                          and identity.get("kind") == "source"
                                          and identity.get("local_id") == evidence.get("source_ref")
                                          and identity.get("namespace") != authority.get("authority_id")
                                          and any(key[0] == identity.get("namespace") for key in (context_index or {}))), None) if isinstance(identities, list) else None
        if qualified_source_identity is not None:
            foreign_source = enrolled_inputs.get(("source", str(evidence.get("source_ref"))))
            if foreign_source is None or evidence.get("source_sha256") != foreign_source.get("sha256"):
                errors.append(f"authority evidence {evidence_id} source bytes are not bound")
        elif _string(evidence.get("source_ref")) and evidence.get("source_ref") in source_ids:
            source = next((item for item in _items(authority, "sources") if isinstance(item, dict) and item.get("local_id") == evidence.get("source_ref")), None)
            if not isinstance(source, dict) or not _string(evidence.get("source_sha256")) or evidence.get("source_sha256") != source.get("sha256"):
                errors.append(f"authority evidence {evidence_id} source bytes are not bound")
        elif _string(evidence.get("source_ref")):
            foreign_source = enrolled_inputs.get(("source", str(evidence.get("source_ref"))))
            if foreign_source is None or evidence.get("source_sha256") != foreign_source.get("sha256"):
                errors.append(f"authority evidence {evidence_id} source bytes are not bound")
        if not isinstance(evidence.get("inputs"), list) or not evidence["inputs"] or not all(_string(item) for item in evidence["inputs"]):
            errors.append(f"authority evidence {evidence_id} lacks exact input vector")
        facts = evidence.get("facts")
        if facts is not None:
            if not isinstance(facts, dict) or any(evidence.get(field) != facts.get(field) for field in ("subject", "phase", "domain", "actual_verdict", "tool", "inputs")):
                errors.append(f"authority evidence {evidence_id} facts do not match receipt identity")
        if evidence.get("phase") == "runtime" and _member(evidence.get("actual_verdict"), VERDICTS):
            artifact_identity = evidence.get("artifact_identity")
            artifact_namespace = authority.get("authority_id")
            artifact_ref = evidence.get("artifact_ref")
            if not isinstance(artifact_identity, dict):
                errors.append(f"authority evidence {evidence_id} runtime artifact identity must be an object")
            else:
                identity_namespace = artifact_identity.get("namespace")
                identity_kind = artifact_identity.get("kind")
                identity_local_id = artifact_identity.get("local_id")
                if not _string(identity_namespace) or identity_kind != "artifact" or not _string(identity_local_id):
                    errors.append(f"authority evidence {evidence_id} runtime artifact identity is malformed")
                artifact_namespace = identity_namespace
                artifact_ref = identity_local_id
                if _string(evidence.get("artifact_ref")) and evidence.get("artifact_ref") != artifact_ref:
                    errors.append(f"authority evidence {evidence_id} runtime artifact identity changes artifact_ref")
            artifact_record = None
            if context_index is not None and _string(artifact_namespace) and _string(artifact_ref):
                artifact_record = context_index.get((str(artifact_namespace), "artifact", str(artifact_ref)))
            if artifact_record is None and artifact_namespace == authority.get("authority_id"):
                artifact_record = artifacts.get(str(artifact_ref)) if _string(artifact_ref) else None
            artifact_raw = artifact_bytes.get(str(artifact_ref)) if artifact_namespace == authority.get("authority_id") else None
            if artifact_raw is None and artifact_record is not None:
                artifact_resolver = resolver
                decode_errors: list[str] = []
                if isinstance(artifact_record.get("content_ref"), str) and context_index is not None:
                    owner_content = context_index.get((str(artifact_namespace), "content", artifact_record["content_ref"]))
                    if isinstance(owner_content, dict):
                        artifact_raw, decode_errors = decode_content(owner_content, f"authority content {artifact_record['content_ref']}", resolver)
                if artifact_raw is None:
                    artifact_raw, record_errors = decode_content(artifact_record, f"authority artifact {artifact_ref}", artifact_resolver)
                    if artifact_raw is not None:
                        decode_errors = []
                if artifact_raw is None and decode_errors:
                    # DEF-G-11: propagate the decode failure — the previous
                    # code dropped the errors and let the
                    # sha256(artifact_raw or b"") fallback below bind empty
                    # bytes (fail-open for a digest of b"").
                    errors.extend(decode_errors)
            if artifact_record is None or not _string(artifact_ref):
                errors.append(f"authority evidence {evidence_id} runtime artifact is not trusted")
            elif not isinstance(evidence.get("artifact_sha256"), str) or evidence.get("artifact_sha256") != sha256(artifact_raw or b""):
                errors.append(f"authority evidence {evidence_id} runtime artifact bytes are not bound")
        if _member(evidence.get("actual_verdict"), VERDICTS) and evidence.get("phase") == "runtime":
            if not _string(evidence.get("artifact_ref")) or not isinstance(evidence.get("runtime_vector"), dict) or not evidence.get("runtime_vector"):
                errors.append(f"authority evidence {evidence_id} runtime rejection lacks artifact/vector proof")
            elif _string(evidence.get("artifact_ref")) and evidence.get("artifact_ref") not in artifacts:
                # A qualified runtime input may resolve its artifact in an
                # enrolled peer; the runtime vector performs that binding.
                if not isinstance(evidence.get("artifact_identity"), dict):
                    errors.append(f"authority evidence {evidence_id} runtime artifact is not trusted")
        if "input_contents" in evidence:
            input_contents = evidence.get("input_contents")
            if not isinstance(input_contents, list) or not input_contents:
                errors.append(f"authority evidence {evidence_id} input_contents must be a non-empty list")
            elif any(not isinstance(item, dict) for item in input_contents):
                errors.append(f"authority evidence {evidence_id} input_contents contains a malformed record")
        if raw is None:
            continue
        # The content record itself is the accepted receipt identity.  A
        # candidate cannot turn a guessed path into a trusted receipt.
        if evidence.get("sha256") != sha256(raw):
            errors.append(f"authority evidence {evidence_id} bytes are not immutable")
    return result


def _validate_observation_inputs(
    evidence: dict[str, Any], occurrence: dict[str, Any], authority: dict[str, Any],
    context_index: dict[tuple[str, str, str], dict[str, Any]], resolver: Any,
    errors: list[str], label: str,
) -> None:
    """Bind observed receipt selectors and materialized input bytes to a call."""
    arguments = occurrence.get("arguments")
    if not isinstance(arguments, list):
        return
    selectors = {
        "source": "source_ref", "product": "product_ref", "host": "host_ref",
        "external": "contract_ref",
    }
    expected: list[dict[str, Any]] = []
    for argument in arguments:
        if not isinstance(argument, dict) or not isinstance(argument.get("resolution"), dict):
            continue
        resolution = argument["resolution"]
        kind = resolution.get("kind")
        if not _member(kind, set(selectors)):
            continue
        reference = resolution.get(selectors[kind])
        namespace = _resolved_authority(resolution, authority.get("authority_id"))
        expected.append({
            "index": argument.get("index"), "role": argument.get("role"),
            "namespace": namespace, "kind": kind, "local_id": reference,
        })
    identities = evidence.get("input_identities")
    if not _typed_equal(identities, [{key: item[key] for key in ("namespace", "kind", "local_id")} for item in expected]):
        errors.append(f"{label} receipt input identities do not match trusted arguments")
    inputs = evidence.get("inputs")
    expected_inputs = [item["local_id"] for item in expected]
    if not _typed_equal(inputs, expected_inputs):
        errors.append(f"{label} evidence inputs do not match trusted occurrence arguments")

    def matching(field: str) -> list[dict[str, Any]]:
        value = evidence.get(field)
        return [item for item in expected if item["local_id"] == value]

    for field in ("source_ref", "product_ref", "input_ref"):
        if field not in evidence:
            continue
        matches = matching(field)
        if len(matches) != 1:
            errors.append(f"{label} {field} is not bound to one trusted input")
            continue
        expected_kind = "source" if field == "source_ref" else "product" if field == "product_ref" else matches[0]["kind"]
        if field != "input_ref" and matches[0]["kind"] != expected_kind:
            errors.append(f"{label} {field} changes the trusted input kind")

    materialized = [item for item in expected if item["kind"] in {"source", "host"}]
    resolved: list[tuple[dict[str, Any], dict[str, Any] | None, bytes | None]] = []
    for item in materialized:
        target = context_index.get((str(item["namespace"]), str(item["kind"]), str(item["local_id"])))
        if target is None and item["namespace"] == authority.get("authority_id"):
            registry = {"source": "sources", "host": "hosts"}[item["kind"]]
            target = _records(authority, registry).get(str(item["local_id"]))
        if target is None:
            errors.append(f"{label} input {item['local_id']} is not enrolled in its namespace")
            resolved.append((item, None, None))
            continue
        target_resolver = resolver
        content_ref = target.get("content_ref")
        if _string(content_ref):
            reference_record = context_index.get((str(item["namespace"]), "content", content_ref))
            if reference_record is not None:
                reference_raw, reference_errors = decode_content(
                    reference_record, f"{label} content {content_ref}", resolver,
                )
                errors.extend(reference_errors)
                if reference_raw is not None:
                    target_resolver = {content_ref: reference_raw}
        raw, content_errors = decode_content(target, f"{label} input {item['local_id']}", target_resolver)
        errors.extend(content_errors)
        resolved.append((item, target, raw))

    input_contents = evidence.get("input_contents")
    if "input_contents" in evidence:
        if not isinstance(input_contents, list) or len(input_contents) != len(materialized):
            errors.append(f"{label} input_contents does not exactly cover materialized inputs")
        else:
            for expected_item, actual_item, (_, target, raw) in zip(materialized, input_contents, resolved):
                if not isinstance(actual_item, dict):
                    continue
                for field in ("index", "role", "namespace", "kind", "local_id"):
                    if field not in actual_item or actual_item.get(field) != expected_item.get(field) or (field == "index" and not _integer(actual_item.get(field))):
                        errors.append(f"{label} input_contents changes {field}")
                if not _integer(actual_item.get("bytes")):
                    errors.append(f"{label} input_contents bytes must be an integer")
                if target is None:
                    continue
                if actual_item.get("bytes") != target.get("bytes") or actual_item.get("sha256") != target.get("sha256"):
                    errors.append(f"{label} input_contents changes enrolled content identity")
                if raw is not None and (actual_item.get("bytes") != len(raw) or actual_item.get("sha256") != sha256(raw)):
                    errors.append(f"{label} input_contents bytes are not bound")
    for field, compatibility_hash, kind in (
        ("source_ref", "source_sha256", "source"),
        ("input_ref", "input_sha256", "host"),
    ):
        reference = evidence.get(field)
        if field not in evidence or not _string(reference):
            continue
        selected = next(((item, target) for item, target, _raw in resolved if item["kind"] == kind and item["local_id"] == reference), None)
        if selected is not None and selected[1] is not None and evidence.get(compatibility_hash) != selected[1].get("sha256"):
            errors.append(f"{label} {compatibility_hash} disagrees with input_contents")
    if "input_contents" not in evidence and len(materialized) > 1:
        errors.append(f"{label} multiple materialized inputs require input_contents")

    if len(materialized) == 1 and "input_contents" not in evidence:
        item, target, raw = resolved[0]
        if target is None:
            return
        if item["kind"] == "source":
            if evidence.get("source_ref") != item["local_id"] or evidence.get("source_sha256") != target.get("sha256"):
                errors.append(f"{label} source bytes are not bound")
        elif item["kind"] == "host":
            if evidence.get("input_ref") != item["local_id"] or evidence.get("input_sha256") != target.get("sha256"):
                errors.append(f"{label} host bytes are not bound")


def _owned_dependencies(
    authority: dict[str, Any],
    dependency_records: dict[str, dict[str, Any]] | None = None,
) -> set[str]:
    if dependency_records is None:
        _, dependency_records = _dependency_registry(authority)
    return set(dependency_records)


def _reason_registry(
    authority: dict[str, Any], errors: list[str],
) -> dict[str, dict[str, Any]]:
    """Validate the complete reason inventory before constructing its map."""
    return _ids(authority.get("reasons", []), "authority reasons", errors)


def _records(authority: dict[str, Any], key: str) -> dict[str, dict[str, Any]]:
    values = authority.get(key, [])
    if not isinstance(values, list):
        return {}
    return {
        str(item.get("local_id")): item
        for item in values
        if isinstance(item, dict) and _string(item.get("local_id"))
    }


def _product_registry(authority: dict[str, Any], errors: list[str]) -> dict[str, dict[str, Any]]:
    """Validate the sole product registry spelling before any consumer iterates it."""
    if "typed_products" in authority:
        errors.append("authority uses unsupported product registry spelling typed_products; use products")
    return _ids(authority.get("products", []), "authority products", errors)


def _dependency_registry(
    authority: dict[str, Any], errors: list[str] | None = None,
) -> tuple[list[Any], dict[str, dict[str, Any]]]:
    """Select and validate the one supported dependency registry."""
    values = authority.get("dependencies", [])
    if not isinstance(values, list):
        if errors is not None:
            errors.append("authority dependency registry must be a list")
        return [], {}
    local_errors: list[str] = []
    result = _ids(values, "authority dependencies", local_errors)
    if errors is not None:
        errors.extend(local_errors)
    return values, result


def _items(authority: dict[str, Any], key: str) -> list[Any]:
    """Safely iterate a registry even when candidate JSON has a bad shape."""
    value = authority.get(key, [])
    return value if isinstance(value, list) else []


def _validate_dependency_bindings(
    authority: dict[str, Any],
    occurrences: dict[str, dict[str, Any]],
    evidence: dict[str, dict[str, Any]],
    errors: list[str],
    dependency_records: dict[str, dict[str, Any]] | None = None,
    reason_records: dict[str, dict[str, Any]] | None = None,
) -> None:
    """Require each open obligation to identify its exact scope and owner."""
    if dependency_records is None:
        _, dependency_records = _dependency_registry(authority, errors)
    dependencies = dependency_records
    for dependency_id, dependency in dependencies.items():
        required = ("owner", "work_package", "row_id", "subject", "stage_id", "phase", "evidence_refs", "closure")
        for field in required:
            if field not in dependency:
                errors.append(f"dependency {dependency_id} lacks {field} binding")
        if not all(_string(dependency.get(field)) for field in ("owner", "work_package", "row_id", "subject", "stage_id", "phase", "closure")):
            errors.append(f"dependency {dependency_id} has an empty or malformed binding")
            continue
        subject = dependency["subject"]
        occurrence = occurrences.get(subject)
        if occurrence is None:
            errors.append(f"dependency {dependency_id} names an unknown subject")
            continue
        non_invocation = occurrence.get("non_invocation") is True or occurrence.get("classification") == "not-applicable"
        if dependency["row_id"] != occurrence.get("row_id"):
            errors.append(f"dependency {dependency_id} is bound to the wrong row")
        stages = _trusted_stage_map(occurrence, subject, errors)
        stage = stages.get(dependency["stage_id"])
        trusted_domain = None
        if not isinstance(stage, dict):
            errors.append(f"dependency {dependency_id} names an unknown stage")
        else:
            if dependency["phase"] != stage.get("phase"):
                errors.append(f"dependency {dependency_id} changes the trusted phase")
            trusted_domain = stage.get("domain")
            if "domain" in dependency:
                if not _string(dependency.get("domain")):
                    errors.append(f"dependency {dependency_id} has an empty or malformed domain")
                elif dependency.get("domain") != stage.get("domain"):
                    errors.append(f"dependency {dependency_id} changes the trusted domain")
        if not _member(dependency["phase"], PHASES):
            errors.append(f"dependency {dependency_id} has an invalid phase")
        if not _member(dependency["closure"], {"open", "closed"}):
            errors.append(f"dependency {dependency_id} has an invalid closure")
        dependency_kind = dependency.get("kind")
        if "kind" in dependency and not _string(dependency_kind):
            errors.append(f"dependency {dependency_id} has an empty or malformed kind")
        elif dependency_kind is not None and dependency_kind not in {"execution", "analysis", "provenance", "classification"}:
            errors.append(f"dependency {dependency_id} has an unsupported kind")
        elif dependency_kind == "classification" and not non_invocation:
            errors.append(f"dependency {dependency_id} classification is only valid for non-invocation")
        refs = dependency.get("evidence_refs")
        if not isinstance(refs, list) or not all(_string(ref) and ref in evidence for ref in refs):
            errors.append(f"dependency {dependency_id} has untrusted evidence bindings")
        else:
            for ref in refs:
                receipt = evidence.get(ref)
                if isinstance(receipt, dict) and (
                    receipt.get("subject") != dependency.get("subject")
                    or receipt.get("phase") != dependency.get("phase")
                    or receipt.get("domain") != (dependency.get("domain") if _string(dependency.get("domain")) else trusted_domain)
                ):
                    errors.append(f"dependency {dependency_id} evidence {ref} changes subject or phase")
                if isinstance(receipt, dict) and _member(dependency_kind, {"analysis", "provenance"}) and receipt.get("kind") == "receipt":
                    errors.append(f"dependency {dependency_id} cannot close {dependency_kind} with an execution receipt")
                if isinstance(receipt, dict):
                    evidence_kind = receipt.get("kind")
                    if dependency_kind == "classification" and evidence_kind != "classification":
                        errors.append(f"dependency {dependency_id} classification needs classification evidence")
                    elif dependency_kind == "execution" and not (non_invocation and evidence_kind == "classification") and evidence_kind != "receipt":
                        errors.append(f"dependency {dependency_id} execution needs execution receipt evidence")
                    elif _member(dependency_kind, {"analysis", "provenance"}) and (
                        not _string(evidence_kind) or evidence_kind != dependency_kind
                    ):
                        errors.append(f"dependency {dependency_id} {dependency_kind} needs matching evidence")
        if dependency["closure"] == "open" and refs:
            errors.append(f"dependency {dependency_id} open closure has evidence")
        if dependency["closure"] == "closed" and not refs:
            errors.append(f"dependency {dependency_id} closed closure lacks evidence")

    if reason_records is None:
        reason_records = _reason_registry(authority, errors)
    reasons = reason_records
    for reason_id, reason in reasons.items():
        if "dependency_id" in reason and (not _string(reason.get("dependency_id")) or reason.get("dependency_id") not in dependencies):
            errors.append(f"reason {reason_id} names an unknown dependency")


def validate_outcomes(
    outcomes: Any,
    authority: dict[str, Any],
    *,
    occurrence_id: str = "call-1",
    final: bool = False,
    row_disposition: str | None = None,
    _context_index: dict[tuple[str, str, str], dict[str, Any]] | None = None,
) -> list[str]:
    errors: list[str] = []
    if not isinstance(outcomes, dict) or outcomes.get("schema") != OUTCOMES_SCHEMA:
        return ["outcomes must use cabol.family.outcomes/v2"]
    stages = outcomes.get("stages")
    if not isinstance(stages, list) or not stages:
        return ["outcomes.stages must be a non-empty list"]
    _validate_canonical_authority(authority, errors)
    occurrence_errors: list[str] = []
    _ids(authority.get("occurrences"), "authority occurrences", occurrence_errors)
    if occurrence_errors:
        return [*errors, *occurrence_errors]
    obligations = _obligation_map(authority, occurrence_id, errors)
    predicate_records = _ids(authority.get("predicates", []), "authority predicates", errors)
    predicates = set(predicate_records)
    for predicate in _items(authority, "predicates"):
        if not isinstance(predicate, dict):
            errors.append("authority predicates contain a malformed record")
            continue
        predicate_subject = predicate.get("subject")
        subject_record = next((item for item in _items(authority, "occurrences") if isinstance(item, dict) and item.get("local_id") == predicate_subject), None)
        predicate_allowed = VERDICTS | ({"not-applicable"} if isinstance(subject_record, dict) and (subject_record.get("non_invocation") is True or subject_record.get("classification") == "not-applicable") else set())
        if not _member(predicate.get("verdict"), predicate_allowed) or not _string(predicate_subject) or not _member(predicate.get("phase"), PHASES) or not _member(predicate.get("domain"), DOMAINS):
            errors.append(f"predicate {predicate.get('local_id', '<unknown>')} lacks semantic binding")
        guard = predicate.get("guard")
        if guard is not None and not _string(guard):
            errors.append(f"predicate {predicate.get('local_id', '<unknown>')} has an invalid guard")
    if _context_index is None:
        _context_index = _context_records({str(authority.get("authority_id")): authority})
    content_resolver = _content_resolver(authority, errors)
    evidence = _evidence_map(authority, errors, content_resolver, _context_index)
    _, dependency_records = _dependency_registry(authority, errors)
    owned_dependencies = _owned_dependencies(authority, dependency_records)
    reason_records = _reason_registry(authority, errors)
    reason_ids = set(reason_records)
    guard_ids = {
        str(item.get("local_id"))
        for item in _items(authority, "guards")
        if isinstance(item, dict) and _string(item.get("local_id"))
    }
    seen: set[str] = set()
    for stage in stages:
        if not isinstance(stage, dict):
            errors.append("outcomes stage is malformed")
            continue
        stage_id = stage.get("id")
        if not _string(stage_id) or stage_id in seen:
            errors.append("outcomes stages have duplicate or missing ids")
            continue
        seen.add(stage_id)
        obligation = obligations.get(stage_id)
        if obligation is None:
            errors.append(f"outcomes stage {stage_id} is not a trusted obligation")
        else:
            for field in ("phase", "domain"):
                if stage.get(field) != obligation.get(field):
                    errors.append(f"outcomes stage {stage_id} changes trusted {field}")
            if obligation.get("subject", occurrence_id) != occurrence_id:
                errors.append(f"outcomes stage {stage_id} has a foreign subject")
            if "subject" in stage and stage.get("subject") != obligation.get("subject", occurrence_id):
                errors.append(f"outcomes stage {stage_id} changes trusted subject")
            trusted_predicate = obligation.get("predicate_ref")
            candidate_expectation = stage.get("expectation")
            if trusted_predicate is not None and isinstance(candidate_expectation, dict) and candidate_expectation.get("state") == "specified" and candidate_expectation.get("predicate_ref") != trusted_predicate:
                errors.append(f"outcomes stage {stage_id} changes trusted predicate")
            trusted_guard = obligation.get("guard_ref")
            if trusted_guard is not None and (not isinstance(candidate_expectation, dict) or candidate_expectation.get("guard_ref") != trusted_guard):
                errors.append(f"outcomes stage {stage_id} changes trusted guard")
        if not _member(stage.get("phase"), PHASES):
            errors.append(f"outcomes stage {stage_id} has invalid phase")
        if not _member(stage.get("domain"), DOMAINS):
            errors.append(f"outcomes stage {stage_id} has invalid domain")
        expectation = stage.get("expectation")
        if not isinstance(expectation, dict):
            errors.append(f"outcomes stage {stage_id} has no expectation")
        elif expectation.get("state") == "specified":
            allowed_expectations = VERDICTS | ({"not-applicable"} if isinstance(obligation, dict) and (obligation.get("non_invocation") is True or obligation.get("classification") == "not-applicable") else set())
            if not _member(expectation.get("verdict"), allowed_expectations):
                errors.append(f"outcomes stage {stage_id} specified expectation has no verdict")
            if not _authority_ref(expectation.get("predicate_ref"), predicates):
                errors.append(f"outcomes stage {stage_id} has no authority-bound predicate")
            else:
                predicate = next((item for item in _items(authority, "predicates") if isinstance(item, dict) and item.get("local_id") == expectation["predicate_ref"][10:]), None)
                if isinstance(predicate, dict):
                    if not _string(predicate.get("source_ref")) and not isinstance(predicate.get("evidence_refs"), list):
                        errors.append(f"outcomes stage {stage_id} predicate has no source-backed assertion")
                    if _string(predicate.get("source_ref")):
                        source_ids = {
                            str(item.get("local_id"))
                            for item in _items(authority, "sources")
                            if isinstance(item, dict)
                        }
                        if predicate["source_ref"] not in source_ids:
                            errors.append(f"outcomes stage {stage_id} predicate source is not trusted")
                    for field in ("subject", "phase", "domain", "verdict"):
                        expected_value = predicate.get(field)
                        actual_value = {"subject": occurrence_id, "phase": stage.get("phase"), "domain": stage.get("domain"), "verdict": expectation.get("verdict")}.get(field)
                        if expected_value is not None and expected_value != actual_value:
                            errors.append(f"outcomes stage {stage_id} predicate {field} does not match")
            if "reason_ref" in expectation or "dependency_id" in expectation:
                errors.append(f"outcomes stage {stage_id} specified expectation has unknown fields")
        elif expectation.get("state") == "unknown":
            if not _string(expectation.get("reason_ref")) or not _string(expectation.get("dependency_id")):
                errors.append(f"outcomes stage {stage_id} unknown expectation lacks reason/dependency")
            if "verdict" in expectation or "predicate_ref" in expectation:
                errors.append(f"outcomes stage {stage_id} unknown expectation contains a verdict/predicate")
            dependency_id = expectation.get("dependency_id")
            dependency = dependency_records.get(dependency_id) if _string(dependency_id) else None
            if isinstance(dependency, dict):
                if dependency.get("subject") != occurrence_id or dependency.get("stage_id") != stage_id:
                    errors.append(f"outcomes stage {stage_id} unknown expectation uses a foreign dependency")
                if isinstance(obligation, dict) and dependency.get("row_id") != next((item.get("row_id") for item in _items(authority, "occurrences") if isinstance(item, dict) and item.get("local_id") == occurrence_id), None):
                    errors.append(f"outcomes stage {stage_id} unknown expectation changes the trusted row")
            reason_ref = expectation.get("reason_ref")
            reason = reason_records.get(reason_ref) if _string(reason_ref) else None
            if not isinstance(reason, dict):
                errors.append(f"outcomes stage {stage_id} names an unknown reason")
            elif reason.get("dependency_id") != expectation.get("dependency_id"):
                errors.append(f"outcomes stage {stage_id} reason is not bound to its dependency")
        else:
            errors.append(f"outcomes stage {stage_id} has invalid expectation state")
        if isinstance(expectation, dict):
            guard_ref = expectation.get("guard_ref")
            if guard_ref is not None and (not _string(guard_ref) or guard_ref not in guard_ids):
                errors.append(f"outcomes stage {stage_id} names an unknown guard")
            elif guard_ref is not None:
                guard = next((item for item in _items(authority, "guards") or [] if isinstance(item, dict) and item.get("local_id") == guard_ref), None)
                if isinstance(guard, dict) and (guard.get("subject") != occurrence_id or guard.get("phase") != stage.get("phase") or guard.get("domain") != stage.get("domain")):
                    errors.append(f"outcomes stage {stage_id} guard is bound to a different operation")
            for key in ("dependency_id",):
                dependency_id = expectation.get(key)
                if dependency_id is not None and (not _string(dependency_id) or dependency_id not in owned_dependencies):
                    errors.append(f"outcomes stage {stage_id} names an unowned dependency")
            reason_ref = expectation.get("reason_ref")
            if reason_ref is not None and (not _string(reason_ref) or reason_ref not in reason_ids):
                errors.append(f"outcomes stage {stage_id} names an unknown reason")
        observation = stage.get("observation")
        if not isinstance(observation, dict):
            errors.append(f"outcomes stage {stage_id} has no observation")
        elif observation.get("state") == "observed":
            if observation.get("authority_id") is not None and observation.get("authority_id") != authority.get("authority_id"):
                errors.append(f"outcomes stage {stage_id} observation names a foreign authority")
            if not _member(observation.get("actual_verdict"), OBSERVED_VERDICTS):
                errors.append(f"outcomes stage {stage_id} observed result has no actual verdict")
            occurrence = next((item for item in _items(authority, "occurrences") if isinstance(item, dict) and item.get("local_id") == occurrence_id), {})
            non_invocation = isinstance(occurrence, dict) and (occurrence.get("non_invocation") is True or occurrence.get("classification") == "not-applicable")
            if observation.get("actual_verdict") == "not-applicable" and not non_invocation:
                errors.append(f"outcomes stage {stage_id} non-applicability is not authority-backed")
            if "dependency_id" in observation:
                observation_dependency_id = observation.get("dependency_id")
                if not _string(observation_dependency_id):
                    errors.append(f"outcomes stage {stage_id} observed result has a malformed dependency")
                else:
                    dependency = dependency_records.get(observation_dependency_id)
                    if not isinstance(dependency, dict) or dependency.get("subject") != occurrence_id or dependency.get("stage_id") != stage_id:
                        errors.append(f"outcomes stage {stage_id} observed result has an untrusted dependency")
            refs = observation.get("evidence_refs")
            if not isinstance(refs, list) or not refs:
                errors.append(f"outcomes stage {stage_id} observed result has no evidence")
            else:
                for ref in refs:
                    if not _string(ref) or ref not in evidence:
                        errors.append(f"outcomes stage {stage_id} has untrusted evidence reference {ref}")
                        continue
                    elif evidence[ref].get("subject") != occurrence_id or evidence[ref].get("phase") != stage.get("phase") or evidence[ref].get("domain") != stage.get("domain") or evidence[ref].get("actual_verdict") != observation.get("actual_verdict"):
                        errors.append(f"outcomes stage {stage_id} evidence identity does not match subject/phase")
                    elif not isinstance(evidence[ref].get("inputs"), list) or not evidence[ref].get("inputs"):
                        errors.append(f"outcomes stage {stage_id} evidence has no exact input vector")
                    else:
                        occurrence = next((item for item in _items(authority, "occurrences") if isinstance(item, dict) and item.get("local_id") == occurrence_id), {})
                        occurrence_arguments = occurrence.get("arguments", []) if isinstance(occurrence.get("arguments", []), list) else []
                        if observation.get("actual_verdict") != "not-applicable":
                            if evidence[ref].get("kind") != "receipt" or evidence[ref].get("receipt_schema") != RECEIPT_SCHEMA:
                                errors.append(f"outcomes stage {stage_id} execution observation lacks a versioned receipt")
                            expected_subject = {"namespace": authority.get("authority_id"), "kind": "occurrence", "local_id": occurrence_id}
                            if not _typed_equal(evidence[ref].get("subject_identity"), expected_subject):
                                errors.append(f"outcomes stage {stage_id} receipt subject identity is not trusted")
                        if observation.get("actual_verdict") != "not-applicable":
                            expected_identities = []
                            for argument in occurrence_arguments:
                                resolution = argument.get("resolution") if isinstance(argument, dict) else None
                                if not isinstance(resolution, dict) or not _member(resolution.get("kind"), {"source", "product", "host", "external"}):
                                    continue
                                kind = str(resolution["kind"])
                                reference = resolution.get({"source": "source_ref", "product": "product_ref", "host": "host_ref", "external": "contract_ref"}[kind])
                                expected_identities.append({"namespace": _resolved_authority(resolution, authority.get("authority_id")), "kind": kind, "local_id": reference})
                            if not _typed_equal(evidence[ref].get("input_identities"), expected_identities):
                                errors.append(f"outcomes stage {stage_id} receipt input identities do not match trusted arguments")
                        if evidence[ref].get("authority_id") is not None and evidence[ref].get("authority_id") != authority.get("authority_id"):
                            errors.append(f"outcomes stage {stage_id} evidence names a foreign authority")
                        trusted_tool = obligation.get("tool") if isinstance(obligation, dict) else None
                        if trusted_tool is not None and evidence[ref].get("tool") != trusted_tool:
                            errors.append(f"outcomes stage {stage_id} evidence tool does not match trusted obligation")
                        expected_inputs = [
                            resolution.get({"source": "source_ref", "product": "product_ref", "host": "host_ref", "external": "contract_ref"}[resolution.get("kind")])
                            for argument in occurrence_arguments
                            if isinstance(argument, dict) and isinstance((resolution := argument.get("resolution")), dict)
                            and _member(resolution.get("kind"), {"source", "product", "host", "external"})
                        ]
                        if expected_inputs and not _typed_equal(evidence[ref].get("inputs"), expected_inputs):
                            errors.append(f"outcomes stage {stage_id} evidence inputs do not match trusted occurrence arguments")
                        expected_source = evidence[ref].get("source_ref")
                        expected_product = evidence[ref].get("product_ref")
                        if expected_source is not None and expected_source not in expected_inputs:
                            errors.append(f"outcomes stage {stage_id} evidence source does not match trusted inputs")
                        if expected_product is not None and expected_product not in expected_inputs:
                            errors.append(f"outcomes stage {stage_id} evidence product does not match trusted inputs")
                        if observation.get("actual_verdict") != "not-applicable":
                            _validate_observation_inputs(
                                evidence[ref], occurrence, authority, _context_index,
                                content_resolver, errors, f"outcomes stage {stage_id}",
                            )
                        if stage.get("phase") == "runtime" and observation.get("actual_verdict") != "not-applicable":
                            runtime_vector = evidence[ref].get("runtime_vector")
                            if not isinstance(runtime_vector, dict) or not isinstance(runtime_vector.get("arguments"), list):
                                errors.append(f"outcomes stage {stage_id} runtime receipt lacks an ordered argument vector")
                            else:
                                products = _records(authority, "products")
                                sources = _records(authority, "sources")
                                occurrences = _records(authority, "occurrences")
                                sinks = _records(authority, "sinks")
                                expected_vector = []
                                expected_artifacts = []
                                expected_artifact_hashes = []
                                expected_product_roles = []
                                expected_input_roles = []
                                expected_artifact_identities = []
                                expected_product_identities = []
                                expected_producer_identities = []
                                for argument in occurrence_arguments:
                                    resolution = argument.get("resolution") if isinstance(argument, dict) else None
                                    if not isinstance(resolution, dict):
                                        continue
                                    kind = resolution.get("kind")
                                    if kind == "product":
                                        reference = resolution.get("product_ref")
                                        product_namespace = str(_resolved_authority(resolution, authority.get("authority_id")))
                                        product = _context_index.get((product_namespace, "product", str(reference))) if _context_index is not None and _string(reference) else None
                                        if product is None and product_namespace == authority.get("authority_id"):
                                            product = products.get(reference) if _string(reference) else None
                                        if not isinstance(product, dict):
                                            continue
                                        product_hash = product.get("output_sha256")
                                        artifact_ref = product.get("artifact_ref")
                                        if _string(artifact_ref):
                                            expected_product_roles.append(reference)
                                            expected_artifacts.append(artifact_ref)
                                            expected_artifact_identities.append({"namespace": product_namespace, "kind": "artifact", "local_id": artifact_ref})
                                            expected_product_identities.append({"namespace": product_namespace, "kind": "product", "local_id": reference})
                                            artifact = _context_index.get((product_namespace, "artifact", artifact_ref)) if _context_index is not None else None
                                            if artifact is None and product_namespace == authority.get("authority_id"):
                                                artifact = _records(authority, "artifacts").get(artifact_ref)
                                            if isinstance(artifact, dict):
                                                if artifact.get("product_ref") != reference or artifact.get("type") != product.get("type"):
                                                    errors.append(f"outcomes stage {stage_id} runtime artifact is not bound to its product")
                                                product_hash = artifact.get("sha256")
                                                expected_artifact_hashes.append(product_hash)
                                                if product.get("output_sha256") is not None and product.get("output_sha256") != product_hash:
                                                    errors.append(f"outcomes stage {stage_id} runtime product output hash is not bound")
                                            else:
                                                errors.append(f"outcomes stage {stage_id} runtime artifact is not enrolled")
                                            producer_id = product.get("producer")
                                            expected_producer_identities.append({"namespace": product_namespace, "kind": "occurrence", "local_id": producer_id})
                                            producer = _context_index.get((product_namespace, "occurrence", str(producer_id))) if _context_index is not None and _string(producer_id) else None
                                            if producer is None and product_namespace == authority.get("authority_id"):
                                                producer = occurrences.get(producer_id) if _string(producer_id) else None
                                            producer_sink = None
                                            if isinstance(producer, dict):
                                                producer_sink_id = producer.get("sink_ref")
                                                producer_sink = _context_index.get((product_namespace, "sink", str(producer_sink_id))) if _context_index is not None and _string(producer_sink_id) else None
                                                if producer_sink is None and product_namespace == authority.get("authority_id"):
                                                    producer_sink = sinks.get(producer_sink_id) if _string(producer_sink_id) else None
                                            if not isinstance(producer, dict) or not isinstance(producer_sink, dict) or producer_sink.get("result_type") != product.get("type"):
                                                errors.append(f"outcomes stage {stage_id} runtime product producer is not a typed compile result")
                                        else:
                                            expected_input_roles.append(reference)
                                        if product_hash is None and isinstance(product.get("direct_construction"), dict):
                                            proof_ref = product["direct_construction"].get("proof_ref")
                                            proof = None
                                            if not _string(proof_ref):
                                                errors.append(f"outcomes stage {stage_id} runtime product {reference} direct construction proof_ref is malformed")
                                            else:
                                                proof = _context_index.get((product_namespace, "product-proof", proof_ref)) if _context_index is not None else None
                                                if proof is None and product_namespace == authority.get("authority_id"):
                                                    proof = _records(authority, "product_proofs").get(proof_ref)
                                            if isinstance(proof, dict):
                                                product_hash = proof.get("output_sha256")
                                        expected_vector.append({"index": argument.get("index"), "namespace": product_namespace, "kind": "product", "type": product.get("type"), "ref": reference, "sha256": product_hash})
                                    elif kind == "source":
                                        reference = resolution.get("source_ref")
                                        source_namespace = str(_resolved_authority(resolution, authority.get("authority_id")))
                                        source = _context_index.get((source_namespace, "source", str(reference))) if _context_index is not None else None
                                        if source is None and source_namespace == authority.get("authority_id") and _string(reference):
                                            source = sources.get(reference)
                                        if isinstance(source, dict):
                                            expected_vector.append({"index": argument.get("index"), "namespace": source_namespace, "kind": "source", "type": argument.get("type"), "ref": reference, "sha256": source.get("sha256")})
                                if (
                                    not all(isinstance(item, dict) and _integer(item.get("index")) for item in runtime_vector["arguments"])
                                    or not _typed_equal(runtime_vector["arguments"], expected_vector)
                                ):
                                    errors.append(f"outcomes stage {stage_id} runtime argument vector is not trusted")
                                if len(expected_artifacts) != 1 or evidence[ref].get("artifact_ref") != expected_artifacts[0]:
                                    errors.append(f"outcomes stage {stage_id} runtime artifact does not name the compiled product")
                                if len(expected_artifact_hashes) == 1 and evidence[ref].get("artifact_sha256") != expected_artifact_hashes[0]:
                                    errors.append(f"outcomes stage {stage_id} runtime artifact hash is not trusted")
                                if len(expected_artifact_identities) == 1 and not _typed_equal(evidence[ref].get("artifact_identity"), expected_artifact_identities[0]):
                                    errors.append(f"outcomes stage {stage_id} runtime artifact identity is not trusted")
                                if len(expected_product_identities) == 1 and not _typed_equal(evidence[ref].get("product_identity"), expected_product_identities[0]):
                                    errors.append(f"outcomes stage {stage_id} runtime product identity is not trusted")
                                if len(expected_producer_identities) == 1 and not _typed_equal(evidence[ref].get("producer_identity"), expected_producer_identities[0]):
                                    errors.append(f"outcomes stage {stage_id} runtime producer identity is not trusted")
                                if len(expected_product_roles) != 1 or evidence[ref].get("product_ref") != expected_product_roles[0]:
                                    errors.append(f"outcomes stage {stage_id} runtime receipt product role is not trusted")
                                # The ordered vector is authoritative for zero or
                                # multiple non-artifact inputs.  ``input_ref`` is
                                # an optional compatibility assertion for the
                                # historical single-input shape.
                                if "input_ref" in evidence[ref] and (
                                    len(expected_input_roles) != 1
                                    or evidence[ref].get("input_ref") != expected_input_roles[0]
                                ):
                                    errors.append(f"outcomes stage {stage_id} runtime receipt input role is not trusted")
                                sink_ref = occurrence.get("sink_ref") if isinstance(occurrence, dict) else None
                                sink = _records(authority, "sinks").get(sink_ref) if _string(sink_ref) else None
                                expected_result = {"namespace": authority.get("authority_id"), "kind": "execution-result", "type": sink.get("result_type") if isinstance(sink, dict) else None, "disposition": observation.get("actual_verdict")}
                                if not _typed_equal(runtime_vector.get("result"), expected_result):
                                    errors.append(f"outcomes stage {stage_id} runtime result identity is not trusted")
                    if observation.get("actual_verdict") == "not-applicable" and evidence[ref].get("kind") != "classification":
                        errors.append(f"outcomes stage {stage_id} non-applicability requires classification evidence")
            if final and isinstance(expectation, dict) and observation.get("actual_verdict") != expectation.get("verdict"):
                errors.append(f"outcomes stage {stage_id} observation disagrees with expectation")
        elif observation.get("state") == "unobserved":
            if observation.get("authority_id") is not None and observation.get("authority_id") != authority.get("authority_id"):
                errors.append(f"outcomes stage {stage_id} observation names a foreign authority")
            if not _string(observation.get("dependency_id")):
                errors.append(f"outcomes stage {stage_id} unobserved result lacks dependency")
            elif observation.get("dependency_id") not in owned_dependencies:
                errors.append(f"outcomes stage {stage_id} unobserved result names an unowned dependency")
            observation_dependency_id = observation.get("dependency_id")
            dependency = dependency_records.get(observation_dependency_id) if _string(observation_dependency_id) else None
            if isinstance(dependency, dict) and (dependency.get("subject") != occurrence_id or dependency.get("stage_id") != stage_id):
                errors.append(f"outcomes stage {stage_id} unobserved result uses a foreign dependency")
            if isinstance(dependency, dict) and dependency.get("authority_id") not in (None, authority.get("authority_id")):
                errors.append(f"outcomes stage {stage_id} dependency names a foreign authority")
            for forbidden in ("actual_verdict", "evidence_refs", "receipt", "execution_receipt"):
                if forbidden in observation:
                    errors.append(f"outcomes stage {stage_id} unobserved result contains {forbidden}")
            if final:
                errors.append(f"outcomes stage {stage_id} remains unobserved")
        else:
            errors.append(f"outcomes stage {stage_id} has invalid observation state")
        if final and isinstance(observation, dict) and observation.get("state") == "observed" and observation.get("actual_verdict") == "runtime-rejection":
            # Runtime rejection is a supported-positive execution result.  A
            # negative row disposition would silently turn a runtime receipt
            # into a removal claim.
            if row_disposition is not None and row_disposition != "supported-positive":
                errors.append(f"outcomes stage {stage_id} runtime rejection has an invalid row disposition")
    required = set(obligations)
    if seen != required:
        errors.append("outcomes stages do not exactly cover trusted obligations")
    return errors


def _content_resolver(authority: dict[str, Any], errors: list[str]) -> dict[str, bytes]:
    registry = authority.get("content_registry", [])
    resolver: dict[str, bytes] = {}
    if not isinstance(registry, list):
        errors.append("authority content_registry must be a list")
        return resolver
    records = _ids(registry, "authority content_registry", errors)
    for identifier, item in records.items():
        raw, problems = decode_content(item, f"content registry {identifier}")
        errors.extend(problems)
        if raw is not None:
            resolver[identifier] = raw
    return resolver


def _host_content(host: dict[str, Any], errors: list[str], label: str, resolver: Any = None) -> bytes | None:
    raw, problems = decode_content(host, label, resolver)
    errors.extend(problems)
    return raw


def _validate_spans(item: dict[str, Any], host_bytes: bytes | None, errors: list[str], label: str) -> None:
    for name in ("expression_span", "span"):
        if name not in item:
            continue
        span = item.get(name)
        if not isinstance(span, dict):
            errors.append(f"{label} {name} is outside host bytes")
            continue
        start, end = (span.get("byte_start"), span.get("byte_end")) if isinstance(span, dict) else (None, None)
        if not _integer(start) or not _integer(end) or start < 0 or end <= start or (host_bytes is not None and end > len(host_bytes)):
            errors.append(f"{label} {name} is outside host bytes")


def _check_cycles(graph: dict[Any, set[Any]], errors: list[str], label: str) -> None:
    visiting: set[Any] = set()
    visited: set[Any] = set()

    for root in graph:
        if root in visited:
            continue
        visiting.add(root)
        stack: list[tuple[Any, Iterable[Any]]] = [(root, iter(graph.get(root, set())))]
        while stack:
            node, children = stack[-1]
            try:
                child = next(children)
            except StopIteration:
                stack.pop()
                visiting.remove(node)
                visited.add(node)
                continue
            if child not in graph:
                errors.append(f"{label} names unknown dependency {child}")
            elif child in visiting:
                errors.append(f"{label} contains a cycle")
            elif child not in visited:
                visiting.add(child)
                stack.append((child, iter(graph.get(child, set()))))


def _context_records(authorities: dict[str, dict[str, Any]]) -> dict[tuple[str, str, str], dict[str, Any]]:
    """Return the enrolled records keyed by their full stable identity."""
    records: dict[tuple[str, str, str], dict[str, Any]] = {}
    registry_kinds = (
        ("sources", "source"), ("products", "product"),
        ("hosts", "host"), ("sinks", "sink"), ("occurrences", "occurrence"),
        ("producers", "producer"), ("projections", "projection"),
        ("external_contracts", "external"), ("content_registry", "content"),
        ("artifacts", "artifact"), ("product_proofs", "product-proof"),
    )
    for authority_id, authority in authorities.items():
        for registry, kind in registry_kinds:
            values = authority.get(registry)
            if not isinstance(values, list):
                continue
            for value in values:
                if not isinstance(value, dict):
                    continue
                local_id = value.get("local_id")
                if _string(local_id):
                    records[(authority_id, kind, local_id)] = value
    return records


def _enrolled_context(
    root: dict[str, Any], supplied: dict[str, dict[str, Any]] | None,
) -> tuple[dict[str, dict[str, Any]], dict[tuple[str, str, str], dict[str, Any]], list[str]]:
    """Load and structurally validate every authority in one bounded pass."""
    errors: list[str] = []
    authorities: dict[str, dict[str, Any]] = {}
    if supplied is not None:
        if not isinstance(supplied, dict):
            return {}, {}, ["trusted authority context must be an object"]
        for key, value in supplied.items():
            if not isinstance(key, str) or not isinstance(value, dict):
                errors.append("trusted authority context contains a malformed enrollment")
                continue
            authority_id = value.get("authority_id")
            if authority_id != key:
                errors.append(f"trusted authority context key {key} disagrees with authority_id {authority_id}")
            if key in authorities:
                errors.append(f"trusted authority context contains duplicate authority {key}")
            authorities[key] = value
    root_id = root.get("authority_id") if isinstance(root, dict) else None
    if not isinstance(root_id, str) or not root_id:
        return authorities, _context_records(authorities), errors
    if root_id not in authorities:
        authorities[root_id] = root
    elif authorities[root_id] is not root and not _typed_equal(authorities[root_id], root):
        errors.append(f"trusted authority context has conflicting root authority {root_id}")
    # Local validation is deliberately done before any qualified resolution.
    # This makes the map a closed enrollment set and prevents a peer from being
    # trusted merely because a candidate supplied a matching local ID.
    for authority_id, authority in authorities.items():
        errors.extend(validate_authority(
            authority, trusted_authorities=authorities,
            _context_ready=True, _check_foreign=False,
        ))
    records = _context_records(authorities)
    _validate_context_graph(authorities, records, errors)
    return authorities, records, errors


def validate_authority(
    authority: Any, *, expected_row_ids: set[str] | None = None,
    source_bytes: dict[str, bytes] | None = None,
    trusted_authorities: dict[str, dict[str, Any]] | None = None,
    _context_ready: bool = False,
    _check_foreign: bool = True,
    _context_index: dict[tuple[str, str, str], dict[str, Any]] | None = None,
) -> list[str]:
    errors: list[str] = []
    if not isinstance(authority, dict) or authority.get("schema") != AUTHORITY_SCHEMA:
        return ["occurrence authority must use cabol.family.occurrence-authority/v2"]
    _validate_canonical_authority(authority, errors)
    if trusted_authorities is not None and not _context_ready:
        trusted_authorities, _context_index, context_errors = _enrolled_context(authority, trusted_authorities)
        errors.extend(context_errors)
        _context_ready = True
    if trusted_authorities is None:
        trusted_authorities = {str(authority.get("authority_id")): authority}
    if _context_index is None:
        _context_index = _context_records(trusted_authorities)
    if not _string(authority.get("authority_id")):
        errors.append("authority has no authority_id")
    languages = authority.get("languages")
    if not validate_languages(languages, "authority", errors):
        languages = []
    hosts = _ids(authority.get("hosts"), "authority hosts", errors)
    sinks = _ids(authority.get("sinks"), "authority sinks", errors)
    occurrences = _ids(authority.get("occurrences"), "authority occurrences", errors)
    products = _product_registry(authority, errors)
    dependency_values, dependency_records = _dependency_registry(authority, errors)
    projections = _ids(authority.get("projections", []), "authority projections", errors)
    product_proofs = _ids(authority.get("product_proofs", []), "authority product proofs", errors)
    derivation_proofs = _ids(authority.get("derivation_proofs", []), "authority derivation proofs", errors)
    producers = _ids(authority.get("producers", []), "authority producers", errors)
    reasons = _reason_registry(authority, errors)
    content_resolver = _content_resolver(authority, errors)
    evidence = _evidence_map(authority, errors, content_resolver, _context_index)
    if expected_row_ids is not None:
        for occurrence_id, occurrence in occurrences.items():
            row_id = occurrence.get("row_id")
            if not _string(row_id) or row_id not in expected_row_ids:
                errors.append(f"occurrence {occurrence_id} is attached to an unknown row")
    host_graph: dict[str, set[str]] = {host_id: set() for host_id in hosts}
    for host_id, host in hosts.items():
        kind = host.get("kind")
        if not _member(kind, {"physical", "virtual", "generated"}):
            errors.append(f"host {host_id} has invalid kind")
        raw = _host_content(host, errors, f"host {host_id}", content_resolver)
        if source_bytes is not None and kind == "physical" and _string(host.get("path")):
            expected = source_bytes.get(host["path"])
            if expected is None or raw != expected:
                errors.append(f"physical host {host_id} does not match pinned source bytes")
        if _member(kind, {"virtual", "generated"}):
            origin = host.get("origin")
            if not _string(origin) or origin not in hosts:
                errors.append(f"virtual host {host_id} lacks an exact origin")
                continue
            else:
                host_graph[host_id].add(origin)
            if not isinstance(host.get("derivation"), dict) or not _string(host["derivation"].get("op")):
                errors.append(f"virtual host {host_id} lacks a reproducible derivation")
            elif origin in hosts and host["derivation"].get("op") == "copy":
                origin_raw = decode_content(hosts[origin], f"host {origin}", content_resolver)[0]
                if origin_raw is not None and raw != origin_raw:
                    errors.append(f"virtual host {host_id} copy result differs from origin bytes")
                derivation = host["derivation"]
                if derivation.get("host_ref") != origin or derivation.get("input_sha256") != hosts[origin].get("sha256"):
                    errors.append(f"virtual host {host_id} derivation does not bind its origin")
            else:
                derivation = host["derivation"]
                proof_ref = derivation.get("proof_ref")
                proof = derivation_proofs.get(proof_ref) if _string(proof_ref) else None
                if proof is None:
                    errors.append(f"virtual host {host_id} has no trusted derivation proof")
                else:
                    required = ("origin_host", "output_host", "input_sha256", "output_sha256", "producer", "owner", "work_package")
                    for field in required:
                        if not _string(proof.get(field)):
                            errors.append(f"derivation proof {proof_ref} lacks {field} binding")
                    if proof.get("origin_host") != origin or proof.get("output_host") != host_id:
                        errors.append(f"derivation proof {proof_ref} changes host binding")
                    if origin in hosts and proof.get("input_sha256") != hosts[origin].get("sha256"):
                        errors.append(f"derivation proof {proof_ref} changes origin bytes")
                    if proof.get("output_sha256") != host.get("sha256"):
                        errors.append(f"derivation proof {proof_ref} changes output bytes")
                    producer_ref = proof.get("producer")
                    producer = producers.get(producer_ref) if _string(producer_ref) else None
                    if producer is None:
                        errors.append(f"derivation proof {proof_ref} has no trusted producer")
                    elif not _string(producer.get("source_ref")) or producer.get("source_ref") not in _records(authority, "sources"):
                        errors.append(f"derivation proof {proof_ref} producer is not source-bound")
                    elif not all(_string(record.get(field)) for record, field in (
                        (proof, "origin_host"), (proof, "output_host"),
                        (producer, "host_ref"), (producer, "output_host"),
                    )):
                        errors.append(f"derivation proof {proof_ref} has malformed host identifiers")
                    elif producer.get("host_ref") != origin or producer.get("output_host") != host_id:
                        errors.append(f"derivation proof {proof_ref} producer is not bound to its hosts")
    _check_cycles(host_graph, errors, "host origin graph")
    sink_names: dict[str, str] = {}
    for sink_id, sink in sinks.items():
        resolved = sink.get("resolved")
        if not _string(resolved) or not _string(sink.get("language", languages[0] if languages else "")):
            errors.append(f"sink {sink_id} lacks resolved identity/language")
        if sink_id in sink_names:
            errors.append(f"sink {sink_id} is duplicated")
        sink_names[sink_id] = str(resolved)
    predicate_records = _ids(authority.get("predicates", []), "authority predicates", errors)
    predicates = set(predicate_records)
    guards = _ids(authority.get("guards", []), "authority guards", errors)
    sources = _ids(authority.get("sources", []), "authority sources", errors)
    external_contracts = _ids(authority.get("external_contracts", []), "authority external contracts", errors)
    for contract_id, contract in external_contracts.items():
        if not _string(contract.get("resolved")) or not _string(contract.get("source_ref")) or contract.get("source_ref") not in sources or contract.get("source_sha256") != sources[contract.get("source_ref")].get("sha256"):
            errors.append(f"external contract {contract_id} lacks a trusted source binding")
    cross_refs = _ids(authority.get("cross_authority_refs", []), "authority cross-authority refs", errors)
    for ref_id, ref in cross_refs.items():
        if not _string(ref.get("authority_id")) or ref.get("authority_id") == authority.get("authority_id") or not _string(ref.get("target_ref")) or not _member(ref.get("kind"), {"source", "product", "host"}):
            errors.append(f"cross-authority ref {ref_id} lacks exact target binding")
    for source_id, source in sources.items():
        _, source_errors = decode_content(source, f"source {source_id}", content_resolver)
        errors.extend(source_errors)
    for predicate in _items(authority, "predicates"):
        if isinstance(predicate, dict) and not _string(predicate.get("source_ref")):
            refs = predicate.get("evidence_refs")
            if not isinstance(refs, list) or not refs or not all(_string(ref) and ref in evidence for ref in refs):
                errors.append(f"predicate {predicate.get('local_id', '<unknown>')} has no trusted assertion")
        if isinstance(predicate, dict) and predicate.get("source_ref") is not None and (not _string(predicate.get("source_ref")) or predicate.get("source_ref") not in sources):
            errors.append(f"predicate {predicate.get('local_id', '<unknown>')} names an unknown source")
        if isinstance(predicate, dict) and _string(predicate.get("source_ref")) and predicate.get("source_ref") in sources:
            source = sources[predicate["source_ref"]]
            if predicate.get("source_sha256") != source.get("sha256"):
                errors.append(f"predicate {predicate.get('local_id', '<unknown>')} source bytes are not bound")
        if isinstance(predicate, dict) and predicate.get("operator") is not None:
            if not _member(predicate.get("operator"), {"or", "and"}) or not isinstance(predicate.get("clauses"), list) or not predicate.get("clauses"):
                errors.append(f"predicate {predicate.get('local_id', '<unknown>')} has invalid boolean semantics")
    for guard_id, guard in guards.items():
        if not _string(guard.get("subject")) or not _member(guard.get("phase"), PHASES) or not _member(guard.get("domain"), DOMAINS) or not _member(guard.get("operator"), {"or", "and"}) or not isinstance(guard.get("clauses"), list) or not guard["clauses"]:
            errors.append(f"guard {guard_id} lacks exact boolean binding")
    product_graph: dict[str, set[str]] = {product_id: set() for product_id in products}
    product_producers: dict[str, str] = {}
    direct_product_producers: dict[str, str] = {}
    for product_id, product in products.items():
        if not _string(product.get("type")):
            errors.append(f"product {product_id} has no exact type")
        producer = product.get("producer")
        direct_present = "direct_construction" in product
        producer_present = "producer" in product
        legacy_direct_present = "direct_construction_evidence" in product
        direct = product.get("direct_construction") if direct_present else None
        if legacy_direct_present:
            errors.append(f"product {product_id} uses unsupported direct_construction_evidence")
        has_producer = _string(producer)
        if producer_present and direct_present:
            errors.append(f"product {product_id} has competing producer and direct construction provenance")
        elif not producer_present and not direct_present:
            errors.append(f"product {product_id} needs exactly one producer or direct construction proof")
        elif producer_present and not has_producer:
            errors.append(f"product {product_id} producer must be a non-empty string")
        if direct_present:
            if not isinstance(direct, dict) or set(direct) != {"proof_ref"} or not _string(direct.get("proof_ref")):
                errors.append(f"product {product_id} direct construction proof_ref is malformed")
                direct = None
            proof_ref = direct.get("proof_ref") if isinstance(direct, dict) else None
            proof = product_proofs.get(proof_ref) if _string(proof_ref) else None
            producer_records = _records(authority, "producers")
            if proof is None:
                errors.append(f"product {product_id} direct construction has no trusted proof")
            else:
                producer_ref = proof.get("producer")
                producer_record = producer_records.get(producer_ref) if _string(producer_ref) else None
                if not isinstance(producer_record, dict):
                    errors.append(f"product proof {proof_ref} producer must resolve in producers registry")
                else:
                    direct_product_producers[product_id] = str(producer_ref)
                    required_producer = ("kind", "source_ref", "source_sha256", "host_ref", "span", "type", "output_ref", "output_sha256", "arguments")
                    for field in required_producer:
                        if field not in producer_record:
                            errors.append(f"producer {producer_ref} lacks {field}")
                    if not _member(producer_record.get("kind"), {"direct-constructor", "language-sidecar"}):
                        errors.append(f"producer {producer_ref} has unsupported constructor kind")
                    if any(key in producer_record for key in ("authority_id", "namespace")):
                        errors.append(f"producer {producer_ref} has an unsupported authority qualifier")
                    proof_required = ("producer", "source_ref", "source_sha256", "host_ref", "constructor_span", "constructor", "type", "output_ref", "output_sha256", "owner", "work_package")
                    for field in proof_required:
                        if field not in proof:
                            errors.append(f"product proof {proof_ref} lacks {field}")
                    producer_string_fields = ("source_ref", "host_ref", "type", "output_ref")
                    producer_digest_fields = ("source_sha256", "output_sha256")
                    proof_string_fields = ("producer", "source_ref", "host_ref", "constructor", "type", "output_ref", "owner", "work_package")
                    proof_digest_fields = ("source_sha256", "output_sha256")
                    for field in producer_string_fields:
                        if not _string(producer_record.get(field)):
                            errors.append(f"producer {producer_ref} {field} must be a non-empty string")
                    for field in producer_digest_fields:
                        value = producer_record.get(field)
                        if not isinstance(value, str) or SHA256_RE.fullmatch(value) is None:
                            errors.append(f"producer {producer_ref} {field} must be lowercase SHA-256")
                    for field in proof_string_fields:
                        if not _string(proof.get(field)):
                            errors.append(f"product proof {proof_ref} {field} must be a non-empty string")
                    for field in proof_digest_fields:
                        value = proof.get(field)
                        if not isinstance(value, str) or SHA256_RE.fullmatch(value) is None:
                            errors.append(f"product proof {proof_ref} {field} must be lowercase SHA-256")
                    if any(key in proof for key in ("authority_id", "namespace")):
                        errors.append(f"product proof {proof_ref} has an unsupported authority qualifier")
                    if proof.get("producer") != producer_ref:
                        errors.append(f"product proof {proof_ref} producer is not source-bound")
                    if producer_record.get("source_ref") != proof.get("source_ref"):
                        errors.append(f"product proof {proof_ref} producer is not source-bound")
                    source_records = _records(authority, "sources")
                    source_ref = producer_record.get("source_ref")
                    source = source_records.get(source_ref) if _string(source_ref) else None
                    producer_host_ref = producer_record.get("host_ref")
                    proof_host_ref = proof.get("host_ref")
                    hosts_for_proof = hosts
                    producer_host = hosts_for_proof.get(producer_host_ref) if _string(producer_host_ref) else None
                    proof_host = hosts_for_proof.get(proof_host_ref) if _string(proof_host_ref) else None
                    if source is None:
                        errors.append(f"producer {producer_ref} source is not enrolled")
                    source_raw = decode_content(source, f"producer {producer_ref} source", content_resolver)[0] if isinstance(source, dict) else None
                    producer_host_raw = decode_content(producer_host, f"producer {producer_ref} host", content_resolver)[0] if isinstance(producer_host, dict) else None
                    proof_host_raw = decode_content(proof_host, f"product proof {proof_ref} host", content_resolver)[0] if isinstance(proof_host, dict) else None
                    if producer_host is None or proof_host is None or producer_host_ref != proof_host_ref:
                        errors.append(f"product proof {proof_ref} host binding is not trusted")
                    if source_raw is None or producer_host_raw is None or source_raw != producer_host_raw:
                        errors.append(f"producer {producer_ref} source host bytes are not bound")
                    if source is not None and producer_record.get("source_sha256") != source.get("sha256"):
                        errors.append(f"producer {producer_ref} source bytes are not bound")
                    if proof.get("source_sha256") != producer_record.get("source_sha256"):
                        errors.append(f"product proof {proof_ref} source bytes are not bound")
                    if producer_host is not None and producer_record.get("source_sha256") != producer_host.get("sha256"):
                        errors.append(f"producer {producer_ref} source bytes are not bound")
                    producer_span = producer_record.get("span")
                    proof_span = proof.get("constructor_span")
                    def span_value(value: Any, label: str) -> tuple[int, int] | None:
                        if not isinstance(value, dict) or isinstance(value.get("byte_start"), bool) or isinstance(value.get("byte_end"), bool) or not isinstance(value.get("byte_start"), int) or not isinstance(value.get("byte_end"), int):
                            errors.append(f"{label} is invalid")
                            return None
                        start, end = value["byte_start"], value["byte_end"]
                        if start < 0 or end <= start or (producer_host_raw is not None and end > len(producer_host_raw)):
                            errors.append(f"{label} is invalid")
                            return None
                        return start, end
                    producer_bounds = span_value(producer_span, f"producer {producer_ref} span")
                    proof_bounds = span_value(proof_span, f"product proof {proof_ref} constructor span")
                    if producer_bounds is not None and proof_bounds is not None:
                        if producer_bounds != proof_bounds:
                            errors.append(f"product proof {proof_ref} constructor span does not match producer")
                        if producer_host_raw is not None and isinstance(proof.get("constructor"), str):
                            actual_constructor = producer_host_raw[producer_bounds[0]:producer_bounds[1]]
                            try:
                                claimed_constructor = proof["constructor"].encode("utf-8")
                            except UnicodeEncodeError:
                                errors.append(f"product proof {proof_ref} constructor must be valid UTF-8")
                                claimed_constructor = None
                            if claimed_constructor is not None and actual_constructor != claimed_constructor:
                                errors.append(f"product proof {proof_ref} constructor does not match host bytes")
                    product_type = product.get("type")
                    if producer_record.get("type") != proof.get("type") or producer_record.get("type") != product_type:
                        errors.append(f"producer {producer_ref} type does not match product")
                    if producer_record.get("output_ref") != proof.get("output_ref"):
                        errors.append(f"producer {producer_ref} output identity does not match proof")
                    output_ref = producer_record.get("output_ref")
                    output_record = _records(authority, "content_registry").get(output_ref) if _string(output_ref) else None
                    output_raw = decode_content(output_record, f"producer {producer_ref} output", content_resolver)[0] if isinstance(output_record, dict) else None
                    if output_record is None:
                        errors.append(f"producer {producer_ref} output is not enrolled")
                    if output_record is not None and "type" in output_record:
                        output_type = output_record.get("type")
                        if not _string(output_type):
                            errors.append(f"producer {producer_ref} output type must be declared")
                        elif output_type != product_type:
                            errors.append(f"producer {producer_ref} output type does not match product")
                    if output_record is not None and (producer_record.get("output_sha256") != output_record.get("sha256") or proof.get("output_sha256") != output_record.get("sha256")):
                        errors.append(f"producer {producer_ref} output bytes are not bound")
                    if output_raw is not None and producer_record.get("output_sha256") != sha256(output_raw):
                        errors.append(f"producer {producer_ref} output bytes are not bound")
                    arguments = producer_record.get("arguments")
                    if not isinstance(arguments, list):
                        errors.append(f"producer {producer_ref} arguments must be a list")
                        arguments = []
                    if not arguments:
                        # The v2 schema has no independent structural arity
                        # certificate.  A candidate cannot close a direct
                        # nullary product by supplying classification evidence
                        # or a textual constructor claim.  Preserve the exact
                        # owned open consumer dependency and leave the product
                        # open for the source-aware tranche that can establish
                        # its arity.
                        open_dependency_id = producer_record.get("open_dependency")
                        open_dependency = (
                            dependency_records.get(open_dependency_id)
                            if _string(open_dependency_id) else None
                        )
                        dependency_valid = (
                            isinstance(open_dependency, dict)
                            and open_dependency.get("closure") == "open"
                            and open_dependency.get("kind") == "provenance"
                            and all(_string(open_dependency.get(field)) for field in (
                                "owner", "work_package", "row_id", "subject",
                                "stage_id", "phase",
                            ))
                        )
                        if dependency_valid:
                            dependency_subject = occurrences.get(open_dependency["subject"])
                            if not isinstance(dependency_subject, dict):
                                dependency_valid = False
                            else:
                                subject_stages = dependency_subject.get("stages", [])
                                if not isinstance(subject_stages, list):
                                    errors.append(
                                        f"producer {producer_ref} nullary dependency stages must be a list"
                                    )
                                    dependency_valid = False
                                else:
                                    trusted_stage = next(
                                        (stage for stage in subject_stages
                                         if isinstance(stage, dict)
                                         and stage.get("id") == open_dependency["stage_id"]),
                                        None,
                                    )
                                    dependency_valid = (
                                        open_dependency["row_id"] == dependency_subject.get("row_id")
                                        and isinstance(trusted_stage, dict)
                                        and open_dependency["phase"] == trusted_stage.get("phase")
                                    )
                        if not dependency_valid:
                            errors.append(
                                f"producer {producer_ref} nullary direct construction requires an owned open dependency"
                            )
                        errors.append(f"producer {producer_ref} nullary direct construction remains open")
                    argument_indices: set[int] = set()
                    for argument in arguments:
                        if not isinstance(argument, dict) or not _string(argument.get("role")) or not isinstance(argument.get("resolution"), dict):
                            errors.append(f"producer {producer_ref} has an invalid argument")
                            continue
                        index = argument.get("index")
                        if isinstance(index, bool) or not isinstance(index, int) or index < 0 or index in argument_indices:
                            errors.append(f"producer {producer_ref} has an invalid argument index")
                        else:
                            argument_indices.add(index)
                        argument_bounds = span_value(argument.get("span"), f"producer {producer_ref} argument span")
                        if producer_bounds is not None and argument_bounds is not None and not (producer_bounds[0] <= argument_bounds[0] < argument_bounds[1] <= producer_bounds[1]):
                            errors.append(f"producer {producer_ref} argument span is outside constructor")
                        resolution = argument["resolution"]
                        argument_kind = resolution.get("kind")
                        if argument_kind == "product":
                            argument_ref = resolution.get("product_ref")
                            qualifier = resolution.get("authority_id")
                            if not _string(argument_ref):
                                errors.append(f"producer {producer_ref} names an unknown product input")
                            elif qualifier is not None and qualifier != authority.get("authority_id"):
                                declaration = next(
                                    (item for item in cross_refs.values()
                                     if item.get("authority_id") == qualifier
                                     and item.get("target_ref") == argument_ref
                                     and item.get("kind") == "product"),
                                    None,
                                )
                                if declaration is None:
                                    errors.append(
                                        f"producer {producer_ref} qualified product input has no trusted cross-authority declaration"
                                    )
                                target = (_context_index or {}).get((str(qualifier), "product", str(argument_ref)))
                                if target is None:
                                    errors.append(f"producer {producer_ref} names an unknown qualified product input")
                                elif (resolution.get("type") is not None
                                      and resolution.get("type") != target.get("type")):
                                    errors.append(f"producer {producer_ref} qualified product input type is not trusted")
                                elif (declaration is not None
                                      and declaration.get("type") is not None
                                      and declaration.get("type") != target.get("type")):
                                    errors.append(f"producer {producer_ref} qualified product declaration type is not trusted")
                            elif argument_ref not in products:
                                errors.append(f"producer {producer_ref} names an unknown product input")
                            elif resolution.get("type") is not None and resolution.get("type") != products[argument_ref].get("type"):
                                errors.append(f"producer {producer_ref} product input type is not trusted")
                            else:
                                product_graph.setdefault(product_id, set()).add(str(argument_ref))
                                if str(argument_ref) == product_id:
                                    errors.append(f"producer {producer_ref} input graph contains a cycle")
                        elif argument_kind == "source":
                            if "authority_id" in resolution or "namespace" in resolution:
                                errors.append(f"producer {producer_ref} argument source has an unsupported authority qualifier")
                            argument_ref = resolution.get("source_ref")
                            argument_source = source_records.get(argument_ref) if _string(argument_ref) else None
                            if not _string(argument_ref) or argument_source is None:
                                errors.append(f"producer {producer_ref} names an unknown source input")
                            elif argument_bounds is not None and producer_host_raw is not None:
                                argument_raw = decode_content(argument_source, f"producer {producer_ref} argument source", content_resolver)[0]
                                host_slice = producer_host_raw[argument_bounds[0]:argument_bounds[1]]
                                if argument_raw is None or argument_raw != host_slice:
                                    errors.append(f"producer {producer_ref} argument source bytes do not match host")
                                if argument.get("role") == "literal" and argument_source.get("kind") != "literal":
                                    errors.append(f"producer {producer_ref} literal argument source is not a literal record")
                        else:
                            errors.append(f"producer {producer_ref} has an invalid argument resolution")
        if _string(producer) and producer not in occurrences:
            errors.append(f"product {product_id} names unknown producer {producer}")
        if _string(producer):
            product_producers[product_id] = producer
        if _string(producer) and producer in occurrences:
            sink_ref = occurrences[producer].get("sink_ref")
            sink_type = sinks.get(sink_ref, {}).get("result_type") if _string(sink_ref) and sink_ref in sinks else None
            projection = product.get("projection")
            product_type = product.get("type")
            if sink_type is not None and product_type != sink_type and not isinstance(projection, dict):
                errors.append(f"product {product_id} type does not match producer result type")
            if isinstance(projection, dict) and projection.get("source_type") != sink_type:
                errors.append(f"product {product_id} projection source type does not match producer result type")
        projection = product.get("projection")
        if projection is not None and (not isinstance(projection, dict) or not _string(projection.get("type")) or not _string(projection.get("field"))):
            errors.append(f"product {product_id} has an invalid typed projection")
        elif isinstance(projection, dict) and projection.get("type") != product.get("type"):
            errors.append(f"product {product_id} projection type differs from product type")
        if isinstance(projection, dict):
            projection_ref = projection.get("projection_ref")
            declaration = projections.get(projection_ref) if _string(projection_ref) else None
            if declaration is None:
                errors.append(f"product {product_id} projection has no trusted declaration")
            else:
                for field in ("source_type", "field", "type"):
                    if projection.get(field) != declaration.get(field):
                        errors.append(f"product {product_id} projection changes declared {field}")
                if projection.get("container") is not None and projection.get("container") != declaration.get("container"):
                    errors.append(f"product {product_id} projection changes declared container")
                if declaration.get("producer") != producer:
                    errors.append(f"product {product_id} projection producer is not trusted")
                if not _string(declaration.get("field")) or not _string(declaration.get("source_type")) or not _string(declaration.get("type")):
                    errors.append(f"projection {projection_ref} lacks exact source and result typing")
                source_ref = declaration.get("source_ref")
                source = _records(authority, "sources").get(source_ref) if _string(source_ref) else None
                if source is None or declaration.get("source_sha256") != source.get("sha256"):
                    errors.append(f"projection {projection_ref} lacks a trusted source binding")
        deps = product.get("dependencies", [])
        if not isinstance(deps, list) or not all(_string(dep) for dep in deps):
            errors.append(f"product {product_id} has invalid dependencies")
        else:
            product_graph[product_id].update(deps)
    for occurrence_id, occurrence in occurrences.items():
        if occurrence.get("language") not in languages:
            errors.append(f"occurrence {occurrence_id} uses a language outside its authority")
        host_ref = occurrence.get("host_ref")
        sink_ref = occurrence.get("sink_ref")
        if not _string(host_ref) or host_ref not in hosts:
            errors.append(f"occurrence {occurrence_id} names an unknown host")
            host_bytes = None
        else:
            host_bytes = decode_content(hosts[host_ref], f"host {host_ref}", content_resolver)[0]
        if not _string(sink_ref) or sink_ref not in sinks:
            errors.append(f"occurrence {occurrence_id} names an unknown sink")
        elif sinks[sink_ref].get("language") != occurrence.get("language"):
            errors.append(f"occurrence {occurrence_id} sink language differs from occurrence language")
        _validate_spans(occurrence, host_bytes, errors, f"occurrence {occurrence_id}")
        if "expression_span" not in occurrence:
            errors.append(f"occurrence {occurrence_id} lacks a required expression span")
        if "argument_roles" in occurrence:
            errors.append(f"occurrence {occurrence_id} uses unsupported argument inventory spelling argument_roles; use arguments")
        args = occurrence.get("arguments")
        if args is None:
            errors.append(f"occurrence {occurrence_id} has no argument inventory")
        elif not isinstance(args, list):
            errors.append(f"occurrence {occurrence_id} arguments must be a list")
        else:
            if not args:
                non_invocation = occurrence.get("non_invocation") is True or occurrence.get("classification") == "not-applicable"
                if occurrence.get("zero_arity") is True or not non_invocation:
                    errors.append(f"occurrence {occurrence_id} has an empty argument inventory without an admitted callable arity")
            arg_indices: set[int] = set()
            for argument in args:
                if not isinstance(argument, dict) or not _string(argument.get("role")) or not isinstance(argument.get("resolution"), dict):
                    errors.append(f"occurrence {occurrence_id} has an invalid argument role")
                    continue
                if "span" not in argument:
                    errors.append(f"occurrence {occurrence_id} argument lacks a required span")
                index = argument.get("index")
                if index is not None and (not _integer(index) or index < 0 or index in arg_indices):
                    errors.append(f"occurrence {occurrence_id} has a duplicate or invalid argument index")
                elif index is not None:
                    arg_indices.add(index)
                resolution = argument["resolution"]
                kind = resolution.get("kind")
                qualified_foreign = resolution.get("authority_id") not in (None, authority.get("authority_id"))
                if not _member(kind, RESOLUTION_KINDS):
                    errors.append(f"occurrence {occurrence_id} has an invalid argument resolution")
                product_reference = resolution.get("product_ref")
                if kind == "product" and not qualified_foreign and (not _string(product_reference) or product_reference not in products):
                    errors.append(f"occurrence {occurrence_id} names an unknown argument product")
                if kind == "product":
                    product_ref = resolution.get("product_ref")
                    if _string(product_ref) and product_ref in products and not qualified_foreign:
                        product_graph.setdefault(product_ref, set())
                        for produced_id, producer in product_producers.items():
                            if producer == occurrence_id:
                                product_graph[produced_id].add(product_ref)
                source_ref = resolution.get("source_ref")
                if kind == "source" and not qualified_foreign and (not _string(source_ref) or source_ref not in {
                    str(item.get("local_id"))
                    for item in _items(authority, "sources")
                    if isinstance(item, dict)
                }):
                    errors.append(f"occurrence {occurrence_id} names an unknown source input")
                if kind == "open":
                    dependency_id = resolution.get("dependency_id")
                    dependency = dependency_records.get(dependency_id) if _string(dependency_id) else None
                    if dependency is None or dependency.get("subject") != occurrence_id:
                        errors.append(f"occurrence {occurrence_id} open input has no owned dependency")
                if kind == "host":
                    host_arg = resolution.get("host_ref")
                    if (not _string(host_arg) or host_arg not in hosts) and not qualified_foreign:
                        errors.append(f"occurrence {occurrence_id} names an unknown host input")
                if kind == "external":
                    contract_ref = resolution.get("contract_ref")
                    if not _string(contract_ref) or contract_ref not in external_contracts:
                        errors.append(f"occurrence {occurrence_id} names an untrusted external contract")
                qualifier = resolution.get("authority_id")
                if qualifier is not None and qualifier != authority.get("authority_id") and _check_foreign:
                    key_by_kind = {
                        "source": "source_ref",
                        "product": "product_ref",
                        "host": "host_ref",
                    }
                    reference_key = key_by_kind.get(str(kind))
                    reference = resolution.get(reference_key) if reference_key is not None else None
                    ref = next((item for item in cross_refs.values()
                                if item.get("authority_id") == qualifier and item.get("target_ref") == reference), None)
                    target = _context_index.get((str(qualifier), str(kind), str(reference))) if _context_index else None
                    if not isinstance(ref, dict) or target is None:
                        errors.append(f"occurrence {occurrence_id} names an untrusted authority qualifier")
                    elif ref.get("kind") != kind:
                        errors.append(f"occurrence {occurrence_id} qualified reference kind is not trusted")
                    elif ref.get("type") is not None and target.get("type") is not None and ref.get("type") != target.get("type"):
                        errors.append(f"occurrence {occurrence_id} qualified reference type is not trusted")
                    elif resolution.get("type") is not None and target.get("type") is not None and resolution.get("type") != target.get("type"):
                        errors.append(f"occurrence {occurrence_id} qualified argument type is not trusted")
                _validate_spans(argument, host_bytes, errors, f"occurrence {occurrence_id} argument")
        for stage in _trusted_stage_map(occurrence, occurrence_id, errors).values():
            if not _member(stage.get("phase"), PHASES) or not _member(stage.get("domain"), DOMAINS):
                errors.append(f"occurrence {occurrence_id} has an invalid stage obligation")
            elif stage.get("predicate_ref") is not None and not _authority_ref(stage.get("predicate_ref"), predicates):
                errors.append(f"occurrence {occurrence_id} has an unbound predicate")
    _check_cycles(product_graph, errors, "product provenance")
    _validate_dependency_bindings(authority, occurrences, evidence, errors, dependency_records, reasons)
    registries = {
        "hosts": authority.get("hosts"),
        "sinks": authority.get("sinks"),
        "occurrences": authority.get("occurrences"),
        "products": authority.get("products", []),
        "evidence": authority.get("evidence", []),
        "sources": _items(authority, "sources"),
        "predicates": _items(authority, "predicates"),
        "guards": _items(authority, "guards"),
        "dependencies": dependency_values,
        "reasons": authority.get("reasons", []),
        "content_registry": authority.get("content_registry", []),
        "projections": authority.get("projections", []),
        "derivation_proofs": authority.get("derivation_proofs", []),
        "producers": authority.get("producers", []),
        "product_proofs": authority.get("product_proofs", []),
        "external_contracts": authority.get("external_contracts", []),
        "cross_authority_refs": authority.get("cross_authority_refs", []),
        "artifacts": authority.get("artifacts", []),
    }
    digest = authority.get("semantic_registry_sha256")
    if not isinstance(digest, str) or SHA256_RE.fullmatch(digest) is None:
        errors.append("authority semantic registry digest is missing")
    elif digest != sha256(canonical(registries)):
        errors.append("authority semantic registry digest does not match registries")
    return errors


def _validate_context_graph(
    authorities: dict[str, dict[str, Any]],
    records: dict[tuple[str, str, str], dict[str, Any]],
    errors: list[str],
) -> None:
    """Validate qualified references and provenance over the enrolled graph."""
    graph: dict[tuple[str, str, str], set[tuple[str, str, str]]] = {}
    produced: dict[tuple[str, str], list[str]] = {}
    for authority_id, authority in authorities.items():
        products = _records(authority, "products")
        for product_id, product in products.items():
            node = (authority_id, "product", product_id)
            graph.setdefault(node, set())
            for dependency in product.get("dependencies", []) if isinstance(product.get("dependencies", []), list) else []:
                if _string(dependency):
                    graph[node].add((authority_id, "product", dependency))
            producer = product.get("producer")
            if _string(producer):
                produced.setdefault((authority_id, producer), []).append(node)
        for occurrence_id, occurrence in _records(authority, "occurrences").items():
            for argument in occurrence.get("arguments", []) if isinstance(occurrence.get("arguments", []), list) else []:
                if not isinstance(argument, dict):
                    continue
                resolution = argument.get("resolution")
                if not isinstance(resolution, dict) or resolution.get("kind") != "product":
                    continue
                ref = resolution.get("product_ref")
                target_authority = _resolved_authority(resolution, authority_id)
                target = (
                    records.get((target_authority, "product", ref))
                    if _string(target_authority) and _string(ref)
                    else None
                )
                if target is None:
                    if resolution.get("authority_id") is not None:
                        errors.append(f"occurrence {occurrence_id} names an unknown qualified product")
                    continue
                expected_type = target.get("type")
                if resolution.get("type") is not None and expected_type is not None and resolution.get("type") != expected_type:
                    errors.append(f"occurrence {occurrence_id} qualified product type does not match target")
                for source_node in produced.get((authority_id, occurrence_id), []):
                    graph[source_node].add((target_authority, "product", ref))
        # Direct-construction products have producer inputs too.  Keep these
        # edges in the same namespaced graph as ordinary occurrence inputs so
        # mixed constructor/ordinary/qualified cycles cannot evade the graph
        # check merely because their producer is a proof-backed constructor.
        for product_id, product in products.items():
            direct = product.get("direct_construction")
            if not isinstance(direct, dict):
                continue
            proof_ref = direct.get("proof_ref")
            proof = _records(authority, "product_proofs").get(proof_ref) if _string(proof_ref) else None
            producer_ref = proof.get("producer") if isinstance(proof, dict) else None
            producer = _records(authority, "producers").get(producer_ref) if _string(producer_ref) else None
            arguments = producer.get("arguments", []) if isinstance(producer, dict) else []
            node = (authority_id, "product", product_id)
            for argument in arguments if isinstance(arguments, list) else []:
                if not isinstance(argument, dict) or not isinstance(argument.get("resolution"), dict):
                    continue
                resolution = argument["resolution"]
                if resolution.get("kind") != "product":
                    continue
                ref = resolution.get("product_ref")
                target_authority = _resolved_authority(resolution, authority_id)
                if not _string(target_authority) or not _string(ref):
                    errors.append(f"producer {producer_ref} names an unknown qualified product input")
                elif records.get((target_authority, "product", ref)) is not None:
                    graph.setdefault(node, set()).add((target_authority, "product", ref))
    _check_cycles(graph, errors, "namespaced product provenance")


# Finish construction here rather than in each public caller.  The helper is
# defined after validation for readability; lookup occurs only after import.


def _validate_dependency_closures(
    reconciliation: dict[str, Any], row: dict[str, Any], authority: dict[str, Any],
    outcome_stages: list[dict[str, Any]], errors: list[str], *, final: bool,
) -> None:
    """Check row-local closure proofs without changing the trusted authority."""
    row_id = str(row.get("id"))
    _, all_dependencies = _dependency_registry(authority, errors)
    dependencies = {
        dependency_id: item
        for dependency_id, item in all_dependencies.items()
        if item.get("row_id") == row_id
    }
    closures = reconciliation.get("dependency_closures")
    if not final and closures is None:
        return
    if closures is None:
        closures = []
    if not isinstance(closures, list):
        errors.append(f"{row_id}: dependency_closures must be a list")
        closures = []
    by_id: dict[str, dict[str, Any]] = {}
    for closure in closures:
        if not isinstance(closure, dict) or not _string(closure.get("dependency_id")):
            errors.append(f"{row_id}: dependency closure is malformed")
            continue
        dependency_id = str(closure["dependency_id"])
        if dependency_id in by_id:
            errors.append(f"{row_id}: dependency closure {dependency_id} is duplicated")
            continue
        by_id[dependency_id] = closure
        dependency = dependencies.get(dependency_id)
        if dependency is None:
            errors.append(f"{row_id}: dependency closure {dependency_id} is foreign")
            continue
        if closure.get("closure") != "closed":
            errors.append(f"{row_id}: dependency closure {dependency_id} is not closed")
        for field in ("row_id", "subject", "stage_id", "phase"):
            if field not in closure or closure.get(field) != dependency.get(field):
                errors.append(f"{row_id}: dependency closure {dependency_id} changes {field}")
        stages = [stage for stage in outcome_stages if stage.get("id") == dependency.get("stage_id") and stage.get("subject") == dependency.get("subject")]
        if len(stages) != 1:
            errors.append(f"{row_id}: dependency closure {dependency_id} has no exact outcome stage")
            continue
        stage = stages[0]
        if closure.get("domain") != stage.get("domain"):
            errors.append(f"{row_id}: dependency closure {dependency_id} changes domain")
        evidence_refs = closure.get("evidence_refs")
        if not isinstance(evidence_refs, list):
            errors.append(f"{row_id}: dependency closure {dependency_id} lacks evidence refs")
        elif not isinstance(stage.get("observation"), dict) or stage["observation"].get("state") != "observed":
            errors.append(f"{row_id}: dependency closure {dependency_id} closes an unobserved stage")
        elif evidence_refs != stage["observation"].get("evidence_refs"):
            errors.append(f"{row_id}: dependency closure {dependency_id} evidence differs from observation")
        dependency_kind = dependency.get("kind")
        dependency_subject = dependency.get("subject")
        if not _string(dependency_subject):
            errors.append(f"{row_id}: dependency closure {dependency_id} has a malformed subject")
            dependency_occurrence = None
        else:
            dependency_occurrence = _records(authority, "occurrences").get(dependency_subject)
        non_invocation = isinstance(dependency_occurrence, dict) and (
            dependency_occurrence.get("non_invocation") is True
            or dependency_occurrence.get("classification") == "not-applicable"
        )
        if non_invocation and isinstance(evidence_refs, list):
            evidence_records = _records(authority, "evidence")
            for evidence_ref in evidence_refs:
                evidence_record = evidence_records.get(str(evidence_ref))
                if not isinstance(evidence_record, dict) or evidence_record.get("kind") != "classification":
                    errors.append(f"{row_id}: dependency closure {dependency_id} needs classification evidence")
        if dependency_kind != "execution" and not (dependency_kind == "classification" and non_invocation):
            errors.append(f"{row_id}: dependency closure {dependency_id} has unsupported kind {dependency_kind}")
    for dependency_id, dependency in dependencies.items():
        if not final or dependency.get("closure") == "closed":
            continue
        closure = by_id.get(dependency_id)
        if closure is None:
            errors.append(f"final audit has unresolved dependency {dependency_id}")
            continue
        if closure.get("closure") != "closed":
            continue
    # A row-local audit must never let another row's open dependency disappear.
    for dependency_id in by_id:
        if dependency_id not in dependencies:
            errors.append(f"{row_id}: dependency closure {dependency_id} is outside this row")


def audit_reconciliation(
    row: dict[str, Any], authority: dict[str, Any], *, final: bool = False,
    expected_row_ids: set[str] | None = None,
    trusted_authorities: dict[str, dict[str, Any]] | None = None,
) -> list[str]:
    selection_errors: list[str] = []
    fields_valid = check_reconciliation_fields(row, selection_errors)
    reconciliation = row.get("reconciliation") if fields_valid else None
    row_id = str(row.get("id"))
    context_index: dict[tuple[str, str, str], dict[str, Any]]
    if trusted_authorities is not None:
        trusted_authorities, context_index, errors = _enrolled_context(authority, trusted_authorities)
        errors.extend(validate_authority(
            authority, expected_row_ids=expected_row_ids,
            trusted_authorities=trusted_authorities, _context_ready=True,
            _context_index=context_index,
        ))
    else:
        context_index = _context_records({str(authority.get("authority_id")): authority})
        errors = validate_authority(authority, expected_row_ids=expected_row_ids)
    errors.extend(selection_errors)
    _reject_fields(row, str(row.get("id")), (("reconciliation", "consumer_reconciliation"),), errors)
    if str(row.get("id", "")).startswith("shared:") and row.get("owner", "controller") != "controller":
        errors.append(f"{row.get('id')}: shared row must retain controller ownership")
    affected = row.get("affected_languages")
    if isinstance(affected, list):
        for occurrence in _items(authority, "occurrences"):
            if isinstance(occurrence, dict) and occurrence.get("row_id") == row.get("id") and occurrence.get("language") not in affected:
                errors.append(f"{row.get('id')}: occurrence language is outside row affected languages")
    row_language = row.get("language")
    if _string(row_language) and row_language != "shared":
        for occurrence in _items(authority, "occurrences"):
            if isinstance(occurrence, dict) and occurrence.get("row_id") == row.get("id") and occurrence.get("language") != row_language:
                errors.append(f"{row.get('id')}: occurrence language differs from row language")
    if _string(row.get("owner")) and str(row.get("id", "")).startswith("shared:") and row.get("owner") != "controller":
        errors.append(f"{row.get('id')}: shared row owner is not controller")
    if not isinstance(reconciliation, dict) or reconciliation.get("schema") != RECONCILIATION_SCHEMA:
        return [*errors, "reconciliation must use cabol.family.reconciliation/v2"]
    if reconciliation.get("authority_id") != authority.get("authority_id"):
        errors.append("reconciliation authority_id is not trusted")
    occurrence_ids = reconciliation.get("occurrences")
    occurrence_ids_valid = isinstance(occurrence_ids, list) and all(_string(item) for item in occurrence_ids)
    if not occurrence_ids_valid or len(occurrence_ids) != len(set(occurrence_ids)):
        errors.append("reconciliation occurrences must be a unique list")
    row_occurrences = [x for x in _items(authority, "occurrences") if isinstance(x, dict) and x.get("row_id") == row_id]
    trusted = {str(x.get("local_id")) for x in row_occurrences}
    if not row_occurrences:
        errors.append(f"{row_id}: trusted authority has no occurrence for this row")
    for occurrence in row_occurrences:
        if final:
            arguments = occurrence.get("arguments", [])
            for argument in arguments if isinstance(arguments, list) else []:
                resolution = argument.get("resolution") if isinstance(argument, dict) else None
                if isinstance(resolution, dict) and resolution.get("kind") == "open":
                    errors.append(f"{row_id}: final audit has unresolved open input")
        host_id = occurrence.get("host_ref")
        hosts = _ids(authority.get("hosts"), "authority hosts", [])
        host = hosts.get(str(host_id))
        visited: set[str] = set()
        while isinstance(host, dict) and _member(host.get("kind"), {"virtual", "generated"}):
            if str(host_id) in visited:
                errors.append(f"{row_id}: virtual host origin contains a cycle")
                host = None
                break
            visited.add(str(host_id))
            origin = host.get("origin")
            host_id = origin
            host = hosts.get(str(origin))
        if isinstance(host, dict) and host.get("kind") == "physical":
            if host.get("path") != row.get("path") or host.get("sha256") != row.get("old_sha256") or host.get("bytes") != row.get("old_bytes"):
                errors.append(f"{row_id}: physical host does not match pinned row source")
        elif host is None:
            errors.append(f"{row_id}: virtual host has no physical pinned origin")
    if occurrence_ids_valid and set(occurrence_ids) != trusted:
        errors.append("reconciliation occurrence set differs from trusted authority")
    outcome_map = reconciliation.get("outcomes")
    outcome_stages: list[dict[str, Any]] = []
    if not isinstance(outcome_map, dict):
        errors.append("reconciliation outcomes must be an object")
    elif outcome_map.get("schema") != OUTCOMES_SCHEMA:
        errors.append("reconciliation outcomes must use cabol.family.outcomes/v2")
    if isinstance(outcome_map, dict) and isinstance(occurrence_ids, list):
        keyed = "occurrences" in outcome_map
        if keyed:
            keyed_values = outcome_map.get("occurrences")
            if not isinstance(keyed_values, dict):
                errors.append("reconciliation keyed outcomes must be an object")
            elif "stages" in outcome_map:
                errors.append("reconciliation outcomes cannot mix keyed and unkeyed stages")
            elif occurrence_ids_valid and set(keyed_values) != set(occurrence_ids):
                errors.append("reconciliation keyed outcomes must exactly cover occurrences")
        elif len(occurrence_ids) != 1:
            errors.append("reconciliation unkeyed outcomes require exactly one occurrence")
    for occurrence_id in occurrence_ids if isinstance(occurrence_ids, list) else []:
        if not isinstance(outcome_map, dict):
            errors.append(f"occurrence {occurrence_id} has no outcomes")
            continue
        selected_outcomes = outcome_map
        if isinstance(outcome_map.get("occurrences"), dict):
            selected_outcomes = outcome_map["occurrences"].get(str(occurrence_id))
            if selected_outcomes is None:
                errors.append(f"occurrence {occurrence_id} has no keyed outcomes")
                continue
        if isinstance(selected_outcomes, dict) and isinstance(selected_outcomes.get("stages"), list):
            outcome_stages.extend(stage for stage in selected_outcomes["stages"] if isinstance(stage, dict))
        errors.extend(validate_outcomes(
            selected_outcomes, authority, occurrence_id=str(occurrence_id), final=final,
            row_disposition=row.get("disposition"), _context_index=context_index,
        ))
    if isinstance(reconciliation, dict):
        _validate_dependency_closures(reconciliation, row, authority, outcome_stages, errors, final=final)
    return errors


def audit_document(document: dict[str, Any], authorities: dict[str, dict[str, Any]], *, final: bool = False) -> list[str]:
    errors, rows = validate_row_inventory(document.get("rows"))
    if errors:
        return errors
    for row in rows:
        _reject_fields(row, str(row.get("id")), (("reconciliation", "consumer_reconciliation"),), errors)
        records = reconciliation_records(row, errors)
        for reconciliation in records:
            if not isinstance(reconciliation, dict) or reconciliation.get("schema") != RECONCILIATION_SCHEMA:
                continue
            authority_id = reconciliation.get("authority_id")
            authority = authorities.get(str(authority_id))
            if authority is None:
                errors.append(f"{row.get('id')}: authority is not in trusted catalog")
                continue
            errors.extend(audit_reconciliation(reconciliation_row(row, reconciliation), authority, final=final, trusted_authorities=authorities))
        opens = row.get("open_dependencies")
        if final and isinstance(opens, list) and opens:
            errors.append(f"{row.get('id')}: final ledger has unresolved open dependencies")
    return errors


def validate_catalog(catalog: Any, *, authority_bytes: dict[str, bytes] | None = None) -> list[str]:
    errors: list[str] = []
    if not isinstance(catalog, dict) or catalog.get("schema") != CATALOG_SCHEMA:
        return ["occurrence authority catalog has invalid schema"]
    entries = catalog.get("entries")
    if not isinstance(entries, list) or not entries:
        return ["occurrence authority catalog has no entries"]
    ids: set[str] = set()
    for entry in entries:
        if not isinstance(entry, dict):
            errors.append("catalog entry is malformed")
            continue
        authority_id = entry.get("authority_id")
        if not _string(authority_id) or authority_id in ids:
            errors.append("catalog authority ids are duplicate or missing")
        else:
            ids.add(authority_id)
        for field in ("schema", "path", "sha256", "census_commit", "source_report_sha256", "review_reference", "required_reconciliation_schema"):
            if not _string(entry.get(field)):
                errors.append(f"catalog {authority_id} lacks {field}")
        required_schema = entry.get("required_reconciliation_schema")
        if not _member(required_schema, {RECONCILIATION_SCHEMA, "cabol.family.reconciliation/v1"}):
            errors.append(f"catalog {authority_id} has an unsupported reconciliation schema")
        if required_schema == "cabol.family.reconciliation/v1" and entry.get("schema") != "cabol.cardalog-consumer-occurrences.v1":
            errors.append(f"catalog {authority_id} v1 adapter has an incompatible authority schema")
        validate_languages(entry.get("languages"), f"catalog {authority_id}", errors)
        if authority_bytes is not None and _string(entry.get("path")):
            raw = authority_bytes.get(entry["path"])
            if raw is None or sha256(raw) != entry.get("sha256"):
                errors.append(f"catalog {authority_id} authority bytes drifted")
    return errors


def load_catalog(path: Path, *, pinned_sha256: str | None = None) -> tuple[dict[str, Any] | None, list[str]]:
    if not path.is_file():
        return None, [f"missing trusted occurrence authority catalog: {path}"]
    raw = path.read_bytes()
    errors: list[str] = []
    if pinned_sha256 is not None and sha256(raw) != pinned_sha256:
        errors.append("trusted occurrence authority catalog hash drifted")
    try:
        catalog = loads_json(raw.decode())
    except DuplicateJsonMember as error:
        return None, [*errors, f"trusted occurrence authority catalog: {error}"]
    except (UnicodeDecodeError, json.JSONDecodeError):
        return None, [*errors, "trusted occurrence authority catalog is not valid JSON"]
    errors.extend(validate_catalog(catalog))
    return catalog if isinstance(catalog, dict) else None, errors


def migrate_v1_record(record: dict[str, Any], legacy_bytes: bytes | None = None) -> dict[str, Any]:
    """Convert explicit v1 statuses without claiming an execution occurred."""
    migrated = json.loads(json.dumps(record, sort_keys=True, allow_nan=False))
    migrated["schema"] = RECONCILIATION_SCHEMA
    # Keep v1 live facts only in the immutable migration envelope.  Leaving
    # consumers or assemblies at the v2 top level would create two sources of
    # truth and make a second migration ambiguous.
    for legacy_key in ("consumers", "assemblies", "sink_registry"):
        migrated.pop(legacy_key, None)
    migrated["migration"] = {
        "from_schema": record.get("schema"),
        "legacy_sha256": sha256(legacy_bytes if legacy_bytes is not None else canonical(record)),
        "reference": "migration:legacy-record",
        "legacy_record": json.loads(json.dumps(record, sort_keys=True, allow_nan=False)),
    }
    consumers = record.get("consumers", [])
    stages: list[dict[str, Any]] = []
    obligations: list[dict[str, Any]] = []
    migrated_evidence: list[dict[str, Any]] = []
    migrated_dependencies: list[dict[str, Any]] = []
    for consumer in consumers if isinstance(consumers, list) else []:
        if not isinstance(consumer, dict):
            continue
        old = consumer.get("outcome")
        status = old.get("status") if isinstance(old, dict) else None
        # A legacy label is an expectation at most.  Without an immutable
        # source assertion and accepted execution receipt it cannot be turned
        # into either a specified predicate or an observation.
        consumer_id = str(consumer.get("id", "unknown"))
        dependency_id = f"migration-execution:{consumer_id}"
        evidence = old.get("evidence") if isinstance(old, dict) else None
        evidence_id = f"migration-evidence:{consumer_id}"
        # A record supplied to this standalone migrator is untrusted.  Even a
        # coherent receipt with trusted:true cannot enroll itself as accepted
        # evidence.  Preserve it for an independently loaded authority
        # adapter, while leaving the migrated obligation open.
        evidence_valid = False  # statically false: see DEF-G-11 note below
        if isinstance(evidence, dict):
            migrated_evidence.append({"local_id": evidence_id, "trusted": False, "legacy_unverified": True, "record": json.loads(json.dumps(evidence, sort_keys=True, allow_nan=False))})
        expectation = {"state": "unknown", "reason_ref": "migration:ambiguous-outcome", "dependency_id": dependency_id}
        phase = old.get("phase") if isinstance(old, dict) else None
        phase = phase if _member(phase, PHASES) else "unknown"
        # DEF-G-11: evidence_valid is statically False here (self-enrolled
        # legacy evidence is untrusted by construction), so the previously
        # present observed-observation branch was unreachable dead code and
        # has been removed; the flag survives only for the evidence_refs/
        # closure fields below.
        observation: dict[str, Any] = {"state": "unobserved", "dependency_id": dependency_id}
        stages.append({
            "id": f"legacy:{consumer_id}",
            "phase": phase,
            "legacy_phase": old.get("phase") if isinstance(old, dict) and old.get("phase") is not None else "missing",
            "domain": "source-language",
            "expectation": expectation,
            "observation": observation,
        })
        row_id = str(consumer.get("row_id", f"migration:{consumer_id}"))
        migrated_dependencies.append({"local_id": dependency_id, "owner": "migration", "work_package": "legacy-v1-adapter", "row_id": row_id, "subject": consumer_id, "stage_id": f"legacy:{consumer_id}", "phase": phase, "evidence_refs": [evidence_id] if evidence_valid else [], "closure": "closed" if evidence_valid else "open", "kind": "execution"})
        obligations.append({
            "id": dependency_id,
            "owner": "migration",
            "kind": "execution",
            "question": "recover accepted source/evidence and execution receipt",
            "required_evidence": "immutable source and accepted receipt",
            "evidence_source": "migration:legacy-record",
            "row_id": row_id,
            "subject": consumer_id,
            "stage_id": f"legacy:{consumer_id}",
            "phase": phase,
            "evidence_refs": [evidence_id] if evidence_valid else [],
            "closure": "closed" if evidence_valid else "open",
        })
    migrated["migration"]["open_obligations"] = obligations
    migrated["dependencies"] = migrated_dependencies
    migrated["migration"]["unverified_evidence"] = migrated_evidence
    migrated["outcomes"] = {"schema": OUTCOMES_SCHEMA, "stages": stages}
    migrated["reconciliation"] = {
        "schema": RECONCILIATION_SCHEMA,
        "outcomes": migrated["outcomes"],
        "migration_ref": "migration:legacy-record",
    }
    return migrated
