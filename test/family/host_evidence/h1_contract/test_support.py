"""One isolated, serialized control preparation per test process.

The cached immutable session avoids rebuilding Dune for each test method. It is
created only by full Stage 1 tests, never by the lightweight boundary suite.
"""
import atexit
from dataclasses import dataclass
from functools import lru_cache
import json
import os
from pathlib import Path
import tempfile

from checker_contract import Accepted, Case, Rejected
from identities import SCHEMA
from mutations import MUTATIONS, mutate_fact
from schema import TABLES, strict_contract
from source_oracle import HERE, ROOT, PIN, load_authority, prepare_controls, retain_controls
from stage1 import make_honest_certificate, make_source_records


def source_only_certificate():
    authority = load_authority(ROOT, PIN, HERE / "fixtures.json")
    wire = {"schema": SCHEMA, "authority_ref": authority.authority_ref,
            "toolchain_ref": authority.toolchain_ref, **{table: [] for table in TABLES}}
    wire["physical_sources"] = [authority.source("direct").wire()]
    wire.update(make_source_records(authority))
    return strict_contract(wire)


@dataclass(frozen=True)
class Session:
    authority: object
    observations: object
    positive: object
    cases: tuple[Case, ...]


@lru_cache(maxsize=1)
def session():
    temporary = tempfile.TemporaryDirectory(prefix="h1-stage1-controls-")
    atexit.register(temporary.cleanup)
    authority = load_authority(ROOT, PIN, HERE / "fixtures.json")
    evidence = os.environ.get("H1_STAGE1_EVIDENCE_DIR")
    if not evidence:
        raise ValueError("CONTROLLER_EVIDENCE_DESTINATION_REQUIRED")
    observations = prepare_controls(authority, Path(temporary.name))
    retain_controls(authority, observations, Path(evidence))
    positive = make_honest_certificate(authority, observations, json.loads(authority.trusted_files[2].data))
    cases = []
    for subject, mutation in zip(authority.config()["subjects"], MUTATIONS):
        selection, fact = subject["subject_id"], subject["fact_id"]
        cases.append(Case(subject["decision_id"] + "/positive", selection, positive, Accepted(selection, (fact,))))
        cases.append(Case(subject["decision_id"] + "/negative", selection,
                          mutate_fact(positive, mutation.mutation_id), Rejected("semantic", mutation.code, selection, fact)))
    return Session(authority, observations, positive, tuple(cases))
