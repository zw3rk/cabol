"""Protocol and adversarial adapter checks for fixture verifiers."""
from dataclasses import dataclass
@dataclass(frozen=True)
class Accepted: selected_subject: str; checked_obligations: tuple[str, ...] = ()
@dataclass(frozen=True)
class Rejected: phase: str; code: str; selected_subject: str; fact_id: str
def run_checker_contract(checker, authority, observations, cases, transports=()):
    for case in cases:
        result = checker(authority, observations, case)
        if case["positive"] and not isinstance(result, Accepted): raise AssertionError("positive rejected")
        if not case["positive"] and not (isinstance(result, Rejected) and result.phase == "semantic" and result.code == case["code"]):
            raise AssertionError("semantic negative not rejected precisely")
