"""Serialized paired-verifier contract. Verdict metadata never reaches adapters."""
from dataclasses import dataclass
import hashlib
from pathlib import Path
import tempfile

from schema import Certificate, load_contract_json, selected_subject, strict_contract


@dataclass(frozen=True)
class Accepted:
    selected_subject: str
    checked_obligations: tuple[str, ...]


@dataclass(frozen=True)
class Rejected:
    phase: str
    code: str
    selected_subject: str
    fact_id: str

    def __post_init__(self):
        if self.phase not in ("schema", "selection", "semantic"):
            raise ValueError("INVALID_REJECTION_PHASE")


@dataclass(frozen=True)
class Case:
    case_id: str
    selection: str
    candidate: Certificate
    expected: Accepted | Rejected


TRANSPORTS = ("reused", "permuted", "reversed")


def run_checker_contract(checker, authority, observations, cases, transports=TRANSPORTS):
    cases = tuple(cases)
    if not cases or any(type(case) is not Case for case in cases):
        raise ValueError("TYPED_CASES_REQUIRED")
    failures = []
    invocations = 0
    with tempfile.TemporaryDirectory(prefix="h1-candidate-") as temporary:
        root = Path(temporary)
        for transport in transports:
            if transport not in TRANSPORTS:
                raise ValueError("UNKNOWN_TRANSPORT")
            ordered = cases if transport != "reversed" else tuple(reversed(cases))
            for index, case in enumerate(ordered):
                # Unrelated names are reassigned across transport plans. A reused
                # path also receives both positive and negative for each subject.
                path = root / ("candidate.json" if transport in ("reused", "reversed")
                               else ("oak.json", "lake.json", "stone.json", "rain.json")[index % 4])
                raw = case.candidate.raw
                cert = strict_contract(load_contract_json(raw))
                selected_subject(cert, case.selection)
                path.write_bytes(raw)
                before = hashlib.sha256(path.read_bytes()).digest()
                try:
                    result = checker(authority, observations, path, case.selection)
                    if type(result) is not type(case.expected) or result != case.expected:
                        failures.append((transport, case.case_id, "WRONG_RESULT", repr(result), repr(case.expected)))
                except Exception as error:
                    failures.append((transport, case.case_id, "ADAPTER_EXCEPTION", repr(error)))
                finally:
                    invocations += 1
                    if not path.is_file() or hashlib.sha256(path.read_bytes()).digest() != before or path.read_bytes() != raw:
                        failures.append((transport, case.case_id, "CANDIDATE_BYTES_CHANGED"))
    if failures:
        raise AssertionError(f"{len(failures)} failures in {invocations} invocations: {failures!r}")
    return invocations


def oracle_adapter(authority, observations, candidate_path, selection):
    from source_oracle import check_source
    from dune_oracle import check_dune
    cert = strict_contract(load_contract_json(candidate_path.read_bytes()))
    selected_subject(cert, selection)
    registry = authority.config()["subjects"]
    if selection == registry[0]["subject_id"]:
        return check_source(authority, observations, cert, selection)
    return check_dune(authority, observations, cert, selection)


def product_shaped_oracle(authority, observations, candidate_path, selection):
    """Protocol control only: serialize an independent oracle's exact response.

    This is not the current product adapter and makes no product-gap claim.
    A semantically rejecting product-shaped adapter must pass the negative pair.
    """
    import json
    from dataclasses import asdict
    result = oracle_adapter(authority, observations, candidate_path, selection)
    response = json.loads(json.dumps({"kind": type(result).__name__, **asdict(result)}))
    kind = response.pop("kind")
    if kind == "Accepted":
        response["checked_obligations"] = tuple(response["checked_obligations"])
        return Accepted(**response)
    return Rejected(**response)
