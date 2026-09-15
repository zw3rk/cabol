"""Protocol and adversarial adapter checks for fixture verifiers."""
from dataclasses import dataclass
@dataclass(frozen=True)
class Accepted: selected_subject: str; checked_obligations: tuple[str, ...] = ()
@dataclass(frozen=True)
class Rejected: phase: str; code: str; selected_subject: str; fact_id: str
def run_checker_contract(checker, authority, observations, cases, transports=()):
    for case in cases:
        candidate = case["candidate"]
        for _transport in transports or ("candidate.json",):
            result = checker(authority, observations, candidate, case["selection"])
            if case["positive"] and not isinstance(result, Accepted): raise AssertionError("positive rejected")
            if not case["positive"] and not (isinstance(result, Rejected) and result.phase == "semantic" and result.code == case["code"] and result.selected_subject == case["selection"]):
                raise AssertionError("semantic negative not rejected precisely")
